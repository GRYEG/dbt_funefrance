-- Charge des opérateurs de pompes funèbres en 2040, par département, à offre constante
-- Grain : dep (France métropolitaine hors Corse, Île-de-France regroupée)
--
-- Méthode (scénario central : moitié de la tendance de mortalité) :
--   1. décès attendus = Σ population projetée du département (sexe × tranche de 5 ans) × taux national
--      projeté : la structure par âge du département, et son vieillissement d'ici 2040, sont pris en compte ;
--   2. coefficient de calage = décès observés 2025 / décès attendus 2025 : il capte ce qui n'est pas l'âge
--      (surmortalité, décès comptés au lieu du décès : hôpitaux, EHPAD) et on le suppose stable ;
--   3. décès 2040 = décès attendus 2040 × coefficient de calage ;
--   4. charge 2040 = décès 2040 / opérateurs 2025 (offre constante : « si rien ne bouge ») ;
--   5. progression de la charge 2025 -> 2040, par département et sur les totaux de la région.
-- Tension 2040 : mêmes trois critères qu'en 2025 (cf. marts_funefrance__dc_opfun_ratiopop)
--   crit_pop_agee_2040     : indice de structure par âge 2040 > 1, recalculé sur la population projetée
--                            (décès attendus du département / décès qu'il aurait avec le taux brut national) ;
--   crit_surmortalite_2023 : SMR 2023 significativement > 1, supposé stable (hypothèse) ;
--   crit_charge_2040       : charge 2040 au-delà du seuil de surcharge de 2025 (3e quartile des départements
--                            en 2025, lu dans ratiopop) : seuil fixe, la capacité d'aujourd'hui sert de référence.
-- statut_2040 : mêmes modalités que statut dans marts_funefrance__dc_opfun_ratiopop.

with
pop as (
    select dep, annee, sexe, age5, sum(population) as population
    from {{ ref('stg_funefrance__projection_population') }}
    where annee in (2025, 2040)
    group by dep, annee, sexe, age5),

taux as (select * from {{ ref('int_funefrance__taux_mortalite_projetes') }}),

attendus as (
    select
        dep,
        sum(if(annee = 2025, population * taux_demi_tendance, 0)) as attendus_2025,
        sum(if(annee = 2040, population * taux_demi_tendance, 0)) as attendus_2040,
        sum(if(annee = 2040, population, 0)) as pop_2040
    from pop
    join taux using (annee, sexe, age5)
    group by dep),

-- taux brut national 2040 (tous départements) : référence de l'indice de structure par âge
nat as (select sum(attendus_2040) / sum(pop_2040) as taux_brut_nat_2040 from attendus),

o as (select * from {{ ref('marts_funefrance__dc_opfun_dep_2025') }}),

t as (
    select dep, region, crit_pop_agee, crit_surmortalite, crit_charge_opfun, en_tension, statut, seuil_charge_q3
    from {{ ref('marts_funefrance__dc_opfun_ratiopop') }}),

proj as (
    select
        o.dep,
        o.nb_opfun,
        o.nb_dc as nb_dc_2025,
        o.avg_dc_per_opfun as avg_dc_opfun_2025,
        o.nb_dc / a.attendus_2025 as coef_calage,
        a.attendus_2040 * o.nb_dc / a.attendus_2025 as nb_dc_2040,
        -- indice de structure par âge 2040 : > 1 = plus de décès du seul fait de l'âge de la population
        (a.attendus_2040 / a.pop_2040) / nat.taux_brut_nat_2040 as age_structure_2040
    from o
    join attendus a using (dep)
    cross join nat),

-- critère de charge 2040 : au-delà du seuil de surcharge de 2025 (seuil fixe)
proj_q3 as (
    select
        proj.*,
        proj.nb_dc_2040 / proj.nb_opfun > t.seuil_charge_q3 as crit_charge_2040
    from proj
    join t using (dep))

select
    proj.dep,
    t.region,
    proj.nb_opfun as nb_opfun_2025,
    proj.nb_dc_2025,
    cast(round(proj.nb_dc_2040) as int64) as nb_dc_2040,
    -- à offre constante, la charge progresse comme les décès
    round(100 * (proj.nb_dc_2040 / proj.nb_dc_2025 - 1), 1) as evol_charge_pct,
    round(proj.coef_calage, 3) as coef_calage,
    proj.avg_dc_opfun_2025,
    round(proj.nb_dc_2040 / proj.nb_opfun, 2) as avg_dc_opfun_2040,
    -- même mesure sur les totaux de la région : lisse le biais du lieu de décès (hôpital du département voisin)
    round(sum(proj.nb_dc_2025) over w / sum(proj.nb_opfun) over w, 2) as reg_avg_dc_opfun_2025,
    round(sum(proj.nb_dc_2040) over w / sum(proj.nb_opfun) over w, 2) as reg_avg_dc_opfun_2040,
    round(100 * (sum(proj.nb_dc_2040) over w / sum(proj.nb_dc_2025) over w - 1), 1) as reg_evol_charge_pct,
    round(proj.age_structure_2040, 2) as age_structure_2040,
    -- critères 2025 (rappel)
    t.crit_pop_agee as crit_pop_agee_2023,
    t.crit_surmortalite as crit_surmortalite_2023,
    t.crit_charge_opfun as crit_charge_2025,
    t.en_tension as en_tension_2025,
    t.statut as statut_2025,
    t.seuil_charge_q3,
    -- critères 2040
    proj.age_structure_2040 > 1 as crit_pop_agee_2040,
    crit_charge_2040,
    proj.age_structure_2040 > 1 and t.crit_surmortalite and crit_charge_2040 as en_tension_2040,
    case
        when proj.age_structure_2040 is null or t.crit_surmortalite is null then 'données insuffisantes'
        when (cast(proj.age_structure_2040 > 1 as int64) + cast(t.crit_surmortalite as int64)
              + cast(crit_charge_2040 as int64)) = 3 then 'en tension'
        when (cast(proj.age_structure_2040 > 1 as int64) + cast(t.crit_surmortalite as int64)
              + cast(crit_charge_2040 as int64)) = 2 then 'à étudier'
        else 'non prioritaire'
    end as statut_2040
from proj_q3 as proj
left join t using (dep)
window w as (partition by t.region)
order by evol_charge_pct desc
