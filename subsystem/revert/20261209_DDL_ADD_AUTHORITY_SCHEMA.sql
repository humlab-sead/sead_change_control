-- Revert subsystem:20261209_DDL_ADD_AUTHORITY_SCHEMA from pg

BEGIN;

-- Drops the authority schema with its views, functions and the indexes on public tables that use its functions.
-- Left in place, because other objects use them or they existed before this change:
--   * the extensions unaccent, pg_trgm and postgis
--   * the functions in sead_utility, which belong to the utility project
--   * the usage grant on schema public
drop schema if exists authority cascade;

COMMIT;
