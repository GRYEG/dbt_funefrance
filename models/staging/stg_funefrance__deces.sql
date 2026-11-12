-- Décès individuels, France métropolitaine hors Corse (département du lieu de décès)
-- Grain : un acte de décès (dédoublonné)
-- Source : deces.deces_raw (fichier INSEE des personnes décédées, data.gouv.fr)

with
deces as (select * from {{ source('deces', 'deces_raw') }}),

base as (
    select
        sexe,
        -- département du lieu de décès : Île-de-France regroupée sous 'IDF'
        case
            when substr(code_insee_deces, 1, 2) in ('75','77','78','91','92','93','94','95') then 'IDF'
            else substr(code_insee_deces, 1, 2)
        end as dep,
        -- dates de naissance incomplètes : milieu de la période inconnue
        coalesce(
            safe.parse_date('%Y%m%d', date_naissance),
            if(substr(date_naissance, 5, 2) = '00',
                safe.parse_date('%Y%m%d', concat(substr(date_naissance, 1, 4), '0701')),   -- mois inconnu -> 1er juillet
                safe.parse_date('%Y%m%d', concat(substr(date_naissance, 1, 6), '15')))     -- jour inconnu ou impossible -> le 15
        ) as date_naissance,
        safe.parse_date('%Y%m%d', date_deces) as date_deces
    from deces
    where opposition = 'False'
        -- France métropolitaine hors Corse (01-95 sauf 20/2A/2B) : exclut Corse, DOM-TOM, étranger et lieux inconnus
        and regexp_contains(code_insee_deces, r'^(0[1-9]|1[0-9]|2[1-9]|[3-8][0-9]|9[0-5])')

    -- doublons INSEE : même acte de décès publié plusieurs fois (corrections de nom/prénoms d'un fichier à l'autre)
    -- on garde la version du fichier le plus récent, donc la plus corrigée
    qualify row_number() over (
        partition by date_naissance, date_deces, code_insee_deces,
                     coalesce(nullif(trim(numero_acte_deces), ''), concat(nom, prenoms))
        order by fichier_origine desc) = 1)

select
    sexe,
    dep,
    date_naissance,
    date_deces,
    extract(year from date_deces) as annee,
    date_diff(date_deces, date_naissance, year)
        - if(format_date('%m%d', date_deces) < format_date('%m%d', date_naissance), 1, 0) as age_deces
from base
