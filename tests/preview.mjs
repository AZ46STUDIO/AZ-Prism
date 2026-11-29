// Execute the exact preview script against the generated bundle and mocked Roblox.
// Real HTTP, executor, rendering and input behavior are not covered.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { Lua } from '@luau-rs/luau';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const lua = await Lua.create({ sandbox: false });
lua.execute(fs.readFileSync(path.join(root, 'tests/stubs.luau'), 'utf8'));
lua.execute('UserInputService = nil; GuiService = nil; TweenService = nil');
const bundle = lua.execute(fs.readFileSync(path.join(root, 'dist/AZ-Prism.lua'), 'utf8'))[0];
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
    assert(__httpUrl == "https://raw.githubusercontent.com/AZ46STUDIO/AZ-Prism/676e84068c80fce90d822172f7d5d097a7b799b1/dist/AZ-Prism.lua")
    assert(__preview ~= nil and not __preview.destroyed)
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
