#!/bin/bash
# Build every HA release from newest back to 2026.7.0 (6.x dropped: av-16.0.1
# cannot compile in the 2026.06.0 builder).
# Usage: ./build-3.sh [stages...] (default: all), e.g.
#   ./build-3.sh hacs_requirements hacs_resolve hacs_plan hacs_download hacs_wheels ha_compiled
# Exits on the first failed build with: notify "build-3 error"
# On full success: notify "build-3 success"
set -o nounset
set -o errexit
set -o pipefail
cd "$(dirname "$0")"

STAGES=("$@")
if [ "${#STAGES[@]}" -eq 0 ]; then
  STAGES=(all)
fi

VERSIONS=(
    2026.12.4
    # 2026.12.3
    # 2026.12.2
    # 2026.12.1
    # 2026.12.0
    # 2026.11.3
    # 2026.11.2
    # 2026.11.1
    # 2026.11.0
    # 2026.10.4
    # 2026.10.3
    # 2026.10.2
    # 2026.10.1
    # 2026.10.0
    # 2026.9.4
    # 2026.9.3
    # 2026.9.2
    # 2026.9.1
    # 2026.9.0
    # 2026.8.3
    # 2026.8.2
    # 2026.8.1
    # 2026.8.0
    # 2026.7.4
    # 2026.7.3
    # 2026.7.2
    # 2026.7.1
    # 2026.7.0
)

# The builds run armv7 and arm64 containers through the host's QEMU binfmt handlers. A privileged
# container booting systemd flushes them host-wide (systemd-binfmt), then every armv7 container
# dies with "exec format error": register them again from /usr/lib/binfmt.d.
binfmt_missing() {
  local arch
  for arch in arm aarch64; do
    [ "$(uname -m)" = "$arch" ] || [ -e "/proc/sys/fs/binfmt_misc/qemu-$arch" ] || echo "qemu-$arch"
  done
}
ensure_binfmt() {
  [ -n "$(binfmt_missing)" ] || return 0
  echo "binfmt handlers missing: $(binfmt_missing | xargs), restarting systemd-binfmt" >&2
  sudo -n systemctl restart systemd-binfmt || true
  [ -z "$(binfmt_missing)" ] || { echo "still missing: $(binfmt_missing | xargs) (install qemu-user-static)" >&2; return 1; }
}

TOTAL=${#VERSIONS[@]}
N=0
for VER in "${VERSIONS[@]}"; do
  N=$((N+1))
  ensure_binfmt || {
    notify "build-3 error - $VER: no qemu binfmt $N/$TOTAL"
    exit 1
  }
  HA_VERSION="$VER" HACS_TOP=100000 HACS_CHECK_INDEX=local ./build.py --wheels build-3 --python-optimize "${STAGES[@]}" || {
    notify "build-3 error - $VER failed $N/$TOTAL"
    exit 1
  }
  notify "build-3 $VER succeeded $N/$TOTAL"
done

notify "build-3 success"
