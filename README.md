# Agent Control Plane Appliance

This repository defines the RES Agent Control Plane appliance as reproducible infrastructure.

A fresh Ubuntu server should be recoverable by:

1. Installing Ubuntu
2. Cloning this repository
3. Running bootstrap scripts
4. Restoring secrets/state
5. Running verification

The repository defines the appliance.
Backups preserve private state.
Verification proves the rebuild.

## Initial Setup

Before cloning the repository, configure SSH access for the appliance operator account.

See:

```text
docs/windows-ssh-key-setup-for-linux.md
docs/linux-ssh-key-setup.md
```

Clone the repository to the appliance:

```bash
sudo mkdir -p /opt
sudo chown ops:ops /opt

git clone git@bitbucket_rengr:rengr/agent-control-plane.git \
  /opt/res-ai-control-plane
```

Bootstrap the appliance:

```bash
cd /opt/res-ai-control-plane
sudo bash bootstrap.sh
```

The bootstrap process installs:

- Runtime dependencies
- Global agent CLIs
- ACP operator commands
- `acp-sync` runtime deployment tooling

After bootstrap completes:

```bash
sudo acp-configure-openclaw
sudo acp-provision-user
```

Update the appliance:

```bash
cd /opt/res-ai-control-plane
git pull
sudo acp-sync
sudo acp-verify
```

## Appliance Runtime Model

The appliance uses:

```text
/opt/res-ai-control-plane
```

as the Git source repository and:

```text
/opt/res-ai-control-plane-runtime
```

as the deployed executable runtime tooling.

For details see:

```text
docs/appliance-tooling-model.md
```


## Shared Codex OAuth callback default

`sudo acp-sync` manages the default `mcp_oauth_callback_port = 43073`
in `/etc/codex/config.toml`, preserving other existing system settings.
Edit `config/codex-system.toml` in the authoritative repository to
change the default, then deploy with `sudo acp-sync` and check with
`sudo acp-verify`. Per-user and trusted-project Codex configuration
can override the system default. Details: `docs/codex-reference.md`.

The installed `/usr/local/sbin/acp-sync` is self-updated by `acp-sync` on
subsequent runs. On appliances installed **before** this behavior was added,
apply the one-time entrypoint refresh after updating the checkout:

```bash
sudo install -o root -g root -m 0755 support/acp-sync /usr/local/sbin/acp-sync
sudo acp-sync
```

This refresh is only for the `acp-sync` executable; it does not change agent
credentials or other local configuration.

The same managed system Codex configuration now includes the `res-mcp-eval`
HTTP MCP registration and Cognito public client ID. OAuth tokens remain
per-user; see `docs/codex-reference.md` for details and validation.
