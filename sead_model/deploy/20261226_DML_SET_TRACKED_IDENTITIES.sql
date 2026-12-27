-- Deploy sead_model: 20261226_DML_SET_TRACKED_IDENTITIES

/****************************************************************************************************************
  Author        Roger Mähler
  Deploy        sead_model:20261226_DML_SET_TRACKED_IDENTITIES to pg
  Description   Set the IDs and UUIDs of the tracked entities to those of state S
  Date          2026-12-26
  Prerequisites 
  Reviewer      
  Approver      
  Idempotent    Yes
  Requires      
  Notes         
  Issue         https://github.com/humlab-sead/sead_change_control/issues/526
*****************************************************************************************************************/

/*
  The file tracked_identities.csv.gz has the entity type, ID and UUID of every tracked row in SEAD staging.
  SIMS takes over these IDs and UUIDs. This change:

    1. stops if the tracked rows of the database are not exactly the rows in the file
    2. drops the ID and UUID defaults of the tracked tables, so that only SIMS gives out these values
    3. sets the UUIDs to those in the file
    4. drops two functions that depend on the UUID default
    5. resets the sequences of all tables that are not tracked

  An earlier change must not add tracked rows after this. If a tracked row is removed from an earlier change,
  remove its line from the file in the same commit.
*/

begin;

create temporary table tracked_snapshot (
    entity_type text,
    id integer,
    entity_uuid uuid not null,
    primary key (entity_type, id)
) on commit drop;

\copy tracked_snapshot from program 'zcat deploy/20261226_DML_SET_TRACKED_IDENTITIES/tracked_identities.csv.gz' with (format csv)

create temporary table tracked_columns on commit drop as
    select t.entity_type, t.table_name, a.attname::text as id_column, t.uuid_column_name
    from public.tbl_tracked_entity_types t
    join pg_index i on i.indrelid = format('public.%I', t.table_name)::regclass and i.indisprimary
    join pg_attribute a on a.attrelid = i.indrelid and a.attnum = i.indkey[0];

do $$
declare
    v record;
    v_ids text;
    v_errors text := '';
begin
    /* Lock the tables until commit, so that no other session can add or remove tracked rows after the check */
    for v in select * from tracked_columns order by table_name loop
        execute format('lock table public.%I in share row exclusive mode', v.table_name);
    end loop;

    /* Stop if the tracked rows are not exactly the rows in the snapshot */
    select string_agg(distinct entity_type, ', ') into v_ids
    from tracked_snapshot where entity_type not in (select entity_type from tracked_columns);
    if v_ids is not null then
        v_errors := v_errors || format(E'\nentity types without a table: %s', v_ids);
    end if;

    for v in select * from tracked_columns order by entity_type loop
        execute format('select string_agg(%1$I::text, '', '' order by %1$I) from public.%2$I r
                        where not exists (select from tracked_snapshot m where m.entity_type = %3$L and m.id = r.%1$I)',
                       v.id_column, v.table_name, v.entity_type) into v_ids;
        if v_ids is not null then
            v_errors := v_errors || format(E'\n%s, not in the snapshot: %s', v.entity_type, left(v_ids, 1000));
        end if;
        execute format('select string_agg(m.id::text, '', '' order by m.id) from tracked_snapshot m
                        where m.entity_type = %3$L and not exists (select from public.%2$I r where r.%1$I = m.id)',
                       v.id_column, v.table_name, v.entity_type) into v_ids;
        if v_ids is not null then
            v_errors := v_errors || format(E'\n%s, not in the database: %s', v.entity_type, left(v_ids, 1000));
        end if;
    end loop;

    if v_errors <> '' then
        raise exception 'the tracked rows differ from the snapshot:%', v_errors;
    end if;

    /* Drop the defaults, then set the UUIDs */
    for v in select * from tracked_columns loop
        execute format('alter table public.%I alter column %I drop default, alter column %I drop default',
                       v.table_name, v.id_column, v.uuid_column_name);
        execute format('update public.%2$I r set %4$I = m.entity_uuid from tracked_snapshot m
                        where m.entity_type = %3$L and m.id = r.%1$I and r.%4$I <> m.entity_uuid',
                       v.id_column, v.table_name, v.entity_type, v.uuid_column_name);
    end loop;
end $$;

/* https://github.com/humlab-sead/sead_change_control/issues/527 */
drop function if exists public.fn_migrate_submissions();
drop function if exists public.fn_migrate_submission;

/* Reset the sequences of all other tables. This comes last, because PostgreSQL does not roll back a sequence reset */
do $$
declare
    v record;
    v_highest bigint;
begin
    for v in
        select s.oid::regclass as sequence_name, t.oid::regclass as table_name, a.attname as column_name
        from pg_class s
        join pg_depend d on d.classid = 'pg_class'::regclass and d.objid = s.oid
            and d.refclassid = 'pg_class'::regclass and d.deptype in ('a', 'i')
        join pg_class t on t.oid = d.refobjid
        join pg_attribute a on a.attrelid = t.oid and a.attnum = d.refobjsubid
        where s.relkind = 'S' and not exists (
            select from public.tbl_tracked_entity_types e where t.oid = format('public.%I', e.table_name)::regclass)
        order by t.oid
    loop
        /* Wait for open transactions that write to the table, because max() does not see their rows */
        execute format('lock table %s in share row exclusive mode', v.table_name);
        execute format('select max(%I) from %s', v.column_name, v.table_name) into v_highest;
        perform setval(v.sequence_name, greatest(coalesce(v_highest, 1), 1), coalesce(v_highest, 0) >= 1);
    end loop;
end $$;

commit;
