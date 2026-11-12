with 

dc as (
    select *
    from {{ ref('int_funefrance__deces_2023')}}),

rc as (
    select *
    from {{ ref('marts_funefrance__recensement_2023')}})

select 
    rc.annee,
    rc.dep,
    rc.age_gp,
    rc.obs_value,
    coalesce(dc.nb_deces_total, 0) as nb_deces_total,
    round((dc.nb_deces_total / rc.obs_value) * 1000,2) as taux_brut_mortalite
from rc 
left join dc on dc.dep = rc.dep and dc.age_gp = rc.age_gp