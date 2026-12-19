#!/bin/bash

RESET='\e[0m'
RED='\e[31m'
GREEN='\e[32m'
BLUE='\e[34m'
GRAY='\e[90m'
YELLOW='\e[33m'
BOLD='\e[1m'
UNDERLINE='\e[4m'

function info() {
    echo -e "${GREEN}info${RESET}: $1"
}

function warning() {
    echo -e "${YELLOW}warning${RESET}: $1"
}

function error() {
    echo -e "${RED}error${RESET}: $1"
}

colorize() {
    local color=$1
    shift
    local reset='\033[0m'
    local code

    case "$color" in
        red) code='\033[0;31m' ;;
        green) code='\033[0;32m' ;;
        yellow) code='\033[0;33m' ;;
        blue) code='\033[0;34m' ;;
        *) code='' ;;
    esac

    echo -e "${code}$*${reset}"
}

function find_parent_with_basename() {
    local path="$1"
    local target_basename="$2"
    while [[ "$path" != "/" && "$path" != "." ]]; do
        if [[ "$(basename "$path")" == "$target_basename" ]]; then
            echo "$path"
            return 0
        fi
        path=$(dirname "$path")
    done
    return 1
}

# This function find the version tag for a change in a project
function get_change_tag() {
    

    local project=$1
    local change=$2

    change="${change##*/}"
    change="${change%.*}"

    echo $(grep -A999 -e "^${change}" $project/sqitch.plan | grep -e "^@[23].*" | head -1 | cut -d ' ' -f 1)
}

# This function reads the sorted list of projects from projects.txt
function get_projects() {
    local script_dir=$(dirname "$0")
    local projects_file=$(realpath $script_dir/../projects.txt)
    echo $(grep -v '^#' $projects_file | grep -v '^[[:space:]]*$')
}

# This function finds the project that contains a specific change
function find_project() {
    local cr=$1
    local projects=$(get_projects)
    for project in $projects; do
        if [ -f "$project/deploy/${cr}.sql" ]; then
            echo $project
            return
        fi
    done
}

# This function retrieves the issue url for a change in a project plan.
function get_cr_issue_url() {
    local project=$1
    local change=$2

    change="${change##*/}"
    change="${change%.*}"
    url=$(grep -e "^${change}" $project/sqitch.plan | grep -o 'https://github.com/humlab-sead/sead_change_control/issues/[0-9]*:')
    if [ -z "$url" ]; then
        url=$(grep -e "^${change}" $project/sqitch.plan | grep -o 'https://github.com/humlab-sead/sead_change_control/issues/[0-9]*')
        if [ -z "$url" ]; then
            return
        fi
    fi
    echo ${url%:}
}

# This function retrieves the issue id for a change from the URL found in the project plan.
function get_cr_issue_id() {
    url=$(get_cr_issue_url $1 $2)
    echo ${url##*/}
}

# This function retrieves the comment for a change in a project plan (issue url is stripped away).
function get_cr_comment()
{
    local project=$1
    local change=$2
    local comment
    comment=$(awk -v keyword="$change" '$1 == keyword { match($0, /#(.*)$/); print substr($0, RSTART+1, RLENGTH-1) }' "$project/sqitch.plan")
    if [[ "$comment" == *"https://"* ]]; then
        comment=$(printf '%s\n' "$comment" | cut -d':' -f3-)
    fi
    comment=$(printf '%s\n' "$comment" | sed -e 's/^ *//' -e 's/ *$//')
    printf '%s\n' "$comment"
}

function get_cr_author() {
    local project=$1 change=$2
    awk -v keyword="$change" '
        $1 == keyword {
            for (i = 2; i <= NF; i++) {
                if ($i ~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T/) {
                    author = $(++i)
                    while (++i <= NF && $i !~ /^</) author = author " " $i
                    if (i <= NF && $i ~ /^</) print author
                    exit
                }
            }
        }
    ' "$project/sqitch.plan"
}

# Replace or add a metadata field inside the first SQL comment header.
function replace_or_add_line() {
    local file=$1 keyword=$2 replacement=$3 temporary
    temporary=$(mktemp "${file}.XXXXXX") || return 1

    if ! HEADER_KEYWORD="$keyword" HEADER_REPLACEMENT="$replacement" awk '
        !done && !in_header && /^[[:space:]]*\/\*/ { in_header = 1 }
        in_header && index($0, ENVIRON["HEADER_KEYWORD"]) == 1 {
            next_char = substr($0, length(ENVIRON["HEADER_KEYWORD"]) + 1, 1)
            if (next_char == "" || next_char ~ /[[:space:]]/) {
                print ENVIRON["HEADER_REPLACEMENT"]
                replaced = 1
                next
            }
        }
        in_header && /^[[:space:]]*\*+\// {
            if (!replaced) print ENVIRON["HEADER_REPLACEMENT"]
            in_header = 0
            done = 1
        }
        { print }
    ' "$file" > "$temporary"; then
        rm -f -- "$temporary"
        return 1
    fi

    if ! chmod --reference="$file" "$temporary" || ! mv -- "$temporary" "$file"; then
        rm -f -- "$temporary"
        return 1
    fi
}

function has_cr_metadata_header() {
    awk '
        !in_header && /^[[:space:]]*--/ { next }
        !in_header && /^[[:space:]]*$/ { next }
        !in_header && /^[[:space:]]*\/\*/ {
            if ($0 ~ /\*\//) exit
            in_header = 1
            next
        }
        !in_header { exit }
        in_header && /^[[:space:]]*(Author|Date|Description|Issue)([[:space:]]|$)/ { has_field = 1 }
        in_header && /^[[:space:]]*\*+\// { valid = has_field; exit }
        END { exit !valid }
    ' "$1"
}

# This function updates the header of a change in a project with change name, issue url and comment..
function update_cr_header(){
    local project=$1
    local change=$2
    local types=$3

    change="${change##*/}"
    change="${change%.*}"

    if [ ! -f "$project/deploy/${change}.sql" ]; then
        echo "Change $project/deploy/${change}.sql does not exist"
        exit 64
    fi

    if [ -z "$types" ]; then
        types=(deploy)
    fi
    for type in "${types[@]}"; do

        local filename="$project/$type/$change.sql"
        if [ ! -f "$filename" ]; then
            echo "Change $filename does not exist"
            exit 64
        fi
        if ! has_cr_metadata_header "$filename"; then
            echo "error: $filename has no SQL metadata header; add one before updating" >&2
            return 1
        fi
        echo "Updating $filename"

        if head -n 1 "$filename" | grep -qi "^-- ${type}"; then
            sed -i '1d' "$filename"
        elif head -n 1 "$filename" | grep -q '^[[:space:]]*/\*'; then
            sed -i $'1i\\\n' "$filename"
        fi
        sed -i "1i\
-- ${type^} $project: $change" "$filename"

        local issue_url=$(get_cr_issue_url "$project" "$change")

        if [ ! -z "$issue_url" ]; then
            echo "$issue_url"
            replace_or_add_line "$filename" "  Issue" "  Issue         $issue_url"
        fi

        local cr_note=$(get_cr_comment "$project" "$change")
        if [ ! -z "$cr_note" ]; then
            echo "$cr_note"
            replace_or_add_line "$filename" "  Description" "  Description   $cr_note"
        fi

        local change_date=${change:0:8}
        if [[ $change_date =~ ^[0-9]+$ ]]; then
            replace_or_add_line "$filename" "  Date" "  Date          $(date -d "${change_date}" +%Y-%m-%d)"
        fi
    done

}

function count_number_of_set() {
    local count=0
    for var in "$@"; do
        if [ "$var" != "" ]; then
            let count=count+1
        fi
    done
    echo "$count"
}


function basename_without_extension() {
    local path=$1
    local base=$(basename -- "$path")
    echo "${base%.*}"
}

function dirname_without_trailing_slash() {
    local path=$1
    local dir=$(dirname -- "$path")
    echo "${dir%/}"
}

function get_absolute_path() {
    local path=$1
    local dir=$(dirname_without_trailing_slash "$path")
    local base=$(basename_without_extension "$path")
    echo "$dir/$base"
}

function get_absolute_path_without_extension() {
    local path=$1
    local dir=$(dirname_without_trailing_slash "$path")
    local base=$(basename_without_extension "$path")
    echo "$dir/$base"
}
