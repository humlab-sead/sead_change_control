#!/bin/bash
# Lists the manifest tables whose primary key column still has a default, is an identity column, or owns a sequence.
#
# Usage: check_pk_defaults.sh DBNAME MANIFEST
#
#   DBNAME    database to read
#   MANIFEST  tracked_tables_manifest.tsv (lines starting with # are skipped)
#
# Connects with the standard PGHOST, PGPORT and PGUSER variables and ~/.pgpass.
# Every query runs in a read-only transaction (default_transaction_read_only=on).
#
# Prints one line per table with a default: table, primary key column, and what was found.
# Prints "checked N tables, M with a default or sequence" to stderr.
# Exits 1 when a table or its primary key column is missing, or when any table has a default or sequence. Exits 0 otherwise.

set -euo pipefail

usage() {
    echo "usage: $(basename "$0") DBNAME MANIFEST" >&2
    exit 2
}

[ "$#" -eq 2 ] || usage

dbname="$1"
manifest="$2"

[ -f "$manifest" ] || { echo "error: manifest not found: $manifest" >&2; exit 1; }

export PGOPTIONS='-c default_transaction_read_only=on'
export PGDATABASE="$dbname"

psql_query() {
    psql -X -q -At -v ON_ERROR_STOP=1 -c "$1"
}

check_identifier() {
    local name="$1"
    [[ "$name" =~ ^[a-z_][a-z0-9_]*$ ]] || { echo "error: not a plain identifier in manifest: $name" >&2; exit 1; }
}

table_count=0
flagged_count=0
missing_count=0

while IFS=$'\t' read -r table pk _excluded; do
    [ -z "$table" ] && continue
    [[ "$table" == \#* ]] && continue
    [ "$table" = "table_name" ] && continue
    check_identifier "$table"
    check_identifier "$pk"
    table_count=$((table_count + 1))

    found="$(psql_query "select coalesce(column_default, '') || '|' || is_identity
                         from information_schema.columns
                         where table_schema = 'public' and table_name = '$table' and column_name = '$pk'")"
    if [ -z "$found" ]; then
        echo "error: primary key column $table.$pk not found" >&2
        missing_count=$((missing_count + 1))
        continue
    fi

    column_default="${found%|*}"
    is_identity="${found##*|}"
    sequence="$(psql_query "select coalesce(pg_get_serial_sequence('public.$table', '$pk'), '')")"

    problems=()
    [ -n "$column_default" ] && problems+=("default $column_default")
    [ "$is_identity" = "YES" ] && problems+=("identity column")
    [ -n "$sequence" ] && problems+=("sequence $sequence")

    if [ "${#problems[@]}" -gt 0 ]; then
        printf '%s\t%s\t%s\n' "$table" "$pk" "$(IFS=';'; echo "${problems[*]}")"
        flagged_count=$((flagged_count + 1))
    fi
done < "$manifest"

echo "checked $table_count tables, $flagged_count with a default or sequence" >&2

if [ "$missing_count" -gt 0 ] || [ "$flagged_count" -gt 0 ]; then
    exit 1
fi
