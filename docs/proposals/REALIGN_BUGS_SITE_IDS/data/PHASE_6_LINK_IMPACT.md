# Phase 6: impact of the site ID correction on links and exports

Written 2026-12-07 from information already collected. No new database, log, or export was examined for this document.

## What changes

| Group | Sites | Effect on a link that uses the site ID |
| --- | --- | --- |
| Shared by the 2019 and 2023 imports | 1,297 | A 2019 ID works again. The 2023 ID (in the range 4235–5531) no longer names the site. |
| First imported in 2023 | 113 | No change. |
| Present only in 2019 | 5 | Not restored: `SITE000988` (2891), `SITE001012` (2914), `SITE001481` (3369), `SITE001493` (3381), `SITE001494` (3382). A link to one of these IDs does not reach the site. |

Example: `SITE000234` (Glanllynnau) moves from 4412 back to 2278. The full list is [`site_id_map.tsv`](./site_id_map.tsv).

## Where site IDs are used

| Use | Status | What is known |
| --- | --- | --- |
| Links in published articles | Not checked | The reason for the correction. No article was examined. Restoring the 2019 IDs covers links made with them; a link made with a 2023 ID would break. |
| Browser URLs and sitemap | Accepted under `D-2` | The browser client publishes indexable `/site/<site_id>` pages, and `json_api_server` serves `/sitemap-sites.xml`. Found by code search; the running services were not examined. Bookmarks and search results with 2023 IDs may break. |
| API consumers | Not checked | `json_api_server` serves site data by integer site ID. Access logs were not examined, so users of the API are unknown. |
| Downloads and exports | Not checked | A commenter on [#438](https://github.com/humlab-sead/sead_change_control/issues/438) reports a 2025-08-28 export containing ID 4412. The export was not examined. |

Site UUIDs differ between rebuilds ([Phase 5 validation](./PHASE_5_VALIDATION.md)), so they cannot replace the integer ID as a stable link.

## Database state

| Database | State | Source |
| --- | --- | --- |
| `sead_staging_phase5` | Has the corrected IDs. None of the 1,297 vacated IDs is occupied; the site sequence is at 6486. | Read-only queries, 2026-12-07. |
| `sead_staging`, production | Not checked. Production is currently identical to staging. | User statement, 2026-12-07. Nothing from this correction was deployed to either during Phase 5. |

## Policy

Decision `D-2` in the [Phase 6 task plan](../REALIGN_BUGS_SITE_IDS_PHASE_6_TASK_PLAN.md):

- There are no redirects.
- Bookmarks and similar links that use 2023 IDs are accepted as breaking.
- No check reserves the vacated IDs. New IDs from the sequence start above them, but data with fixed IDs prepared from an older database could reuse one. The ongoing SIMS cutover is expected to reduce that risk.
