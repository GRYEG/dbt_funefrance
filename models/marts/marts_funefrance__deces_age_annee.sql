with
deces as (Select * from {{ ref('int_funefrance__deces_dep') }})

select
    age_category, 
    annee, 
    sum(nb_deces) as total_deces
from deces
group by annee, age_category
order by annee, age_category desc