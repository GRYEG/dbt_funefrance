with

nvp as (
    select dep, age_gp, niveau_vie_median_eur, niveau_pauvrete_pct
    from {{ ref('marts_funefrance__nvie_pauvrete_2023') }}
    where age_gp in ('Y50T64', 'Y65T74', 'Y_GE75')),

pop as (
    select dep, age_gp, obs_value
    from {{ ref('marts_funefrance__recensement_2023') }}),

pauv_50 as (
    select
        dep,
        sum(nvp.niveau_pauvrete_pct * pop.obs_value) / sum(pop.obs_value) as pauvrete_50_pct,
        sum(nvp.niveau_vie_median_eur * pop.obs_value) / sum(pop.obs_value) as nvie_50_approx
    from nvp
    join pop using (dep, age_gp)
    group by dep),

mrt as (
    select * from {{ ref('marts_funefrance__mortalite_age_dep_2023') }}
    where age_gp in ('Y50T64', 'Y65T74', 'Y_GE75')),

poids_50 as (
    select
        age_gp,
        sum(obs_value) / sum(sum(obs_value)) over () as poids
    from mrt
    group by age_gp),

mort_50 as (
    select
        dep,
        sum(nb_deces_total) / sum(obs_value) * 1000 as taux_brut_50,
        sum(nb_deces_total / obs_value * 1000 * poids) as taux_std_50
    from mrt
    join poids_50 using (age_gp)
    group by dep)

select
    corr(m.taux_brut_50, p.pauvrete_50_pct) as corr_brut50_pauvrete50,
    corr(m.taux_brut_50 / m.taux_std_50, p.pauvrete_50_pct) as corr_ratio50_pauvrete50,
    corr(m.taux_brut_50, p.nvie_50_approx) as corr_brut50_nvie50,
    corr(m.taux_brut_50 / m.taux_std_50, p.nvie_50_approx) as corr_ratio50_nvie50
from mort_50 m
join pauv_50 p using (dep)
