-- Taux de crémation (crémations / décès) par région, cumulé sur 2007-2024
-- Grain : region
-- Calcul au niveau département puis regroupement par région : seuls les couples dep × annee
-- disposant à la fois des crémations et des décès sont comptés, pour que numérateur et
-- dénominateur portent sur les mêmes départements et les mêmes années.

with
deces as (select * from {{ ref('marts_funefrance__deces_dep_annee') }}),
crema as (select * from {{ ref('marts_funefrance__cremations_dep') }}),
dep_region as (select * from {{ ref('seed_funefrance__dep_region')}})

select
    dr.region,
    sum(c.nb_cremations) as nb_cremations,
    sum(d.total_deces) as nb_deces,
    round(100 * safe_divide(sum(c.nb_cremations), sum(d.total_deces)), 2) as taux_cremation_pct
from crema as c
left join deces as d on c.dep = d.dep and c.annee = d.annee
left join dep_region as dr on c.dep = dr.dep
where c.nb_cremations is not null and d.total_deces is not null
group by dr.region
order by dr.region
