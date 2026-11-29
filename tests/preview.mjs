// Execute the exact preview script against the generated bundle and mocked Roblox.
// Real HTTP, executor, rendering and input behavior are not covered.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { Lua } from '@luau-rs/luau';
import { createHash } from 'node:crypto';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const lua = await Lua.create({ sandbox: false });
lua.execute(fs.readFileSync(path.join(root, 'tests/stubs.luau'), 'utf8'));
lua.execute(fs.readFileSync(path.join(root, 'tests/fixtures/roblox-properties.luau'), 'utf8'));
lua.execute('UserInputService = nil; GuiService = nil; TweenService = nil');
const bundleSource = fs.readFileSync(path.join(root, 'dist/AZ-Prism.lua'), 'utf8');
const digest = createHash('sha256').update(bundleSource).digest('hex');
if (digest !== 'b583be593a14a658ecfdaaa05b879134cdf82f9a7f0dc3c97ce4df4e3f2113d0') throw new Error('Preview points to a different bundle; update and re-pin preview before testing');
const bundle = lua.execute(bundleSource)[0];
lua.globals.set('__bundle', bundle);
lua.execute(`
    __httpUrl = nil
    game.HttpGet = function(_, url) __httpUrl = url; return "bundle" end
    loadstring = function(source)
        assert(source == "bundle")
        return function() return __bundle end
    end
`);
try {
  const preview = lua.execute(fs.readFileSync(path.join(root, 'examples/ExecutorPreview.luau'), 'utf8'))[0];
  lua.globals.set('__preview', preview);
  lua.execute(`
    assert(__httpUrl == "https://raw.githubusercontent.com/AZ46STUDIO/AZ-Prism/bfe350394d49004d1b69eb4c33bd7ac2dd5663e4/dist/AZ-Prism.lua")
    assert(__preview ~= nil and not __preview.destroyed)
    local home = __preview:getTab("preview-home")
    assert(home and home.button.Parent == __preview.sidebarList)
    assert(__preview.sidebarList:IsA("ScrollingFrame"))
    assert(__preview:getElement("preview-notify").control.Visible)
    assert(home.leftColumn.Size == UDim2.fromScale(1, 1) and not home.rightColumn.Visible)
    for _, id in ipairs({
        "demo-label", "demo-divider", "demo-loading-button", "demo-toggle", "demo-slider", "demo-text", "demo-mode", "demo-dependent", "demo-keybind",
        "demo-select", "demo-multi", "demo-color", "demo-range", "demo-icon", "demo-image", "demo-progress",
        "demo-confirm", "demo-menu", "demo-background-on", "demo-bg-image", "demo-background-image", "demo-background-off",
        "audioId", "audioPlay", "accessKey", "configSave", "themeSelect", "animQuality",
    }) do assert(__preview:getElement(id), "Missing preview element: " .. id) end
    __preview:getElement("demo-loading-button").control:FindFirstChild("button").MouseButton1Click:Fire()
    __preview:getElement("preview-pin").control:FindFirstChild("button").MouseButton1Click:Fire()
    __preview:getElement("demo-toggle").control:FindFirstChild("switch").MouseButton1Click:Fire()
    __preview:getElement("demo-progress-next").control:FindFirstChild("button").MouseButton1Click:Fire()
    assert(math.abs(__preview:getElement("demo-progress"):getValue() - 55) < 0.001, "progress")
    __preview:getElement("demo-confirm").control:FindFirstChild("button").MouseButton1Click:Fire()
    assert(__bundle.Dialog.isOpen()); __bundle.Dialog.close()
    __preview:getElement("demo-menu").control:FindFirstChild("button").MouseButton1Click:Fire()
    assert(__bundle.ContextMenu.isOpen()); __bundle.ContextMenu.close()
    __preview:getElement("demo-background-on").control:FindFirstChild("button").MouseButton1Click:Fire()
    __preview:getElement("demo-background-off").control:FindFirstChild("button").MouseButton1Click:Fire()
    assert(#__warnings == 0, table.concat(__warnings, "; "))
    __bundle.unload()
    assert(__preview.destroyed)
  `);
  console.log('PASS executor preview construction, controls, callbacks, extensions and cleanup (mock environment)');
} catch (error) {
  console.error('FAIL executor preview:', error.message);
  process.exit(1);
}

// A separate run exercises startup with a mocked TweenService present, since
// Roblox supplies it. This still does not replace an actual Roblox run.
const motionLua = await Lua.create({ sandbox: false });
motionLua.execute(fs.readFileSync(path.join(root, 'tests/stubs.luau'), 'utf8'));
motionLua.execute(fs.readFileSync(path.join(root, 'tests/fixtures/roblox-properties.luau'), 'utf8'));
motionLua.execute(`
  UserInputService = nil; GuiService = nil; TweenService = nil
  workspace.CurrentCamera = { ViewportSize = Vector2.new(360, 640) }
  TweenInfo = { new = function(...) return {} end }
  __tweenCount = 0
  __setService("TweenService", {
    Create = function(_, instance, _info, props)
      __tweenCount += 1
      return { Play = function() for k, v in pairs(props) do instance[k] = v end end,
        Cancel = function() end,
        Completed = { Connect = function() return { Disconnect = function() end } end } }
    end,
  })
`);
try {
  const motionBundle = motionLua.execute(fs.readFileSync(path.join(root, 'dist/AZ-Prism.lua'), 'utf8'))[0];
  motionLua.globals.set('__bundle', motionBundle);
  motionLua.execute(`
    game.HttpGet = function() return "bundle" end
    loadstring = function() return function() return __bundle end end
  `);
  const preview = motionLua.execute(fs.readFileSync(path.join(root, 'examples/ExecutorPreview.luau'), 'utf8'))[0];
  motionLua.globals.set('__preview', preview);
  motionLua.execute(`
    assert(__preview ~= nil and __preview.frame.Visible == true, "preview not visible")
    assert(__preview.frame.Size.X.Offset == 340, "preview did not adapt to small viewport")
    assert(__tweenCount > 0, "preview did not use mock TweenService")
    assert(#__warnings == 0, table.concat(__warnings, "; "))
    __bundle.unload()
  `);
  console.log('PASS preview startup with mocked TweenService and Roblox property fixture');
} catch (error) {
  console.error('FAIL tween-enabled preview:', error.message);
  process.exit(1);
}

// Confirm that an HTTP failure is visible even when executor logs are hidden.
const errorLua = await Lua.create({ sandbox: false });
errorLua.execute(fs.readFileSync(path.join(root, 'tests/stubs.luau'), 'utf8'));
errorLua.execute(fs.readFileSync(path.join(root, 'tests/fixtures/roblox-properties.luau'), 'utf8'));
errorLua.execute(`
  loadstring = function() return function() end end
  game.HttpGet = function() error("simulated network failure") end
`);
let failedAsExpected = false;
try {
  errorLua.execute(fs.readFileSync(path.join(root, 'examples/ExecutorPreview.luau'), 'utf8'));
} catch (error) {
  failedAsExpected = error.message.includes('Bibliothek herunterladen');
}
if (!failedAsExpected) throw new Error('Expected stage-specific HTTP error');
errorLua.execute(`
  local playerGui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
  local gui = playerGui:FindFirstChild("AZPrismPreviewError")
  assert(gui ~= nil, "fallback error screen not created")
  assert(gui:FindFirstChild("ErrorMessage").Text:find("simulated network failure", 1, true))
`);
console.log('PASS preview displays a stage-specific HTTP error (mock)');
