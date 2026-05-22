# SSH Per-Host Key Setup (Linux)

## Overview

This guide describes a simple, repeatable pattern for using **one SSH key per remote host** from a Linux system.

**Convention:**
```bash
ssh-keygen -t ed25519 -C "<USER>@<host>" -f ~/.ssh/id_ed25519_<host>
```

This keeps authentication clean, isolated, and predictable.

---

## 1. Generate a Key Per Host

Example:

```bash
ssh-keygen -t ed25519 -C "ops@agents" -f ~/.ssh/id_ed25519_agents
```

Result:

```text
~/.ssh/
  id_ed25519_agents
  id_ed25519_agents.pub
```

---

## 2. Ensure SSH Agent Is Running

Most modern Linux distributions automatically start an SSH agent.

Verify:

```bash
echo "$SSH_AUTH_SOCK"
```

If blank, start one manually:

```bash
eval "$(ssh-agent -s)"
```

---

## 3. Add Key to Agent

```bash
ssh-add ~/.ssh/id_ed25519_agents
```

Verify:

```bash
ssh-add -l
```

---

## 4. Install Public Key on Remote Linux Host

Display the public key:

```bash
cat ~/.ssh/id_ed25519_agents.pub
```

Copy the output.

SSH into the remote Linux host:

```bash
ssh ops@agents
```

On the remote host:

```bash
mkdir -p ~/.ssh
nano ~/.ssh/authorized_keys
```

Paste the public key into the file.

---

## 5. Fix Permissions on Remote Host

```bash
chmod 700 ~/.ssh
chmod 600 ~/.ssh/authorized_keys
```

---

## 6. Configure SSH Client

Edit:

```text
~/.ssh/config
```

Example:

```text
Host agents
    HostName 10.0.0.50
    User ops
    IdentityFile ~/.ssh/id_ed25519_agents
    IdentitiesOnly yes
```

---

## 7. Connect

```bash
ssh agents
```

No password should be required.

---

## Bitbucket Example

Example Bitbucket SSH alias:

```text
Host bitbucket_rengr
    HostName bitbucket.org
    User git
    IdentityFile ~/.ssh/id_ed25519_bitbucket_rengr
    IdentitiesOnly yes
```

Verify:

```bash
ssh -T bitbucket_rengr
```

---

## Notes

- Use **one key per host** for isolation and clarity
- Keep host names consistent in key names and SSH config
- Always use `IdentitiesOnly yes` to avoid incorrect key selection
- Avoid sharing keys between systems

---

## Troubleshooting

### Still Prompted for Password

- Check permissions on `~/.ssh` and `authorized_keys`
- Ensure the correct public key was copied

### Permission Denied (publickey)

- Key not installed correctly
- Wrong `IdentityFile` in SSH config
- SSH agent missing the key

### Debug

```bash
ssh -v agents
```

---

## Summary

This pattern provides:

- Clean separation per host
- Predictable SSH behavior
- Simple mental model: **user@host = key**
- Easy scaling as infrastructure grows
