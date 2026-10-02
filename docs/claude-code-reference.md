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

## Metered API Authentication

ACP Claude launchers require a per-Linux-user Anthropic Console API key. Create
it in the Agent Control Plane workspace in the RES Console organization, then
run at a **Linux shell prompt**, as the agent user (not ops/root):

```bash
acp-claude-api-login
```

The key prompt does not echo input or place the key in shell history. It stores
`~/.claude/acp-api-key` with mode 600 in a user-owned mode-700 directory. A
supported `apiKeyHelper` reads it; the secret is never placed in settings JSON
or command-line arguments. The command merges the helper and `forceLoginMethod`
into existing user settings, preserving model, permissions and hooks. It removes
old credential/provider entries from the user settings' `env` block. Existing
session history and OAuth cache are preserved; ACP launchers select the helper.

The ACP wrappers check the key locally before launching, pin the helper for the
session, clear inherited credential/provider overrides, and set direct Anthropic
routing. Missing keys stop execution rather than allowing subscription fallback.
They reserve `--settings` and `--setting-sources`; use other Claude arguments
normally. Managed machine policy still takes precedence: resolve any conflicting
policy with the administrator. Do not configure gateway authentication or
provider overrides for these ACP sessions.

After deployment, existing users only need the login command above; no workspace
reprovisioning is required. Start a new process after changing authentication:

```bash
cd ~/agent-workspace/<ORG>/claude/repos/<REPO>
acp-claude-interactive
```

Inside Claude Code, use `/status` to confirm API authentication before beginning
an implementation pass. A short prompt such as `Reply with exactly OK` is an
optional live test and incurs API usage. `acp-verify` only checks local key format,
ownership/modes and helper configuration; it does not prove key validity,
remaining credits or rate limits, and makes no paid model request.

Rotate the key by running `acp-claude-api-login` again. Keep the key file in the
private secrets/state backup; it is not part of this repository or runtime sync.
Direct `claude` reads the user helper but can be overridden by environment or
project settings; prefer ACP wrappers for controlled billing and repo guardrails.
This change affects Claude Code only, not OpenClaw's Bedrock configuration.

Deployment from the operator account after bringing this branch into the source:

```bash
cd /opt/res-ai-control-plane
sudo acp-sync
```

The first sync may report Claude authentication failures until existing Claude
users run `acp-claude-api-login`. Commands are installed before verification.
Then run `sudo acp-verify` from the operator account.

Official authentication reference:
https://code.claude.com/docs/en/authentication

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
acp-claude-interactive --continue
```

Resume from the session picker:

```bash
acp-claude-interactive --resume
```

Resume a specific session:

```bash
acp-claude-interactive --resume <session-name>
```

Resume from inside Claude Code:

```text
/resume
```

---

# Session Naming

Create a named session:

```bash
acp-claude-interactive --name auth-refactor
```

Short form:

```bash
acp-claude-interactive -n auth-refactor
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

acp-claude-interactive --continue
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
  acp-claude-interactive --continue
```

Both ACP launchers enforce repository guardrails before allowing agent execution.

