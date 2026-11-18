-- Décès et opérateurs de pompes funèbres par région, 2025
-- Grain : région
-- avg_dc_per_opfun = décès par opérateur : indicateur de charge (ne tient pas compte
-- de la taille des opérateurs).

with 
opfun as (select * from {{ ref('int_funefrance__opfun_dep_2025')}}),

-- décès 2025 au département de résidence du défunt (et non au lieu du décès : cf. int_funefrance__deces_domicile_dep)
dc as (
    select
        annee,
        dep,
        nb_deces_domicile as nb_dc
    from {{ ref('int_funefrance__deces_domicile_dep')}}
    where annee = 2025),

dep_region as (select * from {{ ref('seed_funefrance__dep_region')}})

select
    d.annee,
    dr.region,
    sum(o.nb_opfun) as nb_opfun,
    sum(d.nb_dc) as nb_dc,
    -- ratio calculé sur les totaux de la région, pas moyenne des ratios départementaux
    round(safe_divide(sum(d.nb_dc), sum(o.nb_opfun)), 2) as avg_dc_per_opfun
from dc d
left join opfun o on d.dep = o.dep
left join dep_region dr on d.dep = dr.dep
group by d.annee, dr.region
order by dr.region