# Limitations and security

## Runtime and delivery

Automated tests execute Luau in WASM with Roblox API stubs. No Studio, live Roblox experience, executor, actual touch/gamepad device, network audio or real TweenService has been tested. Mock success is not evidence of visual quality, performance, asset permissions or compatibility. Validate dragging/resizing, focus restoration, A/B and keyboard navigation, small screens, picker interaction and cleanup on actual devices before release.

The generated `dist/AZ-Prism.lua` is a self-contained bundle and `loader.luau` downloads it for environments supporting `game:HttpGet` and `loadstring`; neither HTTP nor execution has been tested in an actual executor. Standard Roblox Studio normally requires the module-tree/Rojo installation, not the client-side HTTP loader. There is no published release or icon atlas PNG. A raw source tree cannot be loaded with one `loadstring` call. Remote code can change: pin a reviewed commit or release and only trust known sources. Glyph rendering varies by font. The registry contains 53 built-in icons, not the 200+ target.

## Files and privacy

The config backend uses executor-specific file APIs, unavailable in standard Roblox scripts. Errors are returned when unavailable; the mock filesystem is not a substitute for executor testing. Files are unencrypted JSON. The default settings collector excludes arbitrary text unless explicitly opted in and excludes `sensitive`/password inputs; custom `getData` and direct `Config.saveConfig` calls are not scrubbed. Do not put keys, tokens or personal data into configs. `password = true` fails closed because Roblox `TextBox` has no `Password` property; no masking is implemented. The key UI explicitly uses visible, non-persisted text and clears it after submit.

Autoload is attempted when the settings tab is built, so build it after app controls; programmatic value restores do not invoke application callbacks. Config schema migration/versioning, reset-to-default UI, config search and rename UI are not implemented.

## Security boundary

The KeySystem is an optional client UI and adapter, **not authentication or authorization**. Clients can modify or bypass it. Protect every privileged operation on the server, validate and authorize every request there, and keep secrets server-side. The repo supplies no production key backend, persistent key storage, expiry/revocation, rate limiting, anti-replay system or secure transport integration. Never treat a local or remote UI success message as proof that an operation is authorized.

## Audio and external assets

AZotify does not autoplay and plays only Roblox audio asset IDs accessible to the experience. Playback can fail due to rights, moderation, privacy, availability, or networking, sometimes asynchronously; the current API cannot reliably detect every such failure. Only use licensed/permitted assets. Playlists and favorites are memory-only; removal, persistence and automatic progress updates are missing. No Spotify streaming or Spotify-to-Roblox Audio integration is supplied or promised: licensing and Roblox asset access prevent assuming such a connection. No third-party anime art, Itachi images or music are bundled.

## Visual features

Theme packs are palettes, not full animated weather or character effects. Itachi, animated Sharingan/blood, 200+ curated icons, custom cursor, snapping, watermark, viewport/video components and sort-by-drag are not delivered. Color picker presets, favorites, previous-color display and comprehensive device testing remain open. There is no upscaling feature; upscaling cannot create genuine missing 4K detail. Audio controls for UI navigation are not provided. An image background needs a permitted Roblox asset and needs real-client layering tests.

## Preview diagnostics

The earlier preview was pinned to a bundle containing invalid `Enum.Font.GothamSemibold` references, which can prevent startup in Roblox. The updated preview pins a corrected build and shows a fallback error message if possible. The strict property/enum fixtures are still simulations, not an executor or Roblox test.
