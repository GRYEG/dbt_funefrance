-- Décès 2023 par département de résidence du défunt et tranche d'âge INSEE
-- Grain : dep × age_gp
-- Source : décès domiciliés INSEE (tableau DC1D 2023, seed seed_funefrance__deces_domicilies_age_dep_2023) :
-- le décès compte dans le département où vivait le défunt, comme la population du recensement.
-- Tranches identiques au recensement et à Filosofi (Y_LT18 ... Y_GE75) pour permettre
-- le calcul des taux de mortalité par âge.
--
-- Raccord des tranches : l'INSEE publie des tranches de 5 ans d'âge atteint dans l'année. Les bornes 30, 40,
-- 50, 65 et 75 ans tombent juste ; la tranche 15-19 ans est à cheval sur 18 ans : on en attribue 3/5 aux
-- moins de 18 ans et 2/5 aux 18-29 ans (environ 1 800 décès sur 618 000, effet négligeable).

with

deces as (
    select
        case
            when dep in ('75','77','78','91','92','93','94','95') then 'IDF'
            else dep
        end as dep,
        sexe,
        grage,
        nb_deces
    from {{ ref('seed_funefrance__deces_domicilies_age_dep_2023') }}),

-- une ligne par tranche du recensement ; la tranche 15-19 ans est éclatée en deux
tranches as (
    select
        deces.dep,
        deces.sexe,
        t.age_gp,
        deces.nb_deces * t.part as nb_deces
    from deces
    cross join unnest(
        case
            when grage = '15_19' then [struct('Y_LT18' as age_gp, 0.6 as part), struct('Y18T29' as age_gp, 0.4 as part)]
            when grage in ('000', '1_4', '5_9', '10_14') then [struct('Y_LT18' as age_gp, 1.0 as part)]
            when grage in ('20_24', '25_29') then [struct('Y18T29' as age_gp, 1.0 as part)]
            when grage in ('30_34', '35_39') then [struct('Y30T39' as age_gp, 1.0 as part)]
            when grage in ('40_44', '45_49') then [struct('Y40T49' as age_gp, 1.0 as part)]
            when grage in ('50_54', '55_59', '60_64') then [struct('Y50T64' as age_gp, 1.0 as part)]
            when grage in ('65_69', '70_74') then [struct('Y65T74' as age_gp, 1.0 as part)]
            else [struct('Y_GE75' as age_gp, 1.0 as part)]          -- 75_79 ... 100_PL
        end) as t)

-- ventilation par sexe (codé M / F, comme dans le staging) et total
select
    2023 as annee,
    dep,
    age_gp,
    sum(if(sexe = 'M', nb_deces, 0)) as nb_deces_m,
    sum(if(sexe = 'F', nb_deces, 0)) as nb_deces_f,
    sum(nb_deces) as nb_deces_total
from tranches
group by dep, age_gp
