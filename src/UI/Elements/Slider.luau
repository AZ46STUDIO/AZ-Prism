--!strict
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
-- AZ-Prism · UI/Elements/Slider
-- Stacked layout: label + live value on top, draggable track below.
-- Mouse/touch drag, click-to-jump, keyboard arrows + D-pad when selected.

local Base = require(script.Parent._Base)
local Style = require(script.Parent.Parent.Style)
local Animation = require(script.Parent.Parent.Parent.Core.Animation)
local Color = require(script.Parent.Parent.Parent.Core.Color)
local Util = require(script.Parent.Parent.Parent.Core.Util)

local Slider = {}

-- cfg: { id?, label, min?, max?, default?, rounding?, step?, prefix?, suffix?,
--        callback?, disabled?, visible?, order?, tooltip?, formatValue? }
function Slider.create(ctx: any, group: any, cfg: any): any
	local minV = cfg.min or 0
	local maxV = cfg.max or 100
	if maxV < minV then
		minV, maxV = maxV, minV
	end
	local rounding = cfg.rounding
	if rounding == nil then
		rounding = if (maxV - minV) % 1 == 0 and minV % 1 == 0 then 0 else 2
	end
	local step = cfg.step or (10 ^ -rounding)
	local prefix = cfg.prefix or ""
	local suffix = cfg.suffix or ""

	local handle, row, _baseLabel, _control = Base.create(ctx, group, cfg, "Slider", {
		stacked = true,
		height = 56,
	})
	-- Base's stacked label/control are unused; we build a dedicated layout.
	handle.label.Visible = false
	handle.control.Visible = false

	-- Top line: label + value ----------------------------------------------
	local topLine = Instance.new("Frame")
	topLine.Name = "top"
	topLine.BackgroundTransparency = 1
	topLine.BorderSizePixel = 0
	topLine.Size = UDim2.new(1, 0, 0, 18)
	topLine.Parent = row

	local label2 = Style.label(ctx, {
		name = "label",
		text = cfg.label or "",
		size = UDim2.new(0.6, -4, 1, 0),
		color = "text.primary",
		font = "font.label",
		textSize = "size.textLabel",
		parent = topLine,
	})

	local valueLabel = Style.label(ctx, {
		name = "value",
		text = "",
		size = UDim2.new(0.4, 0, 1, 0),
		position = UDim2.fromScale(1, 0),
		anchor = Vector2.new(1, 0),
		color = "accent.default",
		font = "font.label",
		textSize = "size.textLabel",
		align = Enum.TextXAlignment.Right,
		parent = topLine,
	})
	handle.label = label2

	-- Track -----------------------------------------------------------------
	local trackArea = Instance.new("TextButton")
	trackArea.Name = "track"
	trackArea.AutoButtonColor = false
	trackArea.BackgroundTransparency = 1
	trackArea.BorderSizePixel = 0
	trackArea.Text = ""
	trackArea.Selectable = true
	trackArea.Position = UDim2.fromOffset(0, 26)
	trackArea.Size = UDim2.new(1, 0, 0, 26)
	trackArea.Parent = row

	local track = Instance.new("Frame")
	track.Name = "bar"
	track.AnchorPoint = Vector2.new(0, 0.5)
	track.Position = UDim2.fromScale(0, 0.5)
	track.Size = UDim2.new(1, 0, 0, 6)
	track.BackgroundColor3 = Color3.fromRGB(21, 24, 29)
	track.BorderSizePixel = 0
	Style.register(ctx, track, { BackgroundColor3 = "bg.input" })
	local trackCorner = Instance.new("UICorner")
	trackCorner.CornerRadius = UDim.new(1, 0)
	trackCorner.Parent = track
	track.Parent = trackArea

	local fill = Instance.new("Frame")
	fill.Name = "fill"
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Color3.fromRGB(124, 147, 255)
	fill.BorderSizePixel = 0
	Style.register(ctx, fill, { BackgroundColor3 = "accent.default" })
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(1, 0)
	fillCorner.Parent = fill
	fill.Parent = track

	local knob = Instance.new("Frame")
	knob.Name = "knob"
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Position = UDim2.fromScale(0, 0.5)
	knob.Size = UDim2.fromOffset(14, 14)
	knob.BackgroundColor3 = Color3.fromRGB(233, 236, 241)
	knob.BorderSizePixel = 0
	knob.ZIndex = 2
	Style.register(ctx, knob, { BackgroundColor3 = "text.primary" })
	local knobCorner = Instance.new("UICorner")
	knobCorner.CornerRadius = UDim.new(1, 0)
	knobCorner.Parent = knob
	knob.Parent = track

	-- Focus ring (hover/gamepad)
	local ring = Instance.new("UIStroke")
	ring.Thickness = 2
	ring.Color = Color3.fromRGB(124, 147, 255)
	ring.Transparency = 1
	ring.Parent = trackArea
	Style.register(ctx, ring, { Color = "focus.ring" })

	-- Value logic ------------------------------------------------------------
	local value = Util.clamp(cfg.default or minV, minV, maxV)

	local function format(v: number): string
		if cfg.formatValue then
			local ok, res = pcall(cfg.formatValue, v)
			if ok then
				return tostring(res)
			end
		end
		return prefix .. tostring(Util.round(v, rounding)) .. suffix
	end

	local function render()
		local t = if maxV == minV then 0 else (value - minV) / (maxV - minV)
		fill.Size = UDim2.fromScale(t, 1)
		knob.Position = UDim2.fromScale(t, 0.5)
		valueLabel.Text = format(value)
	end

	local function setValue(v: number, fire: boolean?)
		local clamped = Util.clamp(v, minV, maxV)
		clamped = Util.clamp(Util.round(clamped, rounding), minV, maxV)
		if clamped == value and fire ~= true then
			render()
			return
		end
		value = clamped
		render()
		if fire ~= false then
			handle:fireChanged(value)
		end
	end

	-- Pointer interaction -----------------------------------------------------
	local dragging = false

	local function valueFromX(screenX: number): number
		local absPos = track.AbsolutePosition
		local absSize = track.AbsoluteSize
		local t = 0
		if absSize.X > 0 then
			t = Util.clamp((screenX - absPos.X) / absSize.X, 0, 1)
		end
		return minV + (maxV - minV) * t
	end

	trackArea.InputBegan:Connect(function(input)
		if handle.disabled then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setValue(valueFromX(input.Position.X), true)
		end
	end)

	handle._conns = {}
	if UserInputService then
		table.insert(
			handle._conns,
			UserInputService.InputChanged:Connect(function(input)
				if not dragging then
					return
				end
				if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
					setValue(valueFromX(input.Position.X), true)
				end
			end)
		)
		table.insert(
			handle._conns,
			UserInputService.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					dragging = false
				end
			end)
		)
	end

	-- Focus visibility ----------------------------------------------------------
	trackArea.MouseEnter:Connect(function()
		if not handle.disabled then
			ring.Transparency = 0.55
		end
	end)
	trackArea.MouseLeave:Connect(function()
		if not dragging then
			ring.Transparency = 1
		end
	end)
	trackArea.SelectionGained:Connect(function()
		ring.Transparency = 0
	end)
	trackArea.SelectionLost:Connect(function()
		ring.Transparency = 1
	end)

	-- Keyboard / gamepad stepping --------------------------------------------
	local function nudge(dir: number, big: boolean?)
		if handle.disabled then
			return
		end
		local s = if big then step * 10 else step
		setValue(value + dir * s, true)
	end

	if UserInputService then
		table.insert(
			handle._conns,
			UserInputService.InputBegan:Connect(function(input, processed)
				if processed or handle.disabled then
					return
				end
				local code = input.KeyCode
				if code ~= Enum.KeyCode.Right and code ~= Enum.KeyCode.Left and code ~= Enum.KeyCode.Up
					and code ~= Enum.KeyCode.Down and code ~= Enum.KeyCode.DPadRight and code ~= Enum.KeyCode.DPadLeft
					and code ~= Enum.KeyCode.DPadUp and code ~= Enum.KeyCode.DPadDown then
					return
				end
				-- Use the actual GuiService rather than an injected global.
				local isKeyboard = input.UserInputType == Enum.UserInputType.Keyboard
				if isKeyboard then
					local sel = GuiService.SelectedObject
					if sel and sel:IsA("TextBox") then
						return
					end
					if code == Enum.KeyCode.Right or code == Enum.KeyCode.DPadRight then
						nudge(1)
					elseif code == Enum.KeyCode.Left or code == Enum.KeyCode.DPadLeft then
						nudge(-1)
					elseif code == Enum.KeyCode.Up or code == Enum.KeyCode.DPadUp then
						nudge(1, true)
					else
						nudge(-1, true)
					end
				elseif GuiService.SelectedObject == trackArea then
					if code == Enum.KeyCode.DPadRight or code == Enum.KeyCode.DPadUp then
						nudge(1)
					elseif code == Enum.KeyCode.DPadLeft or code == Enum.KeyCode.DPadDown then
						nudge(-1)
					end
				end
			end)
		)
	end

	-- Public API -----------------------------------------------------------------
	function handle:setValue(v: number | string)
		local n = tonumber(v)
		if n then
			setValue(n, false)
		end
	end

	function handle:getValue(): number
		return value
	end

	function handle:setMin(v: number)
		minV = v
		if maxV < minV then
			maxV = minV
		end
		setValue(value, false)
	end

	function handle:setMax(v: number)
		maxV = v
		if maxV < minV then
			minV = maxV
		end
		setValue(value, false)
	end

	function handle:setRange(lo: number, hi: number)
		minV, maxV = lo, hi
		if maxV < minV then
			minV, maxV = maxV, minV
		end
		setValue(value, false)
	end

	function handle:setLabel(t: string)
		label2.Text = t
	end

	function handle:_onDisabled(disabled: boolean)
		local alpha = if disabled then 0.5 else 0
		label2.TextTransparency = alpha
		valueLabel.TextTransparency = alpha
		fill.BackgroundTransparency = if disabled then 0.6 else 0
		knob.BackgroundTransparency = if disabled then 0.6 else 0
		ring.Transparency = 1
	end

	local baseDestroy = handle.destroy
	function handle:destroy()
		if handle._conns then
			for _, c in ipairs(handle._conns) do
				c:Disconnect()
			end
			handle._conns = nil
		end
		baseDestroy()
	end

	render()
	return handle
end

return Slider
