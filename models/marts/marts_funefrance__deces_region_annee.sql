-- Décès par région (lieu du décès) et par année, 1980-2025
-- Grain : region × annee
-- Régions issues du seed seed_funefrance__dep_region (12 régions, métropole hors Corse)

with
deces as (Select * from {{ ref('int_funefrance__deces_dep') }}),
dep_region as (Select * from {{ ref('seed_funefrance__dep_region')}})

select
    dr.region, 
    d.annee, 
    sum(d.nb_deces) as total_deces
from deces d
left join dep_region dr on d.dep = dr.dep
group by d.annee, dr.region
order by d.annee, dr.region 