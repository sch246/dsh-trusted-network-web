# dsh-tailscale-web state

Status: locally realized for the Tailscale-only reverse proxy on 2026-08-31.

## Intent

Allow users admitted by the host's Tailscale firewall policy to open `dsh.sch246.top` without a second DeepSeek Harness browser token. Preserve Connection's Host, Origin, and Fetch Metadata checks so disabling the cookie does not disable DNS-rebinding and cross-site request defenses.

## Realization ownership

- This package owns the `authMode` Host seam, its focused tests and documentation, the `web` profile Bundle row, setup/uninstall procedures, and the exact compatibility patch.
- nginx, UFW, iptables, Tailscale configuration, and the loopback-only `dsh-web` listener remain deployment authorities outside this package.
- Setup records the patch digest and ownership in a Git-private receipt. Uninstall reverses only an exact owned patch that still reverse-applies.
- The Harness checkout keeps the patch as uncommitted local work.

## Acceptance

- `dsh.sch246.top` resolves to the host Tailscale address and nginx proxies it to `127.0.0.1:3082`.
- The composed `web` profile contains `connection.config.authMode: none` and preserves `ctx.webRuntime.trustedHosts`.
- Bare index, HTTP API, and WebSocket requests admitted by the trust checks do not require a cookie.
- Untrusted Host, mismatched Origin, and cross-site Fetch Metadata remain 403.

## Constraints

- Do not expose the nginx listener outside Tailscale while `authMode: none` is active.
- Do not publish or push this package without explicit authority.
- Restarting `dsh-web` is a separate deployment action.
