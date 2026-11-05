#!/usr/bin/env bash
# Copy the ly theme into /etc/ly (needs sudo). Not a stow package: ly runs as
# root and reads /etc, so symlinks into $HOME are a bad idea.
#
#   ./install.sh                     install
#   sudo systemctl start ly@tty5     preview it on tty5 (ctrl+alt+f5)
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/etc/ly"

if [[ -f /etc/ly/config.ini && ! -f /etc/ly/config.ini.pre-retro ]]; then
    sudo cp -a /etc/ly/config.ini /etc/ly/config.ini.pre-retro
    echo "backed up old config to /etc/ly/config.ini.pre-retro"
fi

sudo install -Dm644 config.ini   /etc/ly/config.ini
sudo install -Dm755 startup.sh   /etc/ly/startup.sh
sudo rm -f /etc/ly/martian.psf  # leftover from an earlier version
sudo install -Dm644 lang/retro.ini /etc/ly/lang/retro.ini
echo "done. shows up next time ly starts."
