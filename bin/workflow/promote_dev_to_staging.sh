#!/usr/bin/env bash
set -euo pipefail

readonly repository="humlab-sead/sead_change_control"
readonly source_branch="dev"
readonly target_branch="staging"
readonly released_branch="main"
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
readonly script_dir
repository_root="$(cd -- "${script_dir}/../.." && pwd)"
readonly repository_root
readonly cli_path="${repository_root}/bin/workflow/promote_dev_to_staging.sh"
cd -- "$repository_root"

usage() {
  cat <<'EOF'
Prepare and publish a dev-to-staging promotion pull request.

Usage:
  bin/workflow/promote_dev_to_staging.sh prepare
  bin/workflow/promote_dev_to_staging.sh publish <pull-request-number>

Commands:
  prepare             Fetch branches, verify pull request provenance, and create
                      a draft promotion PR. Validate the candidate against a
                      staging database and record the result on the PR.
  publish <number>    Verify provenance and staging validation, then mark the
                      PR ready for review. Keeps its description as written.
  -h, --help          Show this help.

The staging branch is initialized from main. After review and required checks
pass, merge with:
  gh pr merge <pull-request-number> --merge

Use bin/deploy-staging for database validation. See docs/OPERATIONS.md.
EOF
}

die() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

require_command() {
  command -v "$1" >/dev/null 2>&1 || die "Required command not found: $1"
}

validate_pull_request_number() {
  [[ "$1" =~ ^[1-9][0-9]*$ ]] || die "Pull request number must be a positive integer."
}

check_environment() {
  require_command git
  require_command gh

  gh auth status --hostname github.com >/dev/null 2>&1 || die "Authenticate with 'gh auth login' first."

  local actual_repository
  actual_repository="$(gh repo view --json nameWithOwner --jq .nameWithOwner)" \
    || die "Could not determine the current GitHub repository."
  [[ "$actual_repository" == "$repository" ]] \
    || die "Run this script from ${repository}; current repository is ${actual_repository}."

  local origin_url
  origin_url="$(git remote get-url origin)" || die "Git remote 'origin' is required."
  [[ "$origin_url" =~ github\.com[:/]humlab-sead/sead_change_control(\.git)?$ ]] \
    || die "Git remote 'origin' must point to ${repository}; found ${origin_url}."
}

fetch_branches() {
  if [[ "$(git rev-parse --is-shallow-repository)" == "true" ]]; then
    git fetch --unshallow origin
  else
    git fetch origin
  fi

  local branch
  for branch in "$source_branch" "$target_branch" "$released_branch"; do
    git show-ref --verify --quiet "refs/remotes/origin/${branch}" \
      || die "Remote branch origin/${branch} was not found."
  done
}

has_independent_pull_request() {
  local sha="$1"
  local bases base

  if ! bases="$(gh api "repos/${repository}/commits/${sha}/pulls" --paginate --jq '.[].base.ref')"; then
    die "GitHub API request failed for ${sha}; cannot verify pull request provenance."
  fi

  while IFS= read -r base; do
    [[ -z "$base" ]] && continue
    [[ "$base" == "$target_branch" || "$base" == "$released_branch" ]] && continue
    return 0
  done <<< "$bases"

  return 1
}

verify_provenance() {
  local sha subject parent_line parent_count
  local -a commits parent_fields
  mapfile -t commits < <(
    git rev-list --first-parent \
      "origin/${source_branch}" \
      "^origin/${target_branch}" \
      "^origin/${released_branch}"
  )

  if [[ ${#commits[@]} -eq 0 ]]; then
    printf 'No commits between origin/%s, origin/%s, and origin/%s; nothing to verify.\n' \
      "$source_branch" "$target_branch" "$released_branch"
    return
  fi

  local violations=0
  for sha in "${commits[@]}"; do
    subject="$(git log -1 --format=%s "$sha")"
    parent_line="$(git rev-list --parents -n 1 "$sha")"
    read -r -a parent_fields <<< "$parent_line"
    parent_count=$((${#parent_fields[@]} - 1))

    if [[ "$parent_count" -gt 1 && "$subject" =~ ^Merge\ pull\ request\ #[0-9]+ ]]; then
      continue
    fi

    if has_independent_pull_request "$sha"; then
      continue
    fi

    printf 'Commit lacks a pull request merged into a non-promotion branch: %s %s\n' \
      "${sha:0:8}" "$subject" >&2
    violations=$((violations + 1))
  done

  [[ "$violations" -eq 0 ]] \
    || die "${violations} commit(s) in origin/${source_branch} lack pull request provenance."

  printf 'Verified pull request provenance for the commits being promoted.\n'
}

prepare_promotion() {
  check_environment
  fetch_branches

  local existing_pr
  existing_pr="$(gh pr list \
    --repo "$repository" \
    --state open \
    --base "$target_branch" \
    --head "$source_branch" \
    --json number,url \
    --jq '.[0].url // empty')"
  [[ -z "$existing_pr" ]] || die "An open promotion PR already exists: ${existing_pr}"

  verify_provenance

  local pull_request_url
  if ! pull_request_url="$(gh pr create \
    --repo "$repository" \
    --draft \
    --base "$target_branch" \
    --head "$source_branch" \
    --title "Promote dev to staging" \
    --body-file - <<'EOF'
<!-- promotion-pr -->
## Summary

Promotes `dev` into `staging`.

## Included changes

Review the changes between `staging` and `dev`, including their related pull requests.

## Staging database validation

Not verified: deploy the candidate to a staging database and record the exact command and result.

## Release notes

Record release-relevant changes and operational caveats in `docs/RELEASE-NOTES.md`.
EOF
  )"; then
    die "Could not create the draft promotion pull request."
  fi

  local pull_request_number
  pull_request_number="${pull_request_url##*/}"
  validate_pull_request_number "$pull_request_number"

  printf '\nCreated draft promotion PR: %s\n' "$pull_request_url"
  printf 'Validate the candidate and update the PR description, then mark it ready with: %s publish %s\n' \
    "$cli_path" "$pull_request_number"
}

publish_promotion() {
  local pull_request_number="$1"
  validate_pull_request_number "$pull_request_number"
  check_environment

  local metadata
  metadata="$(gh pr view "$pull_request_number" \
    --repo "$repository" \
    --json state,baseRefName,headRefName,isDraft \
    --jq '[.state, .baseRefName, .headRefName, (.isDraft | tostring)] | @tsv')" \
    || die "Could not read pull request #${pull_request_number}."

  local state base_branch head_branch is_draft
  IFS=$'\t' read -r state base_branch head_branch is_draft <<< "$metadata"
  [[ "$state" == "OPEN" ]] || die "Pull request #${pull_request_number} is not open."
  [[ "$base_branch" == "$target_branch" && "$head_branch" == "$source_branch" ]] \
    || die "Pull request #${pull_request_number} is not a ${source_branch}-to-${target_branch} promotion."
  [[ "$is_draft" == "true" ]] || die "Pull request #${pull_request_number} is not a draft."

  local body
  body="$(gh pr view "$pull_request_number" --repo "$repository" --json body --jq .body)" \
    || die "Could not read the description of pull request #${pull_request_number}."
  [[ "$body" == *"## Staging database validation"* ]] \
    || die "Add a staging database validation section to the PR description before publishing."
  [[ "$body" != *"Not verified: deploy the candidate to a staging database"* ]] \
    || die "Replace the staging validation placeholder with the command and result before publishing."

  fetch_branches
  verify_provenance

  if ! gh pr ready "$pull_request_number" --repo "$repository"; then
    die "Could not mark PR #${pull_request_number} ready for review. Run: gh pr ready ${pull_request_number}"
  fi

  printf 'Marked PR #%s ready for review.\n' "$pull_request_number"
  printf 'After required reviews and checks pass, merge with: gh pr merge %s --merge\n' "$pull_request_number"
}

main() {
  if [[ $# -eq 0 || "$1" == "-h" || "$1" == "--help" ]]; then
    usage
    return 0
  fi

  case "$1" in
    prepare)
      [[ $# -eq 1 ]] || die "The prepare command takes no arguments."
      prepare_promotion
      ;;
    publish)
      [[ $# -eq 2 ]] || die "Usage: bin/workflow/promote_dev_to_staging.sh publish <pull-request-number>"
      publish_promotion "$2"
      ;;
    *)
      usage >&2
      die "Unknown command: $1"
      ;;
  esac
}

main "$@"
