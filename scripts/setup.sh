#!/usr/bin/env bash
# Install the trusted-network Web bundle and its exact Harness 0.1.6 contribution.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PACKAGE_NAME='@dsh-external/dsh-trusted-network-web'
PROFILE="${DSH_PROFILE:?set DSH_PROFILE}"
CHECKOUT="${DSH_CHECKOUT:?set DSH_CHECKOUT}"
: "${DSH_HOME:?set DSH_HOME}"
MODE="${1:---check}"
if [ "$#" -gt 1 ] || { [ "$MODE" != --check ] && [ "$MODE" != --install ]; }; then
  echo "usage: setup.sh [--check|--install]" >&2; exit 1
fi
node "$ROOT/scripts/profile.mjs" inspect
PACKAGE_DIR="$ROOT/packages/dsh-trusted-network-web"
PATCH="$PACKAGE_DIR/patches/deepseek-harness.patch"
ALPHA1_PATCH="$PACKAGE_DIR/patches/deepseek-harness.alpha1.patch"
EXPECTED_PATCH_SHA='a52b3f7dd7a1fdbfa192356a30274d50cce125ac78eaad60fad7ab5f68aa57c4'
EXPECTED_ALPHA1_PATCH_SHA='c84826b414263d3c7b11b68c985a959bdfd9ac69ceada40033f6491300cf69e1'
TEMP_DIR=''

if [ ! -d "$CHECKOUT/packages" ] || ! git -C "$CHECKOUT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "setup: invalid Harness checkout: $CHECKOUT" >&2
  exit 1
fi

git_state_path() {
  local name="$1"
  local path
  path="$(git -C "$CHECKOUT" rev-parse --git-path "$name")"
  if [[ "$path" != /* ]]; then path="$CHECKOUT/$path"; fi
  printf '%s\n' "$path"
}

receipt_value() {
  local path="$1"
  local key="$2"
  sed -n "s/^${key}=//p" "$path"
}

PATCH_SHA="$(sha256sum "$PATCH" | awk '{print $1}')"
ALPHA1_PATCH_SHA="$(sha256sum "$ALPHA1_PATCH" | awk '{print $1}')"
STATE_FILE="$(git_state_path dsh-trusted-network-web.patch-state)"
LEGACY_STATE_FILE="$(git_state_path dsh-tailscale-web.patch-state)"
PATCH_APPLIED_BY_SETUP=false

if [ "$ALPHA1_PATCH_SHA" != "$EXPECTED_ALPHA1_PATCH_SHA" ]; then
  echo "setup: frozen alpha.1 Host patch digest is invalid" >&2
  exit 1
fi
if [ "$PATCH_SHA" != "$EXPECTED_PATCH_SHA" ]; then
  echo "setup: Harness 0.1.6 Host patch digest is invalid" >&2
  exit 1
fi
if [ -f "$LEGACY_STATE_FILE" ]; then
  echo "setup: legacy tailscale receipt remains; migrate through the alpha.1 package before installing alpha.2" >&2
  exit 1
fi

cleanup() {
  local status=$?
  trap - EXIT
  if [ -n "$TEMP_DIR" ] && [ -d "$TEMP_DIR" ]; then rm -r -- "$TEMP_DIR"; fi
  exit "$status"
}
trap cleanup EXIT

write_receipt() {
  local install_complete="$1"
  local temporary="${STATE_FILE}.tmp.$$"
  umask 077
  {
    echo "patch_sha256=$PATCH_SHA"
    echo "patch_applied_by_setup=$PATCH_APPLIED_BY_SETUP"
    echo "install_complete=$install_complete"
    echo "host_head=$(git -C "$CHECKOUT" rev-parse HEAD)"
    echo "profile=$PROFILE"
    echo "bundle=$PACKAGE_NAME"
    echo "regions=connection.auth-mode,connection.index-trust,connection.remote-settings-access,gateway.remote-host-settings-persistence,settings.persistence-selection,plugin-manager.settings-state"
  } > "$temporary"
  mv "$temporary" "$STATE_FILE"
}


if [ -f "$STATE_FILE" ]; then
  RECORDED_SHA="$(receipt_value "$STATE_FILE" patch_sha256)"
  RECORDED_OWNED="$(receipt_value "$STATE_FILE" patch_applied_by_setup)"
  RECORDED_BUNDLE="$(receipt_value "$STATE_FILE" bundle)"
  RECORDED_PROFILE="$(receipt_value "$STATE_FILE" profile)"
  if [ "$RECORDED_SHA" = "$EXPECTED_ALPHA1_PATCH_SHA" ] &&
    [ "$RECORDED_OWNED" = true ] &&
    [ "$(receipt_value "$STATE_FILE" install_complete)" = true ] &&
    [ "$RECORDED_BUNDLE" = "$PACKAGE_NAME" ] &&
    [ "$RECORDED_PROFILE" = "$PROFILE" ]; then
    echo "setup: historical installation remains; uninstall against its matching Host before selecting Harness 0.1.6" >&2
    exit 1
  fi
  if [ "$RECORDED_SHA" != "$PATCH_SHA" ] || [ "$RECORDED_BUNDLE" != "$PACKAGE_NAME" ] ||
    [ "$RECORDED_PROFILE" != "$PROFILE" ] ||
    { [ "$RECORDED_OWNED" != true ] && [ "$RECORDED_OWNED" != false ]; }; then
    echo "setup: ownership receipt is foreign, drifted, or belongs to another profile" >&2
    exit 1
  fi
  if ! git -C "$CHECKOUT" apply --check --reverse "$PATCH" >/dev/null 2>&1; then
    echo "setup: Host patch recorded by the receipt is missing or drifted" >&2
    exit 1
  fi
  PATCH_APPLIED_BY_SETUP="$RECORDED_OWNED"
  echo "setup: exact Harness 0.1.6 contribution recorded by the receipt already present"
elif git -C "$CHECKOUT" apply --check --reverse "$PATCH" >/dev/null 2>&1; then
  echo "setup: exact Harness 0.1.6 contribution already present; preserving external ownership"
elif git -C "$CHECKOUT" apply --check --reverse "$ALPHA1_PATCH" >/dev/null 2>&1; then
  echo "setup: alpha.1 Host patch is present without its ownership receipt; refusing cross-baseline replacement" >&2
  exit 1
elif git -C "$CHECKOUT" apply --check "$PATCH"; then
  if [ "$MODE" = --check ]; then echo "setup: Host patch is applicable; no changes made"; exit 0; fi
  git -C "$CHECKOUT" apply "$PATCH"
  PATCH_APPLIED_BY_SETUP=true
else
  echo "setup: Harness 0.1.6 contribution neither applies nor reverses cleanly" >&2
  exit 1
fi

if [ "$MODE" = --check ]; then echo "setup: Host patch is present; no changes made"; exit 0; fi

write_receipt false

(cd "$CHECKOUT" && node --import tsx/esm scripts/gen-config-catalog.ts)
(cd "$CHECKOUT" && node --import tsx/esm scripts/verify-translation-pairing.ts docs/config-catalog.md)
(cd "$CHECKOUT" && node --max-old-space-size=4096 ./node_modules/typescript/bin/tsc -b tsconfig.host.json)
(cd "$CHECKOUT" && node ./node_modules/tsdown/dist/run.mjs --env.DSH_BUILD_FACE host)
(cd "$CHECKOUT" && node ./node_modules/typescript/bin/tsc -b \
  packages/client/connection/tsconfig.host.json \
  packages/client/connection/tsconfig.client.json \
  packages/api/gateway/tsconfig.host.json \
  packages/api/gateway/tsconfig.client.json \
  packages/client/ui-settings/tsconfig.json \
  packages/client/ui-plugin-manager/tsconfig.json)
(cd "$CHECKOUT" && node ./node_modules/tsdown/dist/run.mjs --env.DSH_BUILD_FACE client \
  --config packages/client/connection/tsdown.config.ts)
(cd "$CHECKOUT" && node ./node_modules/tsdown/dist/run.mjs --env.DSH_BUILD_FACE client \
  --config packages/api/gateway/tsdown.config.ts)
(cd "$CHECKOUT" && node ./node_modules/tsdown/dist/run.mjs --env.DSH_BUILD_FACE client \
  --config packages/client/ui-settings/tsdown.config.ts)
(cd "$CHECKOUT" && node ./node_modules/tsdown/dist/run.mjs --env.DSH_BUILD_FACE client \
  --config packages/client/ui-plugin-manager/tsdown.config.ts)

node "$ROOT/scripts/profile.mjs" setup --install

TEMP_DIR="$(mktemp -d)"
CONFIG_DUMP="$TEMP_DIR/composed-config.yml"
(cd "$CHECKOUT" && node apps/cli/lib/bin.js --profile "$PROFILE" --dump-config) > "$CONFIG_DUMP"
if ! grep -Eq '^[[:space:]]+authMode: none[[:space:]]*$' "$CONFIG_DUMP"; then
  echo "setup: composed profile did not select authMode: none" >&2
  exit 1
fi
if ! grep -Eq '^[[:space:]]+remoteSettingsAccess: read-write[[:space:]]*$' "$CONFIG_DUMP"; then
  echo "setup: composed profile did not select remoteSettingsAccess: read-write" >&2
  exit 1
fi
if ! grep -Eq '^[[:space:]]+websocketHeartbeatIntervalMs: 30000[[:space:]]*$' "$CONFIG_DUMP"; then
  echo "setup: composed profile did not select the reverse-proxy WebSocket heartbeat interval" >&2
  exit 1
fi

write_receipt true
echo "setup: installed for Harness 0.1.6 into profile $PROFILE; activation remains a separate operation"
