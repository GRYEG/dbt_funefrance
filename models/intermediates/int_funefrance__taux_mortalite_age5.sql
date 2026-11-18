-- Taux de mortalité par sexe et tranche d'âge de 5 ans, 2018-2025
-- Grain : annee × sexe × age5 (France métropolitaine hors Corse)
--   taux_mortalite = décès de l'année / population de l'année (projection INSEE Omphale, scénario central)
-- La population vient de la même source que celle utilisée pour projeter les décès,
-- pour que le taux appliqué en 2040 soit cohérent avec la population de 2040.

with
pop as (
    select annee, sexe, age5, sum(population) as population
    from {{ ref('stg_funefrance__projection_population') }}
    where annee between 2018 and 2025
    group by annee, sexe, age5),

deces as (select * from {{ ref('int_funefrance__deces_age5') }})

select
    annee,
    sexe,
    age5,
    pop.population,
    coalesce(deces.nb_deces, 0) as nb_deces,
    coalesce(deces.nb_deces, 0) / pop.population as taux_mortalite
from pop
left join deces using (annee, sexe, age5)
