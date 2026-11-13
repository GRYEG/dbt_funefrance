-- Décès et opérateurs de pompes funèbres par département, 2025
-- Grain : dep
-- avg_dc_per_opfun = décès par opérateur : indicateur de charge (ne tient pas compte
-- de la taille des opérateurs).

with 
opfun as (select * from {{ ref('int_funefrance__opfun_dep_2025')}}),

dc as (
    select 
        annee,
        dep,
        sum(nb_deces) as nb_dc
    from {{ ref('int_funefrance__deces_dep')}}
    where annee = 2025
    group by annee, dep)

select
    d.annee,
    d.dep,
    o.nb_opfun,
    d.nb_dc,
    round(safe_divide(d.nb_dc, o.nb_opfun), 2) as avg_dc_per_opfun
from dc d
left join opfun o on d.dep = o.dep