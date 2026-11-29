--!strict
-- AZ-Prism · Theme: Light
-- Clean, quiet light theme. Same token structure as Neutral Dark.

local function rgb(r: number, g: number, b: number): { r: number, g: number, b: number }
	return { r = r / 255, g = g / 255, b = b / 255 }
end

return {
	id = "light",
	name = "Light",
	variant = "light",
	author = "AZ-Prism",
	description = "Schlichtes helles Theme mit ruhigen Grautönen.",
	tokens = {
		bg = {
			window = rgb(250, 251, 253), -- #FAFBFD
			base = rgb(245, 246, 248), -- #F5F6F8
			surface = rgb(255, 255, 255),
			elevated = rgb(255, 255, 255),
			input = rgb(238, 240, 244), -- #EEF0F4
		},
		outline = {
			subtle = rgb(224, 227, 232), -- #E0E3E8
			strong = rgb(200, 205, 213), -- #C8CDD5
		},
		text = {
			primary = rgb(28, 31, 36), -- #1C1F24
			secondary = rgb(88, 96, 108), -- #58606C
			muted = rgb(134, 142, 154), -- #868E9A
			onAccent = rgb(255, 255, 255),
			subtle = rgb(180, 186, 196), -- #B4BAC4
		},
		accent = {
			default = rgb(74, 103, 214), -- #4A67D6 (darker for contrast on light)
			hover = rgb(61, 89, 198), -- #3D59C6
			subtle = rgb(74, 103, 214),
			subtleAlpha = 0.12,
			onAccent = rgb(255, 255, 255),
		},
		status = {
			success = rgb(36, 156, 106), -- #249C6A
			warning = rgb(186, 130, 24), -- #BA8218
			danger = rgb(204, 66, 58), -- #CC423A
		},
		focus = {
			ring = rgb(74, 103, 214),
		},
		radius = {
			window = 12,
			panel = 8,
			control = 6,
			menu = 8,
			pill = 999,
		},
		font = {
			heading = "GothamSemibold",
			body = "GothamMedium",
			label = "GothamMedium",
			mono = "Code",
		},
		size = {
			textTitle = 16,
			textLabel = 14,
			textDescription = 13,
			textSmall = 12,
		},
		spacing = {
			base = 4,
			control = 8,
			group = 12,
			content = 16,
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
		},
		window = {
			width = 660,
			height = 440,
			minWidth = 560,
			minHeight = 360,
			sidebarWidth = 168,
		},
	},
	effects = {
		rain = false,
		snow = false,
		matrix = false,
		petals = false,
		logoPulse = true,
	},
	background = {
		type = "color",
		color = rgb(245, 246, 248),
		transparency = 0,
		scope = "window",
	},
}
