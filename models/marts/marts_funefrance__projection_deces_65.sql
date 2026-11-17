-- Projection des décès des 65 ans et plus, 2025-2070 (décès observés 2018-2025 en regard)
-- Grain : annee (France métropolitaine hors Corse)
--
-- Méthode : décès projetés = Σ (population projetée INSEE × taux de mortalité projeté) sur les tranches
-- 65 ans et plus, par sexe et tranche de 5 ans. Le vieillissement est porté par la population projetée :
-- chaque génération glisse vers les tranches d'âge où la mortalité est plus forte.
-- Taux et scénarios : cf. int_funefrance__taux_mortalite_projetes.

with
pop as (
    select annee, sexe, age5, sum(population) as population
    from {{ ref('stg_funefrance__projection_population') }}
    where age5 >= 65
    group by annee, sexe, age5),

taux as (select * from {{ ref('int_funefrance__taux_mortalite_projetes') }}),

proj as (
    select
        pop.annee,
        sum(pop.population) as pop_65_plus,
        sum(if(pop.age5 >= 85, pop.population, 0)) as pop_85_plus,
        sum(pop.population * taux.taux_figes) as proj_taux_figes,
        sum(pop.population * taux.taux_demi_tendance) as proj_demi_tendance,
        sum(pop.population * taux.taux_tendance) as proj_tendance
    from pop
    left join taux using (annee, sexe, age5)      -- pas de taux avant 2025 : projections vides
    group by pop.annee),

obs as (
    select annee, sum(nb_deces) as deces_observes
    from {{ ref('marts_funefrance__taux_mortalite_age5') }}
    where age5 >= 65
    group by annee)

select
    proj.annee,
    obs.deces_observes,
    cast(round(proj.pop_65_plus) as int64) as pop_65_plus,
    cast(round(proj.pop_85_plus) as int64) as pop_85_plus,
    -- projections à partir de 2025 (2025 sert de contrôle face aux décès observés)
    cast(round(proj.proj_taux_figes) as int64) as proj_taux_figes,
    cast(round(proj.proj_demi_tendance) as int64) as proj_demi_tendance,
    cast(round(proj.proj_tendance) as int64) as proj_tendance
from proj
left join obs using (annee)
order by proj.annee
