-- Opérateurs de pompes funèbres par département, 2025 : grands groupes / réseaux d'indépendants / indépendants
-- Grain : dep
-- Source : liste nationale DGCL (stg_funefrance__opfun_dgcl), établissements habilités pour l'organisation
-- des obsèques, hors régies. Appartenance déduite de la raison sociale.
--   groupe       : OGF (PFG, Roblot, Dignité Funéraire, Pompes Funèbres de France, Henri de Borniol),
--                  Funecap (Roc Eclerc, France Obsèques, Rebillon), Funéplus
--   reseau_indep : réseaux et coopératives d'entreprises indépendantes (Le Choix Funéraire, Funéris,
--                  Philae, L'Autre Rive) : l'enseigne est partagée, le capital reste indépendant
--   independant  : aucune appartenance reconnue dans la raison sociale
-- Limites : un franchisé qui n'affiche pas l'enseigne dans sa raison sociale est compté indépendant
-- (part des groupes sous-estimée) ; dans les départements corrigés par une liste préfectorale
-- (cf. int_funefrance__opfun_dep_2025), les parts sont calculées sur la liste DGCL, incomplète.

with
dedup as (
    select * from {{ ref('stg_funefrance__opfun_dgcl') }}
    where organise_obseques and not regie),

typo as (
    select
        dep,
        case
            when regexp_contains(upper(raison_sociale),
                r'OGF|PFG|FUNEBRES GENERALES|FUNÈBRES GÉNÉRALES|ROBLOT|DIGNIT|POMPES FUN[EÈ]BRES DE FRANCE|BORNIOL|FUNECAP|ROC.?[EÉ]CLERC|FRANCE OBS[EÈ]QUES|REBILLON|FUN[EÉ]PLUS')
                then 'groupe'
            when regexp_contains(upper(raison_sociale), r"CHOIX FUN|FUN[EÉ]RIS|PHILAE|AUTRE RIVE")
                then 'reseau_indep'
            else 'independant'
        end as type_opfun
    from dedup),

sd as (select * from {{ ref('seed_funefrance__dep_region') }}),

ag as (
    select
        dep,
        count(*) as nb_opfun,
        countif(type_opfun = 'groupe') as nb_groupe,
        countif(type_opfun = 'reseau_indep') as nb_reseau_indep,
        countif(type_opfun = 'independant') as nb_independant
    from typo
    group by dep)

select
    2025 as annee,
    sd.region,
    ag.dep,
    ag.nb_opfun,
    ag.nb_groupe,
    ag.nb_reseau_indep,
    ag.nb_independant,
    round(100 * ag.nb_groupe / ag.nb_opfun, 1) as pct_groupe,
    round(100 * ag.nb_reseau_indep / ag.nb_opfun, 1) as pct_reseau_indep,
    round(100 * ag.nb_independant / ag.nb_opfun, 1) as pct_independant,
    -- indépendants au sens large : capital indépendant, avec ou sans enseigne commune
    round(100 * (ag.nb_reseau_indep + ag.nb_independant) / ag.nb_opfun, 1) as pct_independant_large
from ag
left join sd using (dep)
order by pct_groupe desc
