--!strict
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
-- AZ-Prism · UI/Elements/RangeSlider
-- Two-handle min/max range slider (AZ-Prism extra — Obsidian has none).
--
-- cfg: { id?, label, min?, max?, default?: {lo, hi}, rounding?, step?,
--        prefix?, suffix?, callback?, order?, disabled?, visible?, tooltip? }
-- getValue() -> { min, max } (copy); setValue({min,max}) silent.
-- lo <= hi is always enforced (handles push each other).

local Base = require(script.Parent._Base)
local Style = require(script.Parent.Parent.Style)
local Util = require(script.Parent.Parent.Parent.Core.Util)

local RangeSlider = {}

-- cfg: see header
function RangeSlider.create(ctx: any, group: any, cfg: any): any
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

	local handle, row, _baseLabel, _control = Base.create(ctx, group, cfg, "RangeSlider", {
		stacked = true,
		height = 56,
	})
	-- Base's stacked label/control are unused; we build a dedicated layout.
	handle.label.Visible = false
	handle.control.Visible = false

	local lo = minV
	local hi = maxV
	if type(cfg.default) == "table" then
		lo = Util.clamp(tonumber(cfg.default[1] or cfg.default.min) or minV, minV, maxV)
		hi = Util.clamp(tonumber(cfg.default[2] or cfg.default.max) or maxV, minV, maxV)
	end
	if lo > hi then
		lo, hi = hi, lo
	end

	local function quantize(v: number): number
		if step > 0 then
			v = math.floor((v - minV) / step + 0.5) * step + minV
		end
		local p = 10 ^ rounding
		return math.floor(v * p + 0.5) / p
	end

	--// UI --------------------------------------------------------------------

	local label = Instance.new("TextLabel")
	label.Name = "range-label"
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 14
	label.TextColor3 = Color3.fromRGB(233, 236, 241)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = cfg.label or ""
	label.Size = UDim2.new(1, -140, 0, 18)
	label.Position = UDim2.fromOffset(0, 0)
	Style.register(ctx, label, { TextColor3 = "text.primary", Font = "font.label" })
	label.Parent = row
	handle.label = label -- Base:setLabel targets this

	local valueLabel = Instance.new("TextLabel")
	valueLabel.Name = "range-value"
	valueLabel.BackgroundTransparency = 1
	valueLabel.BorderSizePixel = 0
	valueLabel.Font = Enum.Font.Code
	valueLabel.TextSize = 13
	valueLabel.TextColor3 = Color3.fromRGB(166, 173, 184)
	valueLabel.TextXAlignment = Enum.TextXAlignment.Right
	valueLabel.Size = UDim2.new(0, 140, 0, 18)
	valueLabel.Position = UDim2.new(1, -140, 0, 0)
	Style.register(ctx, valueLabel, { TextColor3 = "text.secondary", Font = "font.mono" })
	valueLabel.Parent = row

	local trackArea = Instance.new("TextButton")
	trackArea.Name = "track"
	trackArea.AutoButtonColor = false
	trackArea.BackgroundTransparency = 1
	trackArea.Text = ""
	trackArea.Selectable = true
	trackArea.Size = UDim2.new(1, 0, 0, 22)
	trackArea.Position = UDim2.fromOffset(0, 26)
	trackArea.Parent = row

	local track = Instance.new("Frame")
	track.Name = "bar"
	track.BackgroundColor3 = Color3.fromRGB(21, 24, 29)
	track.BorderSizePixel = 0
	track.AnchorPoint = Vector2.new(0, 0.5)
	track.Size = UDim2.new(1, 0, 0, 6)
	track.Position = UDim2.new(0, 0, 0.5, 0)
	Style.register(ctx, track, { BackgroundColor3 = "bg.input" })
	local trCorner = Instance.new("UICorner")
	trCorner.CornerRadius = UDim.new(1, 0)
	trCorner.Parent = track
	track.Parent = trackArea

	local fill = Instance.new("Frame")
	fill.Name = "fill"
	fill.BackgroundColor3 = Color3.fromRGB(124, 147, 255)
	fill.BorderSizePixel = 0
	fill.BorderSizePixel = 0
	Style.register(ctx, fill, { BackgroundColor3 = "accent.default" })
	local fCorner = Instance.new("UICorner")
	fCorner.CornerRadius = UDim.new(1, 0)
	fCorner.Parent = fill
	fill.Parent = track

	local function makeHandle(name: string): TextButton
		local h = Instance.new("TextButton")
		h.Name = name
		h.AutoButtonColor = false
		h.BackgroundColor3 = Color3.new(1, 1, 1)
		h.BorderSizePixel = 0
		h.Text = ""
		h.Selectable = true
		h.AnchorPoint = Vector2.new(0.5, 0.5)
		h.Size = UDim2.fromOffset(14, 14)
		h.ZIndex = 3
		Style.register(ctx, h, { BackgroundColor3 = "bg.surface" })
		local st = Instance.new("UIStroke")
		st.Thickness = 2
		st.Color = Color3.fromRGB(124, 147, 255)
		st.Transparency = 0.25
		Style.register(ctx, st, { Color = "accent.default" })
		st.Parent = h
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = h
		h.Parent = trackArea
		return h
	end

	local handleLo = makeHandle("handle-lo")
	local handleHi = makeHandle("handle-hi")

	--// State -----------------------------------------------------------------

	local dragging: string? = nil
	local callbacksEnabled = true

	local function fmt(v: number): string
		local text = if rounding == 0 then tostring(math.floor(v + 0.5)) else string.format("%." .. rounding .. "f", v)
		return prefix .. text .. suffix
	end

	local function tOf(v: number): number
		if maxV == minV then
			return 0
		end
		return (v - minV) / (maxV - minV)
	end

	local function refresh(instant: boolean?)
		local tLo, tHi = tOf(lo), tOf(hi)
		fill.Position = UDim2.fromScale(tLo, 0)
		fill.Size = UDim2.fromScale(math.max(0, tHi - tLo), 1)
		handleLo.Position = UDim2.fromScale(tLo, 0.5)
		handleHi.Position = UDim2.fromScale(tHi, 0.5)
		valueLabel.Text = fmt(lo) .. " – " .. fmt(hi)
		if not instant and not handle._destroyed then
			-- (positions set directly; no tween needed for correctness)
		end
	end

	local function fire()
		if not callbacksEnabled then
			return
		end
		handle:fireChanged({ min = lo, max = hi })
	end

	local function setBounds(newLo: number, newHi: number, fireCallback: boolean?)
		newLo = quantize(Util.clamp(newLo, minV, maxV))
		newHi = quantize(Util.clamp(newHi, minV, maxV))
		if newLo > newHi then
			newLo, newHi = newHi, newLo
		end
		if newLo == lo and newHi == hi then
			return
		end
		lo, hi = newLo, newHi
		refresh()
		if fireCallback then
			fire()
		end
	end

	refresh(true)

	--// Interaction ------------------------------------------------------------

	local function valueFromX(screenX: number): number
		local absPos = trackArea.AbsolutePosition
		local absSize = trackArea.AbsoluteSize
		local t = 0
		if absSize.X > 0 then
			t = Util.clamp((screenX - absPos.X) / absSize.X, 0, 1)
		end
		return minV + (maxV - minV) * t
	end

	local function beginHandleDrag(which: string, input: InputObject)
		if handle.disabled then
			return
		end
		dragging = which
		local v = valueFromX(input.Position.X)
		if which == "lo" then
			setBounds(math.min(v, hi), hi, true)
		else
			setBounds(lo, math.max(v, lo), true)
		end
	end

	handleLo.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			beginHandleDrag("lo", input)
		end
	end)
	handleHi.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			beginHandleDrag("hi", input)
		end
	end)

	-- click on the track jumps the nearest handle
	trackArea.InputBegan:Connect(function(input, processed)
		if processed or handle.disabled then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			local v = valueFromX(input.Position.X)
			if math.abs(v - lo) <= math.abs(v - hi) then
				beginHandleDrag("lo", input)
			else
				beginHandleDrag("hi", input)
			end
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
					local v = valueFromX(input.Position.X)
					if dragging == "lo" then
						setBounds(math.min(v, hi), hi, true)
					else
						setBounds(lo, math.max(v, lo), true)
					end
				end
			end)
		)
		table.insert(
			handle._conns,
			UserInputService.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					dragging = nil
				end
			end)
		)

		-- keyboard / gamepad: arrows adjust the focused handle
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
				local isKeyboard = input.UserInputType == Enum.UserInputType.Keyboard
				local target: string? = nil
				if isKeyboard then
					local sel = GuiService and GuiService.SelectedObject
					if sel == handleLo then
						target = "lo"
					elseif sel == handleHi then
						target = "hi"
					else
						return -- no range-slider handle focused
					end
				else
					local sel = GuiService and GuiService.SelectedObject
					if sel == handleLo then
						target = "lo"
					elseif sel == handleHi then
						target = "hi"
					else
						return
					end
				end
				local dir = 0
				local big = false
				if code == Enum.KeyCode.Right or code == Enum.KeyCode.DPadRight then
					dir = 1
				elseif code == Enum.KeyCode.Left or code == Enum.KeyCode.DPadLeft then
					dir = -1
				elseif code == Enum.KeyCode.Up or code == Enum.KeyCode.DPadUp then
					dir, big = 1, true
				else
					dir, big = -1, true
				end
				local s = if big then step * 10 else step
				if target == "lo" then
					setBounds(lo + dir * s, hi, true)
				else
					setBounds(lo, hi + dir * s, true)
				end
			end)
		)
	end

	-- focus ring on handles
	for _, h in ipairs({ handleLo, handleHi }) do
		h.SelectionGained:Connect(function()
			(h:FindFirstChildOfClass("UIStroke") :: any).Transparency = 0
		end)
		h.SelectionLost:Connect(function()
			(h:FindFirstChildOfClass("UIStroke") :: any).Transparency = 0.4
		end)
	end

	--// Public API -------------------------------------------------------------

	function handle:getValue(): { min: number, max: number }
		return { min = lo, max = hi }
	end

	--- Silent set: accepts {min,max}, {lo,hi} or a two-element array.
	function handle:setValue(v: any)
		if type(v) ~= "table" then
			return
		end
		local a = tonumber(v[1] or v.min or v.lo)
		local b = tonumber(v[2] or v.max or v.hi)
		if not a or not b then
			return
		end
		callbacksEnabled = false
		setBounds(a, b, false)
		callbacksEnabled = true
	end

	function handle:setDisabled(disabled: boolean)
		if handle._destroyed or handle.disabled == disabled then
			return
		end
		handle.disabled = disabled
		handle:_applyDisabled()
		handleLo.Interactable = not disabled
		handleHi.Interactable = not disabled
		handleLo.TextTransparency = if disabled then 0.5 else 0
		handleHi.TextTransparency = if disabled then 0.5 else 0
	end

	local baseDestroy = handle.destroy
	function handle:destroy()
		if handle._conns then
			for _, c in ipairs(handle._conns) do
				c:Disconnect()
			end
			handle._conns = nil
		end
		baseDestroy(self)
	end

	return handle
end

return RangeSlider
