-- Total national (métropole hors Corse) des crémations et crématoriums par année
-- Grain : annee

with 
crema as (select * from {{ ref('marts_funefrance__cremations_dep')}})

select 
    annee,
    sum(nb_cremations) as nb_cremations,
    sum(nb_crematoriums) as nb_crematoriums
from crema 
group by annee
order by annee desc