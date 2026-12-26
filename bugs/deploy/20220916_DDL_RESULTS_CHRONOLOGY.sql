-- Deploy bugs: 20220916_DDL_RESULTS_CHRONOLOGY

/****************************************************************************************************************
  Author        Roger Mähler
  Date          2022-09-16
  Description   Add chronology dating data to Bugs physical samples.
  Issue         https://github.com/humlab-sead/sead_change_control/issues/17
  Prerequisites	csvkit
  Reviewer
  Approver
  Idempotent    Yes
  Notes

	NOTE! Uses the csvkit Python package

	Install `pyenv` (if not already installed):
		% curl https://pyenv.run | bash
		% pyenv install PYTHON-VERSION
		% exec $SHELL
		% pyenv global PYTHON-VERSION
		% python -m pip install --upgrade pip

	Install `pipx` (if not already installed):
		% python -m pip install --user pipx
		% python -m pipx ensurepath

	Install `csvkit` (if not already installed):
		% pipx install csvkit

  Results Chronology

  2026-12-17: The import steps were moved here from sead_utility.import_pending_results_chronologies, and the new
  datasets, analysis entities and analysis entity ages get fixed IDs from two files (issue #486).


Proverna finns i Bugs, men vi måste ladda in senaste versionen
Båda flikarna ska laddas in.

Identifier: Identifierar physical sample i Bugs (och SEAD - måste mappas)
FINAL SELECTION: Ladda koder som börjar med "Chosen_" som en bitsekvens (enklare än att skapa typkoder då det kan finnas flera per post).
Bara Chosen_C14, Chosen_OtherRadio, Chosen_Calendar, Chosen_Period


Berörda tabeller:
tbl_chronologies: kopplas på Sample group ID

*****************************************************************************************************************/
\echo 'Importing data...';

begin;

-- This change as been backported to SEAD_DATABASE_MODEL/tables.sql
alter table tbl_analysis_entity_ages
    add column if not exists dating_specifier text;


\copy bugs_import.results_chronology_import ( "identifier","Chosen_C14","Chosen_OtherRadio","Chosen_Calendar","Chosen_Period","AgeFrom","AgeTo" ) from 'deploy/20220916_DDL_RESULTS_CHRONOLOGY/archeological_sites_csvcut.csv' with ( format csv,  header, quote '"', delimiter ',',  encoding 'utf-8' );

update bugs_import.results_chronology_import
    set "change_request" = '20220916_DDL_RESULTS_CHRONOLOGY',
        "source" = 'archeological_sites',
        "is_ok" = true
    where "source" is null;

\copy bugs_import.results_chronology_import ( "identifier","Chosen_C14","Chosen_OtherRadio","Chosen_Calendar","Chosen_Period","AgeFrom","AgeTo" ) from 'deploy/20220916_DDL_RESULTS_CHRONOLOGY/stratigraphic_sequences_csvcut.csv' with ( format csv,  header, quote '"', delimiter ',',  encoding 'utf-8' );

update bugs_import.results_chronology_import
    set "change_request" = '20220916_DDL_RESULTS_CHRONOLOGY',
        "source" = 'stratigraphic_sequences',
        "is_ok" = true
    where "source" is null;

with corrected_sample_names(faulty_sample_name, correct_sample_name) as (values
        ('apr-06', '2906/4'),     /* Strange Excel conversion */
        ('jun-21', '2721/6'),     /* Strange Excel conversion */
        ('Column_A_F4', 'F4'),
        ('Column_A_F5', 'F5'),
        ('Column_A_F6', 'F6'),
        ('Column_A_F7', 'F7'),
        ('Column_A_F8', 'F8'),
        ('Column_A_F9', 'F9'),
        ('Column_B_F10', 'F10'),
        ('Column_B_F11', 'F11'),
        ('Column_B_F12', 'F12'),
        ('Column_B_F13', 'F13'),
        ('Column_B_F14', 'F14'),
        ('Platform_S1', 'S1'),
        ('Platform_S2', 'S2'),
        ('_432', '#432'),
        ('_535', '#535'),
        ('_609', '#609'),
        ('_610', '#610'),
        ('Mummies', 'BugsPresence'),   /* NOTE! Mummies does not exist in SEAD sample group (only BugsPresence) */
        ('13-sep', '9/13'),
        ('14-sep', '9/14'),
        ('07-jun', '06-07'),
        ('1', '01'),
        ('2', '02'),
        ('3', '03'),
        ('4', '04'),
        ('5', '05'),
        ('6', '06'),
        ('8', '08'),
        ('sep-02', '5002/9'),         /* Strange Excel conversion */
        ('147_5-150cm', '147#5-150cm'),
        ('92_5-95cm', '92#5-95cm'),
        ('3b2', '3d2'),              /* Strange, typo? */
        ('3d3', '3b3')
    ) update bugs_import.results_chronology_import as t
        set sample_name = x.correct_sample_name
    from corrected_sample_names x
    where x.faulty_sample_name = t.sample_name;


with corrected_ages as (
    select *
    from (values
        ('9,00E+05', '900000'), ('1,00E+05', '100000'), ('3,00E+05', '300000'), ('4,00E+05', '400000')
    ) as Y(faulty_age, correct_age)
    ) update bugs_import.results_chronology_import as t
        set "AgeFrom" = x.correct_age
    from corrected_ages x
    where x.faulty_age = t."AgeFrom";

with corrected_ages as (
        select *
        from (values
            ('9,00E+05', '900000'), ('1,00E+05', '100000'), ('3,00E+05', '300000'), ('4,00E+05', '400000')
        ) as Y(faulty_age, correct_age)
    ) update bugs_import.results_chronology_import as t
        set "AgeTo" = x.correct_age
    from corrected_ages x
    where x.faulty_age = t."AgeTo";


/*********************************************************************************************************
  Import with fixed IDs (https://github.com/humlab-sead/sead_change_control/issues/486)

  These are the steps that sead_utility.import_pending_results_chronologies used to run for this change.
  The IDs of the new datasets, dataset submissions, analysis entities and analysis entity ages are not taken from
  sequences. They are read from three files, so every database gets the same IDs:

    dataset_ids.csv      count_sheet_code, dataset_id
    submission_ids.csv   count_sheet_code, submission_type_id, dataset_submission_id
    entity_ids.csv       physical_sample_id, analysis_entity_id, analysis_entity_age_id

  Dataset submissions are not tracked, but their IDs become the IDs of rows in the tracked table tbl_submission_tasks.

  A count sheet or physical sample that is missing from a file gets a NULL ID, and the insert fails.
*********************************************************************************************************/

create temporary table chronology_dataset_ids (
    "count_sheet_code" text primary key,
    "dataset_id" integer not null unique
);

create temporary table chronology_submission_ids (
    "count_sheet_code" text not null,
    "submission_type_id" integer not null,
    "dataset_submission_id" integer not null unique,
    primary key ("count_sheet_code", "submission_type_id")
);

create temporary table chronology_entity_ids (
    "physical_sample_id" integer primary key,
    "analysis_entity_id" integer not null unique,
    "analysis_entity_age_id" integer not null unique
);

\copy chronology_dataset_ids ( "count_sheet_code", "dataset_id" ) from 'deploy/20220916_DDL_RESULTS_CHRONOLOGY/dataset_ids.csv' with ( format csv, header, quote '"', delimiter ',', encoding 'utf-8' );

\copy chronology_submission_ids ( "count_sheet_code", "submission_type_id", "dataset_submission_id" ) from 'deploy/20220916_DDL_RESULTS_CHRONOLOGY/submission_ids.csv' with ( format csv, header, quote '"', delimiter ',', encoding 'utf-8' );

\copy chronology_entity_ids ( "physical_sample_id", "analysis_entity_id", "analysis_entity_age_id" ) from 'deploy/20220916_DDL_RESULTS_CHRONOLOGY/entity_ids.csv' with ( format csv, header, quote '"', delimiter ',', encoding 'utf-8' );

do $$
declare
    c_change_request constant text := '20220916_DDL_RESULTS_CHRONOLOGY';
    v_project_id integer;
    v_method_id integer;
    v_now timestamp with time zone := now();
begin

    /* Explode compound keys */
    update bugs_import.results_chronology_import
        set "site_name" = split_part("identifier", '|', 1),
            "count_sheet_code" = split_part("identifier", '|', 2),
            "sample_name" = split_part("identifier", '|', 3),
            "is_ok" = true
    where "change_request" = c_change_request;

    /* Add SEAD sample group identity */
    with bugs_translation as (
        select distinct "bugs_identifier" as count_sheet_code, "sead_reference_id" as sample_group_id
        from bugs_import."bugs_trace"
        where "bugs_table" = 'TCountsheet'
          and "sead_table" = 'tbl_sample_groups'
          and "manipulation_type" = 'INSERT'
    )
        update bugs_import.results_chronology_import d
           set "sample_group_id" = t."sample_group_id"
        from bugs_translation t
        where d."change_request" = c_change_request
          and t."count_sheet_code" = d."count_sheet_code";

    /* Assign SEAD identity to physical samples */
    update bugs_import.results_chronology_import d
       set physical_sample_id = t."physical_sample_id"
    from tbl_physical_samples t
    where d."change_request" = c_change_request
      and t."sample_group_id" = d."sample_group_id"
      and t."sample_name" = d."sample_name";

    update bugs_import.results_chronology_import
       set "is_ok" = false, "error" = 'No dating data'
    where "change_request" = c_change_request
      and "is_ok"
      and Coalesce("Chosen_C14", "Chosen_OtherRadio", "Chosen_Calendar", "Chosen_Period") is null;

    update bugs_import.results_chronology_import
        set "is_ok" = false, "error" = 'Unknown count sheet'
    where "change_request" = c_change_request
      and "is_ok"
      and "sample_group_id" is null;

    update bugs_import.results_chronology_import
        set "is_ok" = false, "error" = 'Unknown sample group'
    where "change_request" = c_change_request
      and "is_ok"
      and "physical_sample_id" is null;

    update bugs_import.results_chronology_import
        set "is_ok" = false, "error" = 'Invalid age range'
    where "AgeFrom" is not null
      and "AgeTo" is not null
      and coalesce("AgeTo"::int, "AgeFrom"::int) > coalesce("AgeFrom"::int, "AgeTo"::int);

    /* Dataset contacts are not tracked and take their IDs from a sequence */
    perform sead_utility.sync_sequences('public');

    v_project_id = (select project_id from tbl_projects where project_name = 'Swedish Biodiversity Data Infrastructure');
    v_method_id = (select method_id from tbl_methods where method_name = 'Composite chronology');

    /* One dataset for every count sheet, including count sheets with no accepted rows */
    create temporary table chronology_count_sheets as
        select c."count_sheet_code", m."dataset_id"
        from (
            select distinct "count_sheet_code"
            from bugs_import.results_chronology_import
            where "change_request" = c_change_request
        ) c
        left join chronology_dataset_ids m on m."count_sheet_code" = c."count_sheet_code";

    insert into tbl_datasets("dataset_id", "master_set_id", "data_type_id", "method_id", "project_id", "dataset_name")
        select s."dataset_id", 1 /* Bugs */, 44 /* Composite type */, v_method_id, v_project_id, format('simpledate_%s', s."count_sheet_code")
        from chronology_count_sheets s
        order by s."count_sheet_code";

    /* Two submissions for each dataset, types 8 and 3 */
    insert into tbl_dataset_submissions("dataset_submission_id", "dataset_id", "submission_type_id", "contact_id", "date_submitted", "notes", "date_updated")
        select i."dataset_submission_id", s."dataset_id", t."submission_type_id", 1, t."date_submitted", t."notes", v_now
        from chronology_count_sheets s
        cross join (values
            (8, v_now::text, 'Single data per sample for BugsCEP data as compiled from existing dating evidence by Francesca Pilotto and Philip Buckland for SBDI'),
            (3, '2021-10-28', 'Compilation and R code selection of optimal dates from BugsCEP into Excel.')
        ) as t("submission_type_id", "date_submitted", "notes")
        left join chronology_submission_ids i
          on i."count_sheet_code" = s."count_sheet_code"
         and i."submission_type_id" = t."submission_type_id"
        order by i."dataset_submission_id";

    insert into tbl_dataset_contacts("contact_id", "contact_type_id", "dataset_id")
        select 1, 6, s."dataset_id"
        from chronology_count_sheets s
        order by s."count_sheet_code";

    /* One analysis entity and one age for every accepted row */
    insert into tbl_analysis_entities("analysis_entity_id", "physical_sample_id", "dataset_id")
        select e."analysis_entity_id", r."physical_sample_id", s."dataset_id"
        from bugs_import.results_chronology_import r
        left join chronology_count_sheets s on s."count_sheet_code" = r."count_sheet_code"
        left join chronology_entity_ids e on e."physical_sample_id" = r."physical_sample_id"
        where r."change_request" = c_change_request
          and r."is_ok"
          and r."analysis_entity_id" is null
          and r."dataset_id" is null
        order by e."analysis_entity_id";

    insert into tbl_analysis_entity_ages("analysis_entity_age_id", "analysis_entity_id", "age", "age_older", "age_younger", "chronology_id", "dating_specifier")
        select e."analysis_entity_age_id", e."analysis_entity_id", null, r."AgeFrom"::int, r."AgeTo"::int, null,
            array_to_string(Array[
                case when r."Chosen_C14" = '1' or r."Chosen_C14" = 'True' then 'Chosen_C14' else null end,
                case when r."Chosen_OtherRadio" = '1' or r."Chosen_OtherRadio" = 'True' then 'Chosen_OtherRadio' else null end,
                case when r."Chosen_Calendar" = '1' or r."Chosen_Calendar" = 'True' then 'Chosen_Calendar' else null end,
                case when r."Chosen_Period" = '1' or r."Chosen_Period" = 'True' then 'Chosen_Period' else null end
            ], ';', null)
        from bugs_import.results_chronology_import r
        left join chronology_entity_ids e on e."physical_sample_id" = r."physical_sample_id"
        where r."change_request" = c_change_request
          and r."is_ok"
          and r."analysis_entity_id" is null
          and r."dataset_id" is null
        order by e."analysis_entity_age_id";

    /* Record the new IDs in the staging table */
    update bugs_import.results_chronology_import r
        set "analysis_entity_id" = e."analysis_entity_id",
            "dataset_id" = s."dataset_id"
    from chronology_entity_ids e, chronology_count_sheets s
    where e."physical_sample_id" = r."physical_sample_id"
      and s."count_sheet_code" = r."count_sheet_code"
      and r."change_request" = c_change_request
      and r."is_ok"
      and r."analysis_entity_id" is null
      and r."dataset_id" is null;

    /* Tracked tables have no sequences. This call only syncs the sequences of tables that are not tracked. */
    perform sead_utility.sync_sequences('public');

    drop table chronology_count_sheets;

end $$;

drop table chronology_dataset_ids;
drop table chronology_submission_ids;
drop table chronology_entity_ids;

commit;

/* Fix faulty sample names

    -- candidate correct sample names for groups with faulty sample names:
    with faulty_sample_names as (
        select sample_group_id, sample_name --, sample_name as corrected_sample_name
        from results_chronology_temp
        where sample_group_id is not NULL
        and physical_sample_id is null
        and not Coalesce("Chosen_C14", "Chosen_OtherRadio", "Chosen_Calendar", "Chosen_Period") is null
    )
        select sample_group_id, string_agg(ps.sample_name, ', ')
        from tbl_physical_samples ps
        join tbl_sample_groups pg using (sample_group_id)
        where sample_group_id in (
            select sample_group_id
            from faulty_sample_names
        )
        group by sample_group_id

*/
