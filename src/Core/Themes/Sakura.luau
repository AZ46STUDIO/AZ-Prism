--!strict
-- AZ-Prism theme: Sakura
-- Warmes Sakura-Pastell auf Weiß — weich, hell, freundlich.

local function rgb(r: number, g: number, b: number): { r: number, g: number, b: number }
	return { r = r / 255, g = g / 255, b = b / 255 }
end

return {
	id = "sakura",
	name = "Sakura",
	variant = "light",
	author = "AZ-Prism",
	description = "Warmes Sakura-Pastell auf Weiß — weich, hell, freundlich.",
	tokens = {
		bg = {
			window = rgb(255, 250, 251),
			base = rgb(255, 240, 244),
			surface = rgb(255, 231, 238),
			elevated = rgb(255, 225, 233),
			input = rgb(255, 245, 248),
		},
		outline = {
			subtle = rgb(240, 205, 215),
			strong = rgb(226, 175, 190),
		},
		text = {
			primary = rgb(59, 43, 49),
			secondary = rgb(138, 107, 116),
			muted = rgb(170, 138, 147),
			onAccent = rgb(255, 255, 255),
			subtle = rgb(196, 166, 175),
		},
		accent = {
			default = rgb(232, 106, 139),
			hover = rgb(240, 132, 164),
			subtle = rgb(232, 106, 139),
			subtleAlpha = 0.14,
			onAccent = rgb(255, 255, 255),
		},
		status = {
			success = rgb(52, 168, 116),
			warning = rgb(198, 140, 40),
			danger = rgb(214, 69, 80),
		},
		focus = {
			ring = rgb(232, 106, 139),
		},
		radius = {
			window = 12,
			panel = 10,
			control = 8,
			menu = 10,
			pill = 999,
		},
		font = {
			title = "GothamSemibold",
			heading = "GothamSemibold",
			label = "GothamMedium",
			body = "GothamMedium",
			mono = "Code",
		},
		size = {
			textTitle = 17,
			textLabel = 14,
			textDescription = 12,
			textSmall = 12,
		},
		spacing = {
			base = 4,
			control = 8,
			group = 12,
			content = 16,
		},
	},
}
