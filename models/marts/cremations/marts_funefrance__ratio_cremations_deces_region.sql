-- Taux de crémation (crémations / décès) par région et par année, 2007-2024
-- Grain : region × annee
-- Numérateur : toutes les crémations réalisées dans les crématoriums de la région.
-- Dénominateur : tous les décès de la région (lieu du décès), y compris les départements
-- sans crématorium (43, 46, 48, 90) ou sans crématorium encore ouvert cette année-là :
-- leurs défunts sont incinérés chez un voisin de la même région, il faut donc les compter.
-- À l'échelle régionale, les échanges entre départements se compensent en grande partie.

with
deces as (select * from {{ ref('marts_funefrance__deces_dep_annee') }}),
crema as (select * from {{ ref('marts_funefrance__cremations_dep') }}),
dep_region as (select * from {{ ref('seed_funefrance__dep_region') }}),

deces_region as (
    select
        dr.region,
        d.annee,
        sum(d.total_deces) as nb_deces
    from deces as d
    join dep_region as dr on d.dep = dr.dep
    where d.annee between 2007 and 2024
    group by dr.region, d.annee),

cremations_region as (
    select
        dr.region,
        c.annee,
        sum(c.nb_cremations) as nb_cremations    -- sum() ignore les NULL (pas de crématorium cette année-là)
    from crema as c
    join dep_region as dr on c.dep = dr.dep
    group by dr.region, c.annee)

select
    d.region,
    d.annee,
    coalesce(c.nb_cremations, 0) as nb_cremations,
    d.nb_deces,
    round(100 * safe_divide(coalesce(c.nb_cremations, 0), d.nb_deces), 2) as taux_cremation_pct
from deces_region as d
left join cremations_region as c on c.region = d.region and c.annee = d.annee
order by d.region, d.annee
