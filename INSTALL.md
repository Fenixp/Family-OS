# Configure Family OS on a clean Fedora Kinoite installation

Start with **Fedora Kinoite 45 already installed and booted**, internet access, and an administrator account. Run every terminal command below **on the Kinoite computer you’re configuring**. You don’t need CachyOS, a local Git checkout, or the private signing key.

This guide assumes the release digest and enrollment files were approved and verified beforehand. The signed rebase still checks the image against the enrolled public key on the target. For a remote setup, have someone at the computer who can reconnect you after reboot or select the previous deployment if needed.

## 1. Confirm you’re on stock Kinoite

Open Konsole and run:

```bash
hostnamectl
rpm-ostree status
df -h /var
curl -4 -I --connect-timeout 5 --max-time 10 https://ghcr.io/v2/
```

Confirm this is the intended computer and that the booted deployment is stock Kinoite, not already a Family OS container image. Check that `/var` has free space for the new deployment. An HTTP `401` from the last command confirms that the registry is reachable. If the registry is unreachable, fix connectivity before proceeding.

## 2. Get the approved enrollment files

Use the reviewed `trust.py` and approved `cosign.pub`. For the release shown in this guide, both can be downloaded from the pinned commit below. If you already have the approved files on the target, use those instead. **Do not copy or download `cosign.key`.**

```bash
mkdir -p ~/family-os-enrollment
cd ~/family-os-enrollment
commit='7353e11dea3885d753bc9b0e1b548a605d0ff42425224a5ad578f0fef02c1796'
curl -fSL "https://raw.githubusercontent.com/Fenixp/Family-OS/$commit/trust.py" -o trust.py &&
curl -fSL "https://raw.githubusercontent.com/Fenixp/Family-OS/$commit/cosign.pub" -o cosign.pub
```

If either download fails, stop. For a future release, use its approved enrollment files and digest rather than substituting whatever is currently on `main` or `testing`.

## 3. Enroll the public key and require signatures

First, make sure there is a local container policy. If `/etc/containers/policy.json` already exists, keep it. Otherwise, copy the vendor policy supplied by Fedora:

```bash
if [ ! -e /etc/containers/policy.json ]; then
  sudo mkdir -p /etc/containers &&
  sudo cp -n /usr/share/containers/policy.json /etc/containers/policy.json
fi
```

If the vendor file is missing or the copy fails, stop rather than creating a policy from scratch. Do not edit the vendor file under `/usr/share`.

From `~/family-os-enrollment`, run:

```bash
sudo python3 trust.py ghcr.io/fenixp/family-os cosign.pub
```

The helper adds the repository-specific `sigstoreSigned` rule and saves the pre-enrollment policy at `/etc/containers/policy.before-family.json`. Stop if it reports an error or conflict.

Open the **local** policy with `sudoedit /etc/containers/policy.json`. If its **top-level** `default` says `insecureAcceptAnything`, change that entry to:

```json
"default": [
  { "type": "reject" }
]
```

Leave an already restrictive default alone. Keep the existing `transports` rules, including the new `ghcr.io/fenixp/family-os` entry. The signed rebase refuses a permissive top-level default; the `reject` fallback also means unrelated container pulls without their own matching rule will be denied.

Validate the file and restore SELinux labels:

```bash
sudo python3 -m json.tool /etc/containers/policy.json >/dev/null &&
sudo restorecon -RF /etc/containers
```

## 4. Stage and boot the approved image

Use the **verified digest selected for this computer**, not the moving `testing` or `stable` tag. The command below shows the recorded Family OS digest; replace it if a different release was selected for this computer:

```bash
sudo rpm-ostree rebase \
  'ostree-image-signed:docker://ghcr.io/fenixp/family-os@sha256:8af8728029080e4d9d584d0a1a089973bfee786026240dcd698b38c5d8f37d0c'
```

If the rebase fails, stop and keep the error. Do not switch to an unverified rebase. If it succeeds:

1. Run `rpm-ostree status` and confirm the **staged** deployment has the approved digest.
2. Make sure the person at the machine is ready, then run `sudo systemctl reboot`. This will disconnect any remote session.
3. Log in and run `rpm-ostree status` again. Confirm the **booted** deployment has that same digest. Test Plasma login and networking. If the system doesn’t boot, have the person at the machine select the previous deployment from the boot menu instead of reinstalling.

## 5. Set up the daily-use account

1. In KDE **System Settings → Users**, create a standard account for daily use. Keep the administrator account separate.
2. Log in to the standard account. If using the Windows-like desktop, activate the preinstalled theme as described below. Keep Plasma’s built-in task manager and system tray. The theme does not activate automatically for any account.
3. Check that the user can open Firefox and **ONLYOFFICE Desktop Editors** from the launcher on releases that include them. Test a document, spreadsheet, presentation, and PDF in ONLYOFFICE. To make it the default for PDFs, use **Open With** on a PDF and choose ONLYOFFICE for that file type. Install any other agreed apps and verify essential peripherals. If remote support is wanted, enroll it on this machine with consent and test an attended connection and a reconnect after reboot before relying on it. Don’t put remote-access credentials into the image.
4. Leave update timers off during initial setup. This installation is pinned to a digest and will not follow a moving tag. Configure and test the signed update channel, normal-restart activation, and rollback separately before enabling automatic staging.

### Activate Windows Modern

On releases that include Windows Modern, the theme assets and Start menu are already on disk. No download, upstream installer, or `sudo` is needed. Make these choices in the account that will use the theme:

1. In **System Settings**, search for **Global Theme**. Select **Family OS Windows Modern (Light)** or **Family OS Windows Modern (Dark)** and apply **Appearance settings** only. The profile includes the Plasma style, colors, window borders, icons, and wallpaper. It does not replace the panel, lock screen, or login screen.
2. Right-click the panel, enter edit mode, and choose **Add Widgets**. Search for **Windows Modern Start Menu** and add it next to the stock launcher. Test launching a pinned app and searching for an app before removing the stock launcher. Leave the built-in task manager and system tray in place.
3. Optional: to theme Qt application widgets too, open **Kvantum Manager**, select the preinstalled `Windows-modern` theme, then select Kvantum in **System Settings → Application Style**.
4. To go back, select the stock **Breeze** global theme and apply **Appearance settings** only. If you replaced the launcher widget, add **Application Launcher** back to the panel. Test the chosen profile and Start menu after a Plasma update.

The image packages selected files from [Jeysef/KDE-Windows-Modern](https://github.com/Jeysef/KDE-Windows-Modern/tree/f7f662204d27cceb9c5844c95fa1e721d1969e01). License, attribution, and source information are installed under `/usr/share/doc/family-os/windows-modern/`.

### Ghostty and fish

On releases that include Ghostty, accounts created after booting Family OS start with fish in Ghostty. The existing login shell is unchanged. For an account created before the update, log in as that user and add `command = /usr/bin/fish` to its Ghostty config, usually `~/.config/ghostty/config.ghostty` (or `config` if it already uses that filename). The matching prompt font is `font-family = JetBrainsMono Nerd Font Mono`. Keep any unrelated settings and restart Ghostty to check the prompt and font.

### Starship prompt

On releases that include Starship, open a new interactive fish shell to see the Fedora-blue prompt. Fish uses vi keybindings by default: press **Esc** for normal mode and **i** to return to insert mode. Both defaults apply to existing and new accounts without a setup script or a change to the account's login shell. A user can override `fish_key_bindings` in their own `config.fish`.

The image prompt is `/usr/share/family-os/starship.toml`. A user's own `~/.config/starship.toml` (or `$XDG_CONFIG_HOME/starship.toml`) or explicit `STARSHIP_CONFIG` takes precedence. The Fedora badge, rounded separators, and Git and clock icons use the preinstalled **JetBrainsMono Nerd Font Mono**. In Konsole or another terminal that shows boxes in place of icons, select that font in the terminal profile.

### TeamViewer on-demand support

On releases that include **TeamViewer (On Demand)**, open it from the Plasma application menu **as the user who will receive support**. On first launch, review the vendor terms and confirm the download. The launcher fetches the official portable full client directly from TeamViewer and stores it in the user's data directory (normally `~/.local/share/family-os/teamviewer/client`). Nothing downloads at boot, no system service is installed, and the launcher does not need `sudo`.

To keep it on the panel, find **TeamViewer (On Demand)** in the application launcher, right-click it, and choose **Pin to Task Manager**. Pin this entry rather than the running TeamViewer window so it opens through the on-demand launcher.

Test a real attended connection from a separate computer while the user is logged in. Confirm the user can approve screen sharing and that the helper can both see and control the desktop. Quit TeamViewer when done. Do not rely on unattended or pre-login access. If the menu launcher fails, run `family-teamviewer` in Konsole to read the error.

The portable client is cached separately from OS updates. To fetch a fresh copy, quit TeamViewer, move the `client` directory aside, and launch again. Keep the old directory if you need its settings. The signed OS image contains the launcher, not the vendor binary or any device credentials.
