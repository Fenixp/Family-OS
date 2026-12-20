#!/usr/bin/bash
set -euo pipefail

version='10.0.0'
arch=$(uname -m)
case "$arch" in
    x86_64) sha256='2572599736765cef388f9a16aa8e89706919e2421c67d3b2db180c18db49c6bf' ;;
    aarch64) sha256='8f0ee26a27166f51a657ce5a3acc597c8aa67895dcf5b4d2f5d703d9b26e9565' ;;
    *) printf 'No pinned ONLYOFFICE RPM for %s\n' "$arch" >&2; exit 1 ;;
esac

project='https://github.com/ONLYOFFICE/DesktopEditors'
work_dir=$(mktemp -d)
trap 'rm -rf -- "$work_dir"' EXIT

rpm="$work_dir/onlyoffice-desktopeditors.$arch.rpm"
url="$project/releases/download/v$version/onlyoffice-desktopeditors.$arch.rpm"
echo "Downloading ONLYOFFICE Desktop Editors $version"
curl --disable --fail --silent --show-error --location \
    --proto '=https' --proto-redir '=https' \
    --retry 2 --connect-timeout 15 --max-time 600 --output "$rpm" "$url"
printf '%s  %s\n' "$sha256" "$rpm" | sha256sum --check

# UBlue's /opt points into persistent /var. Keep the application itself in the
# image, not in mutable state that won't be replaced on a bootc update.
mkdir -p /var/opt
if [[ "$(realpath /opt)" != /var/opt ]]; then
    echo 'Unexpected base-image /opt layout; review ONLYOFFICE packaging.' >&2
    exit 1
fi
dnf5 -y install "$@" "$rpm"
mkdir -p /usr/lib/opt
test ! -e /usr/lib/opt/onlyoffice
mv -T /var/opt/onlyoffice /usr/lib/opt/onlyoffice

cat > /usr/lib/tmpfiles.d/family-onlyoffice.conf <<'EOF'
d /var/opt 0755 root root - -
L /var/opt/onlyoffice - - - - /usr/lib/opt/onlyoffice
EOF
systemd-tmpfiles --create /usr/lib/tmpfiles.d/family-onlyoffice.conf
test -x /usr/bin/desktopeditors
test -s /usr/share/applications/onlyoffice-desktopeditors.desktop

printf 'Upstream release and corresponding source: %s/releases/tag/v%s\nPackage: %s\nSHA-256: %s\n' \
    "$project" "$version" "$url" "$sha256" \
    > /usr/share/doc/onlyoffice-desktopeditors/family-os-source.txt
