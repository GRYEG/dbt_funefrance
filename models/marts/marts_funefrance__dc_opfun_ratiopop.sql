-- Départements en « tension structurelle » sur l'activité funéraire
-- Grain : dep (uniquement les départements retenus par le filtre)
-- Un département est retenu s'il cumule :
--   1. une population plus âgée que la moyenne : indice de structure par âge 2023 > 1
--      (davantage de décès uniquement dus à l'âge de la population) ;
--   2. une charge par opérateur supérieure à la moyenne : décès 2025 par opérateur de
--      pompes funèbres > moyenne simple des départements (non pondérée) ;
--   3. une surmortalité significative à âge égal : SMR 2023 significativement > 1.
-- Le critère 3 écarte les départements dont la charge s'explique seulement par l'âge
-- de la population (age_structure_2023) et non par une surmortalité (smr_2023).
-- Années mélangées assumées : la structure par âge (recensement 2023) évolue lentement.

with

-- charge des opérateurs 2025, avec la moyenne des départements comme seuil
o as (
    select *,
        avg(avg_dc_per_opfun) over () as moyenne_dc_opfun
    from {{ ref('marts_funefrance__dc_opfun_dep_2025') }}),

-- indice de structure par âge 2023 (taux brut / taux standardisé)
r as (
    select * from {{ ref('marts_funefrance__mortalite_dep_std_2023') }}),

-- crématoriums en 2024 (dernière année disponible)
cr as (
    select * from {{ ref('marts_funefrance__cremations_dep') }}
    where annee = 2024),

-- taux de crémation (Sophie), cumulé sur 2007-2024
tx as (
    select * from {{ ref('marts_funefrance__ratio_cremations_deces_dep') }}),

-- SMR 2023 (Jason) : surmortalité à âge égal, standardisation indirecte
smr as (
    select * from {{ ref('marts_funefrance__smr_dep_2023') }})

select
    dep,
    o.nb_opfun                  as nb_opfun_2025,
    o.nb_dc                     as nb_dc_2025,
    o.avg_dc_per_opfun          as avg_dc_opfun_2025,
    round(o.moyenne_dc_opfun, 2) as moyenne_dc_opfun_2025,
    cr.nb_crematoriums          as nb_crematoriums_2024,
    tx.taux_cremation_pct,
    -- combien de décès en plus ce département a-t-il parce que sa population est âgée ?
    r.ratio                     as age_structure_2023,
    -- meurt-on plus ici qu'ailleurs, à âge égal ? (> 1 = surmortalité)
    smr.smr                     as smr_2023,
    smr.significativite         as smr_significativite
from o
join r using (dep)
left join cr using (dep)
left join tx using (dep)
left join smr using (dep)
where
    r.ratio > 1
    and smr.significativite = 'surmortalité'
    and o.avg_dc_per_opfun > o.moyenne_dc_opfun
order by r.ratio desc
