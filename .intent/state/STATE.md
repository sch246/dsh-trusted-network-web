# dsh-trusted-network-web state

Status: alpha.2 draft with recorded setup and heartbeat investigation, but incomplete acceptance through the real Tailscale and nginx entry. The September 2 pairing-drift log establishes an installation event and its repair requirement; it does not establish complete current deployment acceptance. The alpha.1 realization lock and installation receipt are historical evidence, not active or candidate realizations of this revision.

## Map entry

Use the [installation and maintenance route](#installation-and-maintenance-route) and [removal route](#removal-and-partial-installation) for the selected deployment. The existing protocol 0.2 selection remains unchanged.

## Workspace operations

The repository root is a private development workspace; `packages/dsh-trusted-network-web/` is the sole installable package. The npm name, package version, Bundle identity and public exports remain independent of other repositories. Source, build configs, tests, resources and output belong to that package; `.intent/`, Agent guidance and operation scripts stay at the repository root. There is no runtime forwarding package at the root. Self-owned code uses MIT; Host patch excerpts retain their upstream license where present.

Run the following from this repository root, with absolute paths for the selected Harness checkout and Home and one explicit profile name:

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

`setup` and `remove` default to checks; only `--install` and `--remove` write. `inspect` reads the profile manifest, lockfile and resolved package without initializing the profile or reconciling its Bundle list. This Bundle-only package has no compiler or development dependencies: build/typecheck validate package and patch inputs with Node. Host adaptation requires the selected checkout's prepared tools and runs them directly; commands do not install build dependencies.

Installation uses the built CLI at `$DSH_CHECKOUT/apps/cli/lib/bin.js` and the selected `DSH_HOME`/`DSH_PROFILE`, never an unrelated PATH CLI. It adds the absolute `packages/dsh-trusted-network-web/` path through `dsh plugin`; removal uses the same transaction. The transaction owns dependency, pnpm lockfile, resolution and Bundle changes. When the selected Host support is already prepared and its ownership has been checked, `node scripts/profile.mjs setup --install` performs only the profile transaction; `node scripts/profile.mjs remove --remove` removes only that profile policy while retaining shared Host support. After installation, `inspect` must name the selected package directory, one Bundle and a matching lock entry. After removal, dependency, resolution and Bundle must be absent; retained transitive consumers require investigation. No operation restarts a service.

For an existing root-package installation, inspect the current profile and retain its overrides, runtime data and existing Host receipt. Build the candidate, then use `setup --install` to replace the old root `link:`/`file:` coordinate with the child package through the selected CLI. Do not hand-edit only the Bundle or manifest. Update consumer-owned build aliases, scripts and paths that read the old root `src/`, `lib/` or patch locations; stable npm imports remain unchanged. A prior build or historical receipt does not establish acceptance of the changed profile. Probe changed composition in a private Home with the target package set before an authorized managed activation.

## Intent

Allow users admitted by the independently enforced trusted network to open the reverse-proxied DeepSeek Harness Web entry without a second browser credential. Preserve Host, Origin, Fetch Metadata, and equivalent request-trust checks. Grant remote settings access only through an explicit setting independent of browser authentication and network admission.

## Requirements

- `authMode: none` removes only the launch-token and browser-cookie challenge. It does not bypass or weaken request-trust rejection for the page, HTTP traffic, or WebSocket traffic.
- `remoteSettingsAccess` alone controls settings persistence for a non-loopback browser. Its default leaves remote settings unavailable; `read-write` selects Host persistence without changing locality, Host ownership, or request admission.
- Network admission remains external to this package. The current deployment uses Tailscale, host firewall policy, and nginx before a loopback-only Harness listener.
- On a reverse-proxied deployment, the Gateway Ping cadence and Pong deadline must tolerate the observed network path and reconnect opening load. The current Tailscale, DERP and nginx realization uses a 30-second heartbeat interval so a large Session opening snapshot cannot cause the default two-second deadline to terminate an otherwise recovering connection.

## Settings state matrix

| Persistence and condition | Required observable state |
|---|---|
| Memory persistence | Settings are unavailable. No Host read or write occurs, and the result is never presented as a successful empty configuration. |
| Host persistence before its first read | The state is idle and contains no successful snapshot. |
| Host persistence during its first read | The state is loading. Loading is not presented as an empty configuration. |
| Host persistence when its first read fails | The failure is visible and retryable. It does not create a successful empty snapshot. |
| Host persistence after a successful non-empty read | The state is ready and exposes the successful snapshot. |
| Host persistence after a successful empty read | The state is ready and empty, not unavailable. |
| Host persistence when a refresh fails after success | The last successful snapshot remains visible as stale data and the refresh error is exposed. |

The plugin-configuration list projects these states without changing their meaning. It remains blank while idle or loading, distinguishes unavailability and an initial retryable failure from a successful empty result, renders an empty result only after success, and retains stale cards while exposing a refresh error.

## Acceptance

- The real deployment entry resolves through Tailscale and nginx proxies it to the loopback-only Harness listener.
- The composed Web profile explicitly selects `authMode: none` and `remoteSettingsAccess: read-write` while preserving its trusted Host authorities.
- The page, HTTP requests, and WebSocket requests admitted by the trust checks do not require a launch token or browser cookie.
- The real browser remains connected while reopening the restored Session set and a long current Session; the Gateway does not enter a heartbeat-timeout reconnect loop under that observed opening load.
- Untrusted Host, mismatched Origin, and cross-site Fetch Metadata remain 403.
- Remote settings are unavailable without the explicit grant and use Host persistence with the grant, without reclassifying the browser as loopback.
- The settings and plugin-configuration views satisfy every row of the settings state matrix, including retry after an initial failure and stale-card retention with a visible refresh error.

## Installation and maintenance route

Select the actual Host checkout, Home and Web profile and inspect its revision, composed Connection/Gateway settings and Git-private ownership receipt. The current [Host patch](../../packages/dsh-trusted-network-web/patches/deepseek-harness.patch) targets alpha.2; the alpha.1 patch exists for exact historical removal. Before activating `authMode: none`, verify that the independently managed admission policy still gates every intended entry and the Harness listener remains loopback-only on this deployment. Scripts do not configure or verify nginx, firewall, Tailscale or systemd.

From this repository root, with the selected checkout's build dependencies installed:

```sh
DSH_CHECKOUT=/absolute/harness DSH_HOME=/absolute/home DSH_PROFILE=web npm run setup -- --install
```

[Setup](../../scripts/setup.sh) checks receipt identity/profile and patch applicability, records an incomplete receipt, regenerates config catalog and translation pairing, builds Host contracts and affected Client faces/bundles, adds `@dsh-external/dsh-trusted-network-web` through `dsh plugin`, then checks the composed authentication, remote-settings and heartbeat values. All three environment variables are explicit; only the selected checkout CLI performs the profile transaction. Setup without `--install` checks receipt/applicability and exits before any source or profile write. Check profile dependency/lockfile/link/Bundle agreement as well as the actual trusted Host authorities; the script's value scan is not a network-admission test.

The [Bundle](../../packages/dsh-trusted-network-web/cordis.patch.yml) overrides existing `connection` and `typert-gateway` rows; it is not another server or browser plugin. Other profile layers can override those values, so inspect final composition without silently resolving conflicting admission policies by package order. The 30000 ms heartbeat is the observed deployment choice, not a universal network requirement.

For an exact owned alpha.1 installation, run the current uninstall against that still-matching Host before changing the checkout, then install on the selected alpha.2 Host. A remaining `dsh-tailscale-web.patch-state` requires investigating the old package's migration route; current setup explicitly refuses it. Missing, foreign, incomplete or drifted evidence is not permission to force a cross-baseline patch.

On a newer Host, inspect native authentication selection, request-trust rejection, remote-settings persistence, settings read-state projection and heartbeat configuration. Reuse equivalent upstream capabilities and remove covered patch hunks; preserve every trust rejection and settings-state distinction above. Shared generated catalogs and pairing metadata come from the composed source and remain outside static patch ownership.

For a changed realization, build/typecheck the affected faces using setup's commands, then observe the real admitted reverse-proxy entry, request rejection cases, remote-settings grant/no-grant and settings matrix, including initial failure/retry and stale refresh. Reopen the restored Session set and long Session to test heartbeat recovery on the actual network. Narrow checks can support individual failure paths; successful builds and the config scan do not accept these effects. Map-only edits need JSON/link validation, not a network exercise.

## Removal and partial installation

```sh
DSH_CHECKOUT=/absolute/harness DSH_HOME=/absolute/home DSH_PROFILE=web npm run remove -- --remove
```

[Uninstall](../../scripts/uninstall.sh) requires an exact complete owned receipt, removes the Bundle, reverses the matching alpha.1 or alpha.2 source patch and regenerates config/pairing records. It does **not** rebuild reverted Host or browser artifacts: rebuild the affected faces before activating removal, following the corresponding build commands in [setup](../../scripts/setup.sh). Confirm profile resolution and Bundle absence and restored authentication/settings policy through the deployed entry; network admission remains externally owned.

If setup failed after writing `install_complete=false`, uninstall refuses that receipt. Inspect the failed phase and actual source/profile effects, resume the matching setup where possible, or prepare a scoped removal from that evidence. Do not alter the receipt to pretend the installation completed. Preserve unrelated source changes and generated contributions; if another consumer owns the same Host capability, remove this profile policy without claiming that shared capability. Restart remains an authorized deployment action; on the current managed host its command is `systemctl restart dsh-web`.

## Constraints and permissions

- Do not expose the trusted network listener outside the independently enforced admission policy while `authMode: none` or remote settings read-write access is active.
- Generated catalogs and translation-pairing records are recomputed from the composed Host. They are not static patch ownership and must not make an otherwise exact installation receipt drift immediately after setup.
- Do not publish or push this package without explicit authority.
- Restarting the deployed service is a separate authorized action.
