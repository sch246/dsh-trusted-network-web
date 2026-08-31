#!/usr/bin/env bash
# Remove the trusted-network bundle and reverse only its exact owned Host patch.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PACKAGE_NAME='@dsh-external/dsh-trusted-network-web'
PROFILE="${DSH_PROFILE:-web}"
CHECKOUT="${DSH_CHECKOUT:-/root/deepseek-harness}"
PATCH="$ROOT/patches/deepseek-harness.patch"

if [ ! -d "$CHECKOUT/packages" ] || ! git -C "$CHECKOUT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "uninstall: invalid Harness checkout: $CHECKOUT" >&2
  exit 1
fi

PATCH_SHA="$(sha256sum "$PATCH" | awk '{print $1}')"
STATE_FILE="$(git -C "$CHECKOUT" rev-parse --git-path dsh-trusted-network-web.patch-state)"
if [[ "$STATE_FILE" != /* ]]; then STATE_FILE="$CHECKOUT/$STATE_FILE"; fi

if [ ! -f "$STATE_FILE" ]; then
  echo "uninstall: new ownership receipt is missing; refusing to alter Harness source" >&2
  exit 1
fi
RECORDED_SHA="$(sed -n 's/^patch_sha256=//p' "$STATE_FILE")"
RECORDED_OWNED="$(sed -n 's/^patch_applied_by_setup=//p' "$STATE_FILE")"
RECORDED_COMPLETE="$(sed -n 's/^install_complete=//p' "$STATE_FILE")"
RECORDED_PROFILE="$(sed -n 's/^profile=//p' "$STATE_FILE")"
RECORDED_BUNDLE="$(sed -n 's/^bundle=//p' "$STATE_FILE")"
if [ "$RECORDED_SHA" != "$PATCH_SHA" ] || [ "$RECORDED_OWNED" != true ] ||
  [ "$RECORDED_COMPLETE" != true ] || [ "$RECORDED_PROFILE" != "$PROFILE" ] ||
  [ "$RECORDED_BUNDLE" != "$PACKAGE_NAME" ]; then
  echo "uninstall: this setup does not own the exact complete new Host patch for profile $PROFILE" >&2
  exit 1
fi
if ! git -C "$CHECKOUT" apply --check --reverse "$PATCH"; then
  echo "uninstall: owned new Host patch drifted; refusing blind reversal" >&2
  exit 1
fi

if command -v dsh >/dev/null 2>&1; then
  dsh plugin --profile "$PROFILE" remove "$PACKAGE_NAME"
elif [ -f "$CHECKOUT/apps/cli/lib/bin.js" ]; then
  node "$CHECKOUT/apps/cli/lib/bin.js" plugin --profile "$PROFILE" remove "$PACKAGE_NAME"
else
  pnpm --dir "$CHECKOUT" dsh plugin --profile "$PROFILE" remove "$PACKAGE_NAME"
fi

git -C "$CHECKOUT" apply --reverse "$PATCH"
(cd "$CHECKOUT" && ./node_modules/.bin/tsx scripts/verify-translation-pairing.ts \
  --write docs/config-catalog.md)
rm "$STATE_FILE"
echo "uninstall: removed the new bundle and exact owned new Host patch; restart dsh-web separately to activate"
