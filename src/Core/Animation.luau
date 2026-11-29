--!strict
local TweenService = game:GetService("TweenService")
-- AZ-Prism · Animation
-- Central animation policy: quality tiers, speed, effect strength and
-- reduced-motion. Every visual tween in the library goes through here so the
-- user can dial effects down (or off) globally.
--
-- Quality tiers:
--   "full"    – all tweens at configured speed/strength
--   "reduced" – durations ×0.5, strength capped at 0.35 (or forced by
--               reducedMotion / OS preference)
--   "off"     – end state applied instantly, no tweens created

local Util = require(script.Parent.Util)

export type Quality = "full" | "reduced" | "off"

export type Settings = {
	quality: Quality,
	speed: number, -- 0.5 … 2 playback rate (duration = base / speed)
	strength: number, -- 0 … 1, scales movement distances/overshoots
	reducedMotion: boolean, -- forces at least "reduced"
	soundsEnabled: boolean,
	soundVolume: number, -- 0 … 1
}

export type TweenOptions = {
	duration: number?, -- base seconds before speed scaling
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?,
	delay: number?,
}

local Animation = {}

local settings: Settings = {
	quality = "full",
	speed = 1,
	strength = 1,
	reducedMotion = false,
	soundsEnabled = false,
	soundVolume = 0.5,
}

local changedCallbacks: { (Settings) -> () } = {}

local function notifyChanged()
	for _, cb in ipairs(changedCallbacks) do
		pcall(cb, settings)
	end
end

--// Settings ---------------------------------------------------------------

function Animation.get(): Settings
	return settings
end

function Animation.set(partial: Partial<Settings>)
	for k, v in pairs(partial) do
		(settings :: any)[k] = v
	end
	-- clamp
	settings.speed = Util.clamp(settings.speed, 0.5, 2)
	settings.strength = Util.clamp(settings.strength, 0, 1)
	settings.soundVolume = Util.clamp(settings.soundVolume, 0, 1)
	if settings.quality ~= "full" and settings.quality ~= "reduced" and settings.quality ~= "off" then
		settings.quality = "full"
	end
	notifyChanged()
end

function Animation.onChanged(cb: (Settings) -> ()): () -> ()
	table.insert(changedCallbacks, cb)
	return function()
		Util.removeFromArray(changedCallbacks, cb)
	end
end

--// Effective policy -------------------------------------------------------

function Animation.currentQuality(): Quality
	if settings.reducedMotion and settings.quality == "full" then
		return "reduced"
	end
	return settings.quality
end

-- Base duration in seconds → scaled duration respecting quality + speed.
function Animation.duration(base: number): number
	local q = Animation.currentQuality()
	if q == "off" then
		return 0
	end
	local d = base / Util.clamp(settings.speed, 0.5, 2)
	if q == "reduced" then
		d *= 0.5
	end
	return math.max(d, 0.001)
end

-- Scales a movement distance (px) by effect strength and quality.
function Animation.strengthScale(px: number): number
	local q = Animation.currentQuality()
	if q == "off" then
		return 0
	end
	local s = settings.strength
	if q == "reduced" then
		s = math.min(s, 0.35)
	end
	return px * s
end

--// Tweening ---------------------------------------------------------------

-- True when visual motion is allowed at all.
function Animation.isMotionEnabled(): boolean
	return Animation.currentQuality() ~= "off"
end

-- Creates a tween honouring global settings. Returns nil when quality is
-- "off" (caller must apply the end state itself — see applyInstant).
function Animation.tween(instance: any, props: { [string]: any }, opts: TweenOptions?): Tween?
	if not Animation.isMotionEnabled() then
		return nil
	end
	if TweenService == nil then
		-- Non-Roblox environment (tests): apply end state directly.
		for k, v in pairs(props) do
			(instance :: any)[k] = v
		end
		return nil
	end
	local o = opts or {}
	local base = o.duration or 0.2
	local info = TweenInfo.new(
		Animation.duration(base),
		o.style or Enum.EasingStyle.Quint,
		o.direction or Enum.EasingDirection.Out,
		0,
		false,
		o.delay or 0
	)
	local tween = TweenService:Create(instance, info, props)
	tween:Play()
	return tween
end

-- Applies end state immediately (used when quality is "off" or as the
-- completion state after a cancelled tween).
function Animation.applyInstant(instance: any, props: { [string]: any })
	for k, v in pairs(props) do
		(instance :: any)[k] = v
	end
end

-- Tween helper that always resolves (returns via callback), handling the
-- "off" case so callers don't branch.
function Animation.to(instance: any, props: { [string]: any }, opts: TweenOptions?, onDone: (() -> ())?)
	local tween = Animation.tween(instance, props, opts)
	if tween then
		if onDone then
			tween.Completed:Connect(function()
				onDone()
			end)
		end
	else
		Animation.applyInstant(instance, props)
		if onDone then
			onDone()
		end
	end
	return tween
end

--// Sound ------------------------------------------------------------------

--// Convenience setters (used by AZPrism public API) ------------------------

function Animation.setQuality(quality: Quality)
	Animation.set({ quality = quality })
end

function Animation.getQuality(): Quality
	return Animation.get().quality
end

function Animation.setReducedMotion(enabled: boolean)
	Animation.set({ reducedMotion = enabled })
end

function Animation.setSpeed(speed: number)
	Animation.set({ speed = speed })
end

function Animation.getSpeed(): number
	return Animation.get().speed
end

-- Plays a UI sound through SoundService when sounds are enabled.
-- `assetId` must be an id usable in the current experience (documented limit:
-- no cross-experience audio guarantee).
function Animation.playSound(assetId: string | number, volume: number?)
	if not settings.soundsEnabled or settings.soundVolume <= 0 then
		return nil
	end
	if SoundService == nil then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxassetid://" .. tostring(assetId)
	sound.Volume = settings.soundVolume * (volume or 1)
	sound.Parent = SoundService
	sound:Play()
	game:GetService("Debris"):AddItem(sound, 4)
	return sound
end

return Animation
