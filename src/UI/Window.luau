--!strict
-- AZ-Prism · UI/Window
-- Main window: titlebar (drag/min/max/close), sidebar tabs, content area,
-- statusbar, edge/corner resize, responsive two-column switching, theme
-- reapplication, persistence hooks.

local Version = require(script.Parent.Parent.Version)
local Core = script.Parent.Parent.Core
local Style = require(script.Parent.Style)
local Icons = require(Core.Icons)
local Logo = require(Core.Logo)
local Animation = require(Core.Animation)
local Input = require(Core.Input)
local Theme = require(Core.Theme)
local Resources = require(Core.Resources)
local Tab = require(script.Parent.Tab)

export type WindowInfo = {
	title: string?,
	author: string?,
	icon: string?,
	width: number?,
	height: number?,
	resizable: boolean?,
	scale: number?,
	sidebarDefault: boolean?,
	hideOnClose: boolean?,
	destroyOnClose: boolean?,
	theme: string?,
	persist: boolean?,
	onClose: (() -> ())?,
}

export type WindowHandle = {
	type: string,
	instance: Frame,
	title: string,
	tabs: { any },
	notifications: Frame,
	sidebarVisible: boolean,
	destroyed: boolean,
	minimized: boolean,
	fullscreen: boolean,
	closed: boolean,
	ctx: Style.Ctx,

	addTab: (self: WindowHandle, info: any) -> any,
	getTab: (self: WindowHandle, id: string) -> any?,
	getElement: (self: WindowHandle, id: string) -> any?,
	selectTab: (self: WindowHandle, tab: any, instant: boolean?) -> (),
	show: (self: WindowHandle, instant: boolean?) -> (),
	hide: (self: WindowHandle, instant: boolean?) -> (),
	minimize: (self: WindowHandle) -> (),
	restore: (self: WindowHandle) -> (),
	close: (self: WindowHandle) -> (),
	setTitle: (self: WindowHandle, title: string) -> (),
	setTheme: (self: WindowHandle, themeName: string) -> (),
	toggleFullscreen: (self: WindowHandle) -> (),
	destroy: (self: WindowHandle) -> (),
}

local Window = {}
Window.__index = Window

function Window.new(ctx: Style.Ctx, info: WindowInfo): WindowHandle
	local self = setmetatable({}, Window)
	self.type = "Window"
	self.ctx = ctx
	self.tabs = {}
	self.title = info.title or "AZ-Prism"
	self.destroyed = false
	self.minimized = false
	self.fullscreen = false
	self.closed = true -- starts hidden until :show()
	self.sidebarVisible = info.sidebarDefault ~= false
	self._order = 0

	local width = info.width or 660
	local height = info.height or 440
	self._baseWidth = width
	self._baseHeight = height

	-- ScreenGui ---------------------------------------------------------------
	local gui = Instance.new("ScreenGui")
	gui.Name = "AZPrism"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 1000
	if Input.isMobile() then
		gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	end
	gui.Parent = ctx.parent
	self.gui = gui

	-- Root (for scale) --------------------------------------------------------
	local root = Instance.new("Frame")
	root.Name = "root"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.Parent = gui
	self.root = root

	local scaleObj = Instance.new("UIScale")
	scaleObj.Scale = info.scale or 1
	scaleObj.Parent = root
	self.scaleObj = scaleObj

	-- Overlay layer for popups (dropdowns, color picker, context menus):
	-- sibling of the window so `win.ClipsDescendants` never clips them.
	local overlay = Instance.new("Frame")
	overlay.Name = "overlay"
	overlay.BackgroundTransparency = 1
	overlay.BorderSizePixel = 0
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.ZIndex = 40
	overlay.ClipsDescendants = false
	overlay.Parent = root
	self.overlay = overlay
	ctx.overlay = overlay
	-- open popup close-functions (elements register here)
	ctx._openPopups = ctx._openPopups or {}

	-- Window frame (CanvasGroup: enables clean show/hide fades) ---------------
	local win = Instance.new("CanvasGroup")
	win.Name = "window"
	win.AnchorPoint = Vector2.new(0.5, 0.5)
	win.Position = UDim2.fromScale(0.5, 0.5)
	win.Size = UDim2.fromOffset(width, height)
	win.BackgroundColor3 = Color3.fromRGB(17, 19, 23)
	win.BorderSizePixel = 0
	win.Visible = false
	win.ClipsDescendants = true
	Style.register(ctx, win, { BackgroundColor3 = "bg.window" })
	local winCorner = Instance.new("UICorner")
	winCorner.CornerRadius = UDim.new(0, 10)
	winCorner.Parent = win
	local winStroke = Instance.new("UIStroke")
	winStroke.Thickness = 1
	winStroke.Color = Color3.fromRGB(54, 60, 70)
	winStroke.Transparency = 0.2
	winStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	Style.register(ctx, winStroke, { Color = "outline.strong" })
	winStroke.Parent = win
	self._stroke = winStroke
	win.Parent = root
	self.frame = win
	self.instance = win -- public alias

	-- Accent gradient bar (own brand) -----------------------------------------
	local accentBar = Instance.new("Frame")
	accentBar.Name = "accent"
	accentBar.Size = UDim2.new(1, -24, 0, 2)
	accentBar.Position = UDim2.fromOffset(12, 0)
	accentBar.BorderSizePixel = 0
	accentBar.BackgroundColor3 = Color3.fromRGB(124, 147, 255)
	accentBar.ZIndex = 5
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(Color3.fromRGB(124, 147, 255), Color3.fromRGB(176, 124, 255))
	grad.Parent = accentBar
	accentBar.Parent = win
	self.accentBar = accentBar

	-- Titlebar -----------------------------------------------------------------
	local titlebar = Instance.new("Frame")
	titlebar.Name = "titlebar"
	titlebar.BackgroundTransparency = 1
	titlebar.BorderSizePixel = 0
	titlebar.Size = UDim2.new(1, 0, 0, 36)
	titlebar.ZIndex = 6
	titlebar.Parent = win
	self.titlebar = titlebar

	local titleLogo = Logo.new({ parent = titlebar, size = 14, position = UDim2.fromOffset(12, 11), wordmark = false })
	self.titleLogo = titleLogo

	local titleLabel = Style.label(ctx, {
		name = "title",
		text = self.title,
		font = "font.heading",
		textSize = "size.textTitle",
		color = "text.primary",
		position = UDim2.fromOffset(34, 0),
		size = UDim2.new(1, -160, 1, 0),
		align = Enum.TextXAlignment.Left,
		parent = titlebar,
	})
	self.titleLabel = titleLabel

	local versionLabel = Style.label(ctx, {
		name = "version",
		text = "v" .. Version.display(),
		font = "font.mono",
		textSize = "size.textSmall",
		color = "text.subtle",
		position = UDim2.new(1, -150, 0, 0),
		size = UDim2.fromOffset(80, 36),
		align = Enum.TextXAlignment.Right,
		parent = titlebar,
	})

	-- Window controls (min/max/close) -----------------------------------------
	local controls = Instance.new("Frame")
	controls.Name = "controls"
	controls.BackgroundTransparency = 1
	controls.BorderSizePixel = 0
	controls.AnchorPoint = Vector2.new(1, 0)
	controls.Position = UDim2.new(1, -8, 0, 0)
	controls.Size = UDim2.fromOffset(92, 36)
	controls.ZIndex = 7
	controls.Parent = titlebar

	local function makeControl(name: string, order: number, onClick: () -> ()): TextButton
		local b = Instance.new("TextButton")
		b.Name = name
		b.AutoButtonColor = false
		b.BackgroundColor3 = Color3.fromRGB(32, 36, 43)
		b.BorderSizePixel = 0
		b.Text = ""
		b.Selectable = true
		b.Size = UDim2.fromOffset(26, 26)
		b.Position = UDim2.new(0, (order - 1) * 30, 0, 5)
		b.ZIndex = 8
		Style.register(ctx, b, { BackgroundColor3 = "bg.elevated" })
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 6)
		c.Parent = b
		b.MouseButton1Click:Connect(onClick)
		b.MouseEnter:Connect(function()
			Style.hoverTween(b, { BackgroundTransparency = 0.65 })
		end)
		b.MouseLeave:Connect(function()
			Style.hoverTween(b, { BackgroundTransparency = 0 })
		end)
		b.Parent = controls
		return b
	end

	self.minimizeBtn = makeControl("minimize", 1, function()
		if self.minimized then
			self:restore()
		else
			self:minimize()
		end
	end)
	Icons.render("chrome.minimize", 12, Color3.fromRGB(166, 173, 184)).Parent = self.minimizeBtn

	self.maximizeBtn = makeControl("maximize", 2, function()
		self:toggleFullscreen()
	end)
	self._maxIcon = Icons.render("chrome.maximize", 12, Color3.fromRGB(166, 173, 184))
	self._maxIcon.Parent = self.maximizeBtn

	self.closeBtn = makeControl("close", 3, function()
		if info.hideOnClose or not info.destroyOnClose then
			self:hide()
		end
		if info.onClose then
			task.spawn(function()
				local ok, err = pcall(info.onClose)
				if not ok then
					warn("[AZ-Prism] onClose error:", err)
				end
			end)
		end
		if info.destroyOnClose then
			self:destroy()
		end
	end)
	local closeIcon = Icons.render("chrome.close", 12, Color3.fromRGB(229, 100, 92))
	closeIcon.Parent = self.closeBtn

	-- Body: sidebar + content --------------------------------------------------
	local body = Instance.new("Frame")
	body.Name = "body"
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.Position = UDim2.fromOffset(0, 36)
	body.Size = UDim2.new(1, 0, 1, -36 - 26) -- minus titlebar & statusbar
	body.ZIndex = 4
	body.Parent = win
	self.body = body

	local sidebar = Instance.new("Frame")
	sidebar.Name = "sidebar"
	sidebar.BackgroundColor3 = Color3.fromRGB(23, 26, 31)
	sidebar.BorderSizePixel = 0
	sidebar.Size = UDim2.new(0, 150, 1, 0)
	sidebar.ZIndex = 4
	Style.register(ctx, sidebar, { BackgroundColor3 = "bg.surface" })
	sidebar.Parent = body
	self.sidebar = sidebar

	local sidebarList = Instance.new("UIListLayout")
	sidebarList.FillDirection = Enum.FillDirection.Vertical
	sidebarList.SortOrder = Enum.SortOrder.LayoutOrder
	sidebarList.Padding = UDim.new(0, 4)
	sidebarList.Parent = sidebar
	self.sidebarList = sidebarList

	local sidebarPad = Instance.new("UIPadding")
	sidebarPad.PaddingTop = UDim.new(0, 8)
	sidebarPad.PaddingLeft = UDim.new(0, 6)
	sidebarPad.PaddingRight = UDim.new(0, 6)
	sidebarPad.Parent = sidebar

	-- sidebar footer: logo watermark + version
	local footer = Instance.new("Frame")
	footer.Name = "footer"
	footer.BackgroundTransparency = 1
	footer.BorderSizePixel = 0
	footer.AnchorPoint = Vector2.new(0, 1)
	footer.Position = UDim2.new(0, 0, 1, -6)
	footer.Size = UDim2.new(1, 0, 0, 44)
	footer.ZIndex = 5
	footer.Parent = sidebar
	local footLabel = Style.label(ctx, {
		name = "brand",
		text = "AZ-PRISM",
		font = "font.heading",
		textSize = "size.textSmall",
		color = "text.subtle",
		position = UDim2.fromOffset(10, 4),
		size = UDim2.new(1, -10, 0, 16),
		align = Enum.TextXAlignment.Left,
		parent = footer,
	})
	local accentDot = Instance.new("Frame")
	accentDot.Size = UDim2.fromOffset(5, 5)
	accentDot.Position = UDim2.fromOffset(10, 24)
	accentDot.BackgroundColor3 = Color3.fromRGB(124, 147, 255)
	accentDot.BorderSizePixel = 0
	local dc = Instance.new("UICorner")
	dc.CornerRadius = UDim.new(1, 0)
	dc.Parent = accentDot
	accentDot.Parent = footer

	-- Content host -------------------------------------------------------------
	local contentHost = Instance.new("Frame")
	contentHost.Name = "content"
	contentHost.BackgroundTransparency = 1
	contentHost.BorderSizePixel = 0
	contentHost.Position = UDim2.new(0, 150, 0, 0)
	contentHost.Size = UDim2.new(1, -150, 1, 0)
	contentHost.ZIndex = 4
	contentHost.ClipsDescendants = true
	contentHost.Parent = body
	self.contentHost = contentHost

	-- Statusbar ----------------------------------------------------------------
	local statusbar = Instance.new("Frame")
	statusbar.Name = "statusbar"
	statusbar.BackgroundColor3 = Color3.fromRGB(23, 26, 31)
	statusbar.BorderSizePixel = 0
	statusbar.AnchorPoint = Vector2.new(0, 1)
	statusbar.Position = UDim2.new(0, 0, 1, 0)
	statusbar.Size = UDim2.new(1, 0, 0, 26)
	statusbar.ZIndex = 5
	Style.register(ctx, statusbar, { BackgroundColor3 = "bg.surface" })
	statusbar.Parent = win
	self.statusbar = statusbar

	local statusLeft = Style.label(ctx, {
		name = "status-left",
		text = "",
		font = "font.mono",
		textSize = "size.textSmall",
		color = "text.muted",
		position = UDim2.fromOffset(14, 0),
		size = UDim2.new(0.5, -14, 1, 0),
		align = Enum.TextXAlignment.Left,
		parent = statusbar,
	})
	self.statusLeft = statusLeft

	local statusRight = Style.label(ctx, {
		name = "status-right",
		text = "",
		font = "font.mono",
		textSize = "size.textSmall",
		color = "text.subtle",
		position = UDim2.new(0.5, 0, 0, 0),
		size = UDim2.new(0.5, -14, 1, 0),
		align = Enum.TextXAlignment.Right,
		parent = statusbar,
	})
	self.statusRight = statusRight
	self:setStatus(string.format("%dx%d · %s", width, height, Input.currentDeviceLabel():lower()))

	-- Notification host (top-right of window) ----------------------------------
	local notifHost = Instance.new("Frame")
	notifHost.Name = "notifications"
	notifHost.BackgroundTransparency = 1
	notifHost.BorderSizePixel = 0
	notifHost.AnchorPoint = Vector2.new(1, 0)
	notifHost.Position = UDim2.new(1, -12, 0, 44)
	notifHost.Size = UDim2.fromOffset(280, 0)
	notifHost.AutomaticSize = Enum.AutomaticSize.Y
	notifHost.ZIndex = 20
	notifHost.Visible = false
	notifHost.Parent = win
	local nl = Instance.new("UIListLayout")
	nl.FillDirection = Enum.FillDirection.Vertical
	nl.SortOrder = Enum.SortOrder.LayoutOrder
	nl.Padding = UDim.new(0, 8)
	nl.HorizontalAlignment = Enum.HorizontalAlignment.Right
	nl.Parent = notifHost
	self.notifications = notifHost
	self._notifLayout = nl

	-- Dragging -----------------------------------------------------------------
	local dragging = false
	local dragStart: Vector2? = nil
	local startPos: Vector2? = nil

	titlebar.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		if self.fullscreen then
			return
		end
		dragging = true
		dragStart = input.Position
		startPos = win.Position
		self._stroke.Thickness = 1.6
		-- ensure drag continues even if the cursor leaves the titlebar
		local moveConn: RBXScriptConnection? = nil
		local endConn: RBXScriptConnection? = nil
		moveConn = UserInputService.InputChanged:Connect(function(changed)
			if changed.UserInputType == Enum.UserInputType.MouseMovement or changed.UserInputType == Enum.UserInputType.Touch then
				if dragStart and startPos and dragging then
					local delta = (changed.Position - dragStart) * (1 / scaleObj.Scale)
					local newPos = startPos + UDim2.fromOffset(delta.X, delta.Y)
					-- clamp inside screen (approximately, ignoring insets)
					local cam = if workspace ~= nil then workspace.CurrentCamera else nil
					local vp = if cam then cam.ViewportSize else Vector2.new(1920, 1080)
					local hw = win.AbsoluteSize.X / 2
					local hh = win.AbsoluteSize.Y / 2
					local minX = hw / vp.X
					local maxX = 1 - hw / vp.X
					local minY = hh / vp.Y
					local maxY = 1 - hh / vp.Y
					local sx = math.clamp(newPos.X.Scale, minX, maxX)
					local sy = math.clamp(newPos.Y.Scale, minY, maxY)
					-- preserve offset while clamping scale: recompute offset accordingly
					win.Position = UDim2.new(sx, newPos.X.Offset, sy, newPos.Y.Offset)
				end
			end
		end)
		endConn = UserInputService.InputEnded:Connect(function(ended)
			if ended.UserInputType == Enum.UserInputType.MouseButton1 or ended.UserInputType == Enum.UserInputType.Touch then
				dragging = false
				self._stroke.Thickness = 1
				if moveConn then
					moveConn:Disconnect()
				end
				if endConn then
					endConn:Disconnect()
				end
				self:_saveWindowState()
			end
		end)
	end)

	-- Resize handle (bottom-right corner + right/bottom edges) -----------------
	if info.resizable ~= false then
		self:_buildResize()
	end

	-- Theme change reapplication ----------------------------------------------
	self._themeConn = Theme.onChanged:Connect(function()
		self:_applyTheme()
	end)

	-- Keyboard: focus ring on content when using keyboard ---------------------
	self._inputConn = Input.onLastInputChanged:Connect(function(device)
		if device == "keyboard" or device == "gamepad" then
			self.statusRight.Text = Input.deviceHint()
		else
			self.statusRight.Text = Input.currentDeviceLabel():lower()
		end
	end)

	self:_applyTheme()

	-- Resources for this window: a child registry owned by the parent
	-- (library-global) registry, so AZPrism.unload() reaches us. Elements
	-- created with this ctx register into the window-scoped registry.
	local winResources = Resources.new("Window:" .. self.title)
	ctx.resources:addChild(winResources, "window")
	winResources:add(function()
		self:destroy()
	end, "windowTeardown")
	self.resources = winResources
	ctx.resources = winResources

	-- Responsive layout watcher
	self:_watchLayout()

	return self :: WindowHandle
end

--// Resize -------------------------------------------------------------------

function Window._buildResize(self: WindowHandle)
	local win = self.frame
	local grip = Instance.new("TextButton")
	grip.Name = "resize-grip"
	grip.AutoButtonColor = false
	grip.BackgroundTransparency = 1
	grip.BorderSizePixel = 0
	grip.Text = ""
	grip.AnchorPoint = Vector2.new(1, 1)
	grip.Position = UDim2.fromScale(1, 1)
	grip.Size = UDim2.fromOffset(18, 18)
	grip.ZIndex = 10
	grip.Selectable = false
	local gripIcon = Icons.render("chrome.resize", 10, Color3.fromRGB(118, 126, 138))
	gripIcon.AnchorPoint = Vector2.new(1, 1)
	gripIcon.Position = UDim2.new(1, -4, 1, -4)
	gripIcon.ZIndex = 11
	gripIcon.Parent = grip
	grip.Parent = win

	-- edge zones
	local function makeEdge(name: string, size: UDim2, pos: UDim2, anchor: Vector2): Frame
		local e = Instance.new("Frame")
		e.Name = name
		e.BackgroundTransparency = 1
		e.Size = size
		e.Position = pos
		e.AnchorPoint = anchor
		e.ZIndex = 9
		e.Parent = win
		return e
	end
	local rightEdge = makeEdge("edge-right", UDim2.fromOffset(6, 1), UDim2.fromScale(1, 0.5), Vector2.new(1, 0.5))
	local bottomEdge = makeEdge("edge-bottom", UDim2.fromOffset(1, 6), UDim2.fromScale(0.5, 1), Vector2.new(0.5, 1))
	rightEdge.Size = UDim2.new(0, 6, 1, -24)
	rightEdge.Position = UDim2.new(1, 0, 0, 12)
	bottomEdge.Size = UDim2.new(1, -24, 0, 6)
	bottomEdge.Position = UDim2.new(0, 12, 1, 0)

	local minW, minH = 420, 300
	local maxW, maxH = 1400, 900

	local function startResize(input: InputObject, axisX: boolean, axisY: boolean)
		if self.fullscreen then
			return
		end
		local startSize = win.Size
		local startPos = input.Position
		local conn: RBXScriptConnection? = nil
		local endConn: RBXScriptConnection? = nil
		conn = UserInputService.InputChanged:Connect(function(changed)
			if changed.UserInputType ~= Enum.UserInputType.MouseMovement and changed.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			local delta = (changed.Position - startPos) * (1 / self.scaleObj.Scale)
			local w = startSize.X.Offset
			local h = startSize.Y.Offset
			if axisX then
				w = math.clamp(w + delta.X, minW, maxW)
			end
			if axisY then
				h = math.clamp(h + delta.Y, minH, maxH)
			end
			win.Size = UDim2.fromOffset(w, h)
		end)
		endConn = UserInputService.InputEnded:Connect(function(ended)
			if ended.UserInputType == Enum.UserInputType.MouseButton1 or ended.UserInputType == Enum.UserInputType.Touch then
				if conn then
					conn:Disconnect()
				end
				if endConn then
					endConn:Disconnect()
				end
				self:setStatus(string.format("%dx%d", math.floor(win.Size.X.Offset), math.floor(win.Size.Y.Offset)))
				self:_saveWindowState()
			end
		end)
	end

	for _, target in ipairs({ grip, rightEdge, bottomEdge }) do
		target.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				local isGrip = target == grip
				startResize(input, isGrip or target == rightEdge, isGrip or target == bottomEdge)
			end
		end)
	end
end

--// Layout -------------------------------------------------------------------

function Window._watchLayout(self: WindowHandle)
	-- Two columns when the content area is wide enough.
	local conn: RBXScriptConnection? = nil
	conn = self.contentHost:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if not conn or self.destroyed then
			if conn then
				conn:Disconnect()
			end
			return
		end
		local wide = self.contentHost.AbsoluteSize.X >= 640
		if wide ~= self._wide then
			self._wide = wide
			for _, tab in ipairs(self.tabs) do
				tab:setLayoutMode(wide)
				for _, st in ipairs(tab.subtabs) do
					st:setLayoutMode(wide)
				end
			end
		end
	end)
	self._layoutConn = conn
	self._wide = self.contentHost.AbsoluteSize.X >= 640
end

function Window._applyTheme(self: WindowHandle)
	-- Statusbar/sidebar already token-registered; refresh window title colors
	-- are registered via Style. Everything registered through Style.refreshAll
	-- happens in Theme.set. Nothing extra required here — hook exists for
	-- per-window accent overrides later.
end

--// Tabs ---------------------------------------------------------------------

function Window.addTab(self: WindowHandle, info: any): any
	local tab = Tab.new(self.ctx, self, info)
	table.insert(self.tabs, tab)
	if #self.tabs == 1 then
		self:selectTab(tab, true)
	end
	return tab
end

function Window.getTab(self: WindowHandle, id: string): any?
	for _, tab in ipairs(self.tabs) do
		if tab.id == id then
			return tab
		end
	end
	return nil
end

function Window.selectTab(self: WindowHandle, tab: any, instant: boolean?)
	if self._activeTab == tab then
		return
	end
	local previous = self._activeTab
	self._activeTab = tab
	if previous then
		previous:hide(instant)
	end
	tab:show(instant)
	self:setStatus(tab.label and tab.label.Text or tab.id)
end

--// Visibility ---------------------------------------------------------------

function Window.show(self: WindowHandle, instant: boolean?)
	local win = self.frame
	self.closed = false
	win.Visible = true
	if instant or not Animation.isMotionEnabled() then
		win.Size = UDim2.fromOffset(self._baseWidth, self._baseHeight)
		win.GroupTransparency = 0
		return
	end
	-- grow-in
	local targetW, targetH = self._baseWidth, self._baseHeight
	win.Size = UDim2.fromOffset(targetW * 0.94, targetH * 0.94)
	local props = { Size = UDim2.fromOffset(targetW, targetH) }
	Animation.to(win, props, { duration = 0.22, style = Enum.EasingStyle.Quint, direction = Enum.EasingDirection.Out })
end

function Window.hide(self: WindowHandle, instant: boolean?)
	if self.destroyed then
		return
	end
	self.closed = true
	self:_closePopups()
	local win = self.frame
	if instant or not Animation.isMotionEnabled() then
		win.Visible = false
		win.GroupTransparency = 0
		return
	end
	local tween = Animation.to(win, { GroupTransparency = 1 }, { duration = 0.12, style = Enum.EasingStyle.Quad })
	if tween then
		tween.Completed:Connect(function()
			if self.closed and not self.destroyed then
				win.Visible = false
				win.GroupTransparency = 0
			end
		end)
	else
		win.Visible = false
		win.GroupTransparency = 0
	end
end

function Window.minimize(self: WindowHandle)
	if self.minimized or self.destroyed then
		return
	end
	self.minimized = true
	self:_closePopups()
	local win = self.frame
	-- shrink to titlebar only, then hide content
	self.body.Visible = false
	self.statusbar.Visible = false
	local fullH = win.Size.Y.Offset
	self._restoreHeight = fullH
	local target = UDim2.fromOffset(win.Size.X.Offset, 36 + 4)
	if not Animation.isMotionEnabled() then
		win.Size = target
	else
		Animation.to(win, target, { duration = 0.18, style = Enum.EasingStyle.Quint, direction = Enum.EasingDirection.Out })
	end
	self:setStatus("minimized")
end

function Window.restore(self: WindowHandle)
	if not self.minimized or self.destroyed then
		return
	end
	self.minimized = false
	self.body.Visible = true
	self.statusbar.Visible = true
	local h = self._restoreHeight or self._baseHeight
	local target = UDim2.fromOffset(self.frame.Size.X.Offset, h)
	if not Animation.isMotionEnabled() then
		self.frame.Size = target
	else
		Animation.to(self.frame, target, { duration = 0.2, style = Enum.EasingStyle.Quint, direction = Enum.EasingDirection.Out })
	end
	self:setStatus("restored")
end

function Window.toggleFullscreen(self: WindowHandle)
	if self.destroyed then
		return
	end
	self.fullscreen = not self.fullscreen
	local win = self.frame
	local cam = if workspace ~= nil then workspace.CurrentCamera else nil
	local vp = if cam then cam.ViewportSize else Vector2.new(1920, 1080)
	if self.fullscreen then
		self._preFs = {
			size = win.Size,
			pos = win.Position,
		}
		win.AnchorPoint = Vector2.new(0, 0)
		win.Position = UDim2.fromOffset(0, 0)
		win.Size = UDim2.fromOffset(vp.X, vp.Y)
		win.UICorner.CornerRadius = UDim.new(0, 0)
		self:setStatus("fullscreen")
	else
		if self._preFs then
			win.Size = self._preFs.size
			win.Position = self._preFs.pos
		else
			win.AnchorPoint = Vector2.new(0.5, 0.5)
			win.Position = UDim2.fromScale(0.5, 0.5)
			win.Size = UDim2.fromOffset(self._baseWidth, self._baseHeight)
		end
		win.UICorner.CornerRadius = UDim.new(0, 10)
		self:setStatus("windowed")
	end
	-- swap icon
	if self._maxIcon then
		self._maxIcon:Destroy()
		local name = if self.fullscreen then "chrome.restore" else "chrome.maximize"
		self._maxIcon = Icons.render(name, 12, Color3.fromRGB(166, 173, 184))
		self._maxIcon.Parent = self.maximizeBtn
	end
end

function Window.setTitle(self: WindowHandle, title: string)
	self.title = title
	self.titleLabel.Text = title
end

-- Closes every popup currently open in this window's overlay.
function Window._closePopups(self: WindowHandle)
	local set = (self.ctx :: any)._openPopups
	if not set then
		return
	end
	for close in pairs(set) do
		pcall(close)
	end
end

function Window.setStatus(self: WindowHandle, text: string)
	if self.statusLeft then
		self.statusLeft.Text = text
	end
end

function Window.setTheme(self: WindowHandle, themeName: string)
	Theme.set(themeName, self.ctx)
end

--// Persistence --------------------------------------------------------------

function Window._saveWindowState(self: WindowHandle)
	local CoreConfig = require(script.Parent.Parent.Core.Config)
	local ok = pcall(function()
		CoreConfig.saveWindowState(self.id or "main", {
			x = self.frame.Position.X.Scale,
			y = self.frame.Position.Y.Scale,
			w = self.frame.Size.X.Offset,
			h = self.frame.Size.Y.Offset,
			fullscreen = self.fullscreen,
		})
	end)
	return ok
end

function Window.loadWindowState(self: WindowHandle, id: string)
	self.id = id
	local CoreConfig = require(script.Parent.Parent.Core.Config)
	local state = CoreConfig.loadWindowState(id)
	if state then
		if state.w and state.h then
			self.frame.Size = UDim2.fromOffset(state.w, state.h)
			self._baseWidth = state.w
			self._baseHeight = state.h
		end
		if state.x and state.y then
			self.frame.Position = UDim2.new(state.x, 0, state.y, 0)
		end
	end
	return state ~= nil
end

--// Element lookup -----------------------------------------------------------

function Window.getElement(self: WindowHandle, id: string): any?
	for _, tab in ipairs(self.tabs) do
		local el = tab:getElement(id)
		if el then
			return el
		end
	end
	return nil
end

--// Teardown -----------------------------------------------------------------

function Window.destroy(self: WindowHandle)
	if self.destroyed then
		return
	end
	self.destroyed = true
	self.closed = true
	self:_closePopups()

	for _, tab in ipairs(self.tabs) do
		tab:destroy()
	end
	self.tabs = {}

	local teardowns = {
		self._themeConn,
		self._inputConn,
		self._layoutConn,
	}
	for _, c in ipairs(teardowns) do
		if c then
			pcall(function()
				c:Disconnect()
			end)
		end
	end

	if self.gui then
		self.gui:Destroy()
		self.gui = nil
	end

	-- Clean element connections/teardowns registered into the window ctx.
	if self.resources and not self.resources:isDestroyed() then
		self.resources:destroyAll() -- windowTeardown re-enters destroy() → no-op
	end
end

return Window
