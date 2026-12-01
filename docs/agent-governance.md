# Agent Governance Model

## Purpose

This document describes the governance philosophy used by the Agent Control Plane.

It explains how AI agents are expected to operate, how repositories are protected, and why critical controls are implemented through infrastructure rather than trust in instruction-following.

This document is informational.

Operational rules belong in the repository's `AGENTS.md` file.

---

# Core Principle

The Agent Control Plane is built around a simple assumption:

> Agents are capable, but not infallible.

AI agents can successfully implement features, fix bugs, write tests, refactor code, and perform many engineering tasks.

However, agents should not be assumed to perfectly follow operational procedures in every situation.

The system must therefore be designed so that procedural failures are:

- Detectable
- Recoverable
- Contained

This is the same philosophy used in mature engineering organizations.

Humans make mistakes.

Processes are forgotten.

Controls exist to prevent mistakes from becoming incidents.

The same principle applies to AI agents.

---

# Human Responsibility vs Agent Responsibility

The Agent Control Plane intentionally separates responsibilities.

## Human Responsibilities

Humans establish the operating environment.

Examples:

- Repository creation
- Branch protection
- User provisioning
- SSH access control
- Workspace creation
- Feature branch creation
- Pull request review
- Merge approval

Humans define the boundaries.

## Agent Responsibilities

Agents operate within those boundaries.

Examples:

- Implement requested changes
- Run validation
- Create commits
- Generate reports
- Explain modifications
- Assist with design and implementation

Agents generate value inside the established operating envelope.

---

# Operating Envelope Philosophy

The preferred model is:

```text
Human establishes workspace
        ↓
Human creates feature branch
        ↓
Agent verifies branch
        ↓
Agent performs work
        ↓
Human reviews results
        ↓
Human approves merge
```

This approach minimizes the amount of repository governance delegated to the agent.

---

# Governance Layers

Governance is implemented through multiple independent layers.

## Layer 1 — Instructions

Repository instructions such as:

```text
AGENTS.md
```

provide guidance to the agent.

These instructions are important but are considered the weakest governance layer.

Instructions can be forgotten, misinterpreted, or ignored.

---

## Layer 2 — Repository Controls

Examples:

- Protected branches
- Pull request requirements
- Review requirements
- Permission restrictions

These controls prevent common workflow mistakes from causing damage.

---

## Layer 3 — Runtime Controls

Examples:

- Workspace isolation
- Per-user Linux accounts
- Dedicated SSH identities
- Controlled repository access
- Read-only production systems

Runtime controls constrain what an agent can do.

Codex inherits the ACP system default of `danger-full-access` and `never` approval. This permits Git commits and pushes under the assigned Linux identity, but also permits access to that identity's files, credentials and network resources. Linux permissions, scoped credentials and remote branch protection are the security boundaries; launcher checks and repository instructions are not a sandbox. See [Codex Reference](codex-reference.md) for configuration and override behavior.

---

## Layer 4 — Human Review

The final governance layer is human oversight.

Humans remain responsible for:

- Approving changes
- Reviewing architecture
- Reviewing security implications
- Merging code

This layer assumes earlier controls may fail.

---

# Governance Incident: Branch Creation Failure

During development of the Agent Control Plane, an agent repeatedly failed to comply with repository branch creation procedures.

The repository contained instructions requiring:

```text
Checkout latest master
Create feature branch
Perform implementation
```

Observed behavior:

```text
Read instructions
Modify files
Remain on master
```

The implementation itself was generally correct.

The failure was procedural rather than technical.

Fortunately:

```text
Protected branch controls
        ↓
Prevented direct integration
        ↓
Human detected issue
        ↓
Work was recovered safely
```

This incident reinforced a key lesson:

> Written policy is weaker than enforced policy.

The solution was not to trust the agent more.

The solution was to improve governance design.

---

# Preferred Repository Workflow

The Agent Control Plane prefers the following workflow.

## Operator Actions

```bash
git checkout main
git pull
git checkout -b feature/my-task
```

## Agent Actions

```bash
git branch --show-current
git status --short
```

If the current branch is:

```text
main
master
```

the agent must stop and report the issue.

The agent should not create branches or switch branches unless explicitly instructed.

This keeps governance simple and deterministic.

---

# Why Simplicity Matters

Complex workflows increase the probability of failure.

The preferred governance model follows KISS principles:

```text
Human creates branch
Agent uses branch
```

Rather than:

```text
Human creates task
Agent creates branch
Agent verifies branch
Agent switches branch
Agent implements task
```

Reducing responsibility reduces failure modes.

---

# Design Philosophy

The Agent Control Plane is not designed around trusting agents.

It is designed around controlling risk.

The guiding assumption is:

```text
Assume process violations will eventually occur.
Design systems so violations are recoverable.
```

This philosophy applies to:

- Source control
- Infrastructure automation
- Deployment systems
- Agent execution
- Production operations

---

# Future Directions

Potential future governance enhancements include:

## Branch Verification Telemetry

Track:

- Branch at task start
- Branch at first modification
- Branch at commit creation

This enables governance reporting and compliance metrics.

---

## Pre-Execution Validation

Require agents to report:

```bash
git branch --show-current
git status --short
git remote -v
```

before implementation begins.

---

## Runtime Enforcement

Future control-plane components may validate repository state before allowing modification operations.

Examples:

```text
On main/master?
    Deny write operations

Dirty working tree?
    Require operator acknowledgement
```

This moves governance from policy into infrastructure.

---

# Summary

The Agent Control Plane governance model can be summarized as:

```text
Humans establish the operating envelope.
Agents operate inside it.

Trust instructions.
Verify behavior.
Enforce critical controls through infrastructure.
```

The goal is not perfect agent compliance.

The goal is safe, recoverable, and auditable operation of AI-assisted engineering systems.
