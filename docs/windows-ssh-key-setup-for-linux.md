# SSH Per-Host Key Setup (Windows → Linux)

## Overview

This guide describes a simple, repeatable pattern for using **one SSH key per Linux host** from a Windows machine.

**Convention:**
```
ssh-keygen -t ed25519 -C "<USER>@<host>" -f ~/.ssh/id_ed25519_<host>
```

This keeps authentication clean, isolated, and predictable.

---

## 1. Generate a Key Per Host

Example:
```
ssh-keygen -t ed25519 -C "scott@etv-appliance" -f ~/.ssh/id_ed25519_etv_appliance
```

Result:
```
~/.ssh/
  id_ed25519_etv_appliance
  id_ed25519_etv_appliance.pub
```

---

## 2. Start SSH Agent (Windows)

PowerShell:
```
Set-Service -Name ssh-agent -StartupType Automatic
Start-Service ssh-agent
```

---

## 3. Add Key to Agent

```
ssh-add ~/.ssh/id_ed25519_etv_appliance
```

Verify:
```
ssh-add -l
```

---

## 4. Install Public Key on Linux Host

On Windows:
```
type ~/.ssh/id_ed25519_etv_appliance.pub
```

Copy output.

SSH into the Linux host:
```
ssh scott@etv-appliance
```

On Linux:
```
mkdir -p ~/.ssh
nano ~/.ssh/authorized_keys
```

Paste the public key.

---

## 5. Fix Permissions (Linux)

```
chmod 700 ~/.ssh
chmod 600 ~/.ssh/authorized_keys
```

---

## 6. Configure SSH Client

Edit:
```
~/.ssh/config
```

Example:
```
Host etv-appliance
    HostName 10.0.0.50
    User scott
    IdentityFile ~/.ssh/id_ed25519_etv_appliance
    IdentitiesOnly yes
```

---

## 7. Connect

```
ssh etv-appliance
```

No password should be required.

---

## Notes

- Use **one key per host** for isolation and clarity
- Keep host names consistent in file names and SSH config
- Always use `IdentitiesOnly yes` to avoid wrong key usage

---

## Troubleshooting

### Still prompted for password
- Check permissions on `~/.ssh` and `authorized_keys`
- Ensure correct key was copied

### Permission denied (publickey)
- Key not installed correctly
- Wrong IdentityFile in config

### Debug
```
ssh -v etv-appliance
```

---

## Summary

This pattern provides:
- Clean separation per host
- Simple mental model: **user@host = key**
- Easy scaling as systems grow

