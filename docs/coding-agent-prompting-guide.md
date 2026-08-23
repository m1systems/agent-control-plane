# Coding Agent Prompting Guide

## Purpose

This document defines the preferred prompting methodology for coding agents operating within the Agent Control Plane.

The goal is to minimize governance failures while allowing agents to focus on implementation work.

---

# Key Principle

Do not duplicate repository governance in every prompt.

Repository governance belongs in:

```
AGENTS.md
```

Task-specific requirements belong in the prompt.

---

# Recommended Prompt Structure

Every implementation prompt should begin with an activation block.

## Standard Activation Block

Before beginning:

1. Read `AGENTS.md`.
2. Follow `AGENTS.md` as the repository operating contract.
3. This is an implementation task.
4. The task is not complete after code changes and validation alone.
5. Unless prevented by a documented validation failure, authentication failure, or repository-state problem, you must:
   * commit all task-related changes;
   * push the currently checked-out branch; and
   * include the branch name and commit hash in the final report.
6. Do not leave successfully completed work only in the local working tree.

---

# Why the Activation Block Exists

In practice, agents do not always consistently discover or prioritize AGENTS.md.

The activation block is intentionally short.

It is not a replacement for AGENTS.md.

It is a pointer to AGENTS.md.

---

# Preferred Implementation Prompt

Before beginning:

1. Read AGENTS.md.
2. Follow AGENTS.md.
3. This is an implementation task.
4. AGENTS.md completion requirements apply.

Task:

```
<task details>
```

---

# Avoid This Pattern

Avoid repeating repository governance inside the task prompt.

Examples that belong in AGENTS.md:

- Branch creation
- Commit requirements
- Push requirements
- Validation requirements
- Final reporting requirements

---

# Prompt Categories

## Implementation Tasks

Use the activation block.

## Investigation Tasks

Before beginning:

1. Read AGENTS.md.
2. Follow AGENTS.md.

This is an investigation task.

```
Do not modify files.
Do not commit.
Do not push.
```

## Design Tasks

Before beginning:

1. Read AGENTS.md.
2. Follow AGENTS.md.

This is a design task.

Do not modify files unless explicitly required.

## Documentation Tasks

Before beginning:

1. Read AGENTS.md.
2. Follow AGENTS.md.

This is a documentation task.

---

# Human Responsibilities

The operator should establish the workspace before launching the agent.

Recommended workflow:

```
git checkout master
git pull
git checkout -b feature/my-task
```

Then launch the agent.

The prompt should not need to explain repository setup.

---

# Agent Responsibilities

The agent should:

- Read AGENTS.md
- Verify repository state
- Perform requested work
- Validate work
- Commit work
- Push work
- Provide final report

These behaviors belong in AGENTS.md rather than task prompts.

---

# Observed Behavior

Experience with coding agents suggests:

Agents are generally reliable at:

- Implementing features
- Fixing bugs
- Refactoring code
- Writing tests

Agents are less reliable at:

- Inferring governance
- Discovering procedural requirements
- Following unstated workflow expectations

The activation block exists to improve governance compliance without bloating prompts.

---

# Summary

Keep governance in AGENTS.md.

Keep task requirements in prompts.

Use a short activation block to ensure governance is loaded.
