--!strict
local UserInputService = game:GetService("UserInputService")
-- AZ-Prism · UI/Elements/ColorPicker
-- Self-developed color picker: SV area, hue bar, alpha bar, HEX + RGB
-- inputs with strict validation, preview swatch, reset. Popup lives in the
-- window overlay (never clipped); closes on outside click, Escape, window
-- hide/minimize/destroy, or programmatically.

local Base = require(script.Parent._Base)
local Style = require(script.Parent.Parent.Style)
local Icons = require(script.Parent.Parent.Parent.Core.Icons)
local ColorPickerState = require(script.Parent.Parent.Parent.Core.ColorPickerState)

local ColorPicker = {}

local POPUP_W = 228
local SV_W, SV_H = 212, 130
local BAR_H = 14
local PAD = 8

local function checker(parent: Frame, width: number, height: number, cell: number)
	local cols = math.ceil(width / cell)
	local rows = math.ceil(height / cell)
	for r = 0, rows - 1 do
		for c = 0, cols - 1 do
			local sq = Instance.new("Frame")
			sq.Name = "check"
			sq.BorderSizePixel = 0
			sq.Size = UDim2.fromOffset(cell, cell)
			sq.Position = UDim2.fromOffset(c * cell, r * cell)
			sq.BackgroundColor3 = if (r + c) % 2 == 0
				then Color3.fromRGB(160, 160, 160)
				else Color3.fromRGB(220, 220, 220)
			sq.ZIndex = 1
			sq.Parent = parent
		end
	end
end

-- cfg: { id?, label, default?: hex, alpha?: 0..1, callback?, order?,
--        disabled?, visible?, tooltip? }
function ColorPicker.create(ctx: any, group: any, cfg: any): any
	local handle, row, _label, control = Base.create(ctx, group, cfg, "ColorPicker", {
		stacked = false,
		height = 30,
	})

	local state = ColorPickerState.new({
		hex = cfg.default or "#FFFFFF",
		alpha = cfg.alpha or 1,
	})
	local silent = false
	local isOpen = false
	local popup: Frame? = nil
	local outsideConn: RBXScriptConnection? = nil
	local escapeConn: RBXScriptConnection? = nil
	local stateConn: any = nil

	-- widget refs (assigned while popup exists)
	local svArea: Frame?, svKnob: Frame?, svGradV: any
	local hueBar: Frame?, hueKnob: Frame?
	local alphaBar: Frame?, alphaGrad: any, alphaKnob: Frame?
	local hexBox: TextBox?, hexStroke: UIStroke?
	local rBox: TextBox?, gBox: TextBox?, bBox: TextBox?

	--// Trigger (swatch) -----------------------------------------------------

	local trigger = Instance.new("TextButton")
	trigger.Name = "swatch-trigger"
	trigger.AutoButtonColor = false
	trigger.BackgroundColor3 = Color3.fromRGB(21, 24, 29)
	trigger.BorderSizePixel = 0
	trigger.Text = ""
	trigger.Selectable = true
	trigger.Size = UDim2.fromScale(1, 1)
	Style.register(ctx, trigger, { BackgroundColor3 = "bg.input" })
	local tCorner = Instance.new("UICorner")
	tCorner.CornerRadius = UDim.new(0, 6)
	tCorner.Parent = trigger

	local chipHolder = Instance.new("Frame")
	chipHolder.Name = "chip"
	chipHolder.Size = UDim2.fromOffset(18, 18)
	chipHolder.Position = UDim2.fromOffset(7, 6)
	chipHolder.BorderSizePixel = 0
	chipHolder.ClipsDescendants = true
	chipHolder.ZIndex = 2
	local chipCorner = Instance.new("UICorner")
	chipCorner.CornerRadius = UDim.new(0, 4)
	chipCorner.Parent = chipHolder
	checker(chipHolder, 18, 18, 6)
	chipHolder.Parent = trigger

	local chip = Instance.new("Frame")
	chip.Name = "color"
	chip.Size = UDim2.fromScale(1, 1)
	chip.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	chip.BorderSizePixel = 0
	chip.ZIndex = 3
	local chipCorner2 = Instance.new("UICorner")
	chipCorner2.CornerRadius = UDim.new(0, 4)
	chipCorner2.Parent = chip
	chip.Parent = chipHolder

	local hexLabel = Style.label(ctx, {
		name = "hex",
		text = "#FFFFFF",
		size = UDim2.new(1, -70, 1, 0),
		position = UDim2.fromOffset(32, 0),
		color = "text.primary",
		font = "font.mono",
		textSize = "size.textLabel",
		align = Enum.TextXAlignment.Left,
		parent = trigger,
	})
	local chevron = Icons.render("chevron-down", 12, Color3.fromRGB(166, 173, 184))
	chevron.AnchorPoint = Vector2.new(1, 0.5)
	chevron.Position = UDim2.new(1, -8, 0.5, 0)
	chevron.ZIndex = 4
	chevron.Parent = trigger
	trigger.Parent = control

	--// Shared helpers --------------------------------------------------------

	local function markInvalid(box: TextBox, stroke: UIStroke)
		stroke.Color = Color3.fromRGB(229, 100, 92)
		stroke.Transparency = 0
		task.delay(1.2, function()
			if box.Parent then
				stroke.Color = Color3.fromRGB(54, 60, 70)
				stroke.Transparency = 0.35
			end
		end)
	end

	local function syncTrigger()
		local rgb = state:getRGB()
		chip.BackgroundColor3 = Color3.fromRGB(
			math.floor(rgb.r * 255 + 0.5),
			math.floor(rgb.g * 255 + 0.5),
			math.floor(rgb.b * 255 + 0.5)
		)
		local hexText = state:getHex(true)
		hexLabel.Text = hexText
		-- popup widgets
		if svArea and svKnob then
			svArea.BackgroundColor3 = Color3.fromHSV(state:getHSV().h / 360, 1, 1)
			svKnob.Position = UDim2.fromOffset(state:getHSV().s * SV_W, (1 - state:getHSV().v) * SV_H)
		end
		if hueBar and hueKnob then
			hueKnob.Position = UDim2.fromOffset((state:getHSV().h / 360) * SV_W, -2)
		end
		if alphaBar and alphaKnob and alphaGrad then
			alphaGrad.Color = ColorSequence.new(chip.BackgroundColor3, chip.BackgroundColor3)
			alphaKnob.Position = UDim2.fromOffset(state:getAlpha() * SV_W, -2)
		end
		-- text fields: never clobber while the user is typing in them
		if hexBox and not hexBox:IsFocused() then
			hexBox.Text = hexText
		end
		if rBox and not rBox:IsFocused() then
			rBox.Text = state:getChannelText("r")
		end
		if gBox and not gBox:IsFocused() then
			gBox.Text = state:getChannelText("g")
		end
		if bBox and not bBox:IsFocused() then
			bBox.Text = state:getChannelText("b")
		end
	end

	local function commit()
		if silent then
			return
		end
		handle:fireChanged(state:getHex(true))
	end

	stateConn = state.onChanged:Connect(function()
		syncTrigger()
		commit()
	end)

	--// Drag helper -----------------------------------------------------------

	local function beginDrag(area: GuiObject, apply: (fx: number, fy: number) -> ())
		local moved = false
		local moveConn: RBXScriptConnection? = nil
		local endConn: RBXScriptConnection? = nil

		local function applyFrom(input: InputObject)
			local abs = area.AbsolutePosition
			local size = area.AbsoluteSize
			local fx = if size.X > 0 then (input.Position.X - abs.X) / size.X else 0
			local fy = if size.Y > 0 then (input.Position.Y - abs.Y) / size.Y else 0
			apply(math.clamp(fx, 0, 1), math.clamp(fy, 0, 1))
			moved = true
		end

		area.InputBegan:Connect(function(input, processed)
			if processed then
				return
			end
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				applyFrom(input)
				moveConn = UserInputService.InputChanged:Connect(function(changed)
					if changed.UserInputType == Enum.UserInputType.MouseMovement or changed.UserInputType == Enum.UserInputType.Touch then
						applyFrom(changed)
					end
				end)
				endConn = UserInputService.InputEnded:Connect(function(ended)
					if ended.UserInputType == Enum.UserInputType.MouseButton1 or ended.UserInputType == Enum.UserInputType.Touch then
						if moveConn then
							moveConn:Disconnect()
							moveConn = nil
						end
						if endConn then
							endConn:Disconnect()
							endConn = nil
						end
					end
				end)
			end
		end)

		-- keyboard / D-pad nudge (when this control has focus, not a textbox)
		area.InputBegan:Connect(function(input, processed)
			if processed or input.UserInputType ~= Enum.UserInputType.Keyboard then
				return
			end
			local k = input.KeyCode
			if k ~= Enum.KeyCode.Left and k ~= Enum.KeyCode.Right and k ~= Enum.KeyCode.Up and k ~= Enum.KeyCode.Down and k ~= Enum.KeyCode.DPadLeft and k ~= Enum.KeyCode.DPadRight and k ~= Enum.KeyCode.DPadUp and k ~= Enum.KeyCode.DPadDown then
				return
			end
			local hsv = state:getHSV()
			if area == svArea then
				local ds = if k == Enum.KeyCode.Left or k == Enum.KeyCode.DPadLeft then -0.02 elseif k == Enum.KeyCode.Right or k == Enum.KeyCode.DPadRight then 0.02 else 0
				local dv = if k == Enum.KeyCode.Up or k == Enum.KeyCode.DPadUp then 0.02 elseif k == Enum.KeyCode.Down or k == Enum.KeyCode.DPadDown then -0.02 else 0
				state:setHSV(hsv.h, hsv.s + ds, hsv.v + dv)
			elseif area == hueBar then
				local dh = if k == Enum.KeyCode.Left or k == Enum.KeyCode.DPadLeft then -4 elseif k == Enum.KeyCode.Right or k == Enum.KeyCode.DPadRight then 4 else 0
				if dh ~= 0 then
					state:setHue(hsv.h + dh)
				end
			elseif area == alphaBar then
				local da = if k == Enum.KeyCode.Left or k == Enum.KeyCode.DPadLeft then -0.04 elseif k == Enum.KeyCode.Right or k == Enum.KeyCode.DPadRight then 0.04 else 0
				if da ~= 0 then
					state:setAlpha(state:getAlpha() + da)
				end
			end
		end)

		return function()
			if moveConn then
				moveConn:Disconnect()
			end
			if endConn then
				endConn:Disconnect()
			end
			return moved
		end
	end

	--// Popup -----------------------------------------------------------------

	local function close()
		if outsideConn then
			outsideConn:Disconnect()
			outsideConn = nil
		end
		if escapeConn then
			escapeConn:Disconnect()
			escapeConn = nil
		end
		if popup then
			Style.unregister(ctx, popup)
			for _, d in ipairs(popup:GetDescendants()) do
				Style.unregister(ctx, d)
			end
			popup:Destroy()
			popup = nil
		end
		svArea, svKnob, svGradV = nil, nil, nil
		hueBar, hueKnob = nil, nil
		alphaBar, alphaGrad, alphaKnob = nil, nil, nil
		hexBox, hexStroke = nil, nil
		rBox, gBox, bBox = nil, nil, nil
		isOpen = false
		local set = (ctx :: any)._openPopups
		if set then
			set[close] = nil
		end
	end

	local function makeBox(parent: Frame, width: number, x: number, y: number, placeholder: string): (TextBox, UIStroke)
		local box = Instance.new("TextBox")
		box.Name = "field"
		box.BackgroundColor3 = Color3.fromRGB(21, 24, 29)
		box.BorderSizePixel = 0
		box.Text = ""
		box.PlaceholderText = placeholder
		box.Font = Enum.Font.Code
		box.TextSize = 13
		box.TextColor3 = Color3.fromRGB(233, 236, 241)
		box.PlaceholderColor3 = Color3.fromRGB(118, 126, 138)
		box.ClearTextOnFocus = false
		box.TextXAlignment = Enum.TextXAlignment.Center
		box.Size = UDim2.fromOffset(width, 26)
		box.Position = UDim2.fromOffset(x, y)
		Style.register(ctx, box, {
			BackgroundColor3 = "bg.input",
			TextColor3 = "text.primary",
			PlaceholderColor3 = "text.muted",
			Font = "font.mono",
		})
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 6)
		c.Parent = box
		local st = Instance.new("UIStroke")
		st.Thickness = 1
		st.Color = Color3.fromRGB(54, 60, 70)
		st.Transparency = 0.35
		Style.register(ctx, st, { Color = "outline.strong" })
		st.Parent = box
		box.Parent = parent
		return box, st
	end

	local function openPopup()
		if isOpen or handle.disabled or handle._destroyed then
			return
		end
		local overlay = (ctx :: any).overlay
		if not overlay then
			return
		end
		isOpen = true

		local p = Instance.new("Frame")
		p.Name = "color-popup"
		p.BackgroundColor3 = Color3.fromRGB(23, 26, 31)
		p.BorderSizePixel = 0
		p.ZIndex = 50
		p.ClipsDescendants = true
		Style.register(ctx, p, { BackgroundColor3 = "bg.surface" })
		local pCorner = Instance.new("UICorner")
		pCorner.CornerRadius = UDim.new(0, 8)
		pCorner.Parent = p
		local pStroke = Instance.new("UIStroke")
		pStroke.Thickness = 1
		pStroke.Color = Color3.fromRGB(54, 60, 70)
		Style.register(ctx, pStroke, { Color = "outline.strong" })
		pStroke.Parent = p

		local contentH = PAD + SV_H + 8 + BAR_H + 6 + BAR_H + 10 + 26 + 6 + 26 + PAD + 30
		p.Size = UDim2.fromOffset(POPUP_W, contentH)

		local pos = trigger.AbsolutePosition
		local cam = if workspace ~= nil then workspace.CurrentCamera else nil
		local x = pos.X
		if cam and cam.ViewportSize then
			x = math.clamp(x, 4, math.max(4, cam.ViewportSize.X - POPUP_W - 4))
		end
		p.Position = UDim2.fromOffset(x, pos.Y + trigger.AbsoluteSize.Y + 4)

		local y = PAD

		-- SV area --------------------------------------------------------------
		local sv = Instance.new("Frame")
		sv.Name = "sv"
		sv.BackgroundColor3 = Color3.fromHSV(state:getHSV().h / 360, 1, 1)
		sv.BorderSizePixel = 0
		sv.Size = UDim2.fromOffset(SV_W, SV_H)
		sv.Position = UDim2.fromOffset(PAD, y)
		sv.ZIndex = 51
		sv.Selectable = true
		local svCorner = Instance.new("UICorner")
		svCorner.CornerRadius = UDim.new(0, 6)
		svCorner.Parent = sv
		local gH = Instance.new("UIGradient")
		gH.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(1, 1, 1))
		gH.Transparency = TransparencySequence.new(0, 1)
		gH.Parent = sv
		local gV = Instance.new("UIGradient")
		gV.Color = ColorSequence.new(Color3.new(0, 0, 0), Color3.new(0, 0, 0))
		gV.Transparency = TransparencySequence.new(1, 0)
		gV.Rotation = 90
		gV.Parent = sv
		local knob = Instance.new("Frame")
		knob.Name = "knob"
		knob.AnchorPoint = Vector2.new(0.5, 0.5)
		knob.Size = UDim2.fromOffset(12, 12)
		knob.BackgroundColor3 = Color3.new(1, 1, 1)
		knob.BorderSizePixel = 0
		knob.ZIndex = 53
		local kStroke = Instance.new("UIStroke")
		kStroke.Thickness = 2
		kStroke.Color = Color3.fromRGB(23, 26, 31)
		kStroke.Parent = knob
		local kCorner = Instance.new("UICorner")
		kCorner.CornerRadius = UDim.new(1, 0)
		kCorner.Parent = knob
		knob.Parent = sv
		sv.Parent = p
		svArea, svKnob, svGradV = sv, knob, gV
		beginDrag(sv, function(fx, fy)
			state:setHSV(state:getHSV().h, fx, 1 - fy)
		end)
		y += SV_H + 8

		-- Hue bar --------------------------------------------------------------
		local hue = Instance.new("Frame")
		hue.Name = "hue"
		hue.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
		hue.BorderSizePixel = 0
		hue.Size = UDim2.fromOffset(SV_W, BAR_H)
		hue.Position = UDim2.fromOffset(PAD, y)
		hue.ZIndex = 51
		hue.Selectable = true
		local hueCorner = Instance.new("UICorner")
		hueCorner.CornerRadius = UDim.new(0, 4)
		hueCorner.Parent = hue
		local hueGrad = Instance.new("UIGradient")
		local hueStops = {}
		local hues = { 0, 60, 120, 180, 240, 300, 360 }
		for i, hh in ipairs(hues) do
			table.insert(hueStops, ColorSequenceKeypoint.new((i - 1) / (#hues - 1), Color3.fromHSV(hh / 360, 1, 1)))
		end
		hueGrad.Color = ColorSequence.new(hueStops)
		hueGrad.Parent = hue
		local hKnob = Instance.new("Frame")
		hKnob.Name = "knob"
		hKnob.AnchorPoint = Vector2.new(0.5, 0)
		hKnob.Size = UDim2.fromOffset(4, BAR_H + 4)
		hKnob.BackgroundColor3 = Color3.new(1, 1, 1)
		hKnob.BorderSizePixel = 0
		hKnob.ZIndex = 53
		local hkStroke = Instance.new("UIStroke")
		hkStroke.Thickness = 1.5
		hkStroke.Color = Color3.fromRGB(23, 26, 31)
		hkStroke.Parent = hKnob
		local hkCorner = Instance.new("UICorner")
		hkCorner.CornerRadius = UDim.new(0, 3)
		hkCorner.Parent = hKnob
		hKnob.Parent = hue
		hue.Parent = p
		hueBar, hueKnob = hue, hKnob
		beginDrag(hue, function(fx)
			state:setHue(fx * 360)
		end)
		y += BAR_H + 6

		-- Alpha bar ------------------------------------------------------------
		local alpha = Instance.new("Frame")
		alpha.Name = "alpha"
		alpha.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		alpha.BorderSizePixel = 0
		alpha.Size = UDim2.fromOffset(SV_W, BAR_H)
		alpha.Position = UDim2.fromOffset(PAD, y)
		alpha.ZIndex = 51
		alpha.ClipsDescendants = true
		alpha.Selectable = true
		local aCorner = Instance.new("UICorner")
		aCorner.CornerRadius = UDim.new(0, 4)
		aCorner.Parent = alpha
		checker(alpha, SV_W, BAR_H, 7)
		local aGrad = Instance.new("UIGradient")
		aGrad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(1, 1, 1))
		aGrad.Transparency = TransparencySequence.new(1, 0)
		aGrad.Parent = alpha
		local aKnob = Instance.new("Frame")
		aKnob.Name = "knob"
		aKnob.AnchorPoint = Vector2.new(0.5, 0)
		aKnob.Size = UDim2.fromOffset(4, BAR_H + 4)
		aKnob.BackgroundColor3 = Color3.new(1, 1, 1)
		aKnob.BorderSizePixel = 0
		aKnob.ZIndex = 53
		local akStroke = Instance.new("UIStroke")
		akStroke.Thickness = 1.5
		akStroke.Color = Color3.fromRGB(23, 26, 31)
		akStroke.Parent = aKnob
		local akCorner = Instance.new("UICorner")
		akCorner.CornerRadius = UDim.new(0, 3)
		akCorner.Parent = aKnob
		aKnob.Parent = alpha
		alpha.Parent = p
		alphaBar, alphaGrad, alphaKnob = alpha, aGrad, aKnob
		beginDrag(alpha, function(fx)
			state:setAlpha(fx)
		end)
		y += BAR_H + 10

		-- HEX input ------------------------------------------------------------
		local hexB, hexS = makeBox(p, SV_W, PAD, y, "#RRGGBB")
		hexB.TextXAlignment = Enum.TextXAlignment.Left
		hexB.Text = state:getHex(true)
		hexBox, hexStroke = hexB, hexS
		local function applyHex()
			local ok = state:setHex(hexB.Text)
			if ok then
				hexB.Text = state:getHex(true)
			else
				hexB.Text = state:getHex(true)
				markInvalid(hexB, hexS)
			end
		end
		hexB.FocusLost:Connect(function()
			applyHex()
		end)
		y += 32

		-- RGB inputs -----------------------------------------------------------
		local fieldW = math.floor((SV_W - 8) / 3)
		local rB, rS = makeBox(p, fieldW, PAD, y, "R")
		local gB, gS = makeBox(p, fieldW, PAD + fieldW + 4, y, "G")
		local bB, bS = makeBox(p, fieldW, PAD + (fieldW + 4) * 2, y, "B")
		rB.Text, gB.Text, bB.Text = state:getChannelText("r"), state:getChannelText("g"), state:getChannelText("b")
		rBox, gBox, bBox = rB, gB, bB

		local function applyChannel(box: TextBox, stroke: UIStroke, channel: string)
			local ok = state:setChannel(channel, box.Text)
			if ok then
				box.Text = state:getChannelText(channel)
			else
				box.Text = state:getChannelText(channel)
				markInvalid(box, stroke)
			end
		end
		rB.FocusLost:Connect(function()
			applyChannel(rB, rS, "r")
		end)
		gB.FocusLost:Connect(function()
			applyChannel(gB, gS, "g")
		end)
		bB.FocusLost:Connect(function()
			applyChannel(bB, bS, "b")
		end)
		y += 32

		-- Footer: reset --------------------------------------------------------
		local reset = Instance.new("TextButton")
		reset.Name = "reset"
		reset.AutoButtonColor = false
		reset.BackgroundColor3 = Color3.fromRGB(32, 36, 43)
		reset.BorderSizePixel = 0
		reset.Text = "Zurücksetzen"
		reset.Font = Enum.Font.GothamMedium
		reset.TextSize = 12
		reset.TextColor3 = Color3.fromRGB(166, 173, 184)
		reset.Size = UDim2.new(1, -PAD * 2, 0, 26)
		reset.Position = UDim2.fromOffset(PAD, y)
		reset.ZIndex = 52
		Style.register(ctx, reset, { BackgroundColor3 = "bg.elevated" })
		local rsCorner = Instance.new("UICorner")
		rsCorner.CornerRadius = UDim.new(0, 6)
		rsCorner.Parent = reset
		reset.MouseButton1Click:Connect(function()
			local defaultHex = cfg.default or "#FFFFFF"
			silent = false
			state:setHex(defaultHex)
			if cfg.alpha then
				state:setAlpha(cfg.alpha)
			end
		end)
		reset.Parent = p

		p.Parent = overlay
		popup = p
		syncTrigger()

		local set = (ctx :: any)._openPopups
		if set then
			set[close] = true
		end

		outsideConn = UserInputService.InputBegan:Connect(function(input, processed)
			if processed then
				return
			end
			local t = input.UserInputType
			if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then
				return
			end
			local target = input.Target
			local inside = false
			if typeof(target) == "Instance" and popup then
				inside = target:IsDescendantOf(popup) or target:IsDescendantOf(trigger)
			end
			if not inside then
				close()
			end
		end)
		escapeConn = UserInputService.InputBegan:Connect(function(input, processed)
			if processed then
				return
			end
			if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.Escape then
				close()
			end
		end)
	end

	trigger.MouseButton1Click:Connect(function()
		if handle.disabled or handle._destroyed then
			return
		end
		if isOpen then
			close()
		else
			openPopup()
		end
	end)

	syncTrigger()

	--// Public API ------------------------------------------------------------

	function handle:getValue(): string
		return state:getHex(true)
	end

	--- Silent set (no callback): hex string or "#RGB".
	function handle:setValue(v: any)
		if type(v) == "string" then
			silent = true
			state:setHex(v)
			silent = false
			syncTrigger()
		end
	end

	--- Applies hex text as a USER action: fires callback on success.
	--- Returns (ok, err) — invalid input changes nothing.
	function handle:applyHex(text: string): (boolean, string?)
		return state:setHex(text)
	end

	function handle:getAlpha(): number
		return state:getAlpha()
	end

	function handle:setAlpha(a: number)
		silent = true
		state:setAlpha(a)
		silent = false
		syncTrigger()
	end

	function handle:getHSV(): any
		return state:getHSV()
	end

	function handle:setHSV(h: number, s: number, v: number)
		silent = true
		state:setHSV(h, s, v)
		silent = false
		syncTrigger()
	end

	function handle:open()
		openPopup()
	end

	function handle:close()
		close()
	end

	function handle:isOpen(): boolean
		return isOpen
	end

	function handle:_onDisabled(disabled: boolean)
		hexLabel.TextTransparency = if disabled then 0.5 else 0
		trigger.Interactable = not disabled
		if disabled then
			close()
		end
	end

	local baseDestroy = handle.destroy
	function handle:destroy()
		close()
		if stateConn then
			stateConn:Disconnect()
			stateConn = nil
		end
		state:destroy()
		baseDestroy(self)
	end

	return handle
end

return ColorPicker
