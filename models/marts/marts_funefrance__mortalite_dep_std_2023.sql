-- Taux de mortalité 2023 par département : brut, standardisé sur l'âge, et leur rapport
-- Grain : dep
-- Standardisation directe : on applique les taux par âge de chaque département à une
-- structure par âge commune (population de référence = métropole hors Corse), ce qui
-- permet de comparer les départements à âge égal.
--   taux_std = somme sur les tranches de (taux_age_dep × poids_age_reference)
--   ratio    = taux_brut / taux_std  -> effet de la structure par âge seul

with

-- taux de mortalité par département et tranche d'âge
m as (
    select * from {{ ref('marts_funefrance__mortalite_age_dep_2023') }}),

-- poids de la population de référence : part de chaque tranche d'âge dans la
-- population de tous les départements réunis (les 7 poids font 1, cf. test
-- assert_poids_reference_somme_1)
--   sum(obs_value)                 : population de la tranche (agrégat du group by)
--   sum(sum(obs_value)) over ()    : fenêtre calculée après le group by = population totale
poids as (
    select
        age_gp,
        sum(obs_value) / sum(sum(obs_value)) over () as poids
    from m
    group by age_gp),

ag as (
    select
        m.dep,
        -- taux brut : total des décès / population totale du département
        round(sum(m.nb_deces_total) / sum(m.obs_value) * 1000, 2) as taux_brut,
        -- taux standardisé : taux par âge du département × structure par âge de référence
        round(sum(m.taux_brut_mortalite * p.poids), 2) as taux_std
    from m
    join poids p using (age_gp)
    group by m.dep)

select *,
    round(taux_brut / taux_std, 2) as ratio
from ag