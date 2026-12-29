# Tools For Manual SIMS Identity Allocation And Administration

## Status

- Approved 2026-12-27 as a follow-up to the SEAD identity cutover. Not implemented.
- Tracked by [#509](https://github.com/humlab-sead/sead_change_control/issues/509).
- Scope: a command-line tool for change request authors, and administrative tools for the SEAD Identity Management System (SIMS).
- Goal: authors and administrators can work with identities without writing API requests or database queries by hand.

## Summary

Add a command-line tool to `sead_change_control` that gets tracked IDs and UUIDs from SIMS for hand-written change requests, using the existing `/identity` API. Then add read-only administrative operations that the API does not offer yet to `sead_authority_service`, which runs SIMS.

The [SEAD identity cutover](https://github.com/humlab-sead/sead_shape_shifter/blob/dev/docs/proposals/done/CUTOVER_AND_DEPLOYMENT/SEAD_IDENTITY_CUTOVER_PHASE_1_TASK_PLAN.md) (decision `D8`) leaves these tools out and refers to this proposal. Its [phase 7 task plan](https://github.com/humlab-sead/sead_shape_shifter/blob/dev/docs/proposals/done/CUTOVER_AND_DEPLOYMENT/SEAD_IDENTITY_CUTOVER_PHASE_7_TASK_PLAN.md) sets the procedure for the first hand-written change.

The [Authority Service](https://github.com/humlab-sead/sead_authority_service) security hardening proposal, `docs/proposals/SECURITY_HARDENING/SECURITY_HARDENING.md`, is an approved prerequisite. Its implementation and validation must be completed before these tools access the shared issuer; deployment has not been verified.

## Problem

After the cutover, tracked tables have no ID defaults. A hand-written change request that inserts into a tracked table needs its IDs and UUIDs from SIMS. Today the author has to build the API request by hand, keep track of the run ID, and copy the returned values into SQL.

An administrator who needs to inspect or correct identities can list scopes and key contracts, and can see the state of a binding set whose UUID they already have. Everything else needs database access.

## Scope

- A command-line tool for change request authors to allocate and bind identities, confirm or reject proposed binding sets, and associate confirmed sets with changes.
- New read-only administrative operations, starting with finding binding sets and inspecting their bindings.

## Non-Goals

- Changing which entity types allow allocation. That is decision `D15` of the cutover.
- Initializing ID allocators from existing SEAD IDs. The backfill work covers that.
- Deciding whether SIMS adopts a UUID that a source supplies (cutover decision `D9`).
- Importing taxa lookups and classifiers, which is done with a separate project.
- A new operation to invalidate an individual identity, or a report claiming that identities were never used. These require a separate lifecycle decision. This does not remove the existing rejection of a proposed binding set.
- A web interface.

## Current Behavior

The API summary was checked against the `sead_authority_service` repository on 2026-12-18; identity resolution and the repository policy were rechecked on 2026-12-27. The deployed policy may differ.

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
- SIMS looks up each supplied key by scope, entity type, key type and exact value. A confirmed binding can be returned as `matched`; an approved existing ID can also be bound explicitly. SIMS does not search SEAD for an existing row.
- `sead://admin` and `sead://migration` are internal scopes and need no registered business-key contract. The cutover's hand-written classifier example uses `sead://admin`.
- In the repository's identity policy, allocation is enabled for `sample_group`, `sample`, `dataset`, `submission`, `site`, `taxa`, `feature_type`, `taxa_tree_author`, `taxa_tree_family`, `taxa_tree_genus` and `taxa_tree_order`. It is not enabled for `method`, `data_type` or `unit`. No listed type has `auto_confirm` enabled.
- Allocation fails for an entity type until its allocator has been initialized.
- In the checked-in application, contract registration requires a caller token and an allowed scope prefix. The other listed operations do not require general caller authentication. Deployed network controls are unverified.

The [cutover summary](https://github.com/humlab-sead/sead_shape_shifter/blob/dev/docs/proposals/done/CUTOVER_AND_DEPLOYMENT/SEAD_IDENTITY_CUTOVER_SUMMARY.md) records that gate 6 passed on 2026-12-27 and gate 7 has not started. Normal deliveries wait for gate 7; its designated test change follows the phase 7 task plan.

## Proposed Design

### Command-line tool in `sead_change_control`

The command names are proposals.

| Command | Purpose | API | Required grant |
|---|---|---|---|
| `capabilities` | Show what can be allocated or bound | `GET /capabilities` | Read capabilities |
| `allocate` | Get IDs and UUIDs for new rows in a request file | `POST /resolve` | Resolve identities |
| `bind-existing` | Bind source keys to explicitly approved existing SIMS IDs where the entity type allows it | `POST /resolve` | Resolve identities |
| `show` | Show the state of a binding set | `GET /binding-sets/{uuid}` | Read binding sets |
| `confirm`, `reject` | Settle a proposed binding set | `POST .../confirm`, `.../reject` | Confirm binding sets or reject binding sets, respectively |
| `associate` | Record the change name on a confirmed binding set | `POST .../change-request` | Associate change requests |

The table gives the grant for each listed API call. A workflow that makes several calls needs the grants for each of them.

For `allocate`, the author supplies the qualified Sqitch change name, the scope and one entry per new row. Before requesting allocation, the author checks existing SEAD rows and pending changes: a `new` SIMS outcome alone does not prove that the real entity is new. The tool records a run ID for the attempt under the qualified change name before sending the batch.

The response is a draft, not a result to commit. After reviewing it, the author confirms the binding set if needed and associates it with the intended qualified change. The tool checks the current set state and association before producing a release-ready result. It refuses to overwrite an association with another change. If an `allocate` outcome is `matched`, the tool shows it as an existing identity and stops release preparation for that attempt; it must not present it as a new row to insert.

Release-ready results must come from the shared SIMS issuer, not a rehearsal copy. The tool must fail closed when it cannot verify that its configured endpoint is the shared issuer; a user-supplied label alone is not verification. The result records a non-secret issuer identifier, the qualified change name, scope, run ID, binding set, state, and each entity type, source key, outcome, ID and UUID. Rehearsal results stay local and must never be committed or released. How the tool verifies the issuer against trusted configuration must be decided before the CLI is released.

Authenticating the caller does not establish which identity database the service uses. Transport authentication alone does not establish that either; issuer verification remains a separate release requirement.

The author commits the release-ready result with the change and writes the new IDs and UUIDs as literals in the deploy and verify scripts. Deployment and builds from empty do not call SIMS.

`bind-existing` is a separate operation: the author supplies an explicitly approved SIMS ID, and the result identifies it as an existing identity, not an instruction to insert a new row. The author checks that the referenced row exists or that the change has the necessary dependency on the change that will add it. A match in one scope does not automatically create a binding in another.

#### Access and request limits

The CLI is a SIMS-only caller. Give each approved caller a distinct bearer token and only the operation grants it needs, including separate grants for reads, confirmation and rejection. A grant applies to the operation across all source scopes, not just `sead://admin` or `sead://migration`. Do not grant an operation to a caller that cannot be trusted with all scopes. Existing SIMS lifecycle and provider-contract checks still apply.

Use an approved private network path. Protect credentials with TLS or an authenticated tunnel when traffic crosses an untrusted network. Provision tokens through protected secret configuration, support rotation and revocation, and keep tokens out of command arguments, URLs, logs, request files, attempt records and release-ready results.

Before these tools access the shared issuer, the approved security hardening must be implemented and validated, including caller authentication and operation authorization for every operation. Missing or invalid credentials, insufficient grants and missing server security configuration must fail closed. Add client credential support before server enforcement; do not use anonymous access as a rollout or rollback fallback. After hardening and until this CLI is available, use the approved temporary SIMS-only operator CLI described in the security proposal. Verify the new CLI on its approved path and retire the temporary caller's access when it is replaced. The gate 7 test continues to follow its own task plan.

Respect the service's documented request-body, identity-batch and nested-input limits once set. Report an oversized request without producing a release-ready result. Do not silently split a batch: atomicity, idempotency and `shares_identity_with` references must be preserved.

#### Scope and keys

- Use `sead://admin` for hand-written changes to SEAD-administered entities, such as classifiers and methods.
- Use `sead://migration` for other Sqitch-driven schema or data migrations. Do not switch scopes to obtain a different ID for the same entity.

For either scope, use a reviewed business key that identifies the entity independently of the change name. Before supporting an entity type, document its key fields, their order and an unambiguous exact string format, including escaping. Do not silently normalize keys. The phase 7 classifier example uses a `business_key` of `type_name=Dating sample` for `sample_type` in `sead://admin`; it does not define keys for other types. An existing key binding is reused only in the same scope and entity type. Linking across scopes requires an explicitly approved existing ID, not another allocation.

#### Retries and rejected attempts

Persist each attempt's run ID, request and state separately under the qualified change name. An identical retry reuses that ID, including after an interrupted response. A changed payload cannot reuse a completed run ID. If a proposed set is rejected, mark its draft unusable and require an explicit replacement attempt with a new run ID; keep the rejected attempt distinguishable from the replacement. Do not generate a new ID silently or merely to obtain another identity. If the set is already confirmed, stop for review instead of trying to reject or replace it automatically. If a confirmed change is abandoned, leave its identity in place; its ID is not reassigned to another identity.

### Administrative tools in `sead_authority_service`

Possible with the existing API: list scopes and their key contracts, register contracts, show a binding set's state, and confirm or reject it. Allocation, confirmation, rejection and association remain part of the CLI workflow; the read-only restriction below applies to new administrative operations, not those existing API operations.

Start the new administrative endpoints with listing binding sets and showing their bindings. The other read-only operations are candidates for later work:

| Operation | Why |
|---|---|
| List binding sets by scope and state | Today the UUID must already be known, so proposed sets that were left behind cannot be found |
| Show the bindings in a set | The response has only a count |
| Look up an identity by ID, UUID or source key | Answers "what is this ID?" and "was this row already allocated?" |
| Show each allocator's next ID and whether it is initialized | Shows why an allocation fails |

SIMS is not told when a change is deployed. An identity without a row in one database may still be referenced by a pending change or used in another database. A future report could state that an identity was not found in a specified database at a specified time, but that would not prove it was never used.

Each new administrative operation must require authentication and its own explicit operation grant, applied across all scopes. If contract registration is exposed, it also retains the separate registration caller token and allowed scope-prefix check. The specific grants and callers for new operations must be decided before those operations are released.

## Alternatives Considered

- **Call the API by hand:** needs no new code, but run IDs and returned values are easy to lose or copy wrongly.
- **Query the identity database directly:** works for reading, but needs database access and bypasses the rules that the service applies.
- **Deliver hand-written rows through Shape Shifter:** suits larger imports, not a change that adds a few rows.

## Risks And Tradeoffs

- The tool is of limited use for classifiers and lookups until the deployed identity policy enables allocation for them.
- An abandoned change may leave a confirmed identity without a deployed row; its ID remains reserved. Rejecting works only while the binding set is proposed; confirmation may also be automatic if the deployed policy allows it.
- A poorly chosen source key or scope can allocate the same entity twice or merge two different entities. Backfilled identities need not have source-key bindings, so `new` is not a duplicate check.
- A compromised caller can exercise each granted operation across all scopes. Restrict its grants and protect and rotate its credentials.
- Authentication or network changes can interrupt operator work. Coordinate the temporary client, service enforcement and this CLI without restoring anonymous access.

## Testing And Validation

Test against a SIMS instance with a disposable identity database: replay an identical attempt, reuse its ID with a changed payload, reject a proposed set and explicitly replace the attempt, and request a type that does not allow allocation. Check the different scopes, `matched` outcomes and explicit existing-ID binding. Exercise issuer verification and the confirmed-set association checks, including a rehearsal issuer and an association to another change. Deploy SQL containing the recorded values to a disposable SEAD database with SIMS unavailable.

In staging, exercise each CLI and new administrative operation with its grant and with missing, invalid, revoked and insufficient credentials. Check that denied operations make no identity writes, granted operations work across at least two scopes, and the SIMS-only caller cannot access reconciliation. If contract registration is supported, also test its separate token and scope-prefix checks. Verify the approved private path, credential rotation and revocation, and that logs and persisted results contain no tokens.

Test configured body-size, identity-batch and nested-input limits at and above their boundaries, including streamed bodies without `Content-Length`. Oversized requests must be rejected before identity writes, with a clear error and no automatic batch splitting. Check that accepted batches retain atomicity, retry behavior and shared-identity references.

## Acceptance Criteria

- `P-AC-1` An author can get IDs and UUIDs for the new rows of one change from a request file, without writing an API request.
- `P-AC-2` Retrying an identical, non-rejected attempt reuses its run ID and returns the same IDs and UUIDs; a changed payload cannot reuse that completed run ID.
- `P-AC-3` A result is release-ready only for the verified shared issuer and a confirmed binding set associated with the intended qualified change. It records the attempt and identities, is stored with the change, and its literal values deploy correctly while SIMS is unavailable. Rehearsal results cannot become release-ready.
- `P-AC-4` A request that SIMS refuses shows the reason and produces no release-ready result for that attempt.
- `P-AC-5` The first new administrative endpoints are read-only and let an administrator find a proposed binding set and see its bindings without database access.
- `P-AC-6` Every CLI operation and new administrative read or write requires an authenticated caller with its specific operation grant. Missing, invalid, revoked or insufficient credentials are denied without identity writes. Grants apply across scopes; contract registration also requires its separate token and allowed scope prefix.
- `P-AC-7` After rejection, an attempt cannot be replayed or used as release-ready output. An explicit replacement uses a different persisted run ID, and its result is distinguishable from the rejected attempt.
- `P-AC-8` The tool uses the specified scope and key for each supported workflow. Tests show that the same key in different scopes does not match automatically and that an explicitly approved ID can bind across scopes when policy permits. An `allocate` match is not offered as a new row; binding an existing ID is a separate operation.
- `P-AC-9` The CLI works as a SIMS-only caller on an approved private path, using a distinct bearer token that can be rotated and revoked. Credentials are protected in transit across untrusted networks and do not appear in command arguments, URLs, logs, request files, attempt records or release-ready results. The caller cannot access reconciliation.
- `P-AC-10` Configured body-size, identity-batch and nested-input limits are tested at and above their boundaries, including streamed bodies without `Content-Length`. An oversized request is rejected before identity writes, reports the reason and produces no release-ready result; the CLI does not split it automatically. Accepted batches preserve atomicity, idempotency and shared-identity references.
- `P-AC-11` New administrative operations do not invalidate individual identities or claim to identify identities that were never used. The CLI continues to support rejection of proposed binding sets.

## Planning Handoff

- **Confirmed:** the tools are not part of the cutover. Until they exist, authors use the SIMS API; after security hardening, the proposed temporary operator CLI provides that access. Deploy scripts hold literal IDs and do not call SIMS.
- **Security dependency:** the hardening proposal is approved and is a prerequisite; deployment is not yet verified. Coordinate client credential support and private access before enforcing authentication. Complete and validate hardening before these tools access the shared issuer; retire the temporary caller after the new CLI is verified. Do not restore anonymous access on rollback.
- **Preserve:** SIMS alone allocates IDs. The tools use the API and do not write to the identity database. Rehearsal identities are never committed. Rejection of a proposed set remains available; do not invalidate an individual confirmed identity when a change is abandoned. The gate 7 test follows its own task plan, including stopping and reporting an unexpected result. Preserve batch atomicity, idempotency and shared-identity references.
- **Expected validation:** the cases under Testing And Validation.
- **Open questions:** all of the questions below, to resolve before a phase plan.

## Open Questions

- How can the CLI verify, using trusted configuration, that an endpoint uses the shared identity database rather than a rehearsal copy?
- What exact source key format is approved for each supported entity type and scope?
- Which entity types do hand-written changes need that the identity policy does not allow today?
- How will operator credentials be provisioned, rotated and revoked, and which callers receive each all-scope grant?
- What request limits will be chosen from representative workloads, and how will the CLI report them?
- Do the administrative operations belong in the command-line tool, in the service, or both, and what separate grant does each need?

## Final Recommendation

Build the command-line tool first, with Authority Service security hardening as a prerequisite for shared-issuer access. Add read-only administrative endpoints afterwards, starting with listing binding sets and showing their bindings. Defer individual identity invalidation and "never used" reports.
