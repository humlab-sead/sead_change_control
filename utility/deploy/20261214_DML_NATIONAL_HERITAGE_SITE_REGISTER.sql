-- Deploy utility: 20261214_DML_NATIONAL_HERITAGE_SITE_REGISTER
/****************************************************************************************************************
  Author        Roger Mähler
  Date          2026-12-14
  Description   Add copy of RAÄ site register to improve reconciliation
  Issue         https://github.com/humlab-sead/sead_change_control/issues/491
  Prerequisites 
  Reviewer      
  Approver      
  Idempotent    Yes
  Notes


[**Kulturhistoriska lämningar – Produktbeskrivning (PDF)**](https://catalog.raa.se/store/1/resource/217)
Riksantikvarieämbetet · 30 september 2025 · 8 sidor
Avsnitt 4.1.1.1, *Lämning*, på sidorna 4–5 innehåller attributbeskrivningarna.

| Kolumn                            | Datatyp¹  | Beskrivning                                                                                    |
| --------------------------------- | --------- | ---------------------------------------------------------------------------------------------- |
| `fid`                             | Integer   | Tekniskt rad-ID, sannolikt från GeoPackage.                                                    |
| `uuid`                            | UUID      | Lämningens unika identifierare hos RAÄ.                                                        |
| `lamningsnummer`                  | Text      | Lämningens beteckning i Kulturmiljöregistret (KMR).                                            |
| `raa_nummer`                      | Text      | Äldre identifierare från tiden före KMR (FMIS).                                                |
| `lamningstyp`                     | Text      | Klassificering enligt RAÄ:s lämningstypslista.                                                 |
| `url`                             | Text      | Webbadress till lämningens post i Fornsök.                                                     |
| `beskrivning`                     | Text      | Fritextbeskrivning av lämningen.                                                               |
| `publicerad_av`                   | Text      | Organisation som publicerat aktuell version.                                                   |
| `publiceringsdatum`               | Timestamp | Publiceringstidpunkt för aktuell version.                                                      |
| `uttagsdatum`                     | Date      | Datum då datauttaget skapades.                                                                 |
| `antikvariskbedomning`            | Text      | Bedömning av lämningens antikvariska och rättsliga status.                                     |
| `antikvariskbedomning_motivering` | Text      | Motivering till den antikvariska bedömningen.                                                  |
| `aktualitetstatus`                | Text      | Registreringsstatus, exempelvis om lämningen har verifierats i fält.                           |
| `skadestatus`                     | Text      | Omfattning av fysisk skada på lämningen.                                                       |
| `undersokningsstatus`             | Text      | I vilken omfattning lämningen undersökts arkeologiskt.                                         |
| `placering`                       | Text      | Lämningens placering och synlighet, bland annat för kartredovisning.                           |
| `terrang`                         | Text      | Topografi, jordart, markanvändning och omgivande vegetation.                                   |
| `orientering`                     | Text      | Lägesbeskrivning i förhållande till fasta referenspunkter i landskapet.                        |
| `tradition`                       | Text      | Muntliga eller skriftliga traditioner knutna till lämningen.                                   |
| `lamningsnamn`                    | Text      | Lämningens eventuella egennamn.                                                                |
| `lan`                             | Text      | Ett eller flera berörda län.                                                                   |
| `kommun`                          | Text      | En eller flera berörda kommuner.                                                               |
| `socken`                          | Text      | En eller flera berörda socknar.                                                                |
| `inspire_ruin`                    | Boolean   | Markering av bebyggelselämningar med synliga konstruktionsrester enligt EU:s INSPIRE-direktiv. |


[image](https://www.google.com/s2/favicons?domain=https://catalog.raa.se\&sz=32)

| Dokumentation                                                                                                                                                                                                                              | Relevans                                    |
| ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ------------------------------------------- |
| [Handledningar och lämningstypslistor](https://www.raa.se/hitta-information/fornreg/handledningar-och-manualer-for-fornreg/?utm_source=chatgpt.com)                                                                                        | Klassificering av lämningstyper             |
| [Antikvarisk bedömning och lämningens status](https://www.raa.se/hitta-information/fornreg/handledningar-och-manualer-for-fornreg/hjalptexter-i-fornreg/hjalptext-for-antikvarisk-bedomning-och-lamningens-status/?utm_source=chatgpt.com) | Bedömningar, skade- och undersökningsstatus |
| [Läge och utbredning](https://www.raa.se/hitta-information/fornreg/handledningar-och-manualer-for-fornreg/hjalptexter-i-fornreg/hjalptext-for-lage-och-utbredning/?utm_source=chatgpt.com)                                                 | Placering och orientering                   |
| [Övrig lämningsinformation](https://www.raa.se/hitta-information/fornreg/handledningar-och-manualer-for-fornreg/hjalptexter-i-fornreg/hjalptext-for-ovrig-lamningsinformation/?utm_source=chatgpt.com)                                     | Terräng, tradition och namn                 |
| [API-dokumentation (Swagger)](https://pub.raa.se/datauttag/swagger/index.html?utm_source=chatgpt.com)                                                                                                                                      | Maskinell åtkomst och uppdateringar         |


*****************************************************************************************************************/

begin;

drop schema if exists national_heritage_register cascade;

create schema if not exists national_heritage_register;

grant all on schema national_heritage_register to public;
grant all on all tables in schema national_heritage_register to public;
grant all on all sequences in schema national_heritage_register to public;
grant all on all functions in schema national_heritage_register to public;

drop table if exists national_heritage_register.sites_sweden;

-- create table national_heritage_register.sites_sweden (
--     "fid"                             bigint,
--     "uuid"                            uuid PRIMARY KEY,
--     "lamningsnummer"                  text,
--     "raa_nummer"                      text,
--     "lamningstyp"                     text,
--     "url"                             text,
--     "beskrivning"                     text,
--     "publicerad_av"                   text,
--     "publiceringsdatum"               timestamp without time zone,
--     "uttagsdatum"                     date,
--     "antikvariskbedomning"             text,
--     "antikvariskbedomning_motivering"  text,
--     "aktualitetstatus"                text,
--     "skadestatus"                     text,
--     "undersokningsstatus"             text,
--     "placering"                       text,
--     "terrang"                         text,
--     "orientering"                     text,
--     "tradition"                       text,
--     "lamningsnamn"                    text,
--     "lan"                             text,
--     "kommun"                          text,
--     "socken"                          text,
--     "inspire_ruin"                    boolean
-- );

create table national_heritage_register.sites_sweden (
    uuid                uuid PRIMARY KEY,
    lamningsnummer      text,
    raa_nummer          text,
    lamningstyp         text,
    lamningsnamn         text,
    antikvariskbedomning text,
    lan                 text,
    kommun              text,
    socken              text
);

-- \cd /repo/utility/deploy

-- \copy national_heritage_register.sites_sweden (fid,uuid,lamningsnummer,raa_nummer,lamningstyp,url,beskrivning,publicerad_av,publiceringsdatum,uttagsdatum,antikvariskbedomning,antikvariskbedomning_motivering,aktualitetstatus,skadestatus,undersokningsstatus,placering,terrang,orientering,tradition,lamningsnamn,lan,kommun,socken,inspire_ruin) from '20261214_DML_NATIONAL_HERITAGE_SITE_REGISTER/national_heritage_register_sites_sweden_2026.csv' with (FORMAT csv, HEADER, ENCODING 'latin-1');
\copy national_heritage_register.sites_sweden FROM PROGRAM 'csvcut -e latin-1 -c uuid,lamningsnummer,raa_nummer,lamningstyp,lamningsnamn,antikvariskbedomning,lan,kommun,socken utility/deploy/20261214_DML_NATIONAL_HERITAGE_SITE_REGISTER/national_heritage_register_sites_sweden_2026.csv' WITH (FORMAT CSV, HEADER, ENCODING 'utf-8');

create index idx_sites_sweden_lamningsnummer on national_heritage_register.sites_sweden (lamningsnummer);
create index idx_sites_sweden_raa_nummer on national_heritage_register.sites_sweden (raa_nummer);
create index idx_sites_sweden_lamningstyp on national_heritage_register.sites_sweden (lamningstyp);
create index idx_sites_sweden_lamningsnamn on national_heritage_register.sites_sweden (lamningsnamn);
create index idx_sites_sweden_lan on national_heritage_register.sites_sweden (lan);
create index idx_sites_sweden_kommun on national_heritage_register.sites_sweden (kommun);
create index idx_sites_sweden_socken on national_heritage_register.sites_sweden (socken);
commit;

