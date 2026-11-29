--!strict
-- AZ-Prism version information.

local function get(): string
	return string.format("%d.%d.%d-%s", 0, 1, 0, "dev")
end

return {
	Major = 0,
	Minor = 1,
	Patch = 0,
	Label = "dev",
	-- Human readable, e.g. "0.1.0-dev"
	Get = get,
	-- Alias used by UI (Window title/version badge)
	display = get,
}
