# dbt FuneFrance

Projet dbt (BigQuery, projet GCP `daft18-funefrance`) sur l'activité funéraire en France métropolitaine :
décès, crémations, opérateurs de pompes funèbres, et mortalité 2023 mise en regard du niveau de vie.

## En bref

Projet final DataBird (CF DAFT18, novembre 2026), réalisé avec Sophie Dumas et Jason Heng, noté **17,5/20** au Demo Day.

**Question :** en prévision du papy-boom, comment la charge des pompes funèbres va-t-elle évoluer d'ici 2040, département par département ?

- 📄 [Support de présentation (PDF)](docs/presentation_funefrance.pdf)
- 📚 [Documentation dbt en ligne](https://gryeg.github.io/dbt_funefrance/) : modèles, colonnes, tests et lineage interactif
- 🔀 Lineage, des sources brutes aux marts de projection 2040 :

![Lineage graph dbt](docs/lineage_graph.png)

## Périmètre commun

Toutes les tables partagent le même découpage géographique, pour que les jointures restent cohérentes :

- **France métropolitaine hors Corse** : Corse (2A, 2B), DOM-TOM, étranger et lieux inconnus exclus ;
- **Île-de-France regroupée** sous le code `IDF` (75, 77, 78, 91, 92, 93, 94, 95) ;
- **tranches d'âge INSEE** (`Y_LT18`, `Y18T29`, `Y30T39`, `Y40T49`, `Y50T64`, `Y65T74`, `Y_GE75`)
  pour les décès, le recensement et Filosofi.

## Opérateurs funéraires : source de vérité

**Une seule source, officielle : les habilitations délivrées par les préfectures.** Un point de vente de
pompes funèbres est un établissement habilité pour l'**organisation des obsèques** (activité 2 de l'article
L2223-19 du CGCT). Sont exclus les régies municipales et les crématoriums. C'est l'activité qui compte, pas
le nom : une marbrerie habilitée pour l'organisation des obsèques est comptée, un ambulancier ou un
thanatopracteur qui ne l'est pas ne l'est pas.

| Ordre | Source | Couverture | Modèle |
|---|---|---|---|
| 1 | Liste publiée par la préfecture du département (prioritaire si plus complète) | 19 départements | `seed_funefrance__opfun_prefecture` (nombre, date, lien) |
| 2 | Liste nationale des opérateurs funéraires habilités (DGCL, data.gouv.fr, 30/07/2026), qui consolide les listes préfectorales (référentiel ROF) | tous les autres | `stg_funefrance__opfun_dgcl` |

`int_funefrance__opfun_dep_2025` retient **la plus complète des deux sources** (le plus grand nombre) : les deux
pèchent par omission (liste préfectorale ancienne, préfecture qui n'alimente pas la liste nationale), presque
jamais par excès. La colonne `source_comptage` indique laquelle l'emporte. Résultat : **7 560 points de vente, 83 décès 2025 par point de vente.**

**Lecture des listes préfectorales.** Chaque préfecture a son format et sa numérotation des activités
(code 2 ou 3 pour les obsèques, cases cochées, mentions en toutes lettres, scans). Codes de l'article
L2223-19 : 1 transport des corps, **2 organisation des obsèques**, 3 soins de conservation, 4 housses,
cercueils et urnes, 6 chambres funéraires, 7 corbillards, 8 personnel et prestations, 9 crématorium
(ajouté par les préfectures). Les habilitations échues à la date de la liste sont retirées quand la date
est lisible.

**Vérification de la liste nationale** contre les listes préfectorales :

| | Départements | Liste nationale / liste préfectorale |
|---|---|---|
| Liste nationale fiable | Ardennes, Hérault, Ille-et-Vilaine, Maine-et-Loire, Meuse, Pyrénées-Atlantiques, Bas-Rhin, Haut-Rhin, Rhône, Haute-Savoie, Seine-Maritime, Territoire de Belfort | 91 % à 110 % |
| Liste nationale incomplète | Aisne, Aube, Charente, Loire-Atlantique, Somme, Yonne | 23 % à 85 % |

Les départements où la liste nationale est incomplète ne sont repérables qu'avec leur liste préfectorale :
ailleurs, un trou de la liste nationale gonfle la charge du département. Côte-d'Or : la préfecture ne publie
pas de liste (renvoi au dispositif national), le chiffre de la liste nationale n'a pas pu être recoupé.

**Référentiel exploratoire (abandonné pour le comptage).** Un premier référentiel croisait SIRENE (code NAF
96.03Z), la liste nationale et les localisateurs d'agences des réseaux, rapprochés par adresse, nom et
téléphone (`int_funefrance__opfun_points_vente`, 10 281 points de vente). Comparé aux listes préfectorales,
il **surestimait l'offre d'environ 25 %** : établissements SIRENE sans accueil du public, raisons sociales
des groupes comptées en plus de leurs agences, doublons. Il reste dans le projet pour mémoire.

**Limites**

- Un point de vente n'est pas un volume d'activité : une agence de groupe avec funérarium pèse plus
  qu'un artisan seul.
- Les listes préfectorales n'ont pas toutes la même date (2022 à 2026) ; certaines regroupent plusieurs
  sites sous une seule habilitation.
- Département de la liste nationale déduit du code postal de l'établissement.
- Part des grands groupes (`opfun_groupes_dep_2025`) déduite de la raison sociale : un franchisé qui
  n'affiche pas l'enseigne est compté indépendant.

## Organisation

| Couche | Matérialisation | Rôle |
|---|---|---|
| `models/staging` | vues | Nettoyage des sources : typage, périmètre, dédoublonnage |
| `models/intermediates` | tables | Agrégations par département / année / tranche d'âge |
| `models/marts` | tables | Tables finales pour l'analyse et la dataviz |
| `seeds` | tables (`<cible>_seeds`) | Référentiels versionnés en CSV : `seed_funefrance__dep_region` (département → région, 12 régions), `seed_funefrance__dep_nom_insee` (nom INSEE → code département), `seed_funefrance__opfun_prefecture` (pompes funèbres des listes préfectorales), `seed_funefrance__deces_domicilies_dep` (décès domiciliés INSEE par département, 2008-2025), `seed_funefrance__deces_domicilies_age_dep_2023` (décès domiciliés 2023 par sexe et âge, DC1D) |

Intermediates (briques réutilisées par les marts, à ne pas lire directement pour l'analyse) :
agrégats des décès (`deces_dep`, `deces_2023`, `deces_age5`), crémations (`cremations_cnof`, `cnof_fcc`),
opérateurs (`opfun_dep_2025`, `opfun_points_vente` exploratoire, `dc_opfun_region_2025`), population et
revenus 2023 (`recensement_2023`, `population_abov65_dep`, `nvie_pauvrete_2023`), mortalité par âge
(`mortalite_age_dep_2023`, `taux_mortalite_age5`, `taux_mortalite_projetes`).

Marts, rangés par thème dans `models/marts/<thème>/` (un `_<thème>.yml` par dossier ; le dossier ne change
ni le nom de la table ni le dataset `<cible>_marts`) :

| Dossier | Marts |
|---|---|
| `deces` | `deces_dep_annee`, `deces_age_annee`, `deces_genre_annee`, `deces_region_annee` |
| `cremations` | `cremations_dep` (département × année, max CNOF / FFC), `cremations_region`, `cremations_yyyy` (national), `ratio_cremations_deces_dep`, `ratio_cremations_deces_region`, `ratio_cremations_deces_annee` |
| `mortalite` | `mortalite_dep_std_2023` (taux brut, standardisé, ratio), `smr_dep_2023` (surmortalité à âge égal, IC à 95 %), `corr_nvie_mortalite_dep_2023` (mortalité × niveau de vie / pauvreté) |
| `opfun` | `dc_opfun_dep_2025`, `dc_opfun_dep_region_2025` (décès par pompe funèbre, département et région côte à côte), `opfun_groupes_dep_2025` (grands groupes, réseaux d'indépendants, indépendants) |
| `projection` | `projection_deces_65` (décès des 65 ans et plus jusqu'en 2070, trois scénarios), `projection_opfun_dep_2040` (charge 2040 à offre constante, statut 2040 au seuil de forte charge de 2025) |
| `tension` | `dc_opfun_ratiopop` (tous les départements, un booléen par critère, colonne `statut` : forte charge au seuil de Tukey qualifiée par l'âge et la surmortalité), `dep_en_tensions` (synthèse 2025 et 2040 des départements en tension) |

La documentation de chaque modèle et de chaque colonne est dans les fichiers `_*.yml` de chaque couche
(définitions communes dans `models/_docs.md`). Elle est publiée sur [gryeg.github.io/dbt_funefrance](https://gryeg.github.io/dbt_funefrance/). Pour la régénérer :

```bash
dbt docs generate --static --target prod
cp target/static_index.html docs/index.html
```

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

- Le fichier des personnes décédées rattache les décès au **département du lieu de décès** : les départements
  dotés de grands hôpitaux « importent » les décès de leurs voisins (Côte-d'Or +14 %, Eure -18 % en 2024).
  **Corrigé** avec les **décès domiciliés** INSEE : totaux par département 2008-2025 pour la charge des
  opérateurs 2025 et 2040 (seed `seed_funefrance__deces_domicilies_dep`), décès par sexe et âge 2023 (tableau DC1D)
  pour la mortalité, le SMR et la structure par âge (seed `seed_funefrance__deces_domicilies_age_dep_2023`).
  Restent au lieu du décès : les marts `deces` (séries par âge et sexe depuis 1980) et les taux de crémation,
  dont le numérateur est lui-même compté au lieu du crématorium.
- Niveau de vie et pauvreté de l'Île-de-France : **moyenne non pondérée** des 8 départements.
- Niveau de vie médian des 50 ans et plus : **moyenne pondérée de médianes**, donc approximation.
- Les corrélations portent sur ~87 départements : ce sont des **corrélations écologiques**, sans test de significativité.
- Projections : **hypothèses** (tendance de mortalité, surmortalité départementale et offre d'opérateurs constantes),
  pas des prévisions.
