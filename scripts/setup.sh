#!/usr/bin/env bash
# Install the trusted-network Web bundle and its exact Harness Host seam.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PACKAGE_NAME='@dsh-external/dsh-trusted-network-web'
OLD_PACKAGE_NAME='@dsh-external/dsh-tailscale-web'
PROFILE="${DSH_PROFILE:-web}"
CHECKOUT="${DSH_CHECKOUT:-/root/deepseek-harness}"
PATCH="$ROOT/patches/deepseek-harness.patch"
OLD_PATCH="$ROOT/patches/deepseek-harness.tailscale-v1.patch"
EXPECTED_OLD_PATCH_SHA='770fd2d709df2637fbee4ad67ab3b09772d3eff5511bcacef708ce2d41750a59'
TEMP_DIR=''
MIGRATION_DELTA=''
MIGRATION_HOST_CHANGED=false
MIGRATION_COMMITTED=false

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
OLD_PATCH_SHA="$(sha256sum "$OLD_PATCH" | awk '{print $1}')"
STATE_FILE="$(git_state_path dsh-trusted-network-web.patch-state)"
OLD_STATE_FILE="$(git_state_path dsh-tailscale-web.patch-state)"
PATCH_APPLIED_BY_SETUP=false
MIGRATING=false

if [ "$OLD_PATCH_SHA" != "$EXPECTED_OLD_PATCH_SHA" ]; then
  echo "setup: frozen old Host patch digest is invalid" >&2
  exit 1
fi
if [ -f "$STATE_FILE" ] && [ -f "$OLD_STATE_FILE" ]; then
  echo "setup: old and new ownership receipts coexist; refusing ambiguous migration" >&2
  exit 1
fi

cleanup() {
  local status=$?
  trap - EXIT
  if [ "$status" -ne 0 ] && [ "$MIGRATION_HOST_CHANGED" = true ] && [ "$MIGRATION_COMMITTED" = false ]; then
    if git -C "$CHECKOUT" apply --check --reverse "$MIGRATION_DELTA" >/dev/null 2>&1; then
      git -C "$CHECKOUT" apply --reverse "$MIGRATION_DELTA"
      echo "setup: restored the exact old Host patch after migration failure" >&2
    else
      echo "setup: migration failed and the Host delta could not be rolled back; inspect both receipts and patches before retrying" >&2
    fi
  fi
  if [ -n "$TEMP_DIR" ] && [ -d "$TEMP_DIR" ]; then rm -r -- "$TEMP_DIR"; fi
  exit "$status"
}
trap cleanup EXIT

write_receipt() {
  local install_complete="$1"
  local destination="${2:-$STATE_FILE}"
  local temporary="${destination}.tmp.$$"
  umask 077
  {
    echo "patch_sha256=$PATCH_SHA"
    echo "patch_applied_by_setup=$PATCH_APPLIED_BY_SETUP"
    echo "install_complete=$install_complete"
    echo "host_head=$(git -C "$CHECKOUT" rev-parse HEAD)"
    echo "profile=$PROFILE"
    echo "bundle=$PACKAGE_NAME"
    echo "regions=connection.auth-mode,connection.request-policy,connection.index-policy,connection.launch-url,connection.remote-settings-access,settings.plugins-client-state"
  } > "$temporary"
  mv "$temporary" "$destination"
}

build_migration_delta() {
  local old_index new_index old_tree new_tree
  TEMP_DIR="$(mktemp -d)"
  old_index="$TEMP_DIR/old.index"
  new_index="$TEMP_DIR/new.index"
  MIGRATION_DELTA="$TEMP_DIR/old-to-new.patch"

  GIT_INDEX_FILE="$old_index" git -C "$CHECKOUT" read-tree HEAD
  GIT_INDEX_FILE="$old_index" git -C "$CHECKOUT" apply --cached "$OLD_PATCH"
  old_tree="$(GIT_INDEX_FILE="$old_index" git -C "$CHECKOUT" write-tree)"

  GIT_INDEX_FILE="$new_index" git -C "$CHECKOUT" read-tree HEAD
  GIT_INDEX_FILE="$new_index" git -C "$CHECKOUT" apply --cached "$PATCH"
  new_tree="$(GIT_INDEX_FILE="$new_index" git -C "$CHECKOUT" write-tree)"

  git -C "$CHECKOUT" diff --binary --full-index "$old_tree" "$new_tree" -- > "$MIGRATION_DELTA"
}

run_plugin_cli() {
  if command -v dsh >/dev/null 2>&1; then
    (cd "$ROOT" && dsh plugin --profile "$PROFILE" "$@")
  elif [ -f "$CHECKOUT/apps/cli/lib/bin.js" ]; then
    (cd "$ROOT" && node "$CHECKOUT/apps/cli/lib/bin.js" plugin --profile "$PROFILE" "$@")
  else
    (cd "$ROOT" && pnpm --dir "$CHECKOUT" dsh plugin --profile "$PROFILE" "$@")
  fi
}

if [ -f "$OLD_STATE_FILE" ]; then
  if [ "$(receipt_value "$OLD_STATE_FILE" patch_sha256)" != "$EXPECTED_OLD_PATCH_SHA" ] ||
    [ "$(receipt_value "$OLD_STATE_FILE" patch_applied_by_setup)" != true ] ||
    [ "$(receipt_value "$OLD_STATE_FILE" install_complete)" != true ] ||
    [ "$(receipt_value "$OLD_STATE_FILE" profile)" != "$PROFILE" ] ||
    [ "$(receipt_value "$OLD_STATE_FILE" bundle)" != "$OLD_PACKAGE_NAME" ]; then
    echo "setup: old receipt is not the exact complete owned installation for profile $PROFILE" >&2
    exit 1
  fi
  if ! git -C "$CHECKOUT" apply --check --reverse "$OLD_PATCH" >/dev/null 2>&1; then
    echo "setup: exact owned old Host patch is missing or drifted" >&2
    exit 1
  fi

  build_migration_delta
  if [ -s "$MIGRATION_DELTA" ]; then
    if ! git -C "$CHECKOUT" apply --check "$MIGRATION_DELTA"; then
      echo "setup: old-to-new Host delta does not apply cleanly" >&2
      exit 1
    fi
    git -C "$CHECKOUT" apply "$MIGRATION_DELTA"
    MIGRATION_HOST_CHANGED=true
  fi
  if ! git -C "$CHECKOUT" apply --check --reverse "$PATCH" >/dev/null 2>&1; then
    echo "setup: Host tree does not contain the exact new patch after migration" >&2
    exit 1
  fi
  PATCH_APPLIED_BY_SETUP=true
  MIGRATING=true
  echo "setup: upgraded the exact owned old Host patch through its old-to-new delta"
elif [ -f "$STATE_FILE" ]; then
  RECORDED_SHA="$(receipt_value "$STATE_FILE" patch_sha256)"
  RECORDED_OWNED="$(receipt_value "$STATE_FILE" patch_applied_by_setup)"
  RECORDED_BUNDLE="$(receipt_value "$STATE_FILE" bundle)"
  RECORDED_PROFILE="$(receipt_value "$STATE_FILE" profile)"
  if [ "$RECORDED_SHA" != "$PATCH_SHA" ] || [ "$RECORDED_BUNDLE" != "$PACKAGE_NAME" ] ||
    [ "$RECORDED_PROFILE" != "$PROFILE" ] ||
    { [ "$RECORDED_OWNED" != true ] && [ "$RECORDED_OWNED" != false ]; }; then
    echo "setup: new ownership receipt is foreign, drifted, or belongs to another profile" >&2
    exit 1
  fi
  if ! git -C "$CHECKOUT" apply --check --reverse "$PATCH" >/dev/null 2>&1; then
    echo "setup: Host patch recorded by the new receipt is missing or drifted" >&2
    exit 1
  fi
  PATCH_APPLIED_BY_SETUP="$RECORDED_OWNED"
  echo "setup: exact Host patch recorded by the new receipt already present"
elif git -C "$CHECKOUT" apply --check --reverse "$PATCH" >/dev/null 2>&1; then
  echo "setup: exact new Host patch already present; preserving external ownership"
elif git -C "$CHECKOUT" apply --check --reverse "$OLD_PATCH" >/dev/null 2>&1; then
  echo "setup: old Host patch is present without its exact ownership receipt" >&2
  exit 1
elif git -C "$CHECKOUT" apply --check "$PATCH"; then
  git -C "$CHECKOUT" apply "$PATCH"
  PATCH_APPLIED_BY_SETUP=true
else
  echo "setup: new Host patch neither applies nor reverses cleanly" >&2
  exit 1
fi

if [ "$MIGRATING" = false ]; then write_receipt false; fi

(cd "$CHECKOUT" && ./node_modules/.bin/tsx scripts/verify-translation-pairing.ts \
  --write docs/config-catalog.md)
(cd "$CHECKOUT" && pnpm exec vitest run \
  packages/client/connection/tests/node-half.host.spec.ts \
  packages/client/connection/tests/client-apply.client.spec.ts \
  packages/client/ui-settings/tests/plugin.client.spec.ts \
  packages/client/ui-settings/tests/settings-scope.client.spec.ts \
  packages/client/ui-settings-plugins/tests/stores.client.spec.ts \
  packages/client/ui-settings-plugins/tests/section.client.spec.tsx \
  packages/host/frontend-static/tests/frontend-static.spec.ts \
  packages/api/gateway/tests/gateway-stream.host.spec.ts)
(cd "$CHECKOUT" && node ./node_modules/typescript/bin/tsc -b \
  packages/client/connection packages/client/ui-settings \
  packages/client/ui-settings-plugins packages/host/frontend-static \
  packages/api/gateway)
(cd "$CHECKOUT" && pnpm exec tsdown --env.DSH_BUILD_FACE client \
  --config packages/client/connection/tsdown.config.ts)
(cd "$CHECKOUT" && pnpm exec tsdown --env.DSH_BUILD_FACE client \
  --config packages/client/ui-settings/tsdown.config.ts)
(cd "$CHECKOUT" && pnpm exec tsdown --env.DSH_BUILD_FACE client \
  --config packages/client/ui-settings-plugins/tsdown.config.ts)

if [ "$MIGRATING" = true ]; then run_plugin_cli remove "$OLD_PACKAGE_NAME"; fi
run_plugin_cli add .

if [ -z "$TEMP_DIR" ]; then TEMP_DIR="$(mktemp -d)"; fi
CONFIG_DUMP="$TEMP_DIR/composed-config.yml"
(cd "$CHECKOUT" && pnpm_config_verify_deps_before_run=false \
  node --import tsx/esm apps/cli/src/bin.ts --profile "$PROFILE" --dump-config) > "$CONFIG_DUMP"
if ! grep -Eq '^[[:space:]]+authMode: none[[:space:]]*$' "$CONFIG_DUMP"; then
  echo "setup: composed profile did not select authMode: none" >&2
  exit 1
fi
if ! grep -Eq '^[[:space:]]+remoteSettingsAccess: read-write[[:space:]]*$' "$CONFIG_DUMP"; then
  echo "setup: composed profile did not select remoteSettingsAccess: read-write" >&2
  exit 1
fi

if [ "$MIGRATING" = true ]; then
  NEW_RECEIPT="$TEMP_DIR/new-receipt"
  write_receipt true "$NEW_RECEIPT"
  rm "$OLD_STATE_FILE"
  mv "$NEW_RECEIPT" "$STATE_FILE"
  MIGRATION_COMMITTED=true
else
  write_receipt true
fi
echo "setup: installed into profile $PROFILE; restart dsh-web separately to activate the Host source change"
