# Claude Code Launch and Resume Reference

This document summarizes the command-line workflow used to run Claude Code against Git repositories, along with instructions for resuming previous sessions.

## Start a New Session

```bash
cd ~/agent-workspace/m1systems/claude/repos/archivist
claude
```

Claude Code runs in the current working directory and can inspect/edit files from that repository.

## Resume the Most Recent Session

```bash
cd ~/agent-workspace/m1systems/claude/repos/archivist
claude --continue
```

`--continue` resumes the most recent session for the current directory.

## Resume from a Session Picker

```bash
cd ~/agent-workspace/m1systems/claude/repos/archivist
claude --resume
```

`--resume` opens the session picker.

## Resume a Named Session

```bash
cd ~/agent-workspace/m1systems/claude/repos/archivist
claude --resume <session-name>
```

Sessions can be resumed directly by name.

## Resume from Inside Claude Code

Inside an active Claude Code session:

```text
/resume
```

This opens the interactive resume picker from within Claude Code.

## Optional: Name a Session at Startup

```bash
claude -n auth-refactor
```

You can also rename during a session:

```text
/rename auth-refactor
```

## Verify Repository Write Access

```bash
whoami
pwd
git status --short --branch
touch write-test && rm write-test
touch .git/write-test && rm .git/write-test
```

## Claude Code Configuration Directory

Location:

```text
~/.claude/
```

Typical config file:

```text
~/.claude/settings.json
```

## Recommended Daily Workflow

### Start New Work

```bash
cd ~/agent-workspace/m1systems/claude/repos/archivist
claude
```

### Resume Yesterday's Work

```bash
cd ~/agent-workspace/m1systems/claude/repos/archivist
claude --continue
```

### Choose a Prior Session

```bash
cd ~/agent-workspace/m1systems/claude/repos/archivist
claude --resume
```

## Notes

Claude Code session history is tied to project directories and local transcript storage.

This document intentionally mirrors the Codex launch/resume reference structure so both agent workflows are documented consistently in the AI Control Plane repository.
