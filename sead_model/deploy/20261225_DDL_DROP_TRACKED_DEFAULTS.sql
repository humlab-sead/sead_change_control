-- Deploy sead_model: 20261225_DDL_DROP_TRACKED_DEFAULTS

/****************************************************************************************************************
  Author        Roger Mähler
  Deploy        sead_model:20261225_DDL_DROP_TRACKED_DEFAULTS to pg
  Description   Drop the ID and UUID defaults of the tracked tables
  Date          2026-12-25
  Prerequisites 
  Reviewer      
  Approver      
  Idempotent    Yes
  Requires      
  Notes         
  Issue         https://github.com/humlab-sead/sead_change_control/issues/526
*****************************************************************************************************************/

begin;

do $$
declare
    v_table text;
    v_id text;
    v_uuid text;
begin
    for v_table, v_id, v_uuid in
        select t.table_name, a.attname, t.uuid_column_name
        from tbl_tracked_entity_types t
        join pg_index i on i.indrelid = format('public.%I', t.table_name)::regclass and i.indisprimary
        join pg_attribute a on a.attrelid = i.indrelid and a.attnum = any (i.indkey)
    loop
        execute format('alter table public.%I alter column %I drop default, alter column %I drop default', v_table, v_id, v_uuid);
    end loop;
end $$;

commit;
