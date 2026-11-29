--!strict
local TweenService = game:GetService("TweenService")
-- AZ-Prism · UI/Style
-- Themed primitives + property registry.
--
-- Every colored/typographic property an element creates is registered as
-- (instance → property = token path). When the active theme changes, all
-- registered instances are updated in place — elements never hardcode colors.

local Theme = require(script.Parent.Parent.Core.Theme)
local Color = require(script.Parent.Parent.Core.Color)

export type RegistryEntry = { [Instance]: { [string]: string } } -- instance -> { prop = tokenPath }

export type Ctx = {
	theme: Theme.ThemeInstance,
	registry: RegistryEntry,
	connections: { RBXScriptConnection },
	instances: { Instance },
	onDestroy: { () -> () },
	settings: any, -- library-wide settings (animation etc.)
}

local Style = {}

--// Context tracking (auto-refresh on theme change) ---------------------------

local trackedCtxs: { [any]: boolean } = {}

--// Token application --------------------------------------------------------

local function tokenColor(theme: Theme.ThemeInstance, path: string): Color3?
	local rgb = theme:getColor(path)
	if not rgb then
		return nil
	end
	local c3 = Color.toColor3(rgb)
	return c3
end

local FONT_MAP: { [string]: Enum.Font } = {
	GothamSemibold = Enum.Font.GothamSemibold,
	GothamMedium = Enum.Font.GothamMedium,
	Gotham = Enum.Font.Gotham,
	SourceSans = Enum.Font.SourceSans,
	Code = Enum.Font.Code,
	SpecialElite = Enum.Font.SpecialElite,
}

local function coerce(theme: Theme.ThemeInstance, path: string, value: any): any
	if Theme.isColorValue(value) then
		return tokenColor(theme, path)
	elseif type(value) == "string" and path:find("^font") then
		return FONT_MAP[value] or Enum.Font.GothamMedium
	end
	return value
end

-- Applies one token path to an instance property.
function Style.applyToken(ctx: Ctx, inst: any, prop: string, path: string)
	local value = ctx.theme:get(path)
	if value == nil then
		return
	end
	inst[prop] = coerce(ctx.theme, path, value)
end

-- Registers instance → { prop = tokenPath } and applies immediately.
function Style.register(ctx: Ctx, inst: any, mapping: { [string]: string })
	trackedCtxs[ctx] = true
	local entry = ctx.registry[inst]
	if not entry then
		entry = {}
		ctx.registry[inst] = entry
	end
	for prop, path in pairs(mapping) do
		entry[prop] = path
		Style.applyToken(ctx, inst, prop, path)
	end
end

function Style.unregister(ctx: Ctx, inst: any)
	ctx.registry[inst] = nil
end

-- Re-applies every registered mapping (called on theme change).
function Style.refreshAll(ctx: Ctx)
	for inst, mapping in pairs(ctx.registry) do
		local alive = pcall(function()
			return inst.Parent ~= nil or inst:IsDescendantOf(game) == false
		end)
		if not alive then
			ctx.registry[inst] = nil
		else
			for prop, path in pairs(mapping) do
				local ok = pcall(function()
					Style.applyToken(ctx, inst, prop, path)
				end)
				if not ok then
					ctx.registry[inst] = nil
					break
				end
			end
		end
	end
end

--// Primitives ---------------------------------------------------------------

export type FrameProps = {
	name: string?,
	size: UDim2?,
	position: UDim2?,
	anchor: Vector2?,
	color: string?, -- token path for BackgroundColor3
	transparency: number?,
	radius: number?, -- px (or token number if radiusToken)
	radiusToken: string?,
	stroke: string?, -- token path for UIStroke color
	strokeThickness: number?,
	layout: string?, -- "vertical" | "horizontal"
	layoutPadding: number?,
	layoutAlign: Enum.HorizontalAlignment?,
	clip: boolean?,
	zindex: number?,
	parent: Instance?,
	visible: boolean?,
	automaticSize: Enum.AutomaticSize?,
}

function Style.frame(ctx: Ctx, props: FrameProps): Frame
	local f = Instance.new("Frame")
	f.Name = props.name or "frame"
	f.BorderSizePixel = 0
	if props.size then
		f.Size = props.size
	end
	if props.position then
		f.Position = props.position
	end
	if props.anchor then
		f.AnchorPoint = props.anchor
	end
	if props.transparency ~= nil then
		f.BackgroundTransparency = props.transparency
	else
		f.BackgroundTransparency = 1
	end
	if props.color then
		Style.register(ctx, f, { BackgroundColor3 = props.color })
	end
	if props.radius or props.radiusToken then
		local corner = Instance.new("UICorner")
		if props.radiusToken then
			local v = ctx.theme:get(props.radiusToken)
			corner.CornerRadius = UDim.new(0, if type(v) == "number" then v else 6)
		else
			corner.CornerRadius = UDim.new(0, props.radius :: number)
		end
		corner.Parent = f
	end
	if props.stroke then
		local s = Instance.new("UIStroke")
		s.Thickness = props.strokeThickness or 1
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		Style.register(ctx, s, { Color = props.stroke })
		s.Parent = f
	end
	if props.layout then
		local l = Instance.new("UIListLayout")
		l.FillDirection = if props.layout == "horizontal" then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
		l.SortOrder = Enum.SortOrder.LayoutOrder
		l.Padding = UDim.new(0, props.layoutPadding or 0)
		if props.layoutAlign then
			l.HorizontalAlignment = props.layoutAlign
		end
		l.Parent = f
	end
	if props.clip then
		f.ClipsDescendants = true
	end
	if props.zindex then
		f.ZIndex = props.zindex
	end
	if props.visible == false then
		f.Visible = false
	end
	if props.automaticSize then
		f.AutomaticSize = props.automaticSize
	end
	if props.parent then
		f.Parent = props.parent
	end
	return f
end

export type LabelProps = {
	name: string?,
	text: string?,
	size: UDim2?,
	position: UDim2?,
	anchor: Vector2?,
	font: string?, -- token path (e.g. "font.label")
	textSize: number?, -- token path (e.g. "size.textLabel") or number
	color: string?, -- token path
	align: Enum.TextXAlignment?,
	wrap: boolean?,
	rich: boolean?,
	clip: boolean?,
	parent: Instance?,
	visible: boolean?,
	layoutOrder: number?,
}

function Style.label(ctx: Ctx, props: LabelProps): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = props.name or "label"
	l.BackgroundTransparency = 1
	l.BorderSizePixel = 0
	l.Text = props.text or ""
	l.Font = Enum.Font.GothamMedium
	l.TextSize = 14
	l.TextColor3 = Color3.fromRGB(233, 236, 241)
	l.TextXAlignment = props.align or Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Center
	l.RichText = props.rich == true
	if props.wrap then
		l.TextWrapped = true
		l.TextTruncate = Enum.TextTruncate.None
	else
		l.TextTruncate = Enum.TextTruncate.AtEnd
	end
	if props.size then
		l.Size = props.size
	end
	if props.position then
		l.Position = props.position
	end
	if props.anchor then
		l.AnchorPoint = props.anchor
	end
	if props.clip then
		l.ClipsDescendants = true
	end
	if props.layoutOrder then
		l.LayoutOrder = props.layoutOrder
	end
	if props.visible == false then
		l.Visible = false
	end

	local mapping: { [string]: string } = {}
	if props.color then
		mapping.TextColor3 = props.color
	end
	if props.font then
		mapping.Font = props.font
	end
	if type(props.textSize) == "string" then
		mapping.TextSize = props.textSize :: string
	end
	if next(mapping) then
		Style.register(ctx, l, mapping)
	end
	if type(props.textSize) == "number" then
		l.TextSize = props.textSize :: number
	end

	if props.parent then
		l.Parent = props.parent
	end
	return l
end

export type ButtonProps = {
	name: string?,
	text: string?,
	size: UDim2?,
	position: UDim2?,
	anchor: Vector2?,
	color: string?,
	hoverColor: string?,
	textColor: string?,
	radius: number?,
	radiusToken: string?,
	font: string?,
	textSize: number?,
	align: Enum.TextXAlignment?,
	layoutOrder: number?,
	parent: Instance?,
	visible: boolean?,
}

-- Base text button with hover feedback (colors come from tokens).
function Style.button(ctx: Ctx, props: ButtonProps): TextButton
	local b = Instance.new("TextButton")
	b.Name = props.name or "button"
	b.BorderSizePixel = 0
	b.AutoButtonColor = false
	b.Text = props.text or ""
	b.Font = Enum.Font.GothamMedium
	b.TextSize = 14
	b.TextColor3 = Color3.fromRGB(233, 236, 241)
	b.TextXAlignment = props.align or Enum.TextXAlignment.Center
	b.BackgroundColor3 = Color3.fromRGB(25, 28, 33)
	if props.size then
		b.Size = props.size
	end
	if props.position then
		b.Position = props.position
	end
	if props.anchor then
		b.AnchorPoint = props.anchor
	end
	if props.layoutOrder then
		b.LayoutOrder = props.layoutOrder
	end
	if props.visible == false then
		b.Visible = false
	end

	local mapping: { [string]: string } = {}
	if props.color then
		mapping.BackgroundColor3 = props.color
	end
	if props.textColor then
		mapping.TextColor3 = props.textColor
	end
	if props.font then
		mapping.Font = props.font
	end
	if type(props.textSize) == "string" then
		mapping.TextSize = props.textSize :: string
	end
	if next(mapping) then
		Style.register(ctx, b, mapping)
	end
	if type(props.textSize) == "number" then
		b.TextSize = props.textSize :: number
	end

	if props.radius or props.radiusToken then
		local corner = Instance.new("UICorner")
		if props.radiusToken then
			local v = ctx.theme:get(props.radiusToken)
			corner.CornerRadius = UDim.new(0, if type(v) == "number" then v else 6)
		else
			corner.CornerRadius = UDim.new(0, props.radius :: number)
		end
		corner.Parent = b
	end

	-- Hover feedback (skip on touch-only devices is unnecessary: MouseEnter
	-- simply never fires there).
	local baseColorPath = props.color
	local hoverPath = props.hoverColor or (baseColorPath and baseColorPath .. ".hover")
	if baseColorPath then
		local base = ctx.theme:get(baseColorPath)
		local hover = if hoverPath then ctx.theme:get(hoverPath) else nil
		if hover == nil and Theme.isColorValue(base) then
			hover = Color.lighten(base :: any, 0.08)
		end
		if base and hover then
			local baseC3 = tokenColor(ctx.theme, baseColorPath :: string)
			local hoverC3 = Color.toColor3(hover :: any)
			b.MouseEnter:Connect(function()
				Style.hoverTween(b, { BackgroundColor3 = hoverC3 })
			end)
			b.MouseLeave:Connect(function()
				Style.hoverTween(b, { BackgroundColor3 = baseC3 :: Color3 })
			end)
		end
	end

	if props.parent then
		b.Parent = props.parent
	end
	return b
end

-- Small shared hover tween helper (uses Animation policy via TweenService).
function Style.hoverTween(inst: any, props: { [string]: any })
	if TweenService == nil then
		for k, v in pairs(props) do
			inst[k] = v
		end
		return
	end
	local tween = TweenService:Create(inst, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	tween:Play()
end

--// Layout helpers ----------------------------------------------------------

-- Style.inlineRow needs a ctx for theming; elements pass their real ctx and
-- use this variant instead.
function Style.buildRow(ctx: Ctx, parent: Instance, layoutOrder: number, labelWidth: number?): (Frame, TextLabel, Frame)
	local row = Instance.new("Frame")
	row.Name = "row"
	row.BackgroundTransparency = 1
	row.BorderSizePixel = 0
	row.Size = UDim2.new(1, 0, 0, 30)
	row.LayoutOrder = layoutOrder
	row.Parent = parent

	local label = Style.label(ctx, {
		name = "row-label",
		text = "",
		size = UDim2.new(labelWidth or 0.55, 0, 1, 0),
		color = "text.primary",
		font = "font.label",
		textSize = "size.textLabel",
		parent = row,
	})

	local control = Instance.new("Frame")
	control.Name = "row-control"
	control.BackgroundTransparency = 1
	control.BorderSizePixel = 0
	control.AnchorPoint = Vector2.new(1, 0.5)
	control.Position = UDim2.fromScale(1, 0.5)
	control.Size = UDim2.new(0.45, 0, 1, 0)
	control.Parent = row

	return row, label, control
end

-- Track an instance for unload cleanup.
function Style.track(ctx: Ctx, inst: Instance)
	table.insert(ctx.instances, inst)
end

function Style.trackConnection(ctx: Ctx, conn: RBXScriptConnection)
	table.insert(ctx.connections, conn)
end

function Style.onDestroy(ctx: Ctx, fn: () -> ())
	table.insert(ctx.onDestroy, fn)
end

-- Re-apply every tracked context when the active theme changes.
Theme.onChanged:Connect(function()
	for ctx in pairs(trackedCtxs) do
		pcall(Style.refreshAll, ctx)
	end
end)

return Style
