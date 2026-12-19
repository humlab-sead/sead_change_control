-- Revert general:20261219_DML_ADD_DATING_SAMPLE_TYPE from pg

-- Does nothing. Change control is forward-only, and an ID issued by SIMS is never used for another row.

begin;

commit;
