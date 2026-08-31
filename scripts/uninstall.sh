#!/usr/bin/env bash
# Remove the trusted-network bundle and reverse only its exact owned Host patch.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PACKAGE_NAME='@dsh-external/dsh-trusted-network-web'
PROFILE="${DSH_PROFILE:-web}"
CHECKOUT="${DSH_CHECKOUT:-/root/deepseek-harness}"
PATCH="$ROOT/patches/deepseek-harness.patch"
ALPHA1_PATCH="$ROOT/patches/deepseek-harness.alpha1.patch"
EXPECTED_ALPHA1_PATCH_SHA='c84826b414263d3c7b11b68c985a959bdfd9ac69ceada40033f6491300cf69e1'

if [ ! -d "$CHECKOUT/packages" ] || ! git -C "$CHECKOUT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "uninstall: invalid Harness checkout: $CHECKOUT" >&2
  exit 1
fi

PATCH_SHA="$(sha256sum "$PATCH" | awk '{print $1}')"
ALPHA1_PATCH_SHA="$(sha256sum "$ALPHA1_PATCH" | awk '{print $1}')"
if [ "$ALPHA1_PATCH_SHA" != "$EXPECTED_ALPHA1_PATCH_SHA" ]; then
  echo "uninstall: frozen alpha.1 Host patch digest is invalid" >&2
  exit 1
fi
STATE_FILE="$(git -C "$CHECKOUT" rev-parse --git-path dsh-trusted-network-web.patch-state)"
if [[ "$STATE_FILE" != /* ]]; then STATE_FILE="$CHECKOUT/$STATE_FILE"; fi

if [ ! -f "$STATE_FILE" ]; then
  echo "uninstall: ownership receipt is missing; refusing to alter Harness source" >&2
  exit 1
fi
RECORDED_SHA="$(sed -n 's/^patch_sha256=//p' "$STATE_FILE")"
RECORDED_OWNED="$(sed -n 's/^patch_applied_by_setup=//p' "$STATE_FILE")"
RECORDED_COMPLETE="$(sed -n 's/^install_complete=//p' "$STATE_FILE")"
RECORDED_PROFILE="$(sed -n 's/^profile=//p' "$STATE_FILE")"
RECORDED_BUNDLE="$(sed -n 's/^bundle=//p' "$STATE_FILE")"
if [ "$RECORDED_SHA" = "$PATCH_SHA" ]; then
  OWNED_PATCH="$PATCH"
  PATCH_REVISION='alpha.2'
elif [ "$RECORDED_SHA" = "$EXPECTED_ALPHA1_PATCH_SHA" ]; then
  OWNED_PATCH="$ALPHA1_PATCH"
  PATCH_REVISION='alpha.1'
else
  echo "uninstall: receipt names an unknown Host patch digest" >&2
  exit 1
fi
if [ "$RECORDED_OWNED" != true ] || [ "$RECORDED_COMPLETE" != true ] ||
  [ "$RECORDED_PROFILE" != "$PROFILE" ] || [ "$RECORDED_BUNDLE" != "$PACKAGE_NAME" ]; then
  echo "uninstall: this setup does not own the exact complete Host patch for profile $PROFILE" >&2
  exit 1
fi
if ! git -C "$CHECKOUT" apply --check --reverse "$OWNED_PATCH"; then
  echo "uninstall: owned $PATCH_REVISION Host patch drifted; refusing blind reversal" >&2
  exit 1
fi

if command -v dsh >/dev/null 2>&1; then
  dsh plugin --profile "$PROFILE" remove "$PACKAGE_NAME"
elif [ -f "$CHECKOUT/apps/cli/lib/bin.js" ]; then
  node "$CHECKOUT/apps/cli/lib/bin.js" plugin --profile "$PROFILE" remove "$PACKAGE_NAME"
else
  pnpm --dir "$CHECKOUT" dsh plugin --profile "$PROFILE" remove "$PACKAGE_NAME"
fi

git -C "$CHECKOUT" apply --reverse "$OWNED_PATCH"
(cd "$CHECKOUT" && pnpm run gen-config-catalog)
(cd "$CHECKOUT" && pnpm run verify-translation-pairing --write docs/config-catalog.md)
rm "$STATE_FILE"
echo "uninstall: removed the bundle and exact owned $PATCH_REVISION Host patch; restart dsh-web separately to activate"
