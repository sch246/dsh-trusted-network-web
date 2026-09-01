# Reverse-proxy WebSocket heartbeat evidence

Date: 2026-09-01

## Report and observations

After the alpha.2 deployment restored the formal Session Home, the user reported that Harness repeatedly displayed “连接中”. The browser console showed recurring Connection retries and WebSockets closed before establishment.

Read-only probes established that the Node service and nginx HTTP path remained responsive. Real WebSocket upgrades succeeded, but the user's established Edge connections repeatedly transferred roughly 1.4–1.5 MB before closing. The currently open long Session contributed about 1.28 MB in its `session.follow` opening snapshot. Temporary server instrumentation then established the repeated sequence `pong timeout` followed by abnormal WebSocket close code `1006` while five logical streams were active.

Harness alpha.2 uses `websocketHeartbeatIntervalMs` as both Ping cadence and Pong deadline, with a two-second default. Its Gateway documentation requires deployments whose network or event loop can pause longer than the interval to raise the value. The current Tailscale, DERP and nginx path plus the reconnect opening snapshots can exceed that two-second deadline, so the Host terminates a healthy recovering connection and forces the same snapshots to restart.

## Deployment decision

- The trusted-network Web bundle configures the Gateway heartbeat interval to 30 seconds for this reverse-proxied deployment.
- The interval remains an explicit deployment setting rather than a Host source modification or a claim that every network needs 30 seconds.
- Acceptance requires the real Edge entry to remain connected through the restored Session opening load without recurring heartbeat timeouts or Connection retries.
- Temporary diagnostic logging is not part of the realization and must be removed after the cause is confirmed.
