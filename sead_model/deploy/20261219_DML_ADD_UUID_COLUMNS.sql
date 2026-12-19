-- Deploy sead_model: 20261219_DML_ADD_UUID_COLUMNS
/****************************************************************************************************************
  Author        Roger Mähler
  Date          2026-12-19
  Description   Add UUID columns to all tracked entities, and ID sequences to tables whose IDs SEAD assigns
  Issue         https://github.com/humlab-sead/sead_change_control/issues/512
  Prerequisites
  Reviewer
  Approver
  Idempotent    Yes
*****************************************************************************************************************/

begin;

/* UUID columns for the tables of the tracked entity types (tbl_submission_tracked_entity_types) */
alter table tbl_physical_samples add column if not exists physical_sample_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_abundance_elements add column if not exists abundance_element_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_activity_types add column if not exists activity_type_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_age_types add column if not exists age_type_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_alt_ref_types add column if not exists alt_ref_type_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_chronologies add column if not exists chronology_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_colours add column if not exists colour_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_contacts add column if not exists contact_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_contact_types add column if not exists contact_type_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_coordinate_method_dimensions add column if not exists coordinate_method_dimension_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_data_types add column if not exists data_type_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_data_type_groups add column if not exists data_type_group_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_dataset_submission_types add column if not exists submission_type_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_dating_labs add column if not exists dating_lab_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_dating_material add column if not exists dating_material_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_dating_uncertainty add column if not exists dating_uncertainty_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_dendro_lookup add column if not exists dendro_lookup_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_dimensions add column if not exists dimension_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_ecocode_definitions add column if not exists ecocode_definition_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_ecocode_groups add column if not exists ecocode_group_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_features add column if not exists feature_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_feature_types add column if not exists feature_type_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_horizons add column if not exists horizon_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_identification_levels add column if not exists identification_level_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_languages add column if not exists language_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_locations add column if not exists location_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_location_types add column if not exists location_type_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_method_groups add column if not exists method_group_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_modification_types add column if not exists modification_type_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_projects add column if not exists project_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_project_stages add column if not exists project_stage_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_project_types add column if not exists project_type_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_property_type_groups add column if not exists property_type_group_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_record_types add column if not exists record_type_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_relative_age_types add column if not exists relative_age_type_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_sample_description_types add column if not exists sample_description_type_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_sample_group_description_types add column if not exists sample_group_description_type_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_sample_group_sampling_contexts add column if not exists sampling_context_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_sample_location_types add column if not exists sample_location_type_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_sample_types add column if not exists sample_type_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_seasons add column if not exists season_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_season_types add column if not exists season_type_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_site_types add column if not exists site_type_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_site_type_groups add column if not exists site_type_group_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_species_association_types add column if not exists association_type_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_taxa_tree_master add column if not exists taxon_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_taxa_tree_authors add column if not exists author_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_taxa_tree_families add column if not exists family_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_taxa_tree_genera add column if not exists genus_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_taxa_tree_orders add column if not exists order_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_units add column if not exists unit_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_submission_states add column if not exists submission_state_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_submission_task_types add column if not exists submission_task_type_uuid uuid not null default uuid_generate_v4() unique;
alter table tbl_submission_tasks add column if not exists submission_task_uuid uuid not null default uuid_generate_v4() unique;

comment on column tbl_submission_states.submission_state_uuid is
    'Unique UUID generated for the submission state.';
comment on column tbl_submission_task_types.submission_task_type_uuid is
    'Unique UUID generated for the submission task type.';
comment on column tbl_submission_tasks.submission_task_uuid is
    'Unique UUID generated for the submission task.';

/* Rename existing UUID columns to the primary key name with "_uuid" instead of "_id" */
do $$
begin
    if exists (
        select 1 from information_schema.columns
        where table_schema = 'public' and table_name = 'tbl_property_types' and column_name = 'uuid'
    ) then
        alter table tbl_property_types rename column uuid to property_type_uuid;
    end if;
end $$;
do $$
begin
    if exists (
        select 1 from information_schema.columns
        where table_schema = 'public' and table_name = 'tbl_value_qualifier_symbols' and column_name = 'qualifier_uuid'
    ) then
        alter table tbl_value_qualifier_symbols rename column qualifier_uuid to qualifier_symbol_uuid;
    end if;
end $$;

/* ID sequences for tables of child entities, whose IDs SEAD assigns */

/* A sequence must have the same owner as its table */
set local role sead_master;

do $$
declare
    v_table text;
    v_column text;
    v_sequence text;
begin
    for v_table, v_column in
        values
            ('tbl_analysis_entity_ages', 'analysis_entity_age_id'),
            ('tbl_rdb_codes', 'rdb_code_id'),
            ('tbl_sample_group_descriptions', 'sample_group_description_id'),
            ('tbl_site_other_records', 'site_other_records_id'),
            ('tbl_value_type_items', 'value_type_item_id')
    loop
        perform sead_utility.set_as_serial(v_table, v_column);
        /* Same permissions as the ID sequences of other child tables */
        v_sequence := pg_get_serial_sequence(v_table, v_column);
        execute format('grant select, usage on sequence %s to public, sead_write, querysead_worker', v_sequence);
        execute format('grant all on sequence %s to clearinghouse_worker', v_sequence);
    end loop;
end $$;

reset role;

commit;
