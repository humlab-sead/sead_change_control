-- Verify utility:20261209_DDL_UTILITY_FIX_ENTITY_NAME_FUNCTIONS on pg

BEGIN;

-- Each query divides by zero, and so fails, when it finds nothing or the wrong result.

select 1/count(*) from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'sead_utility' and p.proname = 'singularize_en';

select 1/count(*) from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'sead_utility' and p.proname = 'table_name_to_entity_name';

select 1/(sead_utility.singularize_en('genera') = 'genus')::int;
select 1/(sead_utility.singularize_en('families') = 'family')::int;
select 1/(sead_utility.table_name_to_entity_name('tbl_abundance_elements') = 'abundance_element')::int;

ROLLBACK;
