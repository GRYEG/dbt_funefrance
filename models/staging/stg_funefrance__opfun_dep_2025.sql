-- Opérateurs funéraires 2025 par département
-- (référentiel rapprochement habilités / SIRENE 96.03Z / réseaux : source raw_data_pf.rapprochement_france)
with
rapprochement as (select * from {{ source('raw_data_pf', 'rapprochement_france') }})

select
    -- France métropolitaine hors Corse, Île-de-France regroupée sous 'IDF'
    case
        when departement in ('75','77','78','91','92','93','94','95') then 'IDF'
        else departement
    end as dep,
    departement,
    nom,
    autres_noms,
    adresse_ban,
    precision_geo,
    code_postal,
    commune,
    latitude,
    longitude,
    categorie,
    groupe,
    marque,
    siret,
    siren,
    telephone,
    email,
    url,
    habilite_national,
    liste_prefecture,
    num_habilitation,
    fin_habilitation_prefecture,
    activites_prefecture,
    dans_sirene_9603Z,
    dans_reseau,
    nb_siren_meme_adresse,
    nb_sources,
    sources
from rapprochement
where regexp_contains(departement, r'^(0[1-9]|1[0-9]|2[1-9]|[3-8][0-9]|9[0-5])$')
