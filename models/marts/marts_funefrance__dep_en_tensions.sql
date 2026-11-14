-- Départements en tension structurelle : les trois critères de marts_funefrance__dc_opfun_ratiopop réunis
-- Grain : dep
select *
from {{ ref('marts_funefrance__dc_opfun_ratiopop')}}
where en_tension = true
order by reg_avg_dc_opfun_2025 desc
