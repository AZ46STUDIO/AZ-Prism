--!strict
-- AZ-Prism · Default theme: Neutral Dark
-- Calm, near-neutral dark surfaces with a muted periwinkle accent.
-- See docs/DESIGN.md for the rationale behind each value.

local function rgb(r: number, g: number, b: number): { r: number, g: number, b: number }
	return { r = r / 255, g = g / 255, b = b / 255 }
end

return {
	id = "neutral-dark",
	name = "Neutral Dark",
	variant = "dark",
	author = "AZ-Prism",
	description = "Ruhiger dunkler Standardstil mit gedämpftem Periwinkle-Akzent.",
	tokens = {
		bg = {
			window = rgb(17, 19, 23), -- #111317
			base = rgb(19, 21, 25), -- #131519
			surface = rgb(25, 28, 33), -- #191C21
			elevated = rgb(32, 36, 43), -- #20242B
			input = rgb(21, 24, 29), -- #15181D
		},
		outline = {
			subtle = rgb(39, 44, 52), -- #272C34
			strong = rgb(54, 60, 70), -- #363C46
		},
		text = {
			primary = rgb(233, 236, 241), -- #E9ECF1
			secondary = rgb(166, 173, 184), -- #A6ADB8
			muted = rgb(118, 126, 138), -- #767E8A
			onAccent = rgb(14, 17, 22), -- #0E1116
			subtle = rgb(76, 82, 92), -- #4C525C
		},
		accent = {
			default = rgb(124, 147, 255), -- #7C93FF
			hover = rgb(143, 164, 255), -- #8FA4FF
			subtle = rgb(124, 147, 255), -- alpha applied by consumers
			subtleAlpha = 0.14,
			onAccent = rgb(14, 17, 22),
		},
		status = {
			success = rgb(79, 191, 139), -- #4FBF8B
			warning = rgb(224, 166, 60), -- #E0A63C
			danger = rgb(229, 100, 92), -- #E5645C
		},
		focus = {
			ring = rgb(124, 147, 255),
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
		-- Default theme ships with no ambient effects.
		rain = false,
		snow = false,
		matrix = false,
		petals = false,
		logoPulse = true, -- only visible on the logo/loading screen
	},
	background = {
		type = "color",
		color = rgb(19, 21, 25),
		transparency = 0,
		scope = "window",
	},
}
