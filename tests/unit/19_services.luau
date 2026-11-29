--!strict
local AZ = require("src/init")
test("Window and popups use game services without global aliases", function()
	local oldInput, oldGui = UserInputService, GuiService
	UserInputService, GuiService = nil, nil
	local ok, err = pcall(function()
		local w = AZ.createWindow({ title = "No globals" })
		local g = w:addTab({ id = "main", label = "Main" }):addGroup({ id = "g", title = "G" })
		local dropdown = g:addDropdown({ id = "d", label = "Dropdown", options = { "a", "b" } })
		dropdown:open()
		dropdown:close()
		local picker = g:addColorPicker({ id = "c", label = "Color", default = "#ffffff" })
		picker:open()
		picker:close()
		w:openSearch()
		w:closeSearch()
		w:destroy()
	end)
	UserInputService, GuiService = oldInput, oldGui
	assert_true(ok, tostring(err))
end)
