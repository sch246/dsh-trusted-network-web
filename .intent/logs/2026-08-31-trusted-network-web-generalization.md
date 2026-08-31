# Trusted network Web generalization and migration

The deployment capability is a trusted network Web entry, not a Tailscale-specific authentication feature. Tailscale, the host firewall, and nginx are the current network-admission realization, while Connection continues to own request trust and exposes explicit browser authentication and remote settings policies.

The package identity changes from `dsh-tailscale-web` / `@dsh-external/dsh-tailscale-web` to `dsh-trusted-network-web` / `@dsh-external/dsh-trusted-network-web`. Setup treats the old owned receipt as a migration input: it verifies the recorded old patch, upgrades the applied Host patch without first removing the shared Host seam, removes the old profile package, adds the new package, writes only the new receipt, and deletes the old receipt after the new installation is complete. Foreign or drifted receipts remain fail-closed.

Trusted remote browsers receive settings read-write access only when `remoteSettingsAccess: read-write` is selected explicitly. Loopback locality and Host ownership retain their existing meaning and are not expanded or inferred from `trustedHosts` or `authMode: none`. The bundle selects the remote settings policy because its trusted network admission controls all callers before they reach Harness.

The Host patch also gives Settings Plugins a localized unavailable state when the terminal client plane is absent. Idle and loading states remain empty, a ready empty list keeps its existing text, and a refresh failure retains stale plugin cards.
