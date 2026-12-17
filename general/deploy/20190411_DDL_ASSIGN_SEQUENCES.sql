-- Deploy general: 20190411_DDL_ASSIGN_SEQUENCES

/****************************************************************************************************************
  Author        Roger Mähler
  Date          2019-04-11
  Description   Assign sequence as default
  Issue         https://github.com/humlab-sead/sead_change_control/issues/177
  Prerequisites
  Reviewer
  Approver
  Idempotent    Yes
  Notes         tbl_species_association_types and tbl_project_stages are left out: tracked IDs have no default (issue #486).
*****************************************************************************************************************/

do $$
begin
    begin

        perform sead_utility.set_as_serial('tbl_sample_coordinates', 'sample_coordinate_id');
        perform sead_utility.set_as_serial('tbl_sample_location_type_sampling_contexts', 'sample_location_type_sampling_context_id');

    exception when sqlstate 'GUARD' then
        raise notice 'ALREADY EXECUTED';
    end;

end $$;
