#!/bin/sh
# Cycle input: us -> es -> jp (mozc) -> us, via fcitx5 (which owns the keyboard on Wayland).
# Also sets niri's xkb layout index so bar indicators stay in sync (us=0, es=1; mozc types on us).
case "$(fcitx5-remote -n)" in
    keyboard-us) fcitx5-remote -s keyboard-es; idx=1 ;;
    keyboard-es) fcitx5-remote -s mozc;        idx=0 ;;
    *)           fcitx5-remote -s keyboard-us; idx=0 ;;
esac
niri msg action switch-layout "$idx" 2>/dev/null
