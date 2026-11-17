-- La projection des décès des 65 ans et plus doit retrouver les décès observés en 2025
-- (année incluse dans la période de référence des taux). Écart toléré : 2 % pour chaque scénario.
-- Le test échoue (renvoie une ligne) si un scénario s'écarte de plus de 2 % de l'observé.

select *
from {{ ref('marts_funefrance__projection_deces_65') }}
where annee = 2025
    and (abs(proj_taux_figes / deces_observes - 1) > 0.02
      or abs(proj_demi_tendance / deces_observes - 1) > 0.02
      or abs(proj_tendance / deces_observes - 1) > 0.02)
