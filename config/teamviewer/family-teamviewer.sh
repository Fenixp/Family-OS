#!/usr/bin/bash
set -euo pipefail
umask 077

fail() {
    printf 'TeamViewer setup: %s\n' "$*" >&2
    exit 1
}

[[ "$EUID" != 0 ]] || fail 'Run this from your Plasma account, not with sudo.'
[[ "$(uname -m)" == x86_64 ]] || fail 'This launcher is for x86-64 only.'

url='https://download.teamviewer.com/download/linux/teamviewer_amd64.tar.xz'
data_dir="${XDG_DATA_HOME:-$HOME/.local/share}/family-os/teamviewer"
client_dir="$data_dir/client"

mkdir -p -- "$data_dir"
exec 9>"$data_dir/setup.lock"
flock -n 9 || fail 'Another TeamViewer setup is already running.'

if [[ ! -x "$client_dir/teamviewer" ]]; then
    if [[ -e "$client_dir" || -L "$client_dir" ]]; then
        fail "Existing client is incomplete. Move $client_dir aside and retry."
    fi

    printf '%s\n' \
        'First launch: download the portable Linux client directly from TeamViewer (about 140 MB).' \
        'No system package, boot service, or unattended access will be configured.' \
        'Review the TeamViewer terms before downloading: https://www.teamviewer.com/en/legal/eula/'
    read -r -p 'Download and open TeamViewer now? [y/N] ' consent || exit 0
    case "$consent" in
        [yY]|[yY][eE][sS]) ;;
        *) exit 0 ;;
    esac

    work_dir=$(mktemp -d -- "$data_dir/.download.XXXXXX")
    trap 'rm -rf -- "$work_dir"' EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM
    effective_url=$(curl --disable --fail --show-error --location \
        --proto '=https' --proto-redir '=https' --max-redirs 5 \
        --connect-timeout 15 --max-time 600 --max-filesize 300000000 \
        --output "$work_dir/teamviewer.tar.xz" --write-out '%{url_effective}' "$url") ||
        fail 'Download failed. Nothing was installed; retry when online.'
    case "$effective_url" in
        https://download.teamviewer.com/*|https://dl.teamviewer.com/*) ;;
        *) fail 'Download ended outside the expected TeamViewer hosts.' ;;
    esac

    mkdir -- "$work_dir/client"
    tar -xJf "$work_dir/teamviewer.tar.xz" --directory "$work_dir/client" \
        --strip-components=1 --no-same-owner --no-same-permissions ||
        fail 'Could not extract the official archive.'
    [[ -f "$work_dir/client/teamviewer" && -x "$work_dir/client/teamviewer" ]] ||
        fail 'The archive does not contain the expected TeamViewer launcher.'
    mv -T -- "$work_dir/client" "$client_dir"
    rm -rf -- "$work_dir"
    trap - EXIT INT TERM
fi

flock -u 9
exec 9>&-
cd -- "$client_dir"
exec ./teamviewer
