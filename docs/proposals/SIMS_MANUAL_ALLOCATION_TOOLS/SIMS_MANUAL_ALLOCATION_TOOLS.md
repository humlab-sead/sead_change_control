# Tools For Manual SIMS Identity Allocation And Administration

## Status

- Proposed follow-up to the SEAD identity cutover. Not approved, not implemented.
- Tracked by [#509](https://github.com/humlab-sead/sead_change_control/issues/509).
- Scope: a command-line tool for change request authors, and administrative tools for the SEAD Identity Management System (SIMS).
- Goal: authors and administrators can work with identities without writing API requests or database queries by hand.

## Summary

Add a command-line tool to `sead_change_control` that gets tracked IDs and UUIDs from SIMS for hand-written change requests, using the existing `/identity` API. Then add the administrative operations that the API does not offer yet to `sead_authority_service`, which runs SIMS.

The SEAD identity cutover (`SEAD_IDENTITY_CUTOVER_PHASE_1_TASK_PLAN.md` in `sead_shape_shifter`, decision `D8`) leaves these tools out and refers to this proposal.

## Problem

After the cutover, tracked tables have no ID defaults. A hand-written change request that inserts into a tracked table needs its IDs and UUIDs from SIMS. Today the author has to build the API request by hand, keep track of the run ID, and copy the returned values into SQL.

An administrator who needs to inspect or correct identities can list scopes and key contracts, and can see the state of a binding set whose UUID they already have. Everything else needs database access.

## Scope

- A command-line tool for change request authors.
- The list of administrative operations, and which of them need new API endpoints.

## Non-Goals

- Changing which entity types allow allocation. That is decision `D15` of the cutover.
- Initializing ID allocators from existing SEAD IDs. The backfill work covers that.
- Deciding whether SIMS adopts a UUID that a source supplies (cutover decision `D9`).
- Importing taxa lookups and classifiers, which is done with a separate project.
- A web interface.

## Current Behavior

Checked against the `sead_authority_service` repository on 2026-12-18.

| Endpoint under `/identity` | What it does |
|---|---|
| `GET /capabilities` | Lists, per entity type, whether SIMS can allocate, bind an existing ID and confirm automatically |
| `POST /resolve` | Resolves and binds a batch of source keys in one transaction; returns the ID and UUID of each |
| `GET /binding-sets/{uuid}` | Returns the state, change request name and binding count of one binding set |
| `POST /binding-sets/{uuid}/confirm`, `/reject` | Confirms or rejects a proposed binding set |
| `POST /binding-sets/{uuid}/change-request` | Records a change request name on a confirmed binding set |
| `POST /detect-change` | Compares a content hash with the stored one |
| `GET /scopes` | Lists source scopes |
| `GET /scope-contracts`, `POST /scope-contracts` | Lists and registers the business keys of a provider scope |

Facts that shape the tools:

- A batch is identified by its scope and run ID. Sending the same batch again returns the stored result. Sending a different batch under the same run ID is refused.
- A rejected batch needs a new run ID. A source key with an unconfirmed binding is refused until that binding set is confirmed or rejected.
- The scope `sead://migration` already exists, for migrations that produce or change tracked entities. It needs no business-key contract.
- In the repository's identity policy, allocation is enabled for `sample_group`, `sample`, `dataset`, `submission`, `site` and `feature_type`. It is not enabled for other entity types, including `method`, `data_type` and `unit`. The deployed policy may differ.
- Allocation fails for an entity type until its allocator has been initialized.
- Only contract registration requires a caller token.

## Proposed Design

### Command-line tool in `sead_change_control`

The command names are proposals.

| Command | Purpose | API |
|---|---|---|
| `capabilities` | Show what can be allocated or bound | `GET /capabilities` |
| `allocate` | Get IDs and UUIDs for the rows in a request file, including binding to an existing ID where the entity type allows it | `POST /resolve` |
| `show` | Show the state of a binding set | `GET /binding-sets/{uuid}` |
| `confirm`, `reject` | Settle a proposed binding set | `POST .../confirm`, `.../reject` |
| `associate` | Record the change name on a confirmed binding set | `POST .../change-request` |

`allocate` works like this:

1. The author writes a request file for the change: one entry per new row, with the entity type and a source key.
2. The tool sends it as one batch in the scope `sead://migration`, with a run ID derived from the change name.
3. The tool writes a result file with the source key, ID, UUID and binding set of each row. The author commits it with the change.
4. The author writes the IDs and UUIDs from the result file into the deploy script.

The change request holds literal values, so deploying it does not call SIMS. This keeps a build from empty independent of SIMS.

The source key should identify the real entity, such as the name of a method, so that a second change that refers to the same entity gets the same identity. The exact key format per entity type is an open question.

### Administrative tools in `sead_authority_service`

Possible with the existing API: list scopes and their key contracts, register contracts, show a binding set's state, and confirm or reject it.

Need new endpoints:

| Operation | Why |
|---|---|
| List binding sets by scope and state | Today the UUID must already be known, so proposed sets that were left behind cannot be found |
| Show the bindings in a set | The response has only a count |
| Look up an identity by ID, UUID or source key | Answers "what is this ID?" and "was this row already allocated?" |
| Show each allocator's next ID and whether it is initialized | Shows why an allocation fails |
| Invalidate an identity that was allocated by mistake | Only rejecting a whole proposed set does this today |
| List identities that were allocated and never used | Finds gaps left by abandoned work |

Administrative operations that write must require an authenticated caller. Decide the rule before adding them, and decide at the same time whether it also applies to `POST /resolve` and the confirm and reject endpoints.

## Alternatives Considered

- **Call the API by hand:** needs no new code, but run IDs and returned values are easy to lose or copy wrongly.
- **Query the identity database directly:** works for reading, but needs database access and bypasses the rules that the service applies.
- **Deliver hand-written rows through Shape Shifter:** suits larger imports, not a change that adds a few rows.

## Risks And Tradeoffs

- The tool is of limited use for classifiers and lookups until the identity policy enables allocation for them.
- An ID that is allocated for a change that is never deployed stays unused. Rejecting works only while the binding set is proposed, and most entity types confirm automatically.
- A poorly chosen source key either allocates the same entity twice or merges two different entities.

## Testing And Validation

Test the tool against a SIMS instance with a disposable identity database: allocate, repeat the same request, send a changed request under the same run ID, reject a proposed set, and request a type that does not allow allocation.

## Acceptance Criteria

- `P-AC-1` An author can get IDs and UUIDs for the new rows of one change from a request file, without writing an API request.
- `P-AC-2` Running the same request file again returns the same IDs and UUIDs.
- `P-AC-3` The result file is stored with the change and records the binding set.
- `P-AC-4` A request that SIMS refuses leaves no result file and shows the reason.
- `P-AC-5` An administrator can find a proposed binding set and see its bindings without database access.
- `P-AC-6` Every new operation that writes rejects a caller without valid credentials.

## Planning Handoff

- **Confirmed:** the tools are not part of the cutover. Deploy scripts hold literal IDs and do not call SIMS.
- **Preserve:** SIMS alone allocates IDs. The tools use the API and do not write to the identity database.
- **Expected validation:** the cases under Testing And Validation.
- **Open questions:** all of the questions below, to resolve before a phase plan.

## Open Questions

- What does an author do between the cutover and the first version of the tool: call the API by hand, or wait with inserts into tracked tables?
- What is the source key format for each entity type?
- Which entity types do hand-written changes need that the identity policy does not allow today?
- How are callers authenticated?
- Do the administrative operations belong in the command-line tool, in the service, or both?

## Final Recommendation

Build the command-line tool first, on the existing API. Add the administrative endpoints afterwards, starting with listing binding sets and showing their bindings.
