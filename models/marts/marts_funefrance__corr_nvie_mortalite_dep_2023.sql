-- Corrélations entre mortalité et niveau de vie / pauvreté par département, 2023
-- une ligne par périmètre de population : 'ensemble' (tous âges) et '50_ans_et_plus'
-- brut  : taux de mortalité observé (contient l'effet de la structure par âge)
-- std   : taux standardisé sur l'âge (mortalité à âge égal)
-- ratio : brut / std (pur effet de structure par âge)
-- smr   : décès observés / décès attendus (standardisation indirecte, surmortalité à âge égal)

with

------------------------------------------------------------------
-- Périmètre 1 : ensemble de la population
------------------------------------------------------------------

nvp_ens as (
    -- valeurs INSEE '_T' : vrai niveau de vie médian et vrai taux de pauvreté du département
    select dep, niveau_vie_median_eur as nvie, niveau_pauvrete_pct as pauvrete
    from {{ ref('marts_funefrance__nvie_pauvrete_2023') }}
    where age_gp = '_T'),

mort_ens as (
    select dep, taux_brut, taux_std
    from {{ ref('marts_funefrance__mortalite_dep_std_2023') }}),

smr_ens as (
    select dep, smr
    from {{ ref('marts_funefrance__smr_dep_2023') }}),

------------------------------------------------------------------
-- Périmètre 2 : 50 ans et plus
------------------------------------------------------------------

nvp_50 as (
    select dep, age_gp, niveau_vie_median_eur, niveau_pauvrete_pct
    from {{ ref('marts_funefrance__nvie_pauvrete_2023') }}
    where age_gp in ('Y50T64', 'Y65T74', 'Y_GE75')),

pop as (
    select dep, age_gp, obs_value
    from {{ ref('marts_funefrance__recensement_2023') }}),

nvp_50_dep as (
    -- moyennes pondérées par la population de chaque tranche
    -- exact pour le taux de pauvreté, approximation pour le niveau de vie médian
    select
        dep,
        sum(nvp_50.niveau_vie_median_eur * pop.obs_value) / sum(pop.obs_value) as nvie,
        sum(nvp_50.niveau_pauvrete_pct * pop.obs_value) / sum(pop.obs_value) as pauvrete
    from nvp_50
    join pop using (dep, age_gp)
    group by dep),

mrt_50 as (
    select * from {{ ref('marts_funefrance__mortalite_age_dep_2023') }}
    where age_gp in ('Y50T64', 'Y65T74', 'Y_GE75')),

poids_50 as (
    -- structure par âge de référence des 50 ans et plus (métropole hors Corse)
    select
        age_gp,
        sum(obs_value) / sum(sum(obs_value)) over () as poids
    from mrt_50
    group by age_gp),

taux_ref_50 as (
    -- taux de mortalité de référence par tranche (métropole hors Corse), pour le SMR
    select
        age_gp,
        sum(nb_deces_total) / sum(obs_value) as taux_ref
    from mrt_50
    group by age_gp),

mort_50 as (
    select
        dep,
        sum(nb_deces_total) / sum(obs_value) * 1000 as taux_brut,
        sum(nb_deces_total / obs_value * 1000 * poids) as taux_std,
        -- SMR des 50 ans et plus : même méthode que marts_funefrance__smr_dep_2023, restreinte aux 50+
        sum(nb_deces_total) / sum(obs_value * taux_ref) as smr
    from mrt_50
    join poids_50 using (age_gp)
    join taux_ref_50 using (age_gp)
    group by dep),

------------------------------------------------------------------
-- Assemblage : mêmes colonnes pour les deux périmètres
------------------------------------------------------------------

base as (
    select 'ensemble' as perimetre, dep, m.taux_brut, m.taux_std, s.smr, n.nvie, n.pauvrete
    from mort_ens m
    join smr_ens s using (dep)
    join nvp_ens n using (dep)

    union all

    select '50_ans_et_plus' as perimetre, dep, m.taux_brut, m.taux_std, m.smr, n.nvie, n.pauvrete
    from mort_50 m
    join nvp_50_dep n using (dep))

select
    perimetre,
    count(*) as nb_dep,
    round(corr(taux_std, pauvrete), 2)              as corr_std_pauvrete,
    round(corr(taux_std, nvie), 2)                  as corr_std_nvie,
    round(corr(smr, pauvrete), 2)                   as corr_smr_pauvrete,
    round(corr(smr, nvie), 2)                       as corr_smr_nvie,
    round(corr(taux_brut, pauvrete), 2)             as corr_brut_pauvrete,
    round(corr(taux_brut, nvie), 2)                 as corr_brut_nvie,
    round(corr(taux_brut / taux_std, pauvrete), 2)  as corr_ratio_pauvrete,
    round(corr(taux_brut / taux_std, nvie), 2)      as corr_ratio_nvie
from base
group by perimetre
order by perimetre desc
