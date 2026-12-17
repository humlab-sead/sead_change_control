-- Deploy bugs: 20261030_DML_REALIGN_BUGS_SITE_IDS

/****************************************************************************************************************
  Author        Roger Mähler
  Date          2026-10-30
  Description   Realign existing Bugs site IDs to the reviewed 2019 assignments.
  Issue         https://github.com/humlab-sead/sead_change_control/issues/460
  Prerequisites
  Reviewer
  Approver
  Idempotent    No
  Notes
    Track B uses the crosswalk embedded in 20261030_DML_REALIGN_BUGS_SITE_IDS/site_id_map.sql.
    The crosswalk was generated from docs/proposals/REALIGN_BUGS_SITE_IDS/data/site_id_map.tsv.
    The released 2023 Track A payload was corrected in place; this change request fixes databases that already applied it.
    The Track C snapshot is 20261030_DML_REALIGN_BUGS_SITE_IDS/bugs_trace_ledger.sql.gz. A new full-import
    generation must start from that snapshot or a database with the corrected ledger, never an empty bugs_trace.
    The marker table stores the pre-apply site and trace IDs for the paired revert and is removed by revert/.
*****************************************************************************************************************/

BEGIN;

\ir 20261030_DML_REALIGN_BUGS_SITE_IDS/site_id_map.sql

DO $$
DECLARE
    v_map_rows integer;
    v_invalid_sites integer;
    v_old_state boolean;
    v_realigned_state boolean;
    v_trace_rows integer;
    v_invalid_trace_keys integer;
    v_child_table text;
    v_has_negative_ids boolean;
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

    IF v_old_state AND EXISTS (
        SELECT 1
        FROM public.tbl_sites s
        JOIN site_id_map m ON s.site_id = m.new_id
        WHERE m.new_id <> m.old_id
    ) THEN
        RAISE EXCEPTION 'A target site_id is occupied by a different site';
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
                OR bt.sead_reference_id NOT IN (m.old_id, m.new_id)
            )
    ) AS invalid;
    IF v_invalid_trace_keys <> 0 THEN
        RAISE EXCEPTION 'Expected one approved tbl_sites trace link per mapping key; invalid keys: %',
            v_invalid_trace_keys;
    END IF;
END
$$ LANGUAGE plpgsql;

-- Foreign keys are made deferrable only after the checks pass, inside this transaction,
-- so a rejected or failed deploy leaves them unchanged.
DO $$ BEGIN
    PERFORM sead_utility.set_fk_is_deferrable('public', true, false);
END $$ LANGUAGE plpgsql;

SET CONSTRAINTS ALL DEFERRED;

CREATE TABLE bugs_import._site_id_realign_20261030_state (
    bugs_identifier text PRIMARY KEY,
    original_site_id integer NOT NULL,
    original_trace_reference_id integer NOT NULL
);

INSERT INTO bugs_import._site_id_realign_20261030_state (
    bugs_identifier,
    original_site_id,
    original_trace_reference_id
)
SELECT m.bugs_identifier, s.site_id, bt.sead_reference_id
FROM site_id_map m
JOIN bugs_import.bugs_trace bt
    ON bt.bugs_identifier = m.bugs_identifier
    AND bt.bugs_table = 'TSite'
    AND bt.sead_table = 'tbl_sites'
JOIN public.tbl_sites s ON s.site_id = bt.sead_reference_id;

DO $$
DECLARE
    v_old_state boolean;
    v_child_table text;
BEGIN
    SELECT bool_and(saved.original_site_id = m.old_id)
    INTO v_old_state
    FROM site_id_map m
    JOIN bugs_import._site_id_realign_20261030_state saved USING (bugs_identifier);

    IF v_old_state THEN
        UPDATE public.tbl_sites s
        SET site_id = -m.old_id
        FROM site_id_map m
        WHERE s.site_id = m.old_id
            AND m.old_id <> m.new_id;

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
                'UPDATE public.%I c SET site_id = -m.old_id '
                'FROM site_id_map m WHERE c.site_id = m.old_id AND m.old_id <> m.new_id',
                v_child_table
            );
        END LOOP;

        UPDATE public.tbl_sites s
        SET site_id = m.new_id
        FROM site_id_map m
        WHERE s.site_id = -m.old_id
            AND m.old_id <> m.new_id;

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
                'UPDATE public.%I c SET site_id = m.new_id '
                'FROM site_id_map m WHERE c.site_id = -m.old_id AND m.old_id <> m.new_id',
                v_child_table
            );
        END LOOP;
    END IF;

    UPDATE bugs_import.bugs_trace bt
    SET sead_reference_id = m.new_id
    FROM site_id_map m
    WHERE bt.bugs_identifier = m.bugs_identifier
        AND bt.bugs_table = 'TSite'
        AND bt.sead_table = 'tbl_sites'
        AND bt.sead_reference_id IS DISTINCT FROM m.new_id;
END
$$ LANGUAGE plpgsql;

COMMIT;

DO $$ BEGIN
    PERFORM sead_utility.set_fk_is_deferrable('public', false, false);
    PERFORM sead_utility.sync_sequences('public');
END $$ LANGUAGE plpgsql;
