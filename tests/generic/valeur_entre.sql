-- Test générique : la colonne reste dans un intervalle [min, max] plausible.
-- Les NULL sont ignorés (à combiner avec not_null si besoin).
-- Usage dans un .yml :
--   - name: taux_std
--     data_tests:
--       - valeur_entre:
--           arguments:
--             min: 0
--             max: 50

{% test valeur_entre(model, column_name, min, max) %}

select {{ column_name }}
from {{ model }}
where {{ column_name }} < {{ min }}
   or {{ column_name }} > {{ max }}

{% endtest %}
