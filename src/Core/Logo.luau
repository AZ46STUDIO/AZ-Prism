--!strict
local TweenService = game:GetService("TweenService")
-- AZ-Prism · Logo
-- The AZ-Prism mark is drawn entirely from GUI primitives (frames, strokes,
-- gradients) — no image asset is required. Optional subtle beam pulse honours
-- the global Animation policy (can be disabled / reduced / off).
--
-- Mark: an outlined prism (triangle) with an incoming light beam on the left
-- and a restrained spectral fan leaving on the right.

local Animation = require(script.Parent.Animation)

export type LogoOptions = {
	size: number?, -- height of the mark in px (default 18)
	wordmark: boolean?, -- show "AZ-PRISM" text next to the mark
	accent: Color3?, -- beam/accent color (default periwinkle)
	textColor: Color3?,
	pulse: boolean?, -- enable the gentle beam pulse (default true)
}

export type LogoHandle = {
	frame: Frame,
	setAccent: (self: LogoHandle, color: Color3) -> (),
	setWordmark: (self: LogoHandle, text: string?) -> (),
	setPulse: (self: LogoHandle, enabled: boolean) -> (),
	destroy: (self: LogoHandle) -> (),
}

local Logo = {}

local function line(
	parent: Instance,
	x1: number,
	y1: number,
	x2: number,
	y2: number,
	thickness: number,
	color: Color3,
	name: string
): Frame
	local dx = x2 - x1
	local dy = y2 - y1
	local len = math.sqrt(dx * dx + dy * dy)
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale((x1 + x2) / 2, (y1 + y2) / 2)
	f.Size = UDim2.fromOffset(math.max(len, 1), thickness)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Rotation = math.deg(math.atan2(dy, dx))
	f.Parent = parent
	return f
end

-- Creates a logo instance. The caller parents `handle.frame`.
function Logo.create(opts: LogoOptions?): LogoHandle
	local o = opts or {}
	local size = o.size or 18
	local accent = o.accent or Color3.fromRGB(124, 147, 255)
	local textColor = o.textColor or Color3.fromRGB(233, 236, 241)
	local pulseEnabled = if o.pulse == nil then true else o.pulse

	-- Geometry (0..1 space inside the square mark box)
	local A = { 0.5, 0.14 } -- top
	local B = { 0.12, 0.84 } -- bottom-left
	local C = { 0.88, 0.84 } -- bottom-right

	local frame = Instance.new("Frame")
	frame.Name = "AZPrismLogo"
	frame.Size = UDim2.fromOffset(size * (o.wordmark and 4.6 or 1), size)
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0

	-- Mark box (square on the left)
	local mark = Instance.new("Frame")
	mark.Name = "mark"
	mark.Size = UDim2.fromOffset(size, size)
	mark.BackgroundTransparency = 1
	mark.BorderSizePixel = 0
	mark.ClipsDescendants = false
	mark.Parent = frame

	local thickness = math.max(1.4, size * 0.09)

	-- Prism outline
	line(mark, A[1], A[2], B[1], B[2], thickness, textColor, "edge-l")
	line(mark, B[1], B[2], C[1], C[2], thickness, textColor, "edge-b")
	line(mark, C[1], C[2], A[1], A[2], thickness, textColor, "edge-r")

	-- Incoming beam (horizontal, hits left edge midpoint)
	local leftMid = { (A[1] + B[1]) / 2, (A[2] + B[2]) / 2 }
	local beam = line(mark, 0.0, leftMid[2] - 0.06, leftMid[1], leftMid[2], thickness, accent, "beam")
	beam.BackgroundTransparency = 0.25

	-- Spectral fan leaving the right edge
	local rightMid = { (A[1] + C[1]) / 2, (A[2] + C[2]) / 2 }
	local spectrumColors = {
		Color3.fromRGB(229, 100, 92), -- soft red
		Color3.fromRGB(224, 166, 60), -- soft amber
		Color3.fromRGB(79, 191, 139), -- soft green
		accent, -- blue/accent
	}
	local fanTargets = { { 1.0, 0.30 }, { 1.0, 0.44 }, { 1.0, 0.58 }, { 1.0, 0.72 } }
	for i, target in ipairs(fanTargets) do
		local ray = line(mark, rightMid[1], rightMid[2], target[1], target[2], math.max(1, thickness * 0.75), spectrumColors[i], "ray-" .. i)
		ray.BackgroundTransparency = 0.35
	end

	-- Wordmark
	local word: TextLabel? = nil
	if o.wordmark then
		local label = Instance.new("TextLabel")
		label.Name = "wordmark"
		label.BackgroundTransparency = 1
		label.Size = UDim2.new(1, -size - 6, 1, 0)
		label.Position = UDim2.fromOffset(size + 6, 0)
		label.Font = Enum.Font.GothamSemibold
		label.Text = "AZ-PRISM"
		label.TextSize = math.floor(size * 0.72)
		label.TextColor3 = textColor
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextYAlignment = Enum.TextYAlignment.Center
		label.Parent = frame
		word = label
	end

	--// Optional pulse (beam brightness) -----------------------------------
	local pulseConn: RBXScriptConnection? = nil
	local pulseTween: Tween? = nil

	local function stopPulse()
		if pulseConn then
			pulseConn:Disconnect()
			pulseConn = nil
		end
		if pulseTween then
			pulseTween:Cancel()
			pulseTween = nil
		end
		beam.BackgroundTransparency = 0.25
	end

	local function startPulse()
		stopPulse()
		if not pulseEnabled then
			return
		end
		if not Animation.isMotionEnabled() then
			return
		end
		if TweenService == nil then
			return
		end
		local info = TweenInfo.new(2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, false)
		pulseTween = TweenService:Create(beam, info, { BackgroundTransparency = 0.05 })
		pulseTween:Play()
	end

	if pulseEnabled then
		startPulse()
	end

	local handle: any = {
		frame = frame,
	}

	function handle.setAccent(color: Color3)
		accent = color
		beam.BackgroundColor3 = color
		local ray = mark:FindFirstChild("ray-4")
		if ray then
			ray.BackgroundColor3 = color
		end
	end

	function handle.setWordmark(text: string?)
		if word then
			if text == nil then
				word.Visible = false
			else
				word.Visible = true
				word.Text = text
			end
		end
	end

	function handle.setPulse(enabled: boolean)
		pulseEnabled = enabled
		if enabled then
			startPulse()
		else
			stopPulse()
		end
	end

	function handle.destroy()
		stopPulse()
		frame:Destroy()
	end

	return handle :: LogoHandle
end

-- Alias: both create() and new() work (call-site consistency)
Logo.new = Logo.create

return Logo
