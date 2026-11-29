--!strict
local UserInputService = game:GetService("UserInputService")
-- AZ-Prism · UI/Elements/Dropdown
-- Single- and multi-select dropdown with optional search, categories and
-- descriptions. The popup renders in the window's overlay layer (never
-- clipped) and closes on outside click, window hide/minimize, Escape or
-- programmatic close.

local Base = require(script.Parent._Base)
local Style = require(script.Parent.Parent.Style)
local Icons = require(script.Parent.Parent.Parent.Core.Icons)
local Util = require(script.Parent.Parent.Parent.Core.Util)

local Dropdown = {}

type Entry = {
	value: any,
	label: string,
	description: string?,
	category: string?,
	icon: string?,
}

type RowSpec = { kind: "header" | "option", text: string?, entry: Entry? }

local ROW_H = 26
local HEADER_H = 20
local SEARCH_H = 30
local FOOTER_H = 30
local MIN_W = 180
local MAX_LIST_H = 240

--// Option normalization ----------------------------------------------------

local function normalizeOptions(options: any?): { Entry }
	local out: { Entry } = {}
	for _, opt in ipairs(options or {}) do
		if type(opt) == "table" then
			local v = if opt.value ~= nil then opt.value else opt.id
			if v == nil then
				v = opt.label
			end
			table.insert(out, {
				value = v,
				label = tostring(opt.label or v),
				description = opt.description,
				category = opt.category,
				icon = opt.icon,
			})
		else
			table.insert(out, { value = opt, label = tostring(opt) })
		end
	end
	return out
end

--// Element -----------------------------------------------------------------

-- cfg: { id?, label, options?, default?, multi?, searchable?, placeholder?,
--        maxVisible?, callback?, order?, disabled?, visible?, tooltip? }
-- options: array of strings or { value, label?, description?, category?, icon? }
function Dropdown.create(ctx: any, group: any, cfg: any): any
	local multi = cfg.multi == true
	local searchable = cfg.searchable == true
	local maxVisible = cfg.maxVisible or 8

	local handle, row, _label, control = Base.create(ctx, group, cfg, "Dropdown", {
		stacked = false,
		height = 30,
	})

	local entries: { Entry } = normalizeOptions(cfg.options)
	local placeholder: string = cfg.placeholder or "Auswählen…"
	local value: any = if multi then {} else nil
	if multi then
		if type(cfg.default) == "table" then
			value = table.clone(cfg.default)
		end
	elseif cfg.default ~= nil then
		value = cfg.default
	end

	local filterText = ""
	local isOpen = false
	local popup: Frame? = nil
	local listFrame: ScrollingFrame? = nil
	local outsideConn: RBXScriptConnection? = nil
	local escapeConn: RBXScriptConnection? = nil
	-- per-option row state for in-place check updates: value -> { check }
	local rowChecks: { [any]: Frame } = {}

	--// Trigger ---------------------------------------------------------------

	local trigger = Instance.new("TextButton")
	trigger.Name = "trigger"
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
	local tStroke = Instance.new("UIStroke")
	tStroke.Thickness = 1
	tStroke.Color = Color3.fromRGB(54, 60, 70)
	tStroke.Transparency = 0.35
	Style.register(ctx, tStroke, { Color = "outline.strong" })
	tStroke.Parent = trigger

	local valueLabel = Style.label(ctx, {
		name = "value",
		text = "",
		size = UDim2.new(1, -30, 1, 0),
		position = UDim2.fromOffset(10, 0),
		color = "text.primary",
		font = "font.body",
		textSize = "size.textLabel",
		align = Enum.TextXAlignment.Left,
		parent = trigger,
	})
	local chevron = Icons.render("chevron-down", 12, Color3.fromRGB(166, 173, 184))
	chevron.Name = "chevron"
	chevron.AnchorPoint = Vector2.new(1, 0.5)
	chevron.Position = UDim2.new(1, -8, 0.5, 0)
	chevron.Parent = trigger
	trigger.Parent = control

	--// Value helpers ---------------------------------------------------------

	local function entryFor(v: any): Entry?
		for _, e in ipairs(entries) do
			if e.value == v then
				return e
			end
		end
		return nil
	end

	local function isSelected(v: any): boolean
		if multi then
			for _, x in ipairs(value :: { any }) do
				if x == v then
					return true
				end
			end
			return false
		end
		return value == v
	end

	local function displayText(): string
		if multi then
			local list = value :: { any }
			if #list == 0 then
				return placeholder
			elseif #list == 1 then
				local e = entryFor(list[1])
				return if e then e.label else tostring(list[1])
			end
			return string.format("%d ausgewählt", #list)
		end
		if value == nil then
			return placeholder
		end
		local e = entryFor(value)
		return if e then e.label else tostring(value)
	end

	local function refreshTrigger()
		local text = displayText()
		valueLabel.Text = text
		valueLabel.TextColor3 = if text == placeholder
			then Color3.fromRGB(118, 126, 138)
			else Color3.fromRGB(233, 236, 241)
	end

	--// Filtering / layout ----------------------------------------------------

	local function visibleEntries(): { Entry }
		if filterText == "" then
			return entries
		end
		local out = {}
		for _, e in ipairs(entries) do
			local hit = Util.caseInsensitiveContains(e.label, filterText)
				or (e.description ~= nil and Util.caseInsensitiveContains(e.description :: string, filterText))
			if hit then
				table.insert(out, e)
			end
		end
		return out
	end

	local function hasCategories(): boolean
		for _, e in ipairs(entries) do
			if e.category ~= nil then
				return true
			end
		end
		return false
	end

	local function layoutRows(): { RowSpec }
		local vis = visibleEntries()
		local rows: { RowSpec } = {}
		if hasCategories() then
			local lastCat: string? = nil
			for _, e in ipairs(vis) do
				if e.category ~= lastCat then
					table.insert(rows, { kind = "header", text = string.upper(e.category or "") })
					lastCat = e.category
				end
				table.insert(rows, { kind = "option", entry = e })
			end
		else
			for _, e in ipairs(vis) do
				table.insert(rows, { kind = "option", entry = e })
			end
		end
		return rows
	end

	--// Popup -----------------------------------------------------------------

	local function close()
		if outsideConn then
			outsideConn:Disconnect()
			outsideConn = nil
		end
		if popup then
			Style.unregister(ctx, popup)
			for _, d in ipairs(popup:GetDescendants()) do
				Style.unregister(ctx, d)
			end
			popup:Destroy()
			popup = nil
			listFrame = nil
		end
		rowChecks = {}
		isOpen = false
		local set = (ctx :: any)._openPopups
		if set then
			set[close] = nil
		end
	end

	local function updateChecks()
		for v, check in pairs(rowChecks) do
			check.Visible = isSelected(v)
		end
	end

	local function onPick(e: Entry)
		if handle.disabled or handle._destroyed then
			return
		end
		if multi then
			local list = value :: { any }
			local idx = nil
			for i, x in ipairs(list) do
				if x == e.value then
					idx = i
					break
				end
			end
			if idx then
				table.remove(list, idx)
			else
				table.insert(list, e.value)
			end
			refreshTrigger()
			updateChecks()
			handle:fireChanged(table.clone(list))
		else
			value = e.value
			refreshTrigger()
			handle:fireChanged(value)
			close()
		end
	end

	local function buildList()
		if not listFrame then
			return
		end
		for _, child in ipairs(listFrame:GetChildren()) do
			if child.Name ~= "layout" then
				child:Destroy()
			end
		end
		rowChecks = {}

		local rows = layoutRows()
		local totalH = 0
		for i, spec in ipairs(rows) do
			local h = if spec.kind == "header" then HEADER_H else ROW_H
			totalH += h

			if spec.kind == "header" then
				local hLabel = Style.label(ctx, {
					name = "header",
					text = spec.text or "",
					size = UDim2.new(1, -16, 0, HEADER_H),
					position = UDim2.fromOffset(10, 0),
					color = "text.subtle",
					font = "font.mono",
					textSize = "size.textSmall",
					align = Enum.TextXAlignment.Left,
					parent = listFrame,
				})
				hLabel.LayoutOrder = i
			else
				local e = spec.entry :: Entry
				local btn = Instance.new("TextButton")
				btn.Name = "option"
				btn.AutoButtonColor = false
				btn.BackgroundColor3 = Color3.fromRGB(23, 26, 31)
				btn.BackgroundTransparency = 1
				btn.BorderSizePixel = 0
				btn.Text = ""
				btn.Selectable = true
				btn.Size = UDim2.new(1, -8, 0, ROW_H)
				btn.Position = UDim2.fromOffset(4, 0)
				btn.LayoutOrder = i
				Style.register(ctx, btn, { BackgroundColor3 = "bg.surface" })

				local textX = 8
				if multi or isSelected(e.value) then
					local check = Icons.render("check", 12, Color3.fromRGB(124, 147, 255))
					check.Name = "check"
					check.Position = UDim2.fromOffset(6, (ROW_H - 12) / 2)
					check.Visible = isSelected(e.value)
					check.Parent = btn
					rowChecks[e.value] = check
					textX = 24
				elseif e.icon ~= nil then
					local ico = Icons.render(e.icon, 14, Color3.fromRGB(166, 173, 184))
					ico.Name = "icon"
					ico.Position = UDim2.fromOffset(6, (ROW_H - 14) / 2)
					ico.Parent = btn
					textX = 26
				end

				local optLabel = Style.label(ctx, {
					name = "text",
					text = e.label,
					size = UDim2.new(1, textX + 8 + (if e.description then 90 else 0), 1, 0),
					position = UDim2.fromOffset(textX, 0),
					color = "text.primary",
					font = "font.body",
					textSize = "size.textLabel",
					align = Enum.TextXAlignment.Left,
					parent = btn,
				})
				if e.description then
					Style.label(ctx, {
						name = "desc",
						text = e.description,
						size = UDim2.fromOffset(84, 1),
						position = UDim2.new(1, -88, 0, 0),
						color = "text.muted",
						font = "font.mono",
						textSize = "size.textSmall",
						align = Enum.TextXAlignment.Right,
						parent = btn,
					})
				end

				btn.MouseEnter:Connect(function()
					btn.BackgroundTransparency = 0.65
				end)
				btn.MouseLeave:Connect(function()
					btn.BackgroundTransparency = 1
				end)
				btn.MouseButton1Click:Connect(function()
					onPick(e)
				end)
				btn.Parent = listFrame
			end
		end

		-- size popup to content (scrolls past maxVisible rows)
		if popup then
			local listH = math.min(totalH, MAX_LIST_H)
			if listFrame then
				listFrame.Size = UDim2.new(1, -8, 0, listH)
			end
			local topY = if searchable then SEARCH_H else 0
			local h = topY + 8 + listH + (if multi then FOOTER_H else 0)
			popup.Size = UDim2.fromOffset(math.max(trigger.AbsoluteSize.X, MIN_W), h)
		end
	end

	local function buildPopup()
		local overlay = (ctx :: any).overlay
		if not overlay then
			return
		end

		local p = Instance.new("Frame")
		p.Name = "dropdown-popup"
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

		-- position below the trigger (screen coords; overlay is full-screen)
		local pos = trigger.AbsolutePosition
		local y = pos.Y + trigger.AbsoluteSize.Y + 4
		local x = pos.X
		-- clamp inside viewport when a camera is available
		local cam = if workspace ~= nil then workspace.CurrentCamera else nil
		if cam and cam.ViewportSize then
			local vw = cam.ViewportSize.X
			local popupW = math.max(trigger.AbsoluteSize.X, MIN_W)
			x = math.clamp(x, 4, math.max(4, vw - popupW - 4))
		end
		p.Position = UDim2.fromOffset(x, y)

		local topY = 0
		if searchable then
			local search = Instance.new("TextBox")
			search.Name = "search"
			search.BackgroundColor3 = Color3.fromRGB(21, 24, 29)
			search.BorderSizePixel = 0
			search.Text = filterText
			search.PlaceholderText = "Suchen…"
			search.Font = Enum.Font.GothamMedium
			search.TextSize = 13
			search.TextColor3 = Color3.fromRGB(233, 236, 241)
			search.PlaceholderColor3 = Color3.fromRGB(118, 126, 138)
			search.ClearTextOnFocus = false
			search.TextXAlignment = Enum.TextXAlignment.Left
			search.Size = UDim2.new(1, -16, 0, SEARCH_H - 8)
			search.Position = UDim2.fromOffset(8, 4)
			search.ZIndex = 52
			Style.register(ctx, search, {
				BackgroundColor3 = "bg.input",
				TextColor3 = "text.primary",
				PlaceholderColor3 = "text.muted",
				Font = "font.body",
			})
			local sCorner = Instance.new("UICorner")
			sCorner.CornerRadius = UDim.new(0, 6)
			sCorner.Parent = search
			search.Parent = p
			topY = SEARCH_H
			search:GetPropertyChangedSignal("Text"):Connect(function()
				filterText = search.Text
				buildList()
			end)
		end

		local list = Instance.new("ScrollingFrame")
		list.Name = "list"
		list.BackgroundTransparency = 1
		list.BorderSizePixel = 0
		list.ScrollBarThickness = 3
		list.ScrollBarImageColor3 = Color3.fromRGB(54, 60, 70)
		list.CanvasSize = UDim2.new(0, 0, 0, 0)
		list.AutomaticCanvasSize = Enum.AutomaticSize.Y
		list.Position = UDim2.fromOffset(4, topY + 4)
		list.Size = UDim2.new(1, -8, 0, 120)
		list.ZIndex = 51
		Style.register(ctx, list, { ScrollBarImageColor3 = "outline.strong" })
		local layout = Instance.new("UIListLayout")
		layout.Name = "layout"
		layout.FillDirection = Enum.FillDirection.Vertical
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Padding = UDim.new(0, 1)
		layout.Parent = list
		list.Parent = p
		listFrame = list

		if multi then
			local footer = Instance.new("Frame")
			footer.Name = "footer"
			footer.BackgroundTransparency = 1
			footer.BorderSizePixel = 0
			footer.Size = UDim2.new(1, 0, 0, FOOTER_H)
			footer.ZIndex = 52
			footer.Parent = p

			local function footBtn(text: string, anchorX: number, onClick: () -> ())
				local b = Instance.new("TextButton")
				b.Name = text
				b.AutoButtonColor = false
				b.BackgroundColor3 = Color3.fromRGB(32, 36, 43)
				b.BorderSizePixel = 0
				b.Text = text
				b.Font = Enum.Font.GothamMedium
				b.TextSize = 12
				b.TextColor3 = Color3.fromRGB(166, 173, 184)
				b.AnchorPoint = Vector2.new(anchorX, 0.5)
				b.Position = UDim2.new(anchorX, if anchorX == 0 then 8 else -8, 0.5, 0)
				b.Size = UDim2.fromOffset(96, 22)
				b.ZIndex = 53
				Style.register(ctx, b, { BackgroundColor3 = "bg.elevated" })
				local c = Instance.new("UICorner")
				c.CornerRadius = UDim.new(0, 6)
				c.Parent = b
				b.MouseButton1Click:Connect(onClick)
				b.Parent = footer
				return b
			end

			footBtn("Alle auswählen", 0, function()
				handle:selectAll()
			end)
			footBtn("Leeren", 1, function()
				handle:clear()
			end)

			-- footer sits below the list: fix positions after list sizing
			footer.Position = UDim2.new(0, 0, 1, -FOOTER_H)
		end

		p.Parent = overlay
		popup = p
		buildList()
	end

	local function openPopup()
		if isOpen or handle.disabled or handle._destroyed then
			return
		end
		isOpen = true
		filterText = if searchable then filterText else ""
		buildPopup()
		local set = (ctx :: any)._openPopups
		if set then
			set[close] = true
		end
		-- outside click closes (Target = GUI object under the cursor)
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

	-- Escape closes the popup
	escapeConn = UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not isOpen then
			return
		end
		if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.Escape then
			close()
		end
	end)

	refreshTrigger()

	--// Public API ------------------------------------------------------------

	function handle:getValue(): any
		if multi then
			return table.clone(value :: { any })
		end
		return value
	end

	function handle:setValue(v: any)
		if multi then
			value = if type(v) == "table" then table.clone(v) else {}
		else
			value = v
		end
		refreshTrigger()
		if isOpen then
			updateChecks()
		end
	end

	--- Programmatic selection: same semantics as clicking an option row.
	function handle:select(v: any)
		local e = entryFor(v)
		if e then
			onPick(e)
		end
	end

	--- Replace the option list. Multi values not present anymore are dropped.
	function handle:setOptions(options: any)
		entries = normalizeOptions(options)
		if multi then
			local kept = {}
			for _, v in ipairs(value :: { any }) do
				if entryFor(v) then
					table.insert(kept, v)
				end
			end
			value = kept
		end
		refreshTrigger()
		if isOpen then
			buildList()
		end
	end

	function handle:setPlaceholder(text: string)
		placeholder = text
		refreshTrigger()
	end

	--- Multi: select every currently visible (filtered) option.
	function handle:selectAll()
		if handle.disabled or handle._destroyed or not multi then
			return
		end
		local all = {}
		for _, e in ipairs(visibleEntries()) do
			table.insert(all, e.value)
		end
		value = all
		refreshTrigger()
		updateChecks()
		handle:fireChanged(table.clone(all))
	end

	--- Multi: remove every selection.
	function handle:clear()
		if handle.disabled or handle._destroyed or not multi then
			return
		end
		value = {}
		refreshTrigger()
		updateChecks()
		handle:fireChanged({})
	end

	--- Filter text (used by the search box; exposed for API/tests).
	function handle:setFilter(text: string)
		filterText = text or ""
		if isOpen then
			buildList()
		end
	end

	function handle:filteredCount(): number
		return #visibleEntries()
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
		valueLabel.TextTransparency = if disabled then 0.5 else 0
		trigger.Interactable = not disabled
		if disabled then
			close()
		end
	end

	local baseDestroy = handle.destroy
	function handle:destroy()
		close()
		if escapeConn then
			escapeConn:Disconnect()
			escapeConn = nil
		end
		baseDestroy(self)
	end

	return handle
end

return Dropdown
