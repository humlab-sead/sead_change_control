-- Deploy utility: 20241112_DDL_RESULTS_CHRONOLOGY_IMPORT_UDF

/****************************************************************************************************************
  Author        Roger Mähler
  Date          2024-11-12
  Description   Helper UDF for importing and keeping track of chronology data import
  Issue         https://github.com/humlab-sead/sead_change_control/issues/315
  Prerequisites 
  Reviewer      
  Approver      
  Idempotent    Yes
  Notes         Related to https://github.com/humlab-sead/sead_change_control/issues/17
                and  https://github.com/humlab-sead/sead_change_control/issues/2
                2026-12-17: The import body was removed (https://github.com/humlab-sead/sead_change_control/issues/486).
                The function now raises an error. It created tracked rows (datasets, analysis entities and ages)
                with IDs from sequences. The only change in a plan that used it, bugs:20220916_DDL_RESULTS_CHRONOLOGY,
                now inserts the same rows with fixed IDs. Revise the function before it is used again.
*****************************************************************************************************************/

begin;
do $$
begin

    call sead_utility.drop_table('bugs_import.results_chronology_import');

    create table if not exists bugs_import.results_chronology_import (
        "id" serial primary key,
        "change_request" text,
        "source" text,

        "timestamp" timestamp with time zone DEFAULT now(),

        /* source data */
        "identifier" text,
        "Chosen_C14" text,
        "Chosen_OtherRadio" text,
        "Chosen_Calendar" text,
        "Chosen_Period" text,
        "AgeFrom" text,
        "AgeTo" text,

        /* identifier fields */
        "site_name" text,
        "count_sheet_code" text,
        "sample_name" text,
        
        /* linked entities */
        "sample_group_id" int,
        "physical_sample_id" int,

        /* added entities */
        "analysis_entity_id" int,
        "dataset_id" int,

        "is_ok" boolean,
        "error" text
    );
    

    create or replace function sead_utility.import_pending_results_chronologies(p_change_request text)
        returns void
        language plpgsql
    as $xyz$
    begin
        raise exception 'sead_utility.import_pending_results_chronologies is no longer valid and must be revised before it is used';
    end $xyz$;
   
end $$;
commit;
