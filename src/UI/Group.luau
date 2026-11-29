--!strict
-- AZ-Prism · UI/Group
-- Collapsible group (accordion section) inside a tab/subtab column.
-- Holds rows/elements; height animates when collapsing/expanding.

local Style = require(script.Parent.Style)
local Icons = require(script.Parent.Parent.Core.Icons)

local Elements = require(script.Parent.Elements)

export type GroupInfo = {
	id: string,
	title: string,
	description: string?,
	collapsed: boolean?,
	order: number?,
	disableCollapsing: boolean?,
}

export type GroupHandle = {
	id: string,
	type: string,
	frame: Frame,
	content: Frame,
	layout: UIListLayout,
	ctx: Style.Ctx,
	elements: { any },
	collapsed: boolean,
	_destroyed: boolean,
	_order: number,

	setTitle: (self: GroupHandle, title: string) -> (),
	setDescription: (self: GroupHandle, text: string?) -> (),
	setCollapsed: (self: GroupHandle, collapsed: boolean) -> (),
	toggleCollapsed: (self: GroupHandle) -> (),
	setVisible: (self: GroupHandle, visible: boolean) -> (),
	getElement: (self: GroupHandle, id: string) -> any?,
	destroy: (self: GroupHandle) -> (),
}

local Group = {}

Group.__index = Group

-- Creates the group UI inside `column` (a Frame with UIListLayout).
function Group.new(ctx: Style.Ctx, column: Frame, info: GroupInfo): GroupHandle
	local self = setmetatable({}, Group)
	self.type = "Group"
	self.id = info.id
	self.ctx = ctx
	self.elements = {}
	self._destroyed = false
	self._order = info.order or 0
	self.collapsed = info.collapsed == true
	self._layoutOrder = info.order or 0

	-- Holder -------------------------------------------------------------
	local holder = Instance.new("Frame")
	holder.Name = "group:" .. info.id
	holder.BackgroundTransparency = 1
	holder.BorderSizePixel = 0
	holder.Size = UDim2.new(1, 0, 0, 42)
	holder.AutomaticSize = Enum.AutomaticSize.None
	holder.LayoutOrder = info.order or 0
	holder.Parent = column
	self.frame = holder

	local strokeHolder = Instance.new("UIStroke") -- outer card edge
	strokeHolder.Thickness = 1
	Style.register(ctx, strokeHolder, { Color = "outline.subtle" })
	strokeHolder.Parent = holder

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = holder

	local bg = Instance.new("Frame")
	bg.Name = "bg"
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(25, 28, 33)
	bg.BackgroundTransparency = 0
	bg.BorderSizePixel = 0
	Style.register(ctx, bg, { BackgroundColor3 = "bg.surface" })
	local bgCorner = Instance.new("UICorner")
	bgCorner.CornerRadius = UDim.new(0, 8)
	bgCorner.Parent = bg
	bg.ZIndex = 0
	bg.Parent = holder
	self._bg = bg

	-- Header -------------------------------------------------------------
	local header = Instance.new("TextButton")
	header.Name = "header"
	header.AutoButtonColor = false
	header.BackgroundTransparency = 1
	header.BorderSizePixel = 0
	header.Size = UDim2.new(1, 0, 0, 42)
	header.Text = ""
	header.ZIndex = 2
	header.Selectable = true
	header.Parent = holder
	self.header = header

	local titleLabel = Style.label(ctx, {
		name = "title",
		text = info.title,
		size = UDim2.new(1, -52, 1, 0),
		position = UDim2.fromOffset(12, 0),
		color = "text.primary",
		font = "font.heading",
		textSize = "size.textLabel",
		align = Enum.TextXAlignment.Left,
		parent = header,
	})
	self.titleLabel = titleLabel

	local chevron = Icons.render("chevron-down", 14, Color3.fromRGB(166, 173, 184))
	chevron.Name = "chevron"
	chevron.AnchorPoint = Vector2.new(0.5, 0.5)
	chevron.Position = UDim2.new(1, -18, 0.5, 0)
	chevron.Rotation = if self.collapsed then 0 else 180
	chevron.ZIndex = 2
	chevron.Parent = header
	self.chevron = chevron

	-- Content ------------------------------------------------------------
	local content = Instance.new("Frame")
	content.Name = "content"
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.ClipsDescendants = true
	content.Position = UDim2.fromOffset(0, 42)
	content.Size = UDim2.new(1, 0, 0, 0)
	content.ZIndex = 1
	content.Parent = holder
	self.content = content

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 12)
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = content

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 8)
	layout.Parent = content
	self.layout = layout
	self._contentLayout = layout
	-- Roblox recalculates list sizes after layout, not synchronously when a
	-- row is parented. Keep both the clipping region and card in sync.
	self._contentSizeConn = layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		if not self._destroyed then self:_applyCollapsed(true) end
	end)

	-- Description (optional, appears above rows when set)
	if info.description then
		self:setDescription(info.description)
	end

	-- Collapse behaviour ---------------------------------------------------
	local function onHeaderClick()
		if info.disableCollapsing then
			return
		end
		self:toggleCollapsed()
	end
	header.MouseButton1Click:Connect(onHeaderClick)

	-- initial size
	self:_applyCollapsed(true)

	Style.track(ctx, holder)
	self._holder = holder
	return self :: GroupHandle
end

-- Measures layout height (rows + padding) in px.
function Group._measureHeight(self: GroupHandle): number
	local pad: UIPadding? = nil
	for _, child in ipairs(self.content:GetChildren()) do
		if child:IsA("UIPadding") then
			pad = child
		end
	end
	local h = self._contentLayout.AbsoluteContentSize.Y
	if pad then
		h += pad.PaddingTop.Offset + pad.PaddingBottom.Offset
	end
	return math.max(h, 0)
end

function Group._applyCollapsed(self: GroupHandle, instant: boolean?)
	local target = if self.collapsed then 0 else self:_measureHeight()
	if instant then
		self.content.Size = UDim2.new(1, 0, 0, target)
		self.frame.Size = UDim2.new(1, 0, 0, 42 + target)
		self.chevron.Rotation = if self.collapsed then 0 else 180
		self.header.LayoutOrder = 0
		return
	end
	local Animation = require(script.Parent.Parent.Core.Animation)
	Animation.to(self.content, { Size = UDim2.new(1, 0, 0, target) }, { duration = 0.18 })
	Animation.to(self.frame, { Size = UDim2.new(1, 0, 0, 42 + target) }, { duration = 0.18 })
	Animation.to(self.chevron, { Rotation = if self.collapsed then 0 else 180 }, { duration = 0.18, style = Enum.EasingStyle.Quad })
end

function Group.setCollapsed(self: GroupHandle, collapsed: boolean)
	if self._destroyed or self.collapsed == collapsed then
		return
	end
	self.collapsed = collapsed
	self:_applyCollapsed(false)
end

function Group.toggleCollapsed(self: GroupHandle)
	self:setCollapsed(not self.collapsed)
end

function Group.setTitle(self: GroupHandle, title: string)
	self.titleLabel.Text = title
end

function Group.setDescription(self: GroupHandle, text: string?)
	local existing = self._descLabel
	if text == nil then
		if existing then
			existing:Destroy()
			self._descLabel = nil
		end
		return
	end
	if not existing then
		existing = Style.label(self.ctx, {
			name = "description",
			text = text,
			size = UDim2.new(1, 0, 0, 0),
			color = "text.secondary",
			font = "font.body",
			textSize = "size.textDescription",
			wrap = true,
			parent = self.content,
		})
		existing.AutomaticSize = Enum.AutomaticSize.Y
		existing.LayoutOrder = -1
		self._descLabel = existing
	else
		existing.Text = text
	end
	if not self.collapsed then
		-- re-measure after text change
		task.defer(function()
			if not self._destroyed then
				self:_applyCollapsed(true)
			end
		end)
	end
end

function Group.setVisible(self: GroupHandle, visible: boolean)
	self.frame.Visible = visible
end

-- Called by element modules after building their row.
function Group._evalDependencies(self: GroupHandle)
	for _, el in ipairs(self.elements) do
		local dep = el._dependsOn
		if dep and type(dep.id) == "string" and not el._destroyed then
			local other = Group.getElement(self, dep.id)
			if other and other.getValue and other ~= el then
				local ov = other:getValue()
				local want = dep.value
				local match: boolean
				if type(want) == "table" then
					match = false
					for _, w in ipairs(want) do
						if w == ov then
							match = true
							break
						end
					end
				else
					match = ov == want
				end
				el:setVisible(match)
			end
		end
	end
end

--- Re-evaluates all dependsOn rules. Called automatically on user-driven
--- changes (fireChanged); call explicitly after bulk programmatic setValue
--- (e.g. config load).
function Group.refreshDependencies(self: GroupHandle)
	self:_evalDependencies()
end

function Group._registerElement(self: GroupHandle, handle: any)
	table.insert(self.elements, handle)
	if handle._dependsOn then
		task.defer(function()
			if not self._destroyed then
				self:_evalDependencies()
			end
		end)
	end
	if not self.collapsed then
		task.defer(function()
			if not self._destroyed then
				self:_applyCollapsed(true)
			end
		end)
	end
end

function Group.getElement(self: GroupHandle, id: string): any?
	for _, el in ipairs(self.elements) do
		if el.id == id then
			return el
		end
	end
	return nil
end

function Group.destroy(self: GroupHandle)
	if self._destroyed then
		return
	end
	self._destroyed = true
	if self._contentSizeConn then
		self._contentSizeConn:Disconnect()
		self._contentSizeConn = nil
	end
	for _, el in ipairs(self.elements) do
		if el.destroy then
			pcall(function()
				el:destroy()
			end)
		end
	end
	self.elements = {}
	Style.unregister(self.ctx, self._holder)
	self._holder:Destroy()
end

--// Element adders ----------------------------------------------------------
-- Thin wrappers so users write group:addToggle{...} and the group owns the
-- element registry (search, config save, destroy cascade).

function Group.addLabel(self: GroupHandle, cfg: any): any
	return Elements.Label.create(self.ctx, self, cfg)
end

function Group.addButton(self: GroupHandle, cfg: any): any
	return Elements.Button.create(self.ctx, self, cfg)
end

function Group.addToggle(self: GroupHandle, cfg: any): any
	return Elements.Toggle.create(self.ctx, self, cfg)
end

function Group.addSlider(self: GroupHandle, cfg: any): any
	return Elements.Slider.create(self.ctx, self, cfg)
end

function Group.addInput(self: GroupHandle, cfg: any): any
	return Elements.Input.create(self.ctx, self, cfg)
end

function Group.addDivider(self: GroupHandle, cfg: any): any
	return Elements.Divider.create(self.ctx, self, cfg)
end

function Group.addColorPicker(self: GroupHandle, cfg: any): any
	return Elements.ColorPicker.create(self.ctx, self, cfg)
end

function Group.addDropdown(self: GroupHandle, cfg: any): any
	return Elements.Dropdown.create(self.ctx, self, cfg)
end

function Group.addKeybind(self: GroupHandle, cfg: any): any
	return Elements.KeybindBox.create(self.ctx, self, cfg)
end

function Group.addProgress(self: GroupHandle, cfg: any): any
	return Elements.Progress.create(self.ctx, self, cfg)
end

function Group.addSegmented(self: GroupHandle, cfg: any): any
	return Elements.Segmented.create(self.ctx, self, cfg)
end

function Group.addRangeSlider(self: GroupHandle, cfg: any): any
	return Elements.RangeSlider.create(self.ctx, self, cfg)
end

function Group.addIconPicker(self: GroupHandle, cfg: any): any
	return Elements.IconPicker.create(self.ctx, self, cfg)
end

function Group.addImagePicker(self: GroupHandle, cfg: any): any
	return Elements.ImagePicker.create(self.ctx, self, cfg)
end

return Group
