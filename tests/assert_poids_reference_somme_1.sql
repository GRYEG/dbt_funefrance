-- Poids de la population de référence (standardisation directe sur l'âge)
-- Les poids sont recalculés comme dans marts_funefrance__mortalite_dep_std_2023
-- (périmètre 'ensemble') et marts_funefrance__corr_nvie_mortalite_dep_2023 ('50_ans_et_plus').
-- Pour chaque périmètre, on vérifie :
--   - que la somme des poids vaut 1 (à 1e-9 près) ;
--   - que toutes les tranches d'âge attendues sont présentes (7 et 3) ;
--   - qu'aucun poids n'est nul ou négatif.
-- Le test échoue (renvoie des lignes) si l'une de ces conditions n'est pas respectée.

with

m as (
    select * from {{ ref('marts_funefrance__mortalite_age_dep_2023') }}),

poids_ensemble as (
    select
        'ensemble' as perimetre,
        age_gp,
        sum(obs_value) / sum(sum(obs_value)) over () as poids
    from m
    group by age_gp),

poids_50 as (
    select
        '50_ans_et_plus' as perimetre,
        age_gp,
        sum(obs_value) / sum(sum(obs_value)) over () as poids
    from m
    where age_gp in ('Y50T64', 'Y65T74', 'Y_GE75')
    group by age_gp),

-- CTE nommée différemment de la colonne 'poids' : en BigQuery, sum(poids)
-- désignerait sinon la ligne entière de la CTE (STRUCT) et non la colonne
tous_poids as (
    select * from poids_ensemble
    union all
    select * from poids_50),

controle as (
    select
        perimetre,
        sum(poids)        as somme_poids,
        count(*)          as nb_tranches,
        countif(poids <= 0 or poids is null) as nb_poids_invalides
    from tous_poids
    group by perimetre)

select *
from controle
where abs(somme_poids - 1) > 1e-9
   or nb_poids_invalides > 0
   or (perimetre = 'ensemble'       and nb_tranches != 7)
   or (perimetre = '50_ans_et_plus' and nb_tranches != 3)
