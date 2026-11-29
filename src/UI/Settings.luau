--!strict
-- AZ-Prism · UI/Settings
-- Ready-made settings tab: configurations, theme editor, animation policy.
--
-- Settings.build(win, opts?) adds an "Einstellungen" tab and returns it.
--   opts.getData / opts.setData override the default window value collector
--   (element id → getValue across all tabs/groups).
--
-- Also exports:
--   Settings.collectValues(win)  → { [elementId]: value }
--   Settings.applyValues(win, data)
--   Settings.saveCurrentTheme(name) → (ok, err)   -- custom theme as copy
--   Settings.loadThemeConfigById(id) → (ok, err)

local Theme = require(script.Parent.Parent.Core.Theme)
local Config = require(script.Parent.Parent.Core.Config)
local Color = require(script.Parent.Parent.Core.Color)
local Animation = require(script.Parent.Parent.Core.Animation)

local Settings = {}

-- src/init injects the public API (avoids a require cycle on src/init).
local AZPrism: any = nil

function Settings._bind(azprism: any)
	AZPrism = azprism
end

--// Value collection (script configs) ---------------------------------------

function Settings.collectValues(win: any): { [string]: any }
	local out: { [string]: any } = {}
	local function walkGroups(groups: any)
		for _, g in ipairs(groups or {}) do
			if g._settingsInternal then continue end
			for _, el in ipairs(g.elements or {}) do
				if el.id and el.getValue and not el._destroyed and not el.sensitive and el.persist ~= false then
					local ok, v = pcall(function()
						return el:getValue()
					end)
					if ok then
						out[el.id] = v
					end
				end
			end
		end
	end
	for _, tab in ipairs(win.tabs or {}) do
		walkGroups(tab.groups)
		for _, st in ipairs(tab.subtabs or {}) do
			walkGroups(st.groups)
		end
	end
	return out
end

function Settings.applyValues(win: any, data: any)
	if type(data) ~= "table" then
		return
	end
	local function walkGroups(groups: any)
		for _, g in ipairs(groups or {}) do
			if g._settingsInternal then continue end
			for _, el in ipairs(g.elements or {}) do
				if el.id and data[el.id] ~= nil and el.setValue and not el._destroyed and not el.sensitive and el.persist ~= false then
					pcall(function()
						el:setValue(data[el.id])
					end)
				end
			end
			if g.refreshDependencies then
				pcall(function()
					g:refreshDependencies()
				end)
			end
		end
	end
	for _, tab in ipairs(win.tabs or {}) do
		walkGroups(tab.groups)
		for _, st in ipairs(tab.subtabs or {}) do
			walkGroups(st.groups)
		end
	end
end

--// Theme helpers ------------------------------------------------------------

--- Saves a copy of the CURRENT theme (incl. live overrides) as a named
--- theme config; registers it as "custom-<id>" and switches to it.
function Settings.saveCurrentTheme(name: string): (boolean, string?)
	if type(name) ~= "string" or name:gsub("%s+", "") == "" then
		return false, "Name erforderlich."
	end
	local inst = Theme.currentTheme()
	local flat: { [string]: any } = {}
	for k, v in pairs(inst.tokens) do
		flat[k] = v
	end
	-- keep current accent overrides: instance tokens already mutated
	local id = "custom-" .. name:lower():gsub("%s+", "-")
	local def = {
		id = id,
		name = name,
		variant = if inst:isDark() then "dark" else "light",
		author = "custom",
		description = "Eigene Kopie von " .. inst.name,
		tokens = Theme.nest(flat),
	}
	local res = Config.saveThemeConfig(id, def)
	if not res.ok then
		return false, res.err or "Speichern fehlgeschlagen."
	end
	Theme.register(def)
	AZPrism.setTheme(id)
	return true, nil
end

function Settings.loadThemeConfigById(id: string): (boolean, string?)
	local def, err = Config.loadThemeConfig(id)
	if not def then
		return false, err or "Theme nicht gefunden."
	end
	if type(def) ~= "table" or type(def.id) ~= "string" or type(def.tokens) ~= "table" then
		return false, "Ungültiges Theme-Format."
	end
	Theme.register(def)
	local ok = AZPrism.setTheme(def.id)
	return ok, if ok then nil else "Aktivieren fehlgeschlagen."
end

--// Build --------------------------------------------------------------------

local function refreshConfigList(dd: any)
	local names = Config.listConfigs() or {}
	dd:setOptions(names)
end

local function refreshThemeLists(themeDd: any, customDd: any)
	themeDd:setOptions(Theme.list())
	local customs = Config.listThemeConfigs() or {}
	local cleaned = {}
	for _, n in ipairs(customs) do
		table.insert(cleaned, (n:gsub("%.json$", "")))
	end
	customDd:setOptions(cleaned)
end

-- opts: { id?, getData?, setData? }
function Settings.build(win: any, opts: any)
	opts = opts or {}
	local getData = opts.getData or function()
		return Settings.collectValues(win)
	end
	local setData = opts.setData or function(data)
		Settings.applyValues(win, data)
	end

	local tab = win:addTab({ id = opts.id or "settings", label = "Einstellungen", icon = "nav.settings" })

	--// Configurations ---------------------------------------------------------

	local cfgGroup = tab:addGroup({ id = "configs", title = "Konfigurationen", description = "Speichert ausgewählte Elementwerte dieses Fensters." })
	cfgGroup._settingsInternal = true

	local configName = cfgGroup:addInput({
		id = "configName",
		label = "Name",
		default = "",
		placeholder = "mein-setup",
		allowEmpty = true,
	})

	local configList = cfgGroup:addDropdown({
		id = "configList",
		label = "Gespeichert",
		options = Config.listConfigs() or {},
		placeholder = "Konfiguration wählen…",
		callback = function(name)
			if name then
				configName:setValue(name)
			end
		end,
	})

	cfgGroup:addButton({
		id = "configSave",
		label = "Speichern",
		icon = "action.save",
		callback = function()
			local name = configName:getValue()
			if not name or name:gsub("%s+", "") == "" then
				AZPrism.notify({ title = "Konfiguration", message = "Bitte einen Namen eingeben.", type = "warning" })
				return
			end
			local result = Config.saveConfig(name, getData())
			if result.ok then
				refreshConfigList(configList)
				configList:setValue(name)
				AZPrism.notify({ title = "Konfiguration", message = name .. " gespeichert.", type = "success" })
			else
				AZPrism.notify({ title = "Speichern fehlgeschlagen", message = tostring(result.err), type = "error" })
			end
		end,
	})

	cfgGroup:addButton({
		id = "configLoad",
		label = "Laden",
		icon = "action.load",
		callback = function()
			local name = configList:getValue() or configName:getValue()
			if not name then
				AZPrism.notify({ title = "Konfiguration", message = "Bitte eine Konfiguration wählen.", type = "warning" })
				return
			end
			local data, err = Config.loadConfig(name)
			if data then
				setData(data)
				AZPrism.notify({ title = "Konfiguration", message = name .. " geladen.", type = "success" })
			else
				AZPrism.notify({ title = "Laden fehlgeschlagen", message = tostring(err), type = "error" })
			end
		end,
	})

	cfgGroup:addButton({
		id = "configDelete",
		label = "Löschen",
		risky = true,
		callback = function()
			local name = configList:getValue()
			if not name then
				AZPrism.notify({ title = "Konfiguration", message = "Bitte eine Konfiguration wählen.", type = "warning" })
				return
			end
			AZPrism.Dialog.confirm(
				"Konfiguration löschen?",
				"'" .. name .. "' wird dauerhaft entfernt.",
				function()
					local result = Config.deleteConfig(name)
					if result.ok then
						refreshConfigList(configList)
						AZPrism.notify({ title = "Konfiguration", message = name .. " gelöscht.", type = "success" })
					else
						AZPrism.notify({ title = "Löschen fehlgeschlagen", message = tostring(result.err), type = "error" })
					end
				end,
				{ critical = true }
			)
		end,
	})

	local autoloadOn = Config.getAutoload() ~= nil
	local autoloadToggle = cfgGroup:addToggle({
		id = "configAutoload",
		label = "Beim Start laden (Autoload)",
		default = autoloadOn,
		callback = function(on)
			local name = configList:getValue() or configName:getValue()
			if on then
				if not name then
					AZPrism.notify({ title = "Autoload", message = "Zuerst eine Konfiguration wählen.", type = "warning" })
					return
				end
				Config.saveAutoload(name)
			else
				Config.deleteAutoload()
			end
		end,
	})

	--// Themes -----------------------------------------------------------------

	local themeGroup = tab:addGroup({ id = "themes", title = "Themes", description = "Live wechseln, Akzent anpassen, Kopien speichern." })
	themeGroup._settingsInternal = true

	local themeDd = themeGroup:addDropdown({
		id = "themeSelect",
		label = "Theme",
		options = Theme.list(),
		default = Theme.currentTheme().def.id,
		callback = function(id)
			if id then
				AZPrism.setTheme(id)
			end
		end,
	})

	local currentAccent = Theme.currentTheme():getColor("accent.default") or { r = 0.49, g = 0.58, b = 1 }
	local accentPicker = themeGroup:addColorPicker({
		id = "themeAccent",
		label = "Akzent",
		default = Color.toHex(currentAccent, true),
		callback = function(hex)
			local rgb = Color.parseHex(hex)
			if not rgb then
				return
			end
			local inst = Theme.currentTheme()
			inst:setColor("accent.default", rgb)
			inst:setColor("accent.subtle", rgb)
			inst:setColor("accent.hover", Color.lighten(rgb, 0.12))
			inst:setColor("focus.ring", rgb)
			-- readable text on the new accent
			local lum = 0.299 * rgb.r + 0.587 * rgb.g + 0.114 * rgb.b
			inst:setColor("text.onAccent", if lum > 0.55 then { r = 0.05, g = 0.05, b = 0.07 } else { r = 1, g = 1, b = 1 })
			inst:setColor("accent.onAccent", if lum > 0.55 then { r = 0.05, g = 0.05, b = 0.07 } else { r = 1, g = 1, b = 1 })
		end,
	})

	local customDd
	local themeName = themeGroup:addInput({
		id = "customThemeName",
		label = "Kopie speichern unter",
		default = "",
		placeholder = "Mein Theme",
		allowEmpty = true,
	})

	themeGroup:addButton({
		id = "themeSaveCopy",
		label = "Als Theme speichern",
		callback = function()
			local ok, err = Settings.saveCurrentTheme(themeName:getValue() or "")
			if ok then
				refreshThemeLists(themeDd, customDd)
				themeDd:setValue(Theme.currentTheme().def.id)
				AZPrism.notify({ title = "Theme", message = "Kopie gespeichert und aktiviert.", type = "success" })
			else
				AZPrism.notify({ title = "Theme speichern", message = tostring(err), type = "warning" })
			end
		end,
	})

	customDd = themeGroup:addDropdown({
		id = "customThemeList",
		label = "Eigene Themes",
		options = (function()
			local out = {}
			for _, n in ipairs(Config.listThemeConfigs() or {}) do
				table.insert(out, (n:gsub("%.json$", "")))
			end
			return out
		end)(),
		placeholder = "Gespeicherte Kopie wählen…",
		callback = function(id)
			if id then
				local ok, err = Settings.loadThemeConfigById(id)
				if ok then
					themeDd:setValue(id)
					AZPrism.notify({ title = "Theme", message = id .. " geladen.", type = "success" })
				else
					AZPrism.notify({ title = "Theme laden", message = tostring(err), type = "error" })
				end
			end
		end,
	})

	--// Animation ---------------------------------------------------------------

	local animGroup = tab:addGroup({ id = "animation", title = "Animation", description = "Qualität, Tempo und Reduced-Motion." })
	animGroup._settingsInternal = true

	local qualitySeg = animGroup:addSegmented({
		id = "animQuality",
		label = "Qualität",
		options = { "full", "reduced", "off" },
		default = Animation.getQuality(),
		callback = function(q)
			AZPrism.setAnimationQuality(q)
		end,
	})

	local speedSlider = animGroup:addSlider({
		id = "animSpeed",
		label = "Tempo",
		min = 0.5,
		max = 2,
		default = Animation.getSpeed(),
		rounding = 2,
		suffix = "×",
		callback = function(v)
			AZPrism.setSpeed(v)
		end,
	})

	local motionToggle = animGroup:addToggle({
		id = "animReducedMotion",
		label = "Reduced Motion (Systemwunsch beachten)",
		default = Animation.get().reducedMotion == true,
		callback = function(on)
			AZPrism.setReducedMotion(on)
		end,
	})

	animGroup:addButton({
		id = "animPreview",
		label = "Vorschau abspielen",
		callback = function()
			local dot = Instance.new("Frame")
			dot.Name = "preview-dot"
			dot.BackgroundColor3 = Color3.fromRGB(124, 147, 255)
			dot.BorderSizePixel = 0
			dot.Size = UDim2.fromOffset(10, 10)
			dot.Position = UDim2.fromOffset(0, 0)
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(1, 0)
			c.Parent = dot
			dot.Parent = animGroup.content
			Animation.to(dot, { Position = UDim2.fromOffset(120, 0) }, { duration = 0.5 }, function()
				if dot.Parent then
					dot:Destroy()
				end
			end)
			AZPrism.notify({ title = "Animation", message = "Vorschau läuft (Qualität: " .. tostring(qualitySeg:getValue()) .. ").", type = "info" })
		end,
	})

	animGroup:addLabel({
		id = "animNote",
		text = "Hinweis: Navigationsgeräusche sind ohne lizenzfreie Audio-Assets bewusst nicht enthalten.",
	})

	-- Build settings after application controls so autoload can find them.
	if opts.autoload ~= false then
		local name = Config.getAutoload()
		if name then
			local data, err = Config.loadConfig(name)
			if data then
				setData(data)
			else
				AZPrism.notify({ title = "Autoload fehlgeschlagen", message = tostring(err), type = "warning" })
			end
		end
	end
	return tab
end

return Settings
