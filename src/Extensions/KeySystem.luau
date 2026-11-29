--!strict
-- Client-side UI and adapter only: this is NOT an authorization boundary.
-- The application server must authorize every protected operation itself.
local KeySystem = {}

function KeySystem.new(verify: (string) -> any): any
	assert(type(verify) == "function", "verify adapter required")
	local self: any = { busy = false, destroyed = false }
	function self:submit(key: string): (boolean, string?)
		if self.destroyed then return false, "Geschlossen." end
		if self.busy then return false, "Prüfung läuft bereits." end
		if type(key) ~= "string" or key:match("^%s*$") then return false, "Key eingeben." end
		self.busy = true
		local ok, result = pcall(verify, key)
		self.busy = false
		if not ok then return false, "Prüfserver nicht erreichbar." end
		if self.destroyed then return false, "Geschlossen." end
		if type(result) ~= "table" or result.ok ~= true then
			return false, "Key abgelehnt oder Antwort ungültig."
		end
		return true, nil
	end
	function self:destroy() self.destroyed = true end
	return self
end

function KeySystem.build(win: any, controller: any, onResult: ((boolean, string?) -> ())?): any
	local tab = win:addTab({ id = "key-system", label = "Zugang", icon = "nav.user" })
	local group = tab:addGroup({ id = "access", title = "Zugang prüfen", description = "Eingabe sichtbar; keine Speicherung. Zugriff muss serverseitig geschützt werden." })
	local field = group:addInput({ id = "accessKey", label = "Key (sichtbar)", default = "", sensitive = true, persist = false, allowEmpty = true })
	local button: any
	button = group:addButton({ id = "accessSubmit", label = "Prüfen", callback = function()
		button:setLoading(true)
		local ok, err = controller:submit(field:getValue())
		field:setValue("")
		button:setLoading(false)
		if onResult then onResult(ok, err) end
	end })
	return tab
end
return KeySystem
