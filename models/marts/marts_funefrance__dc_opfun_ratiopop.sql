-- Tension structurelle sur l'activité funéraire, par département
-- Grain : dep (tous les départements, aucun filtre : le filtre se fait dans la dataviz)
-- Trois critères, chacun exposé en booléen :
--   1. crit_pop_agee        : population plus âgée que la moyenne, indice de structure par âge 2023 > 1
--                             (davantage de décès uniquement dus à l'âge de la population) ;
--   2. crit_charge_opfun    : décès 2025 par opérateur de pompes funèbres > moyenne simple des départements ;
--   3. crit_surmortalite    : surmortalité significative à âge égal (SMR 2023 significativement > 1).
-- en_tension = les trois critères réunis.
-- Années mélangées assumées : la structure par âge (recensement 2023) évolue lentement.

with

-- charge des opérateurs 2025 (département et région)
o as ( select * from {{ ref('marts_funefrance__dc_opfun_dep_2025') }}),
oreg as ( select * from {{ ref('marts_funefrance__dc_opfun_dep_region_2025') }}),

-- seuil du critère 2 : moyenne simple (non pondérée) des départements
seuil as ( select avg(avg_dc_per_opfun) as moyenne_dc_opfun from o),

-- population totale, 65 ans et plus, 75 ans et plus (2023)
pop as ( select * from {{ ref('marts_funefrance__population_abov65_dep') }}),

-- indice de structure par âge 2023 (taux brut / taux standardisé)
r as ( select * from {{ ref('marts_funefrance__mortalite_dep_std_2023') }}),

-- SMR 2023 : surmortalité à âge égal, standardisation indirecte
smr as ( select * from {{ ref('marts_funefrance__smr_dep_2023') }})

select
    dep,
    oreg.region,
    pop.pop_abov_65yo,
    pop.pct_abov_65yo,
    pop.pop_abov_75yo,
    pop.pct_abov_75yo,
    o.nb_opfun as nb_opfun_2025,
    o.nb_dc as nb_dc_2025,
    oreg.dep_avg_dc_opfun as dep_avg_dc_opfun_2025,
    oreg.reg_avg_dc_opfun as reg_avg_dc_opfun_2025,
    -- combien de décès en plus ce département a-t-il parce que sa population est âgée ?
    r.ratio as age_structure_2023,
    -- meurt-on plus ici qu'ailleurs, à âge égal ? (> 1 = surmortalité)
    smr.smr as smr_2023,
    smr.significativite as smr_significativite,
    -- critères de tension
    r.ratio > 1 as crit_pop_agee,
    o.avg_dc_per_opfun > seuil.moyenne_dc_opfun as crit_charge_opfun,
    smr.significativite = 'surmortalité' as crit_surmortalite,
    r.ratio > 1
        and o.avg_dc_per_opfun > seuil.moyenne_dc_opfun
        and smr.significativite = 'surmortalité' as en_tension
from o
cross join seuil
left join oreg using (dep)
left join pop using (dep)
left join r using (dep)
left join smr using (dep)
order by r.ratio desc
