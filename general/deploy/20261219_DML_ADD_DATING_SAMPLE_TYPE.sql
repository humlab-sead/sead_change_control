-- Deploy general: 20261219_DML_ADD_DATING_SAMPLE_TYPE

/****************************************************************************************************************
  Author        roger
  Date          2026-12-19
  Description   Add new sample type "Dating sample"
  Issue         https://github.com/humlab-sead/sead_change_control/issues/461
  Prerequisites SIMS has issued the ID and UUID, and they are filled in below and in the verify script
  Reviewer      Roger Mähler
  Approver      Philip Buckland (in the issue)
  Idempotent    No
  Notes         Do not merge into dev while the two values are null: every build that includes this change would stop.
                SIMS request: scope sead://admin, run ID 20261219_DML_ADD_DATING_SAMPLE_TYPE,
                entity type sample_type, business key "type_name=Dating sample".
                Not to be confused with "Dating pseudosample" (ID 14), which already exists.
*****************************************************************************************************************/

begin;

do $$
declare
    -- Copy both values from the SIMS response. Never calculate them.
    v_sample_type_id   constant integer := 23;
    v_sample_type_uuid constant uuid    := '96995b9c-51d3-4ce4-9b8c-d7d39d239175';
begin

    if v_sample_type_id is null or v_sample_type_uuid is null then
        raise exception 'Fill in the sample type ID and UUID issued by SIMS before deploying this change';
    end if;

    -- Fails if the ID, the UUID or the name is already in use.
    insert into public.tbl_sample_types (sample_type_id, sample_type_uuid, type_name, description)
    values (
        v_sample_type_id,
        v_sample_type_uuid,
        'Dating sample',
        'The portion of a physical sample analysed for radiocarbon dating (or other dating method)'
    );

end $$;

commit;
