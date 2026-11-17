# dbt FuneFrance

Projet dbt (BigQuery, projet GCP `daft18-funefrance`) sur l'activité funéraire en France métropolitaine :
décès, crémations, opérateurs de pompes funèbres, et mortalité 2023 mise en regard du niveau de vie.

## Périmètre commun

Toutes les tables partagent le même découpage géographique, pour que les jointures restent cohérentes :

- **France métropolitaine hors Corse** : Corse (2A, 2B), DOM-TOM, étranger et lieux inconnus exclus ;
- **Île-de-France regroupée** sous le code `IDF` (75, 77, 78, 91, 92, 93, 94, 95) ;
- **tranches d'âge INSEE** (`Y_LT18`, `Y18T29`, `Y30T39`, `Y40T49`, `Y50T64`, `Y65T74`, `Y_GE75`)
  pour les décès, le recensement et Filosofi.

## Référentiel des opérateurs funéraires

Il n'existe pas de liste officielle, centralisée et fiable des pompes funèbres. Le référentiel est donc
construit en dehors de dbt, en rapprochant trois sources, puis chargé dans BigQuery
(`raw_data_pf.rapprochement_france`, source du staging `stg_funefrance__opfun_dep_2025`).

| Source | Producteur | Version | Volume |
|---|---|---|---|
| Base SIRENE, code NAF 96.03Z (services funéraires) | INSEE | extraction du 01/11/2026 | 13 644 établissements actifs |
| Liste nationale des opérateurs funéraires habilités | préfectures, via data.gouv.fr | version du 30/07/2026 | 9 529 habilitations |
| Localisateurs d'agences des réseaux : OGF (PFG, Roblot, Dignité Funéraire, Pompes Funèbres de France…), Funécap (Roc Eclerc, France Obsèques, Rebillon), Funéplus, Le Choix Funéraire, Funéris, Philae, L'Autre Rive | sites publics des réseaux | collecte du 02/11/2026 | 3 706 agences |

**Rapprochement (hors dbt)**

1. Toutes les adresses sont géocodées avec la Base Adresse Nationale (API Adresse, data.gouv.fr).
2. Une même agence présente dans plusieurs sources n'est gardée qu'une fois : le rapprochement se fait sur
   l'adresse géocodée, la proximité géographique, le nom et le téléphone. La colonne `sources` indique où
   l'agence a été trouvée, `nb_sources` dans combien de sources, `groupe` / `marque` son réseau éventuel.
3. Chaque fiche reçoit une catégorie. Sont exclus du comptage : sièges et adresses de domiciliation,
   crématoriums, thanatopraxie seule, régies municipales, ambulanciers, associations, fiches vides.
   Sont gardées les catégories `pompes funèbres` (9 495 fiches) et `pompes funèbres (SIRENE seul)`
   (1 786 fiches : présentes uniquement dans SIRENE, avec une activité de pompes funèbres).

**Traitement dans dbt**

| Étape | Modèle | Fiches |
|---|---|---|
| Référentiel brut, toutes catégories, France entière | source `rapprochement_france` | 15 071 |
| Catégories « pompes funèbres », France entière | | 11 281 |
| Métropole hors Corse, Île-de-France regroupée | `stg_funefrance__opfun_dep_2025` | 11 001 |
| Dédoublonnage complémentaire : une fiche par adresse précise (`adresse_ban` + `code_postal`, géocodage à l'adresse ou à la rue), celle qui apparaît dans le plus de sources ; les fiches localisées seulement à la commune sont toutes gardées | `int_funefrance__opfun_dep_2025` | **10 693** |

Sur les 11 001 fiches de l'étape 3, 3 725 ne viennent que d'une source, 4 537 de deux, 2 739 de trois ou plus.

**Limites du référentiel**

- Un point de vente n'est pas un volume d'activité : une agence de groupe avec funérarium pèse plus
  qu'un artisan seul.
- Des doublons ont pu échapper au rapprochement (adresse mal géocodée, nom différent d'une source à l'autre),
  et les fiches localisées à la commune ne sont pas dédoublonnées.
- La liste des habilités est incomplète dans certains départements (23 opérateurs dans l'Aisne contre environ
  67 dans la liste de la préfecture) : c'est pour cela que les trois sources sont croisées.
- Le référentiel est daté de 2026 ; il sert d'offre « 2025 » face aux décès 2025.

## Organisation

| Couche | Matérialisation | Rôle |
|---|---|---|
| `models/staging` | vues | Nettoyage des sources : typage, périmètre, dédoublonnage |
| `models/intermediates` | tables | Agrégations par département / année / tranche d'âge |
| `models/marts` | tables | Tables finales pour l'analyse et la dataviz |
| `seeds` | tables (`<cible>_seeds`) | Référentiels versionnés en CSV : `seed_funefrance__dep_region` (département → région, 12 régions), `seed_funefrance__dep_nom_insee` (nom INSEE → code département) |

Principaux marts :

- **Décès** : `deces_dep_annee`, `deces_age_annee`, `deces_genre_annee`, `deces_region_annee` ;
- **Crémations** : `cremations_dep` (département × année, max CNOF / FFC), `cremations_region`,
  `cremations_yyyy` (national) ;
- **Taux de crémation** : `ratio_cremations_deces_dep`, `ratio_cremations_deces_region` (par année),
  `ratio_cremations_deces_annee` ;
- **Opérateurs** : `dc_opfun_dep_2025`, `dc_opfun_region_2025`, `dc_opfun_dep_region_2025`
  (décès par opérateur de pompes funèbres, département et région côte à côte), `opfun_groupes_dep_2025`
  (part des grands groupes, des réseaux d'indépendants et des indépendants) ;
- **Population et revenus 2023** : `recensement_2023`, `population_abov65_dep` (65 et 75 ans et plus),
  `nvie_pauvrete_2023` ;
- **Mortalité 2023** : `mortalite_age_dep_2023` (taux par âge), `mortalite_dep_std_2023`
  (taux brut, taux standardisé sur l'âge, ratio), `corr_nvie_mortalite_dep_2023`
  (corrélations mortalité × niveau de vie / pauvreté, tous âges et 50 ans et plus),
  `smr_dep_2023` (SMR : surmortalité à âge égal, standardisation indirecte, IC à 95 %) ;
- **Tensions** : `dc_opfun_ratiopop` (tous les départements, un booléen par critère : population âgée,
  surcharge des opérateurs au-delà du 3e quartile des départements, surmortalité significative ; colonne
  `statut` : en tension / à étudier / non prioritaire), `dep_en_tensions` (les trois critères réunis) ;
- **Projections** (population INSEE Omphale 2022 × taux de mortalité par sexe et tranche de 5 ans, trois
  scénarios) : `taux_mortalite_age5`, `projection_deces_65` (décès des 65 ans et plus jusqu'en 2070),
  `projection_opfun_dep_2040` (charge des opérateurs en 2040 à offre constante, statut 2040 avec le seuil
  de surcharge de 2025).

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
  - `assert_smr_attendus_egal_observes` : au niveau national, décès attendus = décès observés (SMR global = 1) ;
  - `assert_projection_deces_65_coherente_2025` : chaque scénario retrouve les décès 2025 observés à 2 % près ;
  - `assert_projection_opfun_coherente_nationale` : la somme des départements 2040 colle à la projection nationale (3 %).

## Limites connues

- Les décès sont rattachés au **département du lieu de décès**, la population au **lieu de résidence** :
  les départements dotés de grands hôpitaux ont des taux de mortalité gonflés.
- Niveau de vie et pauvreté de l'Île-de-France : **moyenne non pondérée** des 8 départements.
- Niveau de vie médian des 50 ans et plus : **moyenne pondérée de médianes**, donc approximation.
- Les corrélations portent sur ~87 départements : ce sont des **corrélations écologiques**, sans test de significativité.
- Projections : **hypothèses** (tendance de mortalité, surmortalité départementale et offre d'opérateurs constantes),
  pas des prévisions.
