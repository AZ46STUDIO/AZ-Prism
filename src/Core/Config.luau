--!strict
-- AZ-Prism · Config
-- Persistence layer for window state, script configs and theme configs.
--
-- Backends (auto-detected):
--   1. Executor file API  (writefile/readfile/isfile/isfolder/makefolder)
--      → full support: save/load/list/delete + autoload
--   2. None (Roblox Studio / restricted environments)
--      → everything returns nil + a clear, human-readable reason; the UI
--        disables "remember" options instead of failing silently.
--
-- Storage layout (JSON via Core/Json, no HttpService needed):
--   AZPrism/<scope>/window.json        window geometry + last tab
--   AZPrism/<scope>/configs/<name>.json
--   AZPrism/<scope>/themes/<name>.json
--   AZPrism/<scope>/autoload.txt       name of autoloaded config ("none" clears)
--
-- Secrets policy: configs are plain user data on disk — never store keys,
-- tokens or passwords in them (documented in docs/ARCHITECTURE.md).

local Util = require(script.Parent.Util)
local Json = require(script.Parent.Json)

export type Backend = "executor" | "none"

export type SaveResult = { ok: boolean, err: string? }

local Config = {}

local BASE_DIR = "AZPrism"
local scope = "default"

local function g(): any
	return _G
end

--// Capability detection ---------------------------------------------------

function Config.backend(): Backend
	local env = g()
	if type(env.writefile) == "function" and type(env.readfile) == "function" then
		return "executor"
	end
	return "none"
end

function Config.available(): boolean
	return Config.backend() ~= "none"
end

-- Human-readable explanation for UI hints.
function Config.unavailableReason(): string?
	if Config.available() then
		return nil
	end
	return "Dateizugriff nicht verfügbar – Einstellungen können in dieser Umgebung nicht gespeichert werden (Executor erforderlich)."
end

--// Scope ------------------------------------------------------------------

function Config.setScope(name: string)
	assert(type(name) == "string" and name ~= "", "[AZ-Prism] Config.setScope: name required")
	scope = name:gsub("[^%w%-_ ]", ""):gsub("%s+", "_")
end

function Config.getScope(): string
	return scope
end

local function dir(): string
	return BASE_DIR .. "/" .. scope
end

--// Low level file helpers -------------------------------------------------

local function ensureFolder(path: string)
	local env = g()
	if type(env.isfolder) == "function" and env.isfolder(path) then
		return
	end
	if type(env.makefolder) == "function" then
		pcall(env.makefolder, path)
	end
end

-- Ensures nested folders exist for a file path (everything before last /).
local function ensureParent(filePath: string)
	local parent = filePath:match("^(.*)/[^/]+$")
	if not parent then
		return
	end
	-- create each segment
	local acc = ""
	for segment in parent:gmatch("[^/]+") do
		acc = acc == "" and segment or (acc .. "/" .. segment)
		ensureFolder(acc)
	end
end

--// Raw IO -----------------------------------------------------------------

-- Returns file content or nil + reason.
function Config.readFile(path: string): (string?, string?)
	local env = g()
	if type(env.readfile) ~= "function" then
		return nil, Config.unavailableReason()
	end
	if type(env.isfile) == "function" and not env.isfile(path) then
		return nil, "not_found"
	end
	local ok, content = pcall(env.readfile, path)
	if not ok then
		return nil, tostring(content)
	end
	if type(content) ~= "string" then
		return nil, "read returned non-string"
	end
	return content, nil
end

function Config.writeFile(path: string, content: string): SaveResult
	local env = g()
	if type(env.writefile) ~= "function" then
		return { ok = false, err = Config.unavailableReason() }
	end
	ensureParent(path)
	local ok, err = pcall(env.writefile, path, content)
	if not ok then
		return { ok = false, err = tostring(err) }
	end
	return { ok = true }
end

function Config.deleteFile(path: string): SaveResult
	local env = g()
	if type(env.delfile) ~= "function" then
		return { ok = false, err = "Löschen wird von dieser Umgebung nicht unterstützt." }
	end
	if type(env.isfile) == "function" and not env.isfile(path) then
		return { ok = false, err = "Datei nicht gefunden." }
	end
	local ok, err = pcall(env.delfile, path)
	if not ok then
		return { ok = false, err = tostring(err) }
	end
	return { ok = true }
end

-- Lists file names (without extension) inside a folder; nil + reason on error.
function Config.listFiles(folderPath: string): ({ string }?, string?)
	local env = g()
	if type(env.listfiles) ~= "function" then
		return nil, "Auflisten wird von dieser Umgebung nicht unterstützt."
	end
	if type(env.isfolder) == "function" and not env.isfolder(folderPath) then
		return {}, nil
	end
	local ok, files = pcall(env.listfiles, folderPath)
	if not ok then
		return nil, tostring(files)
	end
	local names = {}
	for _, f in ipairs(files :: any) do
		local name = tostring(f):match("([^/\\]+)$") or tostring(f)
		local base = name:match("^(.*)%.[^%.]+$") or name
		table.insert(names, base)
	end
	table.sort(names)
	return names, nil
end

--// JSON helpers -----------------------------------------------------------

-- Saves a table as JSON at `path`. Creates folders as needed.
function Config.saveJson(path: string, data: any): SaveResult
	local encoded, err = Json.encode(data)
	if not encoded then
		return { ok = false, err = "Serialisierung fehlgeschlagen: " .. tostring(err) }
	end
	return Config.writeFile(path, encoded)
end

-- Loads a JSON table; returns nil + reason ("not_found" | decode error | …).
function Config.loadJson(path: string): (any?, string?)
	local content, rerr = Config.readFile(path)
	if not content then
		return nil, rerr
	end
	local data, derr = Json.decode(content)
	if derr then
		return nil, "Ungültige Config-Datei: " .. derr
	end
	if type(data) ~= "table" then
		return nil, "Ungültige Config-Datei: erwartet wurde ein Objekt."
	end
	return data, nil
end

--// Higher level API -------------------------------------------------------

-- Window state ---------------------------------------------------------------

function Config.saveWindowState(state: any): SaveResult
	return Config.saveJson(dir() .. "/window.json", state)
end

function Config.loadWindowState(): (any?, string?)
	return Config.loadJson(dir() .. "/window.json")
end

-- Names are untrusted even when they come from a persisted autoload file.
local function validName(name: any): boolean
	return type(name) == "string" and name ~= "" and not name:find("[/\\]") and not name:find("%.%.") and not name:find("[%c]")
end

-- Script configs --------------------------------------------------------------

function Config.saveConfig(name: string, data: any): SaveResult
	if not validName(name) then
		return { ok = false, err = "Name darf nicht leer sein oder ungültige Zeichen enthalten." }
	end
	if name:find("[/\\]") or name:find("%.%.") then
		return { ok = false, err = "Ungültige Zeichen im Namen." }
	end
	return Config.saveJson(dir() .. "/configs/" .. name .. ".json", data)
end

function Config.loadConfig(name: string): (any?, string?)
	if not validName(name) then
		return nil, "Ungültiger Name."
	end
	return Config.loadJson(dir() .. "/configs/" .. name .. ".json")
end

function Config.deleteConfig(name: string): SaveResult
	if not validName(name) then return { ok = false, err = "Ungültiger Name." } end
	return Config.deleteFile(dir() .. "/configs/" .. name .. ".json")
end

function Config.listConfigs(): ({ string }?, string?)
	return Config.listFiles(dir() .. "/configs")
end

-- Renames a config; fails when target already exists (unless overwrite).
function Config.renameConfig(from: string, to: string, overwrite: boolean?): SaveResult
	if not validName(from) or not validName(to) then return { ok = false, err = "Ungültiger Name." } end
	local data, err = Config.loadConfig(from)
	if err then
		return { ok = false, err = err }
	end
	if not overwrite then
		local existing = Config.readFile(dir() .. "/configs/" .. to .. ".json")
		if existing then
			return { ok = false, err = "Es existiert bereits eine Config namens „" .. to .. "“." }
		end
	end
	local saved = Config.saveConfig(to, data)
	if not saved.ok then
		return saved
	end
	return Config.deleteConfig(from)
end

-- Autoload ------------------------------------------------------------------

function Config.saveAutoload(name: string?): SaveResult
	if name ~= nil and not validName(name) then return { ok = false, err = "Ungültiger Name." } end
	local value = name or "none"
	return Config.writeFile(dir() .. "/autoload.txt", value)
end

function Config.getAutoload(): (string?, string?)
	local content, err = Config.readFile(dir() .. "/autoload.txt")
	if not content then
		if err == "not_found" then
			return nil, nil
		end
		return nil, err
	end
	content = Util.trim(content)
	if content == "" or content == "none" then
		return nil, nil
	end
	return content, nil
end

function Config.deleteAutoload(): SaveResult
	local path = dir() .. "/autoload.txt"
	local env = g()
	if type(env.delfile) == "function" and (type(env.isfile) ~= "function" or env.isfile(path)) then
		return Config.deleteFile(path)
	end
	return Config.writeFile(path, "none")
end

-- Theme configs (kept separate from script configs) ---------------------------

function Config.saveThemeConfig(name: string, data: any): SaveResult
	if not validName(name) then
		return { ok = false, err = "Name darf nicht leer sein." }
	end
	return Config.saveJson(dir() .. "/themes/" .. name .. ".json", data)
end

function Config.loadThemeConfig(name: string): (any?, string?)
	if not validName(name) then return nil, "Ungültiger Name." end
	return Config.loadJson(dir() .. "/themes/" .. name .. ".json")
end

function Config.deleteThemeConfig(name: string): SaveResult
	if not validName(name) then return { ok = false, err = "Ungültiger Name." } end
	return Config.deleteFile(dir() .. "/themes/" .. name .. ".json")
end

function Config.listThemeConfigs(): ({ string }?, string?)
	return Config.listFiles(dir() .. "/themes")
end

return Config
