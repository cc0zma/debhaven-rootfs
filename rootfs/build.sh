#!/usr/bin/env bash
# Builds the Debhaven Debian 13 (trixie) arm64 rootfs from a pinned snapshot.debian.org timestamp.
# Run as root on an arm64 Debian trixie host/container. Output: $OUT/debhaven-rootfs-<version>.tar.xz (+ .sha256, manifest).
set -euo pipefail

SNAPSHOT="20261214T000000Z"   # bump to rebuild; tag rootfs-trixie-YYYYMMDD must match its date
VERSION="trixie-${SNAPSHOT%%T*}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="$(realpath -m "${OUT:-${HERE}/../out}")"

if [[ "${1:-}" == "--print-version" ]]; then echo "${VERSION}"; exit 0; fi
[[ "$(id -u)" -eq 0 ]] || { echo "must run as root" >&2; exit 1; }

command -v mmdebstrap >/dev/null || {
  apt-get update -qq
  DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends mmdebstrap xz-utils tar
}

work="$(mktemp -d)"
trap 'rm -rf --one-file-system "${work}"' EXIT
root="${work}/rootfs"
mkdir -p "${OUT}"

SOURCE_DATE_EPOCH="$(date -u -d "${SNAPSHOT%%T*}" +%s)"
export SOURCE_DATE_EPOCH

D="http://snapshot.debian.org/archive/debian/${SNAPSHOT}/"
S="http://snapshot.debian.org/archive/debian-security/${SNAPSHOT}/"
O="[check-valid-until=no]"
mmdebstrap --mode=root --variant=minbase --architectures=arm64 \
  --include="$(paste -sd, - < <(sed 's/#.*//' "${HERE}/packages.txt" | tr -s ' \t' '\n' | grep .))" \
  trixie "${root}" \
  "deb ${O} ${D} trixie main" \
  "deb ${O} ${D} trixie-updates main" \
  "deb ${O} ${S} trixie-security main"

# Android network groups (idempotent), apt defaults.
while IFS= read -r line; do
  grep -qxF "${line}" "${root}/etc/group" || echo "${line}" >> "${root}/etc/group"
done < "${HERE}/overlay/etc/group.d-android"
install -D -m 0644 "${HERE}/overlay/etc/apt/apt.conf.d/99debhaven" "${root}/etc/apt/apt.conf.d/99debhaven"

# Manifest from the snapshot-built rootfs, before sources are rewritten.
# shellcheck disable=SC2016 # dpkg-query format, not shell
chroot "${root}" dpkg-query -W -f='${Package}\t${Version}\t${source:Package}\t${source:Version}\n' \
  > "${OUT}/debhaven-rootfs-${VERSION}.manifest.tsv"

# Installed systems follow the live Debian archives, not the snapshot.
rm -f "${root}/etc/apt/sources.list"
rm -f "${root}"/etc/apt/sources.list.d/*
cat > "${root}/etc/apt/sources.list.d/debian.sources" <<'SRC'
Types: deb
URIs: http://deb.debian.org/debian
Suites: trixie trixie-updates
Components: main
Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp

Types: deb
URIs: http://security.debian.org/debian-security
Suites: trixie-security
Components: main
Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp
SRC
# mDNS name: debhaven.local, not the phone kernel's "localhost".
sed -i 's/^#*host-name=.*/host-name=debhaven/' "${root}/etc/avahi/avahi-daemon.conf"

# Never ship identities: every install makes its own host keys and machine id at first start.
rm -f "${root}"/etc/ssh/ssh_host_* "${root}/var/lib/dbus/machine-id"
: > "${root}/etc/machine-id"

# Drop build-host state (container DNS/hostname); the app writes resolv.conf at container start.
rm -f "${root}/etc/resolv.conf"
: > "${root}/etc/resolv.conf"
echo debhaven > "${root}/etc/hostname"
printf '127.0.0.1\tlocalhost\n127.0.1.1\tdebhaven\n::1\tlocalhost ip6-localhost ip6-loopback\nff02::1\tip6-allnodes\nff02::2\tip6-allrouters\n' > "${root}/etc/hosts"
rm -rf "${root}"/var/lib/apt/lists/* "${root}"/var/cache/apt/*.bin

tarball="${OUT}/debhaven-rootfs-${VERSION}.tar.xz"
tar --sort=name --numeric-owner --xattrs --mtime="@${SOURCE_DATE_EPOCH}" -C "${root}" -cf - . \
  | xz -T0 -9 > "${tarball}"
(cd "${OUT}" && sha256sum "$(basename "${tarball}")" > "$(basename "${tarball}").sha256")
echo "${SNAPSHOT}" > "${OUT}/snapshot.txt"
echo "built ${tarball}"
