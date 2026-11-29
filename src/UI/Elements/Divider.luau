--!strict
-- AZ-Prism · UI/Elements/Divider
-- Horizontal separator, optionally with a centered/left caption.

local Base = require(script.Parent._Base)
local Style = require(script.Parent.Parent.Style)

local Divider = {}

-- cfg: { id?, text?, order?, visible? }
function Divider.create(ctx: any, group: any, cfg: any): any
	local handle, row, label = Base.create(ctx, group, cfg, "Divider", {
		stacked = true,
		height = if cfg.text then 22 else 9,
	})
	handle.control.Visible = false
	label.Visible = false

	local line = Instance.new("Frame")
	line.Name = "line"
	line.BackgroundColor3 = Color3.fromRGB(39, 44, 52)
	line.BorderSizePixel = 0
	line.Size = UDim2.new(1, 0, 0, 1)
	line.Position = UDim2.new(0, 0, 0.5, 0)
	Style.register(ctx, line, { BackgroundColor3 = "outline.subtle" })
	line.Parent = row

	if cfg.text then
		local caption = Style.label(ctx, {
			name = "caption",
			text = cfg.text,
			size = UDim2.fromOffset(0, 16),
			color = "text.muted",
			font = "font.body",
			textSize = "size.textDescription",
			align = Enum.TextXAlignment.Center,
			parent = row,
		})
		caption.AutomaticSize = Enum.AutomaticSize.X
		caption.AnchorPoint = Vector2.new(0.5, 0.5)
		caption.Position = UDim2.fromScale(0.5, 0.5)
		caption.ZIndex = 2
		-- chip background so the line doesn't run through the text
		local chipBg = Instance.new("Frame")
		chipBg.Name = "chip"
		chipBg.AnchorPoint = Vector2.new(0.5, 0.5)
		chipBg.Position = UDim2.fromScale(0.5, 0.5)
		chipBg.Size = UDim2.fromOffset(caption.TextBounds.X + 16, 16)
		chipBg.BackgroundColor3 = Color3.fromRGB(25, 28, 33)
		chipBg.BorderSizePixel = 0
		chipBg.ZIndex = 1
		Style.register(ctx, chipBg, { BackgroundColor3 = "bg.surface" })
		chipBg.Parent = row
		caption:GetPropertyChangedSignal("TextBounds"):Connect(function()
			chipBg.Size = UDim2.fromOffset(caption.TextBounds.X + 16, 16)
		end)
	end

	function handle:setValue(v: any)
		-- divider has no value; accepted for API uniformity
	end

	function handle:getValue(): any
		return nil
	end

	function handle:_onDisabled(disabled: boolean)
		line.BackgroundTransparency = if disabled then 0.6 else 0
	end

	return handle
end

return Divider
