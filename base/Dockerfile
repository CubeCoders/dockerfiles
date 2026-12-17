# Base image for AMP containers; distro and package names are set per tag by images.json

ARG         BASE_IMAGE="debian:trixie-slim"
FROM        ${BASE_IMAGE}

LABEL       org.opencontainers.image.source="https://github.com/CubeCoders/dockerfiles"
LABEL       org.opencontainers.image.licenses=MIT

ENV         DEBIAN_FRONTEND="noninteractive"

ARG         TARGETARCH

# CI passes the ISO week, so this layer rebuilds weekly and picks up distro security updates
ARG         REFRESH

# Per-distro package names, set per tag by images.json
ARG         T64="t64"
ARG         LIBICU="libicu76"
ARG         LEGACY_NCURSES=""

# Update base packages and install dependencies
RUN         set -eux; \
            # Free uid/gid 1000 for amp on Ubuntu (else the host amp uid resolves to "ubuntu")
            if id ubuntu >/dev/null 2>&1; then userdel -r ubuntu; fi; \
            mkdir -p /usr/share/man/man1; \
            apt-get update; \
            apt-get upgrade -o APT::Keep-Downloaded-Packages="false" -y; \
            apt-get install -o APT::Keep-Downloaded-Packages="false" -y --no-install-recommends \
                ca-certificates netbase curl wget tar unzip xz-utils bzip2 \
                coreutils procps iproute2 iputils-ping socat jq git git-lfs gnupg tmux dbus \
                tini tzdata locales gosu \
                libssl3${T64} libcurl4${T64} libsqlite3-0 libzstd1 libsdl2-2.0-0 libsdl1.2debian libfontconfig1 ${LIBICU} \
                # Required for Proton
                python3 \
                # Required for Core Keeper
                xvfb xauth libxi6 libxtst6 \
                # Required for Valheim crossplay (and variously some others)
                libc6 libatomic1 libpulse0 libpulse-mainloop-glib0 \
                # Required for BeamMP
                liblua5.3-0 \
                # Required for Eco
                libgdiplus \
                # Required for Pavlov VR (and variously some others)
                libc++1 libc++abi1 libunwind8 libgcc-s1; \
            \
            case "$TARGETARCH" in \
                amd64) \
                    dpkg --add-architecture i386; \
                    LEGACY=""; for p in ${LEGACY_NCURSES}; do LEGACY="${LEGACY} ${p}:i386"; done; \
                    apt-get update; \
                    apt-get install -o APT::Keep-Downloaded-Packages="false" -y --no-install-recommends \
                        # Required for steamcmd
                        libgcc-s1:i386 \
                        # Others
                        libstdc++6:i386 zlib1g:i386 libbz2-1.0:i386 libcurl4${T64}:i386 libcurl3${T64}-gnutls:i386 \
                        libncurses6:i386 libtinfo6:i386 libfreetype6:i386 libfontconfig1:i386 libsdl2-2.0-0:i386 libssl3${T64}:i386 ${LEGACY}; \
                    ;; \
                \
                arm64) \
                    dpkg --add-architecture armhf; \
                    # Ubuntu 26.04+ serves arm64 from archive.ubuntu.com, which has no armhf; armhf stays on ports
                    if grep -qs '^URIs: http://archive.ubuntu.com' /etc/apt/sources.list.d/ubuntu.sources; then \
                        sed -i '/^Types:/a Architectures: arm64' /etc/apt/sources.list.d/ubuntu.sources; \
                        sed -e 's/^Architectures: arm64/Architectures: armhf/' -e 's#^URIs: .*#URIs: http://ports.ubuntu.com/ubuntu-ports/#' \
                            /etc/apt/sources.list.d/ubuntu.sources > /etc/apt/sources.list.d/ubuntu-ports.sources; \
                    fi; \
                    LEGACY=""; for p in ${LEGACY_NCURSES}; do LEGACY="${LEGACY} ${p}:armhf"; done; \
                    apt-get update; \
                    apt-get install -o APT::Keep-Downloaded-Packages="false" -y --no-install-recommends \
                        # Required for steamcmd
                        libgcc-s1:armhf \
                        # Others
                        libstdc++6:armhf zlib1g:armhf libbz2-1.0:armhf libcurl4${T64}:armhf libcurl3${T64}-gnutls:armhf \
                        libncurses6:armhf libtinfo6:armhf libsdl2-2.0-0:armhf libssl3${T64}:armhf ${LEGACY}; \
                    \
                    # Add box86/box64
                    install -d -m 0755 /etc/apt/keyrings; \
                    wget -qO /tmp/apt.key "https://pi-apps-coders.github.io/box86-debs/KEY.gpg"; \
                    [ "$(gpg --show-keys --with-colons /tmp/apt.key | awk -F: '$1=="pub"{p=1;next} p&&$1=="fpr"{print $10;p=0}')" = "32F9ECBF8E64E9C22F95AEB34DBE689F87D192A5" ] \
                        || { echo "Unexpected signing key at https://pi-apps-coders.github.io/box86-debs/KEY.gpg" >&2; exit 1; }; \
                    gpg --dearmor -o /etc/apt/keyrings/box86-archive-keyring.gpg /tmp/apt.key; \
                    rm -rf /tmp/apt.key /root/.gnupg; \
                    printf "Types: deb\nURIs: https://Pi-Apps-Coders.github.io/box86-debs/debian\nSuites: ./\nSigned-By: /etc/apt/keyrings/box86-archive-keyring.gpg" | tee /etc/apt/sources.list.d/box86.sources >/dev/null; \
                    wget -qO /tmp/apt.key "https://pi-apps-coders.github.io/box64-debs/KEY.gpg"; \
                    [ "$(gpg --show-keys --with-colons /tmp/apt.key | awk -F: '$1=="pub"{p=1;next} p&&$1=="fpr"{print $10;p=0}')" = "32F9ECBF8E64E9C22F95AEB34DBE689F87D192A5" ] \
                        || { echo "Unexpected signing key at https://pi-apps-coders.github.io/box64-debs/KEY.gpg" >&2; exit 1; }; \
                    gpg --dearmor -o /etc/apt/keyrings/box64-archive-keyring.gpg /tmp/apt.key; \
                    rm -rf /tmp/apt.key /root/.gnupg; \
                    printf "Types: deb\nURIs: https://Pi-Apps-Coders.github.io/box64-debs/debian\nSuites: ./\nSigned-By: /etc/apt/keyrings/box64-archive-keyring.gpg" | tee /etc/apt/sources.list.d/box64.sources >/dev/null; \
                    apt-get update; \
                    apt-get install -o APT::Keep-Downloaded-Packages="false" -y --no-install-recommends \
                        box86-generic-arm:armhf box64-generic-arm; \
                    ;; \
            esac; \
            \
            # Set up locales
            sed -i '/en_US.UTF-8/s/^# //g' /etc/locale.gen; \
            locale-gen; \
            \
            apt-get clean; \
            rm -rf /var/lib/apt/lists/*

ENV         LANG="en_US.UTF-8" LANGUAGE="en_US:en" LC_ALL="en_US.UTF-8"

STOPSIGNAL  SIGINT

COPY        ./scripts/base/ampstart.sh /ampstart.sh
RUN         chmod +x /ampstart.sh
ENTRYPOINT  ["/usr/bin/tini", "--", "/ampstart.sh"]
CMD         []
