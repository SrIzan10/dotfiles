# dotfiles

Managed with GNU Stow. Each top-level folder is a package mirroring `$HOME`.

    cd ~/Development/dotfiles
    stow -t ~ niri noctalia foot fish starship btop yazi gtk thunar qt mimeapps nvim micro ir-emitter

Preview first with `stow -n -v -t ~ <packages>`.
Remove a package with `stow -D -t ~ <package>`.

`ly` (login screen) lives in `/etc`, so it isn't stowed: run `ly/install.sh`.
`pam` (lock screen / tty login: typed password skips howdy, empty Enter uses it) also lives in `/etc`: run `pam/install.sh`.
