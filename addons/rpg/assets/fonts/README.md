# UI font

`NotoSansSC-Regular.otf` — Noto Sans SC (Simplified Chinese), Regular weight, Subset OTF.

- Source: <https://github.com/googlefonts/noto-cjk> (`Sans/SubsetOTF/SC/NotoSansSC-Regular.otf`)
- Downloaded: 2026-11-18
- Size: 8,331,336 bytes
- License: SIL Open Font License 1.1; the full text is in [OFL.txt](OFL.txt).
  The font may be embedded and redistributed with this project under the OFL terms.

The runtime loads it as the default UI font in `addons/rpg/runtime/ui/rpg_ui.gd`
(`UI_FONT_PATH`). It is needed because Godot's built-in font has no Chinese glyphs.
