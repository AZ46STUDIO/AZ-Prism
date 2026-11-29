--!strict
-- AZ-Prism · UI/Notify
-- Toast notifications with icon, title, body, auto-dismiss + hover pause.

local Core = script.Parent.Parent.Core
local Style = require(script.Parent.Style)
local Icons = require(Core.Icons)
local Animation = require(Core.Animation)
local Input = require(Core.Input)

export type NotifyOpts = {
	title: string?,
	message: string,
	type: string?, -- "info" | "success" | "error" | "warning"
	duration: number?, -- seconds, 0 = sticky
	parent: Instance?, -- ScreenGui; defaults to a generated one
}

local Notify = {}
local cards = setmetatable({}, { __mode = "k" })
local ownedGui: any = nil

local DEFAULT_DURATION = 4

local function ensureGui(): ScreenGui
	local host: ScreenGui? = nil
	-- Prefer the player's PlayerGui; executors may expose CoreGui instead.
	local ok, players = pcall(function()
		return game:GetService("Players")
	end)
	if ok and players then
		local lp = players.LocalPlayer
		if lp and lp:FindFirstChildOfClass("PlayerGui") then
			local pg = lp:FindFirstChildOfClass("PlayerGui")
			host = pg:FindFirstChild("AZPrismNotifications") :: ScreenGui?
		end
	end
	if not host then
		local okCore, coreGui = pcall(function()
			return game:GetService("CoreGui")
		end)
		if okCore and coreGui then
			host = coreGui:FindFirstChild("AZPrismNotifications") :: ScreenGui?
		end
	end
	if host then
		return host
	end
	local newGui = Instance.new("ScreenGui")
	ownedGui = newGui
	newGui.Name = "AZPrismNotifications"
	newGui.ResetOnSpawn = false
	newGui.IgnoreGuiInset = true
	newGui.DisplayOrder = 1200
	if Input.isMobile() then
		newGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	end
	local placed = false
	if ok and players then
		local lp = players.LocalPlayer
		local pg = if lp then lp:FindFirstChildOfClass("PlayerGui") else nil
		if pg then
			newGui.Parent = pg
			placed = true
		end
	end
	if not placed then
		local okCore, coreGui = pcall(function()
			return game:GetService("CoreGui")
		end)
		if okCore and coreGui then
			newGui.Parent = coreGui
			placed = true
		end
	end
	if not placed then
		newGui.Parent = game:GetService("Players").LocalPlayer.PlayerGui
	end
	local list = Instance.new("UIListLayout")
	list.Name = "layout"
	list.FillDirection = Enum.FillDirection.Vertical
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 8)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Right
	list.Parent = newGui
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 56)
	pad.PaddingRight = UDim.new(0, 14)
	pad.Parent = newGui
	return newGui
end

local function typeColor(kind: string): Color3
	if kind == "success" then
		return Color3.fromRGB(61, 220, 151)
	elseif kind == "error" then
		return Color3.fromRGB(229, 100, 92)
	elseif kind == "warning" then
		return Color3.fromRGB(235, 191, 80)
	end
	return Color3.fromRGB(124, 147, 255)
end

local function typeIcon(kind: string): string
	if kind == "success" then
		return "status.check"
	elseif kind == "error" then
		return "status.error"
	elseif kind == "warning" then
		return "status.warning"
	end
	return "status.info"
end

function Notify.push(opts: NotifyOpts)
	local gui = opts.parent or ensureGui()
	local kind = opts.type or "info"
	local duration = if opts.duration ~= nil then opts.duration else DEFAULT_DURATION

	local card = Instance.new("CanvasGroup")
	card.Name = "notify"
	card.BackgroundColor3 = Color3.fromRGB(23, 26, 31)
	card.BorderSizePixel = 0
	card.Size = UDim2.fromOffset(260, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.ZIndex = 30
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1
	stroke.Color = typeColor(kind)
	stroke.Transparency = 0.55
	stroke.Parent = card
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = card

	local accent = Instance.new("Frame")
	accent.Name = "accent"
	accent.Size = UDim2.new(0, 3, 1, -12)
	accent.Position = UDim2.fromOffset(6, 6)
	accent.BackgroundColor3 = typeColor(kind)
	accent.BorderSizePixel = 0
	accent.ZIndex = 31
	local ac = Instance.new("UICorner")
	ac.CornerRadius = UDim.new(1, 0)
	ac.Parent = accent
	accent.Parent = card

	local iconHolder = Icons.render(typeIcon(kind), 16, typeColor(kind))
	iconHolder.Name = "icon"
	iconHolder.Position = UDim2.fromOffset(18, 10)
	iconHolder.ZIndex = 31
	iconHolder.Parent = card

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "title"
	titleLabel.BackgroundTransparency = 1
	titleLabel.BorderSizePixel = 0
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.TextSize = 13
	titleLabel.TextColor3 = Color3.fromRGB(233, 236, 241)
	titleLabel.Text = opts.title or ""
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.Size = UDim2.new(1, -44, 0, if opts.title then 16 else 0)
	titleLabel.Position = UDim2.fromOffset(40, 9)
	titleLabel.Visible = opts.title ~= nil
	titleLabel.ZIndex = 31
	titleLabel.Parent = card

	local bodyTop = if opts.title then 26 else 10
	local body = Instance.new("TextLabel")
	body.Name = "body"
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.Font = Enum.Font.GothamMedium
	body.TextSize = 13
	body.TextColor3 = Color3.fromRGB(166, 173, 184)
	body.Text = opts.message or ""
	body.TextXAlignment = Enum.TextXAlignment.Left
	body.TextWrapped = true
	body.AutomaticSize = Enum.AutomaticSize.Y
	body.Size = UDim2.new(1, -44, 0, 0)
	body.Position = UDim2.fromOffset(40, bodyTop)
	body.ZIndex = 31
	body.Parent = card

	local pad = Instance.new("UIPadding")
	pad.PaddingBottom = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = card

	card.Parent = gui
	cards[card] = true

	-- enter animation
	if Animation.isMotionEnabled() then
		card.GroupTransparency = 1
		card.Position = UDim2.fromOffset(40, 0)
		Animation.to(card, { GroupTransparency = 0 }, { duration = 0.18, style = Enum.EasingStyle.Quad })
		Animation.to(card, { Position = UDim2.fromOffset(0, 0) }, { duration = 0.22, style = Enum.EasingStyle.Quint })
	end

	-- auto-dismiss with hover pause
	local remaining = duration
	local hoverPaused = false
	card.MouseEnter:Connect(function()
		hoverPaused = true
	end)
	card.MouseLeave:Connect(function()
		hoverPaused = false
	end)

	if duration > 0 then
		task.spawn(function()
			local tickRate = 0.1
			while remaining > 0 and card.Parent do
				task.wait(tickRate)
				if not hoverPaused then
					remaining -= tickRate
				end
			end
			if card.Parent then
				if Animation.isMotionEnabled() then
					Animation.to(card, { GroupTransparency = 1 }, { duration = 0.2, style = Enum.EasingStyle.Quad })
					task.wait(0.22)
				end
				if card.Parent then
					cards[card] = nil
					card:Destroy()
				end
			end
		end)
	else
		-- sticky: click to dismiss
		card.Active = true
		card.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				cards[card] = nil
				card:Destroy()
			end
		end)
	end
end

function Notify.clear()
	for card in pairs(cards) do
		cards[card] = nil
		card:Destroy()
	end
	if ownedGui then
		ownedGui:Destroy()
		ownedGui = nil
	end
end

return Notify
