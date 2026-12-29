-- Deploy archaeobotany: 20191222_DML_DATASET_SUBMISSION_UPDATE

/****************************************************************************************************************
  Author        Roger Mähler
  Date          2019-01-01
  Description
  Prerequisites
  Reviewer
  Approver
  Idempotent    Yes
  Notes
        BugsData:   submission_type: 5  contact_id: Phil submitted_data: (date_updated from dataset)
        MAL_Data:   submission_type: 7 (om Eriks client) contact_id: Phil submitted_data: (date_updated from dataset)

        Iso_Data:   submission_type: 14 contact_id: Phil submitted_data: (date_updated from dataset)
        Dendro:     submission_type: 14 / Compilation into SEAD from another database
        Ceramic:    submission_type: 14 / Compilation into SEAD from another database
        Pollen:     submission_type: 15 / Compilation into SEAD from another database

        -- Ny submission_type: 13, Compilation into SEAD via (articles + Excel) => Excel => XML => CH => SEAD
        -- Ny submission_type: 14, Compilation into SEAD via external DB (excel) => Excel => XML => CH => SEAD
        -- Ny submission_type: 15, Compilation into SEAD via external TILIA => XML => (Excel) => XML => CH => SEAD

        The submission IDs are literal values, read from submission_ids.csv, because they become the IDs of rows in
        the tracked table tbl_submission_tasks. A dataset in the file that does not exist is skipped.
        A dataset without a submission that is missing from the file stops this change.
*****************************************************************************************************************/

begin;

create temporary table submission_ids (
    dataset_submission_id integer primary key,
    dataset_id integer not null unique,
    submission_type_id integer not null
) on commit drop;

\copy submission_ids (dataset_submission_id, dataset_id, submission_type_id) from 'deploy/20191222_DML_DATASET_SUBMISSION_UPDATE/submission_ids.csv' with (format csv, header, encoding 'utf-8');

do $$
begin

    begin

        -- if sead_utility.column_exists('public'::text, 'table_name'::text, 'column_name'::text) = TRUE then
        --     raise exception SQLSTATE 'GUARD';
        -- end if;
        perform sead_utility.sync_sequences('public', 'tbl_dataset_submission_types');
        perform sead_utility.sync_sequences('public', 'tbl_dataset_submissions');

        insert into public.tbl_dataset_submission_types(submission_type_id, submission_type, description)
	        values
                (13, 'Compilation into sead via (articles + excel)', 'Compilation into sead via (articles + excel) => excel => xml => ch => sead'),
                (14, 'Compilation into sead via (articles + excel)', 'Compilation into SEAD via external DB (excel) => Excel => XML => CH => SEAD'),
                (15, 'Compilation into sead via (articles + excel)', 'Compilation into SEAD via external TILIA => XML => (Excel) => XML => CH => SEAD')
            on conflict (submission_type_id)
                do update
                    set submission_type = excluded.submission_type,
                        description = excluded.description;

        /* Bugs (type 5), and MAL from Eriks klient (type 7) */
        insert into tbl_dataset_submissions (dataset_submission_id, dataset_id, submission_type_id, contact_id, date_submitted, notes)
            select i.dataset_submission_id, d.dataset_id, i.submission_type_id, 1, d.date_updated,
                   case i.submission_type_id
                       when 5 then 'Single dataset from another database submission into SEAD'
                       when 7 then 'Compilation into SEAD from primary source using Eriks Erikssons software'
                   end
            from submission_ids i
            join tbl_datasets d using (dataset_id)
            left join tbl_dataset_submissions s using (dataset_id)
            where s.dataset_submission_id is null;

        if exists (
            select 1
            from tbl_datasets d
            left join tbl_dataset_submissions s using (dataset_id)
            where s.dataset_submission_id is null
              and (d.master_set_id in (1, 3, 10, 11) or (d.master_set_id = 2 and d.method_id is not null))
        ) then
            raise exception 'One or more datasets have no submission and are missing from submission_ids.csv';
        end if;

        perform sead_utility.sync_sequences('public', 'tbl_dataset_submission_types');
        perform sead_utility.sync_sequences('public', 'tbl_dataset_submissions');

    exception when sqlstate 'GUARD' then
        raise notice 'ALREADY EXECUTED';
    end;

end $$;
commit;
 
