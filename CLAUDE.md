# SEAD Change Control – Claude Code Guide

@AGENTS.md

## Instruction files Claude Code does not load by itself

Scoped rules in `.claude/rules/` are generated from `.github/instructions/` and load when you read a matching file. Eight instruction files have no `applyTo` setting, so no rule is generated for them. Read the one that matches the task:

- [.github/instructions/github-workflow.instructions.md](.github/instructions/github-workflow.instructions.md): before creating an issue or preparing a commit.
- [.github/instructions/writing-style.instructions.md](.github/instructions/writing-style.instructions.md): before writing docs, PR text, issues or commit messages.
- [.github/instructions/phase-plan.instructions.md](.github/instructions/phase-plan.instructions.md): before creating or updating a phase plan.
- [.github/instructions/diagrams.instructions.md](.github/instructions/diagrams.instructions.md): before creating or editing a Mermaid diagram.
- [.github/instructions/features/change-request-workflow.instructions.md](.github/instructions/features/change-request-workflow.instructions.md): before creating a change request.
- [.github/instructions/features/deployment-release.instructions.md](.github/instructions/features/deployment-release.instructions.md): before a staging deploy or release tag.
- [.github/instructions/features/clearinghouse-submission.instructions.md](.github/instructions/features/clearinghouse-submission.instructions.md): before using `bin/commit-submission`.
- [.github/instructions/features/database-access-and-credentials.instructions.md](.github/instructions/features/database-access-and-credentials.instructions.md): before using `psql`, `.pgpass` or SQL variables.

## Skills

Use the `sead_change_control:` variant of a skill when it exists, for example `sead_change_control:implement-phase-task-plan`. The unscoped name can resolve to a copy from another repository, with different instruction paths.

## Generated rules and skills

- Edit `.github/instructions/`, never `.claude/rules/`. Then run `make claude-rules`. CI fails when the two differ (`make check-claude-rules`).
- `.claude/skills` is a symlink to `.agents/skills`. Edit skills in `.agents/skills/`.
