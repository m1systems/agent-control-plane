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

# System-Wide Remote MCP Servers and OAuth

ACP can centrally provision remote MCP servers for every Linux account running Claude Code, while each account authenticates independently. This keeps MCP server discovery independent of individual repositories and users.

This is **separate from Claude Code's Anthropic API authentication** described earlier. `acp-claude-api-login` controls model/API billing; MCP OAuth authenticates access to an external MCP resource server. Neither credential substitutes for the other.

## System-wide configuration

An ACP operator manages:

```text
/etc/claude-code/managed-settings.json
```

For Claude Code versions supporting `managedMcpServers` (verified with Claude Code 2.1.322), define servers under that key. Merge with existing managed settings; **do not replace unrelated policy or settings**.

Example using placeholders for an arbitrary Streamable HTTP MCP service and OAuth provider:

```json
{
  "managedMcpServers": {
    "example-mcp": {
      "type": "http",
      "url": "https://mcp.example.com/mcp",
      "oauth": {
        "clientId": "<PUBLIC_OAUTH_CLIENT_ID>",
        "callbackPort": 43074,
        "scopes": "https://mcp.example.com/mcp/read"
      }
    }
  }
}
```

Adapt the endpoint, server name, client ID, allowed scopes, and callback port to the provider. The port above is only an example. The client must be configured for authorization-code grant with PKCE and the precise redirect URI generated by the installed Claude Code version (for example, `http://localhost:43074/callback`). For a public client, do **not** configure a client secret.

`managedMcpServers` centrally supplies these definitions without requiring each user to run `claude mcp add`. This is different from `claude mcp add --scope user`, which configures only one Linux account, and `--scope local`, which is tied to a project. Do not confuse `managedMcpServers` with the separate exclusive managed-MCP configuration file; review Claude Code policy behavior before changing management modes.

Use administrator privileges to edit the managed settings and ensure all intended Claude Code users can read the file. Keep access tokens, refresh tokens, client secrets, authorization codes, and private user credentials **out of managed settings and Git**. A public OAuth client ID is not a secret.

## Verify as a non-operator Linux user

Use the account that actually runs Claude Code, not the ACP provisioning account:

```bash
claude --version
claude mcp list
claude mcp get example-mcp
```

Expected before login: the server is identified as provided by managed settings and may report `Needs authentication`. It cannot be removed locally. Its presence confirms centralized registration; it does **not** confirm OAuth success.

## Native OAuth from headless ACP

For an SSH-only Linux session with the browser running on a different workstation:

```bash
claude mcp login example-mcp --no-browser
```

Claude Code prints an authorization URL. Open it in the separate workstation's browser, complete the provider's sign-in, then paste the **full resulting redirect URL** into the waiting terminal. Do not paste it into chats, issues, logs, or source control. The browser may show a connection-refused page at `localhost` because the callback listener is on the Linux host; that alone is not an OAuth error. Inspect any `error` and `error_description` parameters in the redirect URL.

For an authorization-code/PKCE resource-bound deployment, locally inspect the generated authorization URL for the intended `client_id`, `redirect_uri`, `scope`, `code_challenge_method=S256`, and `resource` (when required). Do not archive complete authorization URLs containing transient values. OAuth tokens and credential storage are per Linux user, despite the shared server definition. Each account must authenticate separately.

After login:

```bash
claude mcp list
claude
```

Inside Claude Code, use `/mcp` to inspect connectivity, then discover and invoke an authorized diagnostic/read-only tool. **A successful login alone is not an end-to-end MCP acceptance test**: record successful tool discovery and execution. Re-test from a new session and, where practical, after access-token expiry; persistence across sessions does not by itself prove refresh-token exchange.

## OAuth troubleshooting

- **`invalid_scope`**: verify the exact requested custom scope exists on the authorization server and is allowed for the specific OAuth app client.
- **Login pages unavailable (Amazon Cognito Managed Login)**: verify the app client has an assigned managed-login branding style. A separate client may require its own style even if another client already signs in successfully.
- **Discovery failure**: preserve the exact error before changing anything. Claude Code supports an `oauth.authServerMetadataUrl` override for some providers; use it only when native discovery demonstrably fails.
- **Browser `localhost` connection refused**: expected when the browser is on a different machine and the redirect must be pasted back to `--no-browser`; check the OAuth redirect parameters to distinguish success from failure.
- **SDK issuer-stamp warning**: a warning about an unstamped cached OAuth credential is not, by itself, evidence that authentication failed. Investigate separately if it persists or affects isolation.
- **Correct scope but unauthorized tool**: check the resulting token's audience/resource and server authorization rules. Avoid logging raw bearer tokens.

## Interoperability evidence (November 2026)

Claude Code 2.1.322 was validated on headless ACP using a **centrally managed Streamable HTTP MCP server definition**, a **public Amazon Cognito OAuth app client**, a separate workstation's browser, and independent authentication by a non-operator Linux account. The authorization request included PKCE S256, a registered localhost callback, the custom scope, and one MCP resource indicator. The client discovered a diagnostic MCP tool and invoked it successfully, returning an authenticated result.

The initial test required enabling the custom scope for the new Cognito app client and assigning that app client a Managed Login style. No MCP proxy, manually supplied bearer token, or resource-server compatibility change was needed. This verifies native login and authenticated tool execution for that client version and deployment; **refresh-token exchange and cross-session persistence remain separate test items**.

References: [Claude Code MCP documentation](https://code.claude.com/docs/en/mcp) and [Claude Code settings documentation](https://code.claude.com/docs/en/settings).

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

