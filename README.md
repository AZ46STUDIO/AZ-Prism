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
local AZPrism = require(game:GetService("ReplicatedStorage"):WaitForChild("AZPrism"))

local loading = AZPrism.createLoading({
    steps = { "Theme", "Fenster", "Elemente" },
})

local window = AZPrism.createWindow({ title = "My Hub" })
local tab = window:addTab({ id = "main", label = "Home", icon = "nav.home" })
local group = tab:addGroup({ id = "general", title = "Allgemein" })

group:addToggle({ id = "god", label = "God Mode", callback = print })
group:addSlider({ id = "speed", label = "Speed", min = 0, max = 50, default = 16 })
group:addButton({ id = "go", label = "Execute", callback = print })

loading:complete()
window:show()
```

For an executor-oriented feature showcase see [`examples/ExecutorPreview.luau`](examples/ExecutorPreview.luau). It uses a commit-pinned bundle, adapts its initial size to the viewport, shows startup errors when possible, plays no audio automatically and does not modify game state; it has only been tested with mocks.

A Rojo mapping is supplied in `default.project.json`. Create the window from a LocalScript; `examples/Example.luau` uses a relative require that may need adjustment when copied into your experience. A full walkthrough lives in [`examples/Example.luau`](examples/Example.luau).

### Standalone loader (supported environments only)

After these changes are merged into `main`, an environment that explicitly supports both `game:HttpGet` and `loadstring` can load the generated bundle:

```lua
local AZPrism = loadstring(game:HttpGet("https://raw.githubusercontent.com/AZ46STUDIO/AZ-Prism/main/dist/AZ-Prism.lua"))()
```

The more defensive [`loader.luau`](loader.luau) reports download/compile failures. This executes remote code: only use a trusted URL; `main` is mutable, so pin to a reviewed commit or release for reproducibility. Standard Roblox Studio normally does not expose this client-side loading workflow: use the Rojo module setup above instead. HTTP, `loadstring`, executor compatibility and real Roblox behavior have **not** been tested here.

Build locally with `npm run build`; `npm run test:all` checks the committed bundle is up to date, runs the unit suite and tests the bundle/loader and executor preview against mocks. The generated `dist/AZ-Prism.lua` is committed so the URL does not require a build on the user's device.

## Features

| Area | State |
| --- | --- |
| Window (drag, resize, minimize/maximize/close, fullscreen, statusbar) | implemented |
| Tabs + sub-tabs + accordion groups | implemented |
| Elements: Label, Button, Toggle, Slider, Input, Divider | implemented |
| 15 token themes (Neutral Dark default), live switching, accent overrides | implemented + tested |
| Keybind parse/format/match/conflict registry | implemented + tested |
| Own JSON codec + config store (executor writefile/readfile) | implemented + tested |
| Animation policy: quality `full`/`reduced`/`off`, speed, reduced-motion | implemented + tested |
| Loading screen (steps, spinners, error state) | implemented |
| Toast notifications | implemented |
| Code-drawn AZ-Prism logo & chrome icons (zero uploaded assets) | implemented |
| Idempotent `unload()` with Resources registry (connections, UI, teardowns) | implemented + tested |
| Dropdowns + self-developed color picker (SV, hue, alpha, HEX/RGB) | implemented + tested (Phase 3) |
| Dialogs, context menus, tooltips, keybind capture, progress, segmented, range slider, icon/image pickers | implemented + tested (Phase 3) |
| Icons | 53 built-in entries; 200+ remains a goal |
| AZotify and key-system adapter | partial; see security and audio limitations below |

See [`docs/FEATURE_COMPARISON.md`](docs/FEATURE_COMPARISON.md) for the honest
Obsidian comparison and [`docs/ROADMAP.md`](docs/ROADMAP.md) for the full plan.

## Lifecycle semantics

| Action | UI | Connections | Can reopen? |
| --- | --- | --- |---|
| **hide** (`window:hide()`) | window hidden (animated) | kept | yes — `:show()` |
| **minimize** (`window:minimize()`) | shrinks to titlebar | kept | yes — `:restore()` |
| **close** (X button) | hidden or destroyed per `destroyOnClose` / `hideOnClose` | kept unless destroyed | yes unless destroyed |
| **unload** (`AZPrism.unload()`) | all UI instances destroyed | all disconnected via `Resources` registry | yes — creating a new window rearms fresh state |

`unload()` is **idempotent** (safe to call repeatedly) and runs `onUnload`
callbacks first, then tears down tracked resources in reverse order.

## Testing

```bash
npm install
npm run test:all  # 150 unit tests + bundle/loader and preview mock tests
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

- **Tested (automated):** 148/150 unit tests pass (`npm test`, 2026-11-29) against Luau-WASM and Roblox stubs, including settings/config, 15 theme palettes, privacy checks and extension logic.
- **Implemented, not yet Roblox-tested:** rendering, real TweenService, dragging/resizing, gamepad/touch, audio playback and executor filesystem behavior.
- **Partially implemented:** theme/config settings UI, AZotify player and key adapter. The key UI is **not security**; access must be enforced server-side. The key field is visible and never persisted. No key backend is included.
- **Still open:** 200+ icons (currently 53), full audio UI and persistence, password masking, controller focus restore, picker presets, Roblox runtime verification, and other roadmap items. See [limitations](docs/LIMITATIONS.md) and [roadmap](docs/ROADMAP.md).
- **Privacy:** config files are plain JSON. Arbitrary input fields are excluded by default; opt in only for non-sensitive values, and never store tokens or keys via custom data.
- **Delivery:** generated standalone bundle and loader are included and mock-tested; no published release and no real executor test. Full API examples: [docs/API.md](docs/API.md).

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

MIT (see [LICENSE](LICENSE)). Original implementation;
Obsidian is referenced as an inspiration only.
