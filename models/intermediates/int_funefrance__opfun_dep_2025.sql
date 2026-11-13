-- Nombre d'opérateurs de pompes funèbres par département, 2025
-- Grain : dep
-- Source : référentiel rapprochement (habilités préfecture / SIRENE 96.03Z / réseaux)

with
opfun as (
    select * from {{ ref('stg_funefrance__opfun_dep_2025') }}
    where categorie like '%pompes funèbres%'),

-- doublons : une seule ligne par adresse quand l'adresse est précise
-- (les fiches localisées seulement à la commune sont toutes gardées)
dedup as (
    select * from opfun
    where precision_geo in ('adresse', 'rue')
    qualify row_number() over (partition by adresse_ban, code_postal order by nb_sources desc) = 1

    union all

    select * from opfun
    where precision_geo not in ('adresse', 'rue') or precision_geo is null)

select
    2025 as annee,
    dep,
    count(*) as nb_opfun
from dedup
group by dep
