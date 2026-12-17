# TL;DR: what the Bugs site ID realignment changed

Status on 2026-12-07. Background and decisions: [proposal](./REALIGN_BUGS_SITE_IDS.md) and [phase plan](./REALIGN_BUGS_SITE_IDS_PHASE_PLAN.md).

For 1,297 Bugs sites, the repository now restores the 2019 site IDs in place of those assigned in 2023. Fresh builds get this automatically, existing databases get it through a new change request, and future imports are guarded. **Nothing has been deployed to `sead_staging` or production.**

## Data and deployment

- **Mapping** ([`site_id_map.tsv`](./data/site_id_map.tsv)): 1,410 active sites, of which 1,297 move back to 2019 IDs and 113 newer ones keep theirs. Five 2019-only sites are not restored.
- **Fresh builds:** the *released* 2023 payload (`public.sql.gz`, `bugs_import.sql.gz`) was rewritten, as an approved one-off exception. The wrapper SQL has a note about it.
- **Existing databases:** new change `bugs:20261030_DML_REALIGN_BUGS_SITE_IDS` (deploy, verify, revert).
  - Changes no IDs on an already corrected database.
  - Refuses a mixed state, an occupied target ID, or negative site IDs.
  - Keeps a marker table for revert.
  - Also resynchronizes **all** `public` sequences on deploy.
- **Release plan:** the change sits under `@2026.10` in `bugs/sqitch.plan`. That tag line was moved after it, and the neighbouring tags were reordered.
- **Future imports:** a corrected ledger snapshot, `bugs_trace_ledger.sql.gz`.

## Tooling

- **New:** `bin/check_bugs_ledger.py`, a read-only check before a full import, with tests in `tests/`.
- **Fixed:** the `@2023.12` deploy hooks no longer re-compress the archives. The extracted `.sql` files are git-ignored.

## Documentation and process

- [`OPERATIONS.md`](../../../OPERATIONS.md): new "Bugs Full Imports" section.
- [`RELEASE-NOTES.md`](../../../RELEASE-NOTES.md): the correction, its validation, and the link policy (no redirects).
- New in `docs/proposals/`: index, proposal, phase plan, task plans 0–6, validation records, and [link impact assessment](./data/PHASE_6_LINK_IMPACT.md).
- New in [`docs/investigations/site-identity-mismatch/`](../../../investigations/site-identity-mismatch/): brief, findings, earlier plan, and scripts.
- `AGENTS.md`: the `psql` example now uses `127.0.0.1:9033`.
- Issues: [#460](https://github.com/humlab-sead/sead_change_control/issues/460) and [#162](https://github.com/humlab-sead/sead_change_control/issues/162) updated; [sead_bugs_import#67](https://github.com/humlab-sead/sead_bugs_import/issues/67) filed.

## Still open

- Deployment to staging and production.
- The next full Bugs import is blocked until `sead_bugs_import#67` is fixed or the importer is replaced.
- Issue #460 is still open.
- Do not use `--sync-sequences` when building from `empty`; the build fails.

## Changed in the same period, but not part of the proposal

- Removed the unused ADNA hook SQL.
- Replaced `bin/docker-sqitch` with `bin/sqitch-podman`.
- Fixed a change name in `isotope/sqitch.plan` and reordered its tags.
- Removed all tags from `radiocarbon/sqitch.plan`.
- Removed the user identity and all named targets from `sqitch.conf`.
