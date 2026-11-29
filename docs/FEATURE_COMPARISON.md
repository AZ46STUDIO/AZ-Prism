# AZ-Prism vs. Obsidian — Feature Comparison

Reference: [Obsidian](https://github.com/deividcomsono/Obsidian) (MIT, by deividcomsono).
This document tracks parity goals and where AZ-Prism intends to go further.
Status legend matches `ROADMAP.md`: ✅ tested · 🟡 partial/untested · 📋 planned · ⛔ not planned.

> Honesty note: this table reflects the **current repository state**. Nothing is
> marked ✅ unless it has an automated test in `tests/`. No Roblox/executor run
> has been performed yet — see README.

## Core UI

| Feature | Obsidian | AZ-Prism | Status |
|---|---|---|---|
| Window (titlebar, drag, min/max/close) | ✅ | Implemented (CanvasGroup fades, edge+corner resize, fullscreen toggle) | 🟡 (auto-tested construction + lifecycle, no Roblox run) |
| Tabs + sub-tabs (tab-in-area) | ✅ (tabs, tabbox pop-out) | Tabs + SubTabs with icons | 🟡 |
| Groups (accordion, collapse/expand) | ✅ | Implemented with height measurement + tween | 🟡 |
| Elements: Label, Button, Toggle, Slider, Input, Divider | ✅ | Implemented (all six) | 🟡 |
| Dropdown / Select | ✅ (Multi, DragSelect, Searchable, SpecialType Player/Team…) | Single/Multi/Search/Categories, overlay popup, outside-Escape close | ✅ (automated, 9 tests) |
| Color picker | ✅ (HSV + transparency, Resizable dialog; **no hex/RGB input**) | **Self-developed:** SV area, hue/alpha bars, HEX + RGB fields with validation, sync rules, drag + keyboard/DPad, reset | 🟡 (17 automated tests; presets/favorites/previous-color pending; no Roblox run) |
| Keybind input + KeyTab/AddKeyBox | ✅ | Core parser/registry/matcher ✅ tested; UI capture box | 🟡 → 📋 |
| Notifications / Notify | ✅ | Toasts with type icons, hover-pause, sticky mode | 🟡 |
| Dialogs / Context menu | ✅ | Modal confirmation and context menus | ✅ (stub tests; real client untested) |
| Loading screen | ✅ (steps, error, sidebar) | Steps + spinner/check states, error banner, branded sidebar | 🟡 |
| Search (global) | ✅ | Ctrl+K palette with tab/group/element navigation | ✅ (stub tests) |

## Theming & config

| Feature | Obsidian (ThemeManager/SaveManager) | AZ-Prism | Status |
|---|---|---|---|
| Token-based themes | Built-in themes (Default, BBot, Fatality, Nord, Dracula, Catppuccin) | Data-token engine, registry, in-place switch, overrides validation | ✅ (automated) |
| Built-in themes | 6 | 15 token palettes; Neutral Dark default | 🟡 (token tests; no animated weather or Roblox visual test) |
| Custom theme register/override | ✅ | `registerTheme` + `validateOverrides` | ✅ (automated) |
| Config save/load | SaveManager (executor files) | Own JSON codec + executor backend, scopes, rename/overwrite rules | ✅ (automated, mocked FS) |
| Window state persistence | ✅ | x/y/w/h/fullscreen via `window.json` | 🟡 (save path tested, no Roblox run) |
| Autoload last config | ✅ | `autoload.txt` (`none` clears) | ✅ (automated) |
| Unload / OnUnload | ✅ | Idempotent `unload()`, Resources registry (connections/instances/teardowns) | ✅ (automated) |

## Platform / quality

| Feature | Obsidian | AZ-Prism | Status |
|---|---|---|---|
| Keyboard navigation + focus ring | partial | `Input` module: device detection, focus-ring helper, selectable objects | 🟡 |
| Gamepad (A/B, focus restore) | partial | Per-element `Selectable` (Slider/Dropdown/ColorPicker arrows + DPad), focus-ring helper; full A/B focus-restore flow pending | 🟡 |
| Touch / small screens | ✅ (DPI scale) | Safe-area ScreenGui, responsive two-column ⇄ stacked layout | 🟡 |
| Animation quality levels | — | full / reduced / off + reduced-motion + speed 0.5–2 | ✅ (automated) |
| Icons | PNG assets | 53 registered code/glyph icons; optional atlas hook | 🟡 (200+ remains a goal; no atlas shipped) |
| Code-drawn logo | Watermark/custom branding | Prism mark + spectrum fan, optional pulse (motion policy aware) | 🟡 |
| Custom cursor / DPI scale / watermark | ✅ | — | 📋/⛔ (noted, priority low) |
| Dependencies and reset | ✅ | Dependencies and reset handles implemented | 🟡 (stub tests, no Roblox run) |

## Intentional AZ-Prism advantages

1. **Color picker with HEX/RGB input + validation** (Obsidian has none).
2. **Own design language** — neutral, elegant default; anime/Ice/Matrix etc. only as optional themes.
3. **Accessibility-first**: animation quality tiers, reduced motion, device hints, focus rings from day one.
4. **Honest resource management**: one `Resources` registry per window + library root; documented hide/minimize/close/unload semantics.
5. **Self-developed JSON** — no HttpService dependency, deterministic tests.

## Obsidian features we explicitly do NOT copy

- No Obsidian code, assets, or themes are vendored (MIT license obligations
  respected by **not** taking code; design is original).
- Watermark/custom cursor/DPI: tracked as optional polish, not core.

## Extensions and delivery

AZotify supports a basic in-memory player and optional UI with no autoplay; real Roblox audio permissions and asynchronous failures are untested. KeySystem is only a client-side adapter, not a security boundary; no server backend is provided. See [limitations](LIMITATIONS.md). A standalone bundle and loader are generated and mock-tested; real executor/Roblox testing and a published release remain outstanding.
