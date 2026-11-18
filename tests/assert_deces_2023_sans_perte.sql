-- Aucun décès 2023 perdu entre la source et le mart de mortalité
-- Les décès domiciliés 2023 du seed DC1D doivent tous se retrouver :
--   1. dans int_funefrance__deces_2023 (agrégation par département et tranche d'âge) ;
--   2. dans int_funefrance__mortalite_age_dep_2023 (jointure avec le recensement).
-- Une perte au point 2 signale un département ou une tranche d'âge présents
-- dans les décès mais absents du recensement.
-- Tolérance 1 décès : la tranche 15-19 ans est éclatée (3/5, 2/5) et le mart arrondit à 0,1.

with

src as (
    select sum(nb_deces) as nb
    from {{ ref('seed_funefrance__deces_domicilies_age_dep_2023') }}),

inter as (
    select sum(nb_deces_total) as nb
    from {{ ref('int_funefrance__deces_2023') }}),

mart as (
    select sum(nb_deces_total) as nb
    from {{ ref('int_funefrance__mortalite_age_dep_2023') }})

select
    src.nb   as nb_deces_source,
    inter.nb as nb_deces_intermediate,
    mart.nb  as nb_deces_mart
from src, inter, mart
where abs(src.nb - inter.nb) > 1
   or abs(inter.nb - mart.nb) > 1
