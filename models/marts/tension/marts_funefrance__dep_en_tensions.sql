-- Synthèse des départements en tension ou à étudier, en 2025 et en 2040
-- Grain : dep (départements en tension ou à étudier au moins une des deux années)
-- Statuts (cf. marts_funefrance__dc_opfun_ratiopop et marts_funefrance__projection_opfun_dep_2040) :
--   en tension = population âgée + surmortalité + surcharge des opérateurs ; à étudier = deux critères sur trois.
-- 2040 : projection à offre constante, seuil de surcharge de 2025.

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
        when p.statut_2025 = 'en tension' and p.statut_2040 = 'en tension' then 'reste en tension'
        when p.statut_2025 != 'en tension' and p.statut_2040 = 'en tension' then 'entre en tension'
        when p.statut_2025 = 'en tension' and p.statut_2040 != 'en tension' then 'sort de la tension'
        else 'à étudier'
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
    p.seuil_charge_q3,
    p.evol_charge_pct,
    p.reg_evol_charge_pct
from p
left join r using (dep)
left join o using (dep)
left join s using (dep)
left join noms using (dep)
where p.statut_2025 in ('en tension', 'à étudier') or p.statut_2040 in ('en tension', 'à étudier')
order by
    case p.statut_2025 when 'en tension' then 0 else 1 end,
    case p.statut_2040 when 'en tension' then 0 when 'à étudier' then 1 else 2 end,
    p.avg_dc_opfun_2040 desc
