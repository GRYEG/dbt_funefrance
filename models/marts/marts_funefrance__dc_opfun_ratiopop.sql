with 

o as (
    select *,
        percentile_cont(avg_dc_per_opfun, 0.5) over() as median_dc_opfun,
        avg(avg_dc_per_opfun) over() as global_avg
    from {{ ref('marts_funefrance__dc_opfun_2025')}}),

r as (select * from {{ ref('marts_funefrance__mortalite_dep_std_2023')}}),
cr as (select * from {{ ref('marts_funefrance__cremations_dep')}} where annee = 2024)

select 
    dep,
    o.nb_opfun as nb_opfun_2025,
    -- rajouter part des crémations (Sophie)
    cr.nb_crematoriums as nb_crematoriums_2024,
    o.avg_dc_per_opfun as avg_dc_opfun_2025,
    r.ratio as age_structure_2023 -- répond à la question : « combien de décès en plus ce département a-t-il parce que sa population est âgée ? »
    -- rajouter SMR (Jason)
from o 
join r using (dep)
left join cr using (dep)
where r.ratio > 1 and o.avg_dc_per_opfun > o.global_avg
order by r.ratio desc