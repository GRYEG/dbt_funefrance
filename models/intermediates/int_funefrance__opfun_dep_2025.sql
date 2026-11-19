-- Nombre d'opérateurs de pompes funèbres par département, 2025
-- Grain : dep
-- Source de vérité : les habilitations préfectorales.
--   - liste nationale DGCL (consolidation des listes préfectorales, ROF, 30/07/2026) : établissements habilités
--     pour l'organisation des obsèques, hors régies municipales et crématoriums ;
--   - liste publiée par la préfecture quand elle est disponible (19 départements, seed_funefrance__opfun_prefecture),
--     même définition ;
--   - on retient la plus complète des deux (le plus grand nombre) : les deux sources pèchent par omission
--     (liste préfectorale ancienne, préfecture qui n'alimente pas la liste nationale), presque jamais par excès.
-- Vérification : sur 11 départements, la liste DGCL est à ±10 % de la liste préfectorale ; en Isère, elle compte 18 %
-- d'établissements de plus (agences absentes de la liste préfectorale d'avril 2026) ; elle est très incomplète
-- dans 5 autres (Aisne, Aube, Charente, Loire-Atlantique, Yonne : 23 à 67 % des établissements).

with
dgcl as (
    select dep, count(*) as nb_opfun_dgcl
    from {{ ref('stg_funefrance__opfun_dgcl') }}
    where organise_obseques and not regie
    group by dep),

pref as (select * from {{ ref('seed_funefrance__opfun_prefecture') }})

select
    2025 as annee,
    dgcl.dep,
    greatest(dgcl.nb_opfun_dgcl, coalesce(pref.nb_opfun, 0)) as nb_opfun,
    dgcl.nb_opfun_dgcl,
    pref.nb_opfun as nb_opfun_prefecture,
    if(coalesce(pref.nb_opfun, 0) > dgcl.nb_opfun_dgcl, 'liste préfectorale', 'liste nationale DGCL') as source_comptage,
    pref.date_liste as date_liste_prefecture
from dgcl
left join pref using (dep)
