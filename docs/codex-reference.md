# Codex Launch and Resume Reference

This document summarizes the command-line options and workflow used to run Codex with full write access to Git repositories, along with instructions for resuming previous sessions.

## Start a New Session

```bash
cd ~/agent-workspace/m1systems/codex/repos/archivist
codex --profile agent --sandbox danger-full-access --cd .
```

## Why `danger-full-access` Is Required

Codex may otherwise report:

```text
fatal: Unable to create '.git/index.lock': Read-only file system
```

The default `workspace-write` sandbox blocks writes inside the `.git` directory. `danger-full-access` allows Git operations such as:

- git checkout
- git pull
- git checkout -b
- git commit

## Resume the Most Recent Session

```bash
cd ~/agent-workspace/m1systems/codex/repos/archivist
codex resume --last
```

## Resume from a Session Picker

```bash
cd ~/agent-workspace/m1systems/codex/repos/archivist
codex resume
```

## Optional: Resume with Profile

```bash
codex --profile agent resume --last
```

Usually this is not necessary because Codex restores the prior session configuration automatically.

## Verify Repository Write Access

```bash
whoami
pwd
git status --short --branch
touch write-test && rm write-test
touch .git/write-test && rm .git/write-test
```

## Codex Configuration File

Location:

```text
~/.codex/config.toml
```

Typical profile:

```toml
[profiles.agent]
approval_policy = "on-request"
sandbox_mode = "workspace-write"
```

The command-line `--sandbox danger-full-access` overrides the profile setting for that session.

## Check Available Sandbox Modes

```bash
codex --help | grep -i sandbox -A5 -B5
```

Common modes:

- read-only
- workspace-write
- danger-full-access

## Recommended Daily Workflow

### Start New Work

```bash
cd ~/agent-workspace/m1systems/codex/repos/archivist
codex --profile agent --sandbox danger-full-access --cd .
```

### Resume Yesterday's Work

```bash
cd ~/agent-workspace/m1systems/codex/repos/archivist
codex resume --last
```

### Choose a Prior Session

```bash
cd ~/agent-workspace/m1systems/codex/repos/archivist
codex resume
```

## Update Codex

From the system operator account:

```bash
sudo npm install -g @openai/codex
codex --version
```
