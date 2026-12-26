-- Verify sead_model: 20261226_DML_SET_TRACKED_IDENTITIES
-- Fails when an ID or UUID column of a table in tbl_tracked_entity_types has a default.

begin;

do $$
declare
    v_columns text;
begin
    select string_agg(format('%s.%s', c.table_name, c.column_name), ', ' order by c.table_name, c.column_name)
    into v_columns
    from tbl_tracked_entity_types t
    join pg_index x on x.indrelid = format('public.%I', t.table_name)::regclass and x.indisprimary
    join pg_attribute a on a.attrelid = x.indrelid and a.attnum = x.indkey[0]
    join information_schema.columns c on c.table_schema = 'public' and c.table_name = t.table_name
        and c.column_name in (a.attname, t.uuid_column_name)
    where c.column_default is not null or c.is_identity = 'YES';

    if v_columns is not null then
        raise exception 'tracked columns that still have a default: %', v_columns;
    end if;
end $$;

rollback;
