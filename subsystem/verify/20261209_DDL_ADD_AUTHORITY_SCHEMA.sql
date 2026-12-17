-- Verify subsystem:20261209_DDL_ADD_AUTHORITY_SCHEMA on pg

BEGIN;

-- Each query divides by zero, and so fails, when it finds nothing.

select 1/count(*) from pg_namespace
where nspname = 'authority';

-- the search function that the Authority Service calls for sites
select 1/count(*) from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'authority' and p.proname = 'fuzzy_site';

-- the extensions that the search functions need
select 1/count(*) from pg_extension where extname = 'pg_trgm';
select 1/count(*) from pg_extension where extname = 'unaccent';

ROLLBACK;
