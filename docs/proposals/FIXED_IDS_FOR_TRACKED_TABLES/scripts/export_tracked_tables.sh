#!/bin/bash
# Exports the manifest tables and the Sqitch registry of one database, and hashes each table file.
#
# Usage: export_tracked_tables.sh DBNAME MANIFEST OUTDIR
#
#   DBNAME    database to read
#   MANIFEST  tracked_tables_manifest.tsv (lines starting with # are skipped)
#   OUTDIR    new or empty folder outside the repository
#
# Connects with the standard PGHOST, PGPORT and PGUSER variables and ~/.pgpass.
# Every query runs in a read-only transaction (default_transaction_read_only=on).
#
# Writes:
#   OUTDIR/tables/<table>.csv  columns in ordinal order without the excluded columns, sorted by primary key
#   OUTDIR/sha256.tsv          table, row count and SHA-256 of each table file
#   OUTDIR/registry.tsv        project, change, change_id and script_hash from sqitch.changes
#
# Stops with an error when a table or its primary key column is missing, or when a column of
# type uuid is left in the export because the manifest does not exclude it.

set -euo pipefail

usage() {
    echo "usage: $(basename "$0") DBNAME MANIFEST OUTDIR" >&2
    exit 2
}

[ "$#" -eq 3 ] || usage

dbname="$1"
manifest="$2"
outdir="$3"

[ -f "$manifest" ] || { echo "error: manifest not found: $manifest" >&2; exit 1; }

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(git -C "$script_dir" rev-parse --show-toplevel)"
outdir_abs="$(realpath -m "$outdir")"

case "$outdir_abs/" in
    "$repo_root"/*) echo "error: OUTDIR must be outside the repository: $outdir_abs" >&2; exit 1 ;;
esac

if [ -e "$outdir_abs" ] && [ -n "$(ls -A "$outdir_abs")" ]; then
    echo "error: OUTDIR is not empty: $outdir_abs" >&2
    exit 1
fi

export PGOPTIONS='-c default_transaction_read_only=on'
export PGDATABASE="$dbname"

psql_query() {
    psql -X -q -At -v ON_ERROR_STOP=1 -c "$1"
}

check_identifier() {
    local name="$1"
    [[ "$name" =~ ^[a-z_][a-z0-9_]*$ ]] || { echo "error: not a plain identifier in manifest: $name" >&2; exit 1; }
}

export_table() {
    local table="$1" pk="$2" excluded="$3"
    local columns=() column data_type select_list copy_output row_count file

    check_identifier "$table"
    check_identifier "$pk"

    while IFS='|' read -r column data_type; do
        if [[ ",$excluded," == *",$column,"* ]]; then
            continue
        fi
        if [ "$data_type" = "uuid" ]; then
            echo "error: $table.$column is a uuid column that the manifest does not exclude" >&2
            exit 1
        fi
        columns+=("\"$column\"")
    done < <(psql_query "select column_name, data_type from information_schema.columns
                         where table_schema = 'public' and table_name = '$table' order by ordinal_position")

    if [ "${#columns[@]}" -eq 0 ]; then
        echo "error: table public.$table not found or has no exported columns" >&2
        exit 1
    fi
    if [ "$(psql_query "select count(*) from information_schema.columns
                        where table_schema = 'public' and table_name = '$table' and column_name = '$pk'")" != "1" ]; then
        echo "error: primary key column $table.$pk not found" >&2
        exit 1
    fi

    select_list="$(IFS=,; echo "${columns[*]}")"
    file="$outdir_abs/tables/$table.csv"
    copy_output="$(psql -X -At -v ON_ERROR_STOP=1 \
        -c "\\copy (select $select_list from public.\"$table\" order by \"$pk\") to '$file' with (format csv, header)")"
    row_count="${copy_output#COPY }"

    printf '%s\t%s\t%s\n' "$table" "$row_count" "$(sha256sum "$file" | cut -d' ' -f1)" >> "$outdir_abs/sha256.tsv"
}

mkdir -p "$outdir_abs/tables"
printf 'table_name\trow_count\tsha256\n' > "$outdir_abs/sha256.tsv"

table_count=0
while IFS=$'\t' read -r table pk excluded; do
    [ -z "$table" ] && continue
    [[ "$table" == \#* ]] && continue
    export_table "$table" "$pk" "$excluded"
    table_count=$((table_count + 1))
done < "$manifest"

psql -X -q -v ON_ERROR_STOP=1 \
    -c "\\copy (select project, change, change_id, script_hash from sqitch.changes order by project, change) to '$outdir_abs/registry.tsv' with (format csv, delimiter E'\\t', header)"

echo "exported $table_count tables and $(($(wc -l < "$outdir_abs/registry.tsv") - 1)) registry rows to $outdir_abs" >&2
