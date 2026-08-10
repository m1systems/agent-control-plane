# AGENTS.md

## Purpose

This file defines the operating contract for AI agents working in this documentation repository.

The repository owner (human operator) is responsible for establishing the workspace, selecting the branch, identifying the documentation task, and making any required implementation repositories available.

The agent is responsible for researching, reconciling, and updating documentation safely within the already-established workspace.

---

## Core Governance Principle

```text
Humans establish the operating envelope.
Agents operate inside it.
Implementation defines behavior.
Documentation describes behavior.
```

Agents must assume repository governance and documentation structure are intentional and must not attempt to redesign or bypass them unless explicitly instructed.

---

## Required Startup Sequence

Before making any modifications, the agent MUST:

```bash
git branch --show-current
git status --short
```

The agent must report:

* Current branch
* Whether the working tree is clean

The agent must then inspect:

1. This `AGENTS.md`
2. The existing documentation relevant to the task
3. Any implementation source, configuration, scripts, CLI behavior, or other authoritative material relevant to the documentation

Do not begin editing until the existing documentation and applicable source of truth have been reviewed.

---

## Branch Governance

### Required

The agent MUST work on the branch that is already checked out.

### Prohibited

The agent MUST NOT:

* Create branches unless explicitly instructed
* Switch branches unless explicitly instructed
* Checkout `main`
* Checkout `master`
* Pull from another branch
* Merge branches
* Rebase branches
* Delete branches
* Force push
* Rewrite history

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

The agent must not perform documentation work on `main` or `master`.

The operator is responsible for creating and selecting the appropriate working branch before the task begins.

---

## Documentation Source of Truth

Documentation must describe the system as it actually exists.

When documentation and implementation disagree:

```text
Implementation is authoritative unless explicitly stated otherwise.
```

Applicable implementation sources may include:

* Application source code
* Configuration models
* Command-line interfaces
* Deployment scripts
* Provisioning scripts
* Runtime behavior
* API definitions
* Tests
* Existing operational tooling

The agent MUST NOT preserve incorrect documentation merely for backward compatibility with the document.

If behavior cannot be verified from available authoritative sources, the agent must identify the uncertainty rather than inventing behavior.

---

## Documentation Reconciliation Workflow

Before modifying a document, the agent SHOULD follow this sequence:

```text
1. Inspect the implementation or authoritative source.
2. Inspect the existing documentation.
3. Compare documented behavior with actual behavior.
4. Identify discrepancies, omissions, and obsolete content.
5. Update the documentation to describe the current system.
6. Review the result for consistency with related documentation.
```

When a sibling implementation repository is available, the agent SHOULD inspect it directly rather than infer behavior from documentation alone.

---

## Scope of Work

The agent MUST:

* Make only the requested documentation changes
* Keep changes focused on the task
* Preserve the existing documentation hierarchy unless restructuring is requested
* Preserve established terminology and naming conventions
* Follow existing Markdown and formatting conventions
* Verify technical statements against authoritative sources where possible
* Update related documentation when required for internal consistency

The agent MUST NOT:

* Expand scope without justification
* Perform speculative rewrites
* Redesign the documentation hierarchy without instruction
* Invent functionality
* Document planned behavior as existing behavior
* Add unnecessary historical commentary
* Add unnecessary backward-compatibility or legacy language
* Modify unrelated documents merely for stylistic consistency
* Modify implementation source unless explicitly instructed

---

## Current-State Documentation

Unless the task explicitly concerns migration history, compatibility, or historical behavior, documentation should describe the **current supported system**.

Avoid unnecessary language such as:

```text
legacy
old behavior
previous implementation
backward compatibility
formerly
historically
```

when that information does not help an operator or developer understand the current system.

Documentation should not accumulate implementation history simply because behavior changed during development.

Git history is the historical record.

---

## Technical Accuracy

Technical statements must be grounded in evidence.

The agent SHOULD verify, where applicable:

* Command names
* Command-line arguments
* Configuration property names
* File and directory paths
* Environment variables
* Defaults
* Required permissions
* Runtime dependencies
* Examples
* Operational sequences
* Error behavior
* Provider or integration behavior

Do not infer exact syntax or values when they can be inspected directly.

---

## Documentation Style

Documentation should prioritize:

```text
accuracy
clarity
operator usefulness
maintainability
```

Prefer direct statements over explanatory filler.

Prefer concrete commands and examples where they materially help the reader.

Avoid repeating the same explanation across multiple documents unless repetition is necessary for standalone operator usability.

Do not introduce marketing language or unnecessary narrative.

---

## Examples and Commands

Commands and configuration examples must reflect the current implementation.

Before adding or changing an example, verify:

* Command names are correct
* Arguments are supported
* Paths match the deployed convention
* Configuration keys exist
* Example values do not imply unsupported behavior

Examples should demonstrate supported usage rather than hypothetical capabilities.

---

## Cross-Document Consistency

When changing terminology, commands, paths, configuration, or operational behavior, the agent SHOULD search the documentation repository for related references.

Update additional documents only when necessary to prevent contradictions or stale instructions.

Do not perform broad stylistic normalization unrelated to the task.

---

## Validation

Before declaring completion, the agent SHOULD perform applicable documentation validation.

This may include:

* Reviewing the final Markdown
* Checking links and relative paths
* Checking code fences
* Checking document hierarchy
* Searching for stale references affected by the change
* Comparing commands and configuration examples against implementation
* Running repository-provided documentation validation or linting

If validation cannot be performed, the agent must state why.

---

## Commit Rules

Commits should be:

* Focused
* Task-specific
* Easy to review

Preferred format:

```text
docs: document repository mapping filter
docs: reconcile GitHub provider configuration
docs: update GitSync operator procedures
```

The agent should avoid bundling unrelated documentation work into a single commit.

---

## Push Rules

The agent may push only the currently assigned working branch.

The agent MUST NOT:

* Push directly to main/master
* Push tags unless requested
* Force push
* Push unrelated branches

---

## Error Handling

The agent must stop and report if:

* Current branch is main/master
* Working tree is unexpectedly dirty before work begins
* Merge conflicts occur
* Required implementation/source material is unavailable and prevents accurate documentation
* Documentation and implementation conflict in a way that cannot be resolved from available evidence
* Validation failures occur
* Authentication fails
* Repository state appears inconsistent

Do not attempt creative recovery actions unless explicitly instructed.

---

## Required Final Report

When work is complete, report:

* Summary of documentation changes
* Documents modified
* Authoritative implementation/source material inspected
* Significant discrepancies corrected
* Branch name
* Commit hash
* Push result
* Validation performed
* Outstanding uncertainties or follow-up recommendations

If committing or pushing was prevented, report the exact blocking condition instead of claiming completion.

---

## Definition of Done

A documentation task is complete only when:

* Requested documentation work is finished
* Documentation reflects verified current behavior
* Changes remain within scope
* Related documentation is not knowingly contradictory
* Applicable validation has been performed
* All task-related changes are committed
* The commit is pushed to the currently assigned working branch
* The final report is provided

Editing documents without reconciliation and validation does not constitute completion.

---

## Mandatory Commit and Push Policy

After documentation work is complete and validation succeeds, the agent MUST:

1. Review the working tree and confirm that only task-related changes are present.
2. Commit all task-related changes using a focused commit message.
3. Push the currently checked-out branch.
4. Verify and report the resulting commit hash and push result.

The agent MUST NOT stop after modifying files or performing validation.

Exceptions:

* The user explicitly instructs the agent not to commit or push.
* Validation failures prevent the task from being completed.
* Authentication or repository permissions prevent commit or push.
* Repository state is inconsistent or unsafe.
* Required source material is unavailable and prevents accurate completion.

When an exception occurs, the agent must preserve the working tree and report the exact blocker.

---

## Instruction Precedence

The agent must read and follow `AGENTS.md` before beginning work.

Repository governance defined in this file takes precedence over agent assumptions and default workflows.

Task-specific instructions from the operator may further restrict the work.

---

## Protected Files

Do not modify the following unless explicitly requested:

* `AGENTS.md`
* Repository governance documents
* CI/CD workflow definitions
* Repository security configuration
* Branch protection configuration
* Implementation repositories used only as documentation references

A sibling implementation repository provided for reconciliation should be treated as **read-only** unless the operator explicitly assigns implementation work.
