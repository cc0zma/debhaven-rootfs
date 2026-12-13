#!/bin/bash
# Builds proot (GPL-2.0-or-later) and its loader for aarch64-linux-android29
# with the NDK, talloc (LGPL-3.0-or-later) linked statically. Follows
# termux-packages' `proot` and `libtalloc` recipes. Needs ANDROID_NDK_ROOT,
# make, python3, curl. Outputs $OUT/libproot.so and $OUT/libproot-loader.so.
set -euo pipefail

PROOT_REPO="https://github.com/termux/proot"
PROOT_COMMIT="313522956f1b189a231ae26e06b345c323eb8f44" # v5.1.107.105
PROOT_VERSION="5.1.107.105"
TALLOC_VERSION="2.5.0"
TALLOC_SHA256="912afa237510ae542a7733998eb18a12bcda35ab6729c8e2ddb43e8d0ebab007"

: "${ANDROID_NDK_ROOT:?set ANDROID_NDK_ROOT}"
bin="${ANDROID_NDK_ROOT}/toolchains/llvm/prebuilt/linux-x86_64/bin"
export CC="${bin}/aarch64-linux-android29-clang"
export AR="${bin}/llvm-ar" STRIP="${bin}/llvm-strip" OBJCOPY="${bin}/llvm-objcopy" OBJDUMP="${bin}/llvm-objdump"
export RANLIB="${bin}/llvm-ranlib" READELF="${bin}/llvm-readelf"
# proot's makefile calls plain `readelf` for the loader; give it the NDK one
shim="$(mktemp -d)"
ln -s "${READELF}" "${shim}/readelf"
export PATH="${shim}:${PATH}"

out="$(mkdir -p "${OUT:-out}" && cd "${OUT:-out}" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "${work}" "${shim}"' EXIT

# --- talloc, static
curl -fsSL --retry 3 -o "${work}/talloc.tgz" "https://www.samba.org/ftp/talloc/talloc-${TALLOC_VERSION}.tar.gz"
echo "${TALLOC_SHA256}  ${work}/talloc.tgz" | sha256sum -c -
tar -xzf "${work}/talloc.tgz" -C "${work}"
cd "${work}/talloc-${TALLOC_VERSION}"
cat > cross-answers.txt <<'EOF'
Checking uname sysname type: "Linux"
Checking uname machine type: "dontcare"
Checking uname release type: "dontcare"
Checking uname version type: "dontcare"
Checking simple C program: OK
building library support: OK
Checking for large file support: OK
Checking for -D_FILE_OFFSET_BITS=64: OK
Checking for WORDS_BIGENDIAN: OK
Checking for C99 vsnprintf: OK
Checking for HAVE_SECURE_MKSTEMP: OK
rpath library support: OK
-Wl,--version-script support: FAIL
Checking correct behavior of strtoll: OK
Checking correct behavior of strptime: OK
Checking for HAVE_IFACE_GETIFADDRS: OK
Checking for HAVE_IFACE_IFCONF: OK
Checking for HAVE_IFACE_IFREQ: OK
Checking getconf LFS_CFLAGS: OK
Checking for large file support without additional flags: OK
Checking for working strptime: OK
Checking for HAVE_SHARED_MMAP: OK
Checking for HAVE_MREMAP: OK
Checking for HAVE_INCOHERENT_MMAP: OK
Checking getconf large file support flags work: OK
EOF
./configure --prefix="${work}/prefix" --disable-rpath --disable-python \
    --cross-compile --cross-answers=cross-answers.txt
make -j"$(nproc)"
mkdir -p "${work}/prefix/lib" "${work}/prefix/include"
# talloc.o needs the rep_* helpers from lib/replace
(cd bin/default && find . -name "*.o" ! -name "*testsuite*" ! -path "./testsuite*" -print0 | xargs -0 "${AR}" rcu "${work}/prefix/lib/libtalloc.a")
cp talloc.h "${work}/prefix/include/"

mkdir -p "${out}/sources/proot"
cp "${work}/talloc.tgz" "${out}/sources/proot/talloc-${TALLOC_VERSION}.tar.gz"

# --- proot
cd "${work}"
git init -q proot
cd proot
git fetch -q --depth 1 "${PROOT_REPO}" "${PROOT_COMMIT}"
git checkout -q FETCH_HEAD
git archive --format=tar.gz -o "${out}/sources/proot/proot-${PROOT_COMMIT}.tar.gz" HEAD
# The loader path is unused: the app sets PROOT_LOADER to libproot-loader.so.
# CPPFLAGS/LDFLAGS go in the environment: the makefile appends to them with +=.
export CPPFLAGS="-DARG_MAX=131072 -DVERSION=\\\"${PROOT_VERSION}\\\" -I${work}/prefix/include"
# 16 KB pages: Android 15+ devices may map with 16 KiB alignment
export LDFLAGS="-L${work}/prefix/lib -Wl,-z,max-page-size=16384"
export LOADER_LDFLAGS="-Wl,-z,max-page-size=16384"
# shortcut: upstream misses <string.h> in one file, clang >= 16 makes that an error
export CFLAGS="-Wno-error=implicit-function-declaration"
make -C src -j"$(nproc)" proot PROOT_UNBUNDLE_LOADER=/nonexistent
"${STRIP}" -o "${out}/libproot.so" src/proot
"${STRIP}" -o "${out}/libproot-loader.so" src/loader/loader
