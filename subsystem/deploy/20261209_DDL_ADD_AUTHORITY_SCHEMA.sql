-- Deploy subsystem: 20261209_DDL_ADD_AUTHORITY_SCHEMA
/****************************************************************************************************************
  Author        Roger Mähler
  Date          2026-12-09
  Description   Create the authority schema
  Issue         https://github.com/humlab-sead/sead_change_control/issues/482
  Prerequisites 
  Reviewer      
  Approver      
  Idempotent    Yes
*****************************************************************************************************************/

-- Sqitch runs in a container with this repository mounted at /repo.
\cd /repo/subsystem/deploy

-- The script has its own begin and commit, so there is none here.
-- It drops and recreates the authority schema.
\i 20261209_DDL_ADD_AUTHORITY_SCHEMA/authority_schema.sql
