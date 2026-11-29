--!strict
-- AZ-Prism · UI/Tab
-- A tab holds a sidebar button, an optional sub-tab strip and group columns.
-- Responsive: two columns on wide layouts, stacked on narrow ones.

local Style = require(script.Parent.Style)
local Icons = require(script.Parent.Parent.Core.Icons)
local Animation = require(script.Parent.Parent.Core.Animation)
local Group = require(script.Parent.Group)

export type TabInfo = {
	id: string,
	label: string,
	icon: string?,
	description: string?,
	order: number?,
}

export type TabHandle = {
	id: string,
	type: string,
	container: Frame, -- CanvasGroup covering the content area
	button: TextButton,
	columnsHolder: Frame,
	columnsLayout: UIListLayout,
	leftColumn: Frame,
	rightColumn: Frame,
	subtabStrip: Frame?,
	subtabs: { any },
	activeSubTab: any?,
	groups: { any },
	ctx: Style.Ctx,
	window: any,
	destroyed: boolean,

	setLabel: (self: TabHandle, label: string) -> (),
	setIcon: (self: TabHandle, icon: string?) -> (),
	setVisible: (self: TabHandle, visible: boolean) -> (),
	addSubTab: (self: TabHandle, info: any) -> any,
	addGroup: (self: TabHandle, info: any) -> any,
	show: (self: TabHandle, instant: boolean?) -> (),
	hide: (self: TabHandle, instant: boolean?) -> (),
	getElement: (self: TabHandle, id: string) -> any?,
	destroy: (self: TabHandle) -> (),
}

local Tab = {}
Tab.__index = Tab

function Tab.new(ctx: Style.Ctx, window: any, info: TabInfo): TabHandle
	local self = setmetatable({}, Tab)
	self.type = "Tab"
	self.id = info.id
	self.ctx = ctx
	self.window = window
	self.groups = {}
	self.subtabs = {}
	self.activeSubTab = nil
	self.destroyed = false
	self._order = info.order or 0

	-- Sidebar button ---------------------------------------------------------
	local btn = Instance.new("TextButton")
	btn.Name = "tab:" .. info.id
	btn.AutoButtonColor = false
	btn.BackgroundTransparency = 1
	btn.BorderSizePixel = 0
	btn.Text = ""
	btn.Selectable = true
	btn.Size = UDim2.new(1, 0, 0, 42)
	btn.LayoutOrder = info.order or 0
	btn.Parent = window.sidebarList
	self.button = btn

	local activeBar = Instance.new("Frame")
	activeBar.Name = "active"
	activeBar.AnchorPoint = Vector2.new(0, 0.5)
	activeBar.Position = UDim2.new(0, 0, 0.5, 0)
	activeBar.Size = UDim2.fromOffset(3, 16)
	activeBar.BackgroundColor3 = Color3.fromRGB(124, 147, 255)
	activeBar.BorderSizePixel = 0
	activeBar.Visible = false
	local barCorner = Instance.new("UICorner")
	barCorner.CornerRadius = UDim.new(1, 0)
	barCorner.Parent = activeBar
	Style.register(ctx, activeBar, { BackgroundColor3 = "accent.default" })
	activeBar.ZIndex = 3
	activeBar.Parent = btn
	self.activeBar = activeBar

	local iconHolder: Frame? = nil
	if info.icon then
		local icon = Icons.render(info.icon, 15, Color3.fromRGB(166, 173, 184))
		icon.Name = "icon"
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.new(0, 12, 0.5, 0)
		icon.ZIndex = 2
		icon.Parent = btn
		iconHolder = icon
	end

	local labelOffset = if iconHolder then 36 else 14
	local label = Style.label(ctx, {
		name = "label",
		text = info.label,
		size = UDim2.new(1, -labelOffset - 8, 1, 0),
		position = UDim2.fromOffset(labelOffset, 0),
		color = "text.secondary",
		font = "font.label",
		textSize = "size.textLabel",
		align = Enum.TextXAlignment.Left,
		parent = btn,
	})
	label.ZIndex = 2
	self.label = label
	self.iconHolder = iconHolder

	-- active / hover visuals -------------------------------------------------
	local function setActive(active: boolean)
		activeBar.Visible = active
		label.TextColor3 = if active
			then Color3.fromRGB(233, 236, 241)
			else Color3.fromRGB(166, 173, 184)
		if active and iconHolder then
			-- brighten icon glyphs
			for _, d in ipairs(iconHolder:GetDescendants()) do
				if d:IsA("TextLabel") then
					d.TextColor3 = Color3.fromRGB(233, 236, 241)
				elseif d:IsA("Frame") then
					d.BackgroundColor3 = Color3.fromRGB(233, 236, 241)
				end
			end
		elseif iconHolder then
			for _, d in ipairs(iconHolder:GetDescendants()) do
				if d:IsA("TextLabel") then
					d.TextColor3 = Color3.fromRGB(166, 173, 184)
				elseif d:IsA("Frame") then
					d.BackgroundColor3 = Color3.fromRGB(166, 173, 184)
				end
			end
		end
	end
	self._setActive = setActive

	btn.MouseEnter:Connect(function()
		if not self.isActive then
			label.TextTransparency = 0
		end
	end)
	btn.MouseButton1Click:Connect(function()
		window:selectTab(self)
	end)

	-- Content container (CanvasGroup for fade transitions) --------------------
	local container = Instance.new("CanvasGroup")
	container.Name = "tab-content:" .. info.id
	container.BackgroundTransparency = 1
	container.BorderSizePixel = 0
	container.Size = UDim2.fromScale(1, 1)
	container.Visible = false
	container.GroupTransparency = 1
	container.Parent = window.contentHost
	self.container = container

	-- Sub-tab strip (created on demand) --------------------------------------
	-- Group columns -----------------------------------------------------------
	local columnsHolder = Instance.new("Frame")
	columnsHolder.Name = "columns"
	columnsHolder.BackgroundTransparency = 1
	columnsHolder.BorderSizePixel = 0
	columnsHolder.Position = UDim2.fromOffset(0, 0)
	columnsHolder.Size = UDim2.new(1, 0, 1, 0)
	columnsHolder.Parent = container
	self.columnsHolder = columnsHolder

	local columnsLayout = Instance.new("UIListLayout")
	columnsLayout.FillDirection = Enum.FillDirection.Horizontal
	columnsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	columnsLayout.Padding = UDim.new(0, 14)
	columnsLayout.Parent = columnsHolder
	self.columnsLayout = columnsLayout

	local leftColumn = Instance.new("ScrollingFrame")
	leftColumn.Name = "left"
	leftColumn.BackgroundTransparency = 1
	leftColumn.BorderSizePixel = 0
	leftColumn.ScrollBarThickness = 4
	leftColumn.ScrollBarImageColor3 = Color3.fromRGB(54, 60, 70)
	leftColumn.CanvasSize = UDim2.new(0, 0, 0, 0)
	leftColumn.AutomaticCanvasSize = Enum.AutomaticSize.Y
	leftColumn.Size = UDim2.new(0.5, -7, 1, 0)
	leftColumn.Parent = columnsHolder
	Style.register(ctx, leftColumn, { ScrollBarImageColor3 = "outline.strong" })
	self.leftColumn = leftColumn

	local rightColumn = Instance.new("ScrollingFrame")
	rightColumn.Name = "right"
	rightColumn.BackgroundTransparency = 1
	rightColumn.BorderSizePixel = 0
	rightColumn.ScrollBarThickness = 4
	rightColumn.ScrollBarImageColor3 = Color3.fromRGB(54, 60, 70)
	rightColumn.CanvasSize = UDim2.new(0, 0, 0, 0)
	rightColumn.AutomaticCanvasSize = Enum.AutomaticSize.Y
	rightColumn.Size = UDim2.new(0.5, -7, 1, 0)
	rightColumn.Parent = columnsHolder
	Style.register(ctx, rightColumn, { ScrollBarImageColor3 = "outline.strong" })
	self.rightColumn = rightColumn

	local leftPad = Instance.new("UIPadding")
	leftPad.PaddingBottom = UDim.new(0, 8)
	leftPad.Parent = leftColumn
	local rightPad = Instance.new("UIPadding")
	rightPad.PaddingBottom = UDim.new(0, 8)
	rightPad.Parent = rightColumn

	local leftLayout = Instance.new("UIListLayout")
	leftLayout.FillDirection = Enum.FillDirection.Vertical
	leftLayout.SortOrder = Enum.SortOrder.LayoutOrder
	leftLayout.Padding = UDim.new(0, 12)
	leftLayout.Parent = leftColumn
	local rightLayout = Instance.new("UIListLayout")
	rightLayout.FillDirection = Enum.FillDirection.Vertical
	rightLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rightLayout.Padding = UDim.new(0, 12)
	rightLayout.Parent = rightColumn

	-- Content top padding under (possible) subtab strip
	local contentPad = Instance.new("UIPadding")
	contentPad.PaddingTop = UDim.new(0, 0)
	contentPad.Parent = columnsHolder
	self._contentPad = contentPad

	Style.track(ctx, container)
	return self :: TabHandle
end

--// Sub-tabs -----------------------------------------------------------------

function Tab.addSubTab(self: TabHandle, info: any): any
	local SubTab = require(script.Parent.SubTab)
	local st = SubTab.new(self.ctx, self, info)
	table.insert(self.subtabs, st)
	st:setLayoutMode(self.window._wide == true)
	-- first subtab becomes active automatically
	if not self.activeSubTab then
		self:showSubTab(st, true)
	end
	return st
end

function Tab.showSubTab(self: TabHandle, subtab: any, instant: boolean?)
	if self.activeSubTab == subtab then
		return
	end
	local previous = self.activeSubTab
	self.activeSubTab = subtab
	if previous then
		previous:hide(instant)
	end
	subtab:show(instant)
end

--// Groups -------------------------------------------------------------------

function Tab.addGroup(self: TabHandle, info: any): any
	-- Route to the active sub-tab when the tab uses sub-tabs.
	if self.activeSubTab then
		return self.activeSubTab:addGroup(info)
	end
	local column = if self._twoColumns and info.side == "right" then self.rightColumn else self.leftColumn
	local group = Group.new(self.ctx, column, info)
	group._tab = self
	group._requestedSide = info.side
	group.frame.LayoutOrder = info.order or (#self.groups + 1)
	table.insert(self.groups, group)
	return group
end

--// Visibility ---------------------------------------------------------------

function Tab.setLabel(self: TabHandle, label: string)
	self.label.Text = label
end

function Tab.setIcon(self: TabHandle, icon: string?)
	if self.iconHolder then
		self.iconHolder:Destroy()
		self.iconHolder = nil
	end
	if icon then
		local h = Icons.render(icon, 15, Color3.fromRGB(118, 126, 138))
		h.Name = "icon"
		h.AnchorPoint = Vector2.new(0, 0.5)
		h.Position = UDim2.new(0, 12, 0.5, 0)
		h.ZIndex = 2
		h.Parent = self.button
		self.iconHolder = h
		self.label.Position = UDim2.fromOffset(36, 0)
		self.label.Size = UDim2.new(1, -44, 1, 0)
	else
		self.label.Position = UDim2.fromOffset(14, 0)
		self.label.Size = UDim2.new(1, -22, 1, 0)
	end
end

function Tab.setVisible(self: TabHandle, visible: boolean)
	self.button.Visible = visible
end

function Tab.show(self: TabHandle, instant: boolean?)
	self.isActive = true
	self.container.Visible = true
	self._setActive(true)
	if instant or not Animation.isMotionEnabled() then
		self.container.GroupTransparency = 0
		return
	end
	self.container.GroupTransparency = 1
	Animation.to(self.container, { GroupTransparency = 0 }, { duration = 0.16, style = Enum.EasingStyle.Quad })
end

function Tab.hide(self: TabHandle, instant: boolean?)
	self.isActive = false
	self._setActive(false)
	if instant or not Animation.isMotionEnabled() then
		self.container.Visible = false
		self.container.GroupTransparency = 1
		return
	end
	local tween = Animation.to(self.container, { GroupTransparency = 1 }, { duration = 0.12, style = Enum.EasingStyle.Quad })
	if tween then
		tween.Completed:Connect(function()
			if not self.isActive then
				self.container.Visible = false
			end
		end)
	else
		self.container.Visible = false
	end
end

-- Responsive layout: called by the window when content width changes.
function Tab.setLayoutMode(self: TabHandle, twoColumns: boolean)
	self._twoColumns = twoColumns
	self.columnsLayout.FillDirection = Enum.FillDirection.Horizontal
	self.leftColumn.Size = if twoColumns then UDim2.new(0.5, -7, 1, 0) else UDim2.fromScale(1, 1)
	self.rightColumn.Size = UDim2.new(0.5, -7, 1, 0)
	self.rightColumn.Visible = twoColumns
	-- On narrow screens all cards share one full-height scrolling surface.
	for _, group in ipairs(self.groups) do
		group.frame.Parent = if twoColumns and group._requestedSide == "right" then self.rightColumn else self.leftColumn
	end
end

function Tab.getElement(self: TabHandle, id: string): any?
	for _, g in ipairs(self.groups) do
		local el = g:getElement(id)
		if el then
			return el
		end
	end
	for _, st in ipairs(self.subtabs) do
		local el = st:getElement(id)
		if el then
			return el
		end
	end
	return nil
end

function Tab.destroy(self: TabHandle)
	if self.destroyed then
		return
	end
	self.destroyed = true
	for _, g in ipairs(self.groups) do
		g:destroy()
	end
	for _, st in ipairs(self.subtabs) do
		st:destroy()
	end
	self.groups = {}
	self.subtabs = {}
	self.button:Destroy()
	self.container:Destroy()
end

--// Pinning (3.20) ----------------------------------------------------------

--- Pins the tab to the top of the sidebar (negative LayoutOrder).
function Tab.setPinned(self: TabHandle, pinned: boolean)
	self.pinned = pinned == true
	self.button.LayoutOrder = if self.pinned then self._order - 1000 else self._order
	if self.pinned and not self._pinMark then
		local dot = Instance.new("Frame")
		dot.Name = "pin-dot"
		dot.AnchorPoint = Vector2.new(1, 0.5)
		dot.Position = UDim2.new(1, -6, 0.5, 0)
		dot.Size = UDim2.fromOffset(6, 6)
		dot.BackgroundColor3 = Color3.fromRGB(124, 147, 255)
		dot.BorderSizePixel = 0
		dot.ZIndex = 3
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = dot
		dot.Parent = self.button
		self._pinMark = dot
	elseif not self.pinned and self._pinMark then
		self._pinMark:Destroy()
		self._pinMark = nil
	end
end

function Tab.isPinned(self: TabHandle): boolean
	return self.pinned == true
end

return Tab
