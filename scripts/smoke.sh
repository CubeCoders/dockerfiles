#!/bin/bash

set -euo pipefail

USAGE="usage: smoke.sh <image> <dockerfile> [wine_build] [wine_target]"
IMAGE="${1:?$USAGE}"
DOCKERFILE="${2:?$USAGE}"
# $3 (wine build) is accepted for build-images.sh's call convention; the v2 checks don't use it.
WINE_TARGET="${4:-}"
RUNTIME="${SMOKE_RUNTIME:-docker}"

die() { echo "smoke: $*" >&2; exit 1; }

# Bash run inside the image, after the checks every image shares.
checks() {
  case "$1" in
    base/Dockerfile)
      echo "locale -a | grep -qi '^en_US\.utf8\$' && git --version && jq --version && xvfb-run --help >/dev/null" ;;
    java/Dockerfile)
      echo "java -version && javac -version" ;;
    python/Dockerfile|python/Dockerfile.all)
      echo "python3 -c 'import ssl, sqlite3, ctypes, lzma, bz2' && pip3 --version" \
           "&& /usr/bin/python3 -m venv /tmp/v && /tmp/v/bin/python -c 'import socket'" ;;
    mono/Dockerfile)
      echo "mono --version && mcs --version" ;;
    wine/Dockerfile.common)
      echo "cabextract --version" ;;
    wine/Dockerfile)
      echo "wine --version | grep -E \"^wine-\${SMOKE_WINE_TARGET:-[0-9]+}\\.\"" \
           "&& grep -qa /dev/ntsync /opt/wine-*/bin/wineserver" \
           "&& test ! -e /opt/wine-*/lib/wine/i386-unix" \
           "&& test -d /opt/wine-*/lib/wine/i386-windows" \
           "&& test -e /usr/bin/wine64" \
           "&& { { WINEPREFIX=/tmp/s1 WINEARCH=win32 wineboot --init 2>&1 || true; } | grep -q 'not supported in wow64 mode'; }" ;;
    apps/postgresql/Dockerfile)
      echo "gcc --version && bison --version" ;;
    apps/redis/Dockerfile)
      echo "/opt/rust-bin/rustc --version && cmake --version && test -f /ampstart.d/redis.sh" ;;
    *)
      return 1 ;;
  esac
}

extra="$(checks "$DOCKERFILE")" || die "no checks defined for '${DOCKERFILE}'"

"$RUNTIME" run --rm --entrypoint bash -e SMOKE_WINE_TARGET="$WINE_TARGET" "$IMAGE" -c "
  set -euo pipefail
  tini --version
  gosu nobody true
  bash -n /ampstart.sh
  if id ubuntu >/dev/null 2>&1; then echo 'uid 1000 still belongs to ubuntu' >&2; exit 1; fi
  ${extra}
" </dev/null || die "the checks failed inside ${IMAGE}"
