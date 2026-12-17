---
name: "Investigation Instructions"
description: "Use when creating, updating, or running an investigation under docs/investigations, including briefs, findings, archived records, data files, and helper scripts."
applyTo: "docs/investigations/**"
---

# Investigations

The `create-investigation-brief`, `review-investigation-brief`, and `investigate-issue` skills define how to write and run an investigation. [docs/investigations/README.md](../../docs/investigations/README.md) describes the workflow. These rules cover what those documents leave open.

## Layout

- One folder per issue: `docs/investigations/<slug>/`, with a short lowercase hyphenated slug.
- Keep `brief.md` and `findings.md` at the top of the folder. Put superseded or historical records in `archive/`.
- Do not create a `review.md`. Brief reviews stay in the conversation unless the user asks for a file.
- Helper scripts, SQL checks, and generated data may sit in the folder when the findings cite them. Say in `findings.md` what each one is for and how to run it.

## Keep the record honest

- Do not edit a finding to hide an earlier claim that turned out wrong. Add a dated correction under the original statement.
- Each document starts with a **Status** line. Update it when the investigation changes state: for example, partially conclusive, or moved to a proposal. Link to where the work continues.
- Record the repository branch and commit the evidence was taken from. For inputs that can change, such as database dumps or payload files, record their SHA-256 hashes.
- Label a result as reproduced only when it was rerun on the stated inputs. A later rerun on changed inputs does not reproduce an earlier result; say so.
- Planning and implementation do not belong in an investigation. Move them to `docs/proposals/<name>/` and leave a link. Old checklists left behind become stale; mark them historical.

## Data and databases

- Use read-only access only. Follow [database-access-and-credentials](./features/database-access-and-credentials.instructions.md). A `SELECT` that calls a function with side effects is not read-only.
- A write to a scratch database needs the user's explicit permission for that task. Name the database and say what it holds.
- Files under `docs/investigations/*/data/` are Git-ignored. Never commit database dumps, exports, or credentials. Findings may report aggregate counts and identifiers needed for the argument, not copied rows or personal data.
- Say when evidence is available only in one checkout, so a reader knows what they can repeat.

## Scripts and queries

- Scripts that read evidence must not write to it. They write output only to a path given on the command line or to a named default.
- Record the exact command, input versions, and result next to each check. Do not report a check as passed unless it was run.
- Keep SQL used as evidence in a file, not only in prose, so it can be rerun.

## Writing

- Follow [writing-style](./writing-style.instructions.md).
- Separate reported, verified, and suspected facts in the text. Do not state a cause as fact before the findings support it.
