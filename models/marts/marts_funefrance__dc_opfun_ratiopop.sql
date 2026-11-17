-- Tension structurelle sur l'activité funéraire, par département
-- Grain : dep (tous les départements, aucun filtre : le filtre se fait dans la dataviz)
-- Trois critères, chacun exposé en booléen :
--   1. crit_pop_agee        : population plus âgée que la moyenne, indice de structure par âge 2023 > 1
--                             (davantage de décès uniquement dus à l'âge de la population) ;
--   2. crit_charge_opfun    : surcharge des opérateurs : décès 2025 par opérateur au-delà du 3e quartile des
--                             départements (le quart des départements les plus chargés) ;
--   3. crit_surmortalite    : surmortalité significative à âge égal (SMR 2023 significativement > 1).
-- en_tension = les trois critères réunis.
-- statut : en tension (3 critères) / à étudier (exactement 2, quelle que soit la paire) /
--          non prioritaire (0 ou 1) / données insuffisantes (au moins un critère inconnu).
-- Années mélangées assumées : la structure par âge (recensement 2023) évolue lentement.

with

-- charge des opérateurs 2025 (département et région)
o as ( select * from {{ ref('marts_funefrance__dc_opfun_dep_2025') }}),
oreg as ( select * from {{ ref('marts_funefrance__dc_opfun_dep_region_2025') }}),

-- seuil du critère 2 : 3e quartile des départements (au-delà = le quart des départements les plus chargés)
seuil as ( select distinct percentile_cont(avg_dc_per_opfun, 0.75) over () as seuil_charge_q3 from o),

-- population totale, 65 ans et plus, 75 ans et plus (2023)
pop as ( select * from {{ ref('marts_funefrance__population_abov65_dep') }}),

-- indice de structure par âge 2023 (taux brut / taux standardisé)
r as ( select * from {{ ref('marts_funefrance__mortalite_dep_std_2023') }}),

-- SMR 2023 : surmortalité à âge égal, standardisation indirecte
smr as ( select * from {{ ref('marts_funefrance__smr_dep_2023') }}),

criteres as (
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
        round(seuil.seuil_charge_q3, 2) as seuil_charge_q3,
        o.avg_dc_per_opfun > seuil.seuil_charge_q3 as crit_charge_opfun,
        smr.significativite = 'surmortalité' as crit_surmortalite
    from o
    cross join seuil
    left join oreg using (dep)
    left join pop using (dep)
    left join r using (dep)
    left join smr using (dep)
)

select
    *,
    crit_pop_agee and crit_charge_opfun and crit_surmortalite as en_tension,
    case
        when crit_pop_agee is null or crit_charge_opfun is null or crit_surmortalite is null
            then 'données insuffisantes'
        when crit_pop_agee and crit_charge_opfun and crit_surmortalite then 'en tension'
        when (crit_pop_agee and crit_charge_opfun)
          or (crit_charge_opfun and crit_surmortalite)
          or (crit_pop_agee and crit_surmortalite) then 'à étudier'
        else 'non prioritaire'
    end as statut
from criteres
order by age_structure_2023 desc
