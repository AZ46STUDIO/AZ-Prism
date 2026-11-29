-- AZ-Prism · Vorschau für kompatible Executor-Umgebungen
-- Zeigt vorhandene Features, verändert weder Spielfigur noch Spielwerte.
-- Benötigt game:HttpGet und loadstring. Kein Roblox-/Executor-Lauf verifiziert.
-- Nur erlaubte Bild-/Audio-Assets verwenden. Kein Audio-Autoplay.
-- Die Bibliotheksversion ist fest auf einen überprüfbaren Commit gesetzt.

local stage = "Initialisierung"
local function runPreview()
local BUNDLE_URL = "https://raw.githubusercontent.com/AZ46STUDIO/AZ-Prism/bfe350394d49004d1b69eb4c33bd7ac2dd5663e4/dist/AZ-Prism.lua"
if type(loadstring) ~= "function" then
    error("AZ-Prism Vorschau: loadstring wird in dieser Umgebung nicht unterstützt.")
end
stage = "Bibliothek herunterladen"
local ok, source = pcall(function() return game:HttpGet(BUNDLE_URL) end)
if not ok or type(source) ~= "string" then
    error("AZ-Prism Vorschau: Bibliothek konnte nicht geladen werden: " .. tostring(source))
end
stage = "Bibliothek kompilieren"
local chunk, compileError = loadstring(source)
if not chunk then error("AZ-Prism Vorschau: Kompilierung fehlgeschlagen: " .. tostring(compileError)) end
stage = "Bibliothek starten"
local AZ = chunk()

local function notify(title, message, kind)
    AZ.notify({ title = title, message = tostring(message), type = kind or "info", duration = 4 })
end
local function describe(value)
    if type(value) == "table" then
        local parts = {}
        for _, v in ipairs(value) do table.insert(parts, tostring(v)) end
        if #parts > 0 then return table.concat(parts, ", ") end
        if value.min ~= nil and value.max ~= nil then return tostring(value.min) .. " – " .. tostring(value.max) end
    end
    return tostring(value)
end

-- Loading Screen: die Schritte sind die tatsächlichen Aufbauphasen dieses Scripts.
stage = "Bildschirmgröße prüfen"
local width, height = 720, 500
local camera = workspace.CurrentCamera
if camera and camera.ViewportSize.X > 0 and camera.ViewportSize.Y > 0 then
    width = math.max(260, math.min(width, camera.ViewportSize.X - 20))
    height = math.max(220, math.min(height, camera.ViewportSize.Y - 20))
end
stage = "Ladebildschirm erstellen"
local loading = AZ.createLoading({
    title = "AZ-Prism Vorschau",
    width = math.min(460, width), height = math.min(300, height),
    steps = { "Fenster", "Steuerelemente", "Erweiterungen", "Fertig" },
})
loading:setStep(1, "Fenster erstellen")
stage = "Fenster erstellen"
local window = AZ.createWindow({ title = "AZ-Prism · Vorschau", width = width, height = height })
AZ.Config.setScope("AZPrismPreview") -- eigene Configs; niemals Zugangsdaten speichern

-- Startseite -----------------------------------------------------------------
local home = window:addTab({ id = "preview-home", label = "Start", icon = "nav.home" })
local intro = home:addGroup({ id = "preview-intro", title = "Willkommen" })
intro:addLabel({ id = "welcome", text = "Alle Beispiele sind harmlos und ändern keine Spielwerte.", wrap = true })
intro:addLabel({ id = "tip", text = "Links Tabs wählen; Inhalte und Tab-Liste lassen sich wischen. Einstellungen enthält Themes und Configs.", wrap = true })
intro:addButton({ id = "preview-notify", label = "Benachrichtigung zeigen", icon = "status.info", callback = function()
    notify("AZ-Prism", "Die Vorschau ist aktiv.", "success")
end })
intro:addButton({ id = "preview-search", label = "Globale Suche öffnen", icon = "search", callback = function()
    window:openSearch()
end })
local pinned = false
intro:addButton({ id = "preview-pin", label = "Start-Tab an-/abheften", icon = "action.pin", callback = function()
    pinned = not pinned
    home:setPinned(pinned)
    notify("Anheften", pinned and "Start ist angeheftet." or "Start ist nicht mehr angeheftet.")
end })
intro:addButton({ id = "preview-fullscreen", label = "Vollbild umschalten", callback = function()
    window:toggleFullscreen()
end })
intro:addButton({ id = "preview-unload", label = "Vorschau vollständig beenden", risky = true, callback = function()
    AZ.Dialog.confirm("Vorschau beenden?", "Das Fenster und seine Ressourcen werden entfernt.", function()
        AZ.unload()
    end, { critical = true })
end })

stage = "Elemente aufbauen"
loading:setStep(2, "Steuerelemente aufbauen")

-- Basis-Elemente --------------------------------------------------------------
local controls = window:addTab({ id = "preview-controls", label = "Elemente", icon = "nav.settings" })
local basic = controls:addGroup({ id = "preview-basic", title = "Basis", description = "Schalter, Slider, Text und Reset" })
basic:addLabel({ id = "demo-label", text = "Label – darunter ein Trenner" })
basic:addDivider({ id = "demo-divider" })
basic:addButton({ id = "demo-loading-button", label = "Ladezustand anzeigen", icon = "action.load", callback = function(button)
    button:setLoading(true)
    task.delay(1.5, function()
        if not button._destroyed then button:setLoading(false) end
    end)
end })
basic:addToggle({ id = "demo-toggle", label = "Beispielschalter", default = false, tooltip = "Dieser Schalter verändert keine Spielwerte.", callback = function(value)
    notify("Schalter", value and "An" or "Aus")
end })
basic:addSlider({ id = "demo-slider", label = "Slider mit Reset", min = 0, max = 100, default = 40, resettable = true, callback = function(value)
    print("[AZ-Prism Vorschau] Slider:", value)
end })
basic:addInput({ id = "demo-text", label = "Textfeld (keine Geheimnisse)", default = "Hallo!", placeholder = "Text eingeben", persist = false, callback = function(value)
    print("[AZ-Prism Vorschau] Text:", value)
end })
basic:addSegmented({ id = "demo-mode", label = "Modus", options = { "Einfach", "Erweitert" }, default = "Einfach" })
basic:addInput({ id = "demo-dependent", label = "Nur bei Erweitert sichtbar", default = "Optional", persist = false, dependsOn = { id = "demo-mode", value = "Erweitert" } })
basic:addKeybind({ id = "demo-keybind", label = "Taste auswählen", default = "J", callback = function(value)
    notify("Tastenbelegung", describe(value))
end })

-- Auswahl, Farbe und Medien ---------------------------------------------------
local selections = controls:addGroup({ id = "preview-selections", title = "Auswahl & Farbe", side = "right" })
selections:addDropdown({
    id = "demo-select", label = "Einzelauswahl", searchable = true, default = "neutral",
    options = {
        { value = "neutral", label = "Neutral", category = "Stil", description = "Ruhiger Stil", icon = "nav.home" },
        { value = "warm", label = "Warm", category = "Stil", description = "Warmer Stil", icon = "theme.sunset" },
        { value = "cool", label = "Kühl", category = "Stil", description = "Kühler Stil", icon = "effect.ice" },
    }, callback = function(value) notify("Auswahl", describe(value)) end,
})
selections:addDropdown({ id = "demo-multi", label = "Mehrfachauswahl", multi = true, searchable = true, options = { "Eins", "Zwei", "Drei", "Vier" }, callback = function(value)
    print("[AZ-Prism Vorschau] Auswahl:", describe(value))
end })
selections:addColorPicker({ id = "demo-color", label = "Color Picker · HEX/RGB/Alpha", default = "#7C93FF", alpha = 0.8, callback = function(hex)
    print("[AZ-Prism Vorschau] Farbe:", hex)
end })
selections:addRangeSlider({ id = "demo-range", label = "Bereich", min = 0, max = 100, default = { 25, 75 }, callback = function(value)
    print("[AZ-Prism Vorschau] Bereich:", describe(value))
end })
selections:addIconPicker({ id = "demo-icon", label = "Icon mit Suche", default = "nav.home", callback = function(value)
    print("[AZ-Prism Vorschau] Icon:", value)
end })
selections:addImagePicker({ id = "demo-image", label = "Roblox-Bild-ID", allowEmpty = true, callback = function(value)
    print("[AZ-Prism Vorschau] Bild:", value)
end })
local progress = selections:addProgress({ id = "demo-progress", label = "Fortschritt", max = 100, value = 35, showValue = true })
selections:addButton({ id = "demo-progress-next", label = "Fortschritt erhöhen", callback = function()
    local nextValue = progress:getValue() + 20
    progress:setValue(if nextValue > 100 then 0 else nextValue)
end })

-- Dialog, Kontextmenü, Untertabs, Background ----------------------------------
local extras = window:addTab({ id = "preview-extras", label = "Extras", icon = "effect.star" })
local dialogsTab = extras:addSubTab({ id = "preview-dialogs", label = "Dialoge" })
local backgroundTab = extras:addSubTab({ id = "preview-backgrounds", label = "Hintergrund" })
local dialogs = dialogsTab:addGroup({ id = "preview-dialog-group", title = "Dialoge & Menüs" })
dialogs:addButton({ id = "demo-confirm", label = "Bestätigungsdialog", callback = function()
    AZ.Dialog.confirm("Bestätigung", "Dies ist nur eine Vorschau. Es wird nichts gelöscht.", function()
        notify("Dialog", "Bestätigt.", "success")
    end)
end })
dialogs:addButton({ id = "demo-menu", label = "Kontextmenü öffnen", callback = function()
    AZ.ContextMenu.open({ position = { x = 80, y = 100 }, items = {
        { label = "Hinweis anzeigen", icon = "status.info", callback = function() notify("Menü", "Menüpunkt gewählt.") end },
        "-",
        { label = "Deaktiviert", disabled = true },
        { label = "Mehr", submenu = { { label = "Unterpunkt", callback = function() notify("Menü", "Unterpunkt gewählt.") end } } },
    } })
end })
local background = backgroundTab:addGroup({ id = "preview-bg-group", title = "Fensterhintergrund" })
background:addButton({ id = "demo-background-on", label = "Dunkle Hintergrundfarbe", callback = function()
    window:setBackground({ color = Color3.fromRGB(34, 39, 49) })
end })
local backgroundImage = background:addImagePicker({ id = "demo-bg-image", label = "Eigenes Roblox-Bild", allowEmpty = true })
background:addButton({ id = "demo-background-image", label = "Bild als Hintergrund nutzen", callback = function()
    local image = backgroundImage:getValue()
    if not image then
        notify("Hintergrund", "Bitte zuerst eine erlaubte Bild-ID eingeben.", "warning")
        return
    end
    window:setBackground({ image = image, transparency = 0.25 })
end })
background:addButton({ id = "demo-background-off", label = "Hintergrund zurücksetzen", callback = function()
    window:clearBackground()
end })

stage = "Erweiterungen aufbauen"
loading:setStep(3, "Erweiterungen aufbauen")

-- AZotify: keine vorgegebenen Audiodateien und kein automatisches Abspielen.
local audioOk, audioOrError = pcall(function() return AZ.createAudioPlayer() end)
if audioOk then
    AZ.AZotify.build(window, audioOrError, function(message) notify("AZotify", message, "warning") end)
else
    warn("[AZ-Prism Vorschau] Audio nicht verfügbar:", audioOrError)
end

-- Nur eine lokale UI-Demonstration. Es wird kein Key akzeptiert oder gespeichert.
local verifier = AZ.createKeySystem(function(_key)
    return { ok = false }
end)
AZ.KeySystem.build(window, verifier, function(ok, message)
    notify("Key-Demo (nicht sicher)", ok and "Akzeptiert" or (message or "Demo: Kein Schlüssel wird akzeptiert."), ok and "success" or "warning")
end)

-- Einstellungen zuletzt hinzufügen; Autoload für diese reine Vorschau aus.
-- Dateizugriff und Config-Autoload hängen von der jeweiligen Umgebung ab.
stage = "Einstellungen aufbauen"
AZ.Settings.build(window, { autoload = false })

stage = "Fenster anzeigen"
loading:setStep(4, "Fertig")
loading:complete()
window:show()
notify("AZ-Prism", "Vorschau bereit. Themes und Animationen findest du unter Einstellungen.", "success")

return window
end

local ok, result = pcall(runPreview)
if ok then return result end

local message = "AZ-Prism Vorschau · " .. stage .. "\n" .. tostring(result)
warn(message)
-- A fallback that does not depend on AZ-Prism. Also report the error in the
-- executor console; creating a diagnostic GUI may itself be blocked.
pcall(function()
    local player = game:GetService("Players").LocalPlayer
    local parent = player and player:FindFirstChildOfClass("PlayerGui")
    if not parent then return end
    local gui = Instance.new("ScreenGui")
    gui.Name = "AZPrismPreviewError"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 2000
    gui.Parent = parent
    local label = Instance.new("TextLabel")
    label.Name = "ErrorMessage"
    label.Size = UDim2.new(0.9, 0, 0, 180)
    label.Position = UDim2.new(0.05, 0, 0.2, 0)
    label.BackgroundColor3 = Color3.fromRGB(38, 30, 34)
    label.TextColor3 = Color3.fromRGB(255, 235, 235)
    label.TextSize = 15
    label.TextWrapped = true
    label.Text = message .. "\nBitte Screenshot an den Entwickler senden."
    label.Parent = gui
    local close = Instance.new("TextButton")
    close.Name = "Close"
    close.Size = UDim2.new(0, 100, 0, 36)
    close.Position = UDim2.new(0.5, -50, 0.2, 185)
    close.Text = "Schließen"
    close.Parent = gui
    close.MouseButton1Click:Connect(function() gui:Destroy() end)
end)
error(message, 0)
