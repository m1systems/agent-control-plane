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
forced_login_method = "api"
cli_auth_credentials_store = "file"

[sandbox_workspace_write]
network_access = true
```

The Agent Control Plane provides wrapper commands that enforce repository governance and safety checks before launching Codex.

---

## API key authentication

ACP Codex uses a metered OpenAI Platform project API key. Provision the Linux
user first, then run this command **as that user** from an interactive terminal:

```bash
acp-codex-api-login
codex login status
```

For an existing seat-based installation, run `sudo acp-sync` after updating the
ACP repository. Its verification step will report a missing API login until the
Codex user runs the command above. Then run `sudo acp-verify` again.

The login command reads the key without terminal echo, clears any prior ChatGPT
seat login, and passes the key to `codex login --with-api-key` on standard input.
The status command must report API key authentication. Neither the key nor the
credential cache belongs in Git, shell history, or `AGENTS.md`.

Codex saves the credential in `~/.codex/auth.json` (mode 600). Treat that file
as a secret in appliance backups. After a rebuild, restore that user's private
Codex state or run `acp-codex-api-login` again. To rotate the key, create a new
project key, rerun the login command, confirm `codex login status`, and revoke
the old key in the OpenAI Platform. Use `sudo acp-verify` to check all provisioned
Codex users without displaying credentials. The CLI reports the authentication
method; verification does not make a billable model request.

Both ACP launchers use this user-level authentication. The API key is not
injected into agent processes as a general environment variable, and no
ChatGPT seat login is needed. Supported local Codex workflows are billed at
Platform API rates.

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
forced_login_method = "api"
cli_auth_credentials_store = "file"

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


---

## System-wide MCP OAuth callback default

ACP provisions a shared, low-precedence Codex default from the version-controlled
`config/codex-system.toml` into:

```text
/etc/codex/config.toml
```

Initial value:

```toml
mcp_oauth_callback_port = 43073
```

The file is owned by `root:root` with mode `0644` so all Linux
Codex users can read it. `sudo acp-sync` creates the file if absent or
updates only the managed top-level callback-port key. Other TOML settings and
comments remain intact. If an existing file has restricted permissions or
unexpected ownership, deployment fails rather than making possibly private
settings world-readable. The system file must not contain credentials.

To change the default, edit `config/codex-system.toml` in the
authoritative ACP repository, commit and deploy the change, then run:

```bash
sudo acp-sync
sudo acp-verify
```

To inspect the effective configuration layers, remember that CLI `--config`
overrides take priority over trusted project `.codex/config.toml`, selected
profiles, and `~/.codex/config.toml`; the system file provides only a
fallback default. An individual user can override it with:

```toml
mcp_oauth_callback_port = 43100
```

or use `codex --config mcp_oauth_callback_port=43100 ...` for a
single invocation. MCP-server-specific `mcp_servers.<name>.oauth.callback_port`
may also take precedence. ACP does not modify per-user configurations, MCP
registrations, credentials, or callback URLs as part of this deployment.

**Cognito registration:** the fixed listener port does not independently fix
the callback URL or callback path. Register the exact URI Codex uses for the
relevant RES.MCP OAuth client; for a direct loopback callback its host is
typically `127.0.0.1` and its port is `43073`. Confirm the
actual redirect path and any per-server callback override during RES.MCP testing.

`acp-verify` checks TOML parsing, the managed value, ownership, mode,
and the installed Codex CLI's ability to load configuration. It also checks
that the CLI rejects an invalid numeric port override without making an
OAuth request. The tagged Codex CLI 0.166.0 source defines
`mcp_oauth_callback_port` as `Option<u16>`; live host verification is
still required after deployment.

---

## Provisioning a shared OAuth MCP server (first-time callback discovery)

Codex MCP server definitions can be shared in `/etc/codex/config.toml`; each Linux user authenticates separately. ACP manages the default callback port via version-controlled `config/codex-system.toml` and `sudo acp-sync`. Administrators manage MCP registrations directly in the system file; `acp-sync` preserves those entries. This system file is world-readable: store public client IDs, **never** client secrets, bearer tokens, authorization codes, or refresh tokens.

### Discover the callback URL for a new server

Before configuring an OAuth provider, register a new server temporarily as an ordinary Linux user to obtain Codex's generated callback path:

```bash
codex mcp add res-mcp-eval \
  --url "https://mcp.rengr.co/mcp" \
  --oauth-client-id "<PUBLIC_COGNITO_APP_CLIENT_ID>"
```

Inspect the generated `[mcp_servers.res-mcp-eval.oauth]` section of that user's `~/.codex/config.toml`. Codex CLI 0.166.0 creates the portless `callback_url` during registration **without a completed OAuth login**. For this particular MCP URL, the observed callback URL is:

```text
http://127.0.0.1/callback/jXEsoRhEc2Gh
```

With ACP's system-wide `mcp_oauth_callback_port = 43073`, Codex inserts the port into its authorization request. The **effective** Cognito callback registration is:

```text
http://127.0.0.1:43073/callback/jXEsoRhEc2Gh
```

Verify the actual `redirect_uri` in the authorization request before registering it with an OAuth provider. The callback path is tied to the MCP endpoint URL in this tested version; it is not tied to the Linux username. Recheck after changing the URL or upgrading Codex.

### Working RES.MCP / Cognito configuration (verified November 10, 2026)

The following **system-wide** registration successfully authenticated and invoked RES.MCP's `auth_probe` tool from Codex CLI 0.166.0 on the headless ACP:

```toml
mcp_oauth_callback_port = 43073

[mcp_servers.res-mcp-eval]
url = "https://mcp.rengr.co/mcp"

[mcp_servers.res-mcp-eval.oauth]
client_id = "18bcqa4h08krrfo2qdjf7gmbi5"
callback_url = "http://127.0.0.1/callback/jXEsoRhEc2Gh"
```

**Do not add `oauth_resource = "https://mcp.rengr.co/mcp"` for this tested Codex/Cognito combination.** During interoperability testing, explicitly configuring `oauth_resource` caused Codex to send the identical `resource` query parameter **twice** in its authorization request. Cognito rejected this with `invalid_request` / `multi-resource binding is not supported`. Removing that explicit setting yielded exactly one automatically supplied `resource=https://mcp.rengr.co/mcp`, and authentication succeeded. This is a **version- and server-specific workaround**, not advice to omit resource indicators from OAuth generally: verify the authorization request still contains the single, correct resource value and the resulting token is accepted by the MCP server.

The Cognito app client must be a **public/secretless** OAuth client configured for authorization-code grant with PKCE S256, allow the exact redirect URI above, and permit scope `https://mcp.rengr.co/mcp/git.read`. A prior confidential Cognito client produced `invalid_client: invalid_client_secret` during Codex's token exchange. Creating a new secretless public client resolved it; the Cognito app client ID in the example is a nonsecret identifier.

### Validate and authenticate from ACP

Verify that the shared server is visible to the intended Linux users (and check for per-user definitions that may override it):

```bash
sudo -u ops -H codex mcp get res-mcp-eval
sudo -u scott -H codex mcp get res-mcp-eval
sudo acp-verify
```

Under the Linux account that will use RES.MCP:

```bash
codex mcp login res-mcp-eval \
  --scopes "https://mcp.rengr.co/mcp/git.read" \
  --no-browser
```

Codex prints an authorization URL. Open it on a workstation with a browser, sign in to Cognito, and copy the *complete final redirect URL* back into the waiting **hidden** Codex callback input. The workstation may show `127.0.0.1 refused to connect` because the loopback listener is on ACP; that browser error is expected in this headless flow and does not, by itself, indicate an OAuth failure. Treat the authorization URL, redirect URL/code, and tokens as sensitive: don't post or log them.

Successful operator-verified result on November 10, 2026:

```text
Successfully logged in to MCP server 'res-mcp-eval'.
```

Codex then discovered and invoked the `auth_probe` tool over authenticated Streamable HTTP, yielding:

```json
{"authenticated":true,"capability":"auth_probe"}
```

This proves **initial native OAuth login and authenticated tool execution** for this specific Codex/Cognito/RES.MCP configuration. It does not establish refresh-token handling, expired-token recovery, or compatibility with other AI hosts.

### Administration and troubleshooting

- `codex mcp add` writes the **current user's** configuration; `sudo codex mcp add` does not register a server system-wide. After transferring the generated settings to `/etc/codex/config.toml`, check that obsolete per-user registrations do not shadow them.
- If Cognito returns `redirect_mismatch`, compare the exact registered URI (host, fixed port, and callback path) against the request's `redirect_uri`.
- If Cognito returns `multi-resource binding is not supported`, check for duplicate `resource` parameters; on Codex 0.166.0, removing the explicit `oauth_resource` setting fixed this case.
- If the code exchange returns `invalid_client_secret`, check that the Cognito app client is secretless rather than confidential.
- If two Linux users attempt login concurrently on the same ACP, the shared fixed callback listener port could conflict. Use separate callback ports or stagger interactive logins if needed.
- To remove a shared registration, delete its named TOML tables from `/etc/codex/config.toml` using `sudoedit`. ACP's current `acp-sync` manages the callback-port default, not these MCP server definitions.

---
