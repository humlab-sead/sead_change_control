-- Deploy sead_model: 20260830_DML_SUBMISSION_MODEL_MIGRATE

/****************************************************************************************************************
  Author        Roger Mähler
  Date          2026-08-30
  Description   Migrate existing data to fit new submission model
  Issue         https://github.com/humlab-sead/sead_change_control/issues/450
  Prerequisites
  Reviewer
  Approver
  Idempotent    Yes
  Notes         Migrate existing data to fit new submission model.
*****************************************************************************************************************/

set client_encoding = 'UTF8';
set client_min_messages = warning;


create or replace function fn_reset_sequence( p_table_name text, p_column_name text )
    returns void language plpgsql as $$
    declare
        v_sequence_name text;
        v_max_id bigint;
    begin
    v_sequence_name := pg_get_serial_sequence(p_table_name, p_column_name);
    execute format( 'select max(%I) from %I', p_column_name, p_table_name ) into v_max_id;
    perform setval( v_sequence_name, coalesce(v_max_id, 1), v_max_id is not null );
end;
$$;

create or replace function fn_parse_legacy_submission_date(p_date_submitted text)
    returns date language sql immutable as $$
    select case
        when btrim(p_date_submitted) ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}'
            then substring(btrim(p_date_submitted) from 1 for 10)::date
        when btrim(p_date_submitted) ~ '^[0-9]{4}-[0-9]{2}$'
            then (btrim(p_date_submitted) || '-01')::date
        when btrim(p_date_submitted) ~ '^[0-9]{4}$'
            then (btrim(p_date_submitted) || '-01-01')::date
        else null
    end;
$$;

create or replace function fn_migrate_submissions()
    returns void language plpgsql 
    as $$
    declare
        v_data_provider_id integer;
        migrated_provider_count integer;
        migrated_submission_count integer;
    begin

    begin

        if (select count(*) from tbl_submissions) > 0 then
            raise exception SQLSTATE 'GUARD';
        end if;

        if not exists (select 1 from tbl_contact_types where contact_type_id = 2)
           or not exists (select 1 from tbl_contact_types where contact_type_id = 4) then
            raise exception 'Contact types 2 (Analysed by) and 4 (Samples taken by) are required';
        end if;

        /*********************************************************************************************************************
        ** MAL submission
        **********************************************************************************************************************/

        v_data_provider_id := 2;
        perform fn_migrate_submission(
            p_dataset_ids => ARRAY(
                select dataset_id
                from tbl_datasets
                where master_set_id = v_data_provider_id
            ),
            p_data_provider_id => v_data_provider_id,
            p_submission_name => 'Environmental Archaeology Lab (Umeå)/MAL',
            p_submission_id => 1,
            p_submission_state_id => 2,
            p_biblio_id => null,
            p_upload_date => null,
            p_submission_date => '2010-01-01',
            p_submission_identifier => '20100101_DML_SUBMISSION_MAL_000_COMMIT',
            p_issue_identifier => 'https://github.com/humlab-sead/sead_change_control/issues/221',
            p_author => null,
            p_notes => 'Initial MAL data (equivalent to sead_master_9).',
            p_source_name => 'sead_master_9',
            p_data_types => 'archaeobotany,pollen'
        );

        /*********************************************************************************************************************
        ** BugsCEP submission
        **********************************************************************************************************************/

        v_data_provider_id := 1;
        perform fn_migrate_submission(
            p_dataset_ids => ARRAY(
                select dataset_id
                from tbl_datasets
                where master_set_id = v_data_provider_id
            ),
            p_submission_id => 2,
            p_data_provider_id => v_data_provider_id,
            p_submission_name => 'BugsCEP submission (Shape Shifter)',
            p_submission_state_id => 2,
            p_biblio_id => null,
            p_upload_date => null,
            p_submission_date => '2023-12-19',
            p_submission_identifier => '20231211_DML_SUBMISSION_BUGS_20231219_COMMIT',
            p_issue_identifier => 'https://github.com/humlab-sead/sead_change_control/issues/162',
            p_author => null,
            p_notes => 'Full (inital) non-incremental import of BugsCEP data version 20230705.',
            p_source_name => 'bugsdata_20230705.mdb',
            p_data_types => 'palaeoentomology,entomology'
        );

        /*********************************************************************************************************************
        ** Ceramics submission
        **********************************************************************************************************************/

        v_data_provider_id := 3;
        perform fn_migrate_submission(
            p_dataset_ids => ARRAY(
                select dataset_id
                from tbl_datasets
                where master_set_id = v_data_provider_id
            ),
            p_submission_id => 3,
            p_data_provider_id => v_data_provider_id,
            p_submission_name => 'The Laboratory for Ceramic Research (Lund/KFL)',
            p_submission_state_id => 2,
            p_biblio_id => null,
            p_upload_date => null,
            p_submission_date => null,
            p_submission_identifier => '20200109_DML_SUBMISSION_CERAMICS_COMMIT',
            p_issue_identifier => 'https://github.com/humlab-sead/sead_change_control/issues/205',
            p_author => null,
            p_notes => 'Related to https://github.com/humlab-sead/sead_change_control/issues/20',
            p_source_name => 'ceramics_data_latest_20200107.xlsx',
            p_data_types => 'ceramics'
        );

        /*********************************************************************************************************************
        ** Dendrochronology submission
        **********************************************************************************************************************/

        v_data_provider_id := 10;
        perform fn_migrate_submission(
            p_dataset_ids => ARRAY(
                select distinct dataset_id
                from tbl_dendro
                join tbl_analysis_entities using (analysis_entity_id)
                join tbl_datasets using (dataset_id)
                where master_set_id = v_data_provider_id
            ),
            p_submission_id => 4,
            p_data_provider_id => v_data_provider_id,
            p_submission_name => 'Dendrochronology pilot project (Lund)',
            p_submission_state_id => 2,
            p_biblio_id => null,
            p_upload_date => null,
            p_submission_date => null,
            p_submission_identifier => '20240119_DML_SUBMISSION_DENDROCHRONOLOGY_COMMIT',
            p_issue_identifier => 'https://github.com/humlab-sead/sead_change_control/issues/218',
            p_author => null,
            p_notes => null,
            p_source_name => 'building_dendro_2023-12_import_v6.xlsx',
            p_data_types => 'dendrochronology'
        );

        /*********************************************************************************************************************
        ** aDNA submission
        **********************************************************************************************************************/

        v_data_provider_id := 12;
        perform fn_migrate_submission(
            p_dataset_ids => ARRAY(
                select dataset_id
                from tbl_datasets
                where master_set_id = v_data_provider_id
            ),
            p_submission_id => 5,
            p_data_provider_id => v_data_provider_id,
            p_submission_name => 'SciLifelab Ancient DNA Pilot Project',
            p_submission_state_id => 2,
            p_biblio_id => null,
            p_upload_date => '2025-02-17',
            p_submission_date => '2024-11-14',
            p_submission_identifier => '20250108_DML_SUBMISSION_ADNA_001_COMMIT',
            p_issue_identifier => 'https://github.com/humlab-sead/sead_change_control/issues/329',
            p_author => null,
            p_notes => E'Import options:\ncheck_only: false\ndata_types: adna\ndbname: sead_staging_202414_adna\ndump_to_csv: true\nfilename: data/input/SEAD_aDNA_data_20241114_RM.xlsx\noutput_folder: ./data/output/\nsubmission_id: \nsubmission_name: 20250108_DML_SUBMISSION_ADNA_001_COMMIT\ntable_names: \ntimestamp: false\ntransfer_format: csv\nuser:',
            p_source_name => 'https://github.com/user-attachments/files/18618551/SEAD_aDNA_data_20241114_RM.xlsx',
            p_data_types => 'adna'
        );

        /*********************************************************************************************************************
        ** Lund living trees submission
        **********************************************************************************************************************/
        -- select 27032 + 4534
        -- total        31566
        -- pilot        27032
        -- living tree  4534
        v_data_provider_id := 10;
        perform fn_migrate_submission(
            p_dataset_ids => ARRAY(
                select dataset_id
                from tbl_datasets
                where master_set_id = v_data_provider_id
                  and dataset_id not in (
                    select distinct dataset_id
                    from tbl_dendro
                    join tbl_analysis_entities using (analysis_entity_id)
                    join tbl_datasets using (dataset_id)
                    where master_set_id = v_data_provider_id
                )
            ),
            p_submission_id => 6,
            p_data_provider_id => v_data_provider_id,
            p_submission_name => 'Lund Living Trees',
            p_submission_state_id => 2,
            p_biblio_id => null,
            p_upload_date => '2025-03-07',
            p_submission_date => '2023-12-31',
            p_submission_identifier => '20241213_DML_SUBMISSION_LUND_LIVING_TREES_COMMIT',
            p_issue_identifier => 'https://github.com/humlab-sead/sead_change_control/issues/348',
            p_author => null,
            p_notes => E'Living tree data from Lund Dendrochronology, 2023-12\ncheck_only: false\ndata_types: dendrochronology\ndbname: sead_staging_202502_living_trees\ndump_to_csv: true\nexplode: true\nfilename: /home/roger/source/sead_clearinghouse_import//data/dendro/lund_living_trees_20241213/lund_living_trees_20241213_RM.xlsx\nhost: null\noutput_folder: /home/roger/source/sead_clearinghouse_import//data/dendro/lund_living_trees_20241213/output\nport: 5432\nregister: true\nskip: false\nsubmission_id: null\nsubmission_name: 20241213_DML_LUND_LIVING_TREES_COMMIT\ntable_names: null\ntidy_xml: false\ntimestamp: false\ntransfer_format: csv\nuser: null\nxml_filename: null',
            p_source_name => 'lund_living_trees_20241213_RM.xlsx',
            p_data_types => 'dendrochronology'
        );

        alter table tbl_datasets
            alter column submission_id set not null;

        
    exception when sqlstate 'GUARD' then
        raise notice 'ALREADY EXECUTED';
    end;
    
end $$;


create or replace function fn_migrate_submission(
    p_dataset_ids int[],
    p_submission_id int,
    p_data_provider_id integer, 
    p_submission_name text,
    p_submission_state_id integer,
    p_biblio_id integer DEFAULT NULL,
    p_upload_date date DEFAULT NULL,
    p_submission_date date DEFAULT NULL,
    p_submission_identifier text DEFAULT NULL,
    p_issue_identifier text DEFAULT NULL,
    p_author text DEFAULT NULL,
    p_notes text DEFAULT NULL,
    p_source_name text DEFAULT NULL,
    p_data_types text DEFAULT NULL,
    p_submission_uuid uuid DEFAULT gen_random_uuid()

    ) returns void language plpgsql
    as $$
    declare
        v_data_provider_code text;
    begin

    /* Parameter checks */

    -- 1. p_dataset_ids must all exist in the tbl_datasets table
    -- 2. p_submission_id must exist in the tbl_submissions table
    -- 3. p_data_provider_id must exist in the tbl_data_providers table
    -- 4. p_submission_name must not be null
    -- 5. p_submission_state_id must exist in the tbl_submission_states table
    -- 6. p_biblio_id must exist in the tbl_biblios table if not null
    -- 7. p_upload_date must not be null
    -- 8. p_submission_date must not be null
    -- 9. p_submission_identifier must not be null
    -- 10. p_issue_identifier must not be null
    -- 11. p_author must not be null
    -- 12. p_notes must not be null
    -- 13. p_source_name must not be null
    -- 14. p_data_types must not be null
    
    /***************************************************************************************************************
     ** Step 1: Migrate submission tasks.
     **         These are derived from dataset submissions based on submission types not in (10, 11).
     ***************************************************************************************************************/

    v_data_provider_code := (
        select data_provider_code
        from tbl_data_providers
        where data_provider_id = p_data_provider_id
    );

    if v_data_provider_code is null then
        raise exception 'Data provider not found or code is missing for ID %', p_data_provider_id;
    end if;

    insert into tbl_submissions (
        submission_id,
        data_provider_id,
        submission_name,
        submission_state_id,
        biblio_id,
        upload_date,
        submission_date,
        submission_identifier,
        issue_identifier,
        author,
        notes,
        source_name,
        data_types
    )
        values (
            p_submission_id,
            p_data_provider_id,
            p_submission_name,
            p_submission_state_id,
            p_biblio_id,
            p_upload_date,
            p_submission_date,
            p_submission_identifier,
            p_issue_identifier,
            p_author,
            p_notes,
            p_source_name,
            p_data_types
        );
        
    perform fn_reset_sequence('tbl_submissions', 'submission_id');

    /***************************************************************************************************************
     ** Step 2: Migrate submission tasks.
     **         These are derived from dataset submissions based on submission types not in (10, 11).
     ***************************************************************************************************************/

    insert into tbl_submission_tasks (
        submission_task_id,
        submission_task_type_id,
        contact_id,
        submission_id,
        biblio_id,
        event_date,
        notes
    )
        select
            source.dataset_submission_id,
            source.submission_type_id,
            source.contact_id,
            p_submission_id,
            datasets.biblio_id,
            fn_parse_legacy_submission_date(source.date_submitted),
            source.notes
        from tbl_dataset_submissions source
        join tbl_datasets datasets on datasets.dataset_id = source.dataset_id
        where source.submission_type_id not in (10, 11)
        and source.dataset_id = any(p_dataset_ids);

    /***************************************************************************************************************
     ** Step 3: Move tasks with submission types 10 and 11 to dataset contacts
     **         These are dataset-related tasks that are currently incorrectly recorded as submission tasks.
     ***************************************************************************************************************/

    insert into tbl_dataset_contacts (contact_id, contact_type_id, dataset_id, event_date)
        select distinct
            source.contact_id,
            case source.submission_type_id
                when 10 then 4
                when 11 then 2
            end,
            source.dataset_id,
            fn_parse_legacy_submission_date(source.date_submitted)
        from tbl_dataset_submissions source
        where source.dataset_id = any(p_dataset_ids)
          and source.submission_type_id in (10, 11)
          and not exists (
                select 1
                from tbl_dataset_contacts target
                where target.dataset_id = source.dataset_id
                and target.contact_id = source.contact_id
                and target.contact_type_id = case source.submission_type_id
                    when 10 then 4
                    when 11 then 2
                end
                and target.event_date is not distinct from fn_parse_legacy_submission_date(source.date_submitted)
            );


    /* Step 4: Update datasets with the new submission ID */

    update tbl_datasets
        set submission_id = p_submission_id
    where dataset_id = any(p_dataset_ids);

    if (
        select count(*)
        from tbl_submission_tasks
        where submission_id = p_submission_id
    ) <> (
        select count(*)
        from tbl_dataset_submissions
        where dataset_id = any(p_dataset_ids)
          and submission_type_id not in (10, 11)
    ) then
        raise exception 'Submission task migration count mismatch';
    end if;

    if exists (
        select 1
        from tbl_datasets datasets
        where datasets.dataset_id = any(p_dataset_ids)
          and datasets.submission_id is null
    ) then
        raise exception 'One or more datasets have no migrated submission';
    end if;

end;
$$;

do $$
begin


    /*********************************************************************************************************************
    ** Initialize data providers from tbl_dataset_masters
    **********************************************************************************************************************/

    if not exists (select 1 from public.tbl_data_providers) then
      insert into public.tbl_data_providers (data_provider_id, data_provider_code, data_provider_name, notes, contact_id, biblio_id, url)
        values
            ( 1, 'bugscep', 'Bugs database', 'The Bugs Coleopteran Ecology Package (BugsCEP), and all earlier versions. Data imported from this system or marked as belonging to it. Quaternary fossil insects.', NULL, NULL, 'http://www.bugscep.com/'),
            ( 2, 'mal',  'Environmental Archaeology Lab (Umeå)/MAL', 'Data created by staff at the Environmental Archaeology Lab, Umeå University, Sweden.', NULL, NULL, 'https://www.umu.se/forskning/infrastruktur/mal/'),
            ( 3, 'ceramic_kfl', 'The Laboratory for Ceramic Research (Lund/KFL)', 'Data created by staff at the Laboratory for Ceramic Research at Lund University, Sweden.', NULL, NULL, 'http://www.geology.lu.se/research/laboratories-equipment/the-laboratory-for-ceramic-research'),
            ( 4, 'swedigarch', 'Swedish National Infrastructure for Digital Archaeology (Swedigarch)', 'Data curated at the Swedish National Infrastructure for Digital Archaeology (Swedigarch), Sweden.', NULL, NULL, 'https://swedigarch.se/'),
            (10, 'dendro_lund', 'The Laboratory for Wood Anatomy and Dendrochronology (Lund)', NULL, NULL, NULL, 'https://www.geology.lu.se/research/laboratories-equipment/the-laboratory-for-wood-anatomy-and-dendrochronology'),
            (11, 'afl_sth', 'Archaeological Research Laboratory (Stockholm/KFL)', NULL, NULL, NULL, 'https://www.su.se/enheter/institutionen-for-arkeologi-och-antikens-kultur'),
            (12, 'scilifelab', 'SciLifelab Ancient DNA', NULL, NULL, 762, 'https://www.scilifelab.se/units/ancient-dna/'),
            (13, 'dendro_sth', 'Dendrochronology (Stockholm)', NULL, NULL, NULL, 'https://www.su.se/enheter/institutionen-for-naturgeografi/forskning/infrastruktur/stockholms-dendrokronologiska-laboratorium'),
            (14, 'dendro_guld', 'Dendrochronology (Gothenburg)', NULL, NULL, NULL, 'https://www.gu.se/en/research/guld'),
            (15, 'arbodat-pilot', 'Arbodat Pilot', NULL, NULL, NULL, ''),
            (17, 'strucke', 'Ulf Strucke', NULL, NULL, NULL, NULL),
            (18, 'skea', 'Stilborg Keramikanalys (SKEA)', NULL, NULL, NULL, NULL);
    end if;

    /*********************************************************************************************************************
    ** Initialize tracked entity types
    **********************************************************************************************************************/

    if not exists (select 1 from public.tbl_submission_tracked_entity_types) then
      insert into public.tbl_submission_tracked_entity_types (tracked_entity_type_id, entity_type, table_name, uuid_column_name)
        values
            ( 1, 'dataset', 'tbl_datasets', 'dataset_uuid'),
            ( 2, 'sample', 'tbl_physical_samples', 'physical_sample_uuid'),
            ( 3, 'sample_group', 'tbl_sample_groups', 'sample_group_uuid'),
            ( 4, 'submission', 'tbl_submissions', 'submission_uuid'),
            ( 5, 'submission_task', 'tbl_submission_tasks', 'submission_task_uuid'),
            ( 6, 'abundance_element', 'tbl_abundance_elements', 'abundance_element_uuid'),
            ( 7, 'activity_type', 'tbl_activity_types', 'activity_type_uuid'),
            ( 8, 'age_type', 'tbl_age_types', 'age_type_uuid'),
            ( 9, 'alt_ref_type', 'tbl_alt_ref_types', 'alt_ref_type_uuid'),
            (10, 'chronology', 'tbl_chronologies', 'chronology_uuid'),
            (11, 'citation', 'tbl_biblio', 'biblio_uuid'),
            (12, 'colour', 'tbl_colours', 'colour_uuid'),
            (13, 'contact', 'tbl_contacts', 'contact_uuid'),
            (14, 'contact_type', 'tbl_contact_types', 'contact_type_uuid'),
            (15, 'coordinate_method_dimension', 'tbl_coordinate_method_dimensions', 'coordinate_method_dimension_uuid'),
            (16, 'data_provider', 'tbl_data_providers', 'data_provider_uuid'),
            (17, 'data_type', 'tbl_data_types', 'data_type_uuid'),
            (18, 'data_type_group', 'tbl_data_type_groups', 'data_type_group_uuid'),
            (19, 'dataset_submission_type', 'tbl_dataset_submission_types', 'submission_type_uuid'),
            (20, 'dating_lab', 'tbl_dating_labs', 'dating_lab_uuid'),
            (21, 'dating_material', 'tbl_dating_material', 'dating_material_uuid'),
            (22, 'dating_uncertainty', 'tbl_dating_uncertainty', 'dating_uncertainty_uuid'),
            (23, 'dendro_lookup', 'tbl_dendro_lookup', 'dendro_lookup_uuid'),
            (24, 'dimension', 'tbl_dimensions', 'dimension_uuid'),
            (25, 'ecocode_definition', 'tbl_ecocode_definitions', 'ecocode_definition_uuid'),
            (26, 'ecocode_group', 'tbl_ecocode_groups', 'ecocode_group_uuid'),
            (27, 'ecocode_system', 'tbl_ecocode_systems', 'ecocode_system_uuid'),
            (28, 'feature', 'tbl_features', 'feature_uuid'),
            (29, 'feature_type', 'tbl_feature_types', 'feature_type_uuid'),
            (30, 'horizon', 'tbl_horizons', 'horizon_uuid'),
            (31, 'identification_level', 'tbl_identification_levels', 'identification_level_uuid'),
            (32, 'language', 'tbl_languages', 'language_uuid'),
            (33, 'location', 'tbl_locations', 'location_uuid'),
            (34, 'location_type', 'tbl_location_types', 'location_type_uuid'),
            (35, 'master_dataset', 'tbl_dataset_masters', 'master_set_uuid'),
            (36, 'method', 'tbl_methods', 'method_uuid'),
            (37, 'method_group', 'tbl_method_groups', 'method_group_uuid'),
            (38, 'modification_type', 'tbl_modification_types', 'modification_type_uuid'),
            (39, 'project', 'tbl_projects', 'project_uuid'),
            (40, 'project_stage', 'tbl_project_stages', 'project_stage_uuid'),
            (41, 'project_type', 'tbl_project_types', 'project_type_uuid'),
            (42, 'property_type', 'tbl_property_types', 'property_type_uuid'),
            (43, 'property_type_group', 'tbl_property_type_groups', 'property_type_group_uuid'),
            (44, 'rdb_system', 'tbl_rdb_systems', 'rdb_system_uuid'),
            (45, 'record_type', 'tbl_record_types', 'record_type_uuid'),
            (46, 'relative_age_type', 'tbl_relative_age_types', 'relative_age_type_uuid'),
            (47, 'relative_ages', 'tbl_relative_ages', 'relative_age_uuid'),
            (48, 'sample_description_type', 'tbl_sample_description_types', 'sample_description_type_uuid'),
            (49, 'sample_group_description_type', 'tbl_sample_group_description_types', 'sample_group_description_type_uuid'),
            (50, 'sample_group_sampling_context', 'tbl_sample_group_sampling_contexts', 'sampling_context_uuid'),
            (51, 'sample_location_type', 'tbl_sample_location_types', 'sample_location_type_uuid'),
            (52, 'sample_type', 'tbl_sample_types', 'sample_type_uuid'),
            (53, 'season', 'tbl_seasons', 'season_uuid'),
            (54, 'season_type', 'tbl_season_types', 'season_type_uuid'),
            (55, 'site', 'tbl_sites', 'site_uuid'),
            (56, 'site_type', 'tbl_site_types', 'site_type_uuid'),
            (57, 'site_type_group', 'tbl_site_type_groups', 'site_type_group_uuid'),
            (58, 'species_association_type', 'tbl_species_association_types', 'association_type_uuid'),
            (59, 'submission_state', 'tbl_submission_states', 'submission_state_uuid'),
            (60, 'submission_task_type', 'tbl_submission_task_types', 'submission_task_type_uuid'),
            (61, 'taxa', 'tbl_taxa_tree_master', 'taxon_uuid'),
            (62, 'taxa_tree_author', 'tbl_taxa_tree_authors', 'author_uuid'),
            (63, 'taxa_tree_family', 'tbl_taxa_tree_families', 'family_uuid'),
            (64, 'taxa_tree_genus', 'tbl_taxa_tree_genera', 'genus_uuid'),
            (65, 'taxa_tree_order', 'tbl_taxa_tree_orders', 'order_uuid'),
            (66, 'taxonomic_order_system', 'tbl_taxonomic_order_systems', 'taxonomic_order_system_uuid'),
            (67, 'unit', 'tbl_units', 'unit_uuid'),
            (68, 'value_class', 'tbl_value_classes', 'value_class_uuid'),
            (69, 'value_qualifier', 'tbl_value_qualifiers', 'qualifier_uuid'),
            (70, 'value_qualifier_symbol', 'tbl_value_qualifier_symbols', 'qualifier_symbol_uuid'),
            (71, 'value_type', 'tbl_value_types', 'value_type_uuid');
    end if;
 
    raise notice 'Starting migration of submission datasets';

    perform fn_migrate_submissions();

end;
$$;
