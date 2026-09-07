# Agent entry

This repository contains its semantic package at `.intent/`.

- Read `.intent/state/STATE.json`, `.intent/state/STATE.md`, and the selected protocol before changing, installing, maintaining, or uninstalling the plugin.
- LOG records decision sources, STATE is current semantic authority, and retained realization evidence cannot silently revise STATE.
- No realization is active or selected for the current alpha.2 target.

The root is a private development workspace. `packages/dsh-trusted-network-web/` owns the installable package, source, tests, resources and build output; root scripts own build/typecheck/setup/inspect/remove. Use README and STATE for executable commands. Preserve npm identities and runtime data when changing package paths.
