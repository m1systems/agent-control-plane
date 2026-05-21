# Brave Search API Key Setup

## Overview

OpenClaw uses the Brave Search API to provide web search functionality.

This API key is configured during the OpenClaw appliance setup process and stored in:

```text
/home/openclaw/.openclaw/openclaw.json
```

The key is considered sensitive configuration and should never be committed to Git.

---

## Create a Brave Search API Account

Visit:

https://api.search.brave.com

Sign in or create a Brave account.

---

## Create an API Subscription

After logging in:

1. Navigate to the subscription/dashboard area.
2. Create a new Search API subscription.
3. Select the free tier initially (sufficient for testing and development).

---

## Generate an API Key

Once the subscription is active:

1. Open the API Keys section.
2. Generate a new API key.
3. Copy the key immediately.

The key will look similar to:

```text
BSA...
```

---

## Configure During Appliance Setup

The OpenClaw configuration script will prompt for the key:

```bash
sudo ./scripts/configure-openclaw.sh
```

Prompt:

```text
Brave Search API key:
```

---

## Where the Key Is Stored

The key is written into:

```text
/home/openclaw/.openclaw/openclaw.json
```

under the Brave plugin configuration section.

---

## Verify Brave Search Is Working

After OpenClaw starts:

```bash
sudo journalctl -u openclaw -f
```

Then test search functionality through the OpenClaw UI or API.

---

## Security Notes

Do NOT commit:

- Brave API keys
- openclaw.json
- AWS credentials

These belong in appliance runtime state, backup/restore bundles, or secret management workflows — not source control.
