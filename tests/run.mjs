// =====================================================================
//  AZ-Prism test runner
//  - Statically resolves `require(script...)` paths across src/
//  - Topologically loads every module into a Luau VM (no loadstring:
//    @luau-rs/luau exposes none — JS drives execution)
//  - Injects Roblox API stubs, then runs tests/unit/*.luau
//  Usage: node tests/run.mjs [--filter substring]
// =====================================================================

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { Lua } from '@luau-rs/luau';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const rel = (p) => path.relative(ROOT, p).split(path.sep).join('/');
const SRC = path.join(ROOT, 'src');
const UNIT = path.join(ROOT, 'tests', 'unit');

const filterArg = process.argv.indexOf('--filter');
const FILTER = filterArg !== -1 ? process.argv[filterArg + 1] : null;

// ---------------------------------------------------------------------
// 1. Discover modules
// ---------------------------------------------------------------------

/** @returns {Map<string, {kind:'file'|'dir', path:string, dir:string, name:string}>} */
function discover() {
  const nodes = new Map();
  const addDir = (p) => {
    if (nodes.has(p)) return;
    nodes.set(p, { kind: 'dir', path: p, dir: path.dirname(p), name: path.basename(p) });
    const parent = path.dirname(p);
    if (parent !== p && path.resolve(parent) !== path.resolve(ROOT)) addDir(parent);
  };
  const walk = (dir) => {
    for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
      const full = path.join(dir, entry.name);
      if (entry.isDirectory()) {
        addDir(full);
        walk(full);
      } else if (entry.name.endsWith('.luau')) {
        nodes.set(full, { kind: 'file', path: full, dir, name: entry.name.replace(/\.luau$/, '') });
      }
    }
  };
  addDir(SRC);
  walk(SRC);
  return nodes;
}

// ---------------------------------------------------------------------
// 2. Parse requires
// ---------------------------------------------------------------------

function parseRequires(source) {
  const out = [];
  // require(script.A.B.C)
  const scriptRe = /require\(\s*script((?:\.[A-Za-z_][A-Za-z0-9_]*)+)\s*\)/g;
  let m;
  while ((m = scriptRe.exec(source))) {
    const segs = m[1].split('.').slice(1); // drop leading ''
    out.push({ type: 'script', segs });
  }
  // require("path")
  const strRe = /require\(\s*"([^"]+)"\s*\)/g;
  while ((m = strRe.exec(source))) {
    out.push({ type: 'string', value: m[1] });
  }
  return out;
}

function resolveScriptReq(fileNode, segs, nodes) {
  let cur = fileNode;
  for (const seg of segs) {
    if (seg === 'Parent') {
      const from = cur;
      if (cur.kind === 'file') {
        cur = nodes.get(cur.dir);
      } else {
        cur = nodes.get(path.dirname(cur.path));
      }
      if (!cur) throw new Error(`resolve: missing parent above ${from.path}`);
    } else {
      const base = cur.kind === 'file' ? path.join(cur.dir, seg) : path.join(cur.path, seg);
      const asFile = nodes.get(base + '.luau');
      const asDir = nodes.get(base);
      if (asFile && asFile.kind === 'file') cur = asFile;
      else if (asDir && asDir.kind === 'dir') {
        // Rojo-style folder module: Elements/ → Elements/init.luau
        const init = nodes.get(path.join(base, 'init.luau'));
        if (init && init.kind === 'file') cur = init;
        else cur = asDir;
      } else throw new Error(`resolve: cannot resolve .${seg} from ${cur.path}`);
    }
  }
  if (cur.kind !== 'file') throw new Error(`require target is not a module: ${cur.path}`);
  return cur.path;
}

// ---------------------------------------------------------------------
// 3. Topological sort (module → dependencies)
// ---------------------------------------------------------------------

function topoSort(nodes, files) {
  /** @type {Map<string, string[]>} */
  const deps = new Map();
  for (const f of files) {
    const src = fs.readFileSync(f, 'utf8');
    const reqs = parseRequires(src);
    const list = [];
    for (const r of reqs) {
      let resolved;
      if (r.type === 'script') resolved = resolveScriptReq(nodes.get(f), r.segs, nodes);
      else {
        const p = r.value.startsWith('src/') ? path.join(ROOT, r.value) : null;
        if (p && nodes.has(p + '.luau')) resolved = p + '.luau';
        else if (p && nodes.has(path.join(p, 'init.luau'))) resolved = path.join(p, 'init.luau');
        else continue; // external/string require ignored (none expected)
      }
      if (resolved !== f) list.push(resolved);
    }
    deps.set(f, [...new Set(list)]);
  }

  const order = [];
  const state = new Map(); // 0 unvisited, 1 visiting, 2 done
  const stack = [];
  const visit = (f) => {
    const st = state.get(f) ?? 0;
    if (st === 2) return;
    if (st === 1) {
      const cycle = [...stack.slice(stack.indexOf(f)), f].map((x) => path.relative(ROOT, x));
      throw new Error('Circular require detected:\n  ' + cycle.join('\n  '));
    }
    state.set(f, 1);
    stack.push(f);
    for (const d of deps.get(f) ?? []) visit(d);
    stack.pop();
    state.set(f, 2);
    order.push(f);
  };
  for (const f of files) visit(f);
  return order;
}

// ---------------------------------------------------------------------
// 4. Roblox node tables (virtual instance tree for `script`)
// ---------------------------------------------------------------------

function buildNodeTables(lua, nodes) {
  const tableByPath = new Map();
  const mkTable = (info) => {
    const t = lua.createTable({
      Name: info.name,
      __path: rel(info.path),
      __kind: info.kind,
      __dir: info.kind === 'file' ? info.dir : info.path,
    });
    tableByPath.set(info.path, t);
    return t;
  };
  for (const info of nodes.values()) mkTable(info);

  // __index: resolve child by sibling/child lookup
  const indexFn = lua.createFunction((t, key) => {
    if (typeof key !== 'string') return null;
    const dir = t.get('__dir');
    if (typeof dir !== 'string') return null;
    const asFile = tableByPath.get(path.join(dir, key + '.luau'));
    if (asFile) return asFile;
    // Rojo semantics: folder module resolves to its init.luau
    const asInit = tableByPath.get(path.join(dir, key, 'init.luau'));
    if (asInit) return asInit;
    const asDir = tableByPath.get(path.join(dir, key));
    if (asDir) return asDir;
    return null;
  });
  const mt = lua.createTable({ __index: indexFn });

  // Parent links
  for (const [p, t] of tableByPath) {
    const info = nodes.get(p);
    const parentPath = info.kind === 'file' ? info.dir : path.dirname(p);
    const parentT = tableByPath.get(parentPath);
    if (parentT) t.set('Parent', parentT);
    t.metatable = mt;
  }
  return tableByPath;
}

// ---------------------------------------------------------------------
// 5. Load + run
// ---------------------------------------------------------------------

async function main() {
  const nodes = discover();
  const files = [...nodes.values()].filter((n) => n.kind === 'file').map((n) => n.path);
  const order = topoSort(nodes, files);

  const lua = await Lua.create({ sandbox: false });

  // live output
  const lines = [];
  let pass = 0;
  let fail = 0;
  const failures = [];
  const emit = lua.createFunction((line) => {
    const s = String(line);
    lines.push(s);
    if (s.startsWith('PASS')) pass += 1;
    else if (s.startsWith('FAIL')) {
      fail += 1;
      failures.push(s);
    }
    console.log(s);
    return null;
  });
  lua.globals.set('__emit', emit);

  // Roblox stubs
  const stubs = fs.readFileSync(path.join(ROOT, 'tests', 'stubs.luau'), 'utf8');
  lua.execute(stubs);

  // test helpers
  const helpers = fs.readFileSync(path.join(ROOT, 'tests', 'helpers.luau'), 'utf8');
  lua.execute(helpers);

  // virtual script tree
  const nodeTables = buildNodeTables(lua, nodes);

  // require implementation (preloaded cache only)
  lua.execute(`
    __cache = {}
    function require(target)
      local path
      if type(target) == "table" then
        path = rawget(target, "__path")
      elseif type(target) == "string" then
        path = target
        if not path:match("%.luau$") then
          if __cache[path .. "/init.luau"] ~= nil then
            path = path .. "/init.luau"
          elseif __cache[path .. ".luau"] ~= nil then
            path = path .. ".luau"
          end
        end
      end
      if path == nil then
        error("require: unsupported target " .. tostring(target), 2)
      end
      local v = __cache[path]
      if v == nil then
        error("require: module not preloaded: " .. tostring(path), 2)
      end
      return v
    end
  `);
  const cache = lua.globals.get('__cache');

  // load every module in dependency order
  const loadErrors = [];
  for (const f of order) {
    const source = fs.readFileSync(f, 'utf8');
    const node = nodeTables.get(f);
    // `script` must be lexically bound per module (Roblox semantics) — a
    // global would leak the last-loaded module into runtime require() calls.
    lua.globals.set('__script', node);
    try {
      const values = lua.execute('local script = __script\n' + source);
      const value = values.length > 0 ? values[0] : null;
      if (value === null || value === undefined) {
        loadErrors.push(`${rel(f)}: module returned no value`);
      } else {
        cache.rawSet(rel(f), value);
      }
    } catch (err) {
      loadErrors.push(`${path.relative(ROOT, f)}: ${err?.message ?? err}`);
    }
  }

  if (loadErrors.length) {
    console.error('\nModule load errors:');
    for (const e of loadErrors) console.error('  ' + e);
    process.exit(1);
  }

  // run unit tests
  const testFiles = fs.existsSync(UNIT)
    ? fs
        .readdirSync(UNIT)
        .filter((f) => f.endsWith('.luau'))
        .sort()
        .map((f) => path.join(UNIT, f))
    : [];

  const selected = FILTER ? testFiles.filter((f) => f.includes(FILTER)) : testFiles;

  for (const f of selected) {
    const source = fs.readFileSync(f, 'utf8');
    try {
      lua.execute(source);
    } catch (err) {
      fail += 1;
      const msg = `FAIL  ${path.basename(f)} — uncaught: ${err?.message ?? err}`;
      failures.push(msg);
      console.log(msg);
    }
  }

  console.log('\n========================================');
  console.log(`AZ-Prism tests: ${pass} passed, ${fail} failed (${selected.length} files)`);
  console.log('========================================');
  if (fail > 0) {
    process.exitCode = 1;
  }
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
