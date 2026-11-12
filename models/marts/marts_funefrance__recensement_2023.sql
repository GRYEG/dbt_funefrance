with 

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

sum_pop as (
    select *,
        sum(obs_value) over(partition by dep) as dep_population
    from ag)

select *,
    round(obs_value / dep_population, 3) as ratio_trage_popdep
from sum_pop
