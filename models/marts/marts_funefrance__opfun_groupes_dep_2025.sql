-- Opérateurs de pompes funèbres par département, 2025 : grands groupes / réseaux d'indépendants / indépendants
-- Grain : dep
-- Source : référentiel rapprochement (colonne groupe renseignée pour les agences des réseaux)
-- Même filtre et même dédoublonnage que int_funefrance__opfun_dep_2025 : nb_opfun est identique.
--   groupe       : OGF (PFG, Roblot, Dignité Funéraire, Pompes Funèbres de France…), Funecap (Roc Eclerc,
--                  France Obsèques, Rebillon), Funéplus
--   reseau_indep : réseaux et coopératives d'entreprises indépendantes (Le Choix Funéraire, Funéris,
--                  Philae, L'Autre Rive) : l'enseigne est partagée, le capital reste indépendant
--   independant  : aucune appartenance à un réseau connu
-- Limite : les franchisés (Roc Eclerc notamment) sont comptés dans leur groupe.

with
opfun as (
    select * from {{ ref('stg_funefrance__opfun_dep_2025') }}
    where categorie like '%pompes funèbres%'),

dedup as (
    select * from opfun
    where precision_geo in ('adresse', 'rue')
    qualify row_number() over (partition by adresse_ban, code_postal order by nb_sources desc) = 1

    union all

    select * from opfun
    where precision_geo not in ('adresse', 'rue') or precision_geo is null),

typo as (
    select
        dep,
        case
            when groupe in ('OGF', 'Pompes Funèbres de France (OGF)', 'Funecap', 'Funéplus') then 'groupe'
            when groupe is not null then 'reseau_indep'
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
