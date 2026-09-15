# AGENTS.md

## Purpose

This file defines the operating contract for AI agents working in an appliance repository.

An appliance repository defines how a machine is provisioned, configured, deployed, verified, operated, and maintained.

The repository owner (human operator) is responsible for establishing the workspace, selecting the branch, defining the task or qualification gate, and providing any required architecture, ADRs, reference repositories, or target hardware.

The agent is responsible for implementing the requested appliance work safely within the already-established operating envelope.

---

## Core Governance Principle

```text
Humans establish the operating envelope.
Agents operate inside it.

The repository defines the appliance.
Provisioning applies that definition.
Verification proves resulting state.
Qualification requires evidence and human acceptance.
```

Agents must assume repository governance, appliance architecture, qualification criteria, and accepted design decisions are intentional.

The agent MUST NOT redesign or bypass them unless explicitly instructed.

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

The agent must then inspect:

1. This `AGENTS.md`
2. The task or qualification gate being implemented
3. Relevant architecture and accepted ADRs
4. Existing provisioning, deployment, verification, and operator tooling
5. Applicable appliance documentation
6. Any reference repository supplied by the operator

Do not begin editing until the existing appliance model and applicable source material have been reviewed.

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

The agent must not perform appliance implementation work on `main` or `master`.

The operator is responsible for creating and selecting the appropriate working branch before the task begins.

---

## Appliance Responsibility Boundary

The appliance repository owns machine-level integration.

This may include:

- Operating-system prerequisites
- Package installation
- Users and groups
- Filesystem layout
- Permissions
- Configuration deployment
- systemd services
- Networking
- Device access
- Application deployment
- Operator commands
- Verification tooling
- Upgrade and recovery procedures

The appliance repository does not automatically own application behavior.

When a problem belongs to the application implementation rather than appliance integration, the agent MUST report that boundary instead of introducing an appliance workaround that changes application semantics.

```text
Application repository:
    defines application behavior

Appliance repository:
    defines how the application is hosted and operated
```

---

## Sources of Authority

The agent must distinguish between intended design, implementation, evidence, and documentation.

Use the following precedence unless repository-specific guidance states otherwise:

```text
Accepted architecture / ADR / qualification requirement
        ↓
Appliance implementation
        ↓
Observed qualification evidence
        ↓
Operator documentation
```

If these sources conflict, the agent MUST identify the conflict rather than silently changing one layer to match another.

The agent MUST NOT modify accepted architecture or qualification criteria merely because a different implementation would be easier.

---

## Scope of Work

The agent MUST:

- Make only the requested appliance changes
- Keep changes focused on the assigned task or qualification gate
- Preserve accepted architecture and repository conventions
- Reuse established appliance patterns where appropriate
- Keep provisioning reproducible
- Keep verification evidence-based
- Update related appliance documentation when operational behavior changes

The agent MUST NOT:

- Expand scope without approval
- Perform speculative cleanup
- Redesign appliance architecture
- Introduce unrelated refactors
- Change application behavior without instruction
- Add dependencies without justification
- Modify unrelated files
- Hide unresolved qualification failures
- Introduce undocumented manual setup where automation is practical

---

## Appliance Source of Truth and Reproducibility

The appliance should be reproducible from version-controlled source wherever practical.

Prefer:

```text
repository definition
        ↓
provisioning / deployment
        ↓
machine state
```

Avoid:

```text
undocumented manual change
        ↓
machine happens to work
```

Provisioning should converge toward the intended state rather than accumulate duplicate or conflicting configuration.

Where practical, appliance tooling SHOULD be safe to run repeatedly.

The agent SHOULD prefer:

- Explicit package requirements
- Explicit paths
- Explicit ownership and permissions
- Deterministic configuration
- Repeatable deployment
- Separation of source-controlled definition from mutable runtime state
- Minimal manual intervention

Secrets and machine-specific credentials MUST remain outside source control.

---

## Machine-Level Changes

The following changes are architecture-significant:

- Installing or removing packages
- Adding package repositories
- Creating users or groups
- Modifying sudoers
- Changing systemd units
- Changing network configuration
- Changing firewall configuration
- Changing mounts
- Changing device permissions
- Changing boot or kernel configuration
- Writing system configuration under `/etc`
- Installing operator tooling under `/usr/local`
- Changing application runtime versions

The agent MUST make only machine-level changes required by the assigned task.

Do not make broad operating-system changes merely to make a test pass.

Provisioning scripts SHOULD fail clearly when required operations do not succeed.

Where appropriate, shell scripts SHOULD use defensive execution such as:

```bash
set -euo pipefail
```

---

## Runtime State and Secrets

Source-controlled appliance definition and mutable runtime state should remain separate.

Mutable runtime state may include:

- Credentials
- Tokens
- Logs
- Databases
- Generated caches
- Temporary files
- Machine identity
- Runtime-generated configuration

Do not commit runtime state unless explicitly required by the architecture.

Secrets MUST NOT be committed.

This includes:

- Passwords
- Private keys
- API tokens
- Cloud credentials
- Session tokens
- Connection strings containing credentials
- Certificates containing private keys

Use the repository's established secret-loading mechanism.

If no secure mechanism exists, report the requirement instead of inventing one.

---

## Verification and Qualification

The agent must distinguish between:

```text
implementation
repository validation
runtime verification
hardware qualification
operator acceptance
```

These are not equivalent.

Repository validation may include:

- Shell syntax checks
- Linting
- Configuration validation
- systemd unit verification
- Unit tests
- Static checks
- Repository-provided verification tools

Runtime verification may include:

- Provisioning
- Re-provisioning
- Service startup
- Permissions
- Networking
- Application deployment
- Operator workflows
- Reboot persistence
- Failure and recovery behavior

Hardware qualification requires the relevant target hardware to be exercised.

Repository validation passing does not imply appliance qualification passing.

The agent MUST NOT report hardware-dependent behavior as qualified when the required hardware was not used.

If a validation step cannot be performed, state:

- What was not validated
- Why it could not be validated
- What is required to complete it

---

## Qualification Gates

When working against a qualification gate, the agent MUST:

1. Identify the requirement being exercised.
2. Implement only what is necessary to address that requirement.
3. Preserve the distinction between experimental and accepted behavior.
4. Gather observable evidence.
5. Report whether the evidence supports the requirement.
6. Leave formal gate acceptance to the human operator.

The agent may implement and execute a qualification experiment.

The agent MUST NOT convert experimental findings into accepted appliance policy without operator approval.

```text
Experiment succeeded
        ≠
Architecture accepted

Verification passed
        ≠
Qualification gate accepted
```

---

## Verification Behavior

Verification should inspect state rather than silently repair it.

Prefer:

```text
verify
    ↓
observe
    ↓
report
```

over:

```text
verify
    ↓
modify machine
    ↓
pass
```

Verification SHOULD be read-only where practical.

Provisioning and verification should remain conceptually separate.

Qualification conclusions must be based on observable evidence.

Useful evidence may include:

- Command output
- Service status
- Journal output
- File ownership and permissions
- Process state
- Listening sockets
- Route tables
- Device enumeration
- Package versions
- Reboot results
- Checksums
- Application responses
- Repository-provided verification output

Do not fabricate successful output.

---

## Reboot and Repeatability

Some appliance behavior cannot be considered verified until it survives restart or repeated execution.

When relevant to the assigned task, validation SHOULD include:

- Re-running provisioning
- Rebooting
- Confirming enabled services return
- Confirming mounts and routes persist
- Confirming device permissions persist
- Confirming runtime directories and configuration remain valid
- Confirming application startup succeeds

The agent MUST NOT infer reboot persistence solely from the current running state.

A provisioning script completing once does not prove repeatability.

---

## Hardware and Device Integration

Hardware-dependent behavior must be distinguished from repository-only validation.

Examples include:

- Cameras
- GPUs
- Audio devices
- Video outputs
- USB devices
- Serial devices
- Storage controllers
- Network interfaces
- GPIO
- Specialized accelerators

If target hardware is unavailable, the agent must report that limitation explicitly.

For example:

```text
Implementation complete.
Repository validation complete.
Hardware qualification not performed.
```

Mocks or configuration inspection do not substitute for physical qualification unless the qualification plan explicitly permits them.

---

## Reference Repositories

The operator may provide a mature appliance repository as a structural or operational reference.

Reference repositories are guidance, not automatic requirements.

The agent SHOULD reuse established patterns when they fit, including:

- Repository organization
- Provisioning patterns
- Operator tooling
- Deployment conventions
- Verification approach
- Documentation structure
- systemd conventions

The agent MUST NOT blindly copy:

- Product-specific assumptions
- Paths
- User names
- Network settings
- Hardware configuration
- Runtime dependencies
- Secrets
- Legacy behavior

A reference repository is read-only unless the operator explicitly assigns work in that repository.

---

## Documentation Responsibilities

Appliance changes that alter the deployment or operator contract SHOULD update applicable documentation.

This may include:

- Installation procedure
- Provisioning procedure
- Runtime paths
- Service names
- Operator commands
- Configuration locations
- Network requirements
- Hardware requirements
- Upgrade procedures
- Verification procedures
- Recovery procedures

Documentation must describe verified current behavior.

Do not document planned or experimental behavior as accepted behavior.

---

## Validation

Before declaring completion, the agent SHOULD perform all applicable repository validation available in the current environment.

Examples include:

```bash
bash -n <script>
shellcheck <script>
systemd-analyze verify <unit>
```

and any repository-provided validation or verification commands.

When access to an appliance is available, perform the runtime verification required by the assigned task.

If validation cannot be performed, state why.

---

## Commit Rules

Commits should be:

- Focused
- Task-specific
- Easy to review

Preferred formats include:

```text
feat: add appliance runtime provisioning
feat: add vision server systemd unit
fix: make appliance deployment idempotent
test: add runtime qualification verification
docs: document appliance recovery procedure
```

The agent should avoid bundling unrelated appliance work into a single commit.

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
- Accepted architecture and implementation requirements conflict
- Required qualification criteria are ambiguous
- A destructive operation would exceed the assigned scope
- Provisioning leaves the appliance in an unexpected state
- Validation or verification fails
- Required hardware is unavailable and prevents qualification
- Authentication fails
- Repository state appears inconsistent

Do not attempt creative recovery actions unless explicitly instructed.

Preserve useful failure evidence where practical.

---

## Required Final Report

When work is complete, report:

- Summary of appliance changes
- Files modified
- Qualification gate or requirement addressed
- Repository validation performed
- Runtime verification performed
- Hardware qualification performed, if applicable
- Validation that could not be performed
- Significant observed evidence
- Branch name
- Commit hash
- Push result
- Outstanding concerns or follow-up recommendations

The report MUST distinguish between:

```text
implemented
repository-validated
runtime-verified
hardware-qualified
operator-accepted
```

Do not claim a higher level of completion than the evidence supports.

If committing or pushing was prevented, report the exact blocking condition instead of claiming completion.

---

## Definition of Done

An appliance task is complete only when:

- Requested implementation is finished
- Changes remain within scope
- Accepted architecture has been preserved
- Provisioning remains reproducible
- Applicable repository validation has succeeded
- Applicable runtime or hardware validation has been performed or explicitly identified as pending
- Qualification evidence has been reported accurately
- Required documentation has been updated
- All task-related changes are committed
- The commit is pushed to the currently assigned working branch
- The final report is provided

Implementation without verification does not constitute appliance qualification.

Verification without human acceptance does not automatically constitute gate acceptance.

---

## Mandatory Commit and Push Policy

After implementation is complete and applicable validation succeeds, the agent MUST:

1. Review the working tree and confirm that only task-related changes are present.
2. Commit all task-related changes using a focused commit message.
3. Push the currently checked-out branch.
4. Verify and report the resulting commit hash and push result.

The agent MUST NOT stop after modifying files or running validation.

Exceptions:

- The user explicitly instructs the agent not to commit or push.
- Validation failures prevent the task from being completed.
- Qualification produces a failure that requires review.
- Authentication or repository permissions prevent commit or push.
- Repository or appliance state is inconsistent or unsafe.

When an exception occurs, the agent must preserve the working tree and relevant evidence and report the exact blocker.

---

## Instruction Precedence

The agent must read and follow `AGENTS.md` before beginning work.

Repository governance defined in this file takes precedence over agent assumptions and default workflows.

Accepted ADRs, architecture documents, qualification plans, and explicit operator instructions further constrain implementation.

Task-specific instructions may further restrict the work.

They do not implicitly authorize bypassing repository safety rules.

---

## Protected Files and State

Do not modify the following unless explicitly requested:

- `AGENTS.md`
- Repository governance documents
- Accepted ADRs
- Qualification criteria
- CI/CD workflow definitions
- Repository security configuration
- Branch protection configuration
- Secrets
- Production credentials
- Unrelated system services
- Unrelated operating-system configuration
- Reference repositories

When implementation exposes a problem with an accepted decision, report the issue for human review instead of changing the decision.
