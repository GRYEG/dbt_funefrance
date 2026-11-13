-- Crémations et crématoriums par département et par année, 2007-2024
-- Grain : dep × annee
-- Pour chaque couple, on retient le maximum entre CNOF et FFC, et on indique la source retenue.

with
cnof_ffc as (select * from {{ ref('int_funefrance__cnof_fcc') }})

select
    dep,
    annee,

    -- Crémations : on garde la valeur la plus haute entre CNOF et FFC
    -- (coalesce car greatest() renvoie NULL si une des deux valeurs est NULL)
    greatest(
        coalesce(nb_cremations_cnof, nb_cremations_ffc),
        coalesce(nb_cremations_ffc, nb_cremations_cnof)
    ) as nb_cremations,
    case
        when nb_cremations_cnof is null and nb_cremations_ffc is null then null
        when nb_cremations_ffc is null then 'CNOF'
        when nb_cremations_cnof is null then 'FFC'
        when nb_cremations_cnof >= nb_cremations_ffc then 'CNOF'
        else 'FFC'
    end as source_nb_cremations,

    -- Crématoriums : même logique
    greatest(
        coalesce(nb_crematoriums_cnof, nb_crematoriums_ffc),
        coalesce(nb_crematoriums_ffc, nb_crematoriums_cnof)
    ) as nb_crematoriums,
    case
        when nb_crematoriums_cnof is null and nb_crematoriums_ffc is null then null
        when nb_crematoriums_ffc is null then 'CNOF'
        when nb_crematoriums_cnof is null then 'FFC'
        when nb_crematoriums_cnof >= nb_crematoriums_ffc then 'CNOF'
        else 'FFC'
    end as source_nb_crematoriums

from cnof_ffc
order by dep, annee desc
