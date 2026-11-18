-- Taux de mortalité 2023 par département et tranche d'âge, pour 1000 habitants
-- Grain : dep × age_gp
-- Numérateur : décès domiciliés (département de résidence du défunt, cf. int_funefrance__deces_2023) ;
-- dénominateur : population résidente (recensement). Décès et population portent sur le même territoire.

with

dc as (
    select *
    from {{ ref('int_funefrance__deces_2023')}}),

rc as (
    select *
    from {{ ref('int_funefrance__recensement_2023')}})

-- on part du recensement (grille complète dep × age_gp) : une tranche sans décès
-- garde sa ligne avec 0 décès plutôt que de disparaître
select
    rc.annee,
    rc.dep,
    rc.age_gp,
    rc.obs_value,
    round(coalesce(dc.nb_deces_total, 0), 1) as nb_deces_total,
    round((coalesce(dc.nb_deces_total, 0) / rc.obs_value) * 1000, 2) as taux_brut_mortalite
from rc
left join dc on dc.dep = rc.dep and dc.age_gp = rc.age_gp
