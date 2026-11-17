-- Part de chaque tranche d'âge dans la population 2023, en %
-- Grain : age_gp
-- France métropolitaine hors Corse (tous départements réunis).
with
recensement as (select * from {{ ref('marts_funefrance__recensement_2023') }})

select
    age_gp,
    tranche_age,
    sum(obs_value) as population,
    -- population de la tranche / population totale de toutes les tranches
    round(100 * sum(obs_value) / sum(sum(obs_value)) over (), 2) as pct_population
from recensement
group by age_gp, tranche_age
order by age_gp
