# Claude Code Reference

This document summarizes the standard workflow for running Claude Code within the Agent Control Plane.

## Overview

Claude Code is installed system-wide and executes under the current Linux user identity.

Expected installation:

```text
/usr/bin/claude
```

User configuration is stored in:

```text
~/.claude/
```

The Agent Control Plane provides wrapper commands that enforce repository governance and safety checks before launching Claude Code.

---

# ACP Claude Launchers

## acp-claude-interactive

Launch Claude Code using normal interactive permissions while enforcing Agent Control Plane guardrails.

```bash
acp-claude-interactive
```

Guardrails:

* Must be inside a Git repository
* Must not be on `main`
* Must not be on `master`
* Must not be in detached HEAD state
* Warns when `AGENTS.md` is missing

Behavior:

* Uses the user's configured Claude settings
* Permission prompts occur normally
* Standard interactive workflow

Recommended for:

* Daily supervised agent work
* Architecture and design discussions
* Code reviews
* Investigative and troubleshooting work

---

## acp-claude-auto

Launch Claude Code in unattended mode.

```bash
acp-claude-auto
```

Guardrails:

* Must be inside a Git repository
* Must not be on `main`
* Must not be on `master`
* Must not be in detached HEAD state
* Warns when `AGENTS.md` is missing

Behavior:

* Permission checks bypassed
* Intended for externally governed Agent Control Plane environments

Equivalent Claude Code options:

```bash
claude --dangerously-skip-permissions
```

Recommended for:

* Long-running implementation tasks
* Bulk code changes
* Refactoring work
* Tasks where the operator intends to step away from the terminal

---

## Direct Claude Launch

Direct execution remains available:

```bash
claude
```

Direct execution bypasses Agent Control Plane guardrails and should generally be reserved for troubleshooting or advanced usage.

---

# Standard Workflow

## Navigate to a Repository

```bash
cd ~/agent-workspace/<ORG>/claude/repos/<REPO>
```

Verify repository status:

```bash
git status
```

---

## Start Interactive Work

```bash
acp-claude-interactive
```

---

## Start Unattended Work

```bash
acp-claude-auto
```

---

# Resume Previous Session

Resume the most recent session:

```bash
claude --continue
```

Resume from the session picker:

```bash
claude --resume
```

Resume a specific session:

```bash
claude --resume <session-name>
```

Resume from inside Claude Code:

```text
/resume
```

---

# Session Naming

Create a named session:

```bash
claude --name auth-refactor
```

Short form:

```bash
claude -n auth-refactor
```

Rename from inside a session:

```text
/rename auth-refactor
```

---

# Permission Modes

Available permission modes:

```bash
claude --help
```

Examples include:

```text
default
acceptEdits
auto
dontAsk
bypassPermissions
plan
```

For unattended operation, the Agent Control Plane wrapper uses:

```bash
claude --dangerously-skip-permissions
```

through `acp-claude-auto`.

---

# Repository Verification

Useful diagnostics:

```bash
whoami
pwd
git status --short --branch
```

Verify workspace write access:

```bash
touch write-test
rm write-test
```

---

# Configuration

Configuration directory:

```text
~/.claude/
```

Typical configuration file:

```text
~/.claude/settings.json
```

Claude Code also supports additional settings and command-line overrides.

---

# Update Claude Code

Verify version:

```bash
claude --version
```

Update from the operator account:

```bash
sudo npm update -g @anthropic-ai/claude-code
```

Verify installation:

```bash
which claude
claude --version
```

Expected:

```text
/usr/bin/claude
```

---

# Recommended Daily Workflow

## Start New Interactive Work

```bash
cd ~/agent-workspace/<ORG>/claude/repos/<REPO>

acp-claude-interactive
```

## Start New Unattended Work

```bash
cd ~/agent-workspace/<ORG>/claude/repos/<REPO>

acp-claude-auto
```

## Resume Previous Work

```bash
cd ~/agent-workspace/<ORG>/claude/repos/<REPO>

claude --continue
```

## Review Repository State

```bash
git status
git log --oneline -10
```

---

# Summary

The preferred Agent Control Plane workflow is:

```text
Interactive work:
  acp-claude-interactive

Unattended work:
  acp-claude-auto

Resume work:
  claude --continue
```

Both ACP launchers enforce repository guardrails before allowing agent execution.
