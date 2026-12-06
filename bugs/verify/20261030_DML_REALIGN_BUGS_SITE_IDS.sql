-- Verify bugs:20261030_DML_REALIGN_BUGS_SITE_IDS on pg

BEGIN;

\ir ../deploy/20261030_DML_REALIGN_BUGS_SITE_IDS/site_id_map.sql

DO $$
DECLARE
    v_map_rows integer;
    v_invalid_sites integer;
    v_old_state boolean;
    v_realigned_state boolean;
    v_trace_rows integer;
    v_invalid_trace_keys integer;
    v_child_table text;
    v_orphan_count bigint;
    v_sequence_value bigint;
    v_sequence_called boolean;
    v_max_site_id bigint;
BEGIN
    SELECT count(*) INTO v_map_rows FROM site_id_map;
    IF v_map_rows <> 1410 THEN
        RAISE EXCEPTION 'Expected 1410 active site mappings, found %', v_map_rows;
    END IF;

    -- tbl_sites has no Bugs key column. A site row is found through its ledger link:
    -- bugs_table = 'TSite', sead_table = 'tbl_sites', and sead_reference_id = site_id.
    SELECT count(*) INTO v_invalid_sites
    FROM (
        SELECT m.bugs_identifier
        FROM site_id_map m
        LEFT JOIN bugs_import.bugs_trace bt
            ON bt.bugs_identifier = m.bugs_identifier
            AND bt.bugs_table = 'TSite'
            AND bt.sead_table = 'tbl_sites'
        LEFT JOIN public.tbl_sites s ON s.site_id = bt.sead_reference_id
        GROUP BY m.bugs_identifier
        HAVING count(bt.bugs_trace_id) <> 1 OR count(s.site_id) <> 1
    ) AS invalid;
    IF v_invalid_sites <> 0 THEN
        RAISE EXCEPTION 'Expected exactly one ledger link and one site row for every mapping key; invalid keys: %', v_invalid_sites;
    END IF;

    SELECT bool_and(bt.sead_reference_id = m.old_id), bool_and(bt.sead_reference_id = m.new_id)
    INTO v_old_state, v_realigned_state
    FROM site_id_map m
    JOIN bugs_import.bugs_trace bt
        ON bt.bugs_identifier = m.bugs_identifier
        AND bt.bugs_table = 'TSite'
        AND bt.sead_table = 'tbl_sites';
    IF v_old_state IS NOT TRUE AND v_realigned_state IS NOT TRUE THEN
        RAISE EXCEPTION 'Mapped site rows are neither all in the original nor all in the realigned state';
    END IF;

    SELECT count(*) INTO v_trace_rows
    FROM bugs_import.bugs_trace
    WHERE bugs_table = 'TSite'
        AND sead_table = 'tbl_sites';
    IF v_trace_rows <> v_map_rows THEN
        RAISE EXCEPTION 'Expected % tbl_sites trace rows, found %', v_map_rows, v_trace_rows;
    END IF;

    SELECT count(*) INTO v_invalid_trace_keys
    FROM (
        SELECT m.bugs_identifier
        FROM site_id_map m
        LEFT JOIN bugs_import.bugs_trace bt
            ON bt.bugs_identifier = m.bugs_identifier
            AND bt.bugs_table = 'TSite'
            AND bt.sead_table = 'tbl_sites'
        GROUP BY m.bugs_identifier, m.old_id, m.new_id
        HAVING count(bt.bugs_trace_id) <> 1
            OR bool_or(
                bt.sead_reference_id IS NULL
                OR (
                    v_realigned_state
                    AND bt.sead_reference_id <> m.new_id
                )
                OR (
                    v_old_state
                    AND bt.sead_reference_id NOT IN (m.old_id, m.new_id)
                )
            )
    ) AS invalid;
    IF v_invalid_trace_keys <> 0 THEN
        RAISE EXCEPTION 'Unexpected tbl_sites trace links for % mapping keys', v_invalid_trace_keys;
    END IF;

    FOREACH v_child_table IN ARRAY ARRAY[
        'tbl_site_locations',
        'tbl_sample_groups',
        'tbl_site_references',
        'tbl_site_other_records',
        'tbl_site_images',
        'tbl_site_natgridrefs',
        'tbl_site_preservation_status'
    ] LOOP
        EXECUTE format(
            'SELECT count(*) FROM public.%I c LEFT JOIN public.tbl_sites s USING (site_id) WHERE s.site_id IS NULL',
            v_child_table
        ) INTO v_orphan_count;
        IF v_orphan_count <> 0 THEN
            RAISE EXCEPTION 'public.% has % site_id values without a tbl_sites row',
                v_child_table, v_orphan_count;
        END IF;
    END LOOP;

    -- When is_called is false, the next value is last_value itself, so the last value handed out is one lower.
    EXECUTE 'SELECT last_value, is_called FROM public.tbl_sites_site_id_seq' INTO v_sequence_value, v_sequence_called;
    IF NOT v_sequence_called THEN
        v_sequence_value := v_sequence_value - 1;
    END IF;
    SELECT max(site_id) INTO v_max_site_id FROM public.tbl_sites;
    IF v_sequence_value <> v_max_site_id THEN
        RAISE EXCEPTION 'tbl_sites_site_id_seq has handed out %, but max(site_id) is % (is_called = %)',
            v_sequence_value, v_max_site_id, v_sequence_called;
    END IF;

    IF v_old_state THEN
        RAISE NOTICE 'Verified the original 2023 site-ID state.';
    ELSE
        RAISE NOTICE 'Verified the realigned site-ID state.';
    END IF;
END
$$ LANGUAGE plpgsql;

ROLLBACK;
