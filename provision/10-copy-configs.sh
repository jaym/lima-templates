#!/usr/bin/env bash
set -eux -o pipefail

# Copy nix-config and nvim-config from their read-only host mounts into the
# user's home directory. Uses POSIX cp + rm (no rsync dependency — this script
# runs BEFORE nix is installed, so we can't rely on nix-provided tools).
#
# Idempotent: a sentinel file gates re-runs. To force a re-sync:
#   ssh into the VM and `rm ~/.cache/lima-base/configs.synced`, then
#   `limactl stop && limactl start`.

SENTINEL="$HOME/.cache/lima-base/configs.synced"
if [ -e "$SENTINEL" ]; then
  echo "configs already synced (sentinel: $SENTINEL); skipping"
  exit 0
fi

mkdir -p "$HOME/nix-config" "$HOME/workspace" "$(dirname "$SENTINEL")"

# The trailing /. copies the directory contents (including dotfiles) into the
# target, rather than nesting the source dir inside the target.
cp -a /mnt/host/nix-config/. "$HOME/nix-config/"
cp -a /mnt/host/nvim-config/. "$HOME/workspace/nvim-config/"

# Scrub host-specific build artefacts and symlinks that would be broken or
# destructive on the VM side.
for target in "$HOME/nix-config" "$HOME/workspace/nvim-config"; do
  rm -rf \
    "$target/.devenv" \
    "$target/.direnv" \
    "$target/.pre-commit-config.yaml" \
    "$target/.devenv.flake.nix" \
    "$target/result" \
    "$target"/result-*
done

touch "$SENTINEL"
