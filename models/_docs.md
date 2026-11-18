{% docs dep %}
Code du département (2 caractères), **France métropolitaine hors Corse**.
Les 8 départements d'Île-de-France (75, 77, 78, 91, 92, 93, 94, 95) sont regroupés sous le code **`IDF`**.
La Corse (2A, 2B), les DOM-TOM, l'étranger et les lieux inconnus sont exclus.
Ce découpage est commun à tout le projet pour que les jointures entre sources restent cohérentes.
{% enddocs %}

{% docs dep_deces %}
Département **du lieu de décès** (et non du lieu de résidence), selon le même découpage que `dep`
(métropole hors Corse, Île-de-France regroupée sous `IDF`).
Limite connue : les départements dotés de grands hôpitaux « importent » des décès de résidents voisins.
Les indicateurs de charge des opérateurs et de mortalité utilisent donc les décès domiciliés (`dep_domicile`).
{% enddocs %}

{% docs dep_domicile %}
Département **de résidence du défunt** (décès domiciliés INSEE), selon le même découpage que `dep`
(métropole hors Corse, Île-de-France regroupée sous `IDF`). Corrige le biais du lieu de décès : un décès
au CHU d'un département voisin revient au département où vivait le défunt.
{% enddocs %}

{% docs age_gp %}
Code de tranche d'âge INSEE :
`Y_LT18` (< 18 ans), `Y18T29`, `Y30T39`, `Y40T49`, `Y50T64`, `Y65T74`, `Y_GE75` (75 ans ou plus).
`_T` désigne l'ensemble de la population (tous âges), uniquement dans `int_funefrance__nvie_pauvrete_2023`.
{% enddocs %}

{% docs annee %}
Année de référence de la donnée.
{% enddocs %}

{% docs obs_value %}
Population (nombre d'habitants) de la tranche d'âge dans le département, recensement INSEE 2023.
{% enddocs %}

{% docs taux_brut %}
Taux brut de mortalité, **pour 1000 habitants** : décès ÷ population × 1000.
Dépend fortement de la structure par âge : un département âgé a mécaniquement un taux brut élevé.
{% enddocs %}

{% docs taux_std %}
Taux de mortalité **standardisé sur l'âge** (standardisation directe), pour 1000 habitants.
Somme des taux par tranche d'âge du département pondérés par la structure par âge de la
population de référence (France métropolitaine hors Corse). Permet de comparer les départements
**à âge égal**. Indicateur de comparaison : ce n'est pas un taux observé.
{% enddocs %}

{% docs ratio_std %}
Rapport `taux_brut / taux_std`. Mesure le **pur effet de la structure par âge** :
> 1 : population plus âgée que la référence ; < 1 : population plus jeune.
Exemple : 1,35 = 35 % de décès en plus uniquement dus à l'âge de la population.
{% enddocs %}

{% docs deces_attendus %}
Nombre de décès **attendus** si le département avait les taux de mortalité par âge de la population
de référence (France métropolitaine hors Corse) : somme sur les tranches d'âge de
population de la tranche × taux de mortalité de référence de la tranche.
{% enddocs %}

{% docs smr %}
**SMR** (Standardized Mortality Ratio, ratio standardisé de mortalité) : décès observés ÷ décès attendus
(standardisation **indirecte** sur l'âge).
> 1 : **surmortalité** à âge égal ; < 1 : sous-mortalité. Exemple : 1,12 = 12 % de décès en plus qu'attendu.
Contrairement à `ratio` (effet de l'âge seul), le SMR neutralise l'âge et mesure ce qui reste.
Décès ramenés au département de résidence : décès et population portent sur le même territoire.
{% enddocs %}

{% docs smr_ic95 %}
Borne de l'intervalle de confiance à 95 % du SMR (approximation log-normale, décès supposés suivre
une loi de Poisson) : SMR × exp(± 1,96 / √décès observés).
{% enddocs %}
