#!/bin/bash
# extracts /usr/bin/busybox (GPL-2.0-only) from Debian trixie's busybox-static
# arm64 .deb into $OUT/libbusybox.so. Source: Debian source package busybox.
set -euo pipefail

DEB="busybox-static_1.37.0-6+b9_arm64.deb"
URL="https://deb.debian.org/debian/pool/main/b/busybox/${DEB}"
SHA256="c833be48abfa16bc19c4966ec93e289ff1ce5d2f1476cad3a57bd105378cd15c"

out="$(mkdir -p "${OUT:-out}" && cd "${OUT:-out}" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT

curl -fsSL --retry 3 -o "${work}/${DEB}" "${URL}"
echo "${SHA256}  ${work}/${DEB}" | sha256sum -c -
dpkg-deb -x "${work}/${DEB}" "${work}/x"
install -m 755 "${work}/x/usr/bin/busybox" "${out}/libbusybox.so"
