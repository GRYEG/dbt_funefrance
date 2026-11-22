-- Crémations CNOF par département et par année, 2007-2024
-- Grain : dep × annee
-- Empile les trois tables CNOF (formats différents selon les années), harmonise les types,
-- puis agrège au découpage commun du projet (métropole hors Corse, IDF regroupée).

with
crema2024 as (select * from {{ source('cnof_cremations', 'cremations_crematoriums_2023_2024') }}),
crema2019 as (select * from {{ source('cnof_cremations', 'cremations_crematoriums_2019_2022') }}),
crema2007 as (select * from {{ source('cnof_cremations', 'cremations_crematoriums_2007_2016') }}),


unall as (
    select 
        cast(dep as string) as dep,
        cast(annee as int64) as annee,
        cast(nb_cremations as int64) as nb_cremations,
        crematorium,
        source
    from crema2024

    union all 

    select 
        cast(dep as string) as dep,
        cast(annee as int64) as annee,
        cast(nb_cremations as int64) as nb_cremations,
        crematorium,
        source
    from crema2019
    
    union all 
    
    select
        cast(dep as string) as dep,
        cast(annee as int64) as annee,
        cast(nb_cremations as int64) as nb_cremations,
        crematorium,
        source
    from crema2007),

-- France métropolitaine hors Corse (Corse et DOM-TOM écartés), Île-de-France regroupée sous 'IDF'
metro as (
    select
        case
            when dep in ('75','77','78','91','92','93','94','95') then 'IDF'
            else dep
        end as dep,
        annee,
        nb_cremations,
        crematorium,
        source
    from unall
    where regexp_contains(dep, r'^(0[1-9]|1[0-9]|2[1-9]|[3-8][0-9]|9[0-5])$'))

select
    dep,
    annee,
    sum(nb_cremations) as nb_cremations,
    count(distinct if(nb_cremations > 0, crematorium, null)) as nb_crematoriums,
    string_agg(source, ', ') as sources
from metro
group by dep, annee
order by dep, annee desc
