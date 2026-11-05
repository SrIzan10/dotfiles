#!/bin/sh
# Runs as root right before ly draws (start_cmd). Sets the colour palette on
# ly's own tty only (the console can't do true colour).
# Errors go to /run/ly-startup.log.
exec 2>/run/ly-startup.log

tty=$(readlink /proc/$$/fd/1)
case $tty in
    /dev/tty[0-9]*) ;;
    *) echo "stdout is $tty, not a console; skipping" >&2; exit 0 ;;
esac

# 16-colour palette: 0-7 normal, 8-15 bright
set -- \
    07090d ff5f6d 7ee0a1 ffcb6b 0b1830 c792ea 15335f c5cfdf \
    4a5468 ff8a95 a6f0c0 ffe08a 4da3ff e0b0ff 7fdcff d6ecff
i=0
for c; do
    printf '\033]P%x%s' "$i" "$c"
    i=$((i + 1))
done

exit 0
