--!strict
-- Config module (executor backend mocked via _G.writefile/readfile)

local Config = require("src/Core/Config")
local Json = require("src/Core/Json")

-- Mock executor filesystem ---------------------------------------------------

local fsStore = {}
local fsFolders = {}

_G.writefile = function(path, content)
	fsStore[path] = content
	return true
end
_G.readfile = function(path)
	local v = fsStore[path]
	if v == nil then
		error("readfile: no such file " .. path)
	end
	return v
end
_G.listfiles = function(folder)
	local out = {}
	for p in pairs(fsStore) do
		if p:sub(1, #folder + 1) == folder .. "/" then
			local rest = p:sub(#folder + 2)
			if not rest:find("/") then
				table.insert(out, rest)
			end
		end
	end
	for p in pairs(fsFolders) do
		if p:sub(1, #folder + 1) == folder .. "/" then
			local rest = p:sub(#folder + 2)
			if not rest:find("/") then
				table.insert(out, rest .. "/")
			end
		end
	end
	return out
end
_G.makefolder = function(path)
	fsFolders[path] = true
	return true
end
_G.isfolder = function(path)
	return fsFolders[path] == true
end
_G.isfile = function(path)
	return fsStore[path] ~= nil
end
_G.delfile = function(path)
	fsStore[path] = nil
	return true
end
_G.renamefile = function(from, to)
	if fsStore[from] == nil then
		error("renamefile: missing " .. from)
	end
	fsStore[to] = fsStore[from]
	fsStore[from] = nil
	return true
end

test("Config: detects executor backend", function()
	assert_eq(Config.backend(), "executor")
	assert_true(Config.available())
	assert_nil(Config.unavailableReason())
end)

test("Config: save/load config roundtrip", function()
	Config.setScope("test")
	local payload = {
		toggles = { god = true, esp = false },
		sliders = { speed = 3.5 },
		meta = { savedAt = "now" },
	}
	local res = Config.saveConfig("default", payload)
	assert_true(res.ok, tostring(res.err))
	local loaded, err = Config.loadConfig("default")
	assert_nil(err)
	assert_eq(loaded, payload)
end)

test("Config: listConfigs + rename + delete", function()
	Config.saveConfig("alpha", { a = 1 })
	Config.saveConfig("beta", { b = 2 })
	local list, err = Config.listConfigs()
	assert_nil(err)
	local hasAlpha, hasBeta = false, false
	for _, name in ipairs(list) do
		if name == "alpha" then
			hasAlpha = true
		end
		if name == "beta" then
			hasBeta = true
		end
	end
	assert_true(hasAlpha and hasBeta, "list must contain saved configs")

	local ren = Config.renameConfig("alpha", "gamma")
	assert_true(ren.ok, tostring(ren.err))
	local after, _ = Config.listConfigs()
	local hasGamma = false
	for _, name in ipairs(after) do
		if name == "gamma" then
			hasGamma = true
		end
	end
	assert_true(hasGamma, "renamed config must appear")
	-- overwrite protection
	local dup = Config.renameConfig("beta", "gamma")
	assert_false(dup.ok, "rename must refuse overwrite by default")
	local dup2 = Config.renameConfig("beta", "gamma", true)
	assert_true(dup2.ok)

	local del = Config.deleteConfig("gamma")
	assert_true(del.ok)
	local gone, _ = Config.loadConfig("gamma")
	assert_nil(gone)
end)

test("Config: invalid config names rejected", function()
	local res = Config.saveConfig("../evil", {})
	assert_false(res.ok)
	assert_not_nil(res.err)
end)

test("Config: window state + autoload roundtrip", function()
	local w = Config.saveWindowState({ x = 0.5, y = 0.5, w = 700, h = 480 })
	assert_true(w.ok, tostring(w.err))
	local state, err = Config.loadWindowState()
	assert_nil(err)
	assert_eq(state, { x = 0.5, y = 0.5, w = 700, h = 480 })

	local a = Config.saveAutoload("default")
	assert_true(a.ok)
	local name = Config.getAutoload()
	assert_eq(name, "default")
	local clear = Config.saveAutoload(nil)
	assert_true(clear.ok)
	local none = Config.getAutoload()
	assert_nil(none, "cleared autoload reads back as nil (file value is 'none')")
end)

test("Config: theme config roundtrip", function()
	local res = Config.saveThemeConfig("mytheme", { accent = { r = 1, g = 0, b = 0 } })
	assert_true(res.ok)
	local data, err = Config.loadThemeConfig("mytheme")
	assert_nil(err)
	assert_eq(data.accent.r, 1)
end)

-- cleanup mock so other suites see a clean _G
test("Config: cleanup mock backend", function()
	_G.writefile = nil
	_G.readfile = nil
	_G.listfiles = nil
	_G.makefolder = nil
	_G.isfolder = nil
	_G.isfile = nil
	_G.delfile = nil
	_G.renamefile = nil
	-- backend reverts to "none"
	assert_eq(Config.backend(), "none")
	assert_false(Config.available())
	assert_not_nil(Config.unavailableReason())
end)
