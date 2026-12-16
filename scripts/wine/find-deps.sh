#!/bin/sh

set -eu

BUILD="${1:-stable}"
WINE_DIST="${WINE_DIST:-trixie}"

# Helper: print Inst package names (sans wine metas), sorted unique
_print_inst() {
  awk '
    $1=="Inst" {
      pkg=$2; sub(/\).*$/,"",pkg)   # trim trailing ")..."
      # Drop wine meta/self packages
      if (pkg ~ /^(wine(|32|64)|winehq|wine-(devel|staging|stable))(:|$)/) next
      gsub(/[[:space:]]+/,"",pkg)
      print pkg
    }
  ' | sort -u
}

# Media, scanner, camera, capture, smart card, printing, GUI and video-accel libraries a server never loads;
# get-wine-debs.sh builds Wine without them. Marked installed in the simulated status so apt skips their trees.
WINE_DENY="libavcodec61 libavformat61 libavutil59 libgstreamer1.0-0 libgstreamer-plugins-base1.0-0
  libsane1 libgphoto2-6t64 libgphoto2-port12t64 libpcap0.8t64 libpcap0.8 libpcsclite1 libcups2t64 libcups2
  libodbc2 libv4l-0t64 libv4l-0 libcapi20-3t64 libcapi20-3 libgtk-3-0t64 libgtk-3-0 libva2 libva-drm2 libva-x11-2
  libasound2-plugins libdecor-0-plugin-1-gtk"

case "${BUILD}" in
  stable|devel|staging)
    WINE_BRANCH="${BUILD}"
    WINE_BUILD="$(apt-cache policy "winehq-${BUILD}" | awk '$1=="Candidate:"{print $2}')"
    ;;

  *-stable)
    WINE_BRANCH="stable"
    MAJOR="${BUILD%%-*}"

    WINE_LINK="${WINE_LINK:-https://dl.winehq.org/wine-builds/debian/pool/main/w/wine/}"
    WINE_BUILD="$(
      curl -fsSL "${WINE_LINK}" \
      | grep -oE "wine-${WINE_BRANCH}-amd64_[0-9][0-9.]*~${WINE_DIST}(-[0-9]+)?_amd64\.deb" \
      | sed -E "s/^wine-${WINE_BRANCH}-amd64_([0-9.]+~${WINE_DIST}(-[0-9]+)?)_amd64\.deb$/\1/" \
      | awk -F. -v m="${MAJOR}" '$1==m' \
      | sort -V | tail -1
    )"
    ;;

  *)
    echo "Unknown build: ${BUILD}" >&2
    exit 1
    ;;
esac
if [ -z "${WINE_BUILD}" ]; then
  echo "Failed to resolve WINE_BUILD for ${BUILD} (dist=${WINE_DIST})." >&2
  exit 2
fi

STATUS=/tmp/dpkg.status.empty
: > "$STATUS"
for p in ${WINE_DENY}; do
  printf 'Package: %s\nStatus: install ok installed\nArchitecture: amd64\nMulti-Arch: same\nVersion: 99:0\n\n' "$p" >> "$STATUS"
done

# WoW64 build: no i386 libraries. WineHQ's wine-${BRANCH} still Depends on its i386 package; the amd64 package carries the library Depends.
PKGS="wine-${WINE_BRANCH}-amd64=${WINE_BUILD}"
ARCHS="amd64"
# Linked by our source rebuild (get-wine-debs.sh) but not by WineHQ's binaries, whose Depends this reads.
PKGS="${PKGS} libusb-1.0-0 libxkbregistry0 ocl-icd-libopencl1"

# Wine dlopens GL/EGL/Vulkan without declaring them; GTK and VA-API used to bring them in.
APTARCH=""
for a in ${ARCHS}; do
  APTARCH="${APTARCH} -o APT::Architectures=${a}"
  for p in libgl1 libglx-mesa0 libgl1-mesa-dri libegl1 libegl-mesa0 libvulkan1 mesa-vulkan-drivers; do
    PKGS="${PKGS} ${p}:${a}"
  done
done

# shellcheck disable=SC2086
SIM="$(apt-get -s install -y -o Dir::State::status="$STATUS" -o APT::Install-Recommends=1 ${APTARCH} ${PKGS})" \
  || { echo "apt-get could not resolve Wine ${BUILD}'s dependencies" >&2; exit 1; }
DEPS="$(printf '%s\n' "$SIM" | _print_inst)"
[ -n "$DEPS" ] || { echo "apt-get resolved no dependencies for Wine ${BUILD}" >&2; exit 1; }
printf '%s\n' "$DEPS"
