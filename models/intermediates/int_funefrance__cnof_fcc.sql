-- Crémations CNOF et FFC côte à côte, par département et par année, 2007-2024
-- Grain : dep × annee (grille complète, valeurs NULL si une source ne couvre pas l'année)
-- Le choix de la valeur retenue est fait dans marts_funefrance__cremations_dep.

with 
cnof as (select * from {{ ref('int_funefrance__cremations_cnof') }}),

ffc as (
    select
        -- même découpage que le CNOF : métropole hors Corse, Île-de-France regroupée sous 'IDF'
        case
            when dep in ('75','77','78','91','92','93','94','95') then 'IDF'
            else dep
        end as dep,
        annee,
        sum(nb_cremations) as nb_cremations,
        count(distinct if(nb_cremations > 0, crematorium, null)) as nb_crematoriums,
        string_agg(source, ', ') as sources
    from {{ ref('stg_funefrance__ffc_cremations')}}
    where regexp_contains(dep, r'^(0[1-9]|1[0-9]|2[1-9]|[3-8][0-9]|9[0-5])$')
    group by 1, annee),

deps as (
    select dep from cnof
    union distinct
    select dep from ffc),

annees as (
    select annee
    from unnest(generate_array(2007, 2024)) as annee),

grille as (
    select deps.dep, annees.annee
    from deps
    cross join annees)

select
    grille.dep,
    grille.annee,
    cnof.nb_cremations    as nb_cremations_cnof,
    ffc.nb_cremations     as nb_cremations_ffc,
    cnof.nb_crematoriums  as nb_crematoriums_cnof,
    ffc.nb_crematoriums   as nb_crematoriums_ffc
from grille
left join cnof on cnof.dep = grille.dep and cnof.annee = grille.annee
left join ffc  on ffc.dep  = grille.dep and ffc.annee  = grille.annee
order by grille.dep, grille.annee desc