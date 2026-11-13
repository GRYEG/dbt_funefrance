-- Test générique : unicité d'une combinaison de colonnes (le « grain » d'un modèle).
-- Échoue s'il existe plusieurs lignes pour une même combinaison.
-- Usage dans un .yml :
--   data_tests:
--     - unique_combination:
--         arguments:
--           columns: [dep, age_gp]

{% test unique_combination(model, columns) %}

select
    {{ columns | join(', ') }},
    count(*) as nb_lignes
from {{ model }}
group by {{ columns | join(', ') }}
having count(*) > 1

{% endtest %}
