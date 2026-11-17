-- Population projetée par l'INSEE (Omphale 2022, scénario central), 2018-2070
-- Grain : département × sexe × tranche d'âge de 5 ans × année
-- Format long : les colonnes POP_2018 ... POP_2070 deviennent une ligne par année.
-- Périmètre : France métropolitaine hors Corse, comme le reste du projet.

with
pop as (select * from {{ source('projection_population_insee', 'omphale_2022_central') }}),

-- une ligne par année au lieu d'une colonne par année
pop_long as (
    select ZONE, SEXE, TRAGE, annee_col, population
    from pop
    unpivot (population for annee_col in (
        {%- for y in range(2018, 2071) %} POP_{{ y }}{{ "," if not loop.last }}{% endfor %}))),

-- noms INSEE -> codes département (la jointure écarte aussi la Corse et les DOM, absents du seed)
noms as (select * from {{ ref('seed_funefrance__dep_nom_insee') }})

select
    -- Île-de-France regroupée sous 'IDF', comme les décès
    case
        when noms.code_dep in ('75','77','78','91','92','93','94','95') then 'IDF'
        else noms.code_dep
    end as dep,
    noms.code_dep,
    case p.SEXE when 1 then 'M' when 2 then 'F' end as sexe,
    -- borne basse de la tranche : '[85;90[' -> 85 ; la dernière tranche '[95;99+]' -> 95
    cast(regexp_extract(p.TRAGE, r'^\[(\d+);') as int64) as age5,
    cast(substr(p.annee_col, 5) as int64) as annee,
    p.population
from pop_long p
join noms on noms.zone = p.ZONE
