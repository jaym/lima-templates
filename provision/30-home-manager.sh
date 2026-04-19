#!/usr/bin/env bash
set -eux -o pipefail

# Activate home-manager against the just-rsynced ~/nix-config.
#
# The Determinate installer drops /etc/profile.d/nix.sh (and a few others
# under /nix/var/nix/profiles/default/etc/profile.d/). New login shells pick
# them up automatically, but THIS provisioning shell predates the install, so
# we need to (a) wait for nix-daemon to be up and (b) source the profile hook
# ourselves before `nix run home-manager ...` will resolve.

# (a) wait for nix-daemon.service
for _ in $(seq 1 30); do
  if systemctl is-active --quiet nix-daemon.service; then break; fi
  sleep 1
done
systemctl is-active --quiet nix-daemon.service

# (b) source the profile
for candidate in /etc/profile.d/nix.sh /etc/profile.d/nix-daemon.sh; do
  # shellcheck disable=SC1090
  [ -r "$candidate" ] && . "$candidate"
done
command -v nix >/dev/null 2>&1 || { echo "nix not on PATH after sourcing profile" >&2; exit 1; }

# Arch → home-manager profile name. aarch64 Lima VMs on Apple Silicon
# get jaym@lima-aarch64-linux; x86_64 Lima VMs (e.g. on Intel hosts) get
# jaym@lima-x86_64-linux. The consumer can override via the LIMA_HM_PROFILE
# env var in its lima YAML.
UNAME_ARCH="$(uname -m)"
case "$UNAME_ARCH" in
  aarch64) ARCH="aarch64-linux" ;;
  x86_64)  ARCH="x86_64-linux" ;;
  *)       echo "unsupported arch: $UNAME_ARCH" >&2; exit 1 ;;
esac
PROFILE="${LIMA_HM_PROFILE:-jaym@lima-$ARCH}"

# -b backup: rename any conflicting dotfiles (.zshrc etc) to *.backup instead
# of aborting. First activation on a fresh VM is the main reason this matters.
nix run home-manager/master -- switch --flake "$HOME/nix-config#$PROFILE" -b backup
