-- Revert bugs:20261030_DML_REALIGN_BUGS_SITE_IDS from pg

BEGIN;

\ir ../deploy/20261030_DML_REALIGN_BUGS_SITE_IDS/site_id_map.sql

DO $$
DECLARE
    v_map_rows integer;
    v_state_rows integer;
    v_invalid_sites integer;
    v_invalid_state_rows integer;
    v_trace_rows integer;
    v_invalid_trace_keys integer;
    v_child_table text;
    v_has_negative_ids boolean;
BEGIN
    IF to_regclass('bugs_import._site_id_realign_20261030_state') IS NULL THEN
        RAISE EXCEPTION 'The Track B state table is missing; the change request cannot be reverted safely';
    END IF;

    SELECT count(*) INTO v_map_rows FROM site_id_map;
    SELECT count(*) INTO v_state_rows FROM bugs_import._site_id_realign_20261030_state;
    IF v_map_rows <> 1410 OR v_state_rows <> v_map_rows THEN
        RAISE EXCEPTION 'Expected 1410 map and state rows; found % map rows and % state rows',
            v_map_rows, v_state_rows;
    END IF;

    SELECT count(*) INTO v_invalid_sites
    FROM (
        SELECT m.bugs_identifier
        FROM site_id_map m
        LEFT JOIN bugs_import.bugs_trace bt
            ON bt.bugs_identifier = m.bugs_identifier
            AND bt.bugs_table = 'TSite'
            AND bt.sead_table = 'tbl_sites'
        LEFT JOIN public.tbl_sites s ON s.site_id = bt.sead_reference_id
        GROUP BY m.bugs_identifier, m.new_id
        HAVING count(bt.bugs_trace_id) <> 1 OR count(s.site_id) <> 1 OR bool_or(bt.sead_reference_id <> m.new_id)
    ) AS invalid;
    IF v_invalid_sites <> 0 THEN
        RAISE EXCEPTION 'Expected every mapped site and ledger link to be in the realigned state; invalid keys: %',
            v_invalid_sites;
    END IF;

    SELECT count(*) INTO v_invalid_state_rows
    FROM site_id_map m
    JOIN bugs_import._site_id_realign_20261030_state saved USING (bugs_identifier)
    WHERE saved.original_site_id NOT IN (m.old_id, m.new_id)
        OR saved.original_trace_reference_id NOT IN (m.old_id, m.new_id);
    IF v_invalid_state_rows <> 0 THEN
        RAISE EXCEPTION 'The saved pre-apply state contains IDs outside the approved crosswalk';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM site_id_map m
        JOIN bugs_import._site_id_realign_20261030_state saved USING (bugs_identifier)
        JOIN public.tbl_sites other_site ON other_site.site_id = saved.original_site_id
        WHERE saved.original_site_id <> m.new_id
    ) THEN
        RAISE EXCEPTION 'A saved site_id is occupied by a different site; refusing to revert';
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
        GROUP BY m.bugs_identifier, m.new_id
        HAVING count(bt.bugs_trace_id) <> 1
            OR bool_or(bt.sead_reference_id IS DISTINCT FROM m.new_id)
    ) AS invalid;
    IF v_invalid_trace_keys <> 0 THEN
        RAISE EXCEPTION 'Expected Track B trace links to use the realigned IDs; invalid keys: %',
            v_invalid_trace_keys;
    END IF;

    IF EXISTS (SELECT 1 FROM public.tbl_sites WHERE site_id < 0) THEN
        RAISE EXCEPTION 'Negative site IDs are present; refusing to use negative IDs for collision-free staging';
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
        EXECUTE format('SELECT EXISTS (SELECT 1 FROM public.%I WHERE site_id < 0)', v_child_table)
        INTO v_has_negative_ids;
        IF v_has_negative_ids THEN
            RAISE EXCEPTION 'Negative site_id values exist in public.%', v_child_table;
        END IF;
    END LOOP;
END
$$ LANGUAGE plpgsql;

DO $$ BEGIN
    PERFORM sead_utility.set_fk_is_deferrable('public', true, false);
END $$ LANGUAGE plpgsql;

SET CONSTRAINTS ALL DEFERRED;

DO $$
DECLARE
    v_restore_sites boolean;
    v_child_table text;
BEGIN
    SELECT bool_or(saved.original_site_id <> m.new_id)
    INTO v_restore_sites
    FROM site_id_map m
    JOIN bugs_import._site_id_realign_20261030_state saved USING (bugs_identifier);

    IF v_restore_sites THEN
        UPDATE public.tbl_sites s
        SET site_id = -m.new_id
        FROM site_id_map m
        JOIN bugs_import._site_id_realign_20261030_state saved USING (bugs_identifier)
        WHERE s.site_id = m.new_id
            AND saved.original_site_id <> m.new_id;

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
                'UPDATE public.%I c SET site_id = -m.new_id '
                'FROM site_id_map m JOIN bugs_import._site_id_realign_20261030_state saved USING (bugs_identifier) '
                'WHERE c.site_id = m.new_id AND saved.original_site_id <> m.new_id',
                v_child_table
            );
        END LOOP;

        UPDATE public.tbl_sites s
        SET site_id = saved.original_site_id
        FROM site_id_map m
        JOIN bugs_import._site_id_realign_20261030_state saved USING (bugs_identifier)
        WHERE s.site_id = -m.new_id
            AND saved.original_site_id <> m.new_id;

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
                'UPDATE public.%I c SET site_id = saved.original_site_id '
                'FROM site_id_map m JOIN bugs_import._site_id_realign_20261030_state saved USING (bugs_identifier) '
                'WHERE c.site_id = -m.new_id AND saved.original_site_id <> m.new_id',
                v_child_table
            );
        END LOOP;
    END IF;

    UPDATE bugs_import.bugs_trace bt
    SET sead_reference_id = saved.original_trace_reference_id
    FROM bugs_import._site_id_realign_20261030_state saved
    WHERE bt.bugs_identifier = saved.bugs_identifier
        AND bt.bugs_table = 'TSite'
        AND bt.sead_table = 'tbl_sites'
        AND bt.sead_reference_id IS DISTINCT FROM saved.original_trace_reference_id;
END
$$ LANGUAGE plpgsql;

DROP TABLE bugs_import._site_id_realign_20261030_state;

COMMIT;

DO $$ BEGIN
    PERFORM sead_utility.set_fk_is_deferrable('public', false, false);
    PERFORM sead_utility.sync_sequences('public');
END $$ LANGUAGE plpgsql;
