-- Statut de tension d'un département, à partir des trois critères (booléens)
-- La forte charge des opérateurs fait la tension ; l'âge et la surmortalité la qualifient.
-- Utilisée en 2025 (marts_funefrance__dc_opfun_ratiopop) et en 2040 (marts_funefrance__projection_opfun_dep_2040).
{% macro statut_tension(charge, pop_agee, surmortalite) %}
    case
        when ({{ charge }}) is null then 'données insuffisantes'
        when not ({{ charge }}) then 'pas de forte charge'
        when ({{ pop_agee }}) is null or ({{ surmortalite }}) is null then 'données insuffisantes'
        when ({{ pop_agee }}) and ({{ surmortalite }}) then 'tension prioritaire'
        when ({{ pop_agee }}) then 'tension et vieillissement'
        when ({{ surmortalite }}) then 'tension et surmortalité'
        else 'tension'
    end
{% endmacro %}
