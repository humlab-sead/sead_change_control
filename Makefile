SHELL := /bin/bash

RED=\033[0;31m
NO_COLOR=\033[0m

host := $(firstword $(shell dnsdomainname -A))

default_projects := $(shell grep -v '^\#' projects.txt | grep -v '^[[:space:]]*$$')

ifeq ($(projects),)
projects := $(default_projects)
endif

# Only these recipes connect to a database, so only they need the connection arguments.
database_recipes := status deploy-log sqitch-verify-all-revisions psql-staging clearinghouse-initial-data-snapshot
ifneq ($(filter $(database_recipes),$(MAKECMDGOALS)),)
ifeq ($(port),)
$(error use: make port=<port>)
endif
ifeq ($(database),)
$(error use: make database=<database>)
endif
ifeq ($(user),)
$(error use: make user=<user>)
endif
endif

.PHONY: help
help:
	@echo "SEAD Change Control recipes:"
	@echo
	@echo "Usage: make <recipe> [port=<port> database=<database> user=<user>] [host=<host>] [projects=\"<project> ...\"]"
	@echo
	@echo "  host      defaults to the full domain name of the machine you run make on"
	@echo "  projects  defaults to every project in projects.txt"
	@echo "  The password comes from ~/.pgpass."
	@echo "  port, database and user are required by the Database recipes only."
	@echo
	@echo "Database:"
	@echo "  status                               Show deploy status per project"
	@echo "  deploy-log                           Show the Sqitch deploy log"
	@echo "  sqitch-verify-all-revisions          Run sqitch verify for each project"
	@echo "  psql-staging                         Open psql on <database>"
	@echo "  clearinghouse-initial-data-snapshot  Dump the clearing_house data to a SQL file"
	@echo
	@echo "Repository and GitHub:"
	@echo "  claude-rules                         Regenerate .claude/rules from .github/instructions"
	@echo "  check-claude-rules                   Fail if .claude/rules is out of date"
	@echo "  tag-all tag=<tag> description=<text> Print the sqitch tag commands for each project (does not run them)"
	@echo "  show-config                          Show the Sqitch config"
	@echo "  repos / issues / all-issues          List humlab-sead repositories or issues"
	@echo
	@echo "Documentation and release:"
	@echo "  documentation                        Sync comments and publish schema docs (fixed: port 5433, sead_staging)"
	@echo "  tbls-docs                            Show how to install tbls"
	@echo "  semantic-release-local-tools         Install the release tools"
	@echo "  semantic-release-dryrun              Try a release without publishing"
	@echo "  semantic-release                     Update CHANGELOG.md"
	@echo
	@echo "Example:"
	@echo "  make status port=9033 database=sead_staging user=humlab_admin projects=general"

.PHONY: claude-rules check-claude-rules
# Generates .claude/rules/ from .github/instructions/ (applyTo becomes paths). Edit the sources, never the generated files.
claude-rules:
	@python3 bin/dev/sync_claude_rules.py

check-claude-rules:
	@python3 bin/dev/sync_claude_rules.py --check

documentation:
	@bin/create-docs/sync-comments --delimiter \; --port 5433 --database sead_staging resources/tables_and_columns.csv  \
	 && bin/create-docs/generate-docs --deploy-to-github-pages sead_staging public

tbls-docs:
	@echo "requires tbls to be installed or run in docker"
	@echo "1. install go by downloading and extracting tarball from https://go.dev/dl/ and extract to ~/bin"
	@echo "2. add to your .bashrc or .bash_profile and reload shell:"
	@echo "      export GOROOT=\$$HOME/bin/go"
	@echo "      export GOBIN=\$$GOROOT/bin"
	@echo "      export PATH=\$$GOROOT/bin:\$$PATH"
	@echo "3. run: go install github.com/k1LoW/tbls"

.PHONY: tag-all
tag-all: are-you-really-sure
	@if [[ "$(tag)" == "" || "$(description)" == "" ]] ; then \
		echo "usage: make tag-all tag=tag description=\"description\"" ; \
		exit 64 ; \
	fi
	@for project in $(projects); do \
		echo sqitch tag --tag \"$(tag)\" --plan-file $${project}/sqitch.plan --note \"$(description)\" ; \
	 done

.PHONY: status
.ONESHELL: status
status:
	echo "#######################################################################" ; \
	echo "# Changes not deployed in \"$$database\":" ; \
	echo "#######################################################################" ; \
	for project in $(projects); do \
		echo "\"$$database\"  $$project: " ; \
		sqitch status --target "db:pg://$(user)@$(host):$(port)/$(database)" -C $$project \
		| grep -v "^#" \
		; \
		echo ; \
	done \

show-config:
	@sqitch config -l

.PHONY: are-you-sure
are-you-sure:
	@echo -n "Are you sure? [yes/N] " && read yes_no && [ $${yes_no:-N} = yes ]

.PHONY: are-you-really-sure
are-you-really-sure: are-you-sure
	@echo -n "Are you $(RED)really$(NO_COLOR) sure? [yes/N] " && read yes_no && [ $${yes_no:-N} = yes ]

.ONESHELL: clean-repository-guard
clean-repository-guard:
	@status="$$(git status --porcelain)"
	@if [[ "$$status" != "" ]]; then
		echo "error: changes exists, please commit or stash them: "
		echo "$$status"
		exit 65
	fi

psql-staging:
	psql -h $(host) -d $(database) -U $(user) -p $(port)


repos:
	@sead_repositories="$(shell gh repo list humlab-sead --json "name" --jq '["name"],(.[] | [.name]) | @tsv')" \
		&& echo $$sead_repositories

issues:
	@gh issue list --state all --limit 999 \
		--repo humlab-sead/sead_change_control \
		--json number,title,state,author,assignees,projectCards,body,comments,labels,body \
		--jq '["number","title","state","author","assignees","project","body"], (.[] | [.number,.title,.state,.author.login,(.projectCards | map(.project) | map(.name) | join(",")),(.labels | map(.name) | join(",")),.body]) | @tsv'

all-issues:
	@sead_repositories="$(shell gh repo list humlab-sead --json "name" --jq '(.[] | [.name]) | @tsv')" \
	 && filename=issue_list_$(shell date "+%Y%m%d").csv \
	 && echo $$'repo\tnumber\ttitle\tstate\tauthor\tassignees\tproject\tbody' > $$filename \
	 && for repo in $$sead_repositories ; do \
	 	gh issue list --state all --limit 9999 \
		--repo humlab-sead/$$repo \
		--json number,title,state,author,assignees,projectCards,body,comments,labels,body \
		--jq '(.[] | ["'$$repo'", .number,.title,.state,.author.login,(.projectCards | map(.project) | map(.name) | join(",")),(.labels | map(.name) | join(",")),.body]) | @tsv' >> $$filename; \
	done


clearinghouse-initial-data-snapshot:
	pg_dump -h $(host) -U $(user) -p $(port) -d $(database) --schema=clearing_house --data-only --blobs --format=p --encoding=UTF8 -f 2020190115_DML_CLEARINGHOUSE_DATA.sql


deploy-log:
	@sqitch log \
		--event deploy \
		--target "db:pg://$(user)@$(host):$(port)/$(database)" \
		--format oneline \
		--abbrev 6 \


sqitch-verify-all-revisions:
	@failed="" ; \
	for project in $(projects); do \
		sqitch -C $$project verify --target "db:pg://$(user)@$(host):$(port)/$(database)" || failed="$$failed $$project" ; \
	done ; \
	if [[ -n "$$failed" ]]; then echo "verify failed for:$$failed" >&2 ; exit 1 ; fi

semantic-release-local-tools:
	@npm install semantic-release @semantic-release/commit-analyzer @semantic-release/release-notes-generator \
		@semantic-release/github conventional-changelog-conventionalcommits \
			@semantic-release/changelog @semantic-release/git

semantic-release-dryrun:
	@npx semantic-release --dry-run

semantic-release:
	@npx conventional-changelog-cli -p conventionalcommits -i CHANGELOG.md -s -r 0
	