--!strict
-- AZ-Prism · UI/Elements/Toggle
-- Pill switch with animated knob. Inline layout (label left, switch right).

local Base = require(script.Parent._Base)
local Style = require(script.Parent.Parent.Style)
local Animation = require(script.Parent.Parent.Parent.Core.Animation)
local Color = require(script.Parent.Parent.Parent.Core.Color)

local Toggle = {}

-- cfg: { id?, label, default?, callback?, disabled?, visible?, order?, tooltip? }
function Toggle.create(ctx: any, group: any, cfg: any): any
	local handle, row, label, control = Base.create(ctx, group, cfg, "Toggle", {
		labelWidth = 0.6,
	})
	handle.value = cfg.default == true

	-- Switch -----------------------------------------------------------------
	local sw = Instance.new("TextButton")
	sw.Name = "switch"
	sw.AutoButtonColor = false
	sw.BorderSizePixel = 0
	sw.Text = ""
	sw.Selectable = true
	sw.AnchorPoint = Vector2.new(1, 0.5)
	sw.Position = UDim2.fromScale(1, 0.5)
	sw.Size = UDim2.fromOffset(40, 22)
	sw.BackgroundColor3 = Color3.fromRGB(21, 24, 29)
	Style.register(ctx, sw, { BackgroundColor3 = "bg.input" })
	local swCorner = Instance.new("UICorner")
	swCorner.CornerRadius = UDim.new(1, 0)
	swCorner.Parent = sw
	local swStroke = Instance.new("UIStroke")
	swStroke.Thickness = 1
	swStroke.Color = Color3.fromRGB(54, 60, 70)
	Style.register(ctx, swStroke, { Color = "outline.strong" })
	swStroke.Parent = sw

	local knob = Instance.new("Frame")
	knob.Name = "knob"
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Position = UDim2.new(0, 11, 0.5, 0)
	knob.Size = UDim2.fromOffset(16, 16)
	knob.BackgroundColor3 = Color3.fromRGB(166, 173, 184)
	knob.BorderSizePixel = 0
	Style.register(ctx, knob, { BackgroundColor3 = "text.secondary" })
	local knobCorner = Instance.new("UICorner")
	knobCorner.CornerRadius = UDim.new(1, 0)
	knobCorner.Parent = knob
	knob.Parent = sw

	sw.Parent = control

	-- Visual application -------------------------------------------------------
	local function apply(value: boolean, instant: boolean?)
		local targetPos = if value then UDim2.new(0, 29, 0.5, 0) else UDim2.new(0, 11, 0.5, 0)
		local bgTarget = if value then ctx.theme:get("accent.default") else ctx.theme:get("bg.input")
		local knobTarget = if value then ctx.theme:get("text.onAccent") or ctx.theme:get("accent.onAccent") else ctx.theme:get("text.secondary")

		if instant or not Animation.isMotionEnabled() then
			knob.Position = targetPos
			if bgTarget then
				sw.BackgroundColor3 = Color3.fromRGB(
					math.floor((bgTarget :: any).r * 255 + 0.5),
					math.floor((bgTarget :: any).g * 255 + 0.5),
					math.floor((bgTarget :: any).b * 255 + 0.5)
				)
			end
			if knobTarget then
				knob.BackgroundColor3 = Color3.fromRGB(
					math.floor((knobTarget :: any).r * 255 + 0.5),
					math.floor((knobTarget :: any).g * 255 + 0.5),
					math.floor((knobTarget :: any).b * 255 + 0.5)
				)
			end
		else
			Animation.to(knob, { Position = targetPos }, { duration = 0.16, style = Enum.EasingStyle.Quint })
			if bgTarget then
				Animation.to(sw, { BackgroundColor3 = Color.toColor3(bgTarget) }, { duration = 0.16 })
			end
			if knobTarget then
				Animation.to(knob, { BackgroundColor3 = Color.toColor3(knobTarget) }, { duration = 0.16 })
			end
		end

		-- keep sw stroke consistent while on
		swStroke.Transparency = if value then 1 else 0
	end

	local function setValue(value: boolean, fire: boolean?)
		value = value == true
		if handle._destroyed then
			return
		end
		if handle.value == value and fire ~= true then
			apply(value, true)
			return
		end
		handle.value = value
		apply(value, false)
		if fire ~= false then
			handle:fireChanged(value)
		end
	end

	local function click()
		if handle.disabled then
			return
		end
		setValue(not handle.value, true)
	end

	sw.MouseButton1Click:Connect(click)

	-- keyboard/gamepad: Space/A activates when selected (Roblox fires
	-- MouseButton1Click for gamepad A on selectable TextButtons)
	function handle:setValue(v: boolean)
		setValue(v, false)
	end

	function handle:getValue(): boolean
		return handle.value
	end

	function handle:_onDisabled(disabled: boolean)
		sw.AutoButtonColor = false
		local baseAlpha = if disabled then 0.5 else 0
		knob.BackgroundTransparency = baseAlpha
		for _, d in ipairs(sw:GetDescendants()) do
			if d:IsA("UIStroke") then
				d.Transparency = if disabled then 0.6 else (if handle.value then 1 else 0)
			end
		end
		label.TextTransparency = if disabled then 0.5 else 0
	end

	-- initial
	apply(handle.value, true)

	return handle
end

return Toggle
