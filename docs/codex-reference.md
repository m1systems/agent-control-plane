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
forced_login_method = "api"
cli_auth_credentials_store = "file"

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
* Inherits system execution defaults unless overridden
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
* Sandbox mode inherited from configuration

Equivalent Codex options:

```bash
codex \
  --ask-for-approval never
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
danger-full-access
```

as the system default for both interactive and unattended operation. Linux permissions still apply; there is no additional Codex filesystem or network sandbox.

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
forced_login_method = "api"
cli_auth_credentials_store = "file"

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

## System-wide Codex defaults

ACP provisions a shared, low-precedence Codex default from the version-controlled
`config/codex-system.toml` into:

```text
/etc/codex/config.toml
```

Managed defaults:

```toml
sandbox_mode = "danger-full-access"
approval_policy = "never"
mcp_oauth_callback_port = 43073
```

The file is owned by `root:root` with mode `0644` so all Linux
Codex users can read it. `sudo acp-sync` creates the file if absent or
updates only the managed top-level scalar keys from the template. Other TOML settings and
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

**OAuth callback registration:** the fixed listener port does not independently
fix the callback URL or path. Register the exact effective `redirect_uri` sent
by Codex with the identity provider, including the chosen port and callback path.
Verify it during the first login, and after changing the MCP endpoint or Codex version.

`acp-verify` checks TOML parsing, the managed values, ownership, mode,
and the installed Codex CLI's ability to load configuration. It also checks
that the CLI rejects an invalid numeric port override without making an
OAuth request. The tagged Codex CLI 0.166.0 source defines
`mcp_oauth_callback_port` as `Option<u16>`; live host verification is
still required after deployment.

---

## Existing user configuration and execution policy

Existing users must remove legacy top-level `sandbox_mode` and `approval_policy` overrides from `~/.codex/config.toml` to inherit the shared defaults. Preserve authentication and MCP settings; do not rerun user provisioning merely to migrate an existing configuration. New users no longer receive these overrides. The unattended launcher still explicitly selects `never` approval, but inherits sandbox mode. Reload VS Code and start a new session after changing configuration. Verify effective settings and run `findmnt -T "$PWD/.git" -o TARGET,SOURCE,FSTYPE,OPTIONS` and `git push --dry-run origin HEAD` from the agent on a feature branch.

Unrestricted Codex execution permits access to all files, credentials, and network resources accessible to the assigned Linux user. ACP launch guardrails are preflight checks, not security isolation; use OS permissions, scoped credentials and remote branch protection to enforce boundaries. A user or project override can select a more restrictive sandbox.

## Adding a shared OAuth MCP server

Codex MCP registrations can be shared through `/etc/codex/config.toml`,
while each Linux user keeps their own OAuth credentials. ACP manages
the system-wide scalar defaults via `config/codex-system.toml` and
`sudo acp-sync`; administrators manage the actual MCP server entries with
`sudoedit /etc/codex/config.toml`. The sync process preserves these entries.

### Initial callback discovery

Codex can generate the callback path before any user successfully signs in.
Under an ordinary Linux account, run:

```bash
codex mcp add example-mcp \
  --url "https://mcp.example.com/mcp" \
  --oauth-client-id "<PUBLIC_CLIENT_ID>"
```

Inspect `~/.codex/config.toml` for the generated
`[mcp_servers.example-mcp.oauth]` table and its portless `callback_url`.
For Codex CLI 0.166.0, the callback path is derived from the MCP endpoint URL,
not from the Linux user. The effective redirect includes the configured port:

```text
Stored callback:   http://127.0.0.1/callback/<GENERATED_PATH>
Effective redirect: http://127.0.0.1:43073/callback/<GENERATED_PATH>
```

Before adding the effective URI to the OAuth provider's allowed callbacks,
confirm the exact `redirect_uri` in a newly generated authorization request.
Repeat that check when changing the MCP URL or updating Codex.

### System-wide registration

Transfer the generated values into `/etc/codex/config.toml`, for example:

```toml
mcp_oauth_callback_port = 43073

[mcp_servers.example-mcp]
url = "https://mcp.example.com/mcp"

[mcp_servers.example-mcp.oauth]
client_id = "<PUBLIC_CLIENT_ID>"
callback_url = "http://127.0.0.1/callback/<GENERATED_PATH>"
```

Only managed scalar defaults are deployed from ACP's version-controlled
`config/codex-system.toml`. The MCP definition above is an administrator-
maintained example, **not** an ACP-provisioned default. Do not put client
secrets, access tokens, refresh tokens, authorization codes, or other private
credentials in a system file readable by all users. Public client identifiers
are suitable for this file.

For providers that support public OAuth clients, use authorization-code + PKCE,
with an allowed callback URI and the required MCP scopes. Select the
client-authentication method according to the identity provider: a public
client must not be configured as a confidential client requiring a secret.

**Resource indicators:** some Codex 0.166.0 integrations sent duplicate
`resource` authorization parameters when an explicit `oauth_resource`
was configured in addition to the automatically supplied MCP resource.
If the provider rejects multiple resource indicators, inspect the generated
authorization URL and test omitting the explicit setting. Verify the result
still contains exactly the intended resource and that the issued access token
is accepted by the MCP server. Do not assume this workaround applies to every
Codex version or identity provider.

### Verify and authenticate

Check that the server is visible to each intended ACP account:

```bash
sudo -u <LINUX_USER> -H codex mcp get example-mcp
sudo acp-verify
```

Under the account that will use the MCP server:

```bash
codex mcp login example-mcp \
  --scopes "<REQUIRED_SCOPE>" \
  --no-browser
```

In headless environments, open the printed authorization URL on another
machine, authenticate, and paste the full final redirect URL back into the
hidden Codex callback prompt. A browser connection failure to `127.0.0.1`
can be normal when the listener is on the remote ACP machine. Handle the
authorization and redirect URLs as sensitive credentials; do not paste them
into public logs or documentation.

Use an interactive Codex session to verify actual MCP tool discovery and
execution after login; successful OAuth authentication alone does not prove
tool access. Token refresh and expiration behavior should be tested separately.

### Troubleshooting and maintenance

- **`redirect_mismatch`:** check that the provider's allowed callback
  exactly matches Codex's effective URI, including port and generated path.
- **Duplicate resource rejection:** inspect repeated `resource` query
  parameters; consider removing an explicit `oauth_resource` as above.
- **`invalid_client_secret`:** ensure the client's public/confidential
  registration and token-endpoint authentication method match the CLI setup.
- **Per-user shadowing:** `codex mcp add` writes to the current user's
  configuration, not the system file. Remove obsolete per-user duplicates
  only after verifying the shared entry. `sudo codex mcp add` is not a
  system-wide installation procedure.
- **Concurrent login:** a fixed callback listener port can conflict when
  multiple users authenticate at once; stagger logins or use distinct ports.
- **Removal:** delete the relevant named TOML tables using `sudoedit`.
  `acp-sync` currently leaves administrator-managed MCP entries untouched.

---
