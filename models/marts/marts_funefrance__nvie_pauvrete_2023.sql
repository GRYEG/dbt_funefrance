-- Niveau de vie médian et taux de pauvreté 2023 par département et tranche d'âge
-- Grain : dep × age_gp (age_gp = '_T' : ensemble de la population)
-- Source : INSEE Filosofi (MED_SL = niveau de vie médian, PR_MD60 = taux de pauvreté à 60 %)

with 

nvie as (
    select
        TIME_PERIOD as time_period,
        cast(GEO as string) as geo,
        GEO_OBJECT as geo_object,
        AGE_GP as age_gp,
        SEX as sex,
        OBS_VALUE as niveau_vie_median_eur
    from {{ source('revenus_pauvrete', 'niveau_vie_pauvrete')}}
    where 
        FILOSOFI_MEASURE = 'MED_SL' and 
        SEX = '_T' and 
        GEO_OBJECT = 'DEP'),

pauv as (
    select 
        TIME_PERIOD as time_period,
        cast(GEO as string) as geo,
        GEO_OBJECT as geo_object,
        AGE_GP as age_gp,
        SEX as sex,
        OBS_VALUE as niveau_pauvrete_pct
    from {{ source('revenus_pauvrete', 'niveau_vie_pauvrete')}}
    where 
        FILOSOFI_MEASURE = 'PR_MD60' and 
        SEX = '_T' and 
        GEO_OBJECT = 'DEP'),

ag as (
    select 
        v.time_period,
        -- Île-de-France regroupée sous 'IDF'
        case
            when v.geo in ('75','77','78','91','92','93','94','95') then 'IDF'
            else v.geo
        end as dep,
        v.age_gp,
        v.niveau_vie_median_eur,
        pv.niveau_pauvrete_pct
    from nvie v
    join pauv pv on pv.geo = v.geo and pv.age_gp = v.age_gp and pv.time_period = v.time_period
    -- départements à 2 chiffres uniquement : DOM-TOM (974) et Corse (2A, 2B) écartés
    where regexp_contains(v.geo, r'^\d{2}$')),

ag_idf as (
    -- moyenne simple des départements d'IDF (non pondérée par la population)
    select
        time_period,
        dep,
        age_gp,
        round(avg(niveau_vie_median_eur),2) as niveau_vie_median_eur,
        round(avg(niveau_pauvrete_pct),2) as niveau_pauvrete_pct
    from ag
    group by time_period, dep, age_gp),

agecat as (
    select
        COD_MOD as age_gp,
        LIB_MOD as tranche_age,
    from {{ source('revenus_pauvrete', 'metadata')}}
    -- '_T' (Total) conservé : valeur INSEE pour l'ensemble de la population du département
    where LIB_VAR = "Tranche d'âge")

select 
    ag.time_period,
    ag.dep,
    ag.age_gp,
    ac.tranche_age,
    ag.niveau_vie_median_eur,
    ag.niveau_pauvrete_pct
from ag_idf ag
join agecat ac on ac.age_gp = ag.age_gp