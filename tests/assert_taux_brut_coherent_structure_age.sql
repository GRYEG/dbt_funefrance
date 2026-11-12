-- Contrôle de cohérence de la standardisation
-- Pondérer les taux par âge d'un département par SA PROPRE structure par âge
-- doit redonner son taux brut :
--   somme(taux_age × part_age_dep) = décès_dep / population_dep
-- Un écart signale une incohérence entre décès, population et taux calculés
-- (jointure ratée, tranche manquante, double comptage…).
-- Tolérance 0,1 ‰ : les taux sont arrondis à 2 décimales et les parts à 3.

with

taux_age as (
    select dep, age_gp, taux_brut_mortalite
    from {{ ref('marts_funefrance__mortalite_age_dep_2023') }}),

structure as (
    select dep, age_gp, ratio_trage_popdep
    from {{ ref('marts_funefrance__recensement_2023') }}),

recompose as (
    select
        dep,
        sum(t.taux_brut_mortalite * s.ratio_trage_popdep) as taux_brut_recompose
    from taux_age t
    join structure s using (dep, age_gp)
    group by dep),

std as (
    select dep, taux_brut
    from {{ ref('marts_funefrance__mortalite_dep_std_2023') }})

select
    dep,
    std.taux_brut,
    recompose.taux_brut_recompose,
    std.taux_brut - recompose.taux_brut_recompose as ecart
from std
join recompose using (dep)
where abs(std.taux_brut - recompose.taux_brut_recompose) > 0.1
