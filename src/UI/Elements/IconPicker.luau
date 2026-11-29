--!strict
local UserInputService = game:GetService("UserInputService")
-- AZ-Prism · UI/Elements/IconPicker
-- Icon selection with search + live preview (uses Core/Icons registry).
--
-- cfg: { id?, label, default?, icons?: {string}, category?: string,
--        searchable?, placeholder?, maxVisible?, callback?, order?,
--        disabled?, visible?, tooltip? }
-- getValue() -> icon name; setValue(name) silent; open/close/isOpen.

local Base = require(script.Parent._Base)
local Style = require(script.Parent.Parent.Style)
local Icons = require(script.Parent.Parent.Parent.Core.Icons)

local IconPicker = {}

local POPUP_W = 240
local ROW_H = 28
local PAD = 8

-- cfg: see header
function IconPicker.create(ctx: any, group: any, cfg: any): any
	local handle, row, _label, control = Base.create(ctx, group, cfg, "IconPicker", {
		stacked = false,
		height = 34,
	})

	local allNames: { string } = {}
	if type(cfg.icons) == "table" and #cfg.icons > 0 then
		for _, n in ipairs(cfg.icons) do
			table.insert(allNames, tostring(n))
		end
	else
		local list = Icons.list(cfg.category)
		for _, def in ipairs(list) do
			table.insert(allNames, def.name)
		end
		table.sort(allNames)
	end

	local value: string? = cfg.default
	if value and not Icons.exists(value) then
		value = nil
	end
	local filter = ""
	local isOpen = false
	local popup: Frame? = nil
	local outsideConn: any = nil
	local escapeConn: any = nil
	local rowConns: { any } = {}

	local searchable = cfg.searchable ~= false
	local maxVisible = cfg.maxVisible or 10

	--// Trigger ----------------------------------------------------------------

	local trigger = Instance.new("TextButton")
	trigger.Name = "icon-trigger"
	trigger.AutoButtonColor = false
	trigger.BackgroundColor3 = Color3.fromRGB(21, 24, 29)
	trigger.BorderSizePixel = 0
	trigger.Text = ""
	trigger.Selectable = true
	trigger.Size = UDim2.fromScale(1, 1)
	Style.register(ctx, trigger, { BackgroundColor3 = "bg.input" })
	local tCorner = Instance.new("UICorner")
	tCorner.CornerRadius = UDim.new(0, 6)
	tCorner.Parent = trigger

	local preview = Instance.new("Frame")
	preview.Name = "preview"
	preview.BackgroundColor3 = Color3.fromRGB(32, 36, 43)
	preview.BorderSizePixel = 0
	preview.Size = UDim2.fromOffset(22, 22)
	preview.Position = UDim2.fromOffset(6, 6)
	preview.ZIndex = 2
	Style.register(ctx, preview, { BackgroundColor3 = "bg.elevated" })
	local pvCorner = Instance.new("UICorner")
	pvCorner.CornerRadius = UDim.new(0, 5)
	pvCorner.Parent = preview

	local previewIcon: GuiObject? = nil

	local nameLabel = Style.label(ctx, {
		name = "name",
		text = value or "Kein Icon",
		size = UDim2.new(1, -64, 1, 0),
		position = UDim2.fromOffset(36, 0),
		color = "text.primary",
		font = "font.label",
		textSize = "size.textLabel",
		align = Enum.TextXAlignment.Left,
		parent = trigger,
	})
	local chevron = Icons.render("chevron-down", 12, Color3.fromRGB(166, 173, 184))
	chevron.AnchorPoint = Vector2.new(1, 0.5)
	chevron.Position = UDim2.new(1, -8, 0.5, 0)
	chevron.ZIndex = 4
	chevron.Parent = trigger
	trigger.Parent = control

	local function refreshTrigger()
		nameLabel.Text = value or "Kein Icon"
		if previewIcon then
			previewIcon:Destroy()
			previewIcon = nil
		end
		if value then
			local icon = Icons.render(value, 14, Color3.fromRGB(233, 236, 241))
			icon.AnchorPoint = Vector2.new(0.5, 0.5)
			icon.Position = UDim2.fromScale(0.5, 0.5)
			icon.ZIndex = 3
			icon.Parent = preview
			previewIcon = icon
		end
	end

	--// Filtering --------------------------------------------------------------

	local function filtered(): { string }
		local out = {}
		local f = filter:lower()
		for _, name in ipairs(allNames) do
			if f == "" or name:lower():find(f, 1, true) then
				table.insert(out, name)
				if #out >= maxVisible * 3 then
					break
				end
			end
		end
		return out
	end

	--// Popup ------------------------------------------------------------------

	local function close()
		if outsideConn then
			outsideConn:Disconnect()
			outsideConn = nil
		end
		if escapeConn then
			escapeConn:Disconnect()
			escapeConn = nil
		end
		for _, c in ipairs(rowConns) do
			c:Disconnect()
		end
		rowConns = {}
		if popup then
			Style.unregister(ctx, popup)
			for _, d in ipairs(popup:GetDescendants()) do
				Style.unregister(ctx, d)
			end
			popup:Destroy()
			popup = nil
		end
		isOpen = false
		local set = (ctx :: any)._openPopups
		if set then
			set[close] = nil
		end
	end

	local function buildList(container: Frame, listFrame: Frame)
		-- clear rows
		for _, child in ipairs(container:GetChildren()) do
			if child.Name == "row" then
				child:Destroy()
			end
		end
		local names = filtered()
		local h = 0
		if #names == 0 then
			local empty = Instance.new("TextLabel")
			empty.Name = "empty"
			empty.BackgroundTransparency = 1
			empty.BorderSizePixel = 0
			empty.Font = Enum.Font.GothamMedium
			empty.TextSize = 13
			empty.TextColor3 = Color3.fromRGB(118, 126, 138)
			empty.Text = "Keine Treffer"
			empty.Size = UDim2.new(1, -PAD * 2, 0, ROW_H)
			empty.Position = UDim2.fromOffset(PAD, 6)
			empty.ZIndex = 52
			empty.Parent = container
			h = ROW_H + 12
		end
		for i, name in ipairs(names) do
			if i > maxVisible then
				break
			end
			local r = Instance.new("TextButton")
			r.Name = "row"
			r.AutoButtonColor = false
			r.BackgroundColor3 = Color3.fromRGB(32, 36, 43)
			r.BackgroundTransparency = if name == value then 0 else 1
			r.BorderSizePixel = 0
			r.Text = ""
			r.Selectable = true
			r.Size = UDim2.new(1, -PAD * 2, 0, ROW_H)
			r.Position = UDim2.fromOffset(PAD, 6 + (i - 1) * (ROW_H + 2))
			r.ZIndex = 52
			local rc = Instance.new("UICorner")
			rc.CornerRadius = UDim.new(0, 5)
			rc.Parent = r

			local ic = Icons.render(name, 14, Color3.fromRGB(233, 236, 241))
			ic.Position = UDim2.fromOffset(7, math.floor((ROW_H - 14) / 2))
			ic.ZIndex = 53
			ic.Parent = r

			local lbl = Instance.new("TextLabel")
			lbl.BackgroundTransparency = 1
			lbl.BorderSizePixel = 0
			lbl.Font = Enum.Font.Code
			lbl.TextSize = 12
			lbl.TextColor3 = Color3.fromRGB(233, 236, 241)
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.Text = name
			lbl.Position = UDim2.fromOffset(28, 0)
			lbl.Size = UDim2.new(1, -34, 1, 0)
			lbl.ZIndex = 53
			lbl.Parent = r

			table.insert(rowConns, r.MouseButton1Click:Connect(function()
				value = name
				refreshTrigger()
				close()
				handle:fireChanged(value)
			end))
			table.insert(rowConns, r.MouseEnter:Connect(function()
				if name ~= value then
					r.BackgroundTransparency = 0.55
				end
			end))
			table.insert(rowConns, r.MouseLeave:Connect(function()
				if name ~= value then
					r.BackgroundTransparency = 1
				end
			end))

			r.Parent = container
			h = 6 + i * (ROW_H + 2)
		end
		listFrame.Size = UDim2.fromOffset(POPUP_W - PAD * 2, h + 4)
	end

	local function openPopup()
		if isOpen or handle.disabled or handle._destroyed then
			return
		end
		local overlay = (ctx :: any).overlay
		if not overlay then
			return
		end
		isOpen = true
		filter = ""

		local p = Instance.new("Frame")
		p.Name = "icon-popup"
		p.BackgroundColor3 = Color3.fromRGB(23, 26, 31)
		p.BorderSizePixel = 0
		p.ZIndex = 50
		p.ClipsDescendants = true
		Style.register(ctx, p, { BackgroundColor3 = "bg.surface" })
		local pCorner = Instance.new("UICorner")
		pCorner.CornerRadius = UDim.new(0, 8)
		pCorner.Parent = p
		local pStroke = Instance.new("UIStroke")
		pStroke.Thickness = 1
		pStroke.Color = Color3.fromRGB(54, 60, 70)
		Style.register(ctx, pStroke, { Color = "outline.strong" })
		pStroke.Parent = p

		local y = PAD
		if searchable then
			local box = Instance.new("TextBox")
			box.Name = "search"
			box.BackgroundColor3 = Color3.fromRGB(21, 24, 29)
			box.BorderSizePixel = 0
			box.Text = ""
			box.PlaceholderText = cfg.placeholder or "Icon suchen…"
			box.Font = Enum.Font.GothamMedium
			box.TextSize = 13
			box.TextColor3 = Color3.fromRGB(233, 236, 241)
			box.PlaceholderColor3 = Color3.fromRGB(118, 126, 138)
			box.ClearTextOnFocus = false
			box.TextXAlignment = Enum.TextXAlignment.Left
			box.Size = UDim2.new(1, -PAD * 2, 0, 28)
			box.Position = UDim2.fromOffset(PAD, y)
			box.ZIndex = 52
			Style.register(ctx, box, {
				BackgroundColor3 = "bg.input",
				TextColor3 = "text.primary",
				PlaceholderColor3 = "text.muted",
			})
			local bc = Instance.new("UICorner")
			bc.CornerRadius = UDim.new(0, 6)
			bc.Parent = box
			local bs = Instance.new("UIStroke")
			bs.Thickness = 1
			bs.Color = Color3.fromRGB(54, 60, 70)
			bs.Transparency = 0.35
			Style.register(ctx, bs, { Color = "outline.strong" })
			bs.Parent = box
			box.Parent = p
			y += 34

			local listFrame = Instance.new("Frame")
			listFrame.Name = "list"
			listFrame.BackgroundTransparency = 1
			listFrame.Size = UDim2.fromOffset(POPUP_W - PAD * 2, ROW_H)
			listFrame.Position = UDim2.fromOffset(PAD, y)
			listFrame.ZIndex = 51
			listFrame.ClipsDescendants = true
			listFrame.Parent = p

			box:GetPropertyChangedSignal("Text"):Connect(function()
				filter = box.Text
				buildList(listFrame, listFrame)
			end)
			-- initial build after list exists
			buildList(listFrame, listFrame)
			p.Size = UDim2.fromOffset(POPUP_W, y + listFrame.AbsoluteSize.Y + PAD)
			-- size after build (AbsoluteSize may be 0 in stubs — measure rows)
			local names = filtered()
			local rows = math.min(#names, maxVisible)
			local listH = if #names == 0 then ROW_H + 12 else 6 + rows * (ROW_H + 2) + 4
			p.Size = UDim2.fromOffset(POPUP_W, y + listH + PAD)
		else
			local listFrame = Instance.new("Frame")
			listFrame.Name = "list"
			listFrame.BackgroundTransparency = 1
			listFrame.Size = UDim2.fromOffset(POPUP_W - PAD * 2, ROW_H)
			listFrame.Position = UDim2.fromOffset(PAD, y)
			listFrame.ZIndex = 51
			listFrame.ClipsDescendants = true
			listFrame.Parent = p
			buildList(listFrame, listFrame)
			local names = filtered()
			local rows = math.min(#names, maxVisible)
			local listH = if #names == 0 then ROW_H + 12 else 6 + rows * (ROW_H + 2) + 4
			p.Size = UDim2.fromOffset(POPUP_W, y + listH + PAD)
		end

		local pos = trigger.AbsolutePosition
		local cam = if workspace ~= nil then workspace.CurrentCamera else nil
		local x = pos.X
		if cam and cam.ViewportSize then
			x = math.clamp(x, 4, math.max(4, cam.ViewportSize.X - POPUP_W - 4))
		end
		p.Position = UDim2.fromOffset(x, pos.Y + trigger.AbsoluteSize.Y + 4)

		p.Parent = overlay
		popup = p

		local set = (ctx :: any)._openPopups
		if set then
			set[close] = true
		end

		outsideConn = UserInputService.InputBegan:Connect(function(input, processed)
			if processed then
				return
			end
			local t = input.UserInputType
			if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then
				return
			end
			local target = input.Target
			local inside = false
			if typeof(target) == "Instance" and popup then
				inside = target:IsDescendantOf(popup) or target:IsDescendantOf(trigger)
			end
			if not inside then
				close()
			end
		end)
		escapeConn = UserInputService.InputBegan:Connect(function(input, processed)
			if processed then
				return
			end
			if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.Escape then
				close()
			end
		end)
	end

	trigger.MouseButton1Click:Connect(function()
		if handle.disabled or handle._destroyed then
			return
		end
		if isOpen then
			close()
		else
			openPopup()
		end
	end)

	refreshTrigger()

	--// Public API --------------------------------------------------------------

	function handle:getValue(): string?
		return value
	end

	function handle:setValue(v: any)
		if type(v) == "string" and Icons.exists(v) then
			if value ~= v then
				value = v
				refreshTrigger()
			end
		elseif v == nil then
			value = nil
			refreshTrigger()
		end
	end

	function handle:setOptions(names: { string })
		allNames = {}
		for _, n in ipairs(names) do
			table.insert(allNames, tostring(n))
		end
		if value and not Icons.exists(value) then
			-- keep unknown custom names — they may be registered later
		end
		if isOpen then
			close()
			openPopup()
		end
	end

	function handle:filteredCount(): number
		return #filtered()
	end

	function handle:setFilter(f: string)
		filter = tostring(f or "")
		if isOpen then
			close()
			openPopup()
		end
	end

	function handle:open()
		openPopup()
	end

	function handle:close()
		close()
	end

	function handle:isOpen(): boolean
		return isOpen
	end

	function handle:_onDisabled(disabled: boolean)
		trigger.Interactable = not disabled
		nameLabel.TextTransparency = if disabled then 0.5 else 0
		if disabled then
			close()
		end
	end

	local baseDestroy = handle.destroy
	function handle:destroy()
		close()
		baseDestroy(self)
	end

	return handle
end

return IconPicker
