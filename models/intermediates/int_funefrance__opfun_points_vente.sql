-- Points de vente de pompes funèbres dédoublonnés, 2025 (France métropolitaine hors Corse)
-- Grain : un point de vente
-- Source : référentiel rapprochement (habilités préfecture / SIRENE 96.03Z / réseaux)
-- Base commune de int_funefrance__opfun_dep_2025 et de marts_funefrance__opfun_groupes_dep_2025.
--
-- Dédoublonnage en deux temps :
--   1. fiches à adresse précise (géocodage à l'adresse ou à la rue) : une seule par adresse,
--      celle qui apparaît dans le plus de sources ;
--   2. fiches localisées seulement à la commune : écartées si une fiche précise de la même commune
--      porte le même nom (doublon d'une agence déjà comptée, ex. Goupil à Vitré), gardées sinon.
-- Nom et commune comparés sans accents, ponctuation ni espaces.
--
-- Deux exclusions, établies en comparant le référentiel aux listes préfectorales (35, 02, 44, 89) :
--   a. habilitations dont les activités sont connues (activites_prefecture, codes de l'art. L2223-19) et qui
--      n'incluent pas l'activité 2 « organisation des obsèques » : corbillard ou personnel seuls, pas une
--      pompe funèbre ;
--   b. établissements présents seulement dans SIRENE sous la raison sociale d'un groupe (OGF, Funecap,
--      Funéplus) dans une commune où une agence du même groupe est déjà comptée : doublon de l'agence
--      (le rapprochement ne les a pas fusionnés car les noms diffèrent, ex. « OGF SERVICES FUNERAIRES » / PFG).

with
opfun as (
    select
        *,
        regexp_replace(upper(normalize(coalesce(nom, ''), NFD)), r'[^A-Z]', '') as nom_norm,
        regexp_replace(upper(normalize(coalesce(commune, ''), NFD)), r'[^A-Z]', '') as commune_norm
    from {{ ref('stg_funefrance__opfun_dep_2025') }}
    where categorie like '%pompes funèbres%'),

precises as (
    select * from opfun
    where precision_geo in ('adresse', 'rue')
    qualify row_number() over (partition by adresse_ban, code_postal order by nb_sources desc) = 1),

floues as (
    select f.*
    from opfun f
    left join (select distinct nom_norm, commune_norm from precises) p
        on p.nom_norm = f.nom_norm and p.commune_norm = f.commune_norm and f.nom_norm != ''
    where (f.precision_geo not in ('adresse', 'rue') or f.precision_geo is null)
        and p.nom_norm is null),

points as (
    select * from precises
    union all
    select * from floues),

-- a. activités connues sans organisation des obsèques
avec_obseques as (
    select * from points
    where activites_prefecture is null
        or regexp_contains(activites_prefecture, r'(^|[^0-9])2([^0-9]|$)')),

-- b. raison sociale de groupe vue seulement dans SIRENE, agence du même groupe dans la commune
groupe_sirene as (
    select
        *,
        case
            when regexp_contains(upper(nom), r'^(SAS )?OGF') then 'OGF'
            when regexp_contains(upper(nom), r'^(SAS )?FUNECAP') then 'Funecap'
            when regexp_contains(upper(nom), r'^(SAS )?FUNEPLUS') then 'Funéplus'
        end as groupe_raison_sociale
    from avec_obseques),

agences_groupes as (
    select distinct
        commune_norm,
        case when groupe like '%OGF%' then 'OGF' else groupe end as groupe_agence
    from avec_obseques
    where sources != 'sirene' and groupe is not null)

select g.* except (nom_norm, commune_norm, groupe_raison_sociale)
from groupe_sirene g
left join agences_groupes a
    on a.commune_norm = g.commune_norm and a.groupe_agence = g.groupe_raison_sociale
where not (g.sources = 'sirene' and g.groupe_raison_sociale is not null and a.groupe_agence is not null)
