-- Structure par âge de chaque département
-- Les parts des tranches d'âge (ratio_trage_popdep) d'un département doivent faire 100 %.
-- Tolérance 0,01 : chaque part est arrondie à 3 décimales (7 tranches).

select
    dep,
    sum(ratio_trage_popdep) as somme_parts
from {{ ref('marts_funefrance__recensement_2023') }}
group by dep
having abs(sum(ratio_trage_popdep) - 1) > 0.01
