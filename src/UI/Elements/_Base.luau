--!strict
-- AZ-Prism · UI/Elements/_Base
-- Shared scaffolding for all elements: row creation, label/disabled/visible
-- state, change signals, destroy cascade.

local Style = require(script.Parent.Parent.Style)
local Signal = require(script.Parent.Parent.Parent.Core.Signal)

export type BaseHandle = {
	id: string,
	type: string,
	row: Frame,
	label: TextLabel,
	control: Frame,
	ctx: Style.Ctx,
	group: any,
	disabled: boolean,
	visible: boolean,
	_destroyed: boolean,
	onChangedSignal: Signal.Signal<any>,

	setLabel: (self: any, text: string) -> (),
	setDisabled: (self: any, disabled: boolean) -> (),
	setVisible: (self: any, visible: boolean) -> (),
	setTooltip: (self: any, text: string?) -> (),
	onChanged: (self: any, cb: (any) -> ()) -> (),
	fireChanged: (self: any, value: any) -> (),
	destroy: (self: any) -> (),
	_applyDisabled: (self: any) -> (),
}

local Tooltip = require(script.Parent.Parent.Tooltip)

local Base = {}

-- Creates the base handle + standard row (inline layout by default).
-- `labelWidth` default 0.55; pass nil + `stacked = true` for full-width rows.
function Base.create(ctx: Style.Ctx, group: any, cfg: any, typeName: string, opts: any?): (BaseHandle, Frame, TextLabel, Frame)
	opts = opts or {}
	local id = cfg.id or (typeName .. "_" .. tostring(#group.elements + 1))
	local stacked = opts.stacked == true
	local labelWidth = opts.labelWidth or 0.55

	local order = cfg.order or ((group._nextOrder or 0) + 1)
	group._nextOrder = order

	local row: Frame
	local label: TextLabel
	local control: Frame

	if stacked then
		row = Instance.new("Frame")
		row.Name = "row:" .. id
		row.BackgroundTransparency = 1
		row.BorderSizePixel = 0
		row.Size = UDim2.new(1, 0, 0, opts.height or 54)
		row.LayoutOrder = order
		row.Parent = group.content

		label = Style.label(ctx, {
			name = "row-label",
			text = cfg.label or "",
			size = UDim2.new(1, 0, 0, 18),
			color = "text.primary",
			font = "font.label",
			textSize = "size.textLabel",
			parent = row,
		})

		control = Instance.new("Frame")
		control.Name = "row-control"
		control.BackgroundTransparency = 1
		control.BorderSizePixel = 0
		control.Position = UDim2.fromOffset(0, 24)
		control.Size = UDim2.new(1, 0, 0, (opts.height or 54) - 24)
		control.Parent = row
	else
		row = Instance.new("Frame")
		row.Name = "row:" .. id
		row.BackgroundTransparency = 1
		row.BorderSizePixel = 0
		row.Size = UDim2.new(1, 0, 0, opts.height or 30)
		row.LayoutOrder = order
		row.Parent = group.content

		label = Style.label(ctx, {
			name = "row-label",
			text = cfg.label or "",
			size = UDim2.new(labelWidth, -6, 1, 0),
			color = "text.primary",
			font = "font.label",
			textSize = "size.textLabel",
			parent = row,
		})

		control = Instance.new("Frame")
		control.Name = "row-control"
		control.BackgroundTransparency = 1
		control.BorderSizePixel = 0
		control.AnchorPoint = Vector2.new(1, 0.5)
		control.Position = UDim2.fromScale(1, 0.5)
		control.Size = UDim2.new(1 - labelWidth, 0, 1, 0)
		control.Parent = row
	end

	local handle: any = {
		id = id,
		type = typeName,
		sensitive = cfg.password == true or cfg.sensitive == true,
		persist = cfg.persist ~= false and (typeName ~= "Input" or cfg.persist == true),
		row = row,
		label = label,
		control = control,
		ctx = ctx,
		group = group,
		disabled = cfg.disabled == true,
		visible = cfg.visible ~= false,
		_destroyed = false,
		onChangedSignal = Signal.new(),
		tooltip = cfg.tooltip,
		_default = cfg.default,
		_dependsOn = if type(cfg.dependsOn) == "table" then cfg.dependsOn else nil,
	}

	function handle:setLabel(text: string)
		label.Text = text
	end

	function handle:setVisible(visible: boolean)
		handle.visible = visible
		row.Visible = visible
		if group and group.content and not group._destroyed then
			task.defer(function()
				if not group._destroyed and not handle._destroyed then
					group.content.Size = UDim2.new(1, 0, 0, group:_measureHeight())
				end
			end)
		end
	end

	function handle:setTooltip(text: string?)
		handle.tooltip = text
		if text and text ~= "" and not handle._destroyed then
			Tooltip.attach(row, text, ctx)
		else
			Tooltip.detach(row)
		end
	end

	--- Restores the construction default (user action → fires callback).
	function handle:reset()
		if handle._destroyed then
			return
		end
		local d = handle._default
		if d == nil then
			return
		end
		if handle.setValue then
			handle:setValue(d)
		end
		handle:fireChanged(if handle.getValue then handle:getValue() else d)
	end

	function handle:onChanged(cb: (any) -> ())
		handle.onChangedSignal:Connect(cb)
	end

	function handle:fireChanged(value: any)
		if handle._destroyed then
			return
		end
		handle.onChangedSignal:Fire(value)
		local cb = cfg.Callback or cfg.callback
		if cb then
			local Util = require(script.Parent.Parent.Parent.Core.Util)
			Util.safeCallback(cb, nil, value)
		end
		if group and group._evalDependencies and not group._destroyed then
			group:_evalDependencies()
		end
	end

	function handle:_applyDisabled()
		-- Concrete elements override _onDisabled for custom visuals; the base
		-- only marks the state. Row background stays transparent either way.
		if handle._onDisabled then
			handle:_onDisabled(handle.disabled)
		end
	end

	function handle:setDisabled(disabled: boolean)
		if handle._destroyed or handle.disabled == disabled then
			return
		end
		handle.disabled = disabled
		handle:_applyDisabled() -- calls _onDisabled exactly once
	end

	function handle:destroy()
		if handle._destroyed then
			return
		end
		handle._destroyed = true
		handle.onChangedSignal:Destroy()
		Tooltip.detach(row)
		Style.unregister(ctx, row)
		for _, child in ipairs(row:GetDescendants()) do
			Style.unregister(ctx, child)
		end
		-- remove from group registry
		if group and group.elements then
			for i, el in ipairs(group.elements) do
				if el == handle then
					table.remove(group.elements, i)
					break
				end
			end
		end
		row:Destroy()
		if group and not group._destroyed then
			task.defer(function()
				if not group._destroyed then
					group.content.Size = UDim2.new(1, 0, 0, group:_measureHeight())
				end
			end)
		end
	end

	-- initial states
	if handle.disabled then
		handle:_applyDisabled()
	end
	if not handle.visible then
		row.Visible = false
	end

	group:_registerElement(handle)
	if cfg.tooltip and cfg.tooltip ~= "" then
		handle:setTooltip(cfg.tooltip)
	end

	-- resettable: small ↺ button next to the label (inline rows)
	if cfg.resettable then
		local rb = Instance.new("TextButton")
		rb.Name = "reset"
		rb.AutoButtonColor = false
		rb.BackgroundTransparency = 1
		rb.BorderSizePixel = 0
		rb.Font = Enum.Font.GothamMedium
		rb.TextSize = 13
		rb.Text = "↺"
		rb.TextColor3 = Color3.fromRGB(118, 126, 138)
		rb.Selectable = true
		rb.Size = UDim2.fromOffset(18, 18)
		rb.Position = UDim2.new(1, -22, 0, 2)
		rb.ZIndex = 3
		rb.MouseEnter:Connect(function()
			rb.TextColor3 = Color3.fromRGB(233, 236, 241)
		end)
		rb.MouseLeave:Connect(function()
			rb.TextColor3 = Color3.fromRGB(118, 126, 138)
		end)
		rb.MouseButton1Click:Connect(function()
			if not handle._destroyed and not handle.disabled then
				handle:reset()
			end
		end)
		rb.Parent = label
		handle._resetBtn = rb
	end

	return handle, row, label, control
end

return Base
