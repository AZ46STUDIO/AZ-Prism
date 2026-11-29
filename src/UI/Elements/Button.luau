--!strict
local TweenService = game:GetService("TweenService")
-- AZ-Prism · UI/Elements/Button
-- Full-width button with optional icon and loading state.

local Base = require(script.Parent._Base)
local Style = require(script.Parent.Parent.Style)
local Icons = require(script.Parent.Parent.Parent.Core.Icons)
local Animation = require(script.Parent.Parent.Parent.Core.Animation)

local Button = {}

-- cfg: { id?, label, icon?, callback?/func?, loading?, disabled?, risky?,
--        order?, visible?, tooltip? }
function Button.create(ctx: any, group: any, cfg: any): any
	local handle, row, label, control = Base.create(ctx, group, cfg, "Button", {
		stacked = true,
		height = 42,
	})
	label.Visible = false
	control.Visible = true
	control.Position = UDim2.fromOffset(0, 0)
	control.Size = UDim2.fromScale(1, 1)

	local btn = Instance.new("TextButton")
	btn.Name = "button"
	btn.AutoButtonColor = false
	btn.BorderSizePixel = 0
	btn.Size = UDim2.fromScale(1, 1)
	btn.Text = ""
	btn.Selectable = true
	btn.BackgroundColor3 = Color3.fromRGB(32, 36, 43)
	btn.Font = Enum.Font.GothamMedium
	btn.TextSize = 14
	btn.TextColor3 = Color3.fromRGB(233, 236, 241)
	local mapping: { [string]: string } = { BackgroundColor3 = "bg.elevated" }
	if cfg.risky then
		-- destructive buttons use danger text + subtle border, calm not loud
		mapping.TextColor3 = "status.danger"
	end
	Style.register(ctx, btn, mapping)

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = btn

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1
	stroke.Color = Color3.fromRGB(54, 60, 70)
	Style.register(ctx, stroke, { Color = if cfg.risky then "status.danger" else "outline.strong" })
	stroke.Transparency = 0.35
	stroke.Parent = btn

	local btnLabel = Style.label(ctx, {
		name = "text",
		text = cfg.label or "Button",
		size = UDim2.new(1, -32, 1, 0),
		position = UDim2.fromOffset(16, 0),
		color = if cfg.risky then "status.danger" else "text.primary",
		font = "font.label",
		textSize = "size.textLabel",
		align = Enum.TextXAlignment.Center,
		parent = btn,
	})

	-- icon (left of text)
	local iconHolder: Frame? = nil
	if cfg.icon then
		local icon = Icons.render(cfg.icon, 14, Color3.fromRGB(166, 173, 184))
		icon.Name = "icon"
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.new(0, 18, 0.5, 0)
		icon.Parent = btn
		iconHolder = icon
		btnLabel.Size = UDim2.new(1, -48, 1, 0)
		btnLabel.Position = UDim2.fromOffset(32, 0)
	end

	-- spinner for loading state
	local spinner: Frame? = nil

	local function setLoading(loading: boolean)
		handle._loading = loading
		if loading then
			btnLabel.TextTransparency = 0.45
			if not spinner then
				spinner = Icons.render("spinner", 14, Color3.fromRGB(124, 147, 255))
				spinner.AnchorPoint = Vector2.new(0.5, 0.5)
				spinner.Position = UDim2.new(0, 18, 0.5, 0)
				spinner.Parent = btn
			end
			local ring = spinner:FindFirstChild("ring")
			if ring and TweenService and Animation.isMotionEnabled() then
				local t = TweenService:Create(ring, TweenInfo.new(0.9, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 })
				t:Play()
				handle._spinnerTween = t
			end
		else
			btnLabel.TextTransparency = if handle.disabled then 0.5 else 0
			if spinner then
				if handle._spinnerTween then
					handle._spinnerTween:Cancel()
					handle._spinnerTween = nil
				end
				spinner:Destroy()
				spinner = nil
			end
		end
		if iconHolder then
			iconHolder.Visible = not loading
		end
	end

	-- hover feedback (colors derived from the *current* theme at hover time)
	local ColorMod = require(script.Parent.Parent.Parent.Core.Color)
	btn.MouseEnter:Connect(function()
		if handle.disabled then
			return
		end
		local base = ctx.theme:get("bg.elevated")
		if base then
			Style.hoverTween(btn, { BackgroundColor3 = ColorMod.toColor3(ColorMod.lighten(base, 0.12)) })
		end
	end)
	btn.MouseLeave:Connect(function()
		if handle.disabled then
			return
		end
		local base = ctx.theme:get("bg.elevated")
		if base then
			Style.hoverTween(btn, { BackgroundColor3 = ColorMod.toColor3(base) })
		end
	end)

	btn.MouseButton1Click:Connect(function()
		if handle.disabled or handle._loading then
			return
		end
		if cfg.callback then
			local Util = require(script.Parent.Parent.Parent.Core.Util)
			local ok, err = pcall(cfg.callback, handle)
			if not ok then
				warn("[AZ-Prism] Button callback error: " .. tostring(err))
			end
		end
	end)

	btn.Parent = control
	btn.Size = UDim2.fromScale(1, 1)

	function handle:setValue(v: any)
		-- button "value" is its label for config uniformity
		btnLabel.Text = tostring(v)
	end

	function handle:getValue(): string
		return btnLabel.Text
	end

	function handle:setText(t: string)
		btnLabel.Text = t
	end

	function handle:setLoading(loading: boolean)
		setLoading(loading == true)
	end

	function handle:setIcon(iconName: string?)
		if iconHolder then
			iconHolder:Destroy()
			iconHolder = nil
		end
		if iconName then
			local icon = Icons.render(iconName, 14, Color3.fromRGB(166, 173, 184))
			icon.Name = "icon"
			icon.AnchorPoint = Vector2.new(0.5, 0.5)
			icon.Position = UDim2.new(0, 18, 0.5, 0)
			icon.Parent = btn
			iconHolder = icon
			btnLabel.Size = UDim2.new(1, -48, 1, 0)
			btnLabel.Position = UDim2.fromOffset(32, 0)
		else
			btnLabel.Size = UDim2.new(1, -32, 1, 0)
			btnLabel.Position = UDim2.fromOffset(16, 0)
		end
	end

	function handle:_onDisabled(disabled: boolean)
		btnLabel.TextTransparency = if disabled then 0.5 else 0
		if iconHolder then
			-- dim icon by re-rendering is expensive; use ImageTransparency when image,
			-- otherwise leave (glyph labels dimmed via descendants)
			for _, d in ipairs(iconHolder:GetDescendants()) do
				if d:IsA("TextLabel") then
					d.TextTransparency = if disabled then 0.5 else 0
				elseif d:IsA("Frame") then
					d.BackgroundTransparency = if disabled then 0.85 else (d.Name == "line" and 0 or 1)
				end
			end
		end
		btn.AutoButtonColor = false
	end

	if cfg.loading then
		setLoading(true)
	end

	return handle
end

return Button
