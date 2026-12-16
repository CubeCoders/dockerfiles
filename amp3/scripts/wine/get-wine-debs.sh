#!/bin/sh

set -eu

ARCH="${1:?usage: $0 amd64|version}"
case "${ARCH}" in amd64|version) ;; *) echo "usage: $0 amd64|version" >&2; exit 2;; esac
BRANCH="${WINE_BRANCH:-stable}"
DIST="${WINE_DIST:-trixie}"
case "${BRANCH}" in staging) SRC="wine-staging";; *) SRC="wine";; esac
LINK="https://dl.winehq.org/wine-builds/debian/pool/main/w/${SRC}/"
export DEBIAN_FRONTEND=noninteractive

resolve_version() {
  curl -fsSL "${LINK}" \
    | grep -oE "wine-${BRANCH}(-amd64)?_[0-9][0-9.]*(~rc[0-9]+)?~${DIST}(-[0-9]+)?_amd64\.deb" \
    | sed -E "s/^wine-${BRANCH}(-amd64)?_([0-9][0-9.]*(~rc[0-9]+)?~${DIST}(-[0-9]+)?)_amd64\.deb$/\2/" \
    | grep -E "^${WINE_TARGET:-[0-9]+}(\.|~|$)" \
    | sort -V | tail -1
}

require_version() {
  [ -n "$1" ] || { echo "No ${WINE_TARGET:+${WINE_TARGET}-}${BRANCH} build for ${DIST} at ${LINK}" >&2; exit 2; }
}

if [ "${ARCH}" = "version" ]; then
  v="$(resolve_version)"
  require_version "${v}"
  echo "${v}"
  exit 0
fi

apt-get update
apt-get install -y --no-install-recommends ca-certificates curl gnupg

WINE_BUILD="${WINE_BUILD:-$(resolve_version)}"
require_version "${WINE_BUILD}"
echo "Wine ${BRANCH} ${WINE_BUILD} for ${ARCH}"

install -d -m 0755 /etc/apt/keyrings
curl -fsSL -o /tmp/winehq.key https://dl.winehq.org/wine-builds/winehq.key
[ "$(gpg --show-keys --with-colons /tmp/winehq.key | awk -F: '$1=="pub"{p=1;next} p&&$1=="fpr"{print $10;p=0}')" = "D43F640145369C51D786DDEA76F1A20FF987672F" ] \
  || { echo "Unexpected signing key at https://dl.winehq.org/wine-builds/winehq.key" >&2; exit 1; }
gpg --dearmor -o /etc/apt/keyrings/winehq-archive.key /tmp/winehq.key
rm -rf /tmp/winehq.key "${HOME:-/root}/.gnupg"
printf 'Types: deb deb-src\nURIs: https://dl.winehq.org/wine-builds/debian\nSuites: %s\nComponents: main\nArchitectures: amd64\nSigned-By: /etc/apt/keyrings/winehq-archive.key\n' \
  "${DIST}" > /etc/apt/sources.list.d/winehq.sources
mkdir -p /out

if dpkg --compare-versions "${WINE_BUILD}" lt 10.15; then
  echo "Wine ${WINE_BUILD} predates NTSYNC/WoW64 support (10.15)" >&2; exit 2
fi

# The release's own linux-libc-dev predates linux/ntsync.h; backports carries a kernel that has it.
printf 'Types: deb\nURIs: http://deb.debian.org/debian\nSuites: %s-backports\nComponents: main\nSigned-By: /usr/share/keyrings/debian-archive-keyring.gpg\n' \
  "${DIST}" > /etc/apt/sources.list.d/backports.sources
# Build dependencies are purged afterwards, so the cached stage holds little more than /out.
dpkg-query -W -f='${Package}\n' | sort > /tmp/pkgs-before
apt-get update
# The toolchain WineHQ builds with ("GCC: (GNU) 14-win32" in its PE modules); only the kernel headers are newer.
apt-get install -y --no-install-recommends -t "${DIST}-backports" linux-libc-dev
# Missing from WineHQ's Build-Depends (its build root provides them); without them configure
# drops winewayland, wineusb, opencl and the C++ PE modules (icu, dmsynth) without failing.
apt-get install -y --no-install-recommends build-essential dpkg-dev fakeroot debhelper ccache \
  gcc-mingw-w64-i686-win32 g++-mingw-w64-i686-win32 gcc-mingw-w64-x86-64-win32 g++-mingw-w64-x86-64-win32 \
  libusb-1.0-0-dev ocl-icd-opencl-dev libxkbregistry-dev

mkdir -p /build && cd /build
apt-get source -o APT::Sandbox::User=root "${SRC}=${WINE_BUILD}"
cd "$(find . -mindepth 1 -maxdepth 1 -type d | head -1)"
# Docs are never built (no "make htmlpages"); their toolchain pulls in TeX and costs minutes.
sed -i '/docbook/d' debian/control
apt-get build-dep -y --no-install-recommends ./
# One 64-bit Unix build that runs 32-bit Windows code (WoW64); no i386 Unix libraries or second build.
grep -q -- '--enable-win64' debian/rules || { echo "debian/rules has no --enable-win64 to replace" >&2; exit 1; }
[ -f "debian/wine-${BRANCH}-amd64.install" ] || { echo "debian/wine-${BRANCH}-amd64.install missing" >&2; exit 1; }
sed -i 's/--enable-win64/--enable-archs=i386,x86_64/' debian/rules
echo "/opt/wine-${BRANCH}/lib/wine/i386-windows" >> "debian/wine-${BRANCH}-amd64.install"
# The i386 package is never built here; amd64 packages must not depend on it.
grep -q "wine-${BRANCH}-i386 .*\[i386 amd64\]" debian/control || { echo "debian/control has no amd64 dependency on wine-${BRANCH}-i386" >&2; exit 1; }
sed -i "s/\(wine-${BRANCH}-i386 .*\) \[i386 amd64\]/\1 [i386]/" debian/control
# Servers never use these; left out, their libraries drop out of the package's shlibs Depends (see find-deps.sh).
grep -q -- '--disable-tests' debian/rules || { echo "debian/rules has no --disable-tests to extend" >&2; exit 1; }
sed -i -e 's/--with-gstreamer//' \
  -e 's/--disable-tests/--disable-tests --without-gstreamer --without-ffmpeg --without-sane --without-gphoto --without-pcap --without-pcsclite --without-cups --without-netapi --without-v4l2 --without-capi/' debian/rules
# Hand-listed ALSA plugin pack (its codec plugin pulls in FFmpeg); sound runs through libpulse0 or is disabled.
sed -i '/^ *libasound2-plugins,/d' debian/control
# ccache (cache mounted at /ccache by wine/Dockerfile) makes rebuilds of the same source cheap.
update-ccache-symlinks
export PATH="/usr/lib/ccache:${PATH}" CCACHE_DIR=/ccache CCACHE_BASEDIR=/build CCACHE_COMPILERCHECK=content
ccache -z >/dev/null 2>&1 || true
dpkg-buildpackage -b -uc -us -j"$(nproc)"
ccache -s 2>/dev/null | grep -iE "hits|misses" || true
grep -q '^#define HAVE_LINUX_NTSYNC_H 1' include/config.h || { echo "NTSYNC not detected by configure" >&2; exit 1; }

cp ../"wine-${BRANCH}_"*.deb ../"wine-${BRANCH}-amd64_"*.deb ../"winehq-${BRANCH}_"*.deb /out/
cd / && rm -rf /build
dpkg-query -W -f='${Package}\n' | sort > /tmp/pkgs-after
# The build dependencies pull in systemd, which is essential; this stage is discarded, so it may go.
comm -13 /tmp/pkgs-before /tmp/pkgs-after | xargs -r apt-get purge -y --allow-remove-essential
apt-get clean
rm -rf /var/lib/apt/lists/* /tmp/pkgs-before /tmp/pkgs-after
