# Family OS • first deployment

A starter for one x86-64 PC. The workflow is self-contained. Start with an empty GitHub repository, without a second template workflow. The image uses Universal Blue Kinoite 45, Kvantum and two opt-in timers. The theme is installed in her account so you can test it separately and avoid publishing its assets. This kit does not include credentials, a bootable ISO, a VM test runner, a backup service or remote access software.

## 1   Protect Windows and verify hardware

Record the CPU, GPU and disk type in Windows Task Manager → Performance. Back up files, browser data, recovery keys and any essential software details. Test restoring a file. Boot a [Fedora KDE live USB](https://fedoraproject.org/kde/download/) in Try mode. Check graphics, Wi-Fi, sound, video calls, video playback, sleep, wake, printing and essential websites. Check any Windows-only software. A working live desktop is a first check. Test the final image separately, particularly for older NVIDIA cards or Secure Boot. Prefer a spare SSD with the Windows disk disconnected. Never choose an installer erase option on the only copy of her data.

## 2   Build from your own computer

Use Linux or WSL with Git, [GitHub CLI](https://cli.github.com/) and [Cosign](https://docs.sigstore.dev/cosign/system_config/installation/). Extract the archive and enter the directory containing Containerfile. Check that .github/workflows/image.yml is present. Use an account with two-factor authentication. Review the files before publishing. The commands below create a PUBLIC repository and upload a signing secret. Run once, from a clean directory, after choosing that visibility.

```bash
gh auth login
gh auth setup-git
git init -b main
gh repo create family-os --public --source=. --remote=origin
# Generate a new dedicated key outside the repo. Use an unused directory.
mkdir -m 700 ../family-os-signing
(cd ../family-os-signing && COSIGN_PASSWORD='' cosign generate-key-pair)
cp ../family-os-signing/cosign.pub .
gh secret set SIGNING_SECRET < ../family-os-signing/cosign.key
git add .github .gitignore .containerignore Containerfile units trust.py README.md cosign.pub
git diff --cached --stat
git commit -m "Build family desktop"
git push -u origin main
```

Keep the unpassworded private key in encrypted storage. Never put it in Git or on her PC. Restrict changes to main and the workflow. Anyone who controls signing can ship code to this PC. Use the same trusted public key from your local copy for enrollment.

Watch Actions → Family OS. The workflow checks signing prerequisites before uploading, pushes a unique `candidate-<run-id>-<attempt>` tag, and publishes `testing` only after signing and verifying that exact digest. A candidate tag alone is not proof of verification. Check the successful job summary for the exact `sha256` digest. If anything fails, stop and inspect logs before deploying. Runner storage can be tight. Package visibility is separate from repository visibility; confirm registry access for the VM before enrollment, and do not change visibility without approval.

CI images report a Family OS version in `bootc status`, such as `0.1.12+attempt.1` for workflow run 12, attempt 1. New runs increment the build number; rerunning a job increments its attempt. The Actions summary also records the source commit. Promotion keeps the same version and digest; always use the digest to verify or promote an image.

## 3   Test the signed candidate

Create a disposable UEFI x86-64 VM with 2–4 CPUs, 6–8 GB RAM if available, 80 GB dynamic disk and networking. Install [stock Fedora Kinoite 45](https://fedoraproject.org/atomic-desktops/kinoite/download/) from its ISO. Create your administrator account. Use the same process on the real PC only after the VM passes. Use the normal Kinoite installer, without layering packages.

Transfer trust.py and your original cosign.pub via trusted media. On the VM, in that directory, replace YOURNAME with the lowercase account. The helper adds a repository-specific signature requirement to the existing containers policy and saves its initial contents. Review any existing registry rules. Do not bypass signature errors.

```bash
IMAGE=ghcr.io/YOURNAME/family-os
sudo python3 trust.py "$IMAGE" cosign.pub
sudo restorecon -RF /etc/containers
rpm-ostree status
```

For a stock OSTree deployment, use the signed rebase below. If the machine already runs a bootc container deployment (bootc status shows a booted image), use the alternative instead. Run only one command. On the VM use testing. For the actual PC replace testing with stable after promotion.

```bash
sudo rpm-ostree rebase "ostree-image-signed:docker://$IMAGE:testing"
```

Alternative for an existing bootc deployment

```bash
sudo bootc switch --enforce-container-sigpolicy "$IMAGE:testing"
```

Reboot. Run sudo bootc status and compare the booted digest to the workflow summary. If testing moved, use the digest actually tested and confirm its successful build. Check the expected deployment, signature policy and working network before continuing. If signing fails, check public package visibility, the key, policy and the signature for that digest. Keep the earlier boot entry available.

## 4   Set up the desktop once

Create her standard account in System Settings → Users. Log in as her. Use the [theme project](https://github.com/Jeysef/KDE-Windows-Modern) at a specific reviewed commit. Record the full commit hash from GitHub and use the same one on the VM and PC. Inspect the installer and scripts first. These commands apply immediately in her Plasma session. Run individually without sudo and stop if asked to replace system files.

```bash
git clone https://github.com/Jeysef/KDE-Windows-Modern.git
cd KDE-Windows-Modern
git checkout --detach REPLACE_WITH_REVIEWED_COMMIT
./install.sh themes
./install.sh icons
./install.sh startmenu
```

Enter panel edit mode, add the Windows Modern Start Menu widget and test it before removing the old launcher. Keep Plasma's task manager and tray. Use a bottom panel, pin Dolphin and her browser, and check the Windows key, double-click, scaling and bookmarks. Skip all, lookfeel, icontasks, systray and greeter. They can reset the layout or require additional system components. If needed, run ./uninstall.sh --restore from the same checkout and check the panel. Keep a separate backup of her home folder. OS rollback will not restore it.

Install the applications she uses as system Flatpaks. Example from your admin account

```bash
sudo flatpak remote-add --system --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
sudo flatpak install --system flathub org.libreoffice.LibreOffice
```

The supplied timer updates installed system Flatpaks. It does not install new applications from Git or manage per-user installations.

## 5   Release and automate

Test login, panel, applications, sleep and two restarts. In Actions → Family OS → Run workflow, choose main and enter the entire tested sha256:… digest. This verifies the signature and creates stable. Confirm the summary and package. Repeat section 3 on the spare SSD with stable, then section 4. Check Secure Boot and wireless on real hardware before handover.

On the custom deployment, inspect the existing updaters before enabling the timers

```bash
systemctl list-timers --all | grep -Ei 'bootc|rpm-ostree|ublue|uupd|flatpak|update'
sudo systemctl mask --now bootc-fetch-apply-updates.timer
sudo systemctl enable --now family-update.timer family-flatpak.timer
sudo systemctl start family-update.service family-flatpak.service
systemctl list-timers 'family-*'
sudo journalctl -u family-update -u family-flatpak -n 50
sudo bootc status
```

Check for competing update jobs in Discover and systemd. Disable duplicate OS schedulers if present. The stock bootc timer can reboot automatically. Our timers stage updates after startup and daily, with randomized delay and calendar catch-up. Check the first real update in the VM. Confirm the machine stays up, then restart normally and check the booted digest. A sleeping machine needs an occasional restart.

The workflow builds at 03:17 UTC daily, on main pushes and on manual runs. Initially only testing advances. For automatic stable releases set Settings → Secrets and variables → Actions → Variables → AUTO_PROMOTE to true. This promotes immediately after build, lint, package checks and signature verification. There is NO graphical test or 48-hour delay. Keep manual promotion for changes to Plasma plugins or major Fedora versions. Delete the variable to pause automatic promotion. Avoid a concurrent scheduled promotion while testing a rollback.

## 6   Recovery and monitoring

Enable GitHub failure notifications and set an independent reminder or external check if no build succeeds for several days. GitHub may suspend scheduled public workflows after 60 days without repository activity. Inspect update logs separately on the PC. A successful build does not prove installation.

For remote assistance, enroll a private VPN such as Tailscale on the device separately. Use a restricted admin account, key-based SSH and VPN access controls. Verify access from another network with her consent. Keep enrollment credentials out of Git and the image. Updates only require outbound registry access.

If an update breaks the desktop, pause promotion and the family-update timer. Boot the previous deployment from the boot menu, or use sudo bootc rollback followed by a normal reboot if reachable. Republish a known-good signed digest through the manual workflow before re-enabling updates. Keep known-good image tags and their signatures in GHCR. Test recovery in the VM first. A machine that cannot boot or connect may need someone physically present.

References
- https://github.com/ublue-os/image-template
- https://bootc.dev/bootc/man/bootc-switch.8.html
- https://bootc.dev/bootc/man/bootc-fetch-apply-updates.service.5.html
- https://github.com/Jeysef/KDE-Windows-Modern
