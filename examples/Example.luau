--!strict
-- =====================================================================
--  AZ-Prism · Example
--  A complete showcase of the library: loading screen, window, tabs,
--  groups, every element, themes, notifications, keybinds.
--
--  Require the repo's src/init when using Rojo; executor preview: ExecutorPreview.luau.
-- =====================================================================

local AZPrism = require(script.Parent.Parent.src)

-- Optional: respect reduced motion / animation policy up front
AZPrism.setAnimationQuality("full")

-- ---------------------------------------------------------------------
-- 1) Loading screen while "initializing"
-- ---------------------------------------------------------------------

local loading = AZPrism.createLoading({
	title = "AZ-Prism wird geladen",
	steps = { "Theme laden", "Fenster erstellen", "Elemente aufbauen", "Fertig" },
})

loading:setStep(1, "Theme laden")
loading:setStatus("Neutral Dark …")
AZPrism.setTheme("neutral-dark")

loading:setStep(2, "Fenster erstellen")
local window = AZPrism.createWindow({
	title = "AZ-Prism Showcase",
	width = 720,
	height = 460,
})

loading:setStep(3, "Elemente aufbauen")

-- ---------------------------------------------------------------------
-- 2) Tabs, sub-tabs, groups
-- ---------------------------------------------------------------------

local mainTab = window:addTab({ id = "main", label = "Home", icon = "nav.home" })
local settingsTab = window:addTab({ id = "examples", label = "Beispiele", icon = "nav.settings" })

local general = mainTab:addGroup({ id = "general", title = "Allgemein", description = "Basis-Funktionen" })
local actions = mainTab:addGroup({ id = "actions", title = "Aktionen", side = "right" })
local colors = mainTab:addGroup({ id = "colors", title = "Farben" })

colors:addColorPicker({
	id = "accentColor",
	label = "Akzentfarbe",
	default = "#7C93FF",
	alpha = 1,
	callback = function(hex)
		print("[AZ-Prism] Akzentfarbe:", hex)
	end,
})

colors:addColorPicker({
	id = "overlayColor",
	label = "Overlay (mit Alpha)",
	default = "#112233",
	alpha = 0.6,
})

-- Elements -----------------------------------------------------------

general:addLabel({ id = "intro", text = "Willkommen bei AZ-Prism 👋" })

local godMode = general:addToggle({
	id = "god",
	label = "God Mode",
	default = false,
	callback = function(value)
		AZPrism.notify({ title = "God Mode", message = value and "AN" or "AUS", type = "info" })
	end,
})

local speed = general:addSlider({
	id = "speed",
	label = "Geschwindigkeit",
	min = 0,
	max = 50,
	default = 16,
	rounding = 1,
	callback = function(v)
		-- apply to your character, etc.
		local _ = v
	end,
})

local playerName = general:addInput({
	id = "name",
	label = "Spielername",
	default = "",
	placeholder = "Name eingeben…",
	verify = function(text)
		return #text <= 24
	end,
})

actions:addButton({
	id = "heal",
	label = "Heilen",
	callback = function()
		AZPrism.notify({ title = "Done", message = "Spieler geheilt.", type = "success" })
	end,
})

actions:addButton({
	id = "wipe",
	label = "Alles löschen",
	risky = true,
	callback = function()
		AZPrism.notify({ title = "Achtung", message = "Demo – nichts wurde gelöscht.", type = "warning" })
	end,
})

actions:addDivider({ id = "sep" })
actions:addLabel({ id = "hint", text = "Tipp: Elemente haben setValue/getValue." })

-- Settings tab with sub-tabs ----------------------------------------
local visuals = settingsTab:addSubTab({ id = "visuals", label = "Visual" })
local behavior = settingsTab:addSubTab({ id = "behavior", label = "Verhalten" })

visuals:addGroup({ id = "visual", title = "Visual" }):addLabel({ text = "Untertab-Beispiel" })
behavior:addGroup({ id = "behavior", title = "Verhalten" }):addLabel({ text = "Weitere Einstellungen" })

-- ---------------------------------------------------------------------
-- 3) Element handles for external control
-- ---------------------------------------------------------------------

-- e.g. restore saved state:
godMode:setValue(false)
speed:setValue(16)
local _ = playerName:getValue()

-- Build after app controls and initial defaults so autoload can apply last.
AZPrism.Settings.build(window)

-- ---------------------------------------------------------------------
-- 4) Finish loading, show the window
-- ---------------------------------------------------------------------

loading:setStep(4, "Fertig")
loading:complete()

window:show()

AZPrism.notify({
	title = "AZ-Prism",
	message = "Bereit – viel Spaß!",
	type = "success",
	duration = 5,
})

-- ---------------------------------------------------------------------
-- 5) Clean unload (disconnects everything, destroys UI)
-- ---------------------------------------------------------------------

AZPrism.onUnload(function()
	print("[Example] unloading…")
end)

-- Call AZPrism.unload() from your hub's destroy button, e.g.:
-- destroyButton.MouseButton1Click:Connect(function() AZPrism.unload() end)
