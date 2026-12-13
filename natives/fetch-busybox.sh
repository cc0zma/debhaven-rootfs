#!/bin/bash
# extracts /usr/bin/busybox (GPL-2.0-only) from Debian trixie's busybox-static
# arm64 .deb into $OUT/libbusybox.so. Source: Debian source package busybox.
set -euo pipefail

# snapshot.debian.org keeps old versions; the pool drops them on update.
BASE="https://snapshot.debian.org/archive/debian/20260801T000000Z/pool/main/b/busybox"
DEB="busybox-static_1.37.0-6+b9_arm64.deb"
SHA256="c833be48abfa16bc19c4966ec93e289ff1ce5d2f1476cad3a57bd105378cd15c"
# Corresponding source (GPL-2.0-only needs it to ship with the binary).
SRC_FILES="busybox_1.37.0-6.dsc busybox_1.37.0.orig.tar.bz2 busybox_1.37.0-6.debian.tar.xz"
SRC_SHA256="3ba2c096eef0c391f744f093edbe0df7b21ab118652487cc076818e92cb57e8e  busybox_1.37.0-6.dsc
3311dff32e746499f4df0d5df04d7eb396382d7e108bb9250e7b519b837043a4  busybox_1.37.0.orig.tar.bz2
10b2cd64b41c26ae134e1cd6135b68575bbe79356c20985f35e32f32a1746c34  busybox_1.37.0-6.debian.tar.xz"

out="$(mkdir -p "${OUT:-out}" && cd "${OUT:-out}" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT

curl -fsSL --retry 3 -o "${work}/${DEB}" "${BASE}/${DEB}"
echo "${SHA256}  ${work}/${DEB}" | sha256sum -c -
dpkg-deb -x "${work}/${DEB}" "${work}/x"
install -m 755 "${work}/x/usr/bin/busybox" "${out}/libbusybox.so"

src="${out}/sources/busybox"
mkdir -p "${src}"
for f in ${SRC_FILES}; do curl -fsSL --retry 3 -o "${src}/${f}" "${BASE}/${f}"; done
(cd "${src}" && echo "${SRC_SHA256}" | sha256sum -c -)
