# dsh-trusted-network-web

Deployment package for a reverse-proxied DeepSeek Harness Web entry whose callers are admitted by an independently enforced trusted network policy. It disables the Harness browser-cookie challenge only after Connection's Host, Origin, and Fetch Metadata checks and explicitly grants remote settings read-write access. Network admission remains outside the package; Tailscale, UFW, iptables, and nginx are evidence for the current machine, not package prerequisites.

The package contributes a late `connection` Bundle row and owns the compatible Harness Host seam in `patches/deepseek-harness.patch`. `scripts/setup.sh` records its exact digest and ownership as `dsh-trusted-network-web.patch-state` in the Harness Git directory. Uninstall refuses to reverse a missing, foreign, or drifted patch.

Setup also migrates an exact installation of the former `@dsh-external/dsh-tailscale-web` identity. It verifies the frozen old patch and receipt, applies only the old-to-new Host delta, replaces the old profile package with this package, and leaves only the new receipt. Foreign, incomplete, or drifted old installations fail closed.

```bash
DSH_CHECKOUT=/root/deepseek-harness DSH_PROFILE=web bash scripts/setup.sh
systemctl restart dsh-web
```

Use `scripts/uninstall.sh` for conservative removal. The scripts never restart the service themselves.
