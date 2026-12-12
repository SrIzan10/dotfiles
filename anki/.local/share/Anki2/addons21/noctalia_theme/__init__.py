# Noctalia theme for Anki: every UI colour from the wallpaper palette, square
# corners like the rest of the desktop. The palette is written by noctalia's
# user template "anki" (noctalia/.config/noctalia/config.toml) to
# ~/.cache/noctalia/anki-colors.json; this file is watched, so a wallpaper
# change recolours Anki while it is open.
#
# Anki keeps its colours as {"light": ..., "dark": ...} dicts in aqt.colors.
# Both get the same value, so light/dark mode no longer matters. Qt widgets
# read those dicts; web views (deck list, reviewer, editor, options, stats)
# get the same values as CSS variables appended to their standard CSS.

import json
import os

from aqt import colors, gui_hooks, mw
from aqt.qt import QFileSystemWatcher
from aqt.theme import theme_manager
from aqt.webview import AnkiWebView

PALETTE = os.path.expanduser("~/.cache/noctalia/anki-colors.json")

# Anki colour -> noctalia (Material) role
ROLES = {
    "FG": "on_surface",
    "FG_SUBTLE": "on_surface_variant",
    "FG_DISABLED": "outline",
    "FG_FAINT": "outline_variant",
    "FG_LINK": "primary",
    "CANVAS": "surface",
    "CANVAS_ELEVATED": "surface_container",
    "CANVAS_INSET": "surface_container_lowest",
    "CANVAS_OVERLAY": "surface_container_high",
    "CANVAS_CODE": "surface_container_lowest",
    "BORDER": "outline_variant",
    "BORDER_SUBTLE": "surface_container_highest",
    "BORDER_STRONG": "outline",
    "BORDER_FOCUS": "primary",
    "BUTTON_BG": "surface_container_high",
    "BUTTON_GRADIENT_START": "surface_container_high",
    "BUTTON_GRADIENT_END": "surface_container_high",
    "BUTTON_HOVER_BORDER": "primary",
    "BUTTON_DISABLED": "surface_container",
    "BUTTON_PRIMARY_BG": "primary_container",
    "BUTTON_PRIMARY_GRADIENT_START": "primary_container",
    "BUTTON_PRIMARY_GRADIENT_END": "primary_container",
    "BUTTON_PRIMARY_DISABLED": "surface_container_high",
    "SCROLLBAR_BG": "surface_container_highest",
    "SCROLLBAR_BG_HOVER": "outline_variant",
    "SCROLLBAR_BG_ACTIVE": "outline",
    "ACCENT_CARD": "primary",
    "ACCENT_NOTE": "secondary",
    "ACCENT_DANGER": "error",
    "STATE_NEW": "primary",
    "STATE_LEARN": "error",
    "STATE_REVIEW": "tertiary",
    "STATE_BURIED": "outline",
    "STATE_SUSPENDED": "secondary_container",
    "STATE_MARKED": "tertiary_container",
    "HIGHLIGHT_BG": "primary_container",
    "HIGHLIGHT_FG": "on_primary_container",
    "SELECTED_BG": "secondary_container",
    "SELECTED_FG": "on_secondary_container",
}

_css = ""


def _load() -> bool:
    """Read the palette into aqt.colors and rebuild the web CSS. False if missing."""
    global _css
    try:
        with open(PALETTE) as f:
            palette = json.load(f)
    except (OSError, ValueError):
        return False

    css_vars = []
    for name, role in ROLES.items():
        value = palette.get(role)
        if not value:
            continue
        entry = getattr(colors, name)
        entry["light"] = entry["dark"] = value  # mutate in place: shared dicts
        css_vars.append(f"--{name.lower().replace('_', '-')}: {value} !important;")

    # Square corners everywhere, like the bar and window frames. Cards keep
    # their own fonts/layout but sit on the palette instead of a white sheet.
    _css = (
        ":root, :root.night-mode, :root[class*=night-mode] {"
        + " ".join(css_vars)
        + " --border-radius: 0 !important; --border-radius-medium: 0 !important;"
        " --border-radius-large: 0 !important; }"
        " .card { background-color: var(--canvas) !important; color: var(--fg) !important; }"
    )
    return True


def _reapply() -> None:
    """Push the current palette into Qt and redraw what's on screen."""
    theme_manager._apply_palette(mw.app)
    theme_manager._apply_style(mw.app)
    gui_hooks.theme_did_change()
    if mw.col:
        mw.reset()


_orig_standard_css = AnkiWebView.standard_css


def _standard_css(self: AnkiWebView) -> str:
    return _orig_standard_css(self) + _css


AnkiWebView.standard_css = _standard_css


def _on_palette_changed(_path: str) -> None:
    # Writers often replace the file, which drops it from the watch list.
    if PALETTE not in _watcher.files() and os.path.exists(PALETTE):
        _watcher.addPath(PALETTE)
    if _load():
        _reapply()


_watcher = QFileSystemWatcher()
_watcher.fileChanged.connect(_on_palette_changed)


def _on_main_window_init() -> None:
    if _load():
        _reapply()
    if os.path.exists(PALETTE):
        _watcher.addPath(PALETTE)


_load()  # before the first web views render
gui_hooks.main_window_did_init.append(_on_main_window_init)
