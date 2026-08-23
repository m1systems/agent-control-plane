# VS Code Remote-SSH Setup for AI Agents (Codex & Claude Code)

## Overview

This document describes how to configure Visual Studio Code Remote-SSH to connect to a Linux Agent control plane server and run coding agents such as Codex and Claude Code directly on the remote system.

The goal is to use the workstation only as a development interface while all agent execution, Git operations, authentication, and repository access occur on the Linux server.

---

# Architecture

```text
Workstation
┌─────────────────────┐
│ VS Code             │
│ Remote-SSH          │
└──────────┬──────────┘
           │ SSH
           ▼

Agent Control Plane Server
┌─────────────────────────────┐
│ Linux User                  │
│   ~/.ssh                    │
│   ~/.codex                  │
│   ~/.claude                 │
│   agent-workspace/          │
│                             │
│ Codex CLI                   │
│ Claude Code CLI             │
│ Git                         │
│ SSH Keys                    │
└─────────────────────────────┘
```

The workstation never needs direct repository credentials.

All repository access occurs from the Linux server.

---

# Prerequisites

The remote Linux system should already have:

* SSH access enabled
* Git installed
* Agents installed
* Bitbucket SSH keys configured
* Agent workspace created

Example workspace:

```text
/home/<USER>/agent-workspace/
```

The server should follow the Agent Control Plane runtime standard:

```text
/usr/bin/node
/usr/bin/npm
/usr/bin/codex
/usr/bin/claude
```

Avoid per-user Node installations or nvm-based environments.

---

# Install VS Code

Download and install Visual Studio Code on your workstation.

Verify VS Code launches successfully.

---

# Install Remote-SSH Extension

Open Extensions:

```text
Ctrl+Shift+X
```

Search for:

```text
Remote - SSH
```

Install the extension published by Microsoft.

---

# Configure Local SSH Access

Create or edit:

```text
~/.ssh/config
```

Windows:

```text
C:\Users\<USER>\.ssh\config
```

Example:

```sshconfig
Host agents
    HostName agents.reality.lan
    User <USER>
```

If using a specific private key:

```sshconfig
Host agents
    HostName agents.reality.lan
    User <USER>
    IdentityFile ~/.ssh/id_ed25519
```

Verify connectivity:

```bash
ssh agents
```

You should receive a Linux shell prompt.

---

# Connect VS Code to the Server

Open Command Palette:

```text
F1
```

Select:

```text
Remote-SSH: Connect to Host
```

Choose:

```text
agents
```

VS Code will:

1. Establish SSH connection
2. Install VS Code Server components
3. Open a remote workspace

The first connection may take several minutes.

---

# Open the Agent Workspace

After connecting:

```text
File → Open Folder
```

Open:

```text
/home/<USER>/agent-workspace
```

or a specific repository:

```text
/home/<USER>/agent-workspace/<ORG>/claude/repos/<REPO>
```

or:

```text
/home/<USER>/agent-workspace/<ORG>/codex/repos/<REPO>
```

---

# Verify Agent Environment

Open a VS Code terminal:

```text
Terminal → New Terminal
```

Verify:

```bash
whoami

which node
which npm

which codex
which claude

git --version
```

Expected:

```text
/usr/bin/node
/usr/bin/npm
/usr/bin/codex
/usr/bin/claude
```

---

# Verify Git Access

Test repository authentication:

```bash
ssh -T git@bitbucket_<ORG>_<AGENT>
```

Successful authentication confirms that Bitbucket access is functioning correctly.

---

# Clone Repositories

Example:

```bash
cd ~/agent-workspace/<ORG>/<AGENT>/repos

git clone git@bitbucket_<ORG>_<AGENT>:<ORG>/<REPO>.git
```

This SSH alias pattern matches the Agent Control Plane repository access model.

---

# Benefits of Remote-SSH

## Centralized Runtime

All developers and agents use the same runtime:

```text
/usr/bin/node
/usr/bin/npm
/usr/bin/codex
/usr/bin/claude
```

---

## Consistent Authentication

Repository credentials remain on the server:

```text
~/.ssh
```

No Bitbucket keys are required on developer workstations.

---

## Simplified Operations

Workstations become thin clients.

The Agent Control Plane server becomes the single source of truth for:

* repositories
* agent configuration
* authentication
* runtime management
* automation

---

# Troubleshooting

## VS Code Cannot Connect

Verify:

```bash
ssh <HOST>
```

works from the workstation.

Check:

```bash
systemctl status ssh
```

on the server.

---

## Git Authentication Failure

Verify:

```bash
ssh -T git@bitbucket_<ORG>_<AGENT>
```

Check:

```bash
~/.ssh/config
```

and ensure the correct Bitbucket public key is installed.

---

# Summary

VS Code Remote-SSH allows developers to use a local editor while running Codex and Claude Code entirely on the Agent Control Plane server.

This model provides:

```text
Centralized runtimes
Centralized credentials
Per-user isolation
Consistent Git workflows
Deterministic agent execution
Simplified workstation management
```

The workstation becomes the interface.

The Linux server becomes the execution environment.
