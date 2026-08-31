# dsh-trusted-network-web state

Status: locally realized for the trusted network Web entry on 2026-08-31.

## Intent

Allow users admitted by an independently enforced trusted network policy to open a reverse-proxied DeepSeek Harness Web entry without a second browser token and, when configured explicitly, manage Host settings from that remote page. Preserve Connection's Host, Origin, and Fetch Metadata checks so disabling the cookie does not disable DNS-rebinding and cross-site request defenses.

## Realization ownership

- This package owns the `authMode` and explicit remote settings access Host configuration, their focused tests and documentation, the `web` profile Bundle rows, setup/uninstall procedures, and the exact compatibility patch.
- The deployment's private network, reverse proxy, firewall, and loopback-only `dsh-web` listener remain authorities outside this package. Tailscale, UFW, iptables, and nginx are the current realization, not package prerequisites.
- Setup records the patch digest and ownership in the Git-private `dsh-trusted-network-web.patch-state` receipt. An exact owned `dsh-tailscale-web.patch-state` installation migrates through the frozen old-to-new Host delta and old-package removal; the two receipt identities never coexist. Uninstall reverses only an exact new owned patch that still reverse-applies.
- The Harness checkout keeps the patch as uncommitted local work.

## Acceptance

- `dsh.sch246.top` resolves to the host Tailscale address and nginx proxies it to `127.0.0.1:3082`.
- The composed `web` profile contains `connection.config.authMode: none`, `connection.config.remoteSettingsAccess: read-write`, and preserves `ctx.webRuntime.trustedHosts`.
- Bare index, HTTP API, and WebSocket requests admitted by the trust checks do not require a cookie.
- Untrusted Host, mismatched Origin, and cross-site Fetch Metadata remain 403.
- Remote settings remain unavailable by default; the explicit policy grants read-write persistence without changing `isLoopback` or Host ownership.
- The Settings Plugins page reports a localized unavailable state when its terminal client plane is absent, preserves its idle/loading and ready-empty states, and retains stale cards after a refresh failure.

## Constraints

- Do not expose the trusted network listener outside the independently enforced admission policy while `authMode: none` or remote settings read-write access is active.
- Do not publish or push this package without explicit authority.
- Restarting `dsh-web` is a separate deployment action.
