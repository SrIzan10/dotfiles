# dotfiles

Managed with GNU Stow. Each top-level folder is a package mirroring `$HOME`.

    cd ~/Development/dotfiles
    stow -t ~ niri noctalia foot fish starship btop yazi gtk thunar qt mimeapps nvim micro ir-emitter bat lazygit fastfetch gamma fcitx5 wayland-ime

Preview first with `stow -n -v -t ~ <packages>`.
Remove a package with `stow -D -t ~ <package>`.

`labwc` is the desktop's floating session (Noctalia on top, niri's keys where
they make sense). Next to KDE, stow only `labwc noctalia` and the terminal
packages: leave out `gtk qt mimeapps`, which KDE manages.

`ly` (login screen) lives in `/etc`, so it isn't stowed: run `ly/install.sh`.
`pam` (lock screen / tty login: typed password skips howdy, empty Enter uses it) also lives in `/etc`: run `pam/install.sh`.

## Look

Square, flat, compact (14" panel: nothing spends pixels on decoration).
Colours come from the wallpaper via noctalia; everything else either reads
the 16 ANSI slots noctalia keeps in sync, or is a noctalia user template.

- **niri**: windows close as a Bayer-dithered fat-pixel dissolve
  (`cfg/animation.kdl`), same dither as the lock screen. Focused border is a
  screen-wide primary→tertiary gradient, unfocused windows go slightly
  frosted.
- **noctalia**: panels are glass over niri's blur, bar icons peek their
  values on hover.
- **foot**: condensed Martian (~17% more columns). fish has a transient
  starship prompt; fzf, bat (also the man pager), yazi, lazygit, btop all
  squared off and on the palette.
- **fastfetch**: the logo is the wallpaper as a dithered sixel portrait.

Generated, gitignored files (recreated by `noctalia msg templates-apply`):
`niri/.config/niri/accent.kdl` (gradient border), lazygit's `config.yml`,
plus `~/.cache/noctalia/lock-backdrop/{backdrop.png,logo.sixel}` written by
`noctalia/.config/noctalia/scripts/lock-backdrop.py`.
