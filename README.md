# dbt FuneFrance

Projet dbt (BigQuery, projet GCP `daft18-funefrance`) sur l'activité funéraire en France métropolitaine :
décès, crémations, opérateurs de pompes funèbres, et mortalité 2023 mise en regard du niveau de vie.

## Périmètre commun

Toutes les tables partagent le même découpage géographique, pour que les jointures restent cohérentes :

- **France métropolitaine hors Corse** : Corse (2A, 2B), DOM-TOM, étranger et lieux inconnus exclus ;
- **Île-de-France regroupée** sous le code `IDF` (75, 77, 78, 91, 92, 93, 94, 95) ;
- **tranches d'âge INSEE** (`Y_LT18`, `Y18T29`, `Y30T39`, `Y40T49`, `Y50T64`, `Y65T74`, `Y_GE75`)
  pour les décès, le recensement et Filosofi.

## Organisation

| Couche | Matérialisation | Rôle |
|---|---|---|
| `models/staging` | vues | Nettoyage des sources : typage, périmètre, dédoublonnage |
| `models/intermediates` | tables | Agrégations par département / année / tranche d'âge |
| `models/marts` | tables | Tables finales pour l'analyse et la dataviz |
| `seeds` | tables (`<cible>_seeds`) | Référentiels versionnés en CSV : `seed_funefrance__dep_region` (département → région, 12 régions) |

Principaux marts :

- **Décès** : `deces_dep_annee`, `deces_age_annee`, `deces_genre_annee`, `deces_region_annee` ;
- **Crémations** : `cremations_dep` (département × année, max CNOF / FFC), `cremations_region`,
  `cremations_yyyy` (national) ;
- **Taux de crémation** : `ratio_cremations_deces_dep`, `ratio_cremations_deces_region` (par année),
  `ratio_cremations_deces_annee` ;
- **Opérateurs** : `dc_opfun_dep_2025`, `dc_opfun_region_2025`, `dc_opfun_dep_region_2025`
  (décès par opérateur de pompes funèbres, département et région côte à côte) ;
- **Population et revenus 2023** : `recensement_2023`, `population_abov65_dep` (65 et 75 ans et plus),
  `nvie_pauvrete_2023` ;
- **Mortalité 2023** : `mortalite_age_dep_2023` (taux par âge), `mortalite_dep_std_2023`
  (taux brut, taux standardisé sur l'âge, ratio), `corr_nvie_mortalite_dep_2023`
  (corrélations mortalité × niveau de vie / pauvreté, tous âges et 50 ans et plus),
  `smr_dep_2023` (SMR : surmortalité à âge égal, standardisation indirecte, IC à 95 %) ;
- **Tensions** : `dc_opfun_ratiopop` (tous les départements, avec un booléen par critère : population
  âgée, forte charge par opérateur, surmortalité significative), `dep_en_tensions` (les trois réunis).

La documentation de chaque modèle et de chaque colonne est dans les fichiers `_*.yml` de chaque couche
(définitions communes dans `models/_docs.md`). Pour la consulter : `dbt docs generate && dbt docs serve`.

## Cibles

| Cible | Datasets BigQuery | Usage |
|---|---|---|
| `dev` (par défaut) | `dbt_<prénom>_staging` / `_intermediates` / `_marts` (ex. `dbt_lucas_*`) | Développement, un jeu de datasets par personne |
| `prod` | `dbt_funefrance_staging` / `_intermediates` / `_marts` | État de `main` |

```bash
dbt build                      # construit et teste tout dans dev
dbt build --target prod        # à lancer depuis main uniquement
dbt test --select <modele>     # tests d'un modèle
```

## Tests

- **Génériques** (`tests/generic`) : `unique_combination` (grain d'un modèle sur plusieurs colonnes),
  `valeur_entre` (bornes plausibles), plus `unique`, `not_null`, `accepted_values` natifs.
- **Spécifiques** (`tests/`) :
  - `assert_poids_reference_somme_1` : poids de la standardisation complets et de somme 1 ;
  - `assert_taux_brut_coherent_structure_age` : taux par âge × structure du département = taux brut ;
  - `assert_ratio_trage_popdep_somme_1` : la structure par âge de chaque département fait 100 % ;
  - `assert_deces_2023_sans_perte` : aucun décès 2023 perdu entre le staging et le mart ;
  - `assert_smr_attendus_egal_observes` : au niveau national, décès attendus = décès observés (SMR global = 1).

## Limites connues

- Les décès sont rattachés au **département du lieu de décès**, la population au **lieu de résidence** :
  les départements dotés de grands hôpitaux ont des taux de mortalité gonflés.
- Niveau de vie et pauvreté de l'Île-de-France : **moyenne non pondérée** des 8 départements.
- Niveau de vie médian des 50 ans et plus : **moyenne pondérée de médianes**, donc approximation.
- Les corrélations portent sur ~87 départements : ce sont des **corrélations écologiques**, sans test de significativité.
