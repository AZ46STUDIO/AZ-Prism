--!strict
-- AZ-Prism · UI/SubTab
-- Nested tab inside a Tab (tab-in-area navigation). Own button + content
-- columns; switching is handled by Tab.showSubTab.

local Style = require(script.Parent.Style)
local Icons = require(script.Parent.Parent.Core.Icons)
local Animation = require(script.Parent.Parent.Core.Animation)
local Group = require(script.Parent.Group)

export type SubTabHandle = {
	id: string,
	type: string,
	container: CanvasGroup,
	button: TextButton,
	leftColumn: Frame,
	rightColumn: Frame,
	groups: { any },
	ctx: Style.Ctx,
	tab: any,
	destroyed: boolean,
	active: boolean,

	setLabel: (self: SubTabHandle, label: string) -> (),
	setIcon: (self: SubTabHandle, icon: string?) -> (),
	addGroup: (self: SubTabHandle, info: any) -> any,
	show: (self: SubTabHandle, instant: boolean?) -> (),
	hide: (self: SubTabHandle, instant: boolean?) -> (),
	getElement: (self: SubTabHandle, id: string) -> any?,
	destroy: (self: SubTabHandle) -> (),
}

local SubTab = {}
SubTab.__index = SubTab

function SubTab.new(ctx: Style.Ctx, tab: any, info: any): SubTabHandle
	local self = setmetatable({}, SubTab)
	self.type = "SubTab"
	self.id = info.id
	self.ctx = ctx
	self.tab = tab
	self.groups = {}
	self.destroyed = false
	self.active = false

	-- Ensure the tab has a subtab strip ---------------------------------------
	local strip = tab._subtabStrip
	if not strip then
		strip = Instance.new("ScrollingFrame")
		strip.Name = "subtab-strip"
		strip.BackgroundTransparency = 1
		strip.BorderSizePixel = 0
		strip.CanvasSize = UDim2.new(0, 0, 0, 0)
		strip.AutomaticCanvasSize = Enum.AutomaticSize.X
		strip.ScrollBarThickness = 3
		strip.ScrollingDirection = Enum.ScrollingDirection.X
		strip.Position = UDim2.fromOffset(0, 0)
		strip.Size = UDim2.new(1, 0, 0, 34)
		strip.Parent = tab.container
		local layout = Instance.new("UIListLayout")
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Padding = UDim.new(0, 6)
		layout.Parent = strip
		tab._subtabStrip = strip
		-- push group columns below the strip
		tab.columnsHolder.Position = UDim2.fromOffset(0, 42)
		tab.columnsHolder.Size = UDim2.new(1, 0, 1, -42)
		tab.columnsHolder.Visible = false -- groups live in subtabs now
	end

	-- Subtab button in strip
	local btn = Instance.new("TextButton")
	btn.Name = "subtab:" .. info.id
	btn.AutoButtonColor = false
	btn.BackgroundColor3 = Color3.fromRGB(32, 36, 43)
	btn.BorderSizePixel = 0
	btn.Text = ""
	btn.Selectable = true
	btn.Size = UDim2.fromOffset(0, 34)
	btn.AutomaticSize = Enum.AutomaticSize.X
	btn.LayoutOrder = info.order or (#tab.subtabs + 1)
	Style.register(ctx, btn, { BackgroundColor3 = "bg.elevated" })
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = btn
	btn.Parent = strip
	self.button = btn

	local iconHolder: Frame? = nil
	if info.icon then
		local icon = Icons.render(info.icon, 13, Color3.fromRGB(166, 173, 184))
		icon.Name = "icon"
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.new(0, 9, 0.5, 0)
		icon.Parent = btn
		iconHolder = icon
	end

	local labelX = if iconHolder then 28 else 12
	local label = Style.label(ctx, {
		name = "label",
		text = info.label,
		size = UDim2.new(0, 0, 1, 0),
		position = UDim2.fromOffset(labelX, 0),
		color = "text.secondary",
		font = "font.label",
		textSize = "size.textDescription",
		align = Enum.TextXAlignment.Left,
		parent = btn,
	})
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Size = UDim2.new(0, 0, 1, 0)
	local pad = Instance.new("UIPadding")
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = btn
	self.label = label
	self.iconHolder = iconHolder

	btn.MouseButton1Click:Connect(function()
		tab:showSubTab(self)
	end)

	-- Content ------------------------------------------------------------------
	local container = Instance.new("CanvasGroup")
	container.Name = "subtab-content:" .. info.id
	container.BackgroundTransparency = 1
	container.BorderSizePixel = 0
	container.AnchorPoint = Vector2.new(0, 0)
	container.Position = UDim2.fromOffset(0, 42)
	container.Size = UDim2.new(1, 0, 1, -42)
	container.Visible = false
	container.GroupTransparency = 1
	container.Parent = tab.container
	self.container = container

	local columnsHolder = Instance.new("Frame")
	columnsHolder.Name = "columns"
	columnsHolder.BackgroundTransparency = 1
	columnsHolder.BorderSizePixel = 0
	columnsHolder.Size = UDim2.fromScale(1, 1)
	columnsHolder.Parent = container

	local columnsLayout = Instance.new("UIListLayout")
	columnsLayout.FillDirection = Enum.FillDirection.Horizontal
	columnsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	columnsLayout.Padding = UDim.new(0, 14)
	columnsLayout.Parent = columnsHolder
	self.columnsLayout = columnsLayout

	local function makeColumn(name: string, order: number): Frame
		local col = Instance.new("ScrollingFrame")
		col.Name = name
		col.BackgroundTransparency = 1
		col.BorderSizePixel = 0
		col.ScrollBarThickness = 4
		col.ScrollBarImageColor3 = Color3.fromRGB(54, 60, 70)
		col.CanvasSize = UDim2.new(0, 0, 0, 0)
		col.AutomaticCanvasSize = Enum.AutomaticSize.Y
		col.Size = UDim2.new(0.5, -7, 1, 0)
		col.LayoutOrder = order
		col.Parent = columnsHolder
		Style.register(ctx, col, { ScrollBarImageColor3 = "outline.strong" })
		local p = Instance.new("UIPadding")
		p.PaddingBottom = UDim.new(0, 8)
		p.Parent = col
		local l = Instance.new("UIListLayout")
		l.FillDirection = Enum.FillDirection.Vertical
		l.SortOrder = Enum.SortOrder.LayoutOrder
		l.Padding = UDim.new(0, 12)
		l.Parent = col
		return col
	end

	self.leftColumn = makeColumn("left", 1)
	self.rightColumn = makeColumn("right", 2)

	Style.track(ctx, container)
	return self :: SubTabHandle
end

function SubTab.setLabel(self: SubTabHandle, label: string)
	self.label.Text = label
end

function SubTab.setIcon(self: SubTabHandle, icon: string?)
	-- simplest: re-render like Tab does
	if self.iconHolder then
		self.iconHolder:Destroy()
		self.iconHolder = nil
	end
	if icon then
		local h = Icons.render(icon, 13, Color3.fromRGB(166, 173, 184))
		h.Name = "icon"
		h.AnchorPoint = Vector2.new(0, 0.5)
		h.Position = UDim2.new(0, 9, 0.5, 0)
		h.Parent = self.button
		self.iconHolder = h
		self.label.Position = UDim2.fromOffset(28, 0)
	end
end

function SubTab.addGroup(self: SubTabHandle, info: any): any
	local column = if self._twoColumns and info.side == "right" then self.rightColumn else self.leftColumn
	local group = Group.new(self.ctx, column, info)
	group._tab = self.tab
	group._subtab = self
	group._requestedSide = info.side
	group.frame.LayoutOrder = info.order or (#self.groups + 1)
	table.insert(self.groups, group)
	return group
end

function SubTab.show(self: SubTabHandle, instant: boolean?)
	self.active = true
	self.container.Visible = true
	-- button active style
	self.button.BackgroundColor3 = Color3.fromRGB(124, 147, 255)
	self.label.TextColor3 = Color3.fromRGB(14, 17, 22)
	if instant or not Animation.isMotionEnabled() then
		self.container.GroupTransparency = 0
		return
	end
	self.container.GroupTransparency = 1
	Animation.to(self.container, { GroupTransparency = 0 }, { duration = 0.15, style = Enum.EasingStyle.Quad })
end

function SubTab.hide(self: SubTabHandle, instant: boolean?)
	self.active = false
	self.button.BackgroundColor3 = Color3.fromRGB(32, 36, 43)
	self.label.TextColor3 = Color3.fromRGB(166, 173, 184)
	if instant or not Animation.isMotionEnabled() then
		self.container.Visible = false
		self.container.GroupTransparency = 1
		return
	end
	local tween = Animation.to(self.container, { GroupTransparency = 1 }, { duration = 0.1, style = Enum.EasingStyle.Quad })
	if tween then
		tween.Completed:Connect(function()
			if not self.active then
				self.container.Visible = false
			end
		end)
	else
		self.container.Visible = false
	end
end

function SubTab.setLayoutMode(self: SubTabHandle, twoColumns: boolean)
	self._twoColumns = twoColumns
	self.columnsLayout.FillDirection = Enum.FillDirection.Horizontal
	self.leftColumn.Size = if twoColumns then UDim2.new(0.5, -7, 1, 0) else UDim2.fromScale(1, 1)
	self.rightColumn.Size = UDim2.new(0.5, -7, 1, 0)
	self.rightColumn.Visible = twoColumns
	for _, group in ipairs(self.groups) do
		group.frame.Parent = if twoColumns and group._requestedSide == "right" then self.rightColumn else self.leftColumn
	end
end

function SubTab.getElement(self: SubTabHandle, id: string): any?
	for _, g in ipairs(self.groups) do
		local el = g:getElement(id)
		if el then
			return el
		end
	end
	return nil
end

function SubTab.destroy(self: SubTabHandle)
	if self.destroyed then
		return
	end
	self.destroyed = true
	for _, g in ipairs(self.groups) do
		g:destroy()
	end
	self.groups = {}
	if self.button then
		self.button:Destroy()
	end
	if self.container then
		self.container:Destroy()
	end
end

return SubTab
