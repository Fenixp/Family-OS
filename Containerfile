FROM ghcr.io/ublue-os/kinoite-main:45
RUN dnf5 -y install git-core kvantum && dnf5 clean all
COPY units/ /usr/lib/systemd/system/
RUN set -eu; for bin in bootc flatpak plasmashell; do command -v "$bin"; done; \
    test -s /usr/lib/systemd/system/family-update.timer; \
    bootc container lint
