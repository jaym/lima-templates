# lima-templates

Personal [Lima](https://lima-vm.io) base templates for reproducible Linux dev VMs on macOS (Apple Silicon), orchestrated by [nix-config](https://github.com/jaym/nix-config) via home-manager.

## What the base gives you

A fresh VM, after `vm-up`:

- `~/nix-config` and `~/workspace/nvim-config` checked out from the host (copy, not mount — avoids cross-host `.devenv`/`.direnv` symlinks).
- Nix installed via the [Determinate Systems installer](https://install.determinate.systems) (SELinux-safe, works on Fedora).
- Home-manager activated against `jaym@lima-<arch>` — zsh, neovim, git, devenv, direnv, starship, atuin, ripgrep, and everything else in my home-manager profile.

What the base explicitly does **not** do:

- Pick a distro. Consumers add `template:_images/fedora-43` (or whatever) themselves.
- Install distro packages (`dnf install …`). Consumers do that for project-specific bits like `river` / `foot` / `wl-clipboard`.
- Set a GUI / display mode. Consumers pick `vmType`, `video.display`, CPU / RAM / disk.

## Consumer usage

In your project's Lima YAML:

```yaml
minimumLimaVersion: "2.0.0"

base:
  - template:_images/fedora-43
  - template:https://raw.githubusercontent.com/jaym/lima-templates/main/base.yaml

vmType: "qemu"
cpus: 4
memory: "8GiB"
disk: "40GiB"
video:
  display: "cocoa"

mounts:
  - location: "~/workspace/myproject"
    mountPoint: "/mnt/myproject"
    writable: true
    9p:
      securityModel: "none"
      protocolVersion: "9p2000.L"

provision:
  - mode: system
    script: |
      dnf install -y <project-specific bits>
```

Lima concatenates `base:` and `provision:` lists — your project's provisioning runs AFTER home-manager activation, so `devenv`, `git`, etc. are already on PATH.

## Prereqs on the host

- [Lima](https://lima-vm.io) + QEMU (install via devenv, nix, or brew — your call).
- `~/nix-config` checked out. The base reads it read-only during provisioning.
- `~/workspace/nvim-config` checked out. Same.
- ssh-agent running on the Mac with a key authorized for your private GitHub repos. The base forwards the agent (`ssh.forwardAgent: true`) so `git pull` inside the VM uses your Mac keys.

## Env-var overrides

| Var | Default | Purpose |
|---|---|---|
| `LIMA_HM_PROFILE` | `jaym@lima-$ARCH` | Override the home-manager flake output used for activation. |

Set in a consumer's Lima YAML:

```yaml
env:
  LIMA_HM_PROFILE: "jaym@lima-aarch64-linux-proteus"
```

## Re-syncing configs after you edit on the host

The copy step is guarded by a sentinel (`~/.cache/lima-base/configs.synced`). To force a re-sync, ssh into the VM and remove it, then restart:

```sh
vm-ssh -- rm ~/.cache/lima-base/configs.synced
limactl stop proteus && limactl start proteus
```

(A polished helper — `lima-refresh-configs` or similar — belongs in home-manager, not this repo.)

## Layout

```
base.yaml                Lima skeleton — mounts, ssh, provision list.
provision/
  10-copy-configs.sh     POSIX cp -a + exclusion scrub.
  20-nix.sh              Determinate Systems installer + flakes.
  30-home-manager.sh     nix-daemon wait, arch detect, home-manager switch.
```

No secrets are ever read from the host. The base never touches `~/.ssh` (agent forwarding does the auth) or `~/.config/age`.

## License

MIT.
