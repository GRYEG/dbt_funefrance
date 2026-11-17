-- Décès par département (lieu du décès), sexe et tranche d'âge, 1980-2025
-- (les marts de crémations ne retiennent que 2007-2024 par jointure ; 2025 sert aux opérateurs funéraires 2025)
with
deces as (select * from {{ ref('stg_funefrance__deces') }})

select
    dep,
    annee,
    sexe,
    case
        when age_deces < 5 then '0-4'
        when age_deces < 15 then '5-14'
        when age_deces < 25 then '15-24'
        when age_deces < 35 then '25-34'
        when age_deces < 55 then '35-54'
        when age_deces < 65 then '55-64'
        when age_deces < 85 then '65-84'
        when age_deces >= 85 then '85+'
        else 'inconnu'          -- date de naissance inexploitable
    end as age_category,
    count(*) as nb_deces
from deces
where annee between 1980 and 2025
group by dep, annee, sexe, age_category
order by dep, annee desc, sexe, age_category
