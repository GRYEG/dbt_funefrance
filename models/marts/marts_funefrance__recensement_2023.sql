-- Population 2023 par département et tranche d'âge INSEE, avec la structure par âge
-- Grain : dep × age_gp
-- Source : recensement.population_agesex (âge détaillé), regroupé en tranches
-- identiques aux décès et à Filosofi.

with 

-- population par département et âge détaillé, tous sexes
-- départements à 2 chiffres uniquement : Corse (2A, 2B) et DOM (3 chiffres) écartés
base as (
    select
        TIME_PERIOD as annee,
        case
            when GEO in ('75','77','78','91','92','93','94','95') then 'IDF'
            else GEO
            end as dep,
        cast(regexp_extract(AGE, r'\d+') as INT64) as age,
        OBS_VALUE as obs_value
    from {{ source('recensement', 'population_agesex')}}
    where
        GEO_OBJECT = 'DEP' and 
        SEX = '_T' and
        AGE != '_T' and  
        regexp_contains(GEO, r'^\d{2}$')),

-- regroupement des âges détaillés en tranches INSEE (mêmes codes que décès et Filosofi)
agecat as (
    select
        annee,
        dep,
        age,
        case 
            when age < 18 then 'Y_LT18'
            when age >= 18 and age < 30 then 'Y18T29'
            when age >= 30 and age < 40 then 'Y30T39'
            when age >= 40 and age < 50 then 'Y40T49'
            when age >= 50 and age < 65 then 'Y50T64'
            when age >= 65 and age < 75 then 'Y65T74'
            when age >= 75 then 'Y_GE75'
            end as age_gp,
        obs_value
    from base b),

-- population par tranche, avec le libellé INSEE de la tranche
ag as (
    select
        ac.annee,
        ac.dep,
        ac.age_gp,
        mt.LIB_MOD as tranche_age,
        round(sum(ac.obs_value), 0) as obs_value
    from agecat ac
    left join {{ source('revenus_pauvrete', 'metadata')}} as mt on mt.COD_MOD = ac.age_gp
    group by annee, dep, age_gp, mt.LIB_MOD),

-- population totale du département, recopiée sur chaque tranche (fenêtre par dep)
sum_pop as (
    select *,
        sum(obs_value) over(partition by dep) as dep_population
    from ag),

-- région du département (indicatif), Île-de-France sous 'IDF'
dep_region as (select * from {{ ref('seed_funefrance__dep_region') }})

-- part de chaque tranche dans le département : la pyramide des âges du département
-- (≠ poids de référence de la standardisation, qui sont communs à tous les départements)
select
    sp.annee,
    dr.region,
    sp.dep,
    sp.age_gp,
    sp.tranche_age,
    sp.obs_value,
    sp.dep_population,
    round(sp.obs_value / sp.dep_population, 3) as ratio_trage_popdep
from sum_pop as sp
left join dep_region as dr using (dep)
