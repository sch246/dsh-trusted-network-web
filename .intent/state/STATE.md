# dsh-trusted-network-web state

Status: Harness 0.1.6 draft. Source preparation is reproducible; acceptance through the real Tailscale and nginx entry remains pending. Historical alpha.1 evidence remains in Git history and is not an active or candidate realization.

## Map entry

Use the [installation and maintenance route](#installation-and-maintenance-route) to prepare a selected checkout and profile, then treat [activation evidence](#activation-evidence) as a separate operation. The selected meta-intent protocol remains revision 0.2.

## Workspace operations

The repository root is a private development workspace; `packages/dsh-trusted-network-web/` is the sole installable package. The package is Bundle-only and has no compiled runtime. Root scripts own source-patch inspection, the minimal affected Host build, profile transactions, and removal.

Run commands from this repository root with an absolute Harness checkout, an absolute private Home, and one explicit profile name:

```sh
export DSH_CHECKOUT=/absolute/harness
export DSH_HOME=/absolute/home
export DSH_PROFILE=web
npm run build
npm run setup
npm run setup -- --install
npm run inspect
npm run remove
npm run remove -- --remove
```

`build`, `setup`, and `remove` default to read-only checks. Only `setup -- --install` and `remove -- --remove` write. `inspect` reads dependency, lockfile, resolved package, Bundle, and composed policy facts without initializing the profile. No command starts an application, opens a browser, or starts, stops, or restarts a service.

Profile transactions use the selected checkout's built CLI at `$DSH_CHECKOUT/apps/cli/lib/bin.js`, never an unrelated executable from `PATH`. They preserve the profile's other dependencies, Bundle rows, lockfile entries, runtime data, and overrides. After installation, inspection must identify the package directory, exactly one Bundle, its matching lock entry, and the effective authentication, settings, and heartbeat values. After removal, the package dependency, lock entry, resolution, and Bundle must be absent.

## Intent

Allow users admitted by an independently enforced trusted network to open the reverse-proxied DeepSeek Harness Web entry without a second browser credential. Preserve Host, Origin, Fetch Metadata, and equivalent request-trust checks. Grant remote settings persistence only through an explicit policy independent of authentication, locality, and network admission.

## Requirements

- `authMode: none` removes only the launch-token and browser-cookie challenge. Page, HTTP, and WebSocket traffic still uses Connection's existing request-trust admission and returns 403 for trust rejection.
- `remoteSettingsAccess: read-write` selects Host settings persistence for a non-loopback page. Its default leaves remote settings unavailable, and the grant never changes `isLoopback`, Host ownership, authentication, or request admission.
- Network admission remains external to this package. The current deployment uses Tailscale, host firewall policy, and nginx before a loopback-only Harness listener.
- The Bundle selects Gateway's existing `websocketHeartbeatIntervalMs` at 30000 ms for the observed reverse-proxy path and reconnect opening load. The package does not implement another heartbeat.

## Settings state matrix

| Persistence and condition | Required observable state |
| --- | --- |
| Memory persistence | Settings are unavailable. No Host read or write occurs, and the result is not presented as a successful empty configuration. |
| Host persistence before its first read | The state is idle and contains no successful snapshot. |
| Host persistence during its first read | The state is loading and is not presented as empty. |
| Host persistence when its first read fails | The failure is visible and retryable and does not create a successful empty snapshot. |
| Host persistence after a successful non-empty read | The state is ready and exposes the successful snapshot. |
| Host persistence after a successful empty read | The state is ready and empty, not unavailable. |
| Host persistence when a refresh fails after success | The last successful snapshot remains visible and the refresh error is exposed. |

Plugin Manager projects the shared Settings mirror rather than owning another reader. It keeps unresolved reads blank, distinguishes unavailable settings and an initial retryable failure from a successful empty result, and retains the last configuration cards during a failed refresh.

## Host contribution

[`deepseek-harness.patch`](../../packages/dsh-trusted-network-web/patches/deepseek-harness.patch) is the sole source contribution. It is bound to official Harness `ddefc45fbc7f8e46dd73185e68295696d1297887` (`dsh-v0.1.6-alpha.2`) and extends the existing Connection, Gateway, Settings, and Plugin Manager owners. It carries no replacement trust fence, settings reader, heartbeat loop, test, test fixture, workspace lockfile, generated documentation, or translation metadata.

The Git-private receipt `dsh-trusted-network-web.patch-state` records the patch digest, checkout, official baseline, observed Host revision, transition state, and whether setup applied the source. Setup may recognize an exact contribution already present in a descendant checkout; that receipt marks it externally owned. Missing, foreign, interrupted, or drifted evidence is not permission to adopt or reverse source.

## Installation and maintenance route

Before selecting `authMode: none`, verify independently that every intended entry is admitted before Harness and that the Harness listener is not directly exposed. The scripts do not inspect or configure Tailscale, firewall policy, nginx, or service management.

`npm run setup` checks the package inputs, exact patch forward or reverse applicability, receipt consistency when present, and current profile state. It does not write source, artifacts, receipts, or profile files.

`npm run setup -- --install` performs these preparation steps:

1. Apply the patch only to the exact official baseline, or recognize the exact contribution already present in a descendant checkout.
2. Record or verify the attributable receipt.
3. Typecheck and build only Connection's Host and Client faces plus the affected Gateway, Settings, and Plugin Manager Client faces. Required official baseline artifacts must already be prepared; setup does not replace that prerequisite with a complete Host build.
4. Add `@dsh-external/dsh-trusted-network-web` through the selected CLI and verify dependency, lockfile, resolved path, Bundle count, and effective `authMode`, `remoteSettingsAccess`, and heartbeat values.

Setup does not run documentation synchronization, translation writers, the complete Host TypeScript build, the complete Host tsdown build, behavior tests, an application cold start, or browser checks. On success it reports: source, affected build artifacts, and profile composition are ready; cold-start and browser behavior require separate activation verification.

The Bundle overrides the existing `connection` and `typert-gateway` rows. Other profile layers can override those values, so effective composition is verified after installation. The 30000 ms heartbeat is a deployment setting, not a general network default.

## Removal and partial installation

`npm run remove` checks profile and receipt state without writing. `npm run remove -- --remove` preflights exact receipt and reverse applicability, removes the profile package through the selected CLI, and reverses source only when the receipt says setup applied it. An externally owned contribution remains. When source is reversed, the same affected packages are rebuilt; activation remains separate.

An interrupted receipt preserves the last attempted transition. Resume the matching setup or removal after inspecting source and profile state; do not edit the receipt to manufacture completion. The package does not support cross-baseline removal of historical patches.

## Activation evidence

Preparation does not establish these effects. After an independently authorized activation, verify them through the real deployment entry:

- Tailscale and nginx admit intended callers while direct or untrusted entry remains unavailable.
- The page, HTTP API, and WebSocket accept admitted traffic without a token or cookie, while untrusted Host, mismatched Origin, and cross-site Fetch Metadata remain 403.
- Remote settings are unavailable without the grant and use Host persistence with it, without changing locality.
- Plugin Manager satisfies every settings-state row, including initial retry and stale-card retention with a visible refresh error.
- The browser remains connected while reopening the restored Session set and a long current Session, without a heartbeat-timeout reconnect loop.

## Constraints and permissions

- Do not expose a credential-free listener outside independently enforced admission.
- Do not publish or push this package without explicit authority.
- Application or service activation is separate authorization and is never inferred from installation.
