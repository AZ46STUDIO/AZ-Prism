--!strict
local UserInputService = game:GetService("UserInputService")
-- AZ-Prism · UI/Elements/Input
-- Text field: single/multi-line, numeric, password, placeholder, validation.

local Base = require(script.Parent._Base)
local Style = require(script.Parent.Parent.Style)
local Util = require(script.Parent.Parent.Parent.Core.Util)

local Input = {}

-- cfg: { id?, label, default?, placeholder?, numeric?, integer?, password?,
--        multiline?, maxLength?, verify?, allowEmpty?, emptyReset?,
--        clearOnFocus?, clearOnBlur?, finished?, callback?, order?, tooltip? }
function Input.create(ctx: any, group: any, cfg: any): any
	-- Roblox TextBox has no Password property. Fail closed rather than showing a secret.
	assert(cfg.password ~= true, "Password masking is not supported by Roblox TextBox; do not enter secrets here.")
	local multiline = cfg.multiline == true
	local numeric = cfg.numeric == true

	local handle, row, label, control = Base.create(ctx, group, cfg, "Input", {
		stacked = true,
		height = if multiline then 96 else 58,
	})
	-- Repurpose: label from Base stays as the top line; control hosts the box.
	label.Size = UDim2.new(1, 0, 0, 18)
	control.Position = UDim2.fromOffset(0, 24)
	control.Size = UDim2.new(1, 0, 0, if multiline then 66 else 30)

	local box = Instance.new("TextBox")
	box.Name = "textbox"
	box.BackgroundColor3 = Color3.fromRGB(21, 24, 29)
	box.BorderSizePixel = 0
	box.Text = cfg.default or ""
	box.PlaceholderText = cfg.placeholder or ""
	box.Font = Enum.Font.GothamMedium
	box.TextSize = 14
	box.TextColor3 = Color3.fromRGB(233, 236, 241)
	box.PlaceholderColor3 = Color3.fromRGB(118, 126, 138)
	box.ClearTextOnFocus = cfg.clearOnFocus == true
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.TextYAlignment = if multiline then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center
	box.TextWrapped = multiline
	box.MultiLine = multiline
	box.ClipsDescendants = true
	Style.register(ctx, box, {
		BackgroundColor3 = "bg.input",
		TextColor3 = "text.primary",
		PlaceholderColor3 = "text.muted",
		Font = "font.body",
	})
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = box
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1
	stroke.Color = Color3.fromRGB(54, 60, 70)
	stroke.Transparency = 0.35
	Style.register(ctx, stroke, { Color = "outline.strong" })
	stroke.Parent = box

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingTop = if multiline then UDim.new(0, 8) else UDim.new(0, 0)
	pad.Parent = box

	if cfg.maxLength then
		box.MaxVisibleGraphemes = cfg.maxLength
	end
	box.Parent = control

	-- Focus stroke
	box.Focused:Connect(function()
		stroke.Color = Color3.fromRGB(124, 147, 255)
		stroke.Transparency = 0
	end)
	box.FocusLost:Connect(function(enterPressed)
		stroke.Color = Color3.fromRGB(54, 60, 70)
		stroke.Transparency = 0.35
		if cfg.finished ~= false then
			-- commit on focus loss by default
			handle:_commit()
		elseif enterPressed then
			handle:_commit()
		end
	end)

	function handle:_isValid(text: string): (boolean, string?)
		if text == "" and cfg.allowEmpty == false then
			return false, "Darf nicht leer sein."
		end
		if numeric then
			local n = tonumber(text)
			if n == nil then
				return false, "Zahl erforderlich."
			end
			if cfg.integer and n % 1 ~= 0 then
				return false, "Ganze Zahl erforderlich."
			end
		end
		if cfg.verify then
			local ok, res = pcall(cfg.verify, text)
			if not ok then
				return false, "Prüfung fehlgeschlagen."
			end
			if res == false then
				return false, "Ungültiger Wert."
			end
		end
		return true, nil
	end

	function handle:_commit()
		local text = box.Text
		if text == "" and cfg.allowEmpty ~= false then
			if cfg.emptyReset and box.Text ~= cfg.emptyReset then
				-- empty → reset to configured fallback
				if cfg.allowEmpty == false then
					return
				end
			end
		end
		local valid, err = handle:_isValid(text)
		if not valid then
			stroke.Color = Color3.fromRGB(229, 100, 92)
			stroke.Transparency = 0
			if err and ctx.notifyError then
				ctx.notifyError(err)
			end
			return
		end
		stroke.Color = Color3.fromRGB(54, 60, 70)
		stroke.Transparency = 0.35
		if handle.value ~= text then
			handle.value = text
			handle:fireChanged(text)
		end
	end

	handle.value = box.Text

	-- Enter commits (single line); Ctrl+Enter commits multiline.
	box:GetPropertyChangedSignal("Text"):Connect(function()
		if numeric then
			-- allow only numeric-ish characters while typing
			local filtered = box.Text:gsub("[^%-%d%.]", "")
			if filtered ~= box.Text then
				local pos = box.CursorPosition
				box.Text = filtered
				box.CursorPosition = math.min(pos, #filtered + 1)
			end
		end
	end)

	box.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.Return then
			local commit = true
			if multiline then
				-- keep Enter for newlines; Ctrl+Enter commits
				commit = UserInputService ~= nil and UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
			end
			if commit then
				handle:_commit()
				box:ReleaseFocus()
			end
		end
	end)

	-- Public API ----------------------------------------------------------------
	function handle:setValue(v: any)
		box.Text = tostring(v)
		handle.value = box.Text
	end

	function handle:getValue(): string
		return box.Text
	end

	function handle:setPlaceholder(text: string)
		box.PlaceholderText = text
	end

	function handle:setText(t: string)
		box.Text = t
		handle.value = t
	end

	function handle:_onDisabled(disabled: boolean)
		box.TextTransparency = if disabled then 0.5 else 0
		box.Interactable = not disabled
		label.TextTransparency = if disabled then 0.5 else 0
	end

	-- initial value fire suppression: keep handle.value in sync without firing
	if cfg.default then
		handle.value = cfg.default
	end

	return handle
end

return Input
