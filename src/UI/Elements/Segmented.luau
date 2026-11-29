--!strict
-- AZ-Prism · UI/Elements/Segmented
-- Multi-state switch (segmented control):2..N exclusive options.
--
-- cfg: { id?, label, options: { string | {value, label} }, default?,
--        callback?, order?, disabled?, visible?, tooltip? }
-- getValue() -> value; setValue(v) silent.

local Base = require(script.Parent._Base)
local Style = require(script.Parent.Parent.Style)

local Segmented = {}

local function normalize(options: any): { { value: any, label: string } }
	local out = {}
	for _, opt in ipairs(options or {}) do
		if type(opt) == "table" then
			table.insert(out, { value = opt.value, label = tostring(opt.label or opt.value) })
		else
			table.insert(out, { value = opt, label = tostring(opt) })
		end
	end
	return out
end

-- cfg: see header
function Segmented.create(ctx: any, group: any, cfg: any): any
	local opts = normalize(cfg.options)
	local handle, row, _label, control = Base.create(ctx, group, cfg, "Segmented", {
		stacked = false,
		height = 34,
	})

	local value = cfg.default
	if value == nil and opts[1] then
		value = opts[1].value
	end

	local container = Instance.new("Frame")
	container.Name = "segments"
	container.BackgroundColor3 = Color3.fromRGB(21, 24, 29)
	container.BorderSizePixel = 0
	container.Size = UDim2.fromScale(1, 1)
	Style.register(ctx, container, { BackgroundColor3 = "bg.input" })
	local cCorner = Instance.new("UICorner")
	cCorner.CornerRadius = UDim.new(0, 6)
	cCorner.Parent = container

	local buttons: { [any]: TextButton } = {}
	local labels: { [any]: TextLabel } = {}

	local function refresh()
		for i, opt in ipairs(opts) do
			local btn = buttons[opt.value]
			local lbl = labels[opt.value]
			if btn and lbl then
				local selected = opt.value == value
				btn.BackgroundColor3 = if selected then Color3.fromRGB(124, 147, 255) else Color3.new(0, 0, 0)
				btn.BackgroundTransparency = if selected then 0 else 1
				lbl.TextColor3 = if selected then Color3.fromRGB(14, 17, 22) else Color3.fromRGB(166, 173, 184)
				lbl.Font = if selected then Enum.Font.GothamSemibold else Enum.Font.GothamMedium
			end
		end
	end

	local n = math.max(1, #opts)
	local segW = 1 / n
	for i, opt in ipairs(opts) do
		local btn = Instance.new("TextButton")
		btn.Name = "seg-" .. i
		btn.AutoButtonColor = false
		btn.BackgroundTransparency = 1
		btn.BackgroundColor3 = Color3.new(0, 0, 0)
		btn.BorderSizePixel = 0
		btn.Text = ""
		btn.Selectable = true
		btn.Size = UDim2.fromScale(segW, 1)
		btn.Position = UDim2.fromScale((i - 1) * segW, 0)
		btn.ZIndex = 2

		local lbl = Instance.new("TextLabel")
		lbl.Name = "text"
		lbl.BackgroundTransparency = 1
		lbl.BorderSizePixel = 0
		lbl.Font = Enum.Font.GothamMedium
		lbl.TextSize = 12
		lbl.Text = opt.label
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.ZIndex = 3
		lbl.Parent = btn
		labels[opt.value] = lbl

		local bCorner = Instance.new("UICorner")
		bCorner.CornerRadius = UDim.new(0, 5)
		bCorner.Parent = btn

		btn.MouseButton1Click:Connect(function()
			if handle.disabled or handle._destroyed or value == opt.value then
				return
			end
			value = opt.value
			refresh()
			handle:fireChanged(value)
		end)

		btn.Parent = container
		buttons[opt.value] = btn
	end

	container.Parent = control
	refresh()

	function handle:getValue(): any
		return value
	end

	function handle:setValue(v: any)
		for _, opt in ipairs(opts) do
			if opt.value == v then
				if value ~= v then
					value = v
					refresh()
				end
				return
			end
		end
	end

	function handle:_onDisabled(disabled: boolean)
		for _, btn in pairs(buttons) do
			btn.Interactable = not disabled
		end
		for _, lbl in pairs(labels) do
			lbl.TextTransparency = if disabled then 0.5 else 0
		end
	end

	return handle
end

return Segmented
