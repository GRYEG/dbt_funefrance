-- Synthèse des départements en tension, en 2025 et en 2040
-- Grain : dep (départements en tension au moins une des deux années)
-- Statuts (cf. marts_funefrance__dc_opfun_ratiopop et marts_funefrance__projection_opfun_dep_2040) :
--   en tension = forte charge des opérateurs (seuil de Tukey), qualifiée par l'âge et la surmortalité :
--   tension prioritaire / tension et vieillissement / tension et surmortalité / tension.
-- 2040 : projection à offre constante, seuil de forte charge de 2025.

with
p as (select * from {{ ref('marts_funefrance__projection_opfun_dep_2040') }}),
r as (select dep, pct_abov_65yo, pct_abov_75yo, age_structure_2023 from {{ ref('marts_funefrance__dc_opfun_ratiopop') }}),
o as (select dep, source_comptage from {{ ref('int_funefrance__opfun_dep_2025') }}),
s as (select dep, smr as smr_2023 from {{ ref('marts_funefrance__smr_dep_2023') }}),

-- nom des départements (seed des noms INSEE ; l'Île-de-France est regroupée)
noms as (
    select code_dep as dep, zone as nom_departement from {{ ref('seed_funefrance__dep_nom_insee') }}
    union all
    select 'IDF', 'Île-de-France')

select
    p.dep,
    noms.nom_departement,
    p.region,
    -- statuts
    p.statut_2025,
    p.statut_2040,
    case
        when p.en_tension_2025 and p.en_tension_2040 then 'reste en tension'
        when p.en_tension_2040 then 'entre en tension'
        else 'sort de la tension'
    end as trajectoire,
    -- demande : âge et surmortalité
    r.pct_abov_65yo,
    r.pct_abov_75yo,
    r.age_structure_2023,
    p.age_structure_2040,
    round(s.smr_2023, 3) as smr_2023,
    -- offre et charge
    p.nb_opfun_2025,
    o.source_comptage,
    p.nb_dc_2025,
    p.nb_dc_2040,
    p.avg_dc_opfun_2025,
    p.avg_dc_opfun_2040,
    p.seuil_forte_charge,
    p.evol_charge_pct,
    p.reg_evol_charge_pct
from p
left join r using (dep)
left join o using (dep)
left join s using (dep)
left join noms using (dep)
where p.en_tension_2025 or p.en_tension_2040
order by
    case when p.en_tension_2025 then 0 else 1 end,
    case p.statut_2040
        when 'tension prioritaire' then 0 when 'tension et vieillissement' then 1
        when 'tension et surmortalité' then 2 else 3 end,
    p.avg_dc_opfun_2040 desc
