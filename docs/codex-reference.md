# Codex Reference

This document summarizes the standard workflow for running Codex within the Agent Control Plane.

## Overview

Codex is installed system-wide and executes under the current Linux user identity.

Expected installation:

```text
/usr/bin/codex
```

User configuration is stored in:

```text
~/.codex/config.toml
```

Typical configuration:

```toml
approval_policy = "on-request"
sandbox_mode = "workspace-write"

[sandbox_workspace_write]
network_access = true
```

The Agent Control Plane provides wrapper commands that enforce repository governance and safety checks before launching Codex.

---

# ACP Codex Launchers

## acp-codex-interactive

Launch Codex using the user's configured settings while enforcing Agent Control Plane guardrails.

```bash
acp-codex-interactive
```

Guardrails:

* Must be inside a Git repository
* Must not be on `main`
* Must not be on `master`
* Must not be in detached HEAD state
* Warns when `AGENTS.md` is missing

Behavior:

* Uses settings from `~/.codex/config.toml`
* Interactive approval requests occur normally
* Sandbox mode determined by configuration

Recommended for:

* Daily supervised agent work
* Interactive development sessions
* Architecture and design discussions
* Code reviews and investigation work

---

## acp-codex-auto

Launch Codex in unattended mode.

```bash
acp-codex-auto
```

Guardrails:

* Must be inside a Git repository
* Must not be on `main`
* Must not be on `master`
* Must not be in detached HEAD state
* Warns when `AGENTS.md` is missing

Behavior:

* Approval policy forced to `never`
* Sandbox mode forced to `workspace-write`

Equivalent Codex options:

```bash
codex \
  --ask-for-approval never \
  --sandbox workspace-write
```

Recommended for:

* Long-running implementation tasks
* Refactoring work
* Bulk code changes
* Tasks where the operator intends to step away from the terminal

---

## Direct Codex Launch

Direct execution remains available:

```bash
codex
```

Direct execution bypasses Agent Control Plane guardrails and should generally be reserved for troubleshooting or advanced usage.

---

# Standard Workflow

## Navigate to a Repository

```bash
cd ~/agent-workspace/<ORG>/codex/repos/<REPO>
```

Verify repository status:

```bash
git status
```

---

## Start Interactive Work

```bash
acp-codex-interactive
```

---

## Start Unattended Work

```bash
acp-codex-auto
```

---

## Resume Previous Session

Resume the most recent session:

```bash
codex resume --last
```

Resume from the session picker:

```bash
codex resume
```

Codex restores the previous conversation context and workspace state.

---

# Working Directory Control

Launch Codex against a specific directory:

```bash
codex --cd /path/to/repository
```

Example:

```bash
codex --cd ~/agent-workspace/rengr/codex/repos/registration-provider-service
```

---

# Sandbox Modes

Available sandbox modes can be viewed with:

```bash
codex --help
```

Common modes:

```text
read-only
workspace-write
danger-full-access
```

The Agent Control Plane standard uses:

```text
workspace-write
```

for both interactive and unattended operation.

---

# Approval Modes

Available approval policies:

```text
untrusted
on-request
never
```

Examples:

Interactive:

```bash
codex --ask-for-approval on-request
```

Unattended:

```bash
codex --ask-for-approval never
```

The Agent Control Plane wrapper automatically selects unattended mode when using:

```bash
acp-codex-auto
```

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

Configuration file:

```text
~/.codex/config.toml
```

Example:

```toml
approval_policy = "on-request"
sandbox_mode = "workspace-write"

[sandbox_workspace_write]
network_access = true
```

The Agent Control Plane does not require Codex profiles.

Profile-specific configuration files such as:

```text
~/.codex/agent.config.toml
```

are not required by the current standard.

---

# Update Codex

Verify version:

```bash
codex --version
```

Update from the operator account:

```bash
sudo npm update -g @openai/codex
```

Verify installation:

```bash
which codex
codex --version
```

Expected:

```text
/usr/bin/codex
```

---

# Recommended Daily Workflow

## Start New Interactive Work

```bash
cd ~/agent-workspace/<ORG>/codex/repos/<REPO>

acp-codex-interactive
```

## Start New Unattended Work

```bash
cd ~/agent-workspace/<ORG>/codex/repos/<REPO>

acp-codex-auto
```

## Resume Previous Work

```bash
cd ~/agent-workspace/<ORG>/codex/repos/<REPO>

codex resume --last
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
  acp-codex-interactive

Unattended work:
  acp-codex-auto

Resume work:
  codex resume --last
```

Both ACP launchers enforce repository guardrails before allowing agent execution.
