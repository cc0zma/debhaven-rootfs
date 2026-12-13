# Native binaries

Built by `.github/workflows/natives.yml`; each script writes its output to `$OUT` (default `./out`).

| Binary | Source | Pinned | Licence |
|---|---|---|---|
| `libinitd.so` (initd) | https://github.com/EdwardLab/initd + `initd-trixie.patch` (https://github.com/DesktopECHO/trixie.apk @ cd370b88e5e581dc4fe7969d48c2a18b9b158967, `tools/initd/initd-trixie.patch`, GPL-3.0) + `initd-debhaven.patch` | a19238fd4399d5aee2a98c6080801547ce835d49 | GPL-3.0 |
| `libsystemctl.so` (initd client, same source and patches) | as initd | as initd | GPL-3.0 |
| `libproot.so`, `libproot-loader.so` | https://github.com/termux/proot (recipe: termux-packages `proot`) | 313522956f1b189a231ae26e06b345c323eb8f44 (v5.1.107.105) | GPL-2.0-or-later |
| talloc (static, linked into proot) | https://www.samba.org/ftp/talloc/ (recipe: termux-packages `libtalloc`) | 2.5.0, sha256 in `build-proot.sh` | LGPL-3.0-or-later |
| `libbusybox.so` | Debian trixie `busybox-static` arm64 .deb | 1:1.37.0-6+b9, sha256 in `fetch-busybox.sh` | GPL-2.0-only |

Each release also carries `debhaven-natives-sources.tar.xz`: the corresponding source for every binary above (busybox Debian source files, proot and initd pinned trees with both initd patches, talloc tarball), built from the same pinned inputs and listed in `SHA256SUMS`. Licence texts are inside those sources.

`initd-debhaven.patch` stamps log lines with local ISO-8601 time and adds `NRestarts` to `systemctl show`.
