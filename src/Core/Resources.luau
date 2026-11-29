--!strict
-- AZ-Prism · Core/Resources
-- Central teardown registry: every connection, instance and callback a
-- component creates is registered here so unload/destroy can clean up
-- deterministically (no leaked connections, no orphaned UI).

export type Teardown = () -> ()

export type Resources = {
	name: string,
	entries: { any },
	destroyed: boolean,

	add: (self: Resources, entry: any, label: string?) -> any,
	addConnection: (self: Resources, conn: RBXScriptConnection, label: string?) -> RBXScriptConnection,
	addInstance: (self: Resources, inst: Instance, label: string?) -> Instance,
	addChild: (self: Resources, child: Resources, label: string?) -> Resources,
	destroyAll: (self: Resources) -> (),
	count: (self: Resources) -> number,
	isDestroyed: (self: Resources) -> boolean,
}

local Resources = {}
Resources.__index = Resources

function Resources.new(name: string?): Resources
	local self = setmetatable({}, Resources)
	self.name = name or "Resources"
	self.entries = {}
	self.destroyed = false
	return self
end

--- Accepts a function (called on destroy), an RBXScriptConnection
--- (Disconnected), an Instance (Destroyed), or a nested Resources.
function Resources.add(self: Resources, entry: any, label: string?): any
	if self.destroyed then
		-- late registration: tear down immediately so nothing leaks
		Resources._destroyEntry(entry)
		return entry
	end
	table.insert(self.entries, { entry = entry, label = label })
	return entry
end

function Resources.addConnection(self: Resources, conn: RBXScriptConnection, label: string?): RBXScriptConnection
	return Resources.add(self, conn, label) :: RBXScriptConnection
end

function Resources.addInstance(self: Resources, inst: Instance, label: string?): Instance
	return Resources.add(self, inst, label) :: Instance
end

function Resources.addChild(self: Resources, child: Resources, label: string?): Resources
	return Resources.add(self, child, label) :: Resources
end

function Resources._destroyEntry(entry: any)
	if entry == nil then
		return
	end
	local kind = typeof(entry)
	if type(entry) == "function" then
		pcall(entry)
	elseif kind == "Instance" then
		pcall(function() entry:Destroy() end)
	elseif kind == "RBXScriptConnection" then
		pcall(function() entry:Disconnect() end)
	elseif type(entry) == "table" then
		if entry.Connected ~= nil and type(entry.Disconnect) == "function" then
			pcall(function() entry:Disconnect() end)
		elseif type(entry.destroyAll) == "function" then
			pcall(function() entry:destroyAll() end)
		elseif type(entry.destroy) == "function" then
			pcall(function() entry:destroy() end)
		end
	end
end

function Resources.destroyAll(self: Resources)
	if self.destroyed then
		return
	end
	self.destroyed = true
	-- destroy in reverse registration order (children before parents)
	for i = #self.entries, 1, -1 do
		local e = self.entries[i]
		Resources._destroyEntry(e.entry)
		self.entries[i] = nil
	end
end

function Resources.count(self: Resources): number
	return #self.entries
end

function Resources.isDestroyed(self: Resources): boolean
	return self.destroyed
end

return Resources
