--!strict
--!native
-- =====================================================================
--  AZ-Prism  ·  Roblox UI Library
--  High-quality, modern UI library with themes, animations, icons,
--  accessibility (keyboard/gamepad/touch) and clean lifecycle management.
--
--  Loadstring / package entry point.
--
--  Quick start:
--    local AZPrism = loadstring(game:HttpGet(url))()
--    local win = AZPrism.createWindow({ title = "Mein Hub" })
--    local tab = win:addTab({ id = "main", label = "Home", icon = "media.home" })
--    local group = tab:addGroup({ id = "general", title = "Allgemein" })
--    group:addToggle({ id = "god", label = "God Mode", callback = print })
-- =====================================================================

local Version = require(script.Version)
local Core = script.Core
local UI = script.UI

local Util = require(Core.Util)
local Resources = require(Core.Resources)
local Signal = require(Core.Signal)
local Color = require(Core.Color)
local Keybind = require(Core.Keybind)
local Theme = require(Core.Theme)
local Json = require(Core.Json)
local Config = require(Core.Config)
local Icons = require(Core.Icons)
local Logo = require(Core.Logo)
local Animation = require(Core.Animation)
local Input = require(Core.Input)

local Style = require(UI.Style)
local Notify = require(UI.Notify)
local Window = require(UI.Window)
local Loading = require(UI.Loading)
local Elements = require(UI.Elements)

-- =====================================================================
--  State
-- =====================================================================

local resources = Resources.new("AZPrism")
local state = {
	unloaded = false,
	window = nil :: any,
	loading = nil :: any,
	unloadCallbacks = {} :: { () -> () },
}

-- =====================================================================
--  Public API
-- =====================================================================

local AZPrism = {}

AZPrism.version = Version.display()

--// Context ------------------------------------------------------------------

--- Internal context passed to every UI module.
local function makeContext(): any
	return {
		resources = resources,
		theme = Theme.currentTheme(),
		-- Style registry: instance -> { property = tokenPath }
		registry = {},
		connections = {},
		instances = {},
		onDestroy = {},
		settings = Animation.get(),
		notify = function(opts: any)
			Notify.push(opts)
		end,
		notifyError = function(message: string)
			Notify.push({ title = "Fehler", message = message, type = "error" })
		end,
		isExecutor = Util.isExecutor(),
		quality = Animation.currentQuality(),
	}
end

AZPrism.makeContext = makeContext

-- ScreenGuis need a PlayerGui or an explicitly supplied parent to be visible.
local function resolveParent(opts: any?): any
	if opts and opts.parent then return opts.parent end
	local ok, playerGui = pcall(function()
		local player = game:GetService("Players").LocalPlayer
		if not player then return nil end
		return player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	end)
	if ok and playerGui then return playerGui end
	error("[AZ-Prism] No PlayerGui available; pass a parent when creating the UI.")
end

--// Window / Loading ---------------------------------------------------------

-- After :unload() the library is torn down. The next create* call starts a
-- fresh, isolated state (new Resources registry) so a reloaded script can
-- keep using the same module instance.
local function rearm()
	if state.unloaded then
		state.unloaded = false
		resources = Resources.new("AZPrism")
	end
end

function AZPrism.createWindow(opts: any?): any
	rearm()
	local ctx = makeContext()
	ctx.parent = resolveParent(opts)
	local win = Window.new(ctx, opts or {})
	state.window = win
	-- window registers its own teardown in ctx.resources
	return win
end

function AZPrism.createLoading(opts: any?): any
	rearm()
	local ctx = makeContext()
	ctx.parent = resolveParent(opts)
	local loading = Loading.new(ctx, opts)
	state.loading = loading
	resources:add(function()
		loading:destroy()
	end, "loading")
	return loading
end

function AZPrism.getWindow(): any?
	local w = state.window
	if w and w.destroyed then
		return nil -- destroyed window must not serve overlays (Dialog/ContextMenu)
	end
	return w
end

--// Dialog / ContextMenu ------------------------------------------------------
-- (loaded lazily to keep the require graph acyclic: these modules receive
--  the window accessor via _bind instead of requiring src/init)

local Dialog = require(script.UI.Dialog)
local ContextMenu = require(script.UI.ContextMenu)
Dialog._bind(AZPrism.getWindow)
ContextMenu._getWindow = AZPrism.getWindow
AZPrism.Dialog = Dialog
AZPrism.ContextMenu = ContextMenu
AZPrism.Tooltip = require(script.UI.Tooltip)

--// Theme --------------------------------------------------------------------

function AZPrism.setTheme(name: string, ctx: any?): boolean
	return Theme.set(name, ctx or makeContext())
end

function AZPrism.getTheme(): string
	return Theme.currentTheme().def.id
end

function AZPrism.listThemes(): { string }
	return Theme.list()
end

AZPrism.registerTheme = Theme.register

--// Animation policy ---------------------------------------------------------

function AZPrism.setAnimationQuality(quality: string)
	Animation.setQuality(quality)
end

function AZPrism.getAnimationQuality(): string
	return Animation.getQuality()
end

function AZPrism.setReducedMotion(enabled: boolean)
	Animation.setReducedMotion(enabled)
end

function AZPrism.setSpeed(speed: number)
	Animation.setSpeed(speed)
end

--// Notifications ------------------------------------------------------------

function AZPrism.notify(opts: any)
	Notify.push(opts)
end

--// Elements (direct access for advanced users) ------------------------------

AZPrism.Elements = Elements

--// Config -------------------------------------------------------------------

AZPrism.Config = Config

function AZPrism.isConfigAvailable(): boolean
	return Config.isAvailable()
end

--// Icons --------------------------------------------------------------------

AZPrism.Icons = Icons
AZPrism.renderIcon = Icons.render

--// Keybinds -----------------------------------------------------------------

AZPrism.Keybind = Keybind

--// Colors -------------------------------------------------------------------

AZPrism.Color = Color

--// Signals ------------------------------------------------------------------

AZPrism.Signal = Signal

--// Lifecycle ----------------------------------------------------------------

--- Register a callback that runs during :unload().
function AZPrism.onUnload(callback: () -> ())
	table.insert(state.unloadCallbacks, callback)
end

--- Unload: disconnects everything, destroys UI instances, clears state.
--- Safe to call multiple times.
function AZPrism.unload()
	if state.unloaded then
		return
	end
	state.unloaded = true

	-- user callbacks first (they may still touch UI)
	for i = #state.unloadCallbacks, 1, -1 do
		local cb = state.unloadCallbacks[i]
		local ok, err = pcall(cb)
		if not ok then
			warn("[AZ-Prism] onUnload callback error:", err)
		end
	end
	state.unloadCallbacks = {}

	-- tear down tracked resources (window, loading, connections…)
	resources:destroyAll()
	Notify.clear()

	state.window = nil
	state.loading = nil
end

function AZPrism.isLoaded(): boolean
	return not state.unloaded
end

-- =====================================================================
--  Re-exports for power users
-- =====================================================================
AZPrism.Style = Style
local Settings = require(script.UI.Settings)
Settings._bind(AZPrism)
AZPrism.Settings = Settings
AZPrism.Animation = Animation
AZPrism.Input = Input
AZPrism.Json = Json
AZPrism.Logo = Logo
AZPrism.Util = Util

-- Optional extensions are bound to the library lifecycle.
AZPrism.AZotify = require(script.Extensions.AZotify)
AZPrism.KeySystem = require(script.Extensions.KeySystem)
function AZPrism.createAudioPlayer(opts: any?): any
	rearm()
	local player = AZPrism.AZotify.new(opts)
	resources:add(player, "AZotify")
	return player
end
function AZPrism.createKeySystem(verify: (string) -> any): any
	rearm()
	local controller = AZPrism.KeySystem.new(verify)
	resources:add(controller, "KeySystem")
	return controller
end

return AZPrism
