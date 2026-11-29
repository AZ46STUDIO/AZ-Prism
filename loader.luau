-- AZ-Prism loader for environments that explicitly support HTTP and loadstring.
-- This tracks the main branch. It is not a standard Roblox Studio installation.
-- Run remote code only if you trust the repository and the network response.
local url = "https://raw.githubusercontent.com/AZ46STUDIO/AZ-Prism/main/dist/AZ-Prism.lua"

if type(loadstring) ~= "function" then
	error("AZ-Prism: loadstring is unavailable. Use the Rojo/ModuleScript installation instead.")
end
local ok, source = pcall(function()
	return game:HttpGet(url)
end)
if not ok or type(source) ~= "string" then
	error("AZ-Prism: could not download the bundle: " .. tostring(source))
end
local chunk, err = loadstring(source)
if not chunk then
	error("AZ-Prism: could not compile the downloaded bundle: " .. tostring(err))
end
return chunk()
