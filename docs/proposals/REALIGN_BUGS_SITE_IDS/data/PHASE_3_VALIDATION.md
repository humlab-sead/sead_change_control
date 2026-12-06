# Phase 3 validation record: Track B and Track C in a scratch container

Run on 2026-12-06 by Claude Code with the user's approval for this target. Results below were produced by the commands in the Phase 3 task plan's `V-3`, `V-6`, and `V-7`, adapted for a container, and by the fingerprint query described here.

## Target and inputs

- **Target:** a disposable Podman container (`docker.io/postgis/postgis:18-3.6`, digest `sha256:7e00e8c3539fdd43f513b98…`), PostgreSQL 18.6, bound to `127.0.0.1` on a random port, with a throwaway password. The user approved this target and these operations. No shared database was written. The container and its databases were deleted afterward.
- **Starting data:** `data/sead_staging.sql.gz` (SHA-256 `0019415c99c4cdbe…`), restored the same way as `create-dbs` does (extensions first, then the dump). It holds 3,462 sites and 1,410 `TSite` → `tbl_sites` ledger links, all in the original 2023 state.
- **Scripts tested:** first run on commit `0c332d3` (deploy `32d8f6f8d480683a…`, verify `71fa5b65df62bf4a…`, revert `7441a5443b022290…`). After findings 1 and 3 were fixed, the tests were re-run in a new container with deploy `7550c801d2d29a6f…` and verify `2fb8d02c082929dd…`; revert is unchanged.  Track C snapshot `83dc962c9914c4ff…`; embedded map `4eb30a136c558d37…`; crosswalk `8a6430e0d6c849f4…`.
- **Independent check data:** the crosswalk TSV, loaded into a scratch table, not the scripts' embedded map.

## Method

A fingerprint query recorded, before and after each step: an MD5 of all site rows and of every row in the four child tables that hold data (`tbl_site_locations`, `tbl_sample_groups`, `tbl_site_references`, `tbl_site_other_records`); row counts for all seven child tables; the full `bugs_trace` MD5; the MD5 of `TSite` links and of non-`TSite` ledger rows; the set of trace IDs; both sequences; orphan counts; negative site IDs; the number of deferrable foreign keys; and whether the Track B marker table exists.

## Results

| Test | Result |
| --- | --- |
| Restore matches the dump | Pass: 3,462 sites, 1,410 links, 703,750 ledger rows. |
| `verify` on the original state | Pass ("Verified the original 2023 site-ID state"). |
| Deploy from the original state | Pass. All 1,410 links are at the crosswalk targets, no site row remains at an old ID, no child row remains at an old ID, `SITE000234` maps to 2278, and there are no orphans. Row counts are unchanged. An MD5 of every site column except `site_id`, ordered by `site_uuid`, is identical before and after. Non-`TSite` ledger rows, trace IDs, and the trace sequence are unchanged. |
| `verify` after deploy | Pass ("Verified the realigned site-ID state"). |
| Revert | Pass. The fingerprint matches the original baseline except `is_called` on the site sequence (see Findings). |
| Decoy ledger row (`bugs_table = 'DECOY_NOT_TSITE'`, `sead_table = 'tbl_sites'`, referencing a mapped old ID) | Pass. Deploy did not select or change it and produced the same result; revert returned the exact pre-deploy fingerprint. |
| Already-realigned start (apply, then drop the marker table) | Pass. `verify` accepts it; deploy changes no IDs and only adds the marker table; the marker holds original = new for all 1,410 keys; revert returns the exact baseline. |
| Mixed state (one ledger row at its old ID) | Rejected: "Expected exactly one ledger link and one site row…". No IDs changed. |
| Occupied target (unrelated site at ID 2101) | Rejected: "A target site_id is occupied by a different site". No IDs changed. |
| Revert without the marker table | Rejected: "The Track B state table is missing…". |
| Track C snapshot restored into a copy of the original ledger | Pass. `gzip -t` passes. After the restore, the `TSite` link set, the full ledger, the non-`TSite` rows, the trace IDs, and the trace sequence all equal the Track B result; the non-`TSite` rows and trace IDs also equal the original. |

## Findings

1. **Failed deploys left every foreign key deferrable. Fixed and re-tested.** Deploy had changed foreign-key deferrability before its transaction, so a rejected deploy left 267 of 267 foreign keys deferrable instead of 0. The change now happens inside the transaction, after the checks (as revert already did). In a re-run with a new container, the mixed-state and occupied-target rejections changed nothing, including the deferrable count.
2. **The site sequence flag differs after revert. Decided: synchronize (2026-12-06).** The dump has `tbl_sites_site_id_seq` at `last_value = 6486, is_called = false` (the next ID would be 6486, which already exists). Deploy synchronizes it to `is_called = true`; revert synchronizes it again rather than restoring the old flag. `last_value` is unchanged. The earlier checklist's "restore exactly" and "synchronize" requirements conflict here; synchronizing is the safer outcome. The user decided on 2026-12-06 that both deploy and revert synchronize the sequence, so this difference is accepted and the earlier "restore exactly" wording no longer applies. No script change was needed.
3. **`verify` ignored `is_called`. Fixed and re-tested.** It compared only `last_value` with `max(site_id)`. It now treats the last handed-out value as `last_value - 1` when `is_called` is false. On the dump's starting state, `verify` now fails with "has handed out 6485, but max(site_id) is 6486 (is_called = f)". After deploy it passes.

## Re-run after the fixes

A new container (same image) was restored from the same dump. Results matched the first run: mixed-state and occupied-target rejections left the whole fingerprint unchanged; the decoy test, the original-state deploy, verify, and independent crosswalk checks passed; the already-realigned start passed, and its revert returned the baseline; the Track C snapshot matched the Track B result. Revert from the original state again differed only in the site sequence's `is_called` flag (finding 2). The container was deleted afterward.

## Not covered

- **Track A replay (`T3.1`).** The dump is already a post-2023 state; replaying the 2023 wrapper needs a pre-2023 starting state and uncompressed payloads. Not run.
- **Original Phase 3.2 record (`T1.2`).** Not recovered.
- **Live databases.** The staging dump is a snapshot; nothing here describes live staging, production, or sequence state there.
- **`sqitch` itself.** The scripts were run with `psql`, not through `sqitch deploy`, `verify`, and `revert`.
