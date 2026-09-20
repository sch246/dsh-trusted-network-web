#!/usr/bin/env bash
# Prepare the exact Harness source, affected artifacts, and selected profile; activation is separate.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
: "${DSH_CHECKOUT:?set DSH_CHECKOUT explicitly}" "${DSH_HOME:?set DSH_HOME explicitly}" "${DSH_PROFILE:?set DSH_PROFILE explicitly}"

case "${1:---check}" in
  --check)
    node "$ROOT/scripts/build.mjs" --check
    node "$ROOT/scripts/profile.mjs" inspect
    echo 'trusted-network-web: source and profile state checked without changes.'
    ;;
  --install)
    node "$ROOT/scripts/profile.mjs" inspect
    node "$ROOT/scripts/host-patch.mjs" --apply
    node "$ROOT/scripts/build-host.mjs"
    node "$ROOT/scripts/profile.mjs" setup --install
    echo 'trusted-network-web: source, affected build artifacts, and profile composition are ready; cold-start and browser behavior require separate activation verification.'
    ;;
  *)
    echo 'usage: setup.sh [--check|--install]' >&2
    exit 2
    ;;
esac
