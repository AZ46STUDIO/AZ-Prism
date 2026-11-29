--!strict
-- AZ-Prism · Icons
-- Icon system with three delivery backends:
--
--   1. "code"  – drawn from primitive frames/lines in pure code (font- and
--                asset-independent). Used for all window-chrome icons so the
--                library works with ZERO uploaded assets.
--   2. "glyph" – Unicode text fallback rendered with a font (availability
--                depends on the font; curated to widely supported symbols).
--   3. "image" – optional sprite atlas (Phase 5): developer uploads the
--                generated atlas PNG to Roblox and registers its id via
--                Icons.setAtlas(). Roblox does NOT render SVG files, so the
--                atlas ships as PNG in the repo, never as SVG.
--
-- Naming: lowercase kebab, category prefix for non-chrome icons, e.g.
--   "close", "chevron-down"            (chrome)
--   "music.play", "status.error"       (library)

local Color = require(script.Parent.Color)

export type IconDef = {
	name: string,
	category: string,
	kind: "code" | "glyph" | "image",
	glyph: string?, -- for kind == "glyph"
	font: string?, -- font name for glyph icons
	description: string?,
}

local Icons = {}

--// Registry ----------------------------------------------------------------

local registry: { [string]: IconDef } = {}

local function def(name: string, category: string, kind: string, glyph: string?, description: string?)
	registry[name] = {
		name = name,
		category = category,
		kind = kind :: any,
		glyph = glyph,
		font = nil,
		description = description,
	}
end

-- Chrome icons drawn as code (font-independent) -----------------------------
for _, n in ipairs({
	"close",
	"minimize",
	"restore",
	"maximize",
	"chevron-up",
	"chevron-down",
	"chevron-left",
	"chevron-right",
	"check",
	"search",
	"plus",
	"minus",
	"drag-handle",
	"spinner",
}) do
	def(n, "chrome", "code")
end

-- Glyph fallbacks (curated: symbols with broad font coverage) ---------------
local GLYPHS: { { string } } = {
	-- name, glyph, description
	{ "status.error", "✕", "Fehler" },
	{ "status.warning", "⚠", "Warnung" },
	{ "status.info", "ℹ", "Info" },
	{ "status.success", "✓", "Erfolg" },
	{ "music.play", "▶", "Abspielen" },
	{ "music.pause", "❚❚", "Pause" },
	{ "music.next", "▶▸", "Nächster Titel" },
	{ "music.prev", "◂◀", "Vorheriger Titel" },
	{ "music.volume", "♪", "Lautstärke" },
	{ "music.playlist", "☰", "Playlist" },
	{ "music.favorite", "★", "Favorit" },
	{ "nav.home", "⌂", "Start" },
	{ "nav.settings", "⚙", "Einstellungen" },
	{ "nav.search", "⌕", "Suche" },
	{ "nav.folder", "▣", "Ordner" },
	{ "nav.image", "🖼", "Bild" },
	{ "nav.palette", "◐", "Farbe" },
	{ "nav.keyboard", "⌨", "Tastatur" },
	{ "nav.gamepad", "◉", "Gamepad" },
	{ "nav.user", "☺", "Spieler" },
	{ "action.save", "💾", "Speichern" },
	{ "action.load", "⇲", "Laden" },
	{ "action.copy", "⎘", "Kopieren" },
	{ "action.paste", "📋", "Einfügen" },
	{ "action.delete", "🗑", "Löschen" },
	{ "action.reset", "↺", "Zurücksetzen" },
	{ "action.pin", "📌", "Anheften" },
	{ "effect.star", "✦", "Effekt" },
	{ "effect.ice", "❄", "Eis" },
	{ "effect.cat", "𓃠", "Katze" },
	{ "effect.bear", "🐻", "Bär" },
	{ "effect.matrix", "⣿", "Matrix" },
	{ "theme.sakura", "🌸", "Sakura" },
	{ "theme.rain", "☂", "Regen" },
	{ "theme.sunset", "☀", "Sunset" },
	{ "theme.snow", "❄", "Schnee" },
	{ "weapon.sword", "†", "Waffe" },
	{ "weapon.shield", "⛨", "Schild" },
	{ "weapon.scope", "✛", "Fadenkreuz" },
}

for _, entry in ipairs(GLYPHS) do
	local category = entry[1]:match("^([^%.]+)") or "misc"
	def(entry[1], category, "glyph", entry[2], entry[3])
end

--// Atlas (Phase 5 upgrade path) -------------------------------------------

local atlas: { image: string, rects: { [string]: { x: number, y: number, w: number, h: number } } }? = nil

-- Registers a sprite atlas. `image` is a Roblox image id/asset id the
-- developer uploaded (never assumed to exist).
function Icons.setAtlas(image: string, rects: any)
	atlas = { image = image, rects = rects }
end

function Icons.clearAtlas()
	atlas = nil
end

function Icons.getAtlas()
	return atlas
end

--// Lookup ------------------------------------------------------------------

function Icons.get(name: string): IconDef?
	local d = registry[name]
	if d then
		return d
	end
	-- Atlas override: if a rect exists for this name, render as image.
	if atlas and atlas.rects[name] then
		return { name = name, category = "atlas", kind = "image", description = nil }
	end
	return nil
end

function Icons.list(category: string?): { IconDef }
	local out = {}
	for _, d in pairs(registry) do
		if category == nil or d.category == category then
			table.insert(out, d)
		end
	end
	table.sort(out, function(a, b)
		return a.name < b.name
	end)
	return out
end

function Icons.register(custom: IconDef)
	assert(type(custom) == "table" and type(custom.name) == "string", "[AZ-Prism] Icons.register: name required")
	registry[custom.name] = custom
end

function Icons.exists(name: string): boolean
	return Icons.get(name) ~= nil
end

--// Rendering ---------------------------------------------------------------

local function rgbTable(c: any): Color3
	if typeof(c) == "Color3" then
		return c
	end
	return Color.toColor3(c)
end

local function add(parent: Instance, child: Instance)
	child.Parent = parent
end

-- Draws a straight line inside a size×size box from (x1,y1) to (x2,y2)
-- in a 0..1 coordinate space. Returns a Frame.
local function makeLine(size: number, x1: number, y1: number, x2: number, y2: number, thickness: number, color: Color3): Frame
	local dx = (x2 - x1) * size
	local dy = (y2 - y1) * size
	local len = math.sqrt(dx * dx + dy * dy)
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale((x1 + x2) / 2, (y1 + y2) / 2)
	frame.Size = UDim2.fromOffset(math.max(len, 1), thickness)
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Rotation = math.deg(math.atan2(dy, dx))
	frame.Name = "line"
	return frame
end

-- Renders an icon into a new Frame of `size` px. `color` may be Color3 or
-- {r,g,b} token. The caller owns the returned frame (parent it, destroy it).
function Icons.render(name: string, size: number?, color: any, state: { [string]: any }?): Frame
	local px = size or 16
	local c = rgbTable(color or Color3.fromRGB(200, 200, 200))
	local box = Instance.new("Frame")
	box.Name = "icon:" .. name
	box.Size = UDim2.fromOffset(px, px)
	box.BackgroundTransparency = 1
	box.BorderSizePixel = 0
	box.ClipsDescendants = false

	local d = Icons.get(name)

	if d and d.kind == "image" and atlas then
		local rect = atlas.rects[name]
		if rect then
			local img = Instance.new("ImageLabel")
			img.BackgroundTransparency = 1
			img.Size = UDim2.fromScale(1, 1)
			img.Image = atlas.image
			img.ImageRectOffset = Vector2.new(rect.x, rect.y)
			img.ImageRectSize = Vector2.new(rect.w, rect.h)
			img.ScaleType = Enum.ScaleType.Stretch
			img.Parent = box
			return box
		end
	end

	if d and d.kind == "glyph" and d.glyph then
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Text = d.glyph
		label.TextColor3 = c
		label.TextScaled = true
		label.Font = Enum.Font.GothamMedium
		label.Name = "glyph"
		label.Parent = box
		return box
	end

	-- kind == "code" (or unknown → generic dot)
	local t = math.max(1.4, px * 0.11) -- line thickness scales with icon size

	if name == "close" then
		add(box, makeLine(px, 0.28, 0.28, 0.72, 0.72, t, c))
		add(box, makeLine(px, 0.72, 0.28, 0.28, 0.72, t, c))
	elseif name == "minimize" then
		add(box, makeLine(px, 0.26, 0.55, 0.74, 0.55, t, c))
	elseif name == "maximize" then
		local stroke = Instance.new("UIStroke")
		local r = Instance.new("Frame")
		r.Size = UDim2.fromScale(0.62, 0.62)
		r.Position = UDim2.fromScale(0.19, 0.19)
		r.BackgroundColor3 = c
		r.BackgroundTransparency = 1
		r.BorderSizePixel = 0
		stroke.Color = c
		stroke.Thickness = t
		stroke.Parent = r
		r.Parent = box
	elseif name == "restore" then
		local back = Instance.new("Frame")
		back.Size = UDim2.fromScale(0.5, 0.5)
		back.Position = UDim2.fromScale(0.2, 0.14)
		back.BackgroundColor3 = c
		back.BackgroundTransparency = 1
		back.BorderSizePixel = 0
		local s1 = Instance.new("UIStroke")
		s1.Color = c
		s1.Thickness = t
		s1.Parent = back
		back.Parent = box
		add(box, makeLine(px, 0.3, 0.78, 0.8, 0.78, t, c))
		add(box, makeLine(px, 0.3, 0.66, 0.3, 0.78, t, c))
		add(box, makeLine(px, 0.3, 0.78, 0.42, 0.78, t, c))
	elseif name == "chevron-down" or name == "chevron-up" or name == "chevron-left" or name == "chevron-right" then
		local angles: { [string]: number } = {
			["chevron-down"] = 45,
			["chevron-up"] = -135,
			["chevron-left"] = -90,
			["chevron-right"] = 90,
		}
		-- Draw as two strokes forming a V, rotated per direction.
		local rot = angles[name] or 45
		local a = makeLine(px, 0.3, 0.5, 0.5, 0.68, t, c)
		local b = makeLine(px, 0.5, 0.68, 0.7, 0.5, t, c)
		-- group them so we can rotate around center
		local holder = Instance.new("Frame")
		holder.Size = UDim2.fromScale(1, 1)
		holder.BackgroundTransparency = 1
		holder.Rotation = rot
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		holder.Position = UDim2.fromScale(0.5, 0.5)
		a.Parent = holder
		b.Parent = holder
		holder.Parent = box
	elseif name == "check" then
		add(box, makeLine(px, 0.26, 0.54, 0.45, 0.72, t, c))
		add(box, makeLine(px, 0.45, 0.72, 0.76, 0.32, t, c))
	elseif name == "search" then
		local ring = Instance.new("Frame")
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Position = UDim2.fromScale(0.44, 0.44)
		ring.Size = UDim2.fromScale(0.5, 0.5)
		ring.BackgroundColor3 = c
		ring.BackgroundTransparency = 1
		ring.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = ring
		local stroke = Instance.new("UIStroke")
		stroke.Color = c
		stroke.Thickness = t
		stroke.Parent = ring
		ring.Parent = box
		add(box, makeLine(px, 0.68, 0.68, 0.82, 0.82, t, c))
	elseif name == "plus" then
		add(box, makeLine(px, 0.5, 0.26, 0.5, 0.74, t, c))
		add(box, makeLine(px, 0.26, 0.5, 0.74, 0.5, t, c))
	elseif name == "minus" then
		add(box, makeLine(px, 0.26, 0.5, 0.74, 0.5, t, c))
	elseif name == "drag-handle" then
		for _, y in ipairs({ 0.36, 0.5, 0.64 }) do
			add(box, makeLine(px, 0.34, y, 0.66, y, t, c))
		end
	elseif name == "spinner" then
		-- Ring segment: full circle stroke with a transparency gradient gap.
		local ring = Instance.new("Frame")
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Position = UDim2.fromScale(0.5, 0.5)
		ring.Size = UDim2.fromScale(0.8, 0.8)
		ring.BackgroundColor3 = c
		ring.BackgroundTransparency = 1
		ring.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = ring
		local stroke = Instance.new("UIStroke")
		stroke.Color = c
		stroke.Thickness = t
		stroke.Transparency = 0.85
		stroke.Parent = ring
		local grad = Instance.new("UIGradient")
		grad.Rotation = 90
		grad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0, 0, 0))
		grad.Parent = ring
		ring.Name = "ring"
		ring.Parent = box
	else
		-- unknown icon: small dot so layout stays stable
		local dot = Instance.new("Frame")
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.fromScale(0.5, 0.5)
		dot.Size = UDim2.fromOffset(t * 2, t * 2)
		dot.BackgroundColor3 = c
		dot.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = dot
		dot.Parent = box
	end

	return box
end

return Icons
