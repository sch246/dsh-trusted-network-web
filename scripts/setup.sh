#!/usr/bin/env bash
# Install the Tailscale Web bundle and its exact Harness authentication seam.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROFILE="${DSH_PROFILE:-web}"
CHECKOUT="${DSH_CHECKOUT:-/root/deepseek-harness}"
PATCH="$ROOT/patches/deepseek-harness.patch"

if [ ! -d "$CHECKOUT/packages" ] || ! git -C "$CHECKOUT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "setup: invalid Harness checkout: $CHECKOUT" >&2
  exit 1
fi

PATCH_SHA="$(sha256sum "$PATCH" | awk '{print $1}')"
STATE_FILE="$(git -C "$CHECKOUT" rev-parse --git-path dsh-tailscale-web.patch-state)"
if [[ "$STATE_FILE" != /* ]]; then STATE_FILE="$CHECKOUT/$STATE_FILE"; fi
RECORDED_SHA=""
RECORDED_OWNED=""
if [ -f "$STATE_FILE" ]; then
  RECORDED_SHA="$(sed -n 's/^patch_sha256=//p' "$STATE_FILE")"
  RECORDED_OWNED="$(sed -n 's/^patch_applied_by_setup=//p' "$STATE_FILE")"
fi
PATCH_APPLIED_BY_SETUP=false

write_receipt() {
  local install_complete="$1"
  {
    echo "patch_sha256=$PATCH_SHA"
    echo "patch_applied_by_setup=$PATCH_APPLIED_BY_SETUP"
    echo "install_complete=$install_complete"
    echo "host_head=$(git -C "$CHECKOUT" rev-parse HEAD)"
    echo "profile=$PROFILE"
    echo "bundle=@dsh-external/dsh-tailscale-web"
    echo "regions=connection.auth-mode,connection.request-policy,connection.index-policy,connection.launch-url"
  } > "$STATE_FILE"
}

if git -C "$CHECKOUT" apply --check --reverse "$PATCH" 2>/dev/null; then
  if [ "$RECORDED_SHA" = "$PATCH_SHA" ] && [ "$RECORDED_OWNED" = true ]; then
    PATCH_APPLIED_BY_SETUP=true
    echo "setup: exact owned Host patch already present"
  else
    echo "setup: Host seam already present; preserving external ownership"
  fi
elif git -C "$CHECKOUT" apply --check "$PATCH"; then
  git -C "$CHECKOUT" apply "$PATCH"
  PATCH_APPLIED_BY_SETUP=true
else
  echo "setup: Host patch neither applies nor reverses cleanly" >&2
  exit 1
fi

write_receipt false

(cd "$CHECKOUT" && ./node_modules/.bin/tsx scripts/verify-translation-pairing.ts \
  --write docs/config-catalog.md)
(cd "$CHECKOUT" && pnpm exec vitest run \
  packages/client/connection/tests/node-half.host.spec.ts \
  packages/host/frontend-static/tests/frontend-static.spec.ts \
  packages/api/gateway/tests/gateway-stream.host.spec.ts)
(cd "$CHECKOUT" && node ./node_modules/typescript/bin/tsc -b \
  packages/client/connection packages/host/frontend-static packages/api/gateway)

CHECKOUT_CLI="$CHECKOUT/apps/cli/lib/bin.js"
if command -v dsh >/dev/null 2>&1; then
  (cd "$ROOT" && dsh plugin --profile "$PROFILE" add .)
elif [ -f "$CHECKOUT_CLI" ]; then
  (cd "$ROOT" && node "$CHECKOUT_CLI" plugin --profile "$PROFILE" add .)
else
  (cd "$ROOT" && pnpm --dir "$CHECKOUT" dsh plugin --profile "$PROFILE" add .)
fi

if ! (cd "$CHECKOUT" && pnpm_config_verify_deps_before_run=false \
  node --import tsx/esm apps/cli/src/bin.ts --profile "$PROFILE" --dump-config) \
  | grep -Fq 'authMode: none'; then
  echo "setup: composed profile did not select authMode: none" >&2
  exit 1
fi

write_receipt true
echo "setup: installed into profile $PROFILE; restart dsh-web to activate the Host source change"
