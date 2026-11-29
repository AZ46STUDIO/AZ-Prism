--!strict
local UserInputService = game:GetService("UserInputService")
-- AZ-Prism · Input
-- Device detection, last-input tracking and gamepad focus helpers.
-- All Roblox access is guarded so the module loads in tests (stubs provided).

local Signal = require(script.Parent.Signal)

export type Device = "mouse" | "keyboard" | "touch" | "gamepad" | "unknown"

local Input = {}

--// Device capability detection -------------------------------------------

local function uis(): any
	return UserInputService
end

function Input.capabilities(): { mouse: boolean, keyboard: boolean, touch: boolean, gamepad: boolean }
	local s = uis()
	if s == nil then
		return { mouse = false, keyboard = false, touch = false, gamepad = false }
	end
	return {
		mouse = s.MouseEnabled == true,
		keyboard = s.KeyboardEnabled == true,
		touch = s.TouchEnabled == true,
		gamepad = s.GamepadEnabled == true,
	}
end

-- True on phone/tablet-sized touch-primary devices (alias used by UI code).
function Input.isMobile(): boolean
	return Input.isTouch()
end

-- Human-readable label for the current primary device.
function Input.currentDeviceLabel(): string
	local d = Input.getLastDevice()
	if d == "mouse" then
		return "Mouse"
	elseif d == "keyboard" then
		return "Keyboard"
	elseif d == "touch" then
		return "Touch"
	elseif d == "gamepad" then
		return "Gamepad"
	end
	return "Unknown"
end

-- Short status-bar hint for keyboard/gamepad users.
function Input.deviceHint(): string
	local d = Input.getLastDevice()
	if d == "keyboard" then
		return "Tastatur aktiv"
	elseif d == "gamepad" then
		return "Gamepad aktiv"
	end
	return Input.currentDeviceLabel()
end

function Input.isTouch(): boolean
	return Input.capabilities().touch and not Input.capabilities().mouse
end

function Input.isGamepadFirst(): boolean
	-- True when gamepad is the primary intended input (e.g. console-ish
	-- setups). Conservative: only when no mouse/keyboard is present.
	local c = Input.capabilities()
	return c.gamepad and not c.mouse and not c.keyboard
end

--// Last input device ------------------------------------------------------

local lastDevice: Device = "unknown"
local deviceChanged = Signal.new()

function Input.getLastDevice(): Device
	return lastDevice
end

function Input.onDeviceChanged(cb: (Device) -> ()): RBXScriptConnection
	return deviceChanged:Connect(cb)
end

-- Signal-style accessor used by Window: Input.onLastInputChanged:Connect(...)
Input.onLastInputChanged = deviceChanged

local INPUT_TYPE_TO_DEVICE: { [string]: Device } = {
	MouseMovement = "mouse",
	MouseButton1 = "mouse",
	MouseButton2 = "mouse",
	MouseButton3 = "mouse",
	Wheel = "mouse",
	WheelUp = "mouse",
	WheelDown = "mouse",
	Keyboard = "keyboard",
	Touch = "touch",
	Thumbstick1 = "gamepad",
	Thumbstick2 = "gamepad",
	DPad1 = "gamepad",
	DPad2 = "gamepad",
	ButtonA = "gamepad",
	ButtonB = "gamepad",
	ButtonX = "gamepad",
	ButtonY = "gamepad",
	ButtonL1 = "gamepad",
	ButtonR1 = "gamepad",
	ButtonL2 = "gamepad",
	ButtonR2 = "gamepad",
	ButtonStart = "gamepad",
	ButtonSelect = "gamepad",
}

-- Call once from the library root with UserInputService.
function Input.start(): RBXScriptConnection?
	local s = uis()
	if s == nil then
		return nil
	end
	return s.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local dev = INPUT_TYPE_TO_DEVICE[input.UserInputType.Name]
		if dev and dev ~= lastDevice then
			lastDevice = dev
			deviceChanged:Fire(dev)
		end
	end)
end

function Input.stop()
	deviceChanged:Destroy()
	deviceChanged = Signal.new()
	lastDevice = "unknown"
end

--// Held modifiers ---------------------------------------------------------

-- Returns canonical modifier names currently held: subset of Ctrl/Shift/Alt/Meta.
function Input.getHeldModifiers(): { string }
	local s = uis()
	local held = {}
	if s == nil then
		return held
	end
	local checks: { { name: string, key: any } } = {}
	if Enum then
		checks = {
			{ name = "Ctrl", key = Enum.KeyCode.LeftControl },
			{ name = "Ctrl", key = Enum.KeyCode.RightControl },
			{ name = "Shift", key = Enum.KeyCode.LeftShift },
			{ name = "Shift", key = Enum.KeyCode.RightShift },
			{ name = "Alt", key = Enum.KeyCode.LeftAlt },
			{ name = "Alt", key = Enum.KeyCode.RightAlt },
			{ name = "Meta", key = Enum.KeyCode.LeftMeta },
			{ name = "Meta", key = Enum.KeyCode.RightMeta },
		}
	end
	local seen: { [string]: boolean } = {}
	for _, c in ipairs(checks) do
		if not seen[c.name] then
			local ok, down = pcall(function()
				return s:IsKeyDown(c.key)
			end)
			if ok and down then
				seen[c.name] = true
				table.insert(held, c.name)
			end
		end
	end
	return held
end

--// Gamepad focus ----------------------------------------------------------

local focusRingTargets: { [any]: boolean } = {}

-- Enables/disables selectable behaviour on an object for gamepad navigation.
function Input.makeSelectable(obj: any, selectable: boolean?)
	obj.Selectable = selectable ~= false
end

-- Shows a focus indicator only while the last input was a gamepad.
function Input.attachFocusRing(obj: any, ring: any)
	focusRingTargets[obj] = true
	local function update()
		ring.Visible = lastDevice == "gamepad" and obj.Visible == true
	end
	obj:GetPropertyChangedSignal("Visible"):Connect(update)
	deviceChanged:Connect(update)
	update()
	return function()
		focusRingTargets[obj] = nil
		ring.Visible = false
	end
end

function Input.setSelection(obj: any)
	local gui = game:GetService("GuiService")
	gui.SelectedObject = obj
end

function Input.getSelection(): any?
	return game:GetService("GuiService").SelectedObject
end

function Input.clearSelection()
	local gui = game:GetService("GuiService")
	if gui.SelectedObject ~= nil then
		gui.SelectedObject = nil
	end
end

return Input
