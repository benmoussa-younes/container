# Container

Ansible roles that install a rootless Podman engine on Debian, write a site's Quadlet declarations and ship the minimal base image those declarations run on.

## Why

- One rootless engine owned by a non-root login account: packages, `containers.conf`, `registries.conf` and `policy.json`, a read-only root, bounded pids and nofile, `crun`, the distribution's seccomp profile and an image policy limited to the declared registries.
- Subordinate IDs are planned from `/etc/subuid` and `/etc/subgid`; overlaps and unusable ranges are refused and the mapping is read back from the kernel.
- Quadlet declarations (`container`, `volume`, `network`, `pod`, `image`, `build`, `kube`, templates and drop-ins) are written to the account's generator directory and read back; a hardening drop-in carries `NoNewPrivileges=true` and units that relax it are refused.
- A reproducible base image pinned by digest, with a locked root, one non-root account and no setuid bit.
- A capability, not an edition: it reads `container_host_edition` (`server` or `workstation`) and writes no identity.
- Shipped as the collection `benmoussa.container`.
- Cgroup delegation uses Debian's `/usr/lib/systemd/system/user@.service` for `cpu memory pids`; the host-scope override is `Delegate=pids memory cpu cpuset io`.

## Get started

Prerequisites:

- A Debian 13 (trixie) target with SSH access.
- `ansible-core` 2.20 or later, below 2.23, on the controller.
- The `scripts` interpreter installed at `/usr/bin/scripts` on the target.
- A privilege-escalation password; no account holds `NOPASSWD`. The target's host key is in `known_hosts`.

Verify the release checksums and install the collection tarball:

```sh
sha256sum -c SHA256SUMS
ansible-galaxy collection install benmoussa-container-0.4.0.tar.gz
```

Or install from the signed tag:

```sh
ansible-galaxy collection install \
  git+https://github.com/benmoussa-younes/container.git,v0.4.0
```

Create a site inventory declaring `account_name`, `container_host_edition`, `podman_registries` and `quadlet_units` (the source archive carries an example under `inventories/example/`), then run:

```sh
ansible-playbook -i inventories/site/hosts.yml \
  benmoussa.container.site --check --diff -K
ansible-playbook -i inventories/site/hosts.yml \
  benmoussa.container.site -K
```

Roles: `account` creates the engine's login account, `podman` installs the rootless engine and its configuration, and `quadlet` writes the site's declarations and hardening drop-in. `playbooks/site.yml` runs them in that order, each opt-in with `account_enabled`, `podman_enabled` and `quadlet_enabled`.

Build the base image from `images/base`:

```sh
podman build --timestamp "$SOURCE_DATE_EPOCH" \
  --build-arg VERSION="$(cat VERSION)" \
  --build-arg REVISION="$(git rev-parse HEAD)" \
  --build-arg CREATED="$(git show -s --format=%cI HEAD)" \
  -t localhost/benmoussa/container:test images/base
```

## Help

- Security policy: [SECURITY.md](SECURITY.md)
- Licence: [LICENSE](LICENSE) (`AGPL-3.0-or-later`; documentation `CC-BY-SA-4.0`)
- Changes: [CHANGELOG.md](CHANGELOG.md)

## Contributing

- Fork-only: external contributions are not accepted; unsolicited pull requests and patches may be closed without review. Forks are welcome under the licence.
- Workflow: [CONTRIBUTING.md](CONTRIBUTING.md).
- Security reports: [SECURITY.md](SECURITY.md), never a public issue.

## Maintainers

- Younes BENMOUSSA; maintained as is by one author with no support contract, service level or warranty beyond the licence.
