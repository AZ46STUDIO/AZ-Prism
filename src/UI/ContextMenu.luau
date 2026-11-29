--!strict
local UserInputService = game:GetService("UserInputService")
-- AZ-Prism · UI/ContextMenu
-- Right-click / long-press context menu with icons, separators, disabled
-- items and one submenu level.
--
-- ContextMenu.open{
--   items = { { label, icon?, callback?, disabled?, submenu? }, "-", ... },
--   position = UDim2 | { x, y },   -- screen pixels (top-left)
--   onClose?(),
-- } -> handle { close(), isOpen() }
--
-- Only one menu (incl. submenus) is open at a time. Outside click and
-- Escape close it; window hide/minimize/destroy closes it via the window's
-- popup registry.

local Style = require(script.Parent.Style)
local Icons = require(script.Parent.Parent.Core.Icons)

local ContextMenu = {}

local active: any = nil
local ITEM_H = 28
local MENU_W = 190

local function getOverlayAndCtx(): (any?, any?)
	-- injected by src/init (avoids require cycle)
	if not ContextMenu._getWindow then
		return nil, nil
	end
	local win = ContextMenu._getWindow()
	if not win or not win.overlay then
		return nil, nil
	end
	return win.overlay, win.ctx
end

function ContextMenu.isOpen(): boolean
	return active ~= nil
end

function ContextMenu.close()
	if not active then
		return
	end
	local m = active
	active = nil
	if m.outsideConn then
		m.outsideConn:Disconnect()
	end
	if m.escapeConn then
		m.escapeConn:Disconnect()
	end
	if m.gui then
		Style.unregister(m.ctx, m.gui)
		for _, d in ipairs(m.gui:GetDescendants()) do
			Style.unregister(m.ctx, d)
		end
		m.gui:Destroy()
	end
	if m.onClose then
		task.spawn(m.onClose)
	end
end

local function normalizePosition(pos: any): (number, number)
	if typeof(pos) == "UDim2" then
		return pos.X.Offset, pos.Y.Offset
	elseif type(pos) == "table" then
		return tonumber(pos.x) or 0, tonumber(pos.y) or 0
	end
	return 0, 0
end

-- forward declaration (submenu builder references renderItems)
local renderItems: (parent: Frame, items: any, ctx: any, menuRef: any, depth: number) -> () = nil :: any

local function closeAll()
	ContextMenu.close()
end

local function buildItemRow(parent: Frame, item: any, ctx: any, menuRef: any, y: number, depth: number): number
	if item == "-" or (type(item) == "table" and item.separator == true) then
		local sep = Instance.new("Frame")
		sep.Name = "sep"
		sep.BackgroundColor3 = Color3.fromRGB(54, 60, 70)
		sep.BorderSizePixel = 0
		sep.Size = UDim2.new(1, -16, 0, 1)
		sep.Position = UDim2.fromOffset(8, y + 4)
		sep.ZIndex = menuRef.z
		sep.Parent = parent
		return y + 9
	end

	local disabled = item.disabled == true
	local row = Instance.new("TextButton")
	row.Name = "item"
	row.AutoButtonColor = false
	row.BackgroundColor3 = Color3.fromRGB(23, 26, 31)
	row.BackgroundTransparency = 1
	row.BorderSizePixel = 0
	row.Text = ""
	row.Selectable = not disabled
	row.Size = UDim2.new(1, -8, 0, ITEM_H)
	row.Position = UDim2.fromOffset(4, y)
	row.ZIndex = menuRef.z
	Style.register(ctx, row, { BackgroundColor3 = "bg.surface" })

	local iconSize = 14
	local textX = 10
	if item.icon then
		local icon = Icons.render(item.icon, iconSize, if disabled then Color3.fromRGB(118, 126, 138) else Color3.fromRGB(166, 173, 184))
		icon.Position = UDim2.fromOffset(10, math.floor((ITEM_H - iconSize) / 2))
		icon.ZIndex = menuRef.z + 1
		icon.Parent = row
		textX = 30
	end

	local label = Instance.new("TextLabel")
	label.Name = "label"
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 13
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = item.label or ""
	label.Position = UDim2.fromOffset(textX, 0)
	label.Size = UDim2.new(1, -(textX + (if item.submenu then 26 else 12)), 1, 0)
	label.ZIndex = menuRef.z + 1
	label.TextColor3 = if disabled
		then Color3.fromRGB(118, 126, 138)
		else Color3.fromRGB(233, 236, 241)
	Style.register(ctx, label, { TextColor3 = if disabled then "text.muted" else "text.primary" })
	label.Parent = row

	local hasSubmenu = type(item.submenu) == "table" and depth < 1
	if hasSubmenu then
		local arrow = Instance.new("TextLabel")
		arrow.BackgroundTransparency = 1
		arrow.BorderSizePixel = 0
		arrow.Font = Enum.Font.GothamMedium
		arrow.TextSize = 13
		arrow.Text = "›"
		arrow.TextColor3 = Color3.fromRGB(118, 126, 138)
		arrow.Position = UDim2.new(1, -20, 0, 0)
		arrow.Size = UDim2.new(0, 14, 1, 0)
		arrow.ZIndex = menuRef.z + 1
		arrow.Parent = row
	end

	if not disabled then
		row.MouseEnter:Connect(function()
			row.BackgroundTransparency = 0
			row.BackgroundColor3 = Color3.fromRGB(32, 36, 43)
		end)
		row.MouseLeave:Connect(function()
			row.BackgroundTransparency = 1
		end)

		if hasSubmenu then
			row.MouseEnter:Connect(function()
				-- close sibling submenus first
				for _, child in ipairs(parent:GetChildren()) do
					if child.Name == "submenu" then
						child:Destroy()
					end
				end
				local sub = Instance.new("Frame")
				sub.Name = "submenu"
				sub.BackgroundColor3 = Color3.fromRGB(23, 26, 31)
				sub.BorderSizePixel = 0
				sub.ZIndex = menuRef.z + 10
				Style.register(ctx, sub, { BackgroundColor3 = "bg.surface" })
				local c = Instance.new("UICorner")
				c.CornerRadius = UDim.new(0, 8)
				c.Parent = sub
				local st = Instance.new("UIStroke")
				st.Thickness = 1
				st.Color = Color3.fromRGB(54, 60, 70)
				st.Parent = sub
				renderItems(sub, item.submenu, ctx, menuRef, depth + 1)
				sub.Position = UDim2.fromOffset(MENU_W - 4, row.Position.Y.Offset)
				sub.Parent = parent
				menuRef.submenu = sub
			end)
		else
			row.MouseButton1Click:Connect(function()
				closeAll()
				if item.callback then
					task.spawn(item.callback)
				end
			end)
		end
	end

	row.Parent = parent
	return y + ITEM_H + 2
end

renderItems = function(parent: Frame, items: any, ctx: any, menuRef: any, depth: number)
	local y = 6
	for _, item in ipairs(items) do
		y = buildItemRow(parent, item, ctx, menuRef, y, depth)
	end
	-- size to content
	parent.Size = UDim2.fromOffset(MENU_W, y + 6)
end

function ContextMenu.open(opts: any): any?
	local overlay, ctx = getOverlayAndCtx()
	if not overlay then
		return nil
	end
	ContextMenu.close()

	local gui = Instance.new("Frame")
	gui.Name = "azprism-contextmenu"
	gui.BackgroundColor3 = Color3.new(0, 0, 0)
	gui.BackgroundTransparency = 1
	gui.BorderSizePixel = 0
	gui.Size = UDim2.fromScale(1, 1)
	gui.ZIndex = 70

	local menu = Instance.new("Frame")
	menu.Name = "menu"
	menu.BackgroundColor3 = Color3.fromRGB(23, 26, 31)
	menu.BorderSizePixel = 0
	menu.ZIndex = 71
	menu.ClipsDescendants = false
	Style.register(ctx, menu, { BackgroundColor3 = "bg.surface" })
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = menu
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1
	stroke.Color = Color3.fromRGB(54, 60, 70)
	Style.register(ctx, stroke, { Color = "outline.strong" })
	stroke.Parent = menu

	local menuRef = { z = 71, gui = gui, submenu = nil }

	renderItems(menu, opts.items or {}, ctx, menuRef, 0)

	local x, y = normalizePosition(opts.position)
	-- keep inside viewport (best effort; camera may be nil in tests)
	local cam = if workspace ~= nil then workspace.CurrentCamera else nil
	if cam and cam.ViewportSize then
		x = math.clamp(x, 4, math.max(4, cam.ViewportSize.X - MENU_W - 4))
		y = math.clamp(y, 4, math.max(4, cam.ViewportSize.Y - 240))
	end
	menu.Position = UDim2.fromOffset(x, y)
	menu.Parent = gui
	gui.Parent = overlay

	local m = {
		gui = gui,
		ctx = ctx,
		onClose = opts.onClose,
		outsideConn = nil,
		escapeConn = nil,
	}
	active = m

	local set = ctx and ctx._openPopups
	if set then
		set[ContextMenu.close] = true
	end

	m.outsideConn = UserInputService.InputBegan:Connect(function(input, processed)
		if processed or active ~= m then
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
			ContextMenu.close()
		end
	end)
	m.escapeConn = UserInputService.InputBegan:Connect(function(input, processed)
		if processed or active ~= m then
			return
		end
		if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.Escape then
			ContextMenu.close()
		end
	end)

	return {
		close = function()
			if active == m then
				ContextMenu.close()
			end
		end,
		isOpen = function()
			return active == m
		end,
	}
end

return ContextMenu
