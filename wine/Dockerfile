# Wine image for AMP containers
# cubecoders/ampbase:wine-${WINE_TARGET:+${WINE_TARGET}-}${WINE_BRANCH}
# WINE_BRANCH: stable | devel | staging; WINE_TARGET: optional major version to pin (e.g. 10)
# WINE_BUILD: optional exact WineHQ version (CI passes it so cached Wine builds follow upstream releases)

ARG         AMPBASE="cubecoders/ampbase:wine-common"
ARG         WINE_DIST="trixie"

# WineHQ's source rebuilt as one WoW64 build with NTSYNC (see get-wine-debs.sh)
FROM        --platform=linux/amd64 debian:${WINE_DIST} AS debs-amd64
ARG         WINE_DIST WINE_BRANCH="stable" WINE_TARGET="" WINE_BUILD=""
COPY        scripts/wine/get-wine-debs.sh /usr/local/bin/get-wine-debs.sh
RUN         --mount=type=cache,id=wine-ccache,target=/ccache \
            sh /usr/local/bin/get-wine-debs.sh amd64

FROM        ${AMPBASE}

LABEL       org.opencontainers.image.source="https://github.com/CubeCoders/dockerfiles"
LABEL       org.opencontainers.image.licenses=MIT

ENV         DEBIAN_FRONTEND="noninteractive"

ARG         TARGETARCH
ARG         WINE_BRANCH="stable"
ARG         WINE_TARGET=""

# Install Wine (debs bind-mounted from the builder stages so they never land in a layer)
RUN         --mount=type=bind,from=debs-amd64,source=/out,target=/tmp/wine-debs/amd64 \
            set -eux; \
            ls /tmp/wine-debs/*; \
            case "${TARGETARCH}" in \
            \
                amd64) \
                    apt-get update; \
                    apt-get install -o APT::Keep-Downloaded-Packages="false" -y --no-install-recommends /tmp/wine-debs/*/*.deb; \
                    ;; \
                \
                arm64) \
                    apt-get update; \
                    xargs -ra /tmp/wine-files/wine-${WINE_TARGET:+${WINE_TARGET}-}${WINE_BRANCH}-deps-arm64.txt \
                        apt-get install -o APT::Keep-Downloaded-Packages="false" -y --no-install-recommends; \
                    \
                    # Unpack the x86 builds for box64
                    for d in /tmp/wine-debs/*/*.deb; do dpkg-deb -x "$d" /wine-installer; done; \
                    mv /wine-installer/opt/wine* /opt/wine-${WINE_BRANCH}; \
                    rm -rf /wine-installer; \
                    \
                    for file in /opt/wine-"${WINE_BRANCH}"/bin/*; do \
                        if [ -x "${file}" ]; then ln -sf "${file}" /usr/bin/"$(basename "${file}")"; fi; \
                    done; \
                    ;; \
            esac; \
            \
            # Wine 10.15+ has a single wine binary; callers that exec wine64 (e.g. Northstar's nswrap) still need the name
            [ -e /usr/bin/wine64 ] || ln -s wine /usr/bin/wine64; \
            \
            rm -rf /tmp/wine-files; \
            apt-get clean; \
            rm -rf /var/lib/apt/lists/*
