# dsh-trusted-network-web state

Status: alpha.2 draft. The clarified state awaits recomposition against the current Host and acceptance through the real Tailscale and nginx entry. The alpha.1 realization lock and installation receipt are historical evidence, not active or candidate realizations of this revision.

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

## Constraints and permissions

- Do not expose the trusted network listener outside the independently enforced admission policy while `authMode: none` or remote settings read-write access is active.
- Generated catalogs and translation-pairing records are recomputed from the composed Host. They are not static patch ownership and must not make an otherwise exact installation receipt drift immediately after setup.
- Do not publish or push this package without explicit authority.
- Restarting the deployed service is a separate authorized action.
