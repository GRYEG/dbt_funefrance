with
deces as (select * from {{ ref('marts_funefrance__deces_dep_annee') }}),
crema as (select * from {{ ref('marts_funefrance__cremations_dep') }})

select
    c.annee,
    sum(c.nb_cremations) as nb_cremations,
    sum(d.total_deces) as nb_deces,
    round(100 * safe_divide(sum(c.nb_cremations), sum(d.total_deces)), 2) as taux_cremation_pct
from crema as c
left join deces as d on c.dep = d.dep and c.annee = d.annee
where c.nb_cremations is not null and d.total_deces is not null
group by c.annee
order by c.annee