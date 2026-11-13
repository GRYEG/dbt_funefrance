-- Standardisation indirecte : les taux de référence sont calculés sur l'ensemble des
-- départements, donc sur la métropole hors Corse le total des décès attendus doit
-- être égal au total des décès observés (SMR global = 1).
-- Le test échoue (renvoie une ligne) si l'écart dépasse 5 décès : deces_attendus est
-- arrondi à 0,1 dans le mart, soit au plus 0,05 × ~87 départements ≈ 4,4 d'écart d'arrondi.

with

totaux as (
    select
        sum(deces_observes) as total_observes,
        sum(deces_attendus) as total_attendus
    from {{ ref('marts_funefrance__smr_dep_2023') }})

select *
from totaux
where abs(total_observes - total_attendus) > 5
