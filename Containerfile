FROM ghcr.io/ublue-os/kinoite-main:45
COPY config/ghostty/copr.repo /etc/yum.repos.d/family-ghostty.repo
RUN dnf5 -y install git-core kvantum fish ghostty tar xz && \
    dnf5 clean all && \
    rm /etc/yum.repos.d/family-ghostty.repo
COPY config/ghostty/config.ghostty /etc/skel/.config/ghostty/config.ghostty
COPY config/teamviewer/family-teamviewer.sh /usr/bin/family-teamviewer
COPY config/teamviewer/org.familyos.TeamViewer.desktop /usr/share/applications/org.familyos.TeamViewer.desktop
COPY units/ /usr/lib/systemd/system/
RUN set -eu; chmod 0755 /usr/bin/family-teamviewer; \
    bash -n /usr/bin/family-teamviewer; \
    for bin in bootc flatpak plasmashell ghostty fish curl flock tar xz; do command -v "$bin"; done; \
    test -s /usr/lib/systemd/system/family-update.timer; \
    bootc container lint
