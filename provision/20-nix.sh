#!/usr/bin/env bash
set -eux -o pipefail

# Install nix via the Determinate Systems installer.
#
# Why Determinate: the upstream nixos.org/nix/install refuses to run under
# SELinux Enforcing (common on Fedora). The Determinate installer ships an
# SELinux policy module for nix, so it works out-of-the-box on Fedora/RHEL.
#
# Idempotent: if nix is already present, skip the install step.

if ! command -v nix >/dev/null 2>&1 && [ ! -e /nix/receipt.json ]; then
  curl -fsSL https://install.determinate.systems/nix | \
    sh -s -- install linux --no-confirm --init systemd
fi

# Enable flakes + nix-command at the user level. Home-manager activation will
# run under these settings.
mkdir -p "$HOME/.config/nix"
cat > "$HOME/.config/nix/nix.conf" <<'EOF'
experimental-features = nix-command flakes
EOF
