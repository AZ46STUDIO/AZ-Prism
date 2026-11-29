--!strict
local UserInputService = game:GetService("UserInputService")
-- AZ-Prism · UI/Elements/KeybindBox
-- Capture box for key combinations (keyboard + mouse side buttons).
--
-- Behaviour (tested):
--   * click / Enter on the focused box → capture mode ("Drücke Taste…")
--   * Escape cancels capture; Backspace/Delete clears the binding
--   * modifiers are tracked live; a modifier alone never finalizes
--   * conflicts use Core/Keybind first-wins: on conflict the OLD binding is
--     kept and a warning message is returned (no silent stealing)
--   * owner registration is released on destroy

local Base = require(script.Parent._Base)
local Style = require(script.Parent.Parent.Style)
local Keybind = require(script.Parent.Parent.Parent.Core.Keybind)

local KeybindBox = {}

local PLACEHOLDER = "Nicht belegt"
local CAPTURING = "Drücke Taste…"

-- Modifier keycodes → canonical names (matches Core/Keybind aliases).
local MODIFIER_KEYS: { [string]: string } = {
	LeftControl = "Ctrl",
	RightControl = "Ctrl",
	LeftShift = "Shift",
	RightShift = "Shift",
	LeftAlt = "Alt",
	RightAlt = "Alt",
	LeftMeta = "Win",
	RightMeta = "Win",
}

local function isModifierKey(name: string): boolean
	return MODIFIER_KEYS[name] ~= nil
end

-- cfg: { id?, label, default?, ownerLabel?, allowClear?, placeholder?,
--        callback?, order?, disabled?, visible?, tooltip? }
function KeybindBox.create(ctx: any, group: any, cfg: any): any
	local handle, row, _label, control = Base.create(ctx, group, cfg, "KeybindBox", {
		stacked = false,
		height = 34,
	})

	local ownerLabel = cfg.ownerLabel or cfg.label or cfg.id or "Keybind"
	local allowClear = cfg.allowClear ~= false
	local placeholder = cfg.placeholder or PLACEHOLDER

	local spec: any? = nil
	if type(cfg.default) == "string" then
		local parsed = Keybind.parse(cfg.default)
		if parsed then
			spec = parsed
		end
	end
	local capturing = false
	local warningText: string? = nil
	local heldModifiers: { [string]: boolean } = {}
	local captureConns: { any } = {}

	--// UI --------------------------------------------------------------------

	local box = Instance.new("TextButton")
	box.Name = "keybind-box"
	box.AutoButtonColor = false
	box.BackgroundColor3 = Color3.fromRGB(21, 24, 29)
	box.BorderSizePixel = 0
	box.Text = ""
	box.Selectable = true
	box.Size = UDim2.fromScale(1, 1)
	Style.register(ctx, box, { BackgroundColor3 = "bg.input" })
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = box

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1
	stroke.Color = Color3.fromRGB(54, 60, 70)
	stroke.Transparency = 0.35
	Style.register(ctx, stroke, { Color = "outline.strong" })
	stroke.Parent = box

	local display = Instance.new("TextLabel")
	display.Name = "binding"
	display.BackgroundTransparency = 1
	display.BorderSizePixel = 0
	display.Font = Enum.Font.Code
	display.TextSize = 13
	display.TextColor3 = Color3.fromRGB(233, 236, 241)
	display.TextXAlignment = Enum.TextXAlignment.Center
	display.Text = PLACEHOLDER
	display.Size = UDim2.new(1, -30, 1, 0)
	display.Position = UDim2.fromOffset(0, 0)
	Style.register(ctx, display, {
		TextColor3 = "text.primary",
		Font = "font.mono",
	})
	display.Parent = box

	local hint = Instance.new("TextLabel")
	hint.Name = "hint"
	hint.BackgroundTransparency = 1
	hint.BorderSizePixel = 0
	hint.Font = Enum.Font.GothamMedium
	hint.TextSize = 11
	hint.TextColor3 = Color3.fromRGB(118, 126, 138)
	hint.TextXAlignment = Enum.TextXAlignment.Right
	hint.Text = "⌫"
	hint.Position = UDim2.new(1, -22, 0, 0)
	hint.Size = UDim2.new(0, 18, 1, 0)
	Style.register(ctx, hint, { TextColor3 = "text.muted" })
	hint.Parent = box

	box.Parent = control

	--// State <-> display -----------------------------------------------------

	local function refresh()
		if capturing then
			display.Text = CAPTURING
			display.TextColor3 = Color3.fromRGB(124, 147, 255)
			stroke.Color = Color3.fromRGB(124, 147, 255)
			stroke.Transparency = 0
			return
		end
		stroke.Color = Color3.fromRGB(54, 60, 70)
		stroke.Transparency = 0.35
		if warningText then
			display.Text = warningText
			display.TextColor3 = Color3.fromRGB(229, 100, 92)
			return
		end
		if spec then
			display.Text = Keybind.format(spec)
			display.TextColor3 = Color3.fromRGB(233, 236, 241)
		else
			display.Text = placeholder
			display.TextColor3 = Color3.fromRGB(118, 126, 138)
		end
	end

	local function showWarning(msg: string)
		-- Warning persists until the next interaction (capture start or a
		-- successful set) — no timer, so it stays visible and testable.
		warningText = msg
		refresh()
	end

	--// Registration ----------------------------------------------------------

	local function applySpec(newSpec: any?): (boolean, string?)
		local previous = spec
		if newSpec == nil then
			if previous then
				Keybind.unregister(ownerLabel)
			end
			spec = nil
			refresh()
			handle:fireChanged(nil)
			return true, nil
		end
		-- register replaces the same owner first; conflicts are vs others
		local conflicts = Keybind.register(ownerLabel, newSpec)
		if #conflicts > 0 then
			-- first-wins: keep the old binding, surface the warning
			if previous then
				Keybind.register(ownerLabel, previous)
			else
				Keybind.unregister(ownerLabel)
			end
			refresh()
			return false, conflicts[1]
		end
		spec = newSpec
		refresh()
		handle:fireChanged(Keybind.format(spec))
		return true, nil
	end

	--// Capture ---------------------------------------------------------------

	local function disconnectCapture()
		for _, c in ipairs(captureConns) do
			c:Disconnect()
		end
		captureConns = {}
		heldModifiers = {}
	end

	local function stopCapture()
		if not capturing then
			return
		end
		capturing = false
		disconnectCapture()
		if not handle._destroyed then
			refresh()
		end
	end

	local function startCapture()
		if capturing or handle.disabled or handle._destroyed then
			return
		end
		capturing = true
		warningText = nil
		refresh()

		table.insert(captureConns, UserInputService.InputBegan:Connect(function(input, processed)
			if handle._destroyed then
				return
			end
			if input.UserInputType == Enum.UserInputType.Keyboard then
				local name = input.KeyCode.Name

				-- track modifiers, never finalize on them alone
				if isModifierKey(name) then
					heldModifiers[MODIFIER_KEYS[name]] = true
					return
				end

				if name == "Escape" then
					stopCapture() -- cancel, keep previous binding
					return
				end
				if name == "Backspace" or name == "Delete" then
					stopCapture()
					if allowClear then
						applySpec(nil)
					end
					return
				end

				local held = {}
				for m in pairs(heldModifiers) do
					table.insert(held, m)
				end
				local newSpec = Keybind.specFromInput(name, held)
				if not newSpec then
					return -- e.g. modifier/unknown: stay in capture
				end
				local ok, conflictErr = applySpec(newSpec)
				stopCapture()
				if not ok and conflictErr then
					showWarning("Belegt: " .. conflictErr)
				end
			elseif input.UserInputType == Enum.UserInputType.MouseButton2
				or input.UserInputType == Enum.UserInputType.MouseButton3
				or input.UserInputType == Enum.UserInputType.MouseButton4
				or input.UserInputType == Enum.UserInputType.MouseButton5 then
				local newSpec = Keybind.specFromInput(input.UserInputType.Name, {})
				if newSpec then
					local ok, conflictErr = applySpec(newSpec)
					stopCapture()
					if not ok and conflictErr then
						showWarning("Belegt: " .. conflictErr)
					end
				end
			elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
				-- left click would immediately re-open the box; treat as cancel
				stopCapture()
			end
		end))

		table.insert(captureConns, UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Keyboard then
				local name = input.KeyCode.Name
				local canonical = MODIFIER_KEYS[name]
				if canonical then
					heldModifiers[canonical] = nil
				end
			end
		end))
	end

	box.MouseButton1Click:Connect(function()
		if handle.disabled or handle._destroyed then
			return
		end
		if capturing then
			stopCapture()
		else
			startCapture()
		end
	end)

	-- gamepad/keyboard: Enter or Space on the focused box starts capture
	box.InputBegan:Connect(function(input, processed)
		if processed or capturing or handle.disabled or handle._destroyed then
			return
		end
		if input.UserInputType == Enum.UserInputType.Keyboard then
			local n = input.KeyCode.Name
			if n == "Return" or n == "Space" or n == "KeypadEnter" then
				startCapture()
			elseif n == "Backspace" or n == "Delete" then
				if allowClear then
					applySpec(nil)
				end
			end
		end
	end)

	refresh()

	--// Public API ------------------------------------------------------------

	function handle:getValue(): string?
		return if spec then Keybind.format(spec) else nil
	end

	function handle:getSpec(): any?
		return spec
	end

	--- Silent set from a canonical string (e.g. config load).
	--- Returns (ok, err) — invalid strings and conflicts leave state untouched.
	function handle:setValue(v: any): (boolean, string?)
		if v == nil or v == "" then
			if spec then
				Keybind.unregister(ownerLabel)
				spec = nil
				refresh()
			end
			return true, nil
		end
		if type(v) ~= "string" then
			return false, "expected a key combination string"
		end
		local parsed, err = Keybind.parse(v)
		if not parsed then
			return false, err or "invalid combination"
		end
		local conflicts = Keybind.register(ownerLabel, parsed)
		if #conflicts > 0 then
			return false, conflicts[1]
		end
		spec = parsed
		refresh()
		return true, nil
	end

	--- Cancels an active capture session.
	function handle:cancelCapture()
		stopCapture()
	end

	function handle:isCapturing(): boolean
		return capturing
	end

	function handle:_onDisabled(disabled: boolean)
		box.Interactable = not disabled
		display.TextTransparency = if disabled then 0.5 else 0
		if disabled then
			stopCapture()
		end
	end

	local baseDestroy = handle.destroy
	function handle:destroy()
		stopCapture()
		Keybind.unregister(ownerLabel)
		baseDestroy(self)
	end

	return handle
end

return KeybindBox
