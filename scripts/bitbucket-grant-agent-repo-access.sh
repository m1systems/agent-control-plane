#!/usr/bin/env bash
set -euo pipefail

# bitbucket-grant-agent-repo-access
#
# Usage:
#   bitbucket-grant-agent-repo-access [ORG] [REPO] [AGENT_TYPE] [PERMISSION] [ADMIN_GROUP_SLUG]
#
# Example:
#   bitbucket-grant-agent-repo-access rengr agent-test-app codex write
#   bitbucket-grant-agent-repo-access rengr agent-test-app claude write admins
#
# Credentials:
#   Priority order:
#     1. Environment variables:
#        BITBUCKET_USERNAME
#        BITBUCKET_API_TOKEN
#     2. Stored credential file:
#        ~/.config/bitbucket-grant-agent-repo-access/credentials.env
#     3. Interactive prompt

API="https://api.bitbucket.org/2.0"
CONFIG_DIR="${HOME}/.config/bitbucket-grant-agent-repo-access"
CREDENTIALS_FILE=""
CREDENTIALS_PROMPTED="false"

ORG="${1:-}"
REPO="${2:-}"
AGENT_TYPE="${3:-}"
PERMISSION="${4:-}"
ADMIN_GROUP_SLUG="${5:-${ADMIN_GROUP_SLUG:-}}"

log() {
  echo "[$(date +'%Y-%m-%d %H:%M:%S')] $*"
}

fail() {
  echo "ERROR: $*" >&2
  exit 1
}

require() {
  command -v "$1" >/dev/null 2>&1 || fail "Missing required command: $1"
}

usage() {
  cat <<EOF_USAGE
Usage:
  bitbucket-grant-agent-repo-access [ORG] [REPO] [AGENT_TYPE] [PERMISSION] [ADMIN_GROUP_SLUG]

Arguments:
  ORG               Bitbucket workspace/org slug
  REPO              Bitbucket repository slug
  AGENT_TYPE        codex or claude
  PERMISSION        read, write, or admin. Default: write
  ADMIN_GROUP_SLUG  Admin group allowed to push protected branch. Default: admins

Credentials:
  Uses BITBUCKET_USERNAME and BITBUCKET_API_TOKEN if set.
  Otherwise loads ${CREDENTIALS_FILE} if present.
  Otherwise prompts interactively.

Example:
  bitbucket-grant-agent-repo-access rengr agent-test-app codex write
EOF_USAGE
}

prompt_arg_if_missing() {
  local var_name="$1"
  local prompt_text="$2"
  local default_value="${3:-}"
  local value="${!var_name:-}"

  if [[ -z "$value" ]]; then
    if [[ -n "$default_value" ]]; then
      read -rp "$prompt_text [$default_value]: " value
      value="${value:-$default_value}"
    else
      read -rp "$prompt_text: " value
    fi

    value="$(echo "$value" | xargs)"
    [[ -n "$value" ]] || fail "$var_name is required"

    printf -v "$var_name" '%s' "$value"
  fi
}

load_credentials_file() {
  if [[ -f "$CREDENTIALS_FILE" ]]; then
    # shellcheck disable=SC1090
    source "$CREDENTIALS_FILE"
  fi
}

prompt_credential_if_missing() {
  local var_name="$1"
  local prompt_text="$2"
  local is_secret="${3:-false}"
  local value=""

  if [[ -z "${!var_name:-}" ]]; then
    if [[ "$is_secret" == "true" ]]; then
      read -rsp "$prompt_text: " value
      echo
    else
      read -rp "$prompt_text: " value
    fi

    value="$(echo "$value" | xargs)"
    [[ -n "$value" ]] || fail "$var_name is required"

    export "$var_name=$value"
    CREDENTIALS_PROMPTED="true"
  fi
}

save_credentials_if_requested() {
  if [[ "$CREDENTIALS_PROMPTED" != "true" ]]; then
    return 0
  fi

  echo
  read -rp "Save Bitbucket username/API token to ${CREDENTIALS_FILE}? [y/N]: " save_credentials

  if [[ ! "$save_credentials" =~ ^[Yy]$ ]]; then
    log "Credentials not saved. They will only live for this script run."
    return 0
  fi

  mkdir -p "$CONFIG_DIR"
  chmod 700 "$CONFIG_DIR"

  {
    printf 'BITBUCKET_USERNAME=%q\n' "$BITBUCKET_USERNAME"
    printf 'BITBUCKET_API_TOKEN=%q\n' "$BITBUCKET_API_TOKEN"
  } > "$CREDENTIALS_FILE"

  chmod 600 "$CREDENTIALS_FILE"
  log "Credentials saved to ${CREDENTIALS_FILE}"
}

api_expect() {
  local expected="$1"
  local method="$2"
  local url="$3"
  local data="${4:-}"

  local tmp_body
  tmp_body="$(mktemp)"

  local status

  if [[ -n "$data" ]]; then
    status="$(curl -sS \
      -u "${BITBUCKET_USERNAME}:${BITBUCKET_API_TOKEN}" \
      -X "$method" \
      -H "Accept: application/json" \
      -H "Content-Type: application/json" \
      -d "$data" \
      -o "$tmp_body" \
      -w "%{http_code}" \
      "$url")"
  else
    status="$(curl -sS \
      -u "${BITBUCKET_USERNAME}:${BITBUCKET_API_TOKEN}" \
      -X "$method" \
      -H "Accept: application/json" \
      -o "$tmp_body" \
      -w "%{http_code}" \
      "$url")"
  fi

  if [[ "$status" != "$expected" ]]; then
    echo "Response body:" >&2
    cat "$tmp_body" >&2
    rm -f "$tmp_body"
    fail "$method $url returned HTTP $status, expected $expected"
  fi

  cat "$tmp_body"
  rm -f "$tmp_body"
}

if [[ "${1:-}" == "--help" || "${1:-}" == "-h" ]]; then
  usage
  exit 0
fi

prompt_arg_if_missing ORG "Enter Bitbucket workspace/org"
prompt_arg_if_missing REPO "Enter Bitbucket repository slug"
prompt_arg_if_missing AGENT_TYPE "Enter agent type: codex or claude"
prompt_arg_if_missing PERMISSION "Enter permission: read, write, or admin" "write"
prompt_arg_if_missing ADMIN_GROUP_SLUG "Enter admin group slug allowed to push protected branch" "admins"

CREDENTIALS_FILE="${CONFIG_DIR}/credentials_${ORG}.env"

[[ -n "$ORG" ]] || fail "ORG is required"
[[ -n "$REPO" ]] || fail "REPO is required"
[[ "$AGENT_TYPE" =~ ^(codex|claude)$ ]] || fail "AGENT_TYPE must be codex or claude"
[[ "$PERMISSION" =~ ^(read|write|admin)$ ]] || fail "PERMISSION must be read, write, or admin"
[[ -n "$ADMIN_GROUP_SLUG" ]] || fail "ADMIN_GROUP_SLUG is required"

require curl
require jq

load_credentials_file
prompt_credential_if_missing BITBUCKET_USERNAME "Enter administrator Bitbucket username/email (not agent account)"
prompt_credential_if_missing BITBUCKET_API_TOKEN "Enter Bitbucket API token"
save_credentials_if_requested

log "Bitbucket username set: ${BITBUCKET_USERNAME}"
TOKEN_LAST4="${BITBUCKET_API_TOKEN: -4}"
log "Bitbucket API token received: ****${TOKEN_LAST4}"

GROUP_NAME="agents_${AGENT_TYPE}"
GROUP_SLUG="agents-${AGENT_TYPE}"

REPO_URL="${API}/repositories/${ORG}/${REPO}"
GROUP_PERM_URL="${REPO_URL}/permissions-config/groups/${GROUP_SLUG}"
BRANCH_RESTRICTIONS_URL="${REPO_URL}/branch-restrictions"

log "Repository: ${ORG}/${REPO}"
log "Agent type: ${AGENT_TYPE}"
log "Group name: ${GROUP_NAME}"
log "Group slug: ${GROUP_SLUG}"
log "Requested permission: ${PERMISSION}"
log "Admin bypass group slug: ${ADMIN_GROUP_SLUG}"

log "Checking repository exists..."
REPO_JSON="$(api_expect 200 GET "$REPO_URL")"

DEFAULT_BRANCH="$(echo "$REPO_JSON" | jq -r '.mainbranch.name // empty')"

if [[ -z "$DEFAULT_BRANCH" || "$DEFAULT_BRANCH" == "null" ]]; then
  fail "Could not determine default branch from Bitbucket API."
fi

log "Default branch detected: ${DEFAULT_BRANCH}"

if [[ "$DEFAULT_BRANCH" != "main" && "$DEFAULT_BRANCH" != "master" ]]; then
  fail "Default branch is '${DEFAULT_BRANCH}', expected main or master. Refusing to guess branch protection target."
fi

log "Checking existing group permission..."

GROUP_STATUS_BODY="$(mktemp)"

GROUP_STATUS="$(curl -sS \
  -u "${BITBUCKET_USERNAME}:${BITBUCKET_API_TOKEN}" \
  -X GET \
  -H "Accept: application/json" \
  -o "$GROUP_STATUS_BODY" \
  -w "%{http_code}" \
  "$GROUP_PERM_URL")"

if [[ "$GROUP_STATUS" == "200" ]]; then
  CURRENT_PERMISSION="$(jq -r '.permission // empty' "$GROUP_STATUS_BODY")"

  if [[ "$CURRENT_PERMISSION" == "$PERMISSION" ]]; then
    log "Group access already exists with permission '${PERMISSION}'."
  else
    log "Group access exists with permission '${CURRENT_PERMISSION}'. Updating to '${PERMISSION}'..."

    api_expect 200 PUT "$GROUP_PERM_URL" "$(jq -n \
      --arg permission "$PERMISSION" \
      '{permission: $permission}')" >/dev/null

    log "Group permission updated."
  fi

elif [[ "$GROUP_STATUS" == "404" ]]; then
  log "No explicit repo permission exists for group. Granting '${PERMISSION}'..."

  api_expect 200 PUT "$GROUP_PERM_URL" "$(jq -n \
    --arg permission "$PERMISSION" \
    '{permission: $permission}')" >/dev/null

  log "Group permission granted."

else
  echo "Response body:" >&2
  cat "$GROUP_STATUS_BODY" >&2
  rm -f "$GROUP_STATUS_BODY"
  fail "Unable to check group permission. HTTP ${GROUP_STATUS}"
fi

rm -f "$GROUP_STATUS_BODY"

log "Checking branch protection for '${DEFAULT_BRANCH}'..."
log "Relaxed protection mode: group '${ADMIN_GROUP_SLUG}' may push directly to '${DEFAULT_BRANCH}'; agent groups may not."

PUSH_RESTRICTION_PAYLOAD="$(jq -n \
  --arg branch "$DEFAULT_BRANCH" \
  --arg admin_group_slug "$ADMIN_GROUP_SLUG" \
  '{
    kind: "push",
    branch_match_kind: "glob",
    pattern: $branch,
    users: [],
    groups: [
      {
        slug: $admin_group_slug
      }
    ]
  }')"

RESTRICTIONS_JSON="$(api_expect 200 GET "${BRANCH_RESTRICTIONS_URL}?kind=push&pattern=${DEFAULT_BRANCH}")"

EXISTING_PUSH_ID="$(echo "$RESTRICTIONS_JSON" | jq -r \
  --arg branch "$DEFAULT_BRANCH" '
    .values[]
    | select(.kind == "push")
    | select(.branch_match_kind == "glob")
    | select(.pattern == $branch)
    | .id
  ' | head -n 1)"

if [[ -n "$EXISTING_PUSH_ID" ]]; then
  ADMIN_GROUP_PRESENT="$(echo "$RESTRICTIONS_JSON" | jq -r \
    --argjson id "$EXISTING_PUSH_ID" \
    --arg admin_group_slug "$ADMIN_GROUP_SLUG" '
      [
        .values[]
        | select(.id == $id)
        | (.groups // [])[]?
        | select((.slug // .name // "") == $admin_group_slug)
      ]
      | length
    ')"

  USERS_COUNT="$(echo "$RESTRICTIONS_JSON" | jq -r \
    --argjson id "$EXISTING_PUSH_ID" '
      .values[]
      | select(.id == $id)
      | (.users // [])
      | length
    ')"

  GROUPS_COUNT="$(echo "$RESTRICTIONS_JSON" | jq -r \
    --argjson id "$EXISTING_PUSH_ID" '
      .values[]
      | select(.id == $id)
      | (.groups // [])
      | length
    ')"

  if [[ "$ADMIN_GROUP_PRESENT" == "1" && "$USERS_COUNT" == "0" && "$GROUPS_COUNT" == "1" ]]; then
    log "Branch push restriction already allows only group '${ADMIN_GROUP_SLUG}' to push '${DEFAULT_BRANCH}'."
  else
    log "Updating push restriction to relaxed admin-bypass mode..."
    api_expect 200 PUT "${BRANCH_RESTRICTIONS_URL}/${EXISTING_PUSH_ID}" "$PUSH_RESTRICTION_PAYLOAD" >/dev/null
    log "Push restriction updated: '${ADMIN_GROUP_SLUG}' can push '${DEFAULT_BRANCH}'; agents cannot."
  fi
else
  log "Creating push restriction for '${DEFAULT_BRANCH}' with admin bypass group '${ADMIN_GROUP_SLUG}'..."
  api_expect 201 POST "$BRANCH_RESTRICTIONS_URL" "$PUSH_RESTRICTION_PAYLOAD" >/dev/null
  log "Push restriction applied: '${ADMIN_GROUP_SLUG}' can push '${DEFAULT_BRANCH}'; agents cannot."
fi



log "Checking merge restriction for '${DEFAULT_BRANCH}'..."
log "Merge protection mode: only group '${ADMIN_GROUP_SLUG}' may merge pull requests into '${DEFAULT_BRANCH}'."

MERGE_RESTRICTION_PAYLOAD="$(jq -n \
  --arg branch "$DEFAULT_BRANCH" \
  --arg admin_group_slug "$ADMIN_GROUP_SLUG" \
  '{
    kind: "restrict_merges",
    branch_match_kind: "glob",
    pattern: $branch,
    users: [],
    groups: [
      {
        slug: $admin_group_slug
      }
    ]
  }')"

MERGE_RESTRICTIONS_JSON="$(api_expect 200 GET "${BRANCH_RESTRICTIONS_URL}?kind=restrict_merges&pattern=${DEFAULT_BRANCH}")"

EXISTING_MERGE_ID="$(echo "$MERGE_RESTRICTIONS_JSON" | jq -r \
  --arg branch "$DEFAULT_BRANCH" '
    .values[]
    | select(.kind == "restrict_merges")
    | select(.branch_match_kind == "glob")
    | select(.pattern == $branch)
    | .id
  ' | head -n 1)"

if [[ -n "$EXISTING_MERGE_ID" ]]; then
  MERGE_ADMIN_GROUP_PRESENT="$(echo "$MERGE_RESTRICTIONS_JSON" | jq -r \
    --argjson id "$EXISTING_MERGE_ID" \
    --arg admin_group_slug "$ADMIN_GROUP_SLUG" '
      [
        .values[]
        | select(.id == $id)
        | (.groups // [])[]?
        | select((.slug // .name // "") == $admin_group_slug)
      ]
      | length
    ')"

  MERGE_USERS_COUNT="$(echo "$MERGE_RESTRICTIONS_JSON" | jq -r \
    --argjson id "$EXISTING_MERGE_ID" '
      .values[]
      | select(.id == $id)
      | (.users // [])
      | length
    ')"

  MERGE_GROUPS_COUNT="$(echo "$MERGE_RESTRICTIONS_JSON" | jq -r \
    --argjson id "$EXISTING_MERGE_ID" '
      .values[]
      | select(.id == $id)
      | (.groups // [])
      | length
    ')"

  if [[ "$MERGE_ADMIN_GROUP_PRESENT" == "1" && "$MERGE_USERS_COUNT" == "0" && "$MERGE_GROUPS_COUNT" == "1" ]]; then
    log "Merge restriction already allows only group '${ADMIN_GROUP_SLUG}' to merge pull requests into '${DEFAULT_BRANCH}'."
  else
    log "Updating merge restriction so only group '${ADMIN_GROUP_SLUG}' may merge pull requests..."
    api_expect 200 PUT "${BRANCH_RESTRICTIONS_URL}/${EXISTING_MERGE_ID}" "$MERGE_RESTRICTION_PAYLOAD" >/dev/null
    log "Merge restriction updated: only '${ADMIN_GROUP_SLUG}' may merge pull requests into '${DEFAULT_BRANCH}'."
  fi
else
  log "Creating merge restriction for '${DEFAULT_BRANCH}' with admin group '${ADMIN_GROUP_SLUG}'..."
  api_expect 201 POST "$BRANCH_RESTRICTIONS_URL" "$MERGE_RESTRICTION_PAYLOAD" >/dev/null
  log "Merge restriction applied: only '${ADMIN_GROUP_SLUG}' may merge pull requests into '${DEFAULT_BRANCH}'."
fi

log "DONE"
log "Agents have '${PERMISSION}' repo access via group '${GROUP_NAME}'."
log "Branch '${DEFAULT_BRANCH}' allows direct pushes and pull-request merges only for group '${ADMIN_GROUP_SLUG}'; agent groups are blocked from protected-branch writes/merges."
