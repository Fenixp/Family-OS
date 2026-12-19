#!/usr/bin/bash
set -euo pipefail
umask 022

commit='f7f662204d27cceb9c5844c95fa1e721d1969e01'
sha256='2fd1d978e8341d61b0836dd0e9312054c4723fe434e147b9d5583cf9d509c66f'
project='https://github.com/Jeysef/KDE-Windows-Modern'
archive_url="https://codeload.github.com/Jeysef/KDE-Windows-Modern/tar.gz/$commit"
root="${DESTDIR:-/}"
share="${root%/}/usr/share"
work_dir=$(mktemp -d)
trap 'rm -rf -- "$work_dir"' EXIT

archive="$work_dir/windows-modern.tar.gz"
curl --disable --fail --silent --show-error --location \
    --proto '=https' --proto-redir '=https' \
    --retry 2 --connect-timeout 15 --max-time 120 --output "$archive" "$archive_url"
printf '%s  %s\n' "$sha256" "$archive" | sha256sum --check

src="$work_dir/source"
mkdir -- "$src"
tar -xzf "$archive" --directory "$src" --strip-components=1 --no-same-owner

copy_tree() {
    local from="$1" to="$share/$2"
    mkdir -p -- "$to"
    cp -a -- "$src/$from/." "$to/"
}

# Data only: never run the upstream installer or build its replacement plugins.
for variant in light dark; do
    title="${variant^}"
    copy_tree "aurorae/windows-modern-$variant-aurorae" \
        "aurorae/themes/windows-modern-$variant-aurorae"
    copy_tree "plasma/desktoptheme/Windows-modern-$variant" \
        "plasma/desktoptheme/Windows-modern-$variant"
    install -Dm0644 "$src/color-schemes/WindowsModern$title.colors" \
        "$share/color-schemes/WindowsModern$title.colors"
done
copy_tree Kvantum/Windows-modern Kvantum/Windows-modern
copy_tree wallpaper/Windows-modern wallpapers/Windows-modern

# These three Fluentwin icons have no explicit license in upstream attribution.
# Leave them out so the icon theme can use its existing Breeze fallback.
for icon in preferences-desktop-personal cs-cat-admin cs-cat-prefs; do
    rm -- "$src/icons/windows-modern/categories/$icon.svg"
done
copy_tree icons/windows-modern icons/windows-modern

applet='org.kde.windowsmodern.startmenu'
copy_tree "plasma/applets/$applet/contents" "plasma/plasmoids/$applet/contents"
install -Dm0644 "$src/plasma/applets/$applet/metadata.json" \
    "$share/plasma/plasmoids/$applet/metadata.json"

# Family OS profiles use only the packaged appearance components. There are
# deliberately no layout scripts, lock screens, or login-screen overrides.
for variant in light dark; do
    title="${variant^}"
    id="org.familyos.windowsmodern.$variant"
    profile="$share/plasma/look-and-feel/$id"
    mkdir -p -- "$profile/contents/previews"
    cat > "$profile/metadata.json" <<EOF
{
    "KPackageStructure": "Plasma/LookAndFeel",
    "KPlugin": {
        "Id": "$id",
        "Name": "Family OS Windows Modern ($title)",
        "Description": "Windows Modern appearance without changing the panel layout",
        "Website": "$project",
        "License": "GPL-3.0-only"
    },
    "X-KDE-fallbackPackage": "org.kde.breeze.desktop"
}
EOF
    cat > "$profile/contents/defaults" <<EOF
[kdeglobals][General]
ColorScheme=WindowsModern$title

[kdeglobals][Icons]
Theme=windows-modern

[kwinrc][org.kde.kdecoration2]
library=org.kde.kwin.aurorae
theme=__aurorae__svg__windows-modern-$variant-aurorae

[plasmarc][Theme]
name=Windows-modern-$variant

[Wallpaper]
Image=Windows-modern
EOF
    images='images'
    if [[ "$variant" == dark ]]; then images='images_dark'; fi
    ln -- "$share/wallpapers/Windows-modern/contents/$images/2560x1440.png" \
        "$profile/contents/previews/preview.png"
done

notices="$share/doc/family-os/windows-modern"
for file in LICENSE ATTRIBUTION.md AUTHORS; do
    install -Dm0644 "$src/$file" "$notices/$file"
done
printf 'Upstream source: %s/tree/%s\nSource archive: %s\nSHA-256: %s\n' \
    "$project" "$commit" "$archive_url" "$sha256" > "$notices/SOURCE.txt"
printf '%s\n' \
    'Family OS supplies appearance-only Look and Feel profiles and excludes the three Fluentwin category icons listed in ATTRIBUTION.md.' \
    >> "$notices/SOURCE.txt"
