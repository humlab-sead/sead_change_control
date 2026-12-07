SHELL := /bin/bash

RED=\033[0;31m
NO_COLOR=\033[0m

dbhost := $(shell dnsdomainname -A)
dbuser :=
starting_point := ./starting_point/sead_master_9_public.sql.gz
target_release := @2020.03

known_release_tags=$(shell grep --no-filename -E "^@" */sqitch.plan | cut --delimiter=' ' --fields=1 | sort | uniq)

default_projects := $(shell grep -v '^\#' projects.txt | grep -v '^[[:space:]]*$$')

ifeq ($(projects),)
projects := $(default_projects)
endif

ifeq ($(target_databases),)
target_databases := staging production
endif

ifeq ($(target_databases),ALL)
target_databases := staging production
endif

# Targets that only read repository files do not need the database password.
password_free_goals := help claude-rules check-claude-rules
ifneq ($(filter-out $(password_free_goals),$(or $(MAKECMDGOALS),help)),)
include .env
export SQITCH_PASSWORD

ifndef SQITCH_PASSWORD
$(error SQITCH_PASSWORD is not set)
endif
endif

apa:
	@echo $(dbhost)
	@echo $(dbuser)

.PHONY: help
help:
	@echo "SEAD Change Control recepis:"
	@echo
	@echo "  make create-staging-from-scratch        Create staging from starting point (sead_master_9)"
	@echo
	@echo "  make deploy-staging-to-production       $(RED)DANGER ZONE$(NO_COLOR) Deploy staging to production"
	@echo
	@echo "  make status                             Show deploy status for production database and all sqitch projects"
	@echo "    make status target_databases=ALL      Show deploy status for all databases"
	@echo "    make status target_databases=staging  Show deploy status for database staging"
	@echo "    make status projects=general    		 Show deploy status for project general"
	@echo
	@echo "  make claude-rules                       Regenerate .claude/rules from .github/instructions"
	@echo "  make check-claude-rules                 Fail if .claude/rules is out of date"
	@echo
	@echo "  make show-config                        Show sqitch config"
	@echo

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
	@for target_database in $(target_databases); do \
		echo "#######################################################################" ; \
		echo "# Changes not deployed in \"$$target_database\":" ; \
		echo "#######################################################################" ; \
		for project in $(projects); do \
			echo "\"$$target_database\"  $$project: " ; \
			sqitch status --target $$target_database -C $$project \
			| grep -v "^#" \
			; \
			echo ; \
		done \
	done

# | grep -v '^[[:space:]]*$$' \
# | grep -v "^Undeployed change" \
# | grep -v "^No changes deployed" \
# | grep -v "^Nothing to deploy"; 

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
	psql -h $(dbhost) -d sead_staging -U $(dbuser


TARGET_STAGING_DATABASE=sead_staging_incremental_deploy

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

target_release := @2022.12

target_prefix="sead_staging_test"

clearinghouse-initial-data-snapshot:
	pg_dump -h $(dbhost) -U $(dbuser -d sead_production_202002 --schema=clearing_house --data-only --blobs --format=p --encoding=UTF8 -f 2020190115_DML_CLEARINGHOUSE_DATA.sql

staging_databases: staging_databases_prepare staging_databases_create staging_databases_cleanup
	@echo "Done!"

staging_databases_prepare:
	@gunzip -f -k bugs/deploy/20191221_DML_SUBMISSION_BUGS_20190303_COMMIT/*.gz

staging_databases_cleanup:
	@rm -f bugs/deploy/20191221_DML_SUBMISSION_BUGS_20190303_COMMIT/*.sql

staging_databases_create:
	@source_type=dump; \
	 source_db_name=$(starting_point); \
	 for current_tag in $(known_release_tags); do \
		target_db_name="$(target_prefix)_`echo $$current_tag | sed 's/\.//g' | sed 's/\@//g'`"; \
		./bin/deploy-staging --create-database --on-conflict drop \
				--source-type $$source_type --source $$source_db_name \
					--target-db-name $$target_db_name --deploy-to-tag $$current_tag; \
		source_db_name="$$target_db_name"; \
		source_type="db";\
	 	if [ "$$current_tag" == "$(target_release)" ]; then \
			break; \
		fi; \
	done


deploy-log:
	@sqitch log \
		--event deploy \
		--target staging-test \
		--format oneline \
		--abbrev 6 \



sqitch-verify-all-revisions:
	@for project in $(projects); do \
		sqitch verify --target db:pg://$(dbuser@$(dbhost)/sead_production_201912 --plan-file $$project/sqitch.plan ; \
	done

semantic-release-local-tools:
	@npm install semantic-release @semantic-release/commit-analyzer @semantic-release/release-notes-generator \
		@semantic-release/github conventional-changelog-conventionalcommits \
			@semantic-release/changelog @semantic-release/git

semantic-release-dryrun:
	@npx semantic-release --dry-run

semantic-release:
	@npx conventional-changelog-cli -p conventionalcommits -i CHANGELOG.md -s -r 0
	