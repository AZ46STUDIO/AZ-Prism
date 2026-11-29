# AZ-Prism — Architektur

Stand: 2026-11-29 · Status: Konzept (Phase 1), Implementierung folgt phasenweise

## 1. Überblick

AZ-Prism ist eine eigenständige Roblox-UI-Library in **Luau**, primär gedacht
für Script-Hubs und umfangreiche Spiel-Skripte in Executoren, zusätzlich
nutzbar in Roblox Studio. Kein Web-/Node-/Python-Projekt.

```
AZ-Prism (Bibliothek)
├── Lifecycle: createLoading → createWindow → … → unload()
├── Core/            reine Logik + Querschnittsdienste (GUI-frei wo möglich)
│   ├── Signal       eigene Event-Implementierung
│   ├── Util         deepCopy, clamp, format, safeCallback …
│   ├── Color        HEX/RGB/HSV-Konversion, Parsing, Mischen  (GUI-frei, getestet)
│   ├── Theme        Token-System, Defaults, Derivation, sanfter Wechsel
│   ├── Animation    Qualitätsstufen (full/reduced/off), Speed/Strength, Tween-Helfer
│   ├── Keybind      Parsing/Formatieren/Matchen von Kombinationen, Konflikte
│   ├── Input        Geräteerkennung (Mouse/Touch/Gamepad), Fokus-Grundlagen
│   ├── Config       Serialisierung, Versionierung, Speicher-Backends
│   ├── Icons        Icon-Registry (Glyph-Fallback + Atlas-Backend)
│   └── Logo         prismaförmige Wortmarke, komplett aus GUI-Primitive
├── UI/              alles, was GuiObjekte erzeugt
│   ├── Loading      Ladescreen mit echten Phasen + Fehlerseite
│   ├── Window       Drag/Resize/Clamp/Minimize/Close/Toggle/Persistenz
│   ├── Tab, Group   Navigation, Akkordeons, Untertabs
│   ├── Elements/    Label, Button, Toggle, Slider, Input, Divider, Tooltip, …
│   └── (Phase 3+)   Dropdown, ColorPicker, Keybind, Dialog, Notify, ContextMenu
├── Themes/          fertige Theme-Definitionen (nur Tokens, keine Elemente)
└── init.luau        öffentliche API, Registrierung, unload
```

Prinzip:

1. **Kernlogik GUI-frei halten.** Alles, was nur Zahlen/Strings/Tabellen
   verarbeitet (Color, Keybind, Theme-Merge, Config-Codec), kennt keine
   GuiObjects — dadurch automatisierbar testbar außerhalb von Roblox.
2. **Jedes UI-Objekt hat einen Owner mit `destroy()`.** Connections laufen
   über zentrale Registrierung, damit `unload()` nichts vergisst.
3. **Kein Global-State außer dem Library-Handle.** Zweimaliges Laden erzeugt
   zwei unabhängige Instanzen (getrennte ScreenGuis/Connections).

## 2. Lebenszyklus und Ressourcenverwaltung

### 2.1 Die vier Zustände (Dokumentationspflicht)

| Zustand | Bedeutung | Wiederaufbar? | Ressourcen |
| --- | --- | --- | --- |
| **Versteckt** (`window:setVisible(false)`) | UI ist unsichtbar, weiterhin geladen, Hotkey weiter aktiv | ja, sofort | alle bleiben erhalten |
| **Minimiert** (`window:minimize()`) | Fenster fährt animiert zu einer Leiste zusammen, Inhalt pausiert (kein Drag, keine Hover-Tweens) | ja, Klick auf Leiste/Toggle-Taste | Connections bleiben, Effekte pausiert |
| **Geschlossen** (`window:close()` bzw. Toggle-Taste) | Fenster animiert zu und wird `Visible=false`; Library bleibt registriert | ja, Toggle-Taste/`window:open()` | alle bleiben; optional `destroyOnClose` für endgültigen Ausbau |
| **Unload** (`AZPrism:unload()`) | Endgültig: alle Connections disconnecten, alle UI-Instanzen destroyen, Theme-/Config-Hooks entfernen, Loading-/Notify-Layer entfernen | nein (neues `require` nötig) | alles wird freigegeben; `OnUnload`-Callbacks laufen |

### 2.2 Ressourcen-Registry

```lua
-- pro Library-Instanz
Resources = {
  Connections = { RBXScriptConnection },   -- über Resource.trackConnection
  Instances   = { Instance },              -- über Resource.trackInstance
  DestroyFns  = { () -> () },             -- für Nicht-Instance-Aufräumarbeiten
}
```

- `Element:destroy()` meldet sich bei seinem Container ab *und* räumt eigene
  Connections/Instanzen ab.
- `unload()` läuft rückwärts durch die Destroy-Liste (Fehler pro Eintrag
  abgefangen mit `pcall`, damit ein kaputter Eintrag den Rest nicht blockiert).
- Doppeltes `unload()` ist idempotent (`unloaded == true` → kein zweites Mal).

### 2.3 Speicherung von Fensterposition/-größe, Tab, Theme

- Backend-Hierarchie (automatisch gewählt):
  1. Executor-Dateizugriff (`writefile`/`readfile`/`isfile`), JSON über
     `game:GetService("HttpService"):JSONEncode/JSONDecode`
  2. Roblox Studio: `getfenv`-unabhängig — Studio-Plugin-Data? → **nein**;
     stattdessen: nicht verfügbar → Einstellung „Position merken" wird im UI
     deaktiviert mit verständlichem Hinweis (kein stiller Fehler).
- Key: `AZPrism/<ScriptName>/window.json` (Position, Size, letzter Tab,
  Sidebar-Breite) — Theme-Configs in `AZPrism/<name>/themes/` (getrennt von
  Script-Configs, s. Phase 4).
- Es werden **keine** Secrets/Tokens in Configs geschrieben (Doku-Pflicht im
  Key-System-Teil).

## 3. Öffentliche API (Entwurf)

Flüssig, konsistent, camelCase; jedes Element gibt ein Handle-Table mit
Getter/Setter/`onChanged`/`destroy` zurück.

```lua
local AZPrism = require(...)

-- 1) Ladescreen mit echten Phasen
local loading = AZPrism.createLoading({ title = "MyScript" })
loading:phase("theme", "Lade Design …")      -- vor der Arbeit aufrufen
loading:phase("window", "Baue Fenster …")

-- 2) Fenster
local window = AZPrism.createWindow({
  title = "Mein Script",
  toggleKey = Enum.KeyCode.RightControl,     -- frei belegbar
  rememberPosition = true,
  minWidth = 640, minHeight = 420,
})

-- 3) Navigation
local tab = window:addTab({ id = "main", label = "Allgemein", icon = "home" })
local sub = tab:addSubTab({ id = "aim", label = "Aim" })
local group = tab:addGroup({ id = "general", title = "General", side = "left" })
group:setCollapsed(false)

-- 4) Elemente (Beispiel)
local toggle = group:addToggle({ id = "enabled", label = "Enable", default = false })
toggle:onChanged(function(v) print(v) end)
toggle:setValue(true)

local slider = group:addSlider({ id = "fov", label = "FOV", min = 0, max = 180, default = 90, rounding = 0 })
local input  = group:addInput({ id = "name", label = "Name", placeholder = "…" })
local button = group:addButton({ label = "Apply", icon = "check", loading = false })
button:setLoading(true)

-- 5) Abschluss
loading:finish()          -- Ladescreen entfernen
window:open()
-- …
AZPrism:unload()
```

Regeln:

- Jedes Kind-Element bekommt eine `id` (eindeutig im Elternteil) → automatisches
  Registrieren für Config-Save, Suche und `getElementById`.
- Jede Konfig-Tabella erlaubt `label`, `tooltip`, `disabled`, `visible`,
  `resettable` (Phase 3: Reset-Button).
- Callbacks laufen über `safeCallback` (pcall + Notification statt Crash).
- Fehler bei unbekannten IDs / doppelten IDs: klare Meldung, kein Schweigen.

### 3.1 Element-Handle-Basisschnittstelle

```lua
type ElementHandle = {
  id: string, type: string,
  setValue: (self, v) -> (),
  getValue: (self) -> any,
  setDisabled: (self, boolean) -> (),
  setVisible: (self, boolean) -> (),
  setLabel: (self, string) -> (),
  onChanged: (self, (any) -> ()) -> (),   -- Additional-Callback
  destroy: (self) -> (),
}
```

## 4. Theme-System (Kurzfassung, Details `docs/DESIGN.md`)

- Themes sind **nur Daten** (Token-Tabelle): Farben, Radien, Schriften,
  Transparenzen, optionale Hintergrund-Definition, optionale Effekt-Flags.
- Elemente registrieren bei Erzeugung ihre Farb-Properties in einer
  **Registry** (`instance → { property = tokenName }`); ein Theme-Wechsel
  schreibt nur die Registry um → automatisch alle lebenden Elemente.
- Sanfter Wechsel: optionale Tween-Animation der Farbwerte über
  `Animation`-Qualitätsstufe „full".
- Tokens werden nie hart im Element kodiert (`Color3.fromRGB(20,20,20)` in
  Elements ist verboten — nur `tokens.surface` etc.).

## 5. Input-Modell (PC / Touch / Gamepad)

- **PC:** Maus + Tastatur. Hotkeys global über `UserInputService.InputBegan`,
  Konflikterkennung in `Keybind` (Registrierungs-Registry).
- **Touch:** größere Touch-Targets (`min 28px`), Drag am Fenster über
  Touch-Input, keine Hover-Abhängigkeit für wichtige Aktionen.
- **Gamepad:** Fokusmodell über `GuiService.SelectedObject`:
  - Fokusr Rahmen: `UIStroke`-„FocusRing"-Layer, sichtbar nur bei
    `lastInput == Gamepad1`.
  - Navigation: Roblox-Selection-System (SelectionGroup/SelectionOrder);
    A = bestätigen, B = zurück/schließen (Dropdown/Dialog zuerst → danach
    Fokus auf vorheriges Objekt wiederherstellen).
  - Slider/ColorPicker: D-Pad/Stick verändern den Wert, halten = schneller.
  - Optionale Navigationsempfindlichkeit (Repeat-Delay) Phase 5.
- Letztes Eingabegerät wird erkannt und optional als Hinweis angezeigt.
- **Einschränkung:** Gamepad-/Touch-Verhalten ist in dieser Umgebung nicht
  automatisiert testbar → manuelle Prüfung in Studio vorgesehen, wird nicht
  als „getestet" deklariert.

## 6. Animations- und Effektmodell

- Alle Tweens laufen über `Animation.tween(instance, props, overrides?)`,
  das die globalen Einstellungen anwendet:
  - `quality = "full" | "reduced" | "off"`
  - `speed = 0.5 … 2` (multipliziert Duration)
  - `strength = 0 … 1` (Distanz/Scale-Effekte)
  - `reducedMotion = boolean` (OS-/User-Preference → mindestens „reduced")
- „off" → Endzustand sofort setzen (kein Tween, keine verwaisten Tweens).
- Unsichtbare Bereiche: Elemente mit `Visible=false` pausieren Idle-Effekte
  (z. B. Rain-Particles nur im sichtbaren Fenster).

## 7. Test- und Build-Werkzeuge

| Werkzeug | Zweck |
| --- | --- |
| `tests/run.mjs` | Luau-WASM-Runner (`@luau-rs/luau`), lädt `src/`-Module mit Roblox-Stubs, führt `tests/unit/*.luau` aus |
| `tests/stubs/roblox.luau` | minimale Stubs: `Color3`, `UDim2`, `Enum`, `task`, `Instance`-Ersatz, `game.HttpService.JSON*` (eigene JSON-Implementierung) |
| `scripts/build.mjs` | bündelt `src/` zu `dist/AZ-Prism.lua` (ein File für Executor: `loadstring`) — require-Umschreibung `script.Parent.*` → lokale Imports |
| — | **Kein** Anspruch, Roblox-GUI automatisiert zu testen |

Roblox-spezifische API-Aufrufe werden hinter kleinen Wrappern isoliert
(`Util.isExecutor()`, `Config.available()`), damit Kernlogik ohne Roblox
laufbar bleibt.

## 8. Designentscheidungen (bewusst getroffen)

1. **Eigenständiger API-Stil** statt Linoria/`AddToggle(idx, info)` —
   moderne Tabellen-Config + Handle-Rückgabe; Konsistenz > Kompatibilität
   mit Obsidian (kein Code-Overlay geplant).
2. **Zweispaltiges Tab-Layout** wie üblich, aber responsiv: unter
   `minWidth`-Grenze oder bei schmalen Screens automatisch einspaltig.
3. **Glyph-Fallback-Icons**, damit die Library ohne ein einziges Asset
   funktioniert; Atlas-PNGs sind Upgrade, nicht Pflicht.
4. **MIT-Lizenz** für AZ-Prism; Obsidian-Code wird **nicht** kopiert —
   Vergleich basiert auf öffentlicher API-/Doku-Analyse. Falls künft doch
   Fragmente übernommen werden: MIT-Attribution in `docs/THIRD_PARTY.md`.
