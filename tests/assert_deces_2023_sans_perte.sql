-- Aucun décès 2023 perdu entre le staging et le mart de mortalité
-- Les décès 2023 du staging doivent tous se retrouver :
--   1. dans int_funefrance__deces_2023 (agrégation par département et tranche d'âge) ;
--   2. dans int_funefrance__mortalite_age_dep_2023 (jointure avec le recensement), colonne nb_deces_lieu
--      (avant la correction au département de résidence).
-- Une perte au point 2 signale un département ou une tranche d'âge présents
-- dans les décès mais absents du recensement (ou un âge au décès inexploitable).

with

stg as (
    select count(*) as nb
    from {{ ref('stg_funefrance__deces') }}
    where annee = 2023),

inter as (
    select sum(nb_deces_total) as nb
    from {{ ref('int_funefrance__deces_2023') }}),

mart as (
    select sum(nb_deces_lieu) as nb
    from {{ ref('int_funefrance__mortalite_age_dep_2023') }})

select
    stg.nb   as nb_deces_staging,
    inter.nb as nb_deces_intermediate,
    mart.nb  as nb_deces_mart
from stg, inter, mart
where stg.nb != inter.nb
   or inter.nb != mart.nb
