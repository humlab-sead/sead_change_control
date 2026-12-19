-- Verify general:20261219_DML_ADD_DATING_SAMPLE_TYPE on pg

begin;

do $$
declare
    -- The same values as in the deploy script. While they are null, this script fails.
    v_sample_type_id   constant integer := null;
    v_sample_type_uuid constant uuid    := null;
begin

    if not exists (
        select 1
        from public.tbl_sample_types
        where sample_type_id = v_sample_type_id
          and sample_type_uuid = v_sample_type_uuid
          and type_name = 'Dating sample'
    ) then
        raise exception 'Sample type "Dating sample" does not have the ID and UUID issued by SIMS';
    end if;

end $$;

rollback;
