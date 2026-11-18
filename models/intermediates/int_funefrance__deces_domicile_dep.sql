-- Décès par département de résidence du défunt (décès domiciliés INSEE), 2008-2025
-- Grain : dep × annee (France métropolitaine hors Corse, Île-de-France regroupée sous 'IDF')
--
-- Corrige le biais géographique du fichier des personnes décédées, qui rattache le décès au lieu
-- du décès : un habitant de la Haute-Saône mort au CHU de Besançon compte pour le Doubs.
-- Les décès domiciliés le rendent à son département de résidence, celui de sa famille et des
-- pompes funèbres qui organisent les obsèques.
--
-- coef_domicile = décès domiciliés / décès au lieu du décès (> 1 : le département « exporte » ses
-- décès vers les hôpitaux d'un voisin ; < 1 : il les « importe ») : mesure du biais corrigé.
-- Les décès domiciliés par âge (2023, pour la mortalité) viennent du tableau DC1D : cf. int_funefrance__deces_2023.

with
domicile as (
    select
        case
            when dep in ('75','77','78','91','92','93','94','95') then 'IDF'
            else dep
        end as dep,
        annee,
        sum(nb_deces) as nb_deces_domicile
    from {{ ref('seed_funefrance__deces_domicilies_dep') }}
    group by 1, 2),

lieu as (
    select dep, annee, sum(nb_deces) as nb_deces_lieu
    from {{ ref('int_funefrance__deces_dep') }}
    where annee >= 2008
    group by dep, annee)

select
    dep,
    annee,
    domicile.nb_deces_domicile,
    lieu.nb_deces_lieu,
    round(safe_divide(domicile.nb_deces_domicile, lieu.nb_deces_lieu), 4) as coef_domicile
from domicile
left join lieu using (dep, annee)
order by dep, annee
