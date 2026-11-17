-- Taux de mortalité projetés par année, sexe et tranche d'âge de 5 ans, 2025-2070 (niveau national)
-- Grain : annee × sexe × age5
--   taux de départ : moyenne 2024-2025 (sum décès / sum population, deux ans pour lisser)
--   tendance       : évolution annuelle observée du taux, 2018-2019 -> 2024-2025 (6 ans), propre à chaque âge
-- Trois scénarios :
--   taux_figes       : taux 2024-2025 constants -> plafond
--   taux_demi_tendance : moitié de la tendance -> scénario central, prudent (la baisse récente de la
--                      mortalité des grands âges est en partie due à l'effet moisson du Covid)
--   taux_tendance    : tendance prolongée -> plancher
-- Utilisé par les projections nationales (projection_deces_65) et départementales (projection_opfun_dep_2040).

with
taux as (select * from {{ ref('marts_funefrance__taux_mortalite_age5') }}),

param as (
    select
        sexe,
        age5,
        sum(if(annee in (2024, 2025), nb_deces, 0)) / sum(if(annee in (2024, 2025), population, 0)) as taux_base,
        pow(
            (sum(if(annee in (2024, 2025), nb_deces, 0)) / sum(if(annee in (2024, 2025), population, 0)))
          / (sum(if(annee in (2018, 2019), nb_deces, 0)) / sum(if(annee in (2018, 2019), population, 0))),
            1 / 6) as tendance_annuelle     -- facteur multiplicatif par an (0,987 = -1,3 %/an)
    from taux
    group by sexe, age5)

select
    annee,
    sexe,
    age5,
    -- 2024.5 : milieu de la période de référence 2024-2025
    taux_base as taux_figes,
    taux_base * pow(tendance_annuelle, (annee - 2024.5) / 2) as taux_demi_tendance,
    taux_base * pow(tendance_annuelle, annee - 2024.5) as taux_tendance
from param
cross join unnest(generate_array(2025, 2070)) as annee
