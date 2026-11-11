with 
cnof as (select * from {{ ref('int_funefrance__cremations_cnof') }}),

ffc as (
    select
        dep,
        annee,
        sum(nb_cremations) as nb_cremations,
        count(distinct crematorium) as nb_crematoriums,
        string_agg(source, ', ') as sources
    from {{ ref('stg_funefrance__ffc_cremations')}}
    group by dep, annee),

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