--!strict
-- AZ-Prism · UI/Loading
-- Branded loading screen: logo + progress bar, sidebar with steps,
-- per-step spinner/check icons, error state, :start()/ :complete()/:error().

local Core = script.Parent.Parent.Core
local Style = require(script.Parent.Style)
local Icons = require(Core.Icons)
local Logo = require(Core.Logo)
local Animation = require(Core.Animation)
local Input = require(Core.Input)

export type LoadingInfo = {
	title: string?,
	steps: { string }?,
	width: number?,
	height: number?,
	showSidebar: boolean?,
}

export type LoadingHandle = {
	type: string,
	gui: ScreenGui,
	frame: Frame,
	stepLabels: { TextLabel },
	stepIcons: { Frame },
	current: number,
	finished: boolean,
	errored: boolean,
	onDestroy: (() -> ())?,

	setStep: (self: LoadingHandle, index: number, label: string?) -> (),
	setStatus: (self: LoadingHandle, text: string) -> (),
	progress: (self: LoadingHandle, fraction: number) -> (),
	complete: (self: LoadingHandle) -> (),
	error: (self: LoadingHandle, message: string) -> (),
	destroy: (self: LoadingHandle) -> (),
}

local Loading = {}
Loading.__index = Loading

function Loading.new(ctx: any, info: LoadingInfo?): LoadingHandle
	local self = setmetatable({}, Loading)
	self.type = "Loading"
	self.current = 0
	self.finished = false
	self.errored = false
	self.stepLabels = {}
	self.stepIcons = {}

	local steps = (info and info.steps) or { "Initialisiere" }
	local width = (info and info.width) or 460
	local height = (info and info.height) or 300

	local gui = Instance.new("ScreenGui")
	gui.Name = "AZPrismLoading"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 1100
	if Input.isMobile() then
		gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	end
	gui.Parent = ctx.parent
	self.gui = gui

	local root = Instance.new("Frame")
	root.Name = "root"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.Parent = gui

	local scaleObj = Instance.new("UIScale")
	scaleObj.Scale = 1
	scaleObj.Parent = root

	local frame = Instance.new("CanvasGroup")
	frame.Name = "loading"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromOffset(width, height)
	frame.BackgroundColor3 = Color3.fromRGB(17, 19, 23)
	frame.BorderSizePixel = 0
	Style.register(ctx, frame, { BackgroundColor3 = "bg.window" })
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1
	stroke.Color = Color3.fromRGB(54, 60, 70)
	stroke.Transparency = 0.2
	Style.register(ctx, stroke, { Color = "outline.strong" })
	stroke.Parent = frame
	frame.Parent = root
	self.frame = frame

	-- Accent bar
	local accentBar = Instance.new("Frame")
	accentBar.Size = UDim2.new(1, -24, 0, 2)
	accentBar.Position = UDim2.fromOffset(12, 0)
	accentBar.BorderSizePixel = 0
	accentBar.BackgroundColor3 = Color3.fromRGB(124, 147, 255)
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(Color3.fromRGB(124, 147, 255), Color3.fromRGB(176, 124, 255))
	grad.Parent = accentBar
	accentBar.Parent = frame

	-- Sidebar (brand)
	local showSidebar = if info then info.showSidebar ~= false else true
	local sidebarWidth = if showSidebar then 140 else 0
	local sidebar = Instance.new("Frame")
	sidebar.Name = "sidebar"
	sidebar.BackgroundColor3 = Color3.fromRGB(23, 26, 31)
	sidebar.BorderSizePixel = 0
	sidebar.Size = UDim2.new(0, sidebarWidth, 1, 0)
	sidebar.Visible = showSidebar
	Style.register(ctx, sidebar, { BackgroundColor3 = "bg.surface" })
	local sc = Instance.new("UICorner")
	sc.CornerRadius = UDim.new(0, 12)
	sc.Parent = sidebar
	sidebar.Parent = frame

	if showSidebar then
		local logo = Logo.new({
			parent = sidebar,
			size = 34,
			position = UDim2.new(0.5, -17, 0, height / 2 - 60),
			wordmark = false,
		})
		self.logo = logo
		local brand = Style.label(ctx, {
			name = "brand",
			text = "AZ-PRISM",
			font = "font.heading",
			textSize = "size.textLabel",
			color = "text.secondary",
			position = UDim2.new(0, 0, 0, height / 2 - 16),
			size = UDim2.new(1, 0, 0, 18),
		})
		brand.Parent = sidebar
		local sub = Style.label(ctx, {
			name = "sub",
			text = "UI LIBRARY",
			font = "font.mono",
			textSize = "size.textSmall",
			color = "text.subtle",
			position = UDim2.new(0, 0, 0, height / 2 + 4),
			size = UDim2.new(1, 0, 0, 14),
		})
		sub.Parent = sidebar
	end

	-- Main area
	local main = Instance.new("Frame")
	main.Name = "main"
	main.BackgroundTransparency = 1
	main.BorderSizePixel = 0
	main.Position = UDim2.fromOffset(sidebarWidth + 20, 0)
	main.Size = UDim2.new(1, -(sidebarWidth + 40), 1, 0)
	main.Parent = frame
	self.main = main

	local title = Style.label(ctx, {
		name = "title",
		text = (info and info.title) or "AZ-Prism wird geladen",
		font = "font.heading",
		textSize = "size.textTitle",
		color = "text.primary",
		position = UDim2.fromOffset(0, 28),
		size = UDim2.new(1, 0, 0, 24),
		align = Enum.TextXAlignment.Left,
		parent = main,
	})
	self.title = title

	local status = Style.label(ctx, {
		name = "status",
		text = "Warte…",
		font = "font.mono",
		textSize = "size.textSmall",
		color = "text.muted",
		position = UDim2.fromOffset(0, 54),
		size = UDim2.new(1, 0, 0, 16),
		align = Enum.TextXAlignment.Left,
		parent = main,
	})
	self.statusLabel = status

	-- Progress bar
	local track = Instance.new("Frame")
	track.Name = "progress-track"
	track.BackgroundColor3 = Color3.fromRGB(32, 36, 43)
	track.BorderSizePixel = 0
	track.Position = UDim2.fromOffset(0, 78)
	track.Size = UDim2.new(1, 0, 0, 6)
	track.ClipsDescendants = true
	Style.register(ctx, track, { BackgroundColor3 = "bg.elevated" })
	local tc = Instance.new("UICorner")
	tc.CornerRadius = UDim.new(1, 0)
	tc.Parent = track
	track.Parent = main

	local fill = Instance.new("Frame")
	fill.Name = "fill"
	fill.BackgroundColor3 = Color3.fromRGB(124, 147, 255)
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	local fc = Instance.new("UICorner")
	fc.CornerRadius = UDim.new(1, 0)
	fc.Parent = fill
	local fgrad = Instance.new("UIGradient")
	fgrad.Color = ColorSequence.new(Color3.fromRGB(124, 147, 255), Color3.fromRGB(176, 124, 255))
	fgrad.Parent = fill
	fill.Parent = track
	self.progressFill = fill
	self.progressTrack = track

	-- Steps list
	local stepsFrame = Instance.new("ScrollingFrame")
	stepsFrame.Name = "steps"
	stepsFrame.BackgroundTransparency = 1
	stepsFrame.BorderSizePixel = 0
	stepsFrame.Position = UDim2.fromOffset(0, 98)
	stepsFrame.Size = UDim2.new(1, 0, 1, -130)
	stepsFrame.ScrollBarThickness = 3
	stepsFrame.ScrollBarImageColor3 = Color3.fromRGB(54, 60, 70)
	stepsFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
	stepsFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	stepsFrame.Parent = main

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = stepsFrame

	for i, stepText in ipairs(steps) do
		local row = Instance.new("Frame")
		row.Name = "step" .. i
		row.BackgroundTransparency = 1
		row.Size = UDim2.new(1, 0, 0, 20)
		row.LayoutOrder = i
		row.Parent = stepsFrame

		local iconHolder = Instance.new("Frame")
		iconHolder.Name = "icon"
		iconHolder.BackgroundTransparency = 1
		iconHolder.Size = UDim2.fromOffset(16, 16)
		iconHolder.Position = UDim2.new(0, 0, 0, 2)
		iconHolder.Parent = row
		-- pending dot
		local dot = Instance.new("Frame")
		dot.Name = "dot"
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.fromScale(0.5, 0.5)
		dot.Size = UDim2.fromOffset(6, 6)
		dot.BackgroundColor3 = Color3.fromRGB(76, 82, 92)
		dot.BorderSizePixel = 0
		local drc = Instance.new("UICorner")
		drc.CornerRadius = UDim.new(1, 0)
		drc.Parent = dot
		dot.Parent = iconHolder
		self.stepIcons[i] = iconHolder

		local lbl = Style.label(ctx, {
			name = "text",
			text = stepText,
			font = "font.body",
			textSize = "size.textLabel",
			color = "text.muted",
			position = UDim2.fromOffset(24, 0),
			size = UDim2.new(1, -24, 1, 0),
			align = Enum.TextXAlignment.Left,
			parent = row,
		})
		self.stepLabels[i] = lbl
	end

	-- Error banner (hidden)
	local errBanner = Instance.new("Frame")
	errBanner.Name = "error"
	errBanner.BackgroundColor3 = Color3.fromRGB(48, 26, 26)
	errBanner.BorderSizePixel = 0
	errBanner.Position = UDim2.new(0, 0, 1, -34)
	errBanner.Size = UDim2.new(1, 0, 0, 26)
	errBanner.Visible = false
	local ec = Instance.new("UICorner")
	ec.CornerRadius = UDim.new(0, 6)
	ec.Parent = errBanner
	errBanner.Parent = main
	self.errorBanner = errBanner

	local errLabel = Style.label(ctx, {
		name = "err-text",
		text = "",
		font = "font.mono",
		textSize = "size.textSmall",
		color = "status.error",
		position = UDim2.fromOffset(8, 0),
		size = UDim2.new(1, -16, 1, 0),
		align = Enum.TextXAlignment.Left,
		parent = errBanner,
	})
	self.errorLabel = errLabel

	-- entrance animation
	if Animation.isMotionEnabled() then
		frame.GroupTransparency = 1
		Animation.to(frame, { GroupTransparency = 0 }, { duration = 0.25, style = Enum.EasingStyle.Quad })
	end

	Style.track(ctx, frame)
	return self :: LoadingHandle
end

function Loading.setStep(self: LoadingHandle, index: number, label: string?)
	if self.finished then
		return
	end
	-- mark previous steps as done
	for i = 1, index - 1 do
		local holder = self.stepIcons[i]
		if holder then
			local dot = holder:FindFirstChild("dot")
			if dot then
				dot:Destroy()
			end
			if not holder:FindFirstChild("check") then
				local check = Icons.render("status.check", 14, Color3.fromRGB(61, 220, 151))
				check.Name = "check"
				check.Parent = holder
			end
		end
		if self.stepLabels[i] then
			self.stepLabels[i].TextColor3 = Color3.fromRGB(166, 173, 184)
		end
	end

	self.current = index
	if label and self.stepLabels[index] then
		self.stepLabels[index].Text = label
	end

	-- current step: animated spinner
	local holder = self.stepIcons[index]
	if holder then
		local dot = holder:FindFirstChild("dot")
		if dot then
			dot:Destroy()
		end
		if not holder:FindFirstChild("spinner") then
			local spin = Icons.render("chrome.spinner", 14, Color3.fromRGB(124, 147, 255), "spin")
			spin.Name = "spinner"
			spin.Parent = holder
		end
	end
	if self.stepLabels[index] then
		self.stepLabels[index].TextColor3 = Color3.fromRGB(233, 236, 241)
	end

	-- progress
	local n = #self.stepLabels
	self:progress(math.clamp((index - 1) / math.max(n, 1), 0, 1))
end

function Loading.setStatus(self: LoadingHandle, text: string)
	self.statusLabel.Text = text
end

function Loading.progress(self: LoadingHandle, fraction: number)
	fraction = math.clamp(fraction, 0, 1)
	if Animation.isMotionEnabled() then
		Animation.to(self.progressFill, { Size = UDim2.fromScale(fraction, 1) }, { duration = 0.3, style = Enum.EasingStyle.Quad })
	else
		self.progressFill.Size = UDim2.fromScale(fraction, 1)
	end
end

function Loading.complete(self: LoadingHandle)
	if self.finished then
		return
	end
	self.finished = true
	self:progress(1)
	-- mark all steps done
	for i = 1, #self.stepLabels do
		local holder = self.stepIcons[i]
		if holder then
			for _, child in ipairs(holder:GetChildren()) do
				if child.Name == "dot" or child.Name == "spinner" then
					child:Destroy()
				end
			end
			if not holder:FindFirstChild("check") then
				local check = Icons.render("status.check", 14, Color3.fromRGB(61, 220, 151))
				check.Name = "check"
				check.Parent = holder
			end
		end
		self.stepLabels[i].TextColor3 = Color3.fromRGB(166, 173, 184)
	end
	self:setStatus("Fertig")

	task.delay(0.25, function()
		if self.gui and not self.errored then
			self:destroy()
		end
	end)
end

function Loading.error(self: LoadingHandle, message: string)
	self.errored = true
	self.errorBanner.Visible = true
	self.errorLabel.Text = message
	self:setStatus("Fehler")
	-- stop spinner on current step
	local holder = self.stepIcons[self.current]
	if holder then
		local spin = holder:FindFirstChild("spinner")
		if spin then
			spin:Destroy()
		end
		local fail = Icons.render("status.error", 14, Color3.fromRGB(229, 100, 92))
		fail.Name = "fail"
		fail.Parent = holder
	end
	if self.stepLabels[self.current] then
		self.stepLabels[self.current].TextColor3 = Color3.fromRGB(229, 100, 92)
	end
end

function Loading.destroy(self: LoadingHandle)
	if self.gui then
		self.gui:Destroy()
		self.gui = nil
	end
end

return Loading
