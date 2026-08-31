# dsh-tailscale-web

Machine-local deployment package for `dsh.sch246.top`. It disables the DeepSeek Harness browser-cookie challenge only after Connection's Host, Origin, and Fetch Metadata checks. Network admission remains owned by the host firewall, Tailscale, and nginx; nginx proxies only to the loopback Harness listener.

The package contributes a late `connection` Bundle row and owns the compatible Harness Host seam in `patches/deepseek-harness.patch`. `scripts/setup.sh` records the exact patch digest and ownership in the Harness Git directory. Uninstall refuses to reverse a missing, foreign, or drifted patch.

```bash
DSH_CHECKOUT=/root/deepseek-harness DSH_PROFILE=web bash scripts/setup.sh
systemctl restart dsh-web
```

Use `scripts/uninstall.sh` for conservative removal. The scripts never restart the service themselves.
