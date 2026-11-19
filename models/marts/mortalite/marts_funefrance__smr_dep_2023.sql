-- SMR (ratio standardisé de mortalité) 2023 par département : surmortalité à âge égal
-- Grain : dep
-- Standardisation indirecte : on applique les taux de mortalité par âge de la population
-- de référence (France métropolitaine hors Corse) à la population de chaque département.
--   deces_attendus = somme sur les tranches de (population_age_dep × taux_age_reference)
--   smr            = deces_observes / deces_attendus
--   smr > 1 : surmortalité ; smr < 1 : sous-mortalité (à structure par âge égale)
-- Intervalle de confiance à 95 % : approximation log-normale, nb de décès supposé poissonnien
--   ic = smr × exp(± 1,96 / racine(deces_observes))
-- Décès domiciliés (département de résidence du défunt, tableau INSEE DC1D) : décès et population
-- portent sur le même territoire.
--
-- Limite : la dernière tranche d'âge est ouverte (75 ans et plus). Un département dont les 75 ans et plus
-- sont plus âgés que la moyenne (davantage de 85-90 ans) a mécaniquement plus de décès dans cette tranche :
-- ce reste d'effet d'âge passe dans le SMR, qui peut être gonflé dans les départements très âgés.
-- Ex. Creuse 2023 : SMR 1,216, dont les trois quarts de l'excès (253 décès sur 340) chez les 75 ans et plus.

with

-- décès et population par département et tranche d'âge (grille complète, 0 décès conservés)
m as (
    select * from {{ ref('int_funefrance__mortalite_age_dep_2023') }}),

-- taux de mortalité par âge de la population de référence (tous départements réunis)
taux_reference as (
    select
        age_gp,
        sum(nb_deces_total) / sum(obs_value) as taux_ref
    from m
    group by age_gp),

ag as (
    select
        m.dep,
        sum(m.obs_value)              as population,
        sum(m.nb_deces_total)         as deces_observes,
        sum(m.obs_value * t.taux_ref) as deces_attendus
    from m
    join taux_reference t using (age_gp)
    group by m.dep),

smr as (
    select
        *,
        deces_observes / deces_attendus as smr_exact
    from ag)

select
    dep,
    population,
    deces_observes,
    round(deces_attendus, 1)                                    as deces_attendus,
    round(deces_observes - deces_attendus, 1)                   as exces_deces,
    round(smr_exact, 3)                                         as smr,
    round((smr_exact - 1) * 100, 1)                             as surmortalite_pct,
    round(smr_exact * exp(-1.96 / sqrt(deces_observes)), 3)     as smr_ic95_bas,
    round(smr_exact * exp( 1.96 / sqrt(deces_observes)), 3)     as smr_ic95_haut,
    case
        when smr_exact * exp(-1.96 / sqrt(deces_observes)) > 1 then 'surmortalité'
        when smr_exact * exp( 1.96 / sqrt(deces_observes)) < 1 then 'sous-mortalité'
        else 'non significatif'
    end                                                         as significativite
from smr
order by smr desc
