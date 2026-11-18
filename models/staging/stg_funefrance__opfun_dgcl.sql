-- Établissements funéraires habilités, liste nationale DGCL (data.gouv.fr, version du 30/07/2026)
-- Grain : un établissement habilité (doublons exacts retirés)
-- Périmètre : France métropolitaine hors Corse, Île-de-France regroupée (département déduit du code postal)

with
lof as (select * from {{ source('opfun_datagouv', 'operateurs_habilites_raw') }}),

base as (
    select
        trim(raison_sociale) as raison_sociale,
        trim(adresse) as adresse,
        trim(ville) as ville,
        trim(code_postal) as code_postal,
        telephone,
        prestations,
        substr(trim(code_postal), 1, 2) as dep_cp
    from lof
    -- doublons exacts : même raison sociale, même adresse, même code postal
    qualify row_number() over (
        partition by coalesce(raison_sociale, ''), coalesce(adresse, ''), coalesce(code_postal, '')
        order by prestations) = 1)

select
    case when dep_cp in ('75','77','78','91','92','93','94','95') then 'IDF' else dep_cp end as dep,
    raison_sociale,
    adresse,
    ville,
    code_postal,
    telephone,
    prestations,
    -- activité 2 de l'art. L2223-19 : ce qui fait une pompe funèbre
    regexp_contains(lower(coalesce(prestations, '')), r"organisation des obs[eè]ques") as organise_obseques,
    -- services municipaux (régies) : exclus du comptage, comme dans les vérifications préfectorales
    regexp_contains(upper(coalesce(raison_sociale, '')), r'COMMUNE|MAIRIE|VILLE D|R[EÉ]GIE|CCAS|SIVOM|SIVU') as regie
from base
where regexp_contains(dep_cp, r'^(0[1-9]|1[0-9]|2[1-9]|[3-8][0-9]|9[0-5])$')
