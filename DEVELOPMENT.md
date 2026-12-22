# Working on Kanto Gear

Kanto Gear is a Lua mod for Recomp. `mod/kanto_gear/main.lua` connects its
modules in a defined order. Start with the responsible module below rather
than adding screen or game logic to the entry point.

## Project map

These paths are relative to `mod/kanto_gear/`.

| Directory | Responsibility |
| --- | --- |
| `core/` | Fonts, colors, layout rules, settings, Discovery and touch guards. |
| `runtime/` | Session state, app navigation, input, rendering and Recomp hooks. App wiring is in `bootstrap.lua`; hooks are in `hooks.lua`. |
| `adapters/gen1_2/` | Active native GB/GBC menus from Red through Crystal, previously named `legacy_*`. |
| `adapters/gen3/` | Native FireRed, LeafGreen, Ruby, Sapphire and Emerald integration. `models/` reads data; `ui/menus/` builds menu projections; `progress/` evaluates objectives. |
| `adapters/` | Shared start-menu, map and Pokédex interfaces. |
| `features/` | Notes, Stamps, Moments, Shiny Hunt, notifications, Silph Connect, gifts and berries. |
| `models/` | Pokémon information, summaries, evolutions and habitats. |
| `ui/pages/` | Shared screen geometry and interactions. |
| `ui/skins/` | Pokégear and C-Gear drawing; `apps/` holds app screens and `native/` holds native companion views. |
| `ui/base/` | Shared drawing helpers and base methods still used by the skins. |
| `ui/fonts/`, `fonts/` | Fonts, metrics, fallbacks and licenses. |
| `i18n/` | Built-in UI catalogs and language selection. |
| `phone/` | Local pairing, browser display, transport and video decoding. |
| `tests/` | Automated fixtures; excluded from the mod ZIP. |

At the repository root, `tools/` holds verification and preview tools, and
`screenshots/` holds README images. Large catalogs and `ui/skins/icon_art.lua` are mostly data.
The QR library under `vendor/` is third-party code with its own license.

## Contracts to preserve

- Pass runtime dependencies explicitly. Mutable session data belongs in
  `session`, graphics state in `render`. Do not retain a local copy of a canvas
  that can be replaced. Keep existing storage paths and formats.
- Build the complete UI through `ui/init.lua`; `ui/base/init.lua` alone does
  not include the skins. Share geometry between drawing and hit testing.
  Inspect enlarged Gen 1/2 Light/Dark previews in both skins. Disabled, covered
  and no-op controls must not animate on touch.
- Native handlers own game input, inventory, money, Pokémon and save writes.
  Reject stale menu projections and input during native animations. Keep the
  native UI visible for unsupported states and when Gear loses display ownership.
- Gen 3 views read live values from `Game3.session`; `Game3.save` is a serialized
  snapshot. Keep the raw host instance for native commands and persistence.
  Do not mutate or serialize a projected view. Preserve internal species IDs
  and native box slots; regional Dex order is not a National Dex prefix.
- Progress reads script evidence and flags without executing scripts or
  changing progress. A hidden object alone does not prove receipt; unknown
  evidence must not award completion. Edition policies live in
  `adapters/gen3/progress/policies.lua` and need positive and negative tests.
- `Game path [games]: reason`, `Host path` and `Mod path` comments explain
  exceptions at their responsible block. `adapter.hoenn` includes all three
  Hoenn games; `adapter.rs` excludes Emerald. `options.firered` covers FRLG.
  Summary `view.gen2` also describes capabilities shared with Gen 3.
  `__gen3uiBag*` belongs to an external Gen 1 UI mod.
- Native map renderers own their cached batches, not Recomp's atlas textures.
  Release batches on eviction; retain terrain through ordinary menu transitions
  and invalidate it for terrain mutations or save replacement.
- Phone mode is opt-in, unencrypted private-network HTTP/WebSocket. Keep OS
  entropy, expiring single-use credentials, authentication/origin checks and
  bounded queues. Keep `phone/video.lua` and `phone/phone_decoder.js` compatible.
  Disconnect, heartbeat expiry, mode/game changes and browser focus loss must
  release phone-owned input without disturbing physical controls.
- Silph Connect reuses Recomp's shared online connection and events. Do not add
  another connection or per-frame network polling. Presence does not authorize
  battle/trade handoffs or bypass native arena restrictions. Validate state
  before actions and open native menus through the input step.

## Tests and previews

Gear's output uses one proportional scale and a physical-pixel-aligned origin.
`integer_scaling` defaults to false; true floors enlargements at 1x and above,
while smaller areas still use proportional minification. Touch coordinates use
the rectangle actually drawn. Keep game-output scaling independent of Gear.
For separate outputs, feature-detect `secondScreen.scalingAvailable()` before
using `auto:fit`, `secondary:fit`, `handheld:fit` or the corresponding `:integer`
preferences. A Lua-only host update does not establish support in an older APK.
The browser draws decoded pixels onto a separate physical output canvas with
nearest sampling; its source canvas and transport dimensions stay unchanged.

The Pokégear and PokéNav Store apps use detached native device state in
`runtime/device_apps.lua`. Their private touch input never consumes or queues
game buttons, and their device layers must not remain on the game's modal
stack. Native-menu openings retain their normal screens and controls. PokéNav
features without a Gear projection draw their native pixels below, with local
touch keys; the field keeps hardware input.
Installing either device also offers optional Home widgets for its individual
cards or main-menu features. Shortcuts use the device's own unlock inventory,
enter the native section once its opening animation finishes, and retain the
same private touch input as the full app.

### API 3 host contract

Gear opts into API 3, available in Gen1Recomp 0.3.93 and newer. The release
fixtures use the exact 0.4.20 source
(`ed201a9c35ca04aea5cc5cbd255173ede3058e1c`). API 2 hosts are rejected by
the manifest.

Gen 3 definitions come from `mod.content` and battle snapshots/intents from
`mod.battle`. Keep native species/item indices at storage, sprite and native
menu boundaries. Native HP/EXP animation remains authoritative over the
presentation. API 3 event Pokémon are detached records: never use their
table identity as a live party/save identity.

Use `mod:supports` to select native battle panel/HUD visibility hooks instead
of replacing draw functions. Native window handlers provide `input.pointer`;
Gear does not install the former Gen 3 pointer fallback. Menu geometry, OAM
filtering and other interfaces without an equivalent public contract retain
their focused native adapters. In particular, Gen 3 field-action queries in
this SDK still lack the complete map/escape/waterfall/fishing context, so the
existing Field Kit adapter remains necessary. Online eligibility and native
arena restrictions are unchanged.

Headless Gen 3 fixtures must expose the native Pokémon, move and item datasets
as `Game3:_exposeModData` does before loading mods. `tools/test_loader.lua`
serves the configured cache through `CacheFs.readActive` for native fonts and
text; use caches imported by a matching SDK. Source archives, ROMs and imported
assets stay local and are excluded from packages.

Use Python 3, LuaJIT and a matching Recomp SDK checkout with locally imported
game data. Copy `tools/test-config.example.json` to the Git-ignored
`tools/test.local.json` and fill in the SDK/cache paths. Node, Playwright and
Chromium are needed for browser checks.

```powershell
python tools/check.py
python tools/test.py --config tools/test.local.json --browser
python tools/test.py --config tools/test.local.json --only gen3_controls_test --edition firered
```

Results and logs go under `diagnostics/`. The browser test is headless;
neither command opens a game. Automated fixtures and synthetic portraits do
not replace device checks or complete playthroughs. Compare serialized saves
before and after read-model checks. Native menu tests must wait for real
opening/closing transitions rather than submitting input during them.

LÖVE previews live under `tools/*_preview/`. The main renderer accepts
`KANTO_GEAR_PREVIEW_GEN`, `KANTO_GEAR_PREVIEW_VARIANT`,
`KANTO_GEAR_PREVIEW_SKIN`, `KANTO_GEAR_PREVIEW_SCREEN` and
`KANTO_GEAR_PREVIEW_LANGUAGE`; `tools/hgss_preview/render.ps1` runs it.
Use `tools/hgss_preview/localization.ps1` for the language/Gen 1/2/Light/Dark
matrix, optionally with `-Screens` and `-Languages`. Run previews sequentially:
they share one temporary LÖVE runtime and require local sprite fixtures.

Notifications keep the last 100 displayed cards per playthrough in
`notifications/history` storage, with a mod-save fallback. Open the chronological
drawer by dragging down from the Gear header; an upward swipe closes it and
restores the same app. Settings → Notifications → History also opens the drawer.
It follows continuous pointer input and settles in 180ms; reduced motion snaps
on release. Native menus, battles and app modals block opening and dismiss an
existing drawer. It owns captured releases and repaints fully when it closes.
Cards enter history on first
display, after any battle/menu wait; restoring history never replays them.
History rows open the installed destination app, without retaining live callbacks.
Swipe a notification card left or right to mark that individual message read
and remove it persistently. Short or cancelled drags return to their position;
page arrows and swipes outside cards still page the list. A dismissed current
banner cannot replay after closing the drawer. Other unread messages, including
queued and dot-only notifications, retain their app's unread dot.

## Third-party store modules


Another mod can add its own app to the Silph Store. The Gear ships no knowledge
of any third-party mod: only a mod that calls the hook appears, and everything it
shows is its own - the engine-drawn icon, the label, the description and the open
callback. Installed tiles place and move like the built-in apps, and while the
module reports its own surface up, the Gear stands down from the bottom screen
entirely and returns to its home screen when the module closes.

From the other mod (list `kanto_gear` in `optional_dependencies` so the hook
exists at your load), the base template:

```lua
local gear = mod.find("kanto_gear")
local modules = gear and gear.exports and gear.exports.modules   -- api = 1
if modules and modules.api == 1 then
  modules.register({
    id = "my_module",                  -- lowercase [a-z0-9_]; unique app ID
    label = "MY MODULE",               -- at most 20 characters
    category = "TOOLS",
    description = {                    -- 1 to 3 store lines
      "WHAT IT DOES, LINE ONE.",
      "LINE TWO.",
    },
    -- the icon: the Gear's 24x24 pixel format ('o' = shared outline, '.' = clear),
    -- or function(x, y, grey) drawing inside a 24x24 area; grey is a boolean
    icon = { pal = { a = "e04838" }, rows = { --[[ 24 strings of 24 ]] } },
    accent = "red",                    -- blue | amber | red | green | slate
    available = function(ctx)          -- optional; per game bind
      return ctx.generation == 3
    end,
    shown = function()                 -- optional; true while your surface is up:
      return myScreenIsOpen            -- the Gear stands down meanwhile
    end,
    open = function()                  -- the press, from the tile or OPEN APP;
      return openMyScreen()            -- return true when you took the screen
    end,
    translations = {                   -- optional; de / es / fr / it / ja
      de = { ["MY MODULE"] = "MEIN MODUL" },
    },
  })
end
```

`register` returns `true`, or `nil, why` and a warning in the log when the spec
is refused. Check `modules.api == 1` before using this interface. Register once
per mod load; registration after `game.ready` is supported. Availability receives
`edition` (the current Recomp edition ID), `generation` (1, 2 or 3) and `gen3`,
and is reevaluated when a game is bound and before opening an app.
Edition IDs are `red`, `blue`, `yellow`, `gold`, `silver`, `crystal`, `firered`,
`leafgreen`, `ruby`, `sapphire` and `emerald`. For example, a Crystal-only app uses:

```lua
available = function(ctx)
  return ctx.edition == "crystal"
end,
```

Unavailable apps are hidden from the Store and Home, and cannot be opened.
Their saved enablement and Home placement are retained for a supported edition.
Opening requires the app to be enabled in the Store and available for that game.
An `open` failure leaves the current Gear page intact.

Provide `shown` whenever your app owns a screen. It must return `true` for the
entire lifetime of that screen, including modals, and `false` after it closes.
While true, Gear delegates window layout, rendering, physical pointer input and
game controls, and does not draw, submit frames or poll native companion touches.
The app implements its own rendering and input through Recomp's hooks. In Phone
mode the native display is released to the app and Gear's phone UI pauses; this
interface does not stream an external app's frames to the phone. Phone buttons
remain game input. Closing resumes Gear with fresh UI input and a redraw.

Icons and Store translations are namespaced automatically. Palette colors use
six hexadecimal digits. Custom drawing runs in a protected graphics scope,
including cleanup after a callback error; preserve the caller's stack and draw
within the supplied 24x24 area. Missing translations use that app's English text
without consulting another app or Gear's catalogs.

Temporarily missing or unavailable mods retain their Store enablement and saved
Home placement. A late registration restores a free saved slot. If the user has
occupied that slot while the mod was absent, its saved placement remains dormant
and the app can be placed from the Home library. Explicit Store removal clears
the placement and remains removed. These are local apps supplied by separately
installed Recomp mods; registration does not download or update code.

`tests/third_party_modules_test.lua` and `tests/gen3_modules_test.lua` exercise
the interface, persistence, rendering ownership and fault handling in Gen 1–3.

## Third-party battle extensions

A store module takes the whole screen. A battle extension
instead adds to the Gear's own battle view. The GEAR and FULL GEAR views hide the
game's move menu (and, in FULL GEAR, its HP boxes), so a mod that adds a button,
move names, types or stat chips there would vanish under the Gear. With this
interface the mod supplies the data and the Gear draws it in its own style.
As with store modules, the Gear ships no knowledge of any third-party mod.
The function names and card fields follow OmniUI's battle registries, so a mod's
OmniUI adapter can feed both. Native Gen 3 battles only for now.

From the other mod (list `kanto_gear` in `optional_dependencies`), the base
template:

```lua
local gear = mod.find("kanto_gear")
local battleUi = gear and gear.exports and gear.exports.battleUi   -- api = 1
if battleUi and battleUi.api == 1 then
  local ID = "my_mod"                     -- lowercase [a-z0-9_]
  battleUi.unregister(ID)                 -- safe to install again on game.ready
  -- a move card standing in for slot 1..4 (a Z-Move, a Max Move), or nil
  battleUi.registerMoveCardProvider(ID, function(slot, ctx)
    return { name = "GIGAVOLT HAVOC",     -- at most 24 characters
      type = "ELECTRIC",                  -- a type name, or the native type ID
      power = 160, accuracy = 0,          -- 0 shows "--"
      category = "SPECIAL",               -- PHYSICAL | SPECIAL | STATUS
      description = "...",                -- or desc; at most 400 characters
      disabled = false, disabledLabel = "NO Z-MOVE" }   -- a refused slot
  end)
  -- the base move's class (a card's own category wins)
  battleUi.registerMoveCategoryProvider(ID, function(moveId, ctx, slot) return "PHYSICAL" end)
  -- slot's multiplier against ctx.target (0, 0.25 ... 4), or nil for the Gear's own
  battleUi.registerEffectivenessProvider(ID, function(slot, target, ctx) return 2 end)
  -- a native battler's types (at most 3) and a mark pill (label at most 12)
  battleUi.registerBattlerTypesProvider(ID, function(battler, ctx)
    return { types = { "WATER", "FAIRY" }, mark = { label = "TERA", type = "FAIRY" } }
  end)
  -- stat chips (at most 8; text at most 12; up = a rise)
  battleUi.registerBattlerChipsProvider(ID, function(battler, ctx)
    return { { text = "ATK 2x", up = true } }
  end)
  -- true while your own scene plays: the Gear's move taps wait
  battleUi.registerInputHold(ID, function(ctx) return mySceneIsOn end)
  -- one button over "VS" in the team strip while the move menu is up
  battleUi.registerActionButton({ id = ID,
    order = 50,                           -- lower first; only the first offered shows
    state = function(ctx)                 -- nil: not offered now
      return { label = "MEGA", armed = picked, type = nil }   -- type tints it
    end,
    press = function(ctx) picked = not picked; return true end,
  })
  -- your own drawing of the move screen while you want it (newer than api 1's
  -- first release: check battleUi.registerMoveScreen ~= nil)
  if battleUi.registerMoveScreen then
    battleUi.registerMoveScreen({ id = ID,
      active = function(ctx) return picked and "mega" or nil end,   -- a key, or nil
      draw = function(screen) ... end,
    })
  end
end
```

Each `register*` returns `true`, or `nil, why` with a warning in the log. A mod
registers one provider of each kind. `unregister(id)` removes all of them, so an
install that runs on every `game.ready` should call it first. Registration may
happen at any time.

The Gear asks providers while it refreshes the battle snapshot (about every
50 ms), never while drawing, and copies each answer: return fresh or reused
tables as you like. Move providers are asked only in the move menu. Battler
providers are asked for the player, the foe and every doubles slot. Types come
from the first provider that names types, and the mark from the first that names
a mark, so one mod can supply a Tera Type and another a Dynamax mark. Without a
types answer the card shows the battler's live `type1` / `type2`.

`ctx` is `{ generation, edition, raw, battler, battlerId, double, target, prompt,
typeName }`. `raw` is the native battle state; `battler` is the one choosing a
move; `target` is the foe the hint is for (nil in doubles until a target is
picked); `typeName(id)` names a native type ID. Treat `ctx` as read-only.

The button's `press` should arm your change, not perform it. A tap on a move
card then goes through the Gear's ordinary move submission, which runs the game's
own move choice, where your existing commit hooks fire. `press` returns `true`
when something changed; the Gear then refreshes and plays its tap haptic.

`battleUi.hosting()` is `true` while the Gear's battle view stands where the
game's move menu was (GEAR or FULL GEAR, a Gear display, nothing standing it
down). Use it to keep your own in-game control out of sight then. It reads the
last frame's stand-down state, so a store module's `shown()` may call it.

### A move screen of your own

`registerMoveScreen({ id, active, draw })` lets a mod draw the GEAR and FULL GEAR
move screen itself (HGSS skins only; the classic look keeps the Gear's), for
example in the theme of a change the player has armed. `active(ctx)` is asked with
the move providers and answers a short key (at most 32 characters; `true` is
`"on"`) or nil. The first screen that answers is named on the snapshot
(`moveScreen = { id, key }`), and a new key repaints. While one is named, the
Gear calls its `draw(screen)` in place of its own move screen, on the 240 x 216
canvas with no scale:

| `screen` field | What it is |
|---|---|
| `key` | what `active` answered |
| `H` | the skin (`THEME.hgss`): `colors`, `dark`, `skinName` (`pokegear` / `cgear`), `clock()`, `wantAmbient(seconds, fastRate)`, `beginPress` / `endPress` / `isPressed`, `v4Button`, `typeColor`, `v4` primitives |
| `full` | FULL GEAR (status cards over four keys) or GEAR (team strip over four cards) |
| `mon` | the move view: `moves[slot]` (name, type, ppText, pp, maxPp, disabled...), `actionButton`, `moveIndex`, `types` |
| `playerTeam`, `enemyTeam` | the team strip's balls |
| `cards` | the four card rects where taps land (`battleMoveRects` or `fullBattleActions`) |
| `actionRect` | the action button's rect (`battleActionRect`, over "VS") |
| `focus` | the slot the game's cursor is on, or nil |
| `width`, `height` | 240, 216 |
| `screen:drawStatus()` | the Gear's strip (GEAR, with its back key) or strip and status cards (FULL GEAR) |
| `screen:drawCard(slot)` | the Gear's own card for a slot, at `cards[slot]` |
| `screen:drawActionButton()` | the Gear's own action button |
| `screen:stab(move)` | whether the move gets STAB |

Taps never look at the drawing: they keep the Gear's fixed rects, so draw the
cards and the button where `cards` and `actionRect` say, and a tap still
chooses a move or presses the button. Wrap your own pressable shapes in
`H:beginPress` / `H:endPress` for the Gear's 2 px press. The Gear repaints only
when something changes; ask `H:wantAmbient(seconds, fastRate)` while you
animate (it does nothing with UI motion off, so draw something that also reads
as a still). The draw runs inside a pushed graphics state that is popped back
whatever happens; if it errors, the Gear draws its own move screen that frame
and the screen is switched off until the next game, like any provider.

A provider that errors is logged once and asked no more until the next game is
bound. `tests/battle_extensions_test.lua` (the registry) and
`tests/gen3_battle_extensions_test.lua` (a native Gen 3 battle) exercise the
interface.

## Translations

Built-in UI catalogs live in `mod/kanto_gear/i18n/catalogs/`. English labels are
keys and fallbacks. Preserve format specifiers, their order and literal `%%`;
do not pad translations with spaces to compensate for layout errors.
Use `THEME:translate` or `THEME:format` explicitly for Gear-owned labels.
Render game-provided names and dialogue directly; shared drawing helpers must
not translate arbitrary text or translate the same label twice.

During development, `false` marks a temporary English fallback in previews.
The release tests require a non-blank translation in every built-in catalog.
Coverage is not linguistic validation. Older standalone UI packs remain in
Git history; full-game translation mods are independent.

Run the `i18n_test` suite through `tools/test.py`. Generated full-game packs
have a separate integration runner:

```sh
python tools/translation_preview/verify.py --engine /path/to/recomp --fixtures /path/to/packs --output /path/to/results --love /path/to/love
```

Fixtures must be actual unpacked generated `rby-*` and `gsc-*` packages for
de/es/fr/it/ja-Hrkt, plus gsc-ko. They must provide contextual type strings.
These checks compare Gear with supplied catalogs; they do not validate the
generator's translation choices or native menu wrappers. Generator 0.8.2 has
known GSC `table.unpack`, Japanese PACK and missing-description issues.
Keep those limits separate from Gear's UI-localization checks.

## Profiling and packaging

Public builds disable the recorder instantiated in `runtime/bootstrap.lua`.
After committing the source, `python tools/package.py --profile` produces a
separately named diagnostic ZIP with recording enabled. Its verification report
identifies the source commit and the two packaging transformations. Normal
packages keep recording disabled. Capture the existing host log, then run:

```sh
python tools/performance_report.py capture.log --json report.json
```

KGPROF scopes overlap and measure host-call wall time, not GPU execution or
physical presentation. Do not sum scope means. `p95le`/`p99le` are histogram
upper bounds; incomplete or mixed-context captures remain marked. Device
comparisons need the same host, save, location, settings and refresh rate.
Phone diagnostics also record encoder diff/compression time, worker turnaround,
socket writes, encoded/wire byte counts and browser decode/paint intervals.
Browser paint means the Canvas API call, not physical display presentation.
Acknowledgement timings include the return network trip; browser wait includes
decoding, scheduling and the intentional playout buffer. Readback age measures
request-to-observation latency, not GPU execution. These scopes overlap.
Compare Android battery current/voltage, temperature and CPU/GPU activity
separately; Lua wall times cannot attribute watts. Profiling uses the existing
paired local connection and never records screen content, credentials or input.

Before packaging, inspect all worktrees involved and commit the complete
intended source set. If test files changed, run
`python tools/package.py --sync-ignore` before committing: Modkit requires
exact exclusions rather than a `tests/` directory pattern. Then run:

```powershell
python tools/package.py
```

The tool reads `HEAD`, rejects uncommitted mod changes and verifies every
packaged file, manifest field and license. `dist/kanto_gear-<version>.zip`
follows the committed manifest; its report records the source commit and
SHA-256 hashes. Tests, SDK files and imported game assets are not distributed.
This is a Lua mod ZIP, with no native engine or APK signer.

## GitHub checks and releases

Every branch push and pull request runs ROM-free checks on GitHub: YAML parsing,
issue form IDs, local documentation links and anchors, LuaJIT compilation of all
Lua files, release-verifier regression tests and two reproducible package builds.
Archive exports use LF line endings and fixed ZIP metadata independently of local
Git settings and the host operating system.

The resulting ZIP, verification JSON and SHA-256 file are retained as CI artifacts.
Actions are pinned to exact commits; Dependabot proposes weekly action updates.
Game-data fixtures and on-device playthrough checks remain local.

To run the same checks locally, install LuaJIT and `PyYAML==6.0.3`, commit the
intended source, then use an empty output directory:

```powershell
python -m unittest discover -s tools -p ci_test.py
python tools/ci.py --output-dir diagnostics/ci-assets
```

Before publishing a version, audit every worktree involved and finish the local
tests and feature inventory described above. Update the manifest version and copy
`.github/release-template.md` to `release-notes/v<version>.md`, filling in changes
for players. Commit the complete slice to `main` and wait for green CI. Only then
create and push its `v<version>` tag.

The tag workflow reruns CI, checks that the tag matches the manifest and belongs
to `main`, and requires committed release notes. A separate publication job
downloads that run's artifacts and compares every ZIP file and report hash with
the exact tagged source before publishing. It attaches the ZIP, verification JSON
and `.sha256` file, using the committed notes as the release description. It does
not replace an existing release or its assets. Only that publication job has
repository write permission; pull request checks have read-only access.
If a tag push does not start Actions, dispatch the same workflow against that
existing tag with `gh workflow run release.yml --ref v<version>`. The dispatch
uses the same tag/source checks and publication job; dispatching `main` fails
the release-tag check and cannot publish.

For a downloaded release, run `sha256sum --check kanto_gear-<version>.sha256`
beside the ZIP. The verification JSON also records the source commit, engine
requirement and per-file hashes. These checks identify a Lua mod package; they
do not replace the release audit or the tests that need imported game data.

## Public website

The public website lives in `site/`. The Website workflow publishes it to GitHub
Pages after site changes on `main` and after a successful Release workflow.
It can also be dispatched manually on `main`. Before upload,
`tools/build_site.py` loads the latest stable release and its tagged manifest,
checks the official ZIP, and writes matching version, engine requirement and
download links into the static HTML. Visitors make no GitHub API requests.
The site currently has no visitor analytics; look and theme preferences use
browser-local storage. Keep analytics credentials out of source control.

To build a local preview, choose a new output directory:

```powershell
python -m unittest discover -s tools -p site_test.py
python tools/build_site.py --output diagnostics/site-preview/local-build
python -m http.server 8767 --bind 127.0.0.1 --directory diagnostics/site-preview/local-build
```
