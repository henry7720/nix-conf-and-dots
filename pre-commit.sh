#!/usr/bin/env bash
# Copy to .git/hooks/pre-commit and run: chmod +x .git/hooks/pre-commit
set -euo pipefail

repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"

nix fmt -- --ci --excludes '**/hardware-configuration.nix'

for host in nixos-yoga k8s-host1 k8s-host3; do
  echo "Evaluating $host..."
  nix eval --raw ".#nixosConfigurations.${host}.config.system.build.toplevel.drvPath" >/dev/null
done
