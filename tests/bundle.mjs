// Exercise the generated artifact as a standalone chunk with Roblox-like stubs.
// Not a Roblox Studio or executor test.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { Lua } from '@luau-rs/luau';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const lua = await Lua.create({ sandbox: false });
lua.execute(fs.readFileSync(path.join(root, 'tests/stubs.luau'), 'utf8'));
// Roblox services are retrieved through game:GetService, never global aliases.
lua.execute('UserInputService = nil; GuiService = nil; TweenService = nil');
const source = fs.readFileSync(path.join(root, 'dist/AZ-Prism.lua'), 'utf8');
let result;
try {
  result = lua.execute(source);
} catch (error) {
  console.error('FAIL bundle compile/load:', error.message);
  process.exit(1);
}
if (!result[0]) throw new Error('Bundle did not return library');
lua.globals.set('__bundle', result[0]);
try {
  lua.execute(`
    assert(type(__bundle.createWindow) == "function")
    assert(#__bundle.listThemes() == 15)
    local w = __bundle.createWindow({ title = "Standalone" })
    local tab = w:addTab({ id = "t", label = "Main" })
    local sub = tab:addSubTab({ id = "sub", label = "Sub" })
    local g = sub:addGroup({ id = "g", title = "Group" })
    local dd = g:addDropdown({ id = "d", label = "Mode", options = { "A", "B" } })
    dd:open(); dd:close()
    local cp = g:addColorPicker({ id = "c", label = "Color", default = "#ffffff" })
    cp:open(); cp:close()
    w:openSearch(); w:closeSearch()
    __bundle.Settings.build(w, { autoload = false })
    w:show(true)
    assert(w.gui.Parent == game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui"))
    __bundle.unload()
    assert(w.destroyed)
  `);
  console.log('PASS standalone bundle load, UI, lazy modules, settings and unload without service globals');
} catch (error) {
  console.error('FAIL standalone bundle smoke test:', error.message);
  process.exit(1);
}

// Simulate an available TweenService to check that the bundle resolves the
// service via game rather than a global. This is not a real TweenService test.
const motionLua = await Lua.create({ sandbox: false });
motionLua.execute(fs.readFileSync(path.join(root, 'tests/stubs.luau'), 'utf8'));
motionLua.execute(`
  UserInputService = nil; GuiService = nil; TweenService = nil
  TweenInfo = { new = function(...) return {} end }
  __tweenCount = 0
  __setService("TweenService", {
    Create = function(_, instance, info, props)
      __tweenCount += 1
      return { Play = function() for k, v in pairs(props) do instance[k] = v end end,
        Cancel = function() end,
        Completed = { Connect = function() return { Disconnect = function() end } end } }
    end,
  })
`);
try {
  const library = motionLua.execute(source)[0];
  motionLua.globals.set('__bundle', library);
  motionLua.execute(`
    local f = Instance.new("Frame")
    __bundle.Animation.to(f, { BackgroundTransparency = 0.5 }, { duration = 0.2 })
    assert(__tweenCount == 1)
    assert(f.BackgroundTransparency == 0.5)
  `);
  console.log('PASS standalone bundle uses TweenService without a global alias (mock)');
} catch (error) {
  console.error('FAIL standalone bundle tween mock:', error.message);
  process.exit(1);
}

// Exercise loader URL/error wiring; compilation/execution of the actual bundle
// was tested above because this VM does not expose loadstring.
try {
  lua.execute(`
    __loaderURL = nil
    game.HttpGet = function(_, url) __loaderURL = url; return "bundle-source" end
    loadstring = function(source)
      assert(source == "bundle-source")
      return function() return __bundle end
    end
  `);
  const loader = fs.readFileSync(path.join(root, 'loader.luau'), 'utf8');
  const loaded = lua.execute(loader);
  lua.globals.set('__loaderResult', loaded[0]);
  lua.execute(`
    assert(__loaderResult == __bundle)
    assert(__loaderURL == "https://raw.githubusercontent.com/AZ46STUDIO/AZ-Prism/main/dist/AZ-Prism.lua")
  `);
  lua.execute('loadstring = nil');
  let failed = false;
  try { lua.execute(loader); } catch (e) { failed = String(e.message).includes('loadstring is unavailable'); }
  if (!failed) throw new Error('Expected a clear error when loadstring is unavailable');
  lua.execute(`loadstring = function(_) return function() end end; game.HttpGet = function() error("offline") end`);
  failed = false;
  try { lua.execute(loader); } catch (e) { failed = String(e.message).includes('could not download'); }
  if (!failed) throw new Error('Expected a clear error on HTTP failure');
  lua.execute(`game.HttpGet = function() return "bad code" end; loadstring = function() return nil, "syntax error" end`);
  failed = false;
  try { lua.execute(loader); } catch (e) { failed = String(e.message).includes('could not compile'); }
  if (!failed) throw new Error('Expected a clear error on compilation failure');
  console.log('PASS loader URL, return value and HTTP/compile/loadstring errors (mocks)');
} catch (error) {
  console.error('FAIL loader mock test:', error.message);
  process.exit(1);
}
