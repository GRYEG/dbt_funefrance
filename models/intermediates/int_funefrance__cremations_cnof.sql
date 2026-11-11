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
    from crema2007)

select 
    dep,
    annee,
    sum(nb_cremations) as nb_cremations,
    count(distinct crematorium) as nb_crematoriums,
    string_agg(source, ', ') as sources
from unall
group by dep, annee
order by dep, annee desc
