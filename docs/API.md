# AZ-Prism API (v0.1.0-dev)

The source is a Luau module tree: map `src` as a ModuleScript with its children (for example using Rojo), and require it on the **client**. A Rojo mapping is supplied in `default.project.json`; `dist/AZ-Prism.lua` is a generated standalone bundle for environments with compatible `loadstring` support. See the README for loader caveats. Code below assumes `local AZ = require(path.to.AZPrism)`.

## Window and lifecycle

```lua
local window = AZ.createWindow({ title = "Demo", width = 720, height = 460 }) -- defaults to LocalPlayer.PlayerGui
local tab = window:addTab({ id = "main", label = "Main", icon = "nav.home" })
local group = tab:addGroup({ id = "general", title = "General" })
window:show()
-- window:hide() preserves state; window:minimize() folds to the title bar.
-- window:restore(); window:destroy(); AZ.unload()
```

`hide`, `minimize`, `close`, `destroy`, and `unload` differ; see the lifecycle table in the README. `unload()` is idempotent. Creating a new window after unload rearms the library. Ctrl+K opens search; `window:openSearch()` opens it programmatically. Tab handles offer `addSubTab`, `addGroup`, and `setPinned`.

## Elements

Each line below is independent and uses the group defined above. Common handles offer `setLabel`, `setVisible`, `setDisabled`, `setTooltip`, and `destroy`; value controls offer `getValue`/`setValue`. Programmatic `setValue` is generally silent; call `group:refreshDependencies()` after applying values if dependencies need recomputation. See the element modules for full option definitions.

```lua
group:addLabel({ id = "info", text = "Ready" })
group:addDivider({ id = "sep" })
group:addButton({ id = "run", label = "Run", callback = function() print("run") end })
group:addToggle({ id = "enabled", label = "Enabled", default = false, callback = print })
group:addSlider({ id = "amount", label = "Amount", min = 0, max = 100, default = 50, callback = print })
group:addInput({ id = "name", label = "Name", default = "", persist = true })
group:addDropdown({ id = "mode", label = "Mode", options = { "A", "B" }, callback = print })
group:addColorPicker({ id = "color", label = "Color", default = "#7C93FF", callback = print })
group:addKeybind({ id = "bind", label = "Keybind" })
group:addProgress({ id = "progress", label = "Progress", value = 0.5, max = 1 })
group:addSegmented({ id = "quality", label = "Quality", options = { "low", "high" }, default = "low" })
group:addRangeSlider({ id = "range", label = "Range", min = 0, max = 100, default = { 20, 80 } })
group:addIconPicker({ id = "icon", label = "Icon" })
group:addImagePicker({ id = "image", label = "Image" })
```

The color picker has SV, hue, alpha, HEX and RGB inputs; see `src/UI/Elements/ColorPicker.luau`. Real mouse, keyboard, touch and gamepad behavior still requires Roblox testing. **Password masking is unsupported**: `password = true` deliberately errors rather than falsely implying secrecy. Input values are not persisted by default. `persist = true` opts in only for non-sensitive text; never opt in for secrets. Mark any sensitive control `sensitive = true` or `persist = false`.

## Themes, backgrounds and settings

```lua
AZ.setTheme("sakura")             -- returns false for an unknown ID
print(AZ.getTheme())
print(table.concat(AZ.listThemes(), ", "))
window:setBackground({ color = Color3.fromRGB(25, 28, 33), transparency = 0.2 })
window:setBackground({ image = "rbxassetid://123", scope = "fullscreen" })
window:clearBackground()          -- returns to the current bg.window token
AZ.Settings.build(window)         -- build after the app controls for autoload
```

The settings tab offers config save/load/delete, an autoload selector, theme selection, accent editing and custom theme copies, and animation quality/speed/reduced motion. Config files require environment-provided `readfile`/`writefile` APIs; they are not a standard Roblox Studio persistence mechanism. Values are plain JSON, not encrypted. The default collector excludes the settings tab, arbitrary text inputs unless explicitly opted in, and inputs marked sensitive. Never pass secrets through custom `getData`; arbitrary manually supplied config tables are **not** scrubbed. `setValue` during restore does not execute the original control callback. Build after all application controls exist. Autoload can be disabled with `{ autoload = false }`.

The 15 themes are token palettes; names such as Rain or Matrix do not promise animated weather or licensed art. Custom backgrounds must be Roblox assets available to your experience. Rendering and layering have not been validated in Roblox.

## Optional AZotify

```lua
local player = AZ.createAudioPlayer() -- Sound owned by the library, no autoplay
local ok, err = player:add("123456", "My permitted track")
-- player:play() -- explicit user action only
-- player:pause(); player:next(); player:previous()
-- player:setVolume(0.5); player:seek(10)
-- player:setRepeat("off") -- also "one" or "all"
-- player.shuffle = true; player:setFavorite("123456", true)
AZ.AZotify.build(window, player, function(message) warn(message) end)
```

`getProgress()` returns position and duration in seconds (duration may be zero until loaded). The player keeps its playlist and favorites in memory. The UI offers a basic playlist selector, favorite toggle and a manually refreshed progress display; removal, persistence and automatic progress updates are not implemented. Playback may fail asynchronously because of Roblox permissions/moderation and cannot be reliably diagnosed by this module yet. Destroy with `player:destroy()` or `AZ.unload()`. For tests a `{ sound = adapter }` can be injected; injected sound is stopped but not destroyed.

## Key adapter — not a security boundary

```lua
local verifier = AZ.createKeySystem(function(key)
    -- Example only: call a RemoteFunction implemented by YOUR server.
    -- Never embed a server secret here. The server must separately authorize
    -- every protected action; a successful client result is not proof.
    return myRemoteFunction:InvokeServer(key)
end)
AZ.KeySystem.build(window, verifier, function(ok, err)
    if not ok then warn(err) end
end)
```

The adapter expects a table `{ ok = true }` on success. The field is **visible**, not masked; the UI clears it after submission and never saves it. No key-remembering, external link, expiration UI, server/backend, rate limiting or authentication scheme is provided. A malicious client can bypass the UI entirely. Do not use this alone to protect assets or server actions. Server-side credentials, expiry, revocation, transport and abuse controls are the application developer's responsibility.

## Dialogs, notifications and utilities

`AZ.notify({ title = "Ready", message = "Done", type = "success", duration = 5 })` shows a notification. `AZ.Dialog.confirm(...)`, `AZ.ContextMenu`, `AZ.Tooltip`, `AZ.Icons`, `AZ.Settings`, `AZ.AZotify` and `AZ.KeySystem` are exposed; consult their source for exact signatures. `AZ.setAnimationQuality("full" | "reduced" | "off")`, `AZ.setSpeed(number)`, and `AZ.setReducedMotion(boolean)` configure motion. The built-in icon registry has 53 entries; glyph availability depends on Roblox fonts, and a developer-provided atlas is optional.
