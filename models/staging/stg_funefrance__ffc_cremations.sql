-- Crémations par crématorium et par année, éditions FFC 2017-2022
-- Grain : dep × crematorium × annee
-- Source : ffc_cremations.ffc_cremations

with
ffc_crema as (select * from {{ source('ffc_cremations', 'ffc_cremations') }})

select
    cast(annee as int64) as annee,
    cast(dep as string) as dep,
    cast(nb_cremations as int64) as nb_cremations,
    crematorium,
    edition_ffc,
    source
from ffc_crema
-- Chaque édition FFC couvre 2 années (ex. 2017-2018 et 2018-2019) : 2018 apparaît
-- donc dans deux éditions. On garde une ligne par crématorium et par année,
-- celle de l'édition la plus récente (chiffres consolidés).
qualify row_number() over (
    partition by dep, crematorium, cast(annee as int64)
    order by edition_ffc desc
) = 1
