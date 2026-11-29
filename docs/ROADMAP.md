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
| 2.8 | PC-Bedienung: Maus/Tastatur, frei belegbare Hotkeys | 🟡 | `Keybind`-Kern (Parse/Format/Match/Registry) 12 Tests grün; Live-Keybind-UI + Input-Verdrahtung fehlt |
| 2.9 | Grundlegende Controller-Bedienung (Fokusr Rahmen, Navigation, A/B, Fokuswiederherstellung) | 🟡 | `Input.attachFocusRing`/`makeSelectable`/`setSelection` implementiert; Gamepad-Verhalten nur manuell in Roblox prüfbar |
| 2.10 | Professioneller Loading Screen mit echten Ladephasen + Fehlerseite | 🟡 | `Loading` implementiert (Steps, Spinner/Check, Fehlerbanner); Lifecycle im Smoke-Test, Optik manuell |
| 2.11 | Vollständiges Unload: Connections, UI, Ressourcen freigeben | ✅ | `Resources`-Registry (Root + Window-Child), idempotentes `unload()` inkl. `onUnload`-Callbacks — Test grün |
| 2.12 | Dokumentation Hide/Minimize/Close/Unload-Unterschiede | ✅ | Lebenszyklus-Tabelle in `docs/ARCHITECTURE.md`, Verhalten in `README.md` („Lifecycle") |
| 2.13 | Minimale Elemente für ein nutzbares Grundgerüst (Label, Button, Toggle, Slider, Input, Divider, Tooltip) | 🟡 | Sechs Elemente implementiert + Smoke-Test (Set/Get/Disable/Destroy); Tooltip fehlt noch |
| 2.14 | Beispielscript (`examples/Example.luau`) | 🟡 | geschrieben, noch nicht in Roblox ausgeführt |
| 2.15 | Automatisierte Tests für Kernlogik (Signal, Color, Keybind, Theme, Config, Util) | ✅ | `tests/run.mjs` (@luau-rs/luau) + Roblox-Stubs; **122 Tests grün** (Core + UI + Dropdown + ColorPicker + Phase-3-Rest); **kein** Roblox-Laufzeittest |

## Phase 3 — UI-Elemente

| # | Aufgabe | Status | Notizen |
| --- | --- | --- | --- |
|  3.1 | Buttons mit Icon + Ladezustand | ✅ | Button: Icon, risky-Style, setLoading (Spinner, Klicks gesperrt), setIcon/setText — Tests |
| 3.2 | Schalter, ggf. Mehrzustand-Schalter | ✅ | Segmented (2..N Optionen) mit Tests |
| 3.3 | Slider (Wert) + **Range-Slider (min/max)** — Eigenentwicklung, Obsidian hat das nicht | ✅ | RangeSlider (zwei Griffe, lo<=hi, Tastatur/DPad) mit Tests |
| 3.4 | Textfelder: Standard, Nummern, mehrzeilig, Passwort, Verify/Reset | ✅ | Input: multi-line, numeric, password, verify/Reset — Tests in 09 |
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
| 4.1 | Theme-System: Tokens, Akzent, Transparenz, optische Eigenschaften | 📋 | |
| 4.2 | Theme-Editor: erstellen/speichern/laden, Vorschau, sanfter Wechsel | 📋 | |
| 4.3 | Standard-Theme „Neutral Dark" + „Light" | 📋 | |
| 4.4 | Themes: Black-Red, Midnight, Sakura, Snowfall, Rain, Sunset, Paper, Ice, Cat Lounge, Bear, Matrix, Tag/Nacht | 📋 | Keine reinen Umfärbungen — je eigene Akzent-/Effektidentität |
| 4.5 | Itachi-Theme (Sharingan optional drehbar, Blut-Animation abschaltbar) | 📋 | Nur mit nutzbaren Rechten an Bildern; Upload durch Nutzer, keine urheberrechtlich fremden Assets im Repo |
| 4.6 | Eigene Hintergründe (Bild/Farbe), Transparenz, nur-Menü vs. gesamter Bildschirm | 📋 | Roblox-Asset-Regeln beachten |
| 4.7 | Configs: erstellen/speichern/laden/umbenennen/löschen, Liste durchsuchen | 📋 | `src/Core/Config.luau`; braucht Executor-Dateizugriff |
| 4.8 | Autoload, Bestätigung vor Löschen, Reset auf Default | 📋 | |
| 4.9 | Theme-Configs von Script-Configs trennen, Versionsbehandlung | 📋 | |
| 4.10 | Animationsqualität: voll/reduziert/aus, Speed, Effektstärke, Reduced-Motion, Effekt-Vorschau, Navigationsgeräusche mit Lautstärke | 📋 | |

## Phase 5 — Erweiterungen

| # | Aufgabe | Status | Notizen |
| --- | --- | --- | --- |
| 5.1 | Eigene Icon-Bibliothek (Ziel 200+, konsistenter Stil, Such-/Kategorie-/Vorschau-API) | 📋 | Roblox kann SVG nicht direkt rendern → geplante Auslieferung als PNG-Atlas (self-hosted Upload durch Entwickler) + Glyph-Fallback; tatsächliche Zahl am Ende ehrlich melden |
| 5.2 | AZotify: Audio-ID-Eingabe, Play/Pause/Next/Prev, Volume, Fortschritt, Playlists, Favoriten, Repeat/Shuffle, verständliche Fehler, kein Auto-Play | 📋 | Nur in der jeweiligen Erfahrung verfügbare Audio-IDs; keine Spotify-Zusage |
| 5.3 | Key-System-UI (Eingabe, Key merken, Ladezustand, Link, Ablaufdatum, eigener Prüfserver-Adapter) | 📋 | Lokale Prüfung ≠ Sicherheit — Bedrohungsmodell dokumentieren |
| 5.4 | Serverseitige Key-Prüfung (separates Backend, Geheimnisse nur serverseitig) | 📋 | Nur implementieren, wenn sauber machbar |
| 5.5 | Spotify-Integration: Machbarkeit/Rechte/präzedenz geprüft und **ehrlich dokumentiert** | 📋 | Verdächtig nicht machbar über Roblox-Audio; Prüfung ≠ Zusage |
| 5.6 | Fenster-Snapping, Sidebar-Komprimierung, Custom Cursor, Watermark (Obsidian-Parität) | 📋 | |
| 5.7 | Viewport-/Video-/Bild-Elemente | 📋 | |

## Phase 6 — Qualität und Veröffentlichung

| # | Aufgabe | Status | Notizen |
| --- | --- | --- | --- |
| 6.1 | API-Dokumentation mit Beispielen je Element | 📋 | `docs/API.md` |
| 6.2 | Beispielscript vollständig | 📋 | |
| 6.3 | Feature-Vergleich aktualisieren | 📋 | laufend |
| 6.4 | Roblox-/Executor-Einschränkungen dokumentieren | 📋 | `docs/LIMITATIONS.md` |
| 6.5 | Bekannte offene Fehler/fehlende Features ehrlich auflisten | 📋 | `README.md` („Status") |
| 6.6 | Lizenzhinweise (MIT von übernommenen Konzepten/Code, falls zutreffend) | 📋 | Eigene Implementierung bevorzugt; falls Code/Assets aus Obsidian übernommen werden: MIT-Attribution |

---

## Teststrategie (ehrliche Einordnung)

- **Automatisierte Tests (laufbar in diesem Repo):** Kernlogik (Farbkonversion,
  Signal-Semantik, Keybind-Parsing, Theme-Merging, Config-Serialisierung, Util,
  JSON, Animation-Policy) **plus** UI-Smoke (Fenster, Tabs, Gruppen, alle sechs
  Elemente, Loading, Notify, Unload) gegen Roblox-API-Stubs.
  Ausführung: `npm test` → `tests/run.mjs` (`@luau-rs/luau`, Luau-WASM).
  **Stand: 122 Tests, 0 Fehler.**
- **Nicht automatisierbar hier:** echtes Roblox-GUI (Drag, Rendering, Gamepad-Fokus,
  Audio, Dateisystem der Umgebung). Solche Punkte werden als „manuell in Studio/
  Executor zu prüfen" gekennzeichnet und **nicht** als getestet ausgegeben.
- Kein Behaupten von „fehlerfrei", ohne Testnachweis.
