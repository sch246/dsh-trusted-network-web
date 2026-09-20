# dsh-trusted-network-web workspace

This repository keeps its independent Git history and intent map. The installable plugin is [packages/dsh-trusted-network-web](packages/dsh-trusted-network-web/README.md); the root is a private development workspace. Begin with [STATE](.intent/state/STATE.md) for effects, target prerequisites, data preservation and Host patch ownership.

Set `DSH_CHECKOUT`, `DSH_HOME` and `DSH_PROFILE` explicitly for profile operations. This Bundle has no compiled runtime or build dependencies. Build and typecheck validate its files and the current Host contribution's applicability or exact presence in the selected checkout. Setup requires that checkout's prepared build tools; commands never install them automatically.

| Entry from this root | Effect |
| --- | --- |
| `npm run build` | Validate Bundle inputs and exact Host patch state; requires `DSH_CHECKOUT`. |
| `npm run typecheck` | Check Bundle inputs and Host patch applicability; this package has no compiler program. |
| `npm run setup` | Check exact Host source state and the selected profile without writing. |
| `npm run setup -- --install` | Prepare exact Host source, affected artifacts, and the profile; do not activate an application. |
| `npm run inspect` | Read dependency, lockfile, resolved path and Bundle state without changing the profile. |
| `npm run remove` | Check profile and attributable receipt removal state without writing. |
| `npm run remove -- --remove` | Remove the profile package and only setup-owned Host source; do not activate an application. |

The root is not a plugin coordinate. Migrate existing root links with the setup transaction after preparing the child package; update external source/build aliases in their owning repositories. Package versions, npm identities, exports and feature data remain independent. No script restarts a service. Self-owned code is MIT; any `patches/LICENSE` retains the Host excerpts' original MIT notice.
