--!strict
-- Optional local audio player. Only use assets permitted in your experience.
-- Never starts playback until play() is explicitly called.
local AZotify = {}

local function assetId(value: any): string?
	local text = tostring(value or ""):match("^%s*(.-)%s*$")
	local digits = text:match("^(%d+)$") or text:match("^rbxassetid://(%d+)$")
	if not digits or tonumber(digits) == 0 then return nil end
	return "rbxassetid://" .. digits
end
AZotify.assetId = assetId

function AZotify.new(opts: any?): any
	opts = opts or {}
	local sound = opts.sound
	local ownsSound = sound == nil
	if not sound then
		sound = Instance.new("Sound")
		sound.Name = "AZotify"
		sound.Parent = game:GetService("SoundService")
	end
	local self: any = {
		sound = sound, tracks = {}, index = 0, favorites = {},
		repeatMode = "off", shuffle = false, destroyed = false, paused = false,
	}
	local connection: any = nil

	function self:add(id: any, title: string?): (boolean, string?)
		if self.destroyed then return false, "Player wurde geschlossen." end
		local normalized = assetId(id)
		if not normalized then return false, "Ungültige Roblox-Audio-ID." end
		table.insert(self.tracks, { id = normalized, title = title or normalized })
		if self.index == 0 then self.index = 1 end
		return true, nil
	end
	function self:play(index: number?): (boolean, string?)
		if self.destroyed then return false, "Player wurde geschlossen." end
		local i = index or self.index
		if type(i) ~= "number" or i % 1 ~= 0 or not self.tracks[i] then
			return false, "Kein Titel ausgewählt."
		end
		local track = self.tracks[i]
		local ok, err = pcall(function()
			if self.index ~= i or sound.SoundId ~= track.id then
				sound:Stop()
				self.paused = false
				sound.SoundId = track.id
			end
			self.index = i
			if self.paused and sound.SoundId == track.id and type(sound.Resume) == "function" then
				sound:Resume()
			else
				sound:Play()
			end
			self.paused = false
		end)
		return ok, if ok then nil else tostring(err)
	end
	function self:pause(): (boolean, string?)
		if self.destroyed then return false, "Player wurde geschlossen." end
		local ok, err = pcall(function() sound:Pause(); self.paused = true end)
		return ok, if ok then nil else tostring(err)
	end
	function self:next(): (boolean, string?)
		local count = #self.tracks
		if count == 0 then return false, "Playlist ist leer." end
		local i = self.index + 1
		if self.shuffle and count > 1 then
			i = math.random(1, count - 1)
			if i >= self.index then i += 1 end
		elseif i > count then
			i = 1
		end
		return self:play(i)
	end
	function self:previous(): (boolean, string?)
		if #self.tracks == 0 then return false, "Playlist ist leer." end
		return self:play(if self.index <= 1 then #self.tracks else self.index - 1)
	end
	function self:setVolume(value: number)
		if not self.destroyed and type(value) == "number" and value == value then
			sound.Volume = math.clamp(value, 0, 1)
		end
	end
	function self:seek(seconds: number): boolean
		if self.destroyed or type(seconds) ~= "number" or seconds ~= seconds then return false end
		local duration = sound.TimeLength or 0
		if duration <= 0 then return false end
		sound.TimePosition = math.clamp(seconds, 0, duration)
		return true
	end
	function self:getProgress(): (number, number)
		if self.destroyed then return 0, 0 end
		return sound.TimePosition or 0, sound.TimeLength or 0
	end
	function self:setFavorite(id: any, favorite: boolean): boolean
		local normalized = assetId(id)
		if not normalized or self.destroyed then return false end
		self.favorites[normalized] = if favorite then true else nil
		return true
	end
	function self:setRepeat(mode: string): boolean
		if mode ~= "off" and mode ~= "one" and mode ~= "all" then return false end
		self.repeatMode = mode
		return true
	end
	function self:destroy()
		if self.destroyed then return end
		self.destroyed = true
		if connection then connection:Disconnect() end
		pcall(function() sound:Stop() end)
		if ownsSound then sound:Destroy() end
	end
	if sound.Ended then
		connection = sound.Ended:Connect(function()
			if self.destroyed then return end
			if self.repeatMode == "one" then
				self:play(self.index)
			elseif self.shuffle or self.index < #self.tracks or self.repeatMode == "all" then
				self:next()
			end
		end)
	end
	return self
end

-- Small optional tab; errors are surfaced through the supplied notification callback.
function AZotify.build(win: any, player: any, notify: ((string) -> ())?): any
	local function report(ok: boolean, err: string?)
		if not ok and notify then notify(err or "Audiofehler") end
	end
	local tab = win:addTab({ id = "azotify", label = "AZotify", icon = "music.play" })
	local group = tab:addGroup({ id = "player", title = "Audio", description = "Nur erlaubte Roblox-Audio-IDs; kein Autoplay." })
	local field = group:addInput({ id = "audioId", label = "Audio-ID", default = "", allowEmpty = true })
	local labels: { string } = {}
	local selectedIndex = player.index
	local function makeLabels()
		labels = {}
		for i, track in ipairs(player.tracks) do
			table.insert(labels, tostring(i) .. ". " .. track.title)
		end
		return labels
	end
	local playlist = group:addDropdown({ id = "audioPlaylist", label = "Playlist", options = makeLabels(), callback = function(value)
		for i, label in ipairs(labels) do
			if label == value then selectedIndex = i; break end
		end
	end })
	group:addButton({ id = "audioAdd", label = "Zur Playlist hinzufügen", callback = function()
		local ok, err = player:add(field:getValue())
		report(ok, err)
		if ok then
			if selectedIndex == 0 then selectedIndex = player.index end
			playlist:setOptions(makeLabels())
		end
	end })
	group:addButton({ id = "audioPlay", label = "Abspielen", callback = function() report(player:play(selectedIndex)) end })
	group:addButton({ id = "audioPause", label = "Pausieren", callback = function() report(player:pause()) end })
	group:addButton({ id = "audioPrevious", label = "Zurück", callback = function()
		local ok, err = player:previous(); report(ok, err)
		if ok then selectedIndex = player.index; playlist:setValue(labels[selectedIndex]) end
	end })
	group:addButton({ id = "audioNext", label = "Weiter", callback = function()
		local ok, err = player:next(); report(ok, err)
		if ok then selectedIndex = player.index; playlist:setValue(labels[selectedIndex]) end
	end })
	group:addButton({ id = "audioFavorite", label = "Favorit umschalten", callback = function()
		local track = player.tracks[selectedIndex]
		if not track then report(false, "Kein Titel ausgewählt."); return end
		player:setFavorite(track.id, not player.favorites[track.id])
	end })
	local progress = group:addProgress({ id = "audioProgress", label = "Fortschritt", value = 0, max = 1, showValue = true })
	group:addButton({ id = "audioRefreshProgress", label = "Fortschritt aktualisieren", callback = function()
		local position, duration = player:getProgress()
		progress:setValue(if duration > 0 then position / duration else 0)
	end })
	group:addSlider({ id = "audioVolume", label = "Lautstärke", min = 0, max = 1, default = 0.5, rounding = 2, callback = function(v) player:setVolume(v) end })
	group:addToggle({ id = "audioShuffle", label = "Zufall", callback = function(v) player.shuffle = v end })
	group:addSegmented({ id = "audioRepeat", label = "Wiederholen", options = { "off", "one", "all" }, default = "off", callback = function(v) player:setRepeat(v) end })
	return tab
end
return AZotify
