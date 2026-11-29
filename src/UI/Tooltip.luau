--!strict
local UserInputService = game:GetService("UserInputService")
-- AZ-Prism · UI/Tooltip
-- Hover tooltips with delay, viewport clamping and overlay rendering.
--
-- Tooltip.attach(guiObject, textProvider, ctx) — textProvider is a string
-- or () -> string. Hovering shows the tooltip near the cursor after a short
-- delay; leaving hides it. Detaching (or element destroy) removes it.

local Style = require(script.Parent.Style)

local Tooltip = {}

local DELAY = 0.35
local OFFSET_X, OFFSET_Y = 14, 18
local MAX_W = 260

-- obj -> { conn1, conn2, ... } (strong refs; detach clears them)
local attached: { [any]: { any } } = {}
local currentFrame: Frame? = nil
local currentCtx: any = nil

local function hide()
	if currentFrame then
		if currentCtx then
			Style.unregister(currentCtx, currentFrame)
			for _, d in ipairs(currentFrame:GetDescendants()) do
				Style.unregister(currentCtx, d)
			end
		end
		currentFrame:Destroy()
		currentFrame = nil
	end
	currentCtx = nil
end

function Tooltip.hide()
	hide()
end

local function mousePos(): (number, number)
	if UserInputService and UserInputService.GetMouseLocation then
		local ok, pos = pcall(function()
			return UserInputService:GetMouseLocation()
		end)
		if ok and pos then
			return pos.X, pos.Y
		end
	end
	return 0, 0
end

function Tooltip.attach(obj: any, textProvider: any, ctx: any)
	Tooltip.detach(obj)
	local conns = {}

	local showToken = 0

	table.insert(conns, obj.MouseEnter:Connect(function()
		showToken += 1
		local token = showToken
		task.delay(DELAY, function()
			if token ~= showToken then
				return
			end
			local text = if type(textProvider) == "function" then textProvider() else textProvider
			if type(text) ~= "string" or text == "" or not obj.Parent then
				return
			end
			hide()
			currentCtx = ctx

			local frame = Instance.new("Frame")
			frame.Name = "azprism-tooltip"
			frame.BackgroundColor3 = Color3.fromRGB(32, 36, 43)
			frame.BorderSizePixel = 0
			frame.ZIndex = 90
			frame.Size = UDim2.fromOffset(MAX_W, 0)
			Style.register(ctx, frame, { BackgroundColor3 = "bg.elevated" })
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 6)
			c.Parent = frame
			local st = Instance.new("UIStroke")
			st.Thickness = 1
			st.Color = Color3.fromRGB(54, 60, 70)
			Style.register(ctx, st, { Color = "outline.strong" })
			st.Parent = frame

			local label = Instance.new("TextLabel")
			label.Name = "text"
			label.BackgroundTransparency = 1
			label.BorderSizePixel = 0
			label.Font = Enum.Font.GothamMedium
			label.TextSize = 12
			label.TextColor3 = Color3.fromRGB(233, 236, 241)
			label.TextWrapped = true
			label.TextXAlignment = Enum.TextXAlignment.Left
			label.TextYAlignment = Enum.TextYAlignment.Top
			label.Text = text
			Style.register(ctx, label, {
				TextColor3 = "text.primary",
				Font = "font.label",
				TextSize = "size.textSmall",
			})
			label.Parent = frame

			-- rough height estimate (wrapped chars per line ≈ 40 at 12px / 260w)
			local lines = math.max(1, math.ceil(#text / 40))
			local h = 10 + lines * 16
			frame.Size = UDim2.fromOffset(MAX_W, h)
			label.Position = UDim2.fromOffset(8, 5)
			label.Size = UDim2.new(1, -16, 1, -10)

			local mx, my = mousePos()
			local x, y = mx + OFFSET_X, my + OFFSET_Y
			local cam = if workspace ~= nil then workspace.CurrentCamera else nil
			if cam and cam.ViewportSize then
				x = math.min(x, math.max(4, cam.ViewportSize.X - MAX_W - 4))
				y = math.min(y, math.max(4, cam.ViewportSize.Y - h - 4))
			end
			frame.Position = UDim2.fromOffset(math.max(4, x), math.max(4, y))

			local overlay = ctx and ctx.overlay
			if not overlay then
				frame:Destroy()
				currentFrame = nil
				currentCtx = nil
				return
			end
			frame.Parent = overlay
			currentFrame = frame
		end)
	end))

	table.insert(conns, obj.MouseLeave:Connect(function()
		showToken += 1
		hide()
	end))

	attached[obj] = conns
end

function Tooltip.detach(obj: any)
	local conns = attached[obj]
	if conns then
		for _, c in ipairs(conns) do
			c:Disconnect()
		end
		attached[obj] = nil
	end
	if currentFrame and currentFrame.Name == "azprism-tooltip" then
		-- only hide if we were showing for this object (cheap: always hide)
		hide()
	end
end

return Tooltip
