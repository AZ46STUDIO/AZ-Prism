--!strict
local UserInputService = game:GetService("UserInputService")
-- AZ-Prism · UI/Dialog
-- Modal confirmation dialogs (incl. critical actions).
--
-- Dialog.open{
--   title = string, body = string?,
--   buttons = { { label, style = "primary"|"danger"|"ghost", callback? } },
--   critical = boolean?,  -- red accent + warning icon treatment
--   onClose?(),           -- Escape / window destroy
-- } -> handle { close() }
--
-- Only one dialog is open at a time (opening another closes the previous).
-- Escape cancels (fires onClose, no button callbacks). Enter activates the
-- primary (last non-ghost) button.

local Style = require(script.Parent.Style)
local Animation = require(script.Parent.Parent.Core.Animation)

local Dialog = {}

local active: any = nil

-- Window accessor is injected by src/init (avoids a require cycle).
local getWindowFn: (() -> any?)? = nil

function Dialog._bind(getWindow: () -> any?)
	getWindowFn = getWindow
end

local function getOverlay(): (any?, any?)
	if not getWindowFn then
		return nil, nil
	end
	local win = getWindowFn()
	if not win or not win.overlay then
		return nil, nil
	end
	return win.overlay, win
end

function Dialog.isOpen(): boolean
	return active ~= nil
end

function Dialog.close()
	if not active then
		return
	end
	local d = active
	active = nil
	if d.conn then
		d.conn:Disconnect()
		d.conn = nil
	end
	if d.escapeConn then
		d.escapeConn:Disconnect()
		d.escapeConn = nil
	end
	if d.gui and not d.gui.Parent then
		return
	end
	if d.gui then
		Style.unregister(d.ctx, d.gui)
		for _, child in ipairs(d.gui:GetDescendants()) do
			Style.unregister(d.ctx, child)
		end
		d.gui:Destroy()
	end
	if d.onClose then
		task.spawn(d.onClose)
	end
end

-- cfg: see module header
function Dialog.open(cfg: any): any?
	local overlay, win = getOverlay()
	if not overlay then
		return nil
	end
	Dialog.close()

	local ctx = (win :: any).ctx or { theme = nil, registry = {}, connections = {}, instances = {}, onDestroy = {} }
	local critical = cfg.critical == true
	local buttons = cfg.buttons or { { label = "OK", style = "primary" } }

	local gui = Instance.new("Frame")
	gui.Name = "azprism-dialog"
	gui.BackgroundColor3 = Color3.fromRGB(10, 11, 13)
	gui.BackgroundTransparency = 0.45
	gui.BorderSizePixel = 0
	gui.Size = UDim2.fromScale(1, 1)
	gui.ZIndex = 80

	local panel = Instance.new("CanvasGroup")
	panel.Name = "panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.BackgroundColor3 = Color3.fromRGB(23, 26, 31)
	panel.BorderSizePixel = 0
	panel.Size = UDim2.fromOffset(380, 0) -- height measured below
	panel.ZIndex = 81
	Style.register(ctx, panel, { BackgroundColor3 = "bg.surface" })
	local pCorner = Instance.new("UICorner")
	pCorner.CornerRadius = UDim.new(0, 10)
	pCorner.Parent = panel
	local pStroke = Instance.new("UIStroke")
	pStroke.Thickness = 1
	pStroke.Color = if critical then Color3.fromRGB(229, 100, 92) else Color3.fromRGB(54, 60, 70)
	pStroke.Parent = panel

	-- title
	local title = Instance.new("TextLabel")
	title.Name = "title"
	title.BackgroundTransparency = 1
	title.BorderSizePixel = 0
	title.Font = Enum.Font.GothamSemibold
	title.TextSize = 16
	title.TextColor3 = if critical then Color3.fromRGB(229, 100, 92) else Color3.fromRGB(233, 236, 241)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = cfg.title or "Bestätigen"
	title.Position = UDim2.fromOffset(20, 18)
	title.Size = UDim2.new(1, -40, 0, 22)
	title.ZIndex = 82
	title.Parent = panel

	-- body
	local body = Instance.new("TextLabel")
	body.Name = "body"
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.Font = Enum.Font.GothamMedium
	body.TextSize = 14
	body.TextColor3 = Color3.fromRGB(166, 173, 184)
	body.TextXAlignment = Enum.TextXAlignment.Left
	body.TextYAlignment = Enum.TextYAlignment.Top
	body.TextWrapped = true
	body.Text = cfg.body or ""
	body.Position = UDim2.fromOffset(20, 48)
	body.Size = UDim2.new(1, -40, 0, 0) -- auto below
	body.ZIndex = 82
	Style.register(ctx, body, {
		TextColor3 = "text.secondary",
		Font = "font.body",
	})
	body.Parent = panel

	-- measure body height (TextBounds available in stubs)
	local bodyText = cfg.body or ""
	local approxLines = math.max(1, math.ceil(#bodyText / 46))
	local bodyH = math.min(approxLines * 20, 160)
	if bodyText == "" then
		bodyH = 0
		body.Visible = false
	end
	body.Size = UDim2.new(1, -40, 0, bodyH)

	local buttonsY = 48 + bodyH + 18
	local buttonH = 34
	local totalH = buttonsY + buttonH + 18
	panel.Size = UDim2.fromOffset(380, totalH)

	-- buttons (right-aligned, reverse order so primary is rightmost)
	local xCursor = 380 - 20
	local primaryBtn: TextButton? = nil
	for i = #buttons, 1, -1 do
		local b = buttons[i]
		local w = math.max(96, 16 + #b.label * 8)
		xCursor -= w
		local btn = Instance.new("TextButton")
		btn.Name = "btn-" .. i
		btn.AutoButtonColor = false
		btn.BorderSizePixel = 0
		btn.Font = Enum.Font.GothamMedium
		btn.TextSize = 14
		btn.Text = b.label
		btn.Size = UDim2.fromOffset(w, buttonH)
		btn.Position = UDim2.fromOffset(xCursor, buttonsY)
		btn.ZIndex = 82
		btn.Selectable = true

		local style = b.style or (if i == #buttons then "primary" else "ghost")
		if style == "primary" then
			btn.BackgroundColor3 = Color3.fromRGB(124, 147, 255)
			btn.TextColor3 = Color3.fromRGB(14, 17, 22)
			primaryBtn = btn
		elseif style == "danger" then
			btn.BackgroundColor3 = Color3.fromRGB(229, 100, 92)
			btn.TextColor3 = Color3.fromRGB(255, 255, 255)
			primaryBtn = btn
		else
			btn.BackgroundColor3 = Color3.fromRGB(32, 36, 43)
			btn.TextColor3 = Color3.fromRGB(166, 173, 184)
			Style.register(ctx, btn, { BackgroundColor3 = "bg.elevated" })
		end
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 6)
		c.Parent = btn

		btn.MouseButton1Click:Connect(function()
			Dialog.close()
			if b.callback then
				task.spawn(b.callback)
			end
		end)
		btn.Parent = panel
		xCursor -= 8
	end

	panel.Parent = gui
	gui.Parent = overlay

	local d = {
		gui = gui,
		ctx = ctx,
		onClose = cfg.onClose,
		conn = nil,
		escapeConn = nil,
	}
	active = d

	-- animate in
	Animation.to(panel, { GroupTransparency = 0 }, { duration = 0.15 })

	d.escapeConn = UserInputService.InputBegan:Connect(function(input, processed)
		if processed or active ~= d then
			return
		end
		if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.Escape then
			Dialog.close() -- cancel: onClose only, no button callback
		elseif input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.Return then
			local target = primaryBtn
			if target then
				Dialog.close()
				-- fire the primary button's callback
				for i, b in ipairs(buttons) do
					local styleName = b.style or (if i == #buttons then "primary" else "ghost")
					if styleName == "primary" or styleName == "danger" then
						if b.callback then
							task.spawn(b.callback)
						end
						break
					end
				end
			end
		end
	end)

	return {
		close = function()
			if active == d then
				Dialog.close()
			end
		end,
		isOpen = function()
			return active == d
		end,
	}
end

--- Convenience: confirm dialog returning a boolean via callback.
function Dialog.confirm(title: string, body: string, onConfirm: () -> (), opts: any?)
	opts = opts or {}
	return Dialog.open({
		title = title,
		body = body,
		critical = opts.critical,
		buttons = {
			{ label = opts.cancelLabel or "Abbrechen", style = "ghost" },
			{ label = opts.confirmLabel or "Bestätigen", style = if opts.critical then "danger" else "primary", callback = onConfirm },
		},
	})
end

return Dialog
