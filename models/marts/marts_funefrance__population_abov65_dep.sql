-- Population âgée par département, 2023 : 65 ans et plus (vague du papy-boom, générations
-- 1946-1964) et 75 ans et plus (âges où se concentrent aujourd'hui les décès)
-- Grain : dep
-- Source : marts_funefrance__recensement_2023 (tranches INSEE Y65T74, Y_GE75)

with
recensement as (select * from {{ ref('marts_funefrance__recensement_2023') }}),

pop as (
    select
        annee,
        region,
        dep,
        dep_population,
        sum(if(age_gp in ('Y65T74', 'Y_GE75'), obs_value, 0)) as pop_abov_65yo,
        sum(if(age_gp = 'Y_GE75', obs_value, 0)) as pop_abov_75yo
    from recensement
    group by annee, region, dep, dep_population)

select
    annee,
    region,
    dep,
    dep_population,
    pop_abov_65yo,
    round(100 * pop_abov_65yo / dep_population, 2) as pct_abov_65yo,
    pop_abov_75yo,
    round(100 * pop_abov_75yo / dep_population, 2) as pct_abov_75yo
from pop
order by region, dep
