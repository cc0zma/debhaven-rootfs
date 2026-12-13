#!/bin/bash
# Builds initd and its systemctl client (arm64 -> libinitd.so, libsystemctl.so;
# amd64 -> initd-amd64, systemctl-amd64) from
# https://github.com/EdwardLab/initd (MIT; the patched binaries are distributed
# under GPL-3.0 with the MIT notice retained) at a pinned commit, with
# initd-trixie.patch (tools/initd/initd-trixie.patch of
# https://github.com/DesktopECHO/trixie.apk @ cd370b88e5e581dc4fe7969d48c2a18b9b158967,
# GPL-3.0; our fork is cc0zma/trixie.apk) and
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
# corresponding source for the release: clean pinned tree plus both patches
mkdir -p "${out}/sources/initd"
git archive --format=tar.gz -o "${out}/sources/initd/initd-${COMMIT}.tar.gz" HEAD
cp "${here}/initd-trixie.patch" "${here}/initd-debhaven.patch" "${out}/sources/initd/"
git apply "${here}/initd-trixie.patch" "${here}/initd-debhaven.patch"
# The binaries statically link github.com/google/shlex and golang.org/x/sys
# (go.mod/go.sum pin them): ship those modules, with their LICENSE files and
# vendor/modules.txt, as the rest of the corresponding source.
go mod vendor
cp -r vendor "${out}/sources/initd/vendor"
go test ./...

build() { # GOARCH output cmd
    CGO_ENABLED=0 GOOS=linux GOARCH="$1" \
        go build -trimpath -ldflags "-s -w" -o "${out}/$2" "./cmd/$3"
}
build arm64 libinitd.so initd
build amd64 initd-amd64 initd
build arm64 libsystemctl.so systemctl
build amd64 systemctl-amd64 systemctl
