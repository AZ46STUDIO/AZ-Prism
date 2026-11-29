# AZ-Prism — Designsprache

Stand: 2026-11-29

Grundhaltung: **ruhig, hochwertig, gut lesbar.** Kein generisches
KI-Standarddesign, kein Neon-/Cyber-/Cyberpunk-Look, nichts „cringe".
Der neutrale dunkle Stil ist immer die Basis; thematische Varianten sind
optionale Zutaten, die ihn nie ersetzen.

## 1. Farbmodell (Tokens)

Alle Farben sind **Tokens**, nie Hardcodes in Elementen.

### 1.1 Standard-Theme „Neutral Dark" (Vorschauwerte)

| Token | Wert | Verwendung |
| --- | --- | --- |
| `bg.base` | `#131519` | Fensterhintergrund |
| `bg.surface` | `#191C21` | Panels, Gruppen-Innenflächen |
| `bg.elevated` | `#20242B` | Dropdowns, Popover, Dialoge |
| `bg.input` | `#15181D` | Eingabefelder, Slider-Tracé |
| `outline.subtle` | `#272C34` | Trennlinien, ruhige Ränder |
| `outline.strong` | `#363C46` | aktive Ränder, Konturen |
| `text.primary` | `#E9ECF1` | Haupttext (Kontrast ≥ 7:1 auf `bg.base`) |
| `text.secondary` | `#A6ADB8` | Beschreibungen, Labels |
| `text.muted` | `#767E8A` | Platzhalter, inaktive Tabs |
| `accent.default` | `#7C93FF` | primäre Aktion, aktiver Tab, Fokus |
| `accent.hover` | `#8FA4FF` | Hover |
| `accent.subtle` | `rgba(124,147,255,.14)` | Akzentflächen, Badges |
| `accent.onAccent` | `#0E1116` | Text auf Akzentfläche |
| `status.success` | `#4FBF8B` | Erfolg |
| `status.warning` | `#E0A63C` | Warnung |
| `status.danger` | `#E5645C` | Fehler, destruktiv |
| `focus.ring` | `accent.default` | Gamepad-/Tastatur-Fokusring |

Der Akzent ist ein **gedämpftes Periwinkle-Blau** — spürbar, aber nicht
leuchtend; kombiniert mit fast neutralkalen Grautönen. Die Logo-Idee
(Prisma → gebrochenes Licht) erlaubt sparsame Spektral-Details (Progress-
Verlauf, Logo-Prismen) ohne dass das UI „bunt" wird.

### 1.2 Helles Theme (Phase 4)

Gleiche Token-Struktur, Werte getauscht (`bg.base #F5F6F8`, Text dunkel …),
Akzent minimal abgedunkelt für Kontrast auf hellem Grund.

### 1.3 Thematische Themes (Phase 4, optional)

Jedes Thema definiert **eigene** Tokens inkl. eigenem Akzent und optionalen
Effekt-Flags — keine reinen Umfärbungen:

| Theme | Identität (geplant) |
| --- | --- |
| Black-Red | tiefes Schwarz, gedämpftes Blutrot, schmale Kanten |
| Midnight | dunkles Blau, zurückhaltende helle Akzente, weiche Schatten |
| Sakura | dunkler Grund, sanftes Blüten-Pink, dezente Petal-Partikel |
| Snowfall | kühles Grau-Blau, ruhiger Schneefall (langsam, wenig) |
| Rain | dunkel, feuchte Oberfläche, animierter Regen am Fensterrand |
| Sunset | warme Verläufe (Bernstein→Rosé), kein Neonton |
| Paper | helles, ruhiges „Papier" mit feiner Textur-Andeutung |
| Ice | blassem Blau, Kristall-Kanten am Fensterrand |
| Cat Lounge | süß, buttermilch/pastellig, Pfoten-/Whisker-Detail |
| Bear | Honig-Braun, weiche Ecken, ruhiger „Pelz"-Rahmen |
| Matrix | optional bewegte Zeichen (standardmäßig **aus**, nie Default) |
| Itachi | Sharingan-Rad optional langsam rotierend, Blut-Tropfen optional, beide abschaltbar; hochwertiger dunkler Hintergrund |
| Tag/Nacht | Tag-Nacht-Variante je Theme, wo sinnvoll |

Regel: thematische Effekte laufen **immer** über die Effekt-Qualitätsstufe
und sind abschaltbar; nichts davon ist zwingend für die Nutzung nötig.

## 2. Typografie

| Rolle | Font | Größe / Zeilenhöhe |
| --- | --- | --- |
| Fenstertitel | GothamSemibold | 17 / 20 |
| Tab-Label | GothamMedium | 14 / 18 |
| Gruppentitel | GothamSemibold | 13 / 16, Tracking +0.2, optional versal |
| Element-Label | GothamMedium | 14 / 18 |
| Beschreibung/Hilfe | GothamMedium | 12 / 16, `text.secondary` |
| Mono-Werte (Hex, IDs) | Code (`rbxasset://fonts/SourceCodePro.ttf` via FontFace, Fallback RobloxMono) | 12 / 15 |

- Fließtext nie unter 12 px effektiv; `UIScale` erlaubt Gesamtskalierung.
- Einzige Schriftfamilie (Gotham) → keine Stilbrüche; Hierarchie über
  Größe, Gewicht und Farbe, nicht über effekte.

## 3. Raster & Abstände

- Basiseinheit **4 px**: `4, 8, 12, 16, 24, 32`.
- Innenabstand Gruppe: 12; zwischen Elementen: 8; Label→Control: 6.
- Fensterinnenabstand Content: 16.
- Sidebar-Breite Default 168 px (min 132, max 240, resizable).
- Mindest-Fenstergröße 560×360; Standard 660×440; `minWidth/Height`
  konfigurierbar.

## 4. Formen & Oberflächen

| Objekt | Radius |
| --- | --- |
| Fenster | 12 |
| Panel/Gruppe | 8 |
| Eingabefeld/Button | 6 |
| Dropdown-Menü | 8 |
| Chips/Badges/Pills | 999 |
| Fokusring | 8 (Stroke 2 px, 30 % Offset-Effect) |

- **Tiefe per 1-px-Strokes statt harter Schatten:** Fensteraußenkante
  `outline.subtle` + optionaler, sehr weicher, dunkler Schatten
  (`Shadow`-Frame mit Verlauf, Stärke 0.18).
- Innenflächen leicht heller als Basis → „gestapeltes Papier", kein
  Neon-Glow.
- Hover: Flächenwechsel um eine Stufe (`surface → elevated`), 120 ms.
- Pressed: 1 % Skalierung (0.99) statt Sprung.

## 5. Motion

| Anlass | Stil | Dauer (bei Speed 1) |
| --- | --- | --- |
| Fenster öffnen | Fade + Scale 0.97→1 + Y +8→0 | 220 ms, `Out(Quint)` |
| Fenster schließen | invers, dann `Visible=false` | 160 ms, `In(Quad)` |
| Minimieren | Zusammenfahren zu Leiste, Inhalt blenden aus | 200 ms |
| Tabwechsel | Fade + 6 px Slide in Richtung des Wechsels | 160 ms |
| Gruppe auf/zu | Height-Tween + Chevron-Rotation | 180 ms |
| Dropdown | Fade + Y −6→0 | 140 ms |
| Hover/Fokus | Farbwechsel | 120 ms |
| Erfolgs-Bestätigung (Speichern) | Check-Pfad zeichnen (2 Steps) + kurz Akzentblitz | 320 ms |

- Alles über `Animation`-Settings (Qualität/Speed/Strength) steuerbar.
- Keine Dauer-Idle-Animationen im Standard-Theme; nur thematische Effekte
  (Matrix, Rain …) — standardmäßig **aus**.

## 6. Logo

- **AZ-Prism-Marke:** gleichseitiges Prisma als Outline (3 Linien aus
  gedrehten Frames), einfallender Lichtstrahl links, austretende
  Spektralfächer-Strahlen rechts (3–4 feine Linien in gedämpften
  Spektraltönen) — alles Code, **kein** Bild-Asset nötig.
- Wortmarke „AZ-PRISM" mit weitem Tracking, `text.primary`.
- Optionale Dezent-Animation: langsame Licht-„Wanderung" im Strahl
  (Helligkeits-Puls, 4 s, ±6 %) — abschaltbar, Teil der Effekt-Qualität.
- Loading-Screen nutzt dieselbe Marke größer + Phasen-Liste.

## 7. Icon-Sprache

- Einheitlich: **24er-Grid, 1.75 Strichstärke, runde Kappen, 2 px
  Innenabstand** — konsequent über alle Kategorien (Waffen, Navigation,
  Musik …).
- Auslieferung: Glyph-Fallback (Unicode) für Kern-UI ab Tag 1;
  PNG-Atlas (selbst generiert, Upload durch Entwickler) als Upgrade in
  Phase 5; nie Annahme, dass Roblox SVG rendert.
- Icons erben `text.secondary`, aktiviert `accent.default`.

## 8. Feedback & Zustände

- **Disabled:** 45 % Deckkraft + kein Hover + Tooltip „warum".
- **Risky/Destruktiv:** `status.danger` Text/Stroke, nie volle rote Fläche
  (ruhiger, klar lesbar).
- **Ladezustand:** Button behält Breite, Label → Spinner-Frame
  (3-Punkt oder Ring, „reduced" = Text „…").
- **Fehler:** Notification mit `status.danger`-Kante, verständlicher Text
  („Audio-ID nicht verfügbar in dieser Erfahrung"), nie roher Lua-Error.
- **Tooltips:** dunkles `bg.elevated`, max. 260 px breit, 12 px Text,
  erscheint nach 350 ms Hover bzw. sofort bei Fokus.

## 9. Barriere-/Lesbarkeitsregeln

- Textkontrast min. 4.5:1 (besser 7:1 für Fließtext).
- Fokusring nie nur farbig — auch 2 px Stroke sichtbar.
- Touch-Targets ≥ 28 px Höhe (Slider-Griff optisch kleiner, Trefferfläche 28).
- Keine Information nur über Farbe (z. B. Fehler zusätzlich mit Symbol).
- Bei `reducedMotion`/„off" bleiben alle Zustände klar erkennbar.
