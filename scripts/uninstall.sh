#!/usr/bin/env bash
# Remove the selected profile policy and reverse only an exact setup-owned Host contribution.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
: "${DSH_CHECKOUT:?set DSH_CHECKOUT explicitly}" "${DSH_HOME:?set DSH_HOME explicitly}" "${DSH_PROFILE:?set DSH_PROFILE explicitly}"

case "${1:---check}" in
  --check)
    node "$ROOT/scripts/profile.mjs" inspect
    node "$ROOT/scripts/host-patch.mjs" --remove-check
    echo 'trusted-network-web: profile and exact removal state checked without changes.'
    ;;
  --remove)
    node "$ROOT/scripts/profile.mjs" inspect
    OWNED="$(node "$ROOT/scripts/host-patch.mjs" --owner)"
    node "$ROOT/scripts/profile.mjs" remove --remove
    node "$ROOT/scripts/host-patch.mjs" --remove
    if [ "$OWNED" = true ]; then node "$ROOT/scripts/build-host.mjs"; fi
    echo 'trusted-network-web: profile policy removed; setup-owned source and affected artifacts were restored when applicable. Activation remains separate.'
    ;;
  *)
    echo 'usage: uninstall.sh [--check|--remove]' >&2
    exit 2
    ;;
esac
