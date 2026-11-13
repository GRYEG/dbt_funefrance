with
deces as (Select * from {{ ref('int_funefrance__deces_dep') }})

select
    dep, 
    annee, 
    sum(nb_deces) as total_deces
from deces
group by annee, dep
order by annee, dep 