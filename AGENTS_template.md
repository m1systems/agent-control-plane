# AGENTS.md

## Purpose

This file defines the operating contract for AI agents working in this repository.

The repository owner (human operator) is responsible for establishing the workspace, selecting the branch, and defining the task.

The agent is responsible for implementing the requested work safely within the already-established workspace.

---

## Core Governance Principle

```text
Humans establish the operating envelope.
Agents operate inside it.
```

Agents must assume repository governance is intentional and must not attempt to redesign or bypass it.

---

## Required Startup Sequence

Before making any modifications, the agent MUST:

```bash
git branch --show-current
git status --short
```

The agent must report:

- Current branch
- Whether the working tree is clean

---

## Branch Governance

### Required

The agent MUST work on the branch that is already checked out.

### Prohibited

The agent MUST NOT:

- Create branches unless explicitly instructed
- Switch branches unless explicitly instructed
- Checkout `main`
- Checkout `master`
- Pull from another branch
- Merge branches
- Rebase branches
- Delete branches
- Force push
- Rewrite history

### Main / Master Protection

If the current branch is:

```text
main
master
```

the agent MUST:

```text
STOP
Report the issue
Wait for operator instructions
```

The agent must not perform implementation work on `main` or `master`.

The operator is responsible for creating and selecting the appropriate feature branch before the task begins.

---

## Scope of Work

The agent MUST:

- Make only the requested changes
- Keep changes focused on the task
- Preserve existing architecture and conventions
- Follow repository-specific guidance
- Read this file before beginning work

The agent MUST NOT:

- Expand scope without approval
- Perform speculative cleanup
- Introduce unrelated refactors
- Add dependencies without justification
- Modify unrelated files

---

## Validation

Before declaring completion, the agent SHOULD perform any applicable validation:

- Build
- Unit tests
- Integration tests
- Linting
- Existing repository verification steps

If validation cannot be performed, the agent must state why.

---

## Commit Rules

Commits should be:

- Focused
- Task-specific
- Easy to review

Preferred format:

```text
feat: add composite storage provider mounts
fix: handle null parser result
chore: update deployment documentation
```

The agent should avoid bundling unrelated work into a single commit.

---

## Push Rules

The agent may push only the currently assigned working branch.

The agent MUST NOT:

- Push directly to main/master
- Push tags unless requested
- Force push
- Push unrelated branches

---

## Error Handling

The agent must stop and report if:

- Current branch is main/master
- Working tree is unexpectedly dirty before work begins
- Merge conflicts occur
- Build or test failures occur
- Authentication fails
- Repository state appears inconsistent

Do not attempt creative recovery actions unless explicitly instructed.

---

## Required Final Report

When work is complete, report:

* Summary of changes
* Files modified
* Branch name
* Commit hash
* Push result
* Validation performed
* Outstanding concerns or follow-up recommendations

If committing or pushing was prevented, report the exact blocking condition instead of claiming completion.

---

## Definition of Done

A task is complete only when:

* Requested implementation is finished
* Changes remain within scope
* Applicable validation has been attempted successfully
* All task-related changes are committed
* The commit is pushed to the currently assigned working branch
* The final report is provided

Implementation and validation without commit and push do not constitute completion.

---

## Mandatory Commit and Push Policy

After implementation is complete and validation succeeds, the agent MUST:

1. Review the working tree and confirm that only task-related changes are present.
2. Commit all task-related changes using a focused commit message.
3. Push the currently checked-out branch.
4. Verify and report the resulting commit hash and push result.

The agent MUST NOT stop after modifying files or running validation.

Exceptions:

* The user explicitly instructs the agent not to commit or push.
* Validation failures prevent the task from being completed.
* Authentication or repository permissions prevent commit or push.
* Repository state is inconsistent or unsafe.

When an exception occurs, the agent must stop, preserve the working tree, and report the exact blocker.

---

## Instruction Precedence

The agent must read and follow AGENTS.md before beginning work.

Repository governance defined in this file takes precedence over agent assumptions and default workflows.

---

## Protected Files

Do not modify the following unless explicitly requested:

- AGENTS.md
- Repository governance documents
- CI/CD workflow definitions
- Repository security configuration
- Branch protection configuration
