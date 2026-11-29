--!strict
local UserInputService = game:GetService("UserInputService")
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

	self.versionLabel = versionLabel

	-- Window controls (min/max/close) -----------------------------------------
	local controls = Instance.new("Frame")
	controls.Name = "controls"
	controls.BackgroundTransparency = 1
	controls.BorderSizePixel = 0
	controls.AnchorPoint = Vector2.new(1, 0)
	controls.Position = UDim2.new(1, -8, 0, 0)
	controls.Size = UDim2.fromOffset(102, 36)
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
		b.Size = UDim2.fromOffset(32, 32)
		b.Position = UDim2.new(0, (order - 1) * 34, 0, 2)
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
	local minIcon = Icons.render("minimize", 14, Color3.fromRGB(200, 205, 214))
	minIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	minIcon.Position = UDim2.fromScale(0.5, 0.5)
	minIcon.Parent = self.minimizeBtn

	self.maximizeBtn = makeControl("maximize", 2, function()
		self:toggleFullscreen()
	end)
	self._maxIcon = Icons.render("maximize", 14, Color3.fromRGB(200, 205, 214))
	self._maxIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	self._maxIcon.Position = UDim2.fromScale(0.5, 0.5)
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
	local closeIcon = Icons.render("close", 14, Color3.fromRGB(229, 100, 92))
	closeIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	closeIcon.Position = UDim2.fromScale(0.5, 0.5)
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

	-- The layout is a sibling of tab buttons, never their parent. Scrolling
	-- keeps all tabs reachable on short touch screens.
	local sidebarList = Instance.new("ScrollingFrame")
	sidebarList.Name = "tabs"
	sidebarList.BackgroundTransparency = 1
	sidebarList.BorderSizePixel = 0
	sidebarList.Size = UDim2.new(1, 0, 1, -50)
	sidebarList.CanvasSize = UDim2.new(0, 0, 0, 0)
	sidebarList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sidebarList.ScrollBarThickness = 3
	Style.register(ctx, sidebarList, { ScrollBarImageColor3 = "outline.strong" })
	sidebarList.ZIndex = 5
	sidebarList.Parent = sidebar
	self.sidebarList = sidebarList
	local sidebarLayout = Instance.new("UIListLayout")
	sidebarLayout.FillDirection = Enum.FillDirection.Vertical
	sidebarLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sidebarLayout.Padding = UDim.new(0, 4)
	sidebarLayout.Parent = sidebarList
	local sidebarPad = Instance.new("UIPadding")
	sidebarPad.PaddingTop = UDim.new(0, 8)
	sidebarPad.PaddingLeft = UDim.new(0, 6)
	sidebarPad.PaddingRight = UDim.new(0, 6)
	sidebarPad.Parent = sidebarList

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
		if self._dragConnections then
			for _, c in ipairs(self._dragConnections) do c:Disconnect() end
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
				self._dragConnections = nil
				self:_saveWindowState()
			end
		end)
		self._dragConnections = { moveConn, endConn }
	end)

	-- Resize handle (bottom-right corner + right/bottom edges) -----------------
	if info.resizable ~= false then
		self:_buildResize()
	end

	-- Theme change reapplication ----------------------------------------------
	self._themeConn = Theme.onChanged:Connect(function(inst)
		if inst.def ~= self._lastThemeDef then
			self:_applyTheme()
		end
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

	-- Ctrl+K opens the global search palette (3.20)
	do
		local ctrlHeld = false
		self.resources:addConnection(UserInputService.InputBegan:Connect(function(input, processed)
			if processed or self.destroyed then
				return
			end
			if input.UserInputType ~= Enum.UserInputType.Keyboard then
				return
			end
			local n = input.KeyCode.Name
			if n == "LeftControl" or n == "RightControl" then
				ctrlHeld = true
			elseif ctrlHeld and n == "K" then
				self:openSearch()
			end
		end), "searchHotkeyDown")
		self.resources:addConnection(UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Keyboard then
				local n = input.KeyCode.Name
				if n == "LeftControl" or n == "RightControl" then
					ctrlHeld = false
				end
			end
		end), "searchHotkeyUp")
	end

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
		if self._resizeConnections then
			for _, c in ipairs(self._resizeConnections) do c:Disconnect() end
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
				self._resizeConnections = nil
				self:setStatus(string.format("%dx%d", math.floor(win.Size.X.Offset), math.floor(win.Size.Y.Offset)))
				self:_saveWindowState()
			end
		end)
		self._resizeConnections = { conn, endConn }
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
	-- Give the content more room on narrow tablet/phone windows.
	local function updateSidebarWidth()
		local width = self.frame.AbsoluteSize.X
		if width <= 0 then width = self.frame.Size.X.Offset end
		local sidebarWidth = if width < 520 then 120 else 150
		self.sidebar.Size = UDim2.new(0, sidebarWidth, 1, 0)
		self.contentHost.Position = UDim2.fromOffset(sidebarWidth, 0)
		self.contentHost.Size = UDim2.new(1, -sidebarWidth, 1, 0)
		self.versionLabel.Visible = width >= 520
	end
	updateSidebarWidth()
	self._sidebarLayoutConn = self.frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateSidebarWidth)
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
	self._lastThemeDef = self.ctx.theme.def
	-- Apply theme background definition (4.6) when present.
	local bg = self.ctx and self.ctx.theme and self.ctx.theme.background
	if self._themeBackgroundApplied then
		self:clearBackground()
		self._themeBackgroundApplied = false
	end
	if bg then
		self:setBackground({
			color = if bg.color then Color3.fromRGB(bg.color.r * 255, bg.color.g * 255, bg.color.b * 255) else nil,
			image = bg.image,
			transparency = bg.transparency,
			scope = bg.scope,
		})
		self._themeBackgroundApplied = true
	end
end

--// Background (4.6) ---------------------------------------------------------

--- Overrides the window background: solid color and/or image, optional
--- transparency, scope "window" (frame only) or "fullscreen" (dimming
--- backdrop behind the window). Pass {} / nil to clear back to theme tokens.
function Window.setBackground(self: WindowHandle, opts: any)
	if self.destroyed then
		return
	end
	opts = opts or {}
	-- fullscreen backdrop
	local backdrop = self._bgBackdrop
	if opts.scope == "fullscreen" then
		if not backdrop then
			backdrop = Instance.new("Frame")
			backdrop.Name = "bg-backdrop"
			backdrop.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
			backdrop.BackgroundTransparency = 0.55
			backdrop.BorderSizePixel = 0
			backdrop.Size = UDim2.fromScale(1, 1)
			backdrop.ZIndex = 0
			backdrop.Parent = self.root or self.frame.Parent
			self._bgBackdrop = backdrop
		end
		if opts.color then
			backdrop.BackgroundColor3 = opts.color
		end
		if opts.transparency then
			backdrop.BackgroundTransparency = opts.transparency
		end
		backdrop.Visible = true
	elseif backdrop then
		backdrop.Visible = false
	end

	-- window frame treatment
	local target = self.frame
	if opts.color and opts.scope ~= "fullscreen" then
		Style.unregister(self.ctx, target)
		target.BackgroundColor3 = opts.color
		target.BackgroundTransparency = math.clamp(opts.transparency or 0, 0, 1)
		self._bgOverride = true
	end
	if opts.image then
		-- apply image via an ImageLabel layer under content if provided
		local img = self._bgImage
		if not img then
			img = Instance.new("ImageLabel")
			img.Name = "bg-image"
			img.BackgroundTransparency = 1
			img.BorderSizePixel = 0
			img.ScaleType = Enum.ScaleType.Crop
			img.Size = UDim2.fromScale(1, 1)
			img.ZIndex = 0
			img.Parent = target
			self._bgImage = img
		end
		img.Parent = if opts.scope == "fullscreen" then backdrop else target
		img.Image = tostring(opts.image)
		img.ImageTransparency = opts.transparency or 0
		img.Visible = true
	elseif self._bgImage then
		self._bgImage.Visible = false
	end
	if opts.color == nil and opts.image == nil and opts.scope ~= "fullscreen" then
		-- clear window overrides → token-registered color returns on next
		-- Style.refreshAll (theme switch); force refresh now:
		self._bgOverride = false
		target.BackgroundTransparency = 0
		if self._bgImage then
			self._bgImage.Visible = false
		end
		Style.register(self.ctx, target, { BackgroundColor3 = "bg.window" })
	end
end

function Window.clearBackground(self: WindowHandle)
	self:setBackground({})
	if self._bgBackdrop then
		self._bgBackdrop.Visible = false
	end
end

--// Tabs ---------------------------------------------------------------------

function Window.addTab(self: WindowHandle, info: any): any
	local tab = Tab.new(self.ctx, self, info)
	table.insert(self.tabs, tab)
	tab:setLayoutMode(self._wide == true)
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
		Animation.to(win, { Size = target }, { duration = 0.18, style = Enum.EasingStyle.Quint, direction = Enum.EasingDirection.Out })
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
		Animation.to(self.frame, { Size = target }, { duration = 0.2, style = Enum.EasingStyle.Quint, direction = Enum.EasingDirection.Out })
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
			anchor = win.AnchorPoint,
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
			win.AnchorPoint = self._preFs.anchor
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
		local name = if self.fullscreen then "restore" else "maximize"
		self._maxIcon = Icons.render(name, 14, Color3.fromRGB(200, 205, 214))
		self._maxIcon.AnchorPoint = Vector2.new(0.5, 0.5)
		self._maxIcon.Position = UDim2.fromScale(0.5, 0.5)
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
	for _, connections in ipairs({ self._dragConnections or {}, self._resizeConnections or {} }) do
		for _, connection in ipairs(connections) do connection:Disconnect() end
	end
	self._dragConnections = nil
	self._resizeConnections = nil

	for _, tab in ipairs(self.tabs) do
		tab:destroy()
	end
	self.tabs = {}

	local teardowns = {
		self._themeConn,
		self._inputConn,
		self._layoutConn,
		self._sidebarLayoutConn,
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

--// Global search palette (3.20) --------------------------------------------

local function collectSearchEntries(self: WindowHandle): { any }
	local entries = {}
	local function addGroups(tab: any, groups: any)
		for _, g in ipairs(groups or {}) do
			local gTitle = if g.titleLabel then g.titleLabel.Text else tostring(g.id)
			table.insert(entries, { kind = "group", tab = tab, group = g, title = gTitle })
			for _, el in ipairs(g.elements or {}) do
				local t = if el.label and el.label.Text then el.label.Text else tostring(el.id)
				if t ~= "" then
					table.insert(entries, { kind = "element", tab = tab, group = g, element = el, title = t })
				end
			end
		end
	end
	for _, tab in ipairs(self.tabs) do
		local tTitle = if tab.label then tab.label.Text else tostring(tab.id)
		table.insert(entries, { kind = "tab", tab = tab, title = tTitle })
		addGroups(tab, tab.groups)
		for _, st in ipairs(tab.subtabs or {}) do
			addGroups(tab, st.groups)
		end
	end
	return entries
end

function Window.closeSearch(self: WindowHandle)
	if not self._searchOpen then
		return
	end
	self._searchOpen = false
	local d = self._search
	self._search = nil
	if d then
		if d.outsideConn then
			d.outsideConn:Disconnect()
		end
		if d.keyConn then
			d.keyConn:Disconnect()
		end
		if d.gui then
			for _, child in ipairs(d.gui:GetDescendants()) do
				Style.unregister(self.ctx, child)
			end
			Style.unregister(self.ctx, d.gui)
			d.gui:Destroy()
		end
	end
	local set = (self.ctx :: any)._openPopups
	if set and self._searchCloseFn then
		set[self._searchCloseFn] = nil
		self._searchCloseFn = nil
	end
end

--- Command-palette style search across tabs, groups and elements.
function Window.openSearch(self: WindowHandle)
	if self.destroyed or self._searchOpen then
		return
	end
	local overlay = self.overlay
	if not overlay then
		return
	end
	self._searchOpen = true

	local ctx = self.ctx
	local gui = Instance.new("Frame")
	gui.Name = "azprism-search"
	gui.BackgroundColor3 = Color3.fromRGB(10, 11, 13)
	gui.BackgroundTransparency = 0.5
	gui.BorderSizePixel = 0
	gui.Size = UDim2.fromScale(1, 1)
	gui.ZIndex = 76

	local panel = Instance.new("Frame")
	panel.Name = "panel"
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Position = UDim2.fromScale(0.5, 0.12)
	panel.BackgroundColor3 = Color3.fromRGB(23, 26, 31)
	panel.BorderSizePixel = 0
	panel.Size = UDim2.fromOffset(480, 60)
	panel.ZIndex = 77
	Style.register(ctx, panel, { BackgroundColor3 = "bg.surface" })
	local pCorner = Instance.new("UICorner")
	pCorner.CornerRadius = UDim.new(0, 10)
	pCorner.Parent = panel
	local pStroke = Instance.new("UIStroke")
	pStroke.Thickness = 1
	pStroke.Color = Color3.fromRGB(54, 60, 70)
	Style.register(ctx, pStroke, { Color = "outline.strong" })
	pStroke.Parent = panel

	local box = Instance.new("TextBox")
	box.Name = "query"
	box.BackgroundColor3 = Color3.fromRGB(21, 24, 29)
	box.BorderSizePixel = 0
	box.Text = ""
	box.PlaceholderText = "Suchen… (Tabs, Gruppen, Elemente)"
	box.Font = Enum.Font.GothamMedium
	box.TextSize = 14
	box.TextColor3 = Color3.fromRGB(233, 236, 241)
	box.PlaceholderColor3 = Color3.fromRGB(118, 126, 138)
	box.ClearTextOnFocus = false
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.Size = UDim2.new(1, -24, 0, 34)
	box.Position = UDim2.fromOffset(12, 12)
	box.ZIndex = 78
	Style.register(ctx, box, {
		BackgroundColor3 = "bg.input",
		TextColor3 = "text.primary",
		PlaceholderColor3 = "text.muted",
	})
	local bCorner = Instance.new("UICorner")
	bCorner.CornerRadius = UDim.new(0, 6)
	bCorner.Parent = box
	box.Parent = panel

	local results = Instance.new("Frame")
	results.Name = "results"
	results.BackgroundTransparency = 1
	results.Position = UDim2.fromOffset(6, 52)
	results.Size = UDim2.new(1, -12, 0, 0)
	results.ZIndex = 78
	results.ClipsDescendants = true
	results.Parent = panel

	local entries: { any } = {}
	local selected = 1
	local ROW_H = 30

	local function activate(entry: any)
		self:closeSearch()
		if not entry then
			return
		end
		if entry.tab and not entry.tab.destroyed then
			self:selectTab(entry.tab, true)
		end
		if entry.group and entry.group.setCollapsed then
			entry.group:setCollapsed(false)
		end
		if entry.element and entry.element.setDisabled then
			-- flash focus: briefly mark row background
			local row = entry.element.row
			if row then
				row.BackgroundColor3 = Color3.fromRGB(124, 147, 255)
				row.BackgroundTransparency = 0.75
				task.delay(0.6, function()
					if row.Parent then
						row.BackgroundTransparency = 1
					end
				end)
			end
		end
	end

	local function render()
		for _, child in ipairs(results:GetChildren()) do
			if child.Name == "result" then
				child:Destroy()
			end
		end
		local q = box.Text:lower():gsub("^%s+", ""):gsub("%s+$", "")
		entries = {}
		local all = collectSearchEntries(self)
		if q == "" then
			for _, e in ipairs(all) do
				if e.kind == "tab" then
					table.insert(entries, e)
				end
				if #entries >= 10 then
					break
				end
			end
		else
			for _, e in ipairs(all) do
				if e.title:lower():find(q, 1, true) then
					table.insert(entries, e)
				end
				if #entries >= 10 then
					break
				end
			end
		end
		if selected > #entries then
			selected = math.max(1, #entries)
		end
		local kindLabel = { tab = "Tab", group = "Gruppe", element = "Element" }
		for i, e in ipairs(entries) do
			local r = Instance.new("TextButton")
			r.Name = "result"
			r.AutoButtonColor = false
			r.BackgroundColor3 = if i == selected then Color3.fromRGB(32, 36, 43) else Color3.new(0, 0, 0)
			r.BackgroundTransparency = if i == selected then 0 else 1
			r.BorderSizePixel = 0
			r.Text = ""
			r.Selectable = true
			r.Size = UDim2.new(1, -4, 0, ROW_H)
			r.Position = UDim2.fromOffset(2, (i - 1) * (ROW_H + 2))
			r.ZIndex = 79
			local rc = Instance.new("UICorner")
			rc.CornerRadius = UDim.new(0, 6)
			rc.Parent = r

			local kindTag = Instance.new("TextLabel")
			kindTag.BackgroundTransparency = 1
			kindTag.BorderSizePixel = 0
			kindTag.Font = Enum.Font.GothamMedium
			kindTag.TextSize = 11
			kindTag.TextColor3 = Color3.fromRGB(124, 147, 255)
			kindTag.TextXAlignment = Enum.TextXAlignment.Left
			kindTag.Text = kindLabel[e.kind] or ""
			kindTag.Position = UDim2.fromOffset(10, 0)
			kindTag.Size = UDim2.fromOffset(64, ROW_H)
			kindTag.ZIndex = 80
			kindTag.Parent = r

			local lbl = Instance.new("TextLabel")
			lbl.BackgroundTransparency = 1
			lbl.BorderSizePixel = 0
			lbl.Font = Enum.Font.GothamMedium
			lbl.TextSize = 13
			lbl.TextColor3 = Color3.fromRGB(233, 236, 241)
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.Text = e.title
			lbl.Position = UDim2.fromOffset(78, 0)
			lbl.Size = UDim2.new(1, -86, 1, 0)
			lbl.ZIndex = 80
			lbl.Parent = r

			r.MouseButton1Click:Connect(function()
				activate(e)
			end)
			r.MouseEnter:Connect(function()
				selected = i
				render()
			end)
			r.Parent = results
		end
		local h = if #entries == 0 then 30 else #entries * (ROW_H + 2) + 4
		results.Size = UDim2.new(1, -12, 0, h)
		panel.Size = UDim2.fromOffset(480, 58 + h + 10)
	end

	box:GetPropertyChangedSignal("Text"):Connect(function()
		selected = 1
		render()
	end)

	-- keyboard navigation
	local function move(delta: number)
		if #entries == 0 then
			return
		end
		selected = math.clamp(selected + delta, 1, #entries)
		render()
	end

	local keyConn
	keyConn = UserInputService.InputBegan:Connect(function(input, processed)
		if not self._searchOpen then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		local code = input.KeyCode
		if code == Enum.KeyCode.Escape then
			if not processed then
				self:closeSearch()
			end
		elseif code == Enum.KeyCode.Down then
			move(1)
		elseif code == Enum.KeyCode.Up then
			move(-1)
		elseif code == Enum.KeyCode.Return or code == Enum.KeyCode.KeypadEnter then
			activate(entries[selected])
		end
	end)

	local outsideConn
	outsideConn = UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not self._searchOpen then
			return
		end
		local t = input.UserInputType
		if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then
			return
		end
		local target = input.Target
		local inside = false
		if typeof(target) == "Instance" then
			inside = target:IsDescendantOf(gui)
		end
		if not inside then
			self:closeSearch()
		end
	end)

	panel.Parent = gui
	gui.Parent = overlay
	self._search = { gui = gui, outsideConn = outsideConn, keyConn = keyConn }

	render()
	box:CaptureFocus()

	local set = (self.ctx :: any)._openPopups
	if set then
		-- closure so Window._closePopups (pcall without self) can invoke it
		local closeFn = function()
			self:closeSearch()
		end
		self._searchCloseFn = closeFn
		set[closeFn] = true
	end
end

return Window
