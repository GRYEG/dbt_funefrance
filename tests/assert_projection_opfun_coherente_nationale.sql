-- La somme des décès 2040 projetés par département doit rester cohérente avec la projection nationale
-- de tous les âges (même population, mêmes taux, scénario central). Écart toléré : 3 %
-- (le calage départemental sur 2025 redistribue légèrement les décès).
-- Le test échoue (renvoie une ligne) si l'écart dépasse 3 %.

with
dep as (
    select sum(nb_dc_2040) as total
    from {{ ref('marts_funefrance__projection_opfun_dep_2040') }}),

nat as (
    select sum(p.population * t.taux_demi_tendance) as total
    from {{ ref('stg_funefrance__projection_population') }} p
    join {{ ref('int_funefrance__taux_mortalite_projetes') }} t using (annee, sexe, age5)
    where p.annee = 2040)

select dep.total as total_dep, nat.total as total_nat
from dep cross join nat
where abs(dep.total / nat.total - 1) > 0.03
