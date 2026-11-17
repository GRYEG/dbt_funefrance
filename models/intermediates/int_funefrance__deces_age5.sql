-- Décès par année, sexe et tranche d'âge de 5 ans, 2018-2025
-- Grain : annee × sexe × age5 (France métropolitaine hors Corse, tous départements réunis)
-- Tranches alignées sur les projections INSEE : 0, 5, 10 ... 95 (95 = 95 ans et plus).
-- Niveau national : le biais lieu de décès / lieu de résidence disparaît presque.

with
deces as (select * from {{ ref('stg_funefrance__deces') }})

select
    annee,
    sexe,
    least(div(age_deces, 5) * 5, 95) as age5,
    count(*) as nb_deces
from deces
where annee between 2018 and 2025      -- années communes avec les projections
    and age_deces >= 0                  -- écarte les âges inexploitables (NULL ou négatifs)
group by annee, sexe, age5
