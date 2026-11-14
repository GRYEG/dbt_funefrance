-- Décès 2025 par opérateur de pompes funèbres : département et sa région côte à côte
-- Grain : dep

with 

dp as ( select * from {{ ref('marts_funefrance__dc_opfun_dep_2025')}}),
reg as ( select * from {{ ref('marts_funefrance__dc_opfun_region_2025')}}),
sd as ( select * from {{ ref('seed_funefrance__dep_region')}})

select 
    dp.annee,
    sd.region,
    dp.dep,
    dp.avg_dc_per_opfun as dep_avg_dc_opfun,
    reg.avg_dc_per_opfun as reg_avg_dc_opfun
from dp 
left join sd using (dep)
left join reg on reg.region = sd.region
order by sd.region, dp.dep