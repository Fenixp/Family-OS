FROM ghcr.io/ublue-os/kinoite-main:45
COPY config/ghostty/copr.repo /etc/yum.repos.d/family-ghostty.repo
RUN dnf5 -y install git-core kvantum aurorae fish ghostty neovim tar xz && \
    dnf5 clean all && \
    rm /etc/yum.repos.d/family-ghostty.repo
COPY config/ghostty/config.ghostty /etc/skel/.config/ghostty/config.ghostty
COPY config/starship/install.sh /tmp/family-install-starship.sh
RUN bash /tmp/family-install-starship.sh && rm /tmp/family-install-starship.sh
COPY config/starship/starship.toml /usr/share/family-os/starship.toml
COPY config/starship/family-os-starship.fish /usr/share/fish/vendor_conf.d/family-os-starship.fish
COPY config/teamviewer/family-teamviewer.sh /usr/bin/family-teamviewer
COPY config/teamviewer/org.familyos.TeamViewer.desktop /usr/share/applications/org.familyos.TeamViewer.desktop
COPY config/windows-modern/install.sh /tmp/family-install-windows-modern.sh
RUN bash /tmp/family-install-windows-modern.sh && rm /tmp/family-install-windows-modern.sh
COPY units/ /usr/lib/systemd/system/
RUN set -eu; chmod 0755 /usr/bin/family-teamviewer; \
    bash -n /usr/bin/family-teamviewer; \
    fish -n /usr/share/fish/vendor_conf.d/family-os-starship.fish; \
    STARSHIP_CONFIG=/usr/share/family-os/starship.toml starship prompt | grep -q Fedora; \
    for bin in bootc flatpak plasmashell ghostty fish starship nvim curl flock tar xz; do command -v "$bin"; done; \
    test -s /usr/lib/systemd/system/family-update.timer; \
    bootc container lint
