--!strict
-- AZ-Prism · UI/Elements/Progress
-- Determinate progress/status bar (also usable for loading states).
--
-- cfg: { id?, label?, value?: 0..1, showValue?, colorToken?, max?: number,
--        order?, disabled?, visible?, tooltip? }
-- Value semantics: `value` is interpreted against `max` (default 1), so
-- both 0..1 and 0..100 styles work (pass max = 100).

local Base = require(script.Parent._Base)
local Style = require(script.Parent.Parent.Style)

local Progress = {}

-- cfg: see header
function Progress.create(ctx: any, group: any, cfg: any): any
	local handle, row, _label, control = Base.create(ctx, group, cfg, "Progress", {
		stacked = cfg.stacked == true or cfg.showValue ~= true,
		height = if cfg.stacked then 46 else 34,
	})

	local maxV = cfg.max or 1
	if maxV <= 0 then
		maxV = 1
	end
	local value = math.clamp((cfg.value or 0) / maxV, 0, 1)
	local colorToken = cfg.colorToken or "accent.default"

	local track = Instance.new("Frame")
	track.Name = "track"
	track.BackgroundColor3 = Color3.fromRGB(21, 24, 29)
	track.BorderSizePixel = 0
	track.Size = UDim2.new(1, 0, 0, 8)
	track.Position = UDim2.new(0, 0, 0, if cfg.showValue and not cfg.stacked then 4 else 13)
	Style.register(ctx, track, { BackgroundColor3 = "bg.input" })
	local tCorner = Instance.new("UICorner")
	tCorner.CornerRadius = UDim.new(1, 0)
	tCorner.Parent = track

	local fill = Instance.new("Frame")
	fill.Name = "fill"
	fill.BackgroundColor3 = Color3.fromRGB(124, 147, 255)
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(value, 1)
	Style.register(ctx, fill, { BackgroundColor3 = colorToken })
	local fCorner = Instance.new("UICorner")
	fCorner.CornerRadius = UDim.new(1, 0)
	fCorner.Parent = fill
	fill.Parent = track

	local percent
	if cfg.showValue then
		percent = Instance.new("TextLabel")
		percent.Name = "percent"
		percent.BackgroundTransparency = 1
		percent.BorderSizePixel = 0
		percent.Font = Enum.Font.GothamMedium
		percent.TextSize = 12
		percent.TextColor3 = Color3.fromRGB(166, 173, 184)
		percent.TextXAlignment = Enum.TextXAlignment.Right
		percent.Text = string.format("%d%%", math.floor(value * 100 + 0.5))
		percent.Position = UDim2.new(0, 0, 0, cfg.stacked and 0 or -2)
		percent.Size = UDim2.new(1, 0, 0, 14)
		Style.register(ctx, percent, { TextColor3 = "text.secondary" })
		percent.Parent = control
	end

	track.Parent = control

	local function refresh()
		fill.Size = UDim2.fromScale(value, 1)
		if percent then
			percent.Text = string.format("%d%%", math.floor(value * 100 + 0.5))
		end
	end

	refresh()

	function handle:getValue(): number
		return value * maxV
	end

	function handle:getFraction(): number
		return value
	end

	--- Silent set (no callback — progress is not user input).
	function handle:setValue(v: number)
		if type(v) ~= "number" then
			return
		end
		value = math.clamp(v / maxV, 0, 1)
		refresh()
	end

	function handle:setColorToken(token: string)
		colorToken = token
		Style.unregister(ctx, fill)
		Style.register(ctx, fill, { BackgroundColor3 = colorToken })
	end

	return handle
end

return Progress
