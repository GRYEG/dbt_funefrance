-- Crémations et crématoriums par région et par année, 2007-2024
-- Grain : region × annee
-- Somme des départements de la région (valeurs déjà arbitrées CNOF / FFC dans marts_funefrance__cremations_dep).
-- Attention : un département sans donnée (NULL) est ignoré par sum(), voir nb_dep_avec_donnees.

with
cremations as (select * from {{ ref('marts_funefrance__cremations_dep') }}),
dep_region as (select * from {{ ref('seed_funefrance__dep_region') }}),

-- nombre de départements par région (l'Île-de-France compte pour 1, regroupée sous 'IDF')
nb_dep_region as (
    select
        region,
        count(*) as nb_dep_region
    from dep_region
    group by region
)

select
    dr.region,
    c.annee,
    sum(c.nb_cremations) as nb_cremations,
    sum(c.nb_crematoriums) as nb_crematoriums,
    count(c.nb_cremations) as nb_dep_avec_donnees,   -- count(colonne) ignore les NULL
    n.nb_dep_region
from cremations as c
left join dep_region as dr on c.dep = dr.dep
left join nb_dep_region as n on dr.region = n.region
group by dr.region, c.annee, n.nb_dep_region
order by dr.region, c.annee desc
