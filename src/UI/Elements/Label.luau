--!strict
-- AZ-Prism · UI/Elements/Label
-- Simple text element (supports wrapping). Full-width.

local Base = require(script.Parent._Base)

local Label = {}

-- cfg: { id?, label|text, wrap?, muted?, order?, visible? }
function Label.create(ctx: any, group: any, cfg: any): any
	local wrap = cfg.wrap == true
	local initial = cfg.text or cfg.label or ""

	-- Base stacked row gives us a top label + empty control slot; we repurpose
	-- the top label as the (possibly wrapping) content text.
	local handle, row, label = Base.create(ctx, group, cfg, "Label", {
		stacked = true,
		height = if wrap then 24 else 20,
	})
	label.Text = initial
	label.TextWrapped = wrap
	label.TextTruncate = if wrap then Enum.TextTruncate.None else Enum.TextTruncate.AtEnd
	if cfg.muted then
		label.TextTransparency = 0.15
	end
	if wrap then
		label.Size = UDim2.new(1, 0, 0, 0)
		label.AutomaticSize = Enum.AutomaticSize.Y
		row.Size = UDim2.new(1, 0, 0, 0)
		row.AutomaticSize = Enum.AutomaticSize.Y
	end
	handle.control.Visible = false

	function handle:setValue(t: string)
		label.Text = tostring(t)
		if wrap then
			task.defer(function()
				if not handle._destroyed then
					group.content.Size = UDim2.new(1, 0, 0, group:_measureHeight())
				end
			end)
		end
	end

	function handle:getValue(): string
		return label.Text
	end

	function handle:_onDisabled(disabled: boolean)
		label.TextTransparency = if disabled then 0.5 elseif cfg.muted then 0.15 else 0
	end

	return handle
end

return Label
