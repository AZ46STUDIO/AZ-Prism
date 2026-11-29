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
		-- Full tooltip UI ships in Phase 3; storing keeps API stable.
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
		if handle._onDisabled then
			handle:_onDisabled(disabled)
		end
		handle:_applyDisabled()
	end

	function handle:destroy()
		if handle._destroyed then
			return
		end
		handle._destroyed = true
		handle.onChangedSignal:Destroy()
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
	return handle, row, label, control
end

return Base
