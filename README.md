# debhaven-rootfs

Public build and release repo for [Debhaven](https://github.com/cc0zma/debhaven), an Android app for rooted phones that runs a Debian container.

## What it publishes

- `natives-*` releases: the arm64 binaries the app ships as `lib*.so` (`libinitd.so`, `libsystemctl.so`, `libproot.so`, `libproot-loader.so`, `libbusybox.so`), `SHA256SUMS`, and `debhaven-natives-sources.tar.xz` with the corresponding source. Built by `.github/workflows/natives.yml` from `natives/`; see `natives/README.md` for pins and licences.
- `rootfs-trixie-*` releases: a Debian 13 trixie arm64 base server root filesystem (packages in `rootfs/packages.txt`), its `.sha256` and package manifest. Built by `.github/workflows/rootfs.yml` with `rootfs/build.sh` (mmdebstrap from a pinned snapshot.debian.org timestamp).

Releases are created only from tags pushed to this repo.

## Licences and sources

Scripts and patches here are under GPL-3.0 (LICENSE). The binaries are third-party software under their own licences (GPL-3.0, GPL-2.0, LGPL, MIT, BSD, Apache-2.0), listed in `natives/README.md`. Natives sources ship inside each natives release. For the rootfs, package sources are on snapshot.debian.org at the timestamp given in the release notes; see also the written offer there.
