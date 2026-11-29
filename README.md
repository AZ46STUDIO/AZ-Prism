# AZ-Prism

**A modern, high-quality Roblox UI library written in Luau.**
Neutral, elegant design language · token-based themes · accessibility-first
(keyboard / gamepad / touch) · clean lifecycle management.

> **Status: in development (v0.1.0-dev).** See [Status](#status) below — this
> README distinguishes what is *tested*, what is *implemented but untested*,
> and what is only *planned*. Nothing is claimed as done without evidence.

## Quick start

```lua
-- Rojo / require:
local AZPrism = require(path.to.AZPrism) -- src/init.luau

-- or loadstring (after building dist):
-- local AZPrism = loadstring(game:HttpGet("…/dist/AZ-Prism.lua"))()

local loading = AZPrism.createLoading({
    steps = { "Theme", "Fenster", "Elemente" },
})

local window = AZPrism.createWindow({ title = "My Hub" })
local tab = window:addTab({ id = "main", label = "Home", icon = "media.home" })
local group = tab:addGroup({ id = "general", title = "Allgemein" })

group:addToggle({ id = "god", label = "God Mode", callback = print })
group:addSlider({ id = "speed", label = "Speed", min = 0, max = 50, default = 16 })
group:addButton({ id = "go", label = "Execute", callback = print })

loading:complete()
window:show()
```

A full walkthrough lives in [`examples/Example.luau`](examples/Example.luau).

## Features

| Area | State |
| --- | --- |
| Window (drag, resize, minimize/maximize/close, fullscreen, statusbar) | implemented |
| Tabs + sub-tabs + accordion groups | implemented |
| Elements: Label, Button, Toggle, Slider, Input, Divider | implemented |
| Token themes (Neutral Dark default, Light), live switching, overrides | implemented + tested |
| Keybind parse/format/match/conflict registry | implemented + tested |
| Own JSON codec + config store (executor writefile/readfile) | implemented + tested |
| Animation policy: quality `full`/`reduced`/`off`, speed, reduced-motion | implemented + tested |
| Loading screen (steps, spinners, error state) | implemented |
| Toast notifications | implemented |
| Code-drawn AZ-Prism logo & chrome icons (zero uploaded assets) | implemented |
| Idempotent `unload()` with Resources registry (connections, UI, teardowns) | implemented + tested |
| Dropdowns + self-developed color picker (SV, hue, alpha, HEX/RGB) | implemented + tested (Phase 3) |
| Dialogs, context menus, tooltips, keybind capture, progress, segmented, range slider, icon/image pickers | implemented + tested (Phase 3) |
| 200+ icon library, AZotify, key system | planned (Phase 5 — goal, not current count) |

See [`docs/FEATURE_COMPARISON.md`](docs/FEATURE_COMPARISON.md) for the honest
Obsidian comparison and [`docs/ROADMAP.md`](docs/ROADMAP.md) for the full plan.

## Lifecycle semantics

| Action | UI | Connections | Can reopen? |
| --- | --- | --- |---|
| **hide** (`window:hide()`) | window hidden (animated) | kept | yes — `:show()` |
| **minimize** (`window:minimize()`) | shrinks to titlebar | kept | yes — `:restore()` |
| **close** (X button) | hidden or destroyed per `destroyOnClose` / `hideOnClose` | kept unless destroyed | yes unless destroyed |
| **unload** (`AZPrism.unload()`) | all UI instances destroyed | all disconnected via `Resources` registry | no — creates fresh state only by reloading the library |

`unload()` is **idempotent** (safe to call repeatedly) and runs `onUnload`
callbacks first, then tears down tracked resources in reverse order.

## Testing

```bash
npm install
npm test          # 78 tests, Luau-WASM runner with Roblox API stubs
npm test -- --filter color
```

**What the tests cover:** pure core logic (Color, Keybind, Json, Signal,
Theme, Animation, Config, Util) and a UI smoke suite (window/tabs/groups/
all elements/loading/notify/unload) executing the real library inside a
Luau VM with stubbed Roblox APIs.

**What they do NOT cover:** real Roblox rendering, drag/resize feel, tweens
(`TweenService` is absent in tests → instant paths), gamepad focus, touch,
executor file systems, and in-experience audio. Those require manual testing
in Roblox Studio or an executor and are **not** claimed as tested.

## Status

- **Tested (automated):** 78/78 tests pass (`npm test`, 2026-11-29).
  Core modules + UI construction/lifecycle smoke tests.
- **Implemented, not yet Roblox-tested:** everything visual — pixels, animations
  with real TweenService, drag/resize, gamepad/touch behavior, loading screen
  appearance, logo aesthetics.
- **Planned:** Phase 4 theme pack + theme editor + config UI,
  Phase 5 (icons ≥200 = goal, AZotify, key system), Phase 6 docs/release.
- **Known limitations:** see `docs/FEATURE_COMPARISON.md` and the roadmap
  notes. No secret keys are ever stored client-side; local-only key checks
  are not presented as security.

## Design principles

- Own design language — neutral, readable, elegant; **no** neon/hacker default.
  Anime/Ice/Matrix/Cat/Bear looks are optional themes only, never the core.
- Zero required external assets: logo and chrome icons are drawn in code;
  glyph fallback for library icons; PNG atlas optional (Phase 5).
- No Obsidian code or assets are copied (MIT obligations respected by
  attribution-in-docs and original implementation).
- Resources are tracked and released; repeated open/close/unload is safe.
- Honesty: reported icon counts, test results, and platform limits are real.

## License

MIT (see `LICENSE` — to be added at release). Original implementation;
Obsidian is referenced as an inspiration only.
