-- Verify sead_model:20260830_DML_SUBMISSION_MODEL_MIGRATE on pg

BEGIN;

DO $$
BEGIN
	IF fn_parse_legacy_submission_date('2025-02-17') IS DISTINCT FROM DATE '2025-02-17' THEN
		RAISE EXCEPTION 'Full submission dates were not parsed correctly';
	END IF;

	IF fn_parse_legacy_submission_date('2024-11') IS DISTINCT FROM DATE '2024-11-01' THEN
		RAISE EXCEPTION 'Year-month submission dates were not parsed correctly';
	END IF;

	IF fn_parse_legacy_submission_date('2010') IS DISTINCT FROM DATE '2010-01-01' THEN
		RAISE EXCEPTION 'Year-only submission dates were not parsed correctly';
	END IF;

	IF fn_parse_legacy_submission_date('not a date') IS NOT NULL THEN
		RAISE EXCEPTION 'Invalid submission dates should return NULL';
	END IF;

	IF (SELECT count(*) FROM public.tbl_submissions WHERE submission_id BETWEEN 1 AND 6) <> 6 THEN
		RAISE EXCEPTION 'The six historical submissions were not migrated';
	END IF;

	IF EXISTS (SELECT 1 FROM public.tbl_datasets WHERE submission_id IS NULL) THEN
		RAISE EXCEPTION 'Some datasets have no submission';
	END IF;
END;
$$;

ROLLBACK;
