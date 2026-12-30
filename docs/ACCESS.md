# SEAD Access And Credentials Guide

This guide describes the expected local setup for working with SEAD change control scripts and database connections without storing secrets in the repository.

## Principles

- Keep secrets out of repository files, chat, and shell history.
- Use local credential stores such as `~/.pgpass` and `~/vault/*` over hard-coded passwords.
- Use repository scripts such as `bin/psql.sh` when they match the task.
- Avoid relying on `PGPASSWORD` unless there is no safer practical option.

## Required Tools

Most contributors and operators need:

- `psql`
- `sqitch`
- `gh` for issue-related workflow

## `sqitch.conf` Locations

Typical `sqitch.conf` locations are:

- `./sqitch.conf`
- `~/.sqitch/sqitch.conf`
- `$(sqitch --etc-path)/sqitch.conf`

Keep connection defaults and targets in local configuration rather than embedding them in repository files.

## Preferred Local Credential Sources

The repository already assumes these local patterns:

- `~/.pgpass` with `0600` permissions
- `~/vault/.default.sead.server`
- `~/vault/.default.sead.username`
- `~/vault/.sqitch.env` as a local vault convention when a script or workflow expects Sqitch-related environment values

Do not commit any of these files.

## How `bin/psql.sh` Resolves Defaults

`bin/psql.sh` uses these inputs, in order of practicality:

- `PGHOST`, `PGPORT`, `PGUSER`, and `PGDATABASE` when they are already set
- `~/vault/.default.sead.server` and `~/vault/.default.sead.username` for host and user defaults
- Default database `sead_staging`
- Default port `5433`

Example:

```bash
bin/psql.sh
bin/psql.sh --database sead_staging_test
```

Direct `psql` usage is also fine when you need explicit control:

```bash
psql -h server -p 5433 -U user -d sead_staging
```

## How `bin/deploy-staging` Resolves Access

`bin/deploy-staging` reads host and user defaults from:

- `~/vault/.default.sead.server`
- `~/vault/.default.sead.username`

The deploy script runs `psql` with `--no-password`, so password-based authentication must already be satisfied through libpq-compatible mechanisms such as `~/.pgpass` or equivalent local setup. Test access before starting a deploy if you are unsure.

Use [bin/deploy-staging.md](../bin/deploy-staging.md) for command details and [OPERATIONS.md](OPERATIONS.md) for the standard deployment path.

## Access To SIMS

[`bin/sims-allocate`](../bin/sims-allocate) gets IDs and UUIDs for tracked rows, see [Tracked Tables](CHANGE-LIFECYCLE.md#get-ids-and-uuids-for-tracked-rows). It reads SEAD with `psql`, and connects to SIMS on `127.0.0.1` only, with a token of its own. [Caller Access](https://github.com/humlab-sead/sead_authority_service/blob/dev/docs/OPERATIONS.md#caller-access) in the Authority Service describes how a token is issued, replaced and revoked.

The shared SIMS does not accept the tool yet (2026-12-30). Its caller, `sims-allocate-1`, must first be enabled in the running service, see [sead_authority_service#194](https://github.com/humlab-sead/sead_authority_service/pull/194).

| Setting | Normal use | With `--rehearsal` |
| --- | --- | --- |
| Token file, mode `600` | `~/.config/sead/sims-allocate-token` | `~/.config/sead/sims-allocate-rehearsal-token` |
| Local port of SIMS | `SIMS_PORT` | `SIMS_REHEARSAL_PORT` |
| SEAD connection | `PGHOST`, `PGPORT`, `PGUSER`, and the password in `~/.pgpass`. Use a read-only user. | The same |
| SEAD database, `PGDATABASE` | `sead_staging`, which is the default. Other names are refused. | Any database |

Open an SSH tunnel to the host of the Authority Service in another terminal, and set the port to its local end:

```bash
ssh -N -L <local port>:localhost:<service port> <user>@<host>
export SIMS_PORT=<local port>
```

The port and token are read only when SIMS has to issue an ID, and the SEAD connection only when a row is not in the result files yet.

`--rehearsal <folder>` tries out a change request with a copy of SIMS. The folder is a clone of this repository, and the result files are written there. A folder inside this repository is refused. IDs from a rehearsal must never reach a release, so never commit from the clone, and never put the token hashes of the shared SIMS on a copy.

## Safe Practices

- Do not commit `.env` files or hard-coded connection strings.
- Prefer `psql -v` for SQL variable passing instead of shell string concatenation.
- Validate user-supplied identifiers before interpolating them into SQL or shell commands.
- Prefer local vault files and libpq configuration over exported long-lived credentials.

## Quick Access Checks

Before running a larger workflow, verify the basics:

1. Confirm host and user defaults are the ones you expect.
2. Confirm `~/.pgpass` permissions are `0600` if that file is in use.
3. Confirm `bin/psql.sh` can reach the intended database.
4. Confirm the target named in `sqitch.conf` or on the command line is the intended environment.

## Related Documents

- [DEVELOPMENT.md](DEVELOPMENT.md): contributor workflow.
- [OPERATIONS.md](OPERATIONS.md): staging deployment and release-validation workflow.
- [TROUBLESHOOTING.md](TROUBLESHOOTING.md): diagnosis when access or deploy steps fail.
- [README.md](../README.md): repository entry point.