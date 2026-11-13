with
deces as (Select * from {{ ref('int_funefrance__deces_dep') }})

select
    annee, 
    sexe,
    sum(nb_deces) as total_deces
from deces
group by annee, sexe
order by annee, sexe 