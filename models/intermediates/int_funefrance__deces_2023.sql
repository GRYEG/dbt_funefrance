-- Décès 2023 par département du lieu de décès et tranche d'âge INSEE
-- Grain : dep × age_gp
-- Tranches identiques au recensement et à Filosofi (Y_LT18 ... Y_GE75) pour permettre
-- le calcul des taux de mortalité par âge.

with 

base as (
    select 
        extract(year from date_deces) as annee,
        dep,
        sexe,
        case 
            when age_deces < 18 then 'Y_LT18'
            when age_deces >= 18 and age_deces < 30 then 'Y18T29'
            when age_deces >= 30 and age_deces < 40 then 'Y30T39'
            when age_deces >= 40 and age_deces < 50 then 'Y40T49'
            when age_deces >= 50 and age_deces < 65 then 'Y50T64'
            when age_deces >= 65 and age_deces < 75 then 'Y65T74'
            when age_deces >= 75 then 'Y_GE75'
            end as age_gp
    from {{ ref('stg_funefrance__deces')}}
    where extract(year from date_deces) = 2023)

-- ventilation par sexe (codé M / F dans le staging) et total
select
    annee,
    dep,
    age_gp,
    sum(case when sexe = 'M' then 1 else 0 end) as nb_deces_m,
    sum(case when sexe = 'F' then 1 else 0 end) as nb_deces_f,
    count(*) as nb_deces_total
from base
group by annee, dep, age_gp