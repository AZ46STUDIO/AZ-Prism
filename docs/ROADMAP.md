# AZ-Prism — Roadmap

Stand: 2026-11-29 · Branch `arena/b7525c68-az-prism`

Legende für den Status:

| Marker | Bedeutung |
| --- | --- |
| ✅ | Implementiert **und** getestet (automatisiert, wo möglich; siehe `tests/`) |
| 🟡 | Teilweise implementiert oder implementiert, aber noch nicht ausreichend getestet |
| 📋 | Geplant, noch nicht implementiert |
| ⛔ | Bewusst nicht geplant / nicht zuverlässig machbar (Begründung in `docs/FEATURE_COMPARISON.md`) |

Die Roadmap folgt dem Phasenplan aus der Aufgabenstellung. Fortschritt wird in
dieser Datei ehrlich nachgehalten — nichts wird auf ✅ gesetzt, nur weil es
„absichtiert" oder als Demo angedeutet ist.

---

## Phase 1 — Analyse und Grundkonzept

| # | Aufgabe | Status | Notizen |
| --- | --- | --- | --- |
| 1.1 | Obsidian-Funktionsumfang geprüft (API-Typen, Doku, Changelog) | ✅ | `Library.d.luau`, `docs.mspaint.cc`-Quellen via GitHub, `CHANGELOG.md` gesichtet |
| 1.2 | Feature-Vergleich AZ-Prism ↔ Obsidian | ✅ | `docs/FEATURE_COMPARISON.md` |
| 1.3 | Roadmap mit ehrlichem Status | ✅ | dieses Dokument |
| 1.4 | Architektur-, API- und Ressourcenkonzept | ✅ | `docs/ARCHITECTURE.md` |
| 1.5 | Designsystem-Konzept (Farben, Typo, Abstände, Motion) | ✅ | `docs/DESIGN.md` |

## Phase 2 — Solides Grundgerüst

| # | Aufgabe | Status | Notizen |
| --- | --- | --- | --- |
| 2.1 | Eigenes per Code gezeichnetes AZ-Prism-Logo (ohne Pflicht-Asset), optionale Dezent-Animation | ✅ | `src/Core/Logo.luau` (Prisma-Mark + Spectrum-Fan, Puls respektiert Motion-Policy); Konstruktion im Smoke-Test, Optik manuell in Studio prüfen |
| 2.2 | Designsystem-Grundlage: Theme-Tokens, dunkles Neutral-Default | ✅ | `src/Core/Theme.luau` + `Themes/NeutralDark`, `Themes/Light`; 10 Theme-Tests grün |
| 2.3 | Fenster: verschieben (flüssig), Größe ändern, Bildschirmrand-Clamps, Minus/X | 🟡 | `src/UI/Window.luau` implementiert (Drag mit Screen-Clamps, Edge-/Corner-Resize, Fullscreen); Konstruktion+Lifecycle automatisiert, Drag/Resize-Verhalten braucht Roblox-Lauf |
| 2.4 | Öffnen/Schließen/Minimieren-Animationen, konfigurierbare Toggle-Taste | 🟡 | Implementiert; Tween-Pfad ohne TweenService (Tests) instant getestet, Roblox-Tween manuell |
| 2.5 | Position/Größe optional merken (Config-Speicher) | 🟡 | `saveWindowState`/`loadWindowState` (Config-Tests grün, gemocktem FS); Window-Integration `_saveWindowState` ungetestet, braucht `writefile` im Executor |
| 2.6 | Tabs + Untertabs + Gruppen/Akkordeons mit Übergängen | 🟡 | `Tab/SubTab/Group` implementiert; Konstruktion + SubTab-Wechsel im Smoke-Test, Übergänge visuell manuell |
| 2.7 | Letzten Tab optional merken | 📋 | noch nicht implementiert |
| 2.8 | PC-Bedienung: Maus/Tastatur, frei belegbare Hotkeys | 🟡 | Keybind-Kern und Capture-UI automatisiert getestet; Live-Geräteprüfung offen. |
| 2.9 | Grundlegende Controller-Bedienung (Fokusr Rahmen, Navigation, A/B, Fokuswiederherstellung) | 🟡 | `Input.attachFocusRing`/`makeSelectable`/`setSelection` implementiert; Gamepad-Verhalten nur manuell in Roblox prüfbar |
| 2.10 | Professioneller Loading Screen mit echten Ladephasen + Fehlerseite | 🟡 | `Loading` implementiert (Steps, Spinner/Check, Fehlerbanner); Lifecycle im Smoke-Test, Optik manuell |
| 2.11 | Vollständiges Unload: Connections, UI, Ressourcen freigeben | ✅ | `Resources`-Registry (Root + Window-Child), idempotentes `unload()` inkl. `onUnload`-Callbacks — Test grün |
| 2.12 | Dokumentation Hide/Minimize/Close/Unload-Unterschiede | ✅ | Lebenszyklus-Tabelle in `docs/ARCHITECTURE.md`, Verhalten in `README.md` („Lifecycle") |
| 2.13 | Minimale Elemente für ein nutzbares Grundgerüst (Label, Button, Toggle, Slider, Input, Divider, Tooltip) | ✅ | Basis-Elemente und Tooltip implementiert und gegen Stubs getestet. |
| 2.14 | Beispielscript (`examples/Example.luau`) | 🟡 | geschrieben, noch nicht in Roblox ausgeführt |
| 2.15 | Automatisierte Tests für Kernlogik (Signal, Color, Keybind, Theme, Config, Util) | ✅ | `tests/run.mjs` (@luau-rs/luau) + Roblox-Stubs; **148 Tests grün** (Core + UI + Dropdown + ColorPicker + Phase-3-Rest); **kein** Roblox-Laufzeittest |

## Phase 3 — UI-Elemente

| # | Aufgabe | Status | Notizen |
| --- | --- | --- | --- |
|  3.1 | Buttons mit Icon + Ladezustand | ✅ | Button: Icon, risky-Style, setLoading (Spinner, Klicks gesperrt), setIcon/setText — Tests |
| 3.2 | Schalter, ggf. Mehrzustand-Schalter | ✅ | Segmented (2..N Optionen) mit Tests |
| 3.3 | Slider (Wert) + **Range-Slider (min/max)** — Eigenentwicklung, Obsidian hat das nicht | ✅ | RangeSlider (zwei Griffe, lo<=hi, Tastatur/DPad) mit Tests |
| 3.4 | Textfelder: Standard, Nummern, mehrzeilig, Passwort, Verify/Reset | 🟡 | Input mit Validierung; Passwort-Maskierung nicht unterstützt, password=true schlägt sicher fehl. |
| 3.5 | Dropdown Einzelauswahl + Suche | ✅ | Dropdown Einzelauswahl + Suche — 9 Tests |
| 3.6 | Dropdown Multi-Select: Alle auswählen / Auswahl löschen / Anzahl | ✅ | Multi-Select mit Alle auswählen/Leeren |
| 3.7 | Dropdown mit Kategorien, Icons, Beschreibungen, dynamischen Werten | ✅ | Kategorien, Icons, Beschreibungen, setOptions |
| 3.8 | **Eigenständiger Color Picker**: SV-Fläche, Hue, Alpha, HEX, RGB, Vorschau, vorherige Farbe, Presets/Favoriten, sichere Eingabeprüfung, Sync, Tastatur/Touch | 🟡 | ✅ SV/Hue/Alpha, HEX+RGB-Felder mit Validierung, Sync, Drag + Tastatur/DPad, Reset, Tests (17); 📋 Presets/Favoriten, „vorherige Farbe" |
| 3.9 | Keybind-Auswahl inkl. Kombinationen, Doppelbelegung-/Frei-Warnung | ✅ | KeybindBox: Capture (Maus+Tasten), Modifikator-Tracking, Escape/Backspace, Konflikt-Warnung (first-wins), Registry-Freigabe bei Destroy — Tests |
| 3.10 | Tooltips | ✅ | Tooltip-Modul mit Hover-Delay, Viewport-Clamping, Destroy-Cleanup — Tests |
| 3.11 | Fortschritt, Lade-/Statusanzeigen | ✅ | Progress (value/max, Prozent-Anzeige, stilisierbar) — Tests |
| 3.12 | Benachrichtigungen mit einstellbarer Dauer | ✅ | Notify: duration (0 = sticky), Hover-Pause, Typ-Icons |
| 3.13 | Dialoge inkl. Bestätigung kritischer Aktionen | ✅ | Dialog: modal, critical, Ghost/Primary/Danger, Escape = abbrechen, Enter = primär, nur eins offen — Tests |
| 3.14 | Kontextmenüs | ✅ | ContextMenu: Icons, Separator, disabled, 1 Ebenen-Submenu, Outside/Escape — Tests |
| 3.15 | Icon-Auswahl mit Suche + Vorschau | ✅ | IconPicker: Registry-Liste, Suche, Live-Preview — Tests |
|  3.16 | Bildauswahl mit Vorschau (soweit Umgebung zulässt) | ✅ | ImagePicker: Asset-ID-Normalisierung, Validierung mit Revert, Live-Preview, allowEmpty — Tests |
|  3.17 | Sortierbare Listen | ⛔ | Begründung: Drag-Reordering braucht stabile Layout-Neuberechnung im Executor; Sortierung über setOptions-Reihenfolge + künftige Listen-Elemente abgedeckt; niedrige Priorität vs. Roblox-nativen Layouts |
|  3.18 | Reset-Buttons je Einstellung, abhängige Elemente (Dependency-Boxes) | ✅ | resettable ↺ je Element + handle:reset; dependsOn/Dependency über Group:_evalDependencies (auto bei User-Änderung, group:refreshDependencies für setValue-Loads) — Tests |
| 3.19 | Elemente nachträglich ändern/deaktivieren/entfernen — API in jedem Element | ✅ | Pro Element: setValue/getValue, setLabel, setDisabled, setVisible, setTooltip, destroy |
| 3.20 | Suchfeld über Tabs hinweg + direkte Navigation, Favoriten/Anpinnen | ✅ | Palette (Ctrl+K/Win.openSearch): Tabs+Gruppen+Elemente, Filter, Pfeil-/Enter-Navigation, Outside/Escape; Tab-Pinning via setPinned (LayoutOrder + Marker) — Tests  Obsidian hat globale Suche; Pinning ist AZ-Prism-Neuerung |

## Phase 4 — Themes und Configs

| # | Aufgabe | Status | Notizen |
| --- | --- | --- | --- |
| 4.1 | Theme-System: Tokens, Akzent, Transparenz, optische Eigenschaften | 🟡 | Token-System, Live-Akzent und Hintergrund-API automatisiert; visuelle Prüfung offen. |
| 4.2 | Theme-Editor: erstellen/speichern/laden, Vorschau, sanfter Wechsel | 🟡 | Theme-Auswahl, Akzent und Kopie speichern/laden; kein vollständiger Editor oder sanfter Theme-Übergang. |
| 4.3 | Standard-Theme „Neutral Dark" + „Light" | ✅ | Neutral Dark und Light, Token-Tests; visuelle Roblox-Prüfung offen. |
| 4.4 | Themes: Black-Red, Midnight, Sakura, Snowfall, Rain, Sunset, Paper, Ice, Cat Lounge, Bear, Matrix, Tag/Nacht | 🟡 | 15 Paletten insgesamt; keine zugesicherten animierten Wetter-/Figureneffekte; Roblox-Prüfung offen. |
| 4.5 | Itachi-Theme (Sharingan optional drehbar, Blut-Animation abschaltbar) | 📋 | Keine lizenzierten Artworks oder Sharingan-/Blut-Animation enthalten. |
| 4.6 | Eigene Hintergründe (Bild/Farbe), Transparenz, nur-Menü vs. gesamter Bildschirm | 🟡 | Farbe, Bild, Transparenz, Fenster/Vollbild; gegen Stubs getestet, Layering in Roblox offen. |
| 4.7 | Configs: erstellen/speichern/laden/umbenennen/löschen, Liste durchsuchen | 🟡 | Config-UI speichern/laden/löschen; Kern unterstützt Umbenennen, UI-Suche/Umbenennen fehlen; Executor-FS nötig. |
| 4.8 | Autoload, Bestätigung vor Löschen, Reset auf Default | 🟡 | Autoload und Löschbestätigung getestet; Reset auf Default fehlt. |
| 4.9 | Theme-Configs von Script-Configs trennen, Versionsbehandlung | 🟡 | Theme-/Script-Dateien getrennt; Versionsmigration fehlt. |
| 4.10 | Animationsqualität: voll/reduziert/aus, Speed, Effektstärke, Reduced-Motion, Effekt-Vorschau, Navigationsgeräusche mit Lautstärke | 🟡 | Qualität, Tempo, Reduced Motion, Vorschau; Effektstärke und Navigationsgeräusche fehlen. |

## Phase 5 — Erweiterungen

| # | Aufgabe | Status | Notizen |
| --- | --- | --- | --- |
| 5.1 | Eigene Icon-Bibliothek (Ziel 200+, konsistenter Stil, Such-/Kategorie-/Vorschau-API) | 🟡 | 53 registrierte Icons, Suche/Vorschau und optionaler Atlas-Hook; 200+ Ziel nicht erreicht, kein Atlas enthalten. |
| 5.2 | AZotify: Audio-ID-Eingabe, Play/Pause/Next/Prev, Volume, Fortschritt, Playlists, Favoriten, Repeat/Shuffle, verständliche Fehler, kein Auto-Play | 🟡 | Audio-ID, Play/Pause/Next/Prev, Volume, Repeat/Shuffle, Playlist/Favoriten im Speicher, Auswahl und manuell aktualisierter Fortschritt; Entfernen, Persistenz und automatische Fortschrittsanzeige fehlen; kein Roblox-Audio-Test. |
| 5.3 | Key-System-UI (Eingabe, Key merken, Ladezustand, Link, Ablaufdatum, eigener Prüfserver-Adapter) | 🟡 | Sichtbares Eingabefeld, Adapter und Ladezustand ohne Speicherung; kein Link, Ablaufdatum oder Key merken. Keine Sicherheitsgrenze. |
| 5.4 | Serverseitige Key-Prüfung (separates Backend, Geheimnisse nur serverseitig) | 📋 | Kein Backend geliefert; geschützte Aktionen müssen serverseitig autorisiert werden. |
| 5.5 | Spotify-Integration: Machbarkeit/Rechte/präzedenz geprüft und **ehrlich dokumentiert** | ✅ | Keine Spotify-Wiedergabe versprochen; Rechte/Roblox-Einschränkungen in docs/LIMITATIONS.md dokumentiert. |
| 5.6 | Fenster-Snapping, Sidebar-Komprimierung, Custom Cursor, Watermark (Obsidian-Parität) | 📋 | |
| 5.7 | Viewport-/Video-/Bild-Elemente | 📋 | |

## Phase 6 — Qualität und Veröffentlichung

| # | Aufgabe | Status | Notizen |
| --- | --- | --- | --- |
| 6.1 | API-Dokumentation mit Beispielen je Element | 🟡 | docs/API.md enthält Beispiele je Element; nicht in Roblox ausgeführt, API-Referenz nicht vollständig. |
| 6.2 | Beispielscript vollständig | 🟡 | examples/Example.luau aktualisiert; kein Roblox-Lauf, nicht jeder Kontrolltyp demonstriert. |
| 6.3 | Feature-Vergleich aktualisieren | ✅ | Feature-Vergleich aktualisiert, Grenzen und offene Punkte dokumentiert. |
| 6.4 | Roblox-/Executor-Einschränkungen dokumentieren | ✅ | docs/LIMITATIONS.md; Einschränkungen ohne Roblox-Test beschrieben. |
| 6.5 | Bekannte offene Fehler/fehlende Features ehrlich auflisten | ✅ | README-Status und docs/LIMITATIONS.md. |
| 6.6 | Lizenzhinweise (MIT von übernommenen Konzepten/Code, falls zutreffend) | ✅ | MIT-Lizenzdatei; Obsidian als Inspiration dokumentiert, kein übernommener Code/Assets. |

---

## Teststrategie (ehrliche Einordnung)

- **Automatisierte Tests (laufbar in diesem Repo):** Kernlogik (Farbkonversion,
  Signal-Semantik, Keybind-Parsing, Theme-Merging, Config-Serialisierung, Util,
  JSON, Animation-Policy) **plus** UI-Smoke (Fenster, Tabs, Gruppen, alle sechs
  Elemente, Loading, Notify, Unload) gegen Roblox-API-Stubs.
  Ausführung: `npm test` → `tests/run.mjs` (`@luau-rs/luau`, Luau-WASM).
  **Stand: 148 Tests, 0 Fehler (20 Dateien).**
- **Nicht automatisierbar hier:** echtes Roblox-GUI (Drag, Rendering, Gamepad-Fokus,
  Audio, Dateisystem der Umgebung). Solche Punkte werden als „manuell in Studio/
  Executor zu prüfen" gekennzeichnet und **nicht** als getestet ausgegeben.
- Kein Behaupten von „fehlerfrei", ohne Testnachweis.

### Standalone-Build

- `npm run build` erzeugt `dist/AZ-Prism.lua`; `loader.luau` lädt den Build von `main`, sobald diese Änderung dort gemergt ist. `npm run test:all` prüft Build-Konsistenz, 148 Unit-Tests und Bundle/Loader/Executor-Vorschau mit Mocks.
- Roblox Studio, HTTP-/Executor-Loader und echte TweenService-Gerätepfade sind nicht getestet. Kein veröffentlichter Release.
