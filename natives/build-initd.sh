#!/bin/bash
# Builds initd and its systemctl client (arm64 -> libinitd.so, libsystemctl.so;
# amd64 -> initd-amd64, systemctl-amd64) from
# https://github.com/EdwardLab/initd (GPL-3.0) at a pinned commit, with
# initd-trixie.patch (from Trixie.apk @ cd370b8, GPL-3.0) and
# initd-debhaven.patch applied. Needs git and Go >= 1.24.3.
set -euo pipefail

REPO="https://github.com/EdwardLab/initd"
COMMIT="a19238fd4399d5aee2a98c6080801547ce835d49"

here="$(cd "$(dirname "$0")" && pwd)"
out="$(mkdir -p "${OUT:-out}" && cd "${OUT:-out}" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT

git clone -q "${REPO}" "${work}/initd"
cd "${work}/initd"
git checkout -q "${COMMIT}"
git apply "${here}/initd-trixie.patch" "${here}/initd-debhaven.patch"

build() { # GOARCH output cmd
    CGO_ENABLED=0 GOOS=linux GOARCH="$1" \
        go build -trimpath -ldflags "-s -w" -o "${out}/$2" "./cmd/$3"
}
build arm64 libinitd.so initd
build amd64 initd-amd64 initd
build arm64 libsystemctl.so systemctl
build amd64 systemctl-amd64 systemctl
