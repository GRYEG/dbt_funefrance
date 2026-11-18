-- Taux de mortalité 2023 par département et tranche d'âge, pour 1000 habitants
-- Grain : dep × age_gp
-- Numérateur : décès ramenés au département de résidence ; dénominateur : population résidente (recensement).
--
-- Correction du lieu de décès : l'INSEE publie les décès domiciliés par département, mais pas par âge.
-- On répartit donc les décès domiciliés 2023 du département selon la structure par âge de ses décès
-- au lieu du décès : nb_deces_total = nb_deces_lieu × coef_domicile (cf. int_funefrance__deces_domicile_dep).
-- Hypothèse : les décès « exportés » vers un hôpital voisin ont la même structure par âge que les autres.
-- Sans cette correction, les départements dotés de grands hôpitaux (CHU) voient leurs taux gonflés.

with

dc as (
    select *
    from {{ ref('int_funefrance__deces_2023')}}),

coef as (
    select dep, coef_domicile
    from {{ ref('int_funefrance__deces_domicile_dep')}}
    where annee = 2023),

rc as (
    select *
    from {{ ref('int_funefrance__recensement_2023')}}),

-- on part du recensement (grille complète dep × age_gp) : une tranche sans décès
-- garde sa ligne avec 0 décès plutôt que de disparaître
base as (
    select
        rc.annee,
        rc.dep,
        rc.age_gp,
        rc.obs_value,
        coalesce(dc.nb_deces_total, 0) as nb_deces_lieu,
        coalesce(dc.nb_deces_total, 0) * coef.coef_domicile as nb_deces_total
    from rc
    left join dc on dc.dep = rc.dep and dc.age_gp = rc.age_gp
    left join coef on coef.dep = rc.dep)

select
    annee,
    dep,
    age_gp,
    obs_value,
    nb_deces_lieu,
    round(nb_deces_total, 1) as nb_deces_total,
    round((nb_deces_total / obs_value) * 1000, 2) as taux_brut_mortalite
from base
