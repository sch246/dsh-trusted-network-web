# dsh-trusted-network-web

Installation and maintenance start at [STATE](.intent/state/STATE.md), including target drift, ownership, removal and evidence limits.

Deployment package for a reverse-proxied DeepSeek Harness Web entry whose callers are admitted by an independently enforced trusted network policy. It removes the Harness launch-token and browser-cookie challenge only after Connection's page, HTTP, and WebSocket Host, Origin, and Fetch Metadata checks, explicitly grants remote settings read-write access without classifying the browser as loopback, and gives the Gateway heartbeat enough time for the observed reverse-proxy path and reconnect snapshots. Network admission remains outside the package; Tailscale, UFW, iptables, and nginx are evidence for the current machine, not package prerequisites.

The package contributes a late `connection` Bundle row and owns the alpha.2 Harness Host seam in `patches/deepseek-harness.patch`. `scripts/setup.sh` records its exact digest and ownership as `dsh-trusted-network-web.patch-state` in the Harness Git directory. Setup regenerates the config catalog and its translation-pairing record from the composed Host, builds the Host contracts, typechecks the affected Host and Client faces, and builds the four affected browser bundles; generated pairing metadata is not part of the static patch. It does not run behavior tests. Uninstall refuses to reverse a missing, foreign, or drifted patch.

The alpha.1 and alpha.2 patches target different Host baselines, so setup does not attempt a cross-baseline source migration. `patches/deepseek-harness.alpha1.patch` is retained only so the current uninstall can safely remove an exact owned alpha.1 installation before the Host checkout moves to alpha.2. The former `@dsh-external/dsh-tailscale-web` identity is no longer an alpha.2 package responsibility.

For an existing alpha.1 installation, use the updated package in this order:

```bash
DSH_CHECKOUT=/root/deepseek-harness DSH_PROFILE=web bash scripts/uninstall.sh
# Update the Harness checkout to the alpha.2 baseline separately.
DSH_CHECKOUT=/root/deepseek-harness DSH_PROFILE=web bash scripts/setup.sh
```

```bash
DSH_CHECKOUT=/root/deepseek-harness DSH_PROFILE=web bash scripts/setup.sh
systemctl restart dsh-web
```

Use `scripts/uninstall.sh` for conservative removal. The scripts never restart the service themselves and never modify nginx, systemd, firewall, or Tailscale configuration.
