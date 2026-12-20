FROM ghcr.io/ublue-os/kinoite-main:45
COPY config/ghostty/copr.repo config/onlyoffice/install.sh /tmp/family-os-packages/
RUN install -Dm0644 /tmp/family-os-packages/copr.repo /etc/yum.repos.d/family-ghostty.repo && \
    bash /tmp/family-os-packages/install.sh git-core kvantum aurorae firefox fish ghostty neovim tar xz && \
    dnf5 clean all && \
    rm /etc/yum.repos.d/family-ghostty.repo && \
    rm -rf /tmp/family-os-packages
# Keep the package layer above reusable when only Family OS assets change.
COPY config/ /tmp/family-os-build/
COPY units/ /usr/lib/systemd/system/
RUN set -eu; bundle=/tmp/family-os-build; \
    install -Dm0644 "$bundle/ghostty/config.ghostty" /etc/skel/.config/ghostty/config.ghostty; \
    install -Dm0644 "$bundle/starship/starship.toml" /usr/share/family-os/starship.toml; \
    install -Dm0644 "$bundle/starship/family-os-starship.fish" /usr/share/fish/vendor_conf.d/family-os-starship.fish; \
    install -Dm0755 "$bundle/teamviewer/family-teamviewer.sh" /usr/bin/family-teamviewer; \
    install -Dm0644 "$bundle/teamviewer/org.familyos.TeamViewer.desktop" /usr/share/applications/org.familyos.TeamViewer.desktop; \
    echo "Installing Starship"; \
    bash "$bundle/starship/install.sh"; \
    echo "Installing Windows Modern"; \
    bash "$bundle/windows-modern/install.sh"; \
    bash -n /usr/bin/family-teamviewer; \
    fish -n /usr/share/fish/vendor_conf.d/family-os-starship.fish; \
    prompt=$(STARSHIP_CONFIG=/usr/share/family-os/starship.toml STARSHIP_CACHE="$bundle/starship-cache" starship prompt); \
    printf '%s\n' "$prompt" | grep -Fq '󰣛'; \
    test -s /usr/share/fonts/family-os/JetBrainsMonoNerdFontMono-Regular.ttf; \
    rm -rf -- "$bundle"; \
    for bin in bootc flatpak plasmashell firefox desktopeditors ghostty fish starship nvim curl flock tar xz; do command -v "$bin"; done; \
    test -s /usr/lib/systemd/system/family-update.timer; \
    bootc container lint
