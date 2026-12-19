#!/usr/bin/bash
set -euo pipefail

version='1.28.0'
license_sha256='2587580d0ec4ddc43d1534745a19ffeec0b63186497c2ed4bc36832da91b13e2'
arch=$(uname -m)
case "$arch" in
    x86_64) sha256='fbb1a6b10f148b0cc7a174601430d0f29b80df2a115f2ab2cfc3b1c744df0e04' ;;
    aarch64) sha256='d29296faadd11db877086492dca0a3e8bb042ddaf9c3501323102a35ea20a499' ;;
    *) printf 'No pinned Starship release for %s\n' "$arch" >&2; exit 1 ;;
esac

work_dir=$(mktemp -d)
trap 'rm -rf -- "$work_dir"' EXIT
cd -- "$work_dir"

fetch() {
    curl --disable --fail --silent --show-error --location \
        --proto '=https' --proto-redir '=https' \
        --retry 2 --connect-timeout 15 --max-time 120 --output "$1" "$2"
}

fetch starship.tar.gz "https://github.com/starship/starship/releases/download/v$version/starship-$arch-unknown-linux-musl.tar.gz"
fetch LICENSE "https://raw.githubusercontent.com/starship/starship/v$version/LICENSE"
printf '%s  starship.tar.gz\n%s  LICENSE\n' "$sha256" "$license_sha256" | sha256sum --check
tar -xzf starship.tar.gz starship
install -Dm0755 starship /usr/bin/starship
install -Dm0644 LICENSE /usr/share/licenses/starship/LICENSE
