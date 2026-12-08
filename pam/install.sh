#!/usr/bin/env bash
# Install the PAM login stack (password skips howdy). Needs sudo. Not a stow
# package: PAM files must be root-owned, so no symlinks into $HOME.
#
#   ./install.sh
#
# Keep a root shell open (sudo -s) while testing, in case login breaks.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

if [[ ! -f /etc/pam.d/login.pre-dotfiles ]]; then
    sudo cp -a /etc/pam.d/login /etc/pam.d/login.pre-dotfiles
    echo "backed up old stack to /etc/pam.d/login.pre-dotfiles"
fi

sudo install -Dm755 -o root -g root usr/local/lib/pam-has-password /usr/local/lib/pam-has-password
sudo install -Dm644 -o root -g root etc/pam.d/login /etc/pam.d/login
echo "done. lock and try both: type the password, or press Enter for howdy."
