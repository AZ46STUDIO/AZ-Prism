--!strict
-- AZ-Prism · UI/Elements/ImagePicker
-- Asset-ID input with live image preview (Roblox image assets).
--
-- cfg: { id?, label, default?, placeholder?, allowEmpty?, callback?,
--        order?, disabled?, visible?, tooltip? }
-- Accepts "rbxassetid://123", "123" or a number; stores the canonical
-- "rbxassetid://123" form (nil when empty + allowEmpty). Invalid input
-- reverts and flashes the field red — nothing is stored.

local Base = require(script.Parent._Base)
local Style = require(script.Parent.Parent.Style)

local ImagePicker = {}

local function normalizeId(input: any): (string?, string?)
	if input == nil or input == "" then
		return nil, nil
	end
	local text = tostring(input):gsub("^%s+", ""):gsub("%s+$", "")
	text = text:lower():gsub("^rbxassetid://", "")
	text = text:match("^(%d+)$")
	if not text then
		return nil, "Ungültige Asset-ID (Zahlen erwartet)."
	end
	return "rbxassetid://" .. text, nil
end

-- cfg: see header
function ImagePicker.create(ctx: any, group: any, cfg: any): any
	local handle, row, _label, control = Base.create(ctx, group, cfg, "ImagePicker", {
		stacked = false,
		height = 44,
	})

	local value: string? = nil
	do
		local v = normalizeId(cfg.default)
		value = v
	end

	--// UI ---------------------------------------------------------------------

	local preview = Instance.new("ImageLabel")
	preview.Name = "preview"
	preview.BackgroundColor3 = Color3.fromRGB(21, 24, 29)
	preview.BorderSizePixel = 0
	preview.ScaleType = Enum.ScaleType.Crop
	preview.Size = UDim2.fromOffset(64, 36)
	preview.Position = UDim2.fromOffset(0, 4)
	preview.Image = value or ""
	Style.register(ctx, preview, { BackgroundColor3 = "bg.input" })
	local pCorner = Instance.new("UICorner")
	pCorner.CornerRadius = UDim.new(0, 6)
	pCorner.Parent = preview
	preview.Parent = control

	local box = Instance.new("TextBox")
	box.Name = "asset-id"
	box.BackgroundColor3 = Color3.fromRGB(21, 24, 29)
	box.BorderSizePixel = 0
	box.Text = value or ""
	box.PlaceholderText = cfg.placeholder or "rbxassetid://…"
	box.Font = Enum.Font.Code
	box.TextSize = 13
	box.TextColor3 = Color3.fromRGB(233, 236, 241)
	box.PlaceholderColor3 = Color3.fromRGB(118, 126, 138)
	box.ClearTextOnFocus = false
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.Size = UDim2.new(1, -74, 0, 28)
	box.Position = UDim2.fromOffset(72, 8)
	Style.register(ctx, box, {
		BackgroundColor3 = "bg.input",
		TextColor3 = "text.primary",
		PlaceholderColor3 = "text.muted",
		Font = "font.mono",
	})
	local bCorner = Instance.new("UICorner")
	bCorner.CornerRadius = UDim.new(0, 6)
	bCorner.Parent = box
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1
	stroke.Color = Color3.fromRGB(54, 60, 70)
	stroke.Transparency = 0.35
	Style.register(ctx, stroke, { Color = "outline.strong" })
	stroke.Parent = box
	box.Parent = control

	local function markInvalid()
		stroke.Color = Color3.fromRGB(229, 100, 92)
		stroke.Transparency = 0
		task.delay(1.2, function()
			if box.Parent then
				stroke.Color = Color3.fromRGB(54, 60, 70)
				stroke.Transparency = 0.35
			end
		end)
	end

	local function refresh()
		box.Text = value or ""
		preview.Image = value or ""
		preview.ImageTransparency = if value then 0 else 0.6
	end

	local function apply()
		local raw = box.Text
		if raw == "" and cfg.allowEmpty then
			if value ~= nil then
				value = nil
				refresh()
				handle:fireChanged(nil)
			else
				refresh()
			end
			return
		end
		local normalized, err = normalizeId(raw)
		if not normalized then
			refresh() -- revert to last good value
			markInvalid()
			return err or "Ungültige Asset-ID (Zahlen erwartet)."
		end
		if normalized ~= value then
			value = normalized
			refresh()
			handle:fireChanged(value)
		else
			refresh()
		end
		return nil
	end

	box.FocusLost:Connect(function()
		apply()
	end)
	box.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.Return then
			apply()
		end
	end)

	refresh()

	--// Public API -------------------------------------------------------------

	function handle:getValue(): string?
		return value
	end

	function handle:setValue(v: any)
		local normalized = normalizeId(v)
		if normalized ~= value then
			value = normalized
			refresh()
		end
	end

	--- User action: applies the current text field content.
	--- Returns (ok, err).
	function handle:apply(): (boolean, string?)
		local err = apply()
		return err == nil, err
	end

	function handle:setDisabled(disabled: boolean)
		if handle._destroyed or handle.disabled == disabled then
			return
		end
		handle.disabled = disabled
		handle:_applyDisabled()
		box.Interactable = not disabled
		box.TextTransparency = if disabled then 0.5 else 0
	end

	return handle
end

return ImagePicker
