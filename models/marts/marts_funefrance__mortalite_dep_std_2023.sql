with

m as (
    select * from {{ ref('marts_funefrance__mortalite_age_dep_2023') }}),

poids as (
    select
        age_gp,
        sum(obs_value) / sum(sum(obs_value)) over () as poids
    from m
    group by age_gp),

ag as (
    select
        m.dep,
        round(sum(m.nb_deces_total) / sum(m.obs_value) * 1000, 2) as taux_brut,
        round(sum(m.taux_brut_mortalite * p.poids), 2) as taux_std
    from m
    join poids p using (age_gp)
    group by m.dep)

select *,
    round(taux_brut / taux_std, 2) as ratio
from ag