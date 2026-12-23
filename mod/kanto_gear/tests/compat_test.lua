local Inspect = assert(loadfile(assert(os.getenv("KANTO_GEAR_MOD_PATH")) .. "/tests/support/runtime.lua"))()
package.path = "./?.lua;./?/init.lua;" .. package.path

local T = require("tests.modkit")
T.love.graphics.newShader = function() return { send = function() end } end
local path = os.getenv("KANTO_GEAR_MOD_PATH") or "mods/kanto_gear"
local source = assert(loadfile(path .. "/tests/support/source.lua"))()(path)
local Summary = assert(loadfile(path .. "/models/summary.lua"))()
local gen1Summary = Summary.view({ screenId = "SummaryMenu", page = 2,
  mon = { species = "MON", level = 5, hp = 18, exp = 125,
    stats = { hp = 20, attack = 10, defense = 11, speed = 12, special = 13 },
    moves = {} } }, { data = { pokemon = { MON = { dex = 1, types = {
      "NORMAL" } } }, moves = {} }, save = { player = {} } })
T.eq(gen1Summary.pages, 2, "Gen 1 summaries keep their native two pages")
T.eq(gen1Summary.experience, 125, "Gen 1 summaries read Gen 1 experience")
local gen2State = { screenId = "Gen2SummaryMenu", page = 3,
  mon = { species = "MON", level = 5, hp = 20, maxHp = 21,
    experience = 140, item = "BERRY", moves = {}, stats = {
      hp = 21, attack = 11, defense = 12, specialAttack = 13,
      specialDefense = 14, speed = 15 } },
  itemName = function() return "BERRY" end,
  expToNext = function() return 60 end,
  otName = function() return "GOLD" end,
  otId = function() return 25 end }
local gen2Summary = Summary.view(gen2State, { data = { pokemon = {
  MON = { dex = 152, types = { "WATER" } } }, moves = {} },
  save = { player = {} } })
T.eq(gen2Summary.pages, 3, "Gen 2 summaries expose all three native pages")
T.eq(gen2Summary.stats.specialDefense, 14,
  "Gen 2 summaries retain split special stats")
T.eq(gen2Summary.item, "BERRY", "Gen 2 summaries retain held items")
gen2State.moveDetail = true
T.check(not Summary.supports(gen2State),
  "unknown summary subviews safely remain on the native screen")
T.check(not source:find("bottomSummary", 1, true),
  "summary ownership no longer depends on where it was opened")
T.check(not source:find("idleSummary", 1, true),
  "field summaries leave the companion page in place")
for _, module in ipairs({
  "src.world.FieldDefaults", "src.inventory.Badges",
  "src.pokemon.Growth", "src.battle.TypeChart",
}) do
  T.check(not source:find(module, 1, true),
    "Kanto Gear no longer imports " .. module)
end
local Strings = require("src.core.Strings")
Strings.load({ strings = { ["POKé BALL"] = "POKEBALL" } })
local entry = assert(loadfile(path .. "/main.lua"))()
Strings.load({})
T.check(type(entry) == "function",
  "Kanto Gear loads while a translation catalog is already active")
T.check(not source:find("+%d MORE", 1, true),
  "INFO previews link to complete tables instead of hiding +more rows")
T.check(source:find("data.icons.icons.BALL", 1, true),
  "Gen 1 GUIDE uses its canonical ROM-provided Pokeball icon")
T.check(source:find("game.data.gen2MenuGfx", 1, true)
    and source:find("hud and hud.balls", 1, true),
  "Gen 2 GUIDE uses its canonical battle HUD Pokeball asset")
T.check(not source:find('box("fill", x + 2, y, 4, 1, INK)', 1, true),
  "GUIDE no longer draws a handmade Pokeball substitute")
T.check(source:find("row.caught and not caughtBall", 1, true),
  "GUIDE falls back to its CAUGHT label when the asset is unavailable")
T.check(source:find("local dark = selected and not disabled", 1, true),
  "disabled moves never reuse the selected visual state")
T.check(source:find("elseif not disabled then\n        submit(\"move\"", 1, true),
  "disabled moves cannot be submitted from the companion touch UI")
local core = assert(loadfile(path .. "/tests/support/core.lua"))()
local upvalues = Inspect.count(entry)
local firstUpvalue = Inspect.inspect(entry, 1)
if firstUpvalue == "_ENV" then upvalues = upvalues - 1 end
T.check(upvalues <= 60,
  "Kanto Gear stays within LuaJIT's 60-upvalue function limit")
local fit, prepareBattleSnapshot = core.fit, core.prepareBattleSnapshot
T.check(type(fit) == "function", "Kanto Gear text fitter is available")
T.check(type(prepareBattleSnapshot) == "function",
  "Kanto Gear battle focus synchronizer is available")
local rawMoves = { moveIndex = 1 }
local focusedMoves = { prompt = "moves", moveIndex = 1, moves = {
  { pp = 10, disabled = true }, { pp = 5 }, { pp = 0 }, { pp = 8 },
} }
prepareBattleSnapshot(nil, focusedMoves, rawMoves, {}, true)
T.eq(rawMoves.moveIndex, 2,
  "owned move menu skips forward from a disabled attack")
rawMoves.moveIndex, focusedMoves.moveIndex = 3, 3
prepareBattleSnapshot(nil, focusedMoves, rawMoves, {}, true)
T.eq(rawMoves.moveIndex, 4,
  "owned move menu skips forward from a zero-PP attack")
rawMoves.moveIndex, focusedMoves.moveIndex = 1, 1
prepareBattleSnapshot(nil, focusedMoves, rawMoves, {}, false)
T.eq(rawMoves.moveIndex, 1,
  "native move menu focus stays untouched when Kanto Gear does not own it")
local unavailableMoves = { prompt = "moves", moveIndex = 2, moves = {
  { pp = 0 }, { pp = 5, disabled = true },
} }
rawMoves.moveIndex = 2
prepareBattleSnapshot(nil, unavailableMoves, rawMoves, {}, true)
T.eq(rawMoves.moveIndex, 2,
  "move focus stays native when no usable attack exists")
T.eq(fit("¿ÁÉÍÓÚÜ Ñ¡", 20), "¿ÁÉÍÓÚÜ Ñ¡",
  "Spanish punctuation and accented letters survive text fitting")
T.eq(fit("ÀÂÇÈÉÊËÎÏÔÙÛÜŸ", 20), "ÀÂÇÈÉÊËÎÏÔÙÛÜŸ",
  "French accented letters survive text fitting")
T.eq(fit("D'ÉCRAN, 33,2 % (Y)", 22), "D'ÉCRAN, 33,2 % (Y)",
  "French punctuation survives text fitting")
T.check(source:find("156 - #glyphList(status) * 6", 1, true),
  "AREA status labels keep a one-pixel inset at every translated width")
T.eq(fit("WITHDRAW <PK><MN>", 22), "WITHDRAW PKMN",
  "Game Boy Pokémon glyph tokens use the companion font abbreviation")
T.eq(fit("MORN", 1, false), "M",
  "compact labels keep their first glyph instead of an ellipsis")
local methodLines = core.methodLines
local nonHapticSource = source:gsub("local system = love%.system", "")
T.check(not nonHapticSource:find("love.system", 1, true),
  "device and date/time use safe facades; only haptics access the host system shim")
T.check(type(methodLines) == "function",
  "Kanto Gear encounter method layout is available")
local method1, method2 = methodLines({
  { name = "CAMINANDO", min = 14, max = 29 },
})
T.eq(method1, "CAMINANDO", "long translated encounter methods stay intact")
T.eq(method2, "14-29%", "long encounter odds move to their own line")
local theme = core.THEME
T.check(theme ~= nil,
  "Kanto Gear owns a public translation-registry reference")
local localWater = theme:localMapColor({ rows = { "~." } }, 1, 1, 4, 1)
local localPath = theme:localMapColor({ rows = { "~." } }, 5, 1, 4, 1)
T.check(localWater == theme.localMap["~"][2]
    and localPath == theme.localMap["."][2],
  "LOCAL combines terrain semantics with detail shading independent of theme")
T.eq(#theme.gen2Badges.johto + #theme.gen2Badges.kanto, 16,
  "Gold trainer view accounts for all sixteen badges")
T.eq(theme:moveName({ id = "TACKLE", name = "TACKLE" }, {
  moves = { TACKLE = { name = "TACKLE-DE" } },
}), "TACKLE-DE", "move cards use the live translated move name")
T.eq(theme:moveUnavailableReason({ pp = 10, disabled = true }), "DISABLED",
  "disabled moves expose an explicit card label")
T.eq(theme:moveUnavailableReason({ pp = 0 }), "NO PP",
  "empty moves expose an explicit card label")
T.eq(theme:moveUnavailableReason({ pp = 1 }), nil,
  "usable moves do not expose an unavailable label")
T.eq(theme:typeName("POISON", { type_chart = {
  get = function(_, id) return id == "POISON" and { name = "GIFT" } end,
} }), "GIFT", "move details use the translated type registry")
T.eq(theme:typeName("CUSTOM", {}), "CUSTOM",
  "unknown move types keep their stable id")
local typeContent = {
  type_chart = { get = function() return { name = "PSYCHIC" } end },
  strings = { get = function(_, key) return key == "type|PSYCHIC" and "エスパー" or nil end },
}
T.eq(theme:typeName("PSYCHIC_TYPE", typeContent), "エスパー",
  "contextual type translation uses the canonical display name")
typeContent.strings.get = function() return "" end
T.eq(theme:typeName("PSYCHIC_TYPE", typeContent), "PSYCHIC",
  "empty type translations retain the registry name")
T.eq(theme:statusName("PSN", { statuses = {
  get = function(_, id)
    return id == "PSN" and { label = "GIFT", hudLabel = "GIF" }
  end,
} }), "GIF", "party cards use the translated status registry")
local function displayDefaults(values)
  return theme:displayDefaults(function(key) return values[key] end)
end
local migratedMode, migratedLayout = displayDefaults({ window_layout = "large" })
T.eq(migratedMode, "combined", "legacy one-window users keep combined mode")
T.eq(migratedLayout, "overlay", "legacy large layout migrates to overlay")
local freshMode, freshLayout = displayDefaults({})
T.eq(freshMode, "combined", "new installations start with both views visible")
T.eq(freshLayout, "auto", "combined mode starts orientation-aware")
local legacyOff = displayDefaults({ window_layout = "off" })
T.eq(legacyOff, "separate", "existing explicit legacy output preferences survive the new default")
local fakeOptions = { values = {
  display_mode = "fullscreen", fullscreen_start = "game",
} }
function fakeOptions:get(key) return self.values[key] end
theme.displayModeDefault, theme.combinedLayoutDefault = "separate", "auto"
T.check(not theme:gearPrimary(fakeOptions, false)
    and theme:gearPrimary(fakeOptions, true),
  "fullscreen swap always has a route between Game and Gear")
T.eq(theme:windowLayout("off", 1280, 720), nil,
  "disabled window layout leaves native output untouched")
local stacked = theme:windowLayout("stacked", 1280, 720)
T.check(stacked.game.y + stacked.game.h < stacked.gear.y,
  "stacked layout keeps Game and Gear in separate rows")
local side = theme:windowLayout("side", 1280, 720)
T.check(side.game.x + side.game.w < side.gear.x,
  "side layout keeps Game and Gear in separate columns")
local autoSizedSide = theme:windowLayout(
  "side", 1280, 720, false, nil, false, "auto")
T.eq(autoSizedSide.gear.w, side.gear.w,
  "automatic secondary sizing preserves the established layout")
local balancedSide = theme:windowLayout(
  "side", 1280, 720, false, nil, false, 50)
T.check(math.abs(balancedSide.game.w - balancedSide.gear.w) <= 1,
  "50 percent gives split views equal layout space")
local gearHeavyStack = theme:windowLayout(
  "stacked", 1280, 720, false, nil, false, 65)
T.check(gearHeavyStack.gear.h > gearHeavyStack.game.h,
  "split layouts allow the secondary view to become larger")
local autoLandscape = theme:windowLayout("auto", 1280, 720)
local autoPortrait = theme:windowLayout("auto", 720, 1280)
T.check(autoLandscape.game.x + autoLandscape.game.w < autoLandscape.gear.x,
  "automatic landscape layout uses columns")
T.check(autoPortrait.game.y + autoPortrait.game.h < autoPortrait.gear.y,
  "automatic portrait layout uses rows")
local overlay = theme:windowLayout("overlay", 1280, 720)
T.eq(overlay.game.w, 1280, "overlay leaves the full width to the game")
T.eq(overlay.game.h, 720, "overlay leaves the full height to the game")
T.check(overlay.gear.w < overlay.game.w and overlay.gear.h < overlay.game.h,
  "overlay keeps Gear as the smaller surface")
local smallOverlay = theme:windowLayout(
  "overlay", 1280, 720, false, nil, false, 25)
local largeOverlay = theme:windowLayout(
  "overlay", 1280, 720, false, nil, false, 60)
T.check(smallOverlay.gear.w < largeOverlay.gear.w
    and smallOverlay.gear.h < largeOverlay.gear.h,
  "overlay size follows the shared secondary-size control")
local legacyLarge = theme:windowLayout("large", 1280, 720)
T.eq(legacyLarge.game.w, overlay.game.w,
  "the legacy large preset migrates to overlay")
local fullscreenGame = theme:windowLayout("fullscreen", 1280, 720)
local fullscreenGear = theme:windowLayout("fullscreen", 1280, 720, true)
T.check(fullscreenGame.showGame and not fullscreenGame.showGear
    and fullscreenGear.showGear and not fullscreenGear.showGame,
  "fullscreen swap draws only the selected surface")
local swapped = theme:windowLayout("side", 1280, 720, true)
T.eq(swapped.game.x, side.gear.x, "screen swap exchanges the Game slot")
T.eq(swapped.gear.x, side.game.x, "screen swap exchanges the Gear slot")
local swappedOverlay = theme:windowLayout("overlay", 1280, 720, true)
T.check(swappedOverlay.gameOnTop,
  "swapped overlay keeps the smaller Game surface visible above Gear")
local hiddenGame = theme:windowLayout(
  "overlay", 1280, 720, true, "bottom_right", true)
T.check(hiddenGame.showGear and not hiddenGame.showGame
    and not hiddenGame.gameOnTop,
  "hidden Gear-first overlay keeps Gear full and omits the smaller Game")
for _, layout in ipairs({ stacked, side, overlay, swapped, swappedOverlay }) do
  for _, rect in ipairs({ layout.game, layout.gear }) do
    T.check(rect.x >= 0 and rect.y >= 0
      and rect.x + rect.w <= 1280 and rect.y + rect.h <= 720,
      "window presets stay inside the output surface")
  end
end
local toxicDetails, toxicKnown = theme:moveDescription(
  { id = "TOXIC" }, { effect = "POISON_EFFECT" }, {})
T.check(toxicKnown and toxicDetails[1] == "BADLY POISONS TARGET",
  "move details describe move-specific Gen 1 behavior")
local unknownDetails, unknownKnown = theme:moveDescription(
  { id = "CUSTOM_MOVE" }, { effect = "CUSTOM_EFFECT" }, {})
T.check(not unknownKnown and unknownDetails[1] == "NO DETAILS AVAILABLE",
  "unknown mod effects are reported honestly")
local movesPath = os.getenv("KANTO_GEAR_MOVES_PATH")
if movesPath then
  local moves = assert(loadfile(movesPath))()
  local total, known = 0, 0
  for id, def in pairs(moves) do
    total = total + 1
    local lines, covered = theme:moveDescription({ id = id }, def, {
      focusEnergyBug = true,
      hyperBeamSkipRechargeOnKO = true,
    })
    if covered then known = known + 1 end
    for _, line in ipairs(lines) do
      T.check(#line <= 21, id .. " move detail fits the info panel")
    end
  end
  T.eq(known, total, "all imported Gen 1 moves have known details")
end
theme.i18n = assert(loadfile(path .. "/i18n/init.lua"))().new(function()
  return { ["LEVEL UP"] = "LEVEL AUF", ["Trainer battle"] = "TRAINER-KAMPF",
    ["BADGES"] = "ORDEN", ["PP %d"] = "AP" }
end, function() return "de" end)
theme.strings = { get = function() error("must not read the host registry") end }
T.eq(fit("LEVEL UP", 20), "LEVEL UP",
  "rendering raw game text never implicitly translates it")
T.eq(fit(theme:translate("LEVEL UP"), 20), "LEVEL AUF",
  "explicit Kanto Gear UI text uses its built-in catalog")
T.eq(fit(theme:translate("Trainer battle"), 20), "TRAINER-KAMPF",
  "battle headers translate their owned source key once")
T.eq(fit("KANTO GEAR", 20), "KANTO GEAR",
  "untranslated Kanto Gear text keeps its English fallback")
T.eq(theme:format("%s %d/%d", theme:translate("BADGES"), 3, 8),
  "ORDEN 3/8", "dynamic UI text reuses translated labels")
T.eq(theme:format("PP %d", 12), "PP 12",
  "malformed dynamic translations fall back without losing values")
T.eq(theme:translate("TO LOWER"), "TO LOWER",
  "missing UI keys never borrow a full-game translation")
T.eq(fit("MIMIC", 20), "MIMIC",
  "game move names bypass Kanto Gear translation")
theme.strings, theme.i18n = nil, nil
for _, stale in ipairs({
  'newDef.type or "STATUS"',
  'fit(mon.status, 3)',
  '("BADGES %d/%d"):format',
  '("GUIDE %d/%d"):format',
  '"SAFARI BALLS " ..',
}) do
  T.check(not source:find(stale, 1, true),
    "Kanto Gear avoids untranslated dynamic UI path " .. stale)
end
local newCanvas = T.love.graphics.newCanvas
local modCanvas
T.love.graphics.newCanvas = function(...)
  local canvas = newCanvas(...)
  function canvas:requestImageData() return true end
  function canvas:pollImageData() return nil end
  modCanvas = modCanvas or canvas
  return canvas
end
local run = T.sdk.loadMod(path, { data = T.fixtures.load() })
T.love.graphics.newCanvas = newCanvas
T.love.system.getPowerInfo = function() return "battery", 80 end
local function ownedHookUpvalue(chain, target)
  for _, hook in ipairs(run.loader.hooks.chains[chain] or {}) do
    if hook.owner == "kanto_gear" then
      return Inspect.get(hook.callback, target)
    end
  end
end
modCanvas = ownedHookUpvalue("render.output", "canvas") or modCanvas

T.eq(#run.errors, 0,
  "Kanto Gear loads clean: " .. table.concat(run.errors, "; "))
T.check(run.loader.exports.kanto_gear ~= nil, "Kanto Gear registers")
local options = run.loader.optionSchemas.kanto_gear
T.eq(#options, 70, "Kanto Gear registers all settings including travel mode")
local optionsByKey = {}
for _, row in ipairs(options) do optionsByKey[row.key] = row end
T.eq(optionsByKey.auto_battle_screen.default, false, "automatic battle switching is opt-in")
T.eq(optionsByKey.auto_battle_screen.visible_if, nil, "native schema leaves multi-choice visibility to Gear settings")
T.eq(optionsByKey.language.default, "en", "language preserves English by default")
T.eq(#optionsByKey.language.choices, 7, "language offers seven built-in languages")
T.eq(optionsByKey.language.choices[5][2], "ja", "Japanese is selectable using its standard locale code")
T.eq(optionsByKey.language.choices[6][2], "it", "Italian is selectable using its standard locale code")
T.eq(optionsByKey.language.choices[7][2], "pt-BR", "Brazilian Portuguese is selectable using its regional locale code")
T.eq(optionsByKey.theme_v3.label, "THEME", "theme setting is device-neutral")
T.eq(#optionsByKey.theme_v3.choices, 15, "classic and modern themes share one setting")
T.eq(optionsByKey.theme_v3.choices[3][2], "hgss", "HGSS theme is available")
T.eq(optionsByKey.theme_v3.choices[4][2], "hgss_dark",
  "HGSS dark theme is available")
T.eq(optionsByKey.theme_v3.choices[5][2], "hgss_auto",
  "HGSS automatic day and night theme is available")
T.eq(optionsByKey.theme_v3.choices[6][2], "cgear",
  "C-Gear light theme is available")
T.eq(optionsByKey.theme_v3.choices[7][2], "cgear_dark",
  "C-Gear dark theme is available")
T.eq(optionsByKey.theme_v3.choices[8][2], "cgear_auto",
  "C-Gear automatic day and night theme is available")
T.eq(optionsByKey.theme_v3.choices[9][2], "modern_light",
  "modern light theme is available")
T.eq(optionsByKey.theme_v3.choices[10][2], "modern_dark",
  "modern dark theme is available")
T.eq(optionsByKey.clock_source.label, "CLOCK SOURCE", "clock source is one compact choice")
T.eq(optionsByKey.clock_source.default, "game", "Gen 2 follows its encounter clock by default")
T.eq(optionsByKey.clock_source.choices[1][1], "GAME CLOCK",
  "the game-clock choice uses its current device-neutral label")
T.eq(optionsByKey.clock_format.default, "system",
  "clock format preserves the host preference by default")
T.eq(#optionsByKey.clock_format.choices, 3,
  "clock format can explicitly select 12 or 24 hours")
T.eq(optionsByKey.travel_mode.default,"walk","shortcuts require opt-in")
T.eq(optionsByKey.travel_text.default,"manual","travel never advances story dialogue by default")
T.eq(optionsByKey.ui_motion.label, "TRANSITIONS", "HGSS motion names its actual scope")
T.eq(optionsByKey.ui_motion.visible_if, nil, "native settings omit unsupported multi-choice predicates")
T.eq(optionsByKey.info_level.label, "DISCOVERY", "assist features use one preset")
T.eq(#optionsByKey.info_level.choices, 4,
  "discovery separates vanilla, guide, everything and custom behavior")
T.eq(optionsByKey.info_level.choices[1][1], "VANILLA",
  "the old purist value has a clear player-facing name")
T.eq(optionsByKey.info_level.choices[3][2], "spoiler",
  "spoiler features require an explicit research mode")
T.eq(optionsByKey.local_map.visible_if, nil, "Gear owns conditional map-setting visibility")
T.eq(optionsByKey.display_mode.label, "DISPLAY MODE", "display modes share one entry point")
T.eq(#optionsByKey.display_mode.choices, 4, "display mode includes the optional phone family")
T.eq(optionsByKey.fullscreen_start.label, "START SCREEN", "fullscreen owns its start surface")
T.eq(optionsByKey.fullscreen_start.visible_if.equals, "fullscreen",
  "fullscreen settings stay inside fullscreen mode")
T.eq(optionsByKey.combined_layout.label, "LAYOUT", "combined mode owns its layout")
T.eq(optionsByKey.combined_layout.default, "auto", "combined layout adapts by default")
T.eq(#optionsByKey.combined_layout.choices, 4, "combined mode exposes four compact presets")
T.eq(optionsByKey.combined_primary.label, "PRIMARY VIEW", "combined mode can invert its priority")
T.eq(optionsByKey.secondary_size.label, "SECONDARY SIZE", "combined layouts share one size control")
T.eq(optionsByKey.secondary_size.default, "auto", "existing layout sizes remain the default")
T.eq(#optionsByKey.secondary_size.choices, 14, "secondary sizing offers granular safe presets")
T.eq(optionsByKey.bottom_safe_area.label, "BOTTOM SAFE AREA",
  "combined mode can reserve space for host touch controls")
T.eq(optionsByKey.bottom_safe_area.default, 0, "safe area stays opt-in")
T.eq(optionsByKey.bottom_safe_area.choices[#optionsByKey.bottom_safe_area.choices][2], 40,
  "safe-area presets cover large phone control layouts")
T.eq(optionsByKey.overlay_corner.label, "OVERLAY CORNER", "overlay owns one position setting")
T.eq(optionsByKey.overlay_corner.default, "bottom_right", "overlay keeps its familiar corner")
T.eq(#optionsByKey.overlay_corner.choices, 4, "overlay supports every screen corner")
T.eq(optionsByKey.overlay_button.label, "OVERLAY BUTTON", "overlay owns one visibility shortcut")
T.eq(optionsByKey.overlay_button.default, "off", "overlay cannot claim a button by default")
T.eq(optionsByKey.display_target.label, "GEAR OUTPUT", "separate mode owns its output target")
T.eq(optionsByKey.display_target.visible_if.equals, "separate",
  "separate output stays inside separate mode")
T.eq(optionsByKey.screen_swap.label, "QUICK SWAP (Y)", "live swapping names its control")
T.eq(optionsByKey.screen_swap.default, false, "screen swap cannot claim Y by default")
T.eq(optionsByKey.screen_swap.visible_if, nil, "native settings omit unsupported negative predicates")
T.eq(optionsByKey.battle_view.label, "BATTLE VIEW", "battle layout uses one setting")
T.eq(#optionsByKey.battle_view.choices, 4, "battle view exposes four clear layouts")
T.eq(optionsByKey.battle_view.choices[2][2], "info",
  "battle view offers a read-only enemy information layout")
T.eq(optionsByKey.caught_icon.label, "CAUGHT ICON", "caught marker has one clear toggle")
T.eq(optionsByKey.trigger_tabs, nil, "obsolete trigger navigation is not exposed as a setting")
local hooks = T.record.hooks(run.loader)
T.eq(hooks:depth("render.compose"), 1,
  "Kanto Gear uses the upstream composition seam")
T.eq(hooks:depth("render.output"), 1,
  "Kanto Gear owns final output only for a live screen swap")
T.eq(hooks:depth("render.viewport"), 1,
  "Kanto Gear can reserve a native game viewport")
T.eq(hooks:depth("render.window"), 1,
  "Kanto Gear decorates the remaining host window")
T.eq(hooks:depth("input.pointer"), 1,
  "Kanto Gear uses the upstream pointer seam while swapped")
T.eq(hooks:depth("input.touchpressed"), 0,
  "Kanto Gear no longer needs private touch hooks")
T.eq(hooks:depth("ui.start_menu.items"), 1,
  "Kanto Gear publishes one conditional menu shortcut")
T.eq(hooks:depth("render.letterbox"), 0,
  "Kanto Gear no longer borrows the letterbox hook as a frame tick")
local standaloneMenu = run.loader.hooks:call("ui.start_menu.items",
  function(_, items) return items end, {}, {
    { label = "OPTION" }, { label = "MODS" },
  })
T.eq(#standaloneMenu, 2,
  "Kanto Gear leaves the Start menu unchanged without Modern UI")
run.loader.mods.gen1_modern_ui = {
  enabled = true, manifest = { version = "0.8.2" },
}
run.loader.exports.gen1_modern_ui = {}
local modernMenu = run.loader.hooks:call("ui.start_menu.items",
  function(_, items) return items end, {}, {
    { label = "OPTION" }, { label = "MODS" },
  })
T.eq(#modernMenu, 3, "Modern UI receives one Kanto Gear menu row")
T.eq(modernMenu[2].id, "kanto_gear.options",
  "Kanto Gear menu row is stable and anchored before MODS")
T.check(type(modernMenu[2].onSelect) == "function",
  "Kanto Gear menu row opens its existing options")
local composed = run.loader.hooks:call("render.compose",
  function() return "upstream" end, {}, {
    secondScreen = { detected = function() return false end,
                     pollTouch = function() return nil end,
                     push = function() return true end },
  })
T.eq(composed, "upstream", "Kanto Gear preserves the upstream compositor result")

local displayDetected = true
run.loader.hooks:call("render.compose", function() return false end, {}, {
  secondScreen = { detected = function() return displayDetected end,
                   pollTouch = function() return nil end,
                   push = function() return true end },
})
local swapPressed, infoPressed, overlayPressed, swapPolls = true, false, false, 0
local trigger = { left = 0, right = 0 }
T.love.joystick = { getJoysticks = function()
  return { {
    isGamepadDown = function(_, button)
      if button == "y" then swapPolls = swapPolls + 1 end
      return button == "y" and swapPressed
        or button == "x" and infoPressed
        or button == "rightstick" and overlayPressed
    end,
    getGamepadAxis = function(_, axis)
      return axis == "triggerleft" and trigger.left or trigger.right
    end,
  } }
end }
run.data.pokemon.PIKACHU = {}
for key, value in pairs(run.data.pokemon.FIXMON_A) do run.data.pokemon.PIKACHU[key] = value end
run.data.pokemon.PIKACHU.spriteFront = "decoded-frame.png"
local game = {
  data = run.data,
  save = {
    player = { name = "RED", id = 7, map = "PALLET_TOWN" },
    party = { {
      species = "PIKACHU", nickname = "PIKA", level = 5,
      hp = 20, stats = { hp = 20 }, exp = 0,
    } },
    money = 1234, playTime = 3661,
    inventory = { BOULDERBADGE = true },
    pokedex = { seen = {}, owned = {} },
  },
}
local world = { map = { id = "PALLET_TOWN" } }
game.overworld = world
game.stack = { states = { world }, top = function(self)
  return self.states[#self.states]
end }
run.loader.modOptions.kanto_gear = { display_mode = "separate" }
-- Game and Game2 announce the initial save before exposing the game to mods.
do
  local runtime = ownedHookUpvalue("input.step", "displayRuntime")
  local initial = runtime.levelUp
  run.loader.events:emit("save.created", { save = game.save })
  T.check(runtime.levelUp == initial, "early save creation defers UI setup until game.ready")
  run.loader.events:emit("game.ready", { game = game })
  T.check(runtime.recentItem.save == game.save, "game.ready binds item history to the initial save")
  runtime.recentItem.pending = {}
  run.loader.events:emit("save.created", { save = game.save })
  T.eq(runtime.recentItem.pending, nil, "later save creation still resets pending item use")
end
T.eq(run.loader.hooks:call("render.output_enabled",
  function() return false end), false,
  "Y screen swapping is disabled by default")
run.loader.modOptions.kanto_gear = {
  theme_v3 = "kanto", display_mode = "combined", combined_layout = "stacked",
}
run.loader.events:emit("mod.options_changed",
  { mod = "kanto_gear", key = "display_mode" })
local companionDisables = 0
run.loader.hooks:call("render.compose", function() return false end, {}, {
  secondScreen = { setEnabled = function(on)
    if on == false then companionDisables = companionDisables + 1 end
  end },
})
T.check(companionDisables > 0,
  "one-window layout dismisses a stale physical companion surface")
T.eq(run.loader.hooks:call("render.output_enabled",
  function() return false end), true,
  "one-window layout does not require a physical companion display")
local outputCanvas = T.love.graphics.newCanvas(640, 576)
T.eq(run.loader.hooks:call("render.output", function() return false end, {
  canvas = outputCanvas, width = 1280, height = 720,
}), true, "one-window layout owns the enabled final output")
local outputDraws = {}
local outputDraw = T.love.graphics.draw
T.love.graphics.draw = function(image, ...)
  outputDraws[#outputDraws + 1] = { image = image, args = { ... } }
  return outputDraw(image, ...)
end
run.loader.hooks:call("render.output", function() return false end, {
  canvas = outputCanvas, width = 1280, height = 720,
  gameX = 80, gameY = 72, gameWidth = 480, gameHeight = 432,
})
T.love.graphics.draw = outputDraw
T.eq(#outputDraws, 2,
  "one-window output draws exactly the Game and Gear surfaces")
T.eq(outputDraws[1].image, outputCanvas, "one-window output draws Game first")
local gameFit = theme:fitRect(
  theme:windowLayout("stacked", 1280, 720).game, 640, 576)
T.eq(outputDraws[1].args[1], gameFit.x,
  "one-window output preserves the complete composed Game frame")
local fractionalFit = theme:fitRect(
  { x = 0, y = 0, w = 1001, h = 700 }, 240, 216)
T.check(math.abs(fractionalFit.w / 240 - fractionalFit.h / 216) < 1e-9,
  "fractional output fit keeps one scale on both axes")
local nativeGameRect = run.loader.hooks:call("render.viewport", function(ctx)
  return { x = 0, y = 0, width = ctx.width, height = ctx.height }
end, { width = 1280, height = 720, generation = 1 })
local nativeLayout = theme:windowLayout("stacked", 1280, 720)
T.eq(nativeGameRect.width, nativeLayout.game.w,
  "native viewport gives the Game its real layout width")
T.eq(nativeGameRect.height, nativeLayout.game.h,
  "native viewport gives the Game its real layout height")
local safeLayout = theme:windowLayout("stacked", 1080, 2400,
  false, nil, false, nil, 30)
T.eq(safeLayout.gear.y + safeLayout.gear.h, 1680,
  "bottom safe area keeps the complete combined layout above controls")
local fullscreenSafe = theme:windowLayout("fullscreen", 1080, 2400,
  false, nil, false, nil, 30)
T.eq(fullscreenSafe.game.h, 2400,
  "bottom safe area never shrinks fullscreen mode")
T.eq(run.loader.hooks:call("render.output_enabled",
  function() return false end), false,
  "native viewport avoids rescaling the finished Game frame")
local nativeDraws = {}
T.love.graphics.draw = function(image, ...)
  nativeDraws[#nativeDraws + 1] = { image = image, args = { ... } }
end
local nativeCanvas = T.love.graphics.newCanvas(
  nativeGameRect.width, nativeGameRect.height)
T.eq(run.loader.hooks:call("render.window", function(_, context)
  T.love.graphics.draw(context.canvas, context.x, context.y)
end, game, {
  canvas = nativeCanvas,
  x = nativeGameRect.x, y = nativeGameRect.y,
  width = nativeGameRect.width, height = nativeGameRect.height,
  windowWidth = 1280, windowHeight = 720, generation = 1,
}), true, "native window layout owns its companion region")
T.love.graphics.draw = outputDraw
T.eq(#nativeDraws, 2,
  "native window draws the reflowed Game once and Gear once")
T.eq(nativeDraws[1].image, nativeCanvas,
  "native window presents the host-rendered Game without scaling")
local pointerPasses = 0
local gearRect = theme:fitRect(
  theme:windowLayout("stacked", 1280, 720).gear, 160, 144)
run.loader.hooks:call("input.pointer", function()
  pointerPasses = pointerPasses + 1
  return false
end, game, { phase = "pressed", x = 100, y = 100 })
T.eq(pointerPasses, 1, "touch outside Gear remains native game input")
run.loader.hooks:call("input.pointer", function()
  pointerPasses = pointerPasses + 1
  return false
end, game, { phase = "pressed",
  x = gearRect.x + gearRect.w / 2, y = gearRect.y + gearRect.h / 2 })
T.eq(pointerPasses, 1, "touch inside Gear is consumed by Kanto Gear")
run.loader.hooks:call("input.pointer", function() return false end, game, {
  phase = "cancelled", x = gearRect.x, y = gearRect.y,
})
run.loader.modOptions.kanto_gear.bottom_safe_area = 30
run.loader.events:emit("mod.options_changed",
  { mod = "kanto_gear", key = "bottom_safe_area" })
local safeNativeRect = run.loader.hooks:call("render.viewport", function(ctx)
  return { x = 0, y = 0, width = ctx.width, height = ctx.height }
end, { width = 1080, height = 2400, generation = 1 })
local safeNativeLayout = theme:windowLayout("stacked", 1080, 2400,
  false, nil, false, nil, 30)
T.eq(safeNativeRect.height, safeNativeLayout.game.h,
  "native viewport applies the configured bottom safe area")
run.loader.modOptions.kanto_gear.bottom_safe_area = 0
run.loader.events:emit("mod.options_changed",
  { mod = "kanto_gear", key = "bottom_safe_area" })
run.loader.modOptions.kanto_gear = {
  theme_v3 = "kanto", display_mode = "combined", combined_layout = "overlay",
  combined_primary = "game",
}
run.loader.events:emit("mod.options_changed",
  { mod = "kanto_gear", key = "combined_primary" })
local overlayPrimaryRect = run.loader.hooks:call("render.viewport", function(ctx)
  return { x = 0, y = 0, width = ctx.width, height = ctx.height }
end, { width = 1280, height = 720, generation = 1 })
T.check(overlayPrimaryRect.capture,
  "Game-first overlay requests final window composition")
local topLeft = theme:windowLayout("overlay", 1280, 720, false, "top_left")
T.check(topLeft.gear.x < 20 and topLeft.gear.y < 20,
  "overlay corner moves the smaller surface without changing its layout")
run.loader.modOptions.kanto_gear.overlay_button = "rightstick"
overlayPressed = true
run.loader.hooks:call("input.step", function() end, game, 1 / 60)
local hiddenOverlayRect = run.loader.hooks:call("render.viewport", function(ctx)
  return { x = 0, y = 0, width = ctx.width, height = ctx.height }
end, { width = 1280, height = 720, generation = 1 })
T.check(not hiddenOverlayRect.capture,
  "overlay button hides the smaller Gear surface")
overlayPressed = false
run.loader.hooks:call("input.step", function() end, game, 1 / 60)
overlayPressed = true
run.loader.hooks:call("input.step", function() end, game, 1 / 60)
overlayPressed = false
run.loader.hooks:call("input.step", function() end, game, 1 / 60)
local shownOverlayRect = run.loader.hooks:call("render.viewport", function(ctx)
  return { x = 0, y = 0, width = ctx.width, height = ctx.height }
end, { width = 1280, height = 720, generation = 1 })
T.check(shownOverlayRect.capture,
  "overlay button restores the smaller Gear surface")
run.loader.modOptions.kanto_gear.combined_primary = "gear"
run.loader.events:emit("mod.options_changed",
  { mod = "kanto_gear", key = "combined_primary" })
local overlayGameRect = run.loader.hooks:call("render.viewport", function(ctx)
  return { x = 0, y = 0, width = ctx.width, height = ctx.height }
end, { width = 1280, height = 720, generation = 1 })
local overlayDraws = {}
T.love.graphics.draw = function(image, ...)
  overlayDraws[#overlayDraws + 1] = image
end
local overlayCanvas = T.love.graphics.newCanvas(
  overlayGameRect.width, overlayGameRect.height)
run.loader.hooks:call("render.window", function(_, context)
  T.love.graphics.draw(context.canvas, context.x, context.y)
end, game, {
  canvas = overlayCanvas,
  x = overlayGameRect.x, y = overlayGameRect.y,
  width = overlayGameRect.width, height = overlayGameRect.height,
  windowWidth = 1280, windowHeight = 720, generation = 1,
})
T.love.graphics.draw = outputDraw
T.eq(#overlayDraws, 3,
  "Gear-first overlay redraws the smaller Game surface on top")
T.eq(overlayDraws[3], overlayCanvas,
  "swapped overlay keeps the Game surface visible")
run.loader.hooks:call("input.pointer", function()
  pointerPasses = pointerPasses + 1
  return false
end, game, { phase = "pressed",
  x = overlayGameRect.x + overlayGameRect.width / 2,
  y = overlayGameRect.y + overlayGameRect.height / 2 })
T.eq(pointerPasses, 2,
  "the smaller Game overlay keeps native pointer input")
overlayPressed = true
run.loader.hooks:call("input.step", function() end, game, 1 / 60)
local hiddenGameRect = run.loader.hooks:call("render.viewport", function(ctx)
  return { x = 0, y = 0, width = ctx.width, height = ctx.height }
end, { width = 1280, height = 720, generation = 1 })
local hiddenGameDraws = {}
T.love.graphics.draw = function(image, ...)
  hiddenGameDraws[#hiddenGameDraws + 1] = image
end
run.loader.hooks:call("render.window", function(_, context)
  T.love.graphics.draw(context.canvas, context.x, context.y)
end, game, {
  canvas = T.love.graphics.newCanvas(hiddenGameRect.width, hiddenGameRect.height),
  x = hiddenGameRect.x, y = hiddenGameRect.y,
  width = hiddenGameRect.width, height = hiddenGameRect.height,
  windowWidth = 1280, windowHeight = 720, generation = 1,
})
T.love.graphics.draw = outputDraw
T.eq(#hiddenGameDraws, 1,
  "hidden Gear-first overlay never presents the captured Game frame")
overlayPressed = false
run.loader.hooks:call("input.step", function() end, game, 1 / 60)
run.loader.modOptions.kanto_gear = {
  theme_v3 = "kanto", display_mode = "fullscreen", fullscreen_start = "game",
  screen_swap = false,
}
run.loader.events:emit("mod.options_changed",
  { mod = "kanto_gear", key = "display_mode" })
local fullscreenRect = run.loader.hooks:call("render.viewport", function(ctx)
  return { x = 0, y = 0, width = ctx.width, height = ctx.height }
end, { width = 1280, height = 720, generation = 1 })
T.check(not fullscreenRect.capture,
  "fullscreen Game does not pay for a final capture")
local fullscreenDraws = {}
T.love.graphics.draw = function(image, ...)
  fullscreenDraws[#fullscreenDraws + 1] = image
end
local fullscreenCanvas = T.love.graphics.newCanvas(
  fullscreenRect.width, fullscreenRect.height)
local fullscreenContext = {
  canvas = fullscreenCanvas, x = fullscreenRect.x, y = fullscreenRect.y,
  width = fullscreenRect.width, height = fullscreenRect.height,
  windowWidth = 1280, windowHeight = 720, generation = 1,
}
run.loader.hooks:call("render.window", function(_, context)
  T.love.graphics.draw(context.canvas, context.x, context.y)
end, game, fullscreenContext)
T.eq(#fullscreenDraws, 1,
  "fullscreen Game does not paint a hidden Gear surface")
run.loader.hooks:call("input.step", function() end, game, 1 / 60)
fullscreenDraws = {}
local fullscreenGearRect = run.loader.hooks:call("render.viewport", function(ctx)
  return { x = 0, y = 0, width = ctx.width, height = ctx.height }
end, { width = 1280, height = 720, generation = 1 })
T.check(fullscreenGearRect.capture,
  "fullscreen Gear requests final window composition")
run.loader.hooks:call("render.window", function(_, context)
  T.love.graphics.draw(context.canvas, context.x, context.y)
end, game, fullscreenContext)
T.love.graphics.draw = outputDraw
T.eq(#fullscreenDraws, 1,
  "fullscreen Gear omits the hidden Game surface after a Y swap")
swapPressed = false
run.loader.hooks:call("input.step", function() end, game, 1 / 60)
swapPressed, swapPolls = true, 0
local ownedDraws = 0
T.love.graphics.draw = function(...)
  ownedDraws = ownedDraws + 1
  return outputDraw(...)
end
T.eq(run.loader.hooks:call("render.output", function() return true end, {
  canvas = outputCanvas, width = 1280, height = 720,
}), true, "an earlier final-output owner remains authoritative")
T.love.graphics.draw = outputDraw
T.eq(ownedDraws, 0, "Kanto Gear does not paint over another output owner")
run.loader.modOptions.kanto_gear = { theme_v3 = "kanto", display_mode = "separate" }
run.loader.events:emit("mod.options_changed",
  { mod = "kanto_gear", key = "display_mode" })
local separateEnabled = false
local desktopFrames = 0
modCanvas = ownedHookUpvalue("render.output", "canvas") or modCanvas
local requestImageData, pollImageData = modCanvas.requestImageData,
  modCanvas.pollImageData
modCanvas.requestImageData, modCanvas.pollImageData = nil, nil
function modCanvas:newImageData() return {} end
run.loader.hooks:call("render.compose", function() return false end, {}, {
  secondScreen = { detected = function() return displayDetected end,
                   pollTouch = function() return nil end,
                   push = function() desktopFrames = desktopFrames + 1 return true end,
                   setEnabled = function(on) separateEnabled = on end },
})
local steadyTime = T.love.timer.getTime
T.love.timer.getTime = function() return 1 end
run.loader.hooks:call("render.compose", function() return false end, {}, {
  secondScreen = { detected = function() return displayDetected end,
                   pollTouch = function() return nil end,
                   push = function() desktopFrames = desktopFrames + 1 return true end,
                   setEnabled = function(on) separateEnabled = on end },
})
T.love.timer.getTime = steadyTime
modCanvas.requestImageData, modCanvas.pollImageData = requestImageData,
  pollImageData
modCanvas.newImageData = nil
T.eq(separateEnabled, true,
  "separate mode enables the host's companion display")
T.eq(desktopFrames, 1,
  "an idle page does not resubmit a frame when no choice exists")
run.loader.modOptions.kanto_gear = {
  theme_v3 = "kanto", display_mode = "separate", display_target = "handheld",
}
run.loader.events:emit("mod.options_changed",
  { mod = "kanto_gear", key = "display_target" })
run.loader.hooks:call("render.compose", function() return false end, {}, {
  secondScreen = { detected = function() return true end,
                   pollTouch = function() return nil end,
                   push = function() return true end },
})
T.eq(run.loader.hooks:call("render.output", function() return false end, {
  canvas = outputCanvas, width = 1280, height = 720,
}), true, "handheld target draws the Gear frame through final output")
local outputHook
for _, hook in ipairs(run.loader.hooks.chains["render.output"] or {}) do
  if hook.owner == "kanto_gear" then outputHook = hook.callback end
end
local handheldReady = Inspect.get(outputHook, "displayReady")
T.eq(handheldReady, true,
  "a rendered handheld frame stays clean until its contents change")
run.loader.modOptions.kanto_gear = { theme_v3 = "kanto", display_mode = "separate" }
run.loader.events:emit("mod.options_changed",
  { mod = "kanto_gear", key = "display_target" })
do
  local previousStates = game.stack.states
  function modCanvas:newImageData() return {} end
  local composeHook
  for _, hook in ipairs(run.loader.hooks.chains["render.compose"] or {}) do
    if hook.owner == "kanto_gear" then composeHook = hook.callback end
  end
  local root = { screenId = "BoxMenu", items = {}, index = 1 }
  local replacements = {
    { { world, { screenId = "BoxMenu", holdsUIAnchors = true } },
      "replacement PC root" },
    { { world, { screenId = "NamingScreen", glyphs = {}, row = 1, col = 1 } },
      "replacement naming screen" },
    { { world, { screenId = "MoveLearnMenu" } },
      "replacement move-learning screen" },
    { { world, root, { kind = "pc_box_withdraw" } },
      "replacement PC sublist" },
  }
  local ok, err = true
  for _, case in ipairs(replacements) do
    game.stack.states = case[1]
    local rendered, renderErr = pcall(function()
      composeHook(function() return false end, {}, {
        secondScreen = {
          detected = function() return true end,
          pollTouch = function() return nil end,
          push = function() return true end,
        },
      })
    end)
    if not rendered then
      ok, err = false, case[2] .. ": " .. tostring(renderErr)
      break
    end
  end
  local touchEvent
  for i = 1, Inspect.count(composeHook) do
    local name, value = Inspect.inspect(composeHook, i)
    if name == "touchEvent" then touchEvent = value break end
  end
  T.check(type(touchEvent) == "function",
    "PC regression tests reach the companion touch path")
  -- These are layout/contract checks: let each new screen settle and let
  -- the host consume the previous confirmation before the next gesture.
  local touchRuntime
  for i = 1, Inspect.count(touchEvent) do
    local name, value = Inspect.inspect(touchEvent, i)
    if name == "displayRuntime" then touchRuntime = value end
  end
  local function settledTouch(event)
    local clock = T.love.timer.getTime
    local time = clock()
    T.love.timer.getTime = function() return time end
    touchRuntime.syncTouchGuard()
    time = math.max(time, touchRuntime.touchGuard.readyAt) + 0.5
    run.loader.hooks:call("input.step", function() end, game, 1/60)
    touchEvent(event)
    T.love.timer.getTime = clock
  end
  local previousInput, previousBoxes, previousBox = game.input,
    game.save.boxes, game.save.currentBox
  local pressed
  game.input = {
    sourcePress = function(_, button) pressed = button end,
    sourceRelease = function() end,
  }
  game.save.currentBox = 1
  game.save.boxes = { {
    { species = "PIKACHU", nickname = "ONE", level = 5 },
    { species = "PIKACHU", nickname = "TWO", level = 6 },
    { species = "PIKACHU", nickname = "THREE", level = 7 },
    { species = "PIKACHU", nickname = "FOUR", level = 8 },
    { species = "PIKACHU", nickname = "FIVE", level = 9 },
  } }
  local chooseNative = assert(loadfile(path .. "/tests/support/menu_touch.lua"))()(touchRuntime, settledTouch)
  local pcRoot = { screenId = "BoxMenu", index = 1, update = function() end, items = {
    { label = "WITHDRAW <PK><MN>" }, { label = "DEPOSIT <PK><MN>" },
    { label = "RELEASE <PK><MN>" }, { label = "CHANGE BOX" },
    { label = "PRINT BOX" }, { label = "SEE YA!" },
  } }
  game.stack.states = { world, pcRoot }
  chooseNative(1)
  T.eq(pcRoot.index, 1,
    "wide PC root rows keep right-side touch on the native first item")
  T.eq(pressed, "a", "PC root touch confirms through native input")
  pressed = nil
  settledTouch("tap,136,134") -- Use the visible Next button in the classic theme.
  chooseNative(6)
  T.eq(pcRoot.index, 6,
    "Yellow's sixth PC root row remains touchable")
  T.eq(pressed, "a", "sixth PC root row confirms through native input")

  local deposit = { kind = "pc_box_deposit", index = 1, update = function() end, items = {
    { value = 1 }, { value = 2 }, { value = 3 }, { value = 4 },
  } }
  game.stack.states = { world, pcRoot, deposit }
  pressed = nil
  chooseNative(1)
  T.eq(deposit.index, 1,
    "deposit's shared party card targets the original native slot")
  T.eq(pressed, "a", "deposit touch confirms through native input")

  local withdraw = { kind = "pc_box_withdraw", index = 1, update = function() end, items = {
    { value = 1 }, { value = 2 }, { value = 3 }, { value = 4 },
  } }
  game.stack.states = { world, pcRoot, withdraw }
  chooseNative(2)
  T.eq(withdraw.index, 2,
    "box grid retains the original native slot number")

  local change = { kind = "pc_box_change", index = 5, update = function() end, items = {} }
  for i = 1, 12 do
    change.items[i] = { label = "BOX " .. i, right = "0/20", value = i }
  end
  game.stack.states = { world, pcRoot, change }
  chooseNative(5)
  T.eq(change.index, 5,
    "change-box touch stays on the first visible native list row")

  local oldMachine = game.data.items.TM_FIX
  game.data.items.TM_FIX = { teaches = "FIX_EMBERISH" }
  local learnMon = { species = "PIKACHU", moves = {
    { id = "TACKLE" }, { id = "FIX_EMBERISH" },
    { id = "TACKLE" }, { id = "FIX_EMBERISH" },
  } }
  local pack = { screenId = "Gen2PackMenu", index = 1,
    rows = { { id = "TM_FIX" } } }
  local picker = { screenId = "Gen2MoveDeleter", mon = learnMon,
    list = learnMon.moves, row = 1 }
  game.stack.states = { world, pack, picker }
  pressed = nil
  settledTouch("tap,20,90")
  T.eq(picker.row, 3,
    "TM/HM replacement rows follow the native vertical move order")
  T.eq(pressed, "a", "TM/HM replacement confirms the native move slot")
  pressed = nil
  settledTouch("tap,80,140")
  T.eq(pressed, nil,
    "TM/HM replacement has no invalid fifth cancel slot")
  local gen1Learn = { screenId = "MoveLearnMenu", mon = learnMon,
    newMoveId = "FIX_EMBERISH", selecting = false, index = 1 }
  local learnChoice = { isTextBox = true, index = 2,
    onChoose = function() end }
  game.stack.states = { world, gen1Learn, learnChoice }
  local tapFn
  for i = 1, Inspect.count(touchEvent) do
    local name, value = Inspect.inspect(touchEvent, i)
    if name == "tap" then tapFn = value break end
  end
  local choiceFn
  for i = 1, Inspect.count(tapFn) do
    local name, value = Inspect.inspect(tapFn, i)
    if name == "dialogueChoice" then choiceFn = value break end
  end
  T.eq(choiceFn(), learnChoice,
    "Gen 1 move learning exposes the shared YES/NO choice")
  local oldTime = T.love.timer.getTime
  T.love.timer.getTime = function() return 1000 end
  run.loader.hooks:call("render.compose", function() return false end, {}, {
    secondScreen = { detected = function() return displayDetected end,
                     pollTouch = function() return nil end,
                     push = function() return true end },
  })
  T.love.timer.getTime = function() return 1001 end
  tapFn(80, 60)
  T.love.timer.getTime = function() return 1002 end
  tapFn(80, 60)
  T.love.timer.getTime = oldTime
  T.eq(learnChoice.index, 1,
    "Gen 1 move learning uses the shared YES/NO touch layout")
  T.eq(pressed, "a", "the shared move-learning choice confirms natively")
  game.data.items.TM_FIX = oldMachine
  game.input, game.save.boxes, game.save.currentBox = previousInput,
    previousBoxes, previousBox
  modCanvas.newImageData = nil
  game.stack.states = previousStates
  T.check(ok,
    "replacement menu screens fall back safely: " .. tostring(err))
end
T.eq(run.loader.hooks:call("render.output_enabled",
  function() return false end), false,
  "disabling one-window layout restores native output")
run.loader.hooks:call("input.step", function() end, game, 1 / 60)
T.eq(swapPolls, 0, "disabled screen swapping never polls Y")
run.loader.modOptions.kanto_gear = { screen_swap = true, display_mode = "separate" }
run.loader.events:emit("mod.options_changed",
  { mod = "kanto_gear", key = "screen_swap" })
run.loader.hooks:call("input.step", function() end, game, 1 / 60)
T.check(swapPolls > 0, "enabled screen swapping polls Y")
do
  local summary = { screenId = "SummaryMenu", page = 1,
    mon = game.save.party[1] }
  local previousStates = game.stack.states
  local summaryHook
  for _, entry in ipairs(run.loader.hooks.chains["screen.render_visible"] or {}) do
    if entry.owner == "kanto_gear" then summaryHook = entry.callback end
  end
  local readyUpvalue
  local battleUpvalue
  readyUpvalue = "displayReady"; battleUpvalue = "battle"
  T.check(readyUpvalue ~= nil, "summary hook tracks companion readiness")
  T.check(battleUpvalue ~= nil, "summary hook tracks its battle snapshot")
  local _, previousReady = Inspect.inspect(summaryHook, readyUpvalue)
  local _, previousBattle = Inspect.inspect(summaryHook, battleUpvalue)
  Inspect.assign(summaryHook, readyUpvalue, true)
  game.stack.states = { world, summary }
  T.eq(run.loader.hooks:call("screen.render_visible",
    function() return true end, summary), true,
    "Gen 1 field summaries keep their native top-screen rendering")
  game.stack.states = { world, { isBattleState = true }, summary }
  T.eq(run.loader.hooks:call("screen.render_visible",
    function() return true end, summary), true,
    "missing battle snapshots leave the native summary visible")
  Inspect.assign(summaryHook, battleUpvalue, {})
  local previousBattleView = run.loader.modOptions.kanto_gear.battle_view
  run.loader.modOptions.kanto_gear.battle_view = "standard"
  T.eq(run.loader.hooks:call("screen.render_visible",
    function() return true end, summary), true,
    "Gen 1 Standard battle summaries remain visible on the top screen")
  run.loader.modOptions.kanto_gear.battle_view = "gear"
  T.eq(run.loader.hooks:call("screen.render_visible",
    function() return true end, summary), false,
    "Gen 1 Gear battle summaries render only on the companion screen")
  local raw = { isBattleState = true, kind = "wild" }
  local invalidParty = { screenId = "PartyMenu" }
  local throwingParty = { screenId = "PartyMenu", index = 1,
    isCancel = function() error("replacement contract") end }
  local validParty = { screenId = "PartyMenu", index = 1 }
  local invalidBag = { screenId = "BagMenu" }
  local validBag = { screenId = "BagMenu", items = {}, index = 1 }
  run.loader.modOptions.kanto_gear.battle_view = "gear"
  game.stack.states = { world, raw, invalidParty }
  T.eq(run.loader.hooks:call("screen.render_visible",
    function() return true end, invalidParty), true,
    "replacement battle party menus remain visible on the top screen")
  game.stack.states = { world, raw, throwingParty }
  T.eq(run.loader.hooks:call("screen.render_visible",
    function() return true end, throwingParty), true,
    "throwing replacement party contracts fail closed")
  game.stack.states = { world, raw, validParty }
  T.eq(run.loader.hooks:call("screen.render_visible",
    function() return true end, validParty), false,
    "native-contract battle party menus can move to the companion screen")
  game.stack.states = { world, raw, invalidBag }
  T.eq(run.loader.hooks:call("screen.render_visible",
    function() return true end, invalidBag), true,
    "replacement battle bag menus remain visible on the top screen")
  game.stack.states = { world, raw, validBag }
  T.eq(run.loader.hooks:call("screen.render_visible",
    function() return true end, validBag), false,
    "native-contract battle bag menus can move to the companion screen")
  T.eq(run.loader.hooks:call("ui.party.grid_navigation",
    function() return false end, invalidParty), false,
    "replacement battle party menus retain native navigation")
  T.eq(run.loader.hooks:call("ui.party.grid_navigation",
    function() return false end, validParty), true,
    "GEAR owns its visible party grid")
  run.loader.modOptions.kanto_gear.battle_view = "full"
  T.eq(run.loader.hooks:call("ui.party.grid_navigation",
    function() return false end, validParty), true,
    "FULL GEAR native-contract party menus opt into companion navigation")
  run.loader.modOptions.kanto_gear.battle_view = previousBattleView
  Inspect.assign(summaryHook, battleUpvalue, previousBattle)
  Inspect.assign(summaryHook, readyUpvalue, previousReady)
  game.stack.states = previousStates
end
do
  local inputHook
  for _, entry in ipairs(run.loader.hooks.chains["input.step"] or {}) do
    if entry.owner == "kanto_gear" then inputHook = entry.callback end
  end
  local moveInfoUpvalue
  moveInfoUpvalue = "moveInfo"
  T.check(moveInfoUpvalue ~= nil,
    "input hook owns the move-info overlay state")
  local previousOverlayCompanion = Inspect.get(inputHook, "companion")
  local previousOverlayReady = Inspect.get(inputHook, "displayReady")
  local previousOverlayBattle = Inspect.get(inputHook, "battle")
  Inspect.assign(inputHook, "companion", { detected = function() return true end })
  Inspect.assign(inputHook, "displayReady", true)
  Inspect.assign(inputHook, "battle", nil)
  Inspect.assign(inputHook, moveInfoUpvalue, { name = "TACKLE" })
  game.input = { pressQueue = { "b", "a", "b" } }
  local previousSwapPressed = swapPressed
  swapPressed = false
  run.loader.hooks:call("input.step", function() end, game, 1 / 60)
  swapPressed = previousSwapPressed
  T.eq(#game.input.pressQueue, 0,
    "move info consumes every input queued behind its closing B")
  local _, openMoveInfo = Inspect.inspect(inputHook, moveInfoUpvalue)
  T.eq(openMoveInfo, nil, "B closes the move-info overlay")

  Inspect.assign(inputHook, moveInfoUpvalue, { name = "TACKLE" })
  game.input = { pressQueue = { "a", "down" } }
  run.loader.hooks:call("input.step", function() end, game, 1 / 60)
  _, openMoveInfo = Inspect.inspect(inputHook, moveInfoUpvalue)
  T.eq(#game.input.pressQueue, 2,
    "field move details preserve native selection and navigation inputs")
  T.eq(openMoveInfo.name, "TACKLE",
    "inputs other than B leave move info open")
  Inspect.assign(inputHook, moveInfoUpvalue, nil)

  Inspect.assign(inputHook, "companion", previousOverlayCompanion)
  Inspect.assign(inputHook, "displayReady", previousOverlayReady)
  Inspect.assign(inputHook, "battle", previousOverlayBattle)

  local battleUpvalue
  battleUpvalue = "battle"
  T.check(battleUpvalue ~= nil, "input hook owns the battle snapshot")
  local _, previousBattle = Inspect.inspect(inputHook, battleUpvalue)
  local upvalue = assert(loadfile(assert(os.getenv("KANTO_GEAR_MOD_PATH")) .. "/tests/support/runtime.lua"))().get
  local displayRuntime = upvalue(inputHook, "displayRuntime")
  local hgssRuntime = upvalue(inputHook, "hgssRuntime")
  T.check(type(displayRuntime.learningMoveInfo) == "function",
    "move-learning details reuse the shared move-info path")
  T.check(type(hgssRuntime.battleMon) == "function",
    "HGSS battle view exposes its move-card model")
  local oldTackle = game.data.moves.TACKLE
  game.data.moves.TACKLE = { name = "TACKLE", power = 35,
    accuracy = 95, pp = 35, type = "NORMAL" }
  Inspect.assign(inputHook, battleUpvalue, {
    player = {}, moves = { { id = "TACKLE", pp = 30, maxPp = 35 } },
  })
  local battleMove = hgssRuntime.battleMon().moves[1]
  T.eq(battleMove.powerText, "35",
    "HGSS battle cards fall back to canonical move power")
  game.data.moves.TACKLE.power = 0
  battleMove = hgssRuntime.battleMon().moves[1]
  T.eq(battleMove.powerText, "--",
    "HGSS battle cards keep status move power empty")
  local summaryReadyUpvalue
  summaryReadyUpvalue = "displayReady"
  T.check(summaryReadyUpvalue ~= nil,
    "HGSS Gen 1 summary navigation observes companion readiness")
  local _, previousSummaryReady = Inspect.inspect(
    displayRuntime.remapBattleSummaryInput, summaryReadyUpvalue)
  local previousTheme = run.loader.modOptions.kanto_gear.theme_v3
  local previousMoveDetails = run.loader.modOptions.kanto_gear.move_details
  local previousBattleView = run.loader.modOptions.kanto_gear.battle_view
  local previousStates = game.stack.states
  local previousSummaryInput = game.input
  local summaryMon = game.save.party[1]
  local previousMoves = summaryMon.moves
  local oldSecondMove = game.data.moves.FIX_SUMMARY_2
  game.data.moves.TACKLE.power = 35
  game.data.moves.FIX_SUMMARY_2 = {
    name = "SECOND MOVE", type = "FIRE", pp = 15,
    power = 60, accuracy = 95,
  }
  summaryMon.moves = {
    { id = "TACKLE", pp = 30 },
    { id = "FIX_SUMMARY_2", pp = 10 },
  }
  local rawSummaryBattle = { isBattleState = true }
  local summaryState = {
    screenId = "SummaryMenu", page = 2, moveIndex = 1,
    mon = summaryMon,
  }
  run.loader.modOptions.kanto_gear.theme_v3 = "hgss"
  run.loader.modOptions.kanto_gear.move_details = true
  run.loader.modOptions.kanto_gear.battle_view = "gear"
  run.loader.events:emit("mod.options_changed",
    { mod = "kanto_gear", key = "theme_v3" })
  Inspect.assign(displayRuntime.remapBattleSummaryInput,
    summaryReadyUpvalue, true)
  Inspect.assign(inputHook, "battle", { player = {}, moves = summaryMon.moves })
  game.stack.states = { world, rawSummaryBattle, summaryState }
  local inspection = displayRuntime.summaryContext(summaryState)
  inspection.page = 2
  game.input = { pressQueue = { "down" } }
  displayRuntime.remapBattleSummaryInput(game)
  T.eq(inspection.moveIndex, 2, "GEAR moves focus in its owned summary")
  T.eq(#game.input.pressQueue, 0, "GEAR consumes its summary directional input")
  run.loader.modOptions.kanto_gear.battle_view = "full"
  displayRuntime.remapBattleSummaryInput(game)
  T.eq(inspection.moveIndex, 2,
    "owned HGSS Gen 1 battle summary moves focus with the D-pad")
  T.eq(hgssRuntime.summaryMove(summaryState, 2).id, "FIX_SUMMARY_2",
    "Gen 1 summary exposes the focused move to the shared detail path")
  game.input.pressQueue = { "a" }
  displayRuntime.remapBattleSummaryInput(game)
  T.eq(#game.input.pressQueue, 0,
    "owned HGSS Gen 1 summary consumes confirm input")
  _, openMoveInfo = Inspect.inspect(inputHook, moveInfoUpvalue)
  T.eq(openMoveInfo and openMoveInfo.id, "FIX_SUMMARY_2",
    "A opens the focused Gen 1 summary move description")
  Inspect.assign(inputHook, moveInfoUpvalue, nil)
  summaryMon.moves = previousMoves
  game.data.moves.FIX_SUMMARY_2 = oldSecondMove
  game.stack.states = previousStates
  game.input = previousSummaryInput
  run.loader.modOptions.kanto_gear.theme_v3 = previousTheme
  run.loader.modOptions.kanto_gear.move_details = previousMoveDetails
  run.loader.modOptions.kanto_gear.battle_view = previousBattleView
  run.loader.events:emit("mod.options_changed",
    { mod = "kanto_gear", key = "theme_v3" })
  Inspect.assign(displayRuntime.remapBattleSummaryInput,
    summaryReadyUpvalue, previousSummaryReady)
  game.data.moves.TACKLE = oldTackle
  Inspect.assign(inputHook, battleUpvalue, previousBattle)
  previousStates = game.stack.states
  local learnMon = {
    species = "PIKACHU",
    moves = { { id = "TACKLE", pp = 12 }, { id = "FIX_EMBERISH", pp = 8 } },
  }
  local learn = {
    screenId = "MoveLearnMenu", mon = learnMon,
    newMoveId = "FIX_EMBERISH", selecting = false, index = 1,
  }
  game.stack.states = { world, learn }
  T.eq(displayRuntime.learningMoveInfo().id, "FIX_EMBERISH",
    "Gen 1 move learning inspects the new move before selection")
  learn.selecting = true
  T.eq(displayRuntime.learningMoveInfo().id, "TACKLE",
    "Gen 1 move learning inspects the highlighted old move")
  learn.index = #learnMon.moves + 1
  T.eq(displayRuntime.learningMoveInfo().id, "FIX_EMBERISH",
    "the move-learning cancel row keeps the new move inspectable")

  local previousItems = game.data.items
  game.data.items = { TM_FIX = { teaches = "FIX_EMBERISH" } }
  local gen2Pack = {
    screenId = "Gen2PackMenu", index = 1,
    rows = { { id = "TM_FIX" } },
  }
  local gen2Picker = {
    screenId = "Gen2MoveDeleter", mon = learnMon,
    list = learnMon.moves, row = 1,
  }
  game.stack.states = { world, gen2Pack, gen2Picker }
  local bagLearn = displayRuntime.moveLearnScreen()
  T.eq(bagLearn.newMoveId, "FIX_EMBERISH",
    "Gen 2 bag TMs reuse the shared move-learning screen")
  T.eq(bagLearn.native, gen2Picker,
    "the companion keeps the native Gen 2 move picker authoritative")
  T.eq(displayRuntime.learningMoveInfo().id, "TACKLE",
    "Gen 2 bag move learning inspects the highlighted old move")
  gen2Pack.rows[1].id = "NOT_A_MACHINE"
  T.eq(displayRuntime.moveLearnScreen(), nil,
    "unrelated Gen 2 move deleters stay on the native top screen")
  game.data.items = previousItems

  local gen2Learn = {
    screenId = "Gen2BattleState", phase = "ask-forget", messageTimer = 0,
    pendingLearn = { index = 1, move = "TACKLE", moveName = "TACKLE" },
    forgetIndex = 2, battle = { party = { learnMon } },
  }
  game.stack.states = { world, gen2Learn }
  T.eq(displayRuntime.learningMoveInfo().id, "TACKLE",
    "Gen 2 move learning inspects the new move before selection")
  gen2Learn.phase = "choose-forget"
  T.eq(displayRuntime.learningMoveInfo().id, "FIX_EMBERISH",
    "Gen 2 move learning inspects the highlighted old move")
  game.stack.states = previousStates

  local composeHook
  for _, entry in ipairs(run.loader.hooks.chains["render.compose"] or {}) do
    if entry.owner == "kanto_gear" then composeHook = entry.callback end
  end
  local changePage = upvalue(upvalue(upvalue(composeHook, "touchEvent"), "tap"), "changePage")
  local refreshTools = upvalue(changePage, "refreshTools")
  local api = upvalue(refreshTools, "mod")
  local previousTheme = run.loader.modOptions.kanto_gear.theme_v3
  run.loader.modOptions.kanto_gear.theme_v3 = "hgss"
  run.loader.events:emit("mod.options_changed",
    { mod = "kanto_gear", key = "theme_v3" })
  local getStepTime, stepNow = T.love.timer.getTime, 100
  T.love.timer.getTime = function() return stepNow end
  run.loader.events:emit("world.stepped", { mapId = "FIX_ROUTE" })
  stepNow = 100.2
  run.loader.events:emit("world.stepped", { mapId = "FIX_ROUTE" })
  T.eq(displayRuntime.lastStepAt, 100.2,
    "successive steps coalesce into one companion refresh")
  stepNow = 100.55
  T.eq(displayRuntime.updateStepRefresh(stepNow), false,
    "step-driven companion rendering waits while movement continues")
  T.eq(displayRuntime.lastStepAt, 100.2,
    "step-driven companion rendering waits while movement continues")
  stepNow = 100.7
  T.eq(displayRuntime.updateStepRefresh(stepNow), true,
    "the companion schedules one refresh once movement pauses")
  T.eq(displayRuntime.lastStepAt, nil,
    "the companion catches up once movement pauses")
  T.love.timer.getTime = getStepTime
  run.loader.modOptions.kanto_gear.theme_v3 = previousTheme
  run.loader.events:emit("mod.options_changed",
    { mod = "kanto_gear", key = "theme_v3" })
  local refreshBattle = upvalue(composeHook, "refreshBattle")
  local compat = upvalue(refreshBattle, "compat")
  local enemyInfo = compat.enemyInfo({
    species = "FIXMON_B", name = "FIXMON B", level = 9,
  }, game.data, { pokedex = {
    seen = { FIXMON_B = true }, owned = { FIXMON_B = true },
  } }, { dvs = { attack = 15, defense = 14, speed = 13, special = 12 } })
  T.eq(enemyInfo.dex, 2, "enemy info reads the species Pokédex number")
  T.eq(enemyInfo.types[1], "FIRE", "enemy info reads the species base type")
  T.check(enemyInfo.seen and enemyInfo.caught,
    "enemy info reports existing Pokédex flags without inventing counts")
  T.eq(enemyInfo.weak[1].type, "WATER",
    "enemy info derives weaknesses from the active type chart")
  T.eq(enemyInfo.resist[1].type, "GRASS",
    "enemy info derives resistances from the active type chart")
  T.eq(enemyInfo.dvs.hp, 10,
    "enemy info derives the HP DV from the four stored DVs")
  T.eq(enemyInfo.dvs.special, 12,
    "enemy info exposes the shared Gen 1 and Gen 2 special DV")
  T.eq(compat.enemyDvs({ dvs = { attack = 16, defense = 1,
    speed = 1, special = 1 } }), nil,
    "enemy info hides invalid DV data instead of drawing corrupted values")
  local originalTypes = game.data.pokemon.FIXMON_B.types
  game.data.pokemon.FIXMON_B.types = { "NORMAL", "NORMAL" }
  local monoInfo = compat.enemyInfo({ species = "FIXMON_B" }, game.data, {})
  T.eq(#monoInfo.types, 1,
    "enemy info collapses duplicated Gen 2 monotype slots")
  game.data.pokemon.FIXMON_B.types = originalTypes
  local virtualBag = {
    screenId = "BagMenu", index = 1,
    items = {
      { value = "POTION", label = "POTION", right = "x2" },
      { value = "ANTIDOTE", label = "ANTIDOTE", right = "x1" },
    },
    __gen3uiBagPocketIndex = 1,
    __gen3uiBagViewIndex = 1,
    __gen3uiBagViewRows = {
      { value = "POTION", label = "POTION", right = "x2" },
      { value = "ANTIDOTE", label = "ANTIDOTE", right = "x1" },
    },
  }
  T.eq(compat.battleBagMenu({ screenId = "BagMenu" }), nil,
    "replacement battle bags without the native list contract are ignored")
  T.eq(compat.battleBagMenu({ screenId = "Gen2PackMenu", rows = {}, index = 1,
    pocket = function() error("replacement contract") end }), nil,
    "throwing replacement Gen 2 pack contracts fail closed")
  T.eq(compat.battleBagMenu(virtualBag).index, 1,
    "virtual categorized bags start on their visible selection")
  virtualBag.__gen3uiBagViewIndex = 2
  T.eq(compat.battleBagMenu(virtualBag).index, 2,
    "virtual bag controller movement refreshes the companion cursor")
  virtualBag.index = 2
  T.eq(compat.battleBagMenu(virtualBag).index, 2,
    "native action synchronization keeps the virtual bag authoritative")
  local nativeBag = {
    screenId = "BagMenu", index = 1,
    items = virtualBag.items,
    __gen3uiBagPocketIndex = 1,
    __gen3uiBagViewIndex = 1,
    __gen3uiBagViewRows = virtualBag.__gen3uiBagViewRows,
  }
  compat.battleBagMenu(nativeBag)
  nativeBag.index = 2
  T.eq(compat.battleBagMenu(nativeBag), nativeBag,
    "disabled virtual bag rendering keeps native controller movement")
  compat.selectBattleBagItem(virtualBag, 1)
  T.eq(virtualBag.index, 1,
    "companion touch resolves a virtual row to the native bag item")
  T.eq(virtualBag.__gen3uiBagViewIndex, 1,
    "companion touch also updates the virtual bag selection")
  local directUses = 0
  local directBag = {
    screenId = "Gen2PackMenu", battle = true, index = 1,
    rows = { { id = "POTION" } },
    hasSubmenu = function() return true end,
    submenuRows = function() return { "use", "quit" } end,
    useSelected = function() directUses = directUses + 1 end,
  }
  local directQueue = { "a" }
  T.check(compat.useBattleBagItemDirectly(directBag, directQueue),
    "owned Gen 2 battle bags skip the hidden USE submenu")
  T.eq(directUses, 1, "the visible item selection uses the item once")
  T.eq(#directQueue, 0, "the direct item use consumes the original A press")
  directBag.submenuRows = function() return { "quit" } end
  directQueue = { "a" }
  T.check(not compat.useBattleBagItemDirectly(directBag, directQueue),
    "QUIT-only battle items retain their native refusal menu")
  T.eq(#directQueue, 1, "unusable items retain their native A press")
  directBag.submenuRows = function() return { "use", "quit" } end
  directBag.hasSubmenu = function() return false end
  T.check(not compat.useBattleBagItemDirectly(directBag, directQueue),
    "older one-press battle bags keep their native input path")
  local oldWorld = rawget(api, "world")
  local oldBicycle = game.data.items.BICYCLE
  local oldCut = game.data.moves.CUT
  game.data.items.BICYCLE = { name = "FAHRRAD" }
  game.data.moves.CUT = { name = "ZERSCHNEIDER" }
  api.world = { availableFieldActions = function()
    return {
      { id = "bicycle", label = "BICYCLE" },
      { id = "cut", label = "CUT" },
      { id = "bicycle", label = "BIKE OFF" },
    }
  end }
  refreshTools()
  local actions = upvalue(refreshTools, "tools")
  T.eq(actions[1].label, "FAHRRAD",
    "Tools use the translated item name")
  T.eq(actions[2].label, "ZERSCHNEIDER",
    "Tools use the translated move name")
  T.eq(actions[3].label, "BIKE OFF",
    "contextual tool labels keep their specific meaning")
  api.world = { availableFieldActions = function()
    return {}, "world is busy"
  end }
  refreshTools()
  T.eq(upvalue(refreshTools, "tools"), actions,
    "Tools keep their stable list during a walking frame")
  api.world = oldWorld
  game.data.items.BICYCLE = oldBicycle
  game.data.moves.CUT = oldCut
  game.input = nil
end
T.eq(run.loader.hooks:call("battle.caught_marker_visible",
  function() return false end, {}), true,
  "Kanto Gear shows its caught icon by default")
run.loader.modOptions.kanto_gear = { caught_icon = false, display_mode = "separate" }
T.eq(run.loader.hooks:call("battle.caught_marker_visible",
  function() return true end, {}), true,
  "disabling Kanto's icon preserves another mod's marker")
T.eq(run.loader.hooks:call("battle.caught_marker_visible",
  function() return false end, {}), false,
  "disabling Kanto's icon does not force the native marker")
run.loader.modOptions.kanto_gear.caught_icon = true
T.love.graphics.newCanvas = function(...)
  local canvas = newCanvas(...)
  function canvas:requestImageData() return true end
  function canvas:pollImageData() return nil end
  return canvas
end
local previousThemeCanvas
for _, theme in ipairs({
  "hgss", "hgss_dark", "hgss_auto", "modern_light", "modern_dark", "kanto",
}) do
  run.loader.modOptions.kanto_gear.theme_v3 = theme
  run.loader.events:emit("mod.options_changed",
    { mod = "kanto_gear", key = "theme_v3" })
  local hgss = theme == "hgss" or theme == "hgss_dark"
    or theme == "hgss_auto"
  local activeCanvas = ownedHookUpvalue("render.output", "canvas")
  if previousThemeCanvas then
    T.check(activeCanvas ~= previousThemeCanvas,
      "live theme changes replace an in-flight companion canvas")
  end
  previousThemeCanvas = activeCanvas
  T.eq(activeCanvas:getWidth(), hgss and 240 or 160,
    "theme canvas width follows its renderer")
  T.eq(activeCanvas:getHeight(), hgss and 216 or 144,
    "theme canvas height follows its renderer")
end
T.love.graphics.newCanvas = newCanvas
T.eq(#run.errors, 0, "theme changes apply live without mod errors")
run.loader.hooks:call("input.step", function() end, game, 1 / 60)
swapPressed = false
run.loader.modOptions.kanto_gear.trigger_tabs = true
for i = 1, 3 do
  trigger.right = 0.8
  run.loader.hooks:call("input.step", function() end, game, 1 / 60)
  if i == 1 then
    run.loader.hooks:call("input.step", function() end, game, 1 / 60)
  end
  trigger.right = 0
  run.loader.hooks:call("input.step", function() end, game, 1 / 60)
end
run.loader.hooks:call("render.compose", function() return false end, {}, {
  secondScreen = { detected = function() return displayDetected end,
                   pollTouch = function() return nil end,
                   push = function() return true end },
})
T.eq(#run.errors, 0, "trigger polling is safe and edge-triggered")

do
  local previousStates = game.stack.states
  local previousOptions = run.loader.modOptions.kanto_gear
  local getTime = T.love.timer.getTime
  local PromptSprites = require("src.pokemon.Sprites")
  local promptSpritePath = PromptSprites.path
  local promptSprites = 0
  local learnPrompt = {
    screenId = "MoveLearnMenu", mon = game.save.party[1],
    newMoveId = "FIX_EMBERISH", selecting = false, index = 1,
  }
  game.stack.states = { world, learnPrompt,
    { isTextBox = true, waiting = true } }
  local fakeTime = 1
  T.love.timer.getTime = function() return fakeTime end
  PromptSprites.path = function(...)
    promptSprites = promptSprites + 1
    return promptSpritePath(...)
  end
  run.loader.modOptions.kanto_gear = { battle_view = "gear", display_mode = "separate" }
  run.loader.events:emit("mod.options_changed",
    { mod = "kanto_gear", key = "battle_view" })
  run.loader.hooks:call("render.compose", function() return false end, {}, {
    secondScreen = { detected = function() return displayDetected end,
                     pollTouch = function() return nil end,
                     push = function() return true end },
  })
  local beforeChoice = promptSprites
  fakeTime = 2
  game.stack.states = { world, learnPrompt, {
    isTextBox = true, index = 1, onChoose = function() end,
  } }
  run.loader.hooks:call("render.compose", function() return false end, {}, {
    secondScreen = { detected = function() return displayDetected end,
                     pollTouch = function() return nil end,
                     push = function() return true end },
  })
  T.eq(promptSprites, beforeChoice + 1,
    "move-learning choices retain the identified Pokemon in the shared prompt")
  PromptSprites.path = promptSpritePath
  T.love.timer.getTime = getTime
  game.stack.states = previousStates
  run.loader.modOptions.kanto_gear = previousOptions
  run.loader.events:emit("mod.options_changed",
    { mod = "kanto_gear", key = "battle_view" })
  T.check(promptSprites > 0,
    "full-moveset TM prompt is safe outside battle")
end

run.loader.events:emit("world.stepped", { mapId = "FIX_ROUTE" })

-- An animated sprite mod may resolve a menu front pic to a format LÖVE cannot
-- decode directly. Use the shared image-data loader before the icon fallback.
local Sprites = require("src.pokemon.Sprites")
local navigate = Inspect.get(Inspect.get(ownedHookUpvalue("render.compose", "touchEvent"), "tap"), "changePage")
local Assets = require("src.render.Assets")
local spritePath = Sprites.path
local imageData = Assets.imageData
local newImage = T.love.graphics.newImage
local drawImage = T.love.graphics.draw
local fallbackIcons = 0
local fallbackIsWhite = false
local fallbackPhase = false
local fallbackImage
local decodedFrames = 0
local genericSprites, ownedSprites = 0, 0
local PaletteFX = require("src.render.PaletteFX")
local GbcPalette = require("src.render.GbcPalette")
local monPal = PaletteFX.monPal
local paletteWith = GbcPalette.with
local paletteAvailable = GbcPalette.available
local nativeMonColors = {
  { 255, 255, 255 }, { 248, 184, 112 }, { 152, 80, 136 }, { 0, 0, 0 },
}
local nativeMonPaletteUses = 0
local trueColorMonPalCalls = 0
local originalIcons = game.data.icons
game.data.icons = {
  bySpecies = { PIKACHU = "TEST_ICON" },
  icons = { TEST_ICON = "official-icon.png" },
}
Sprites.path = function(_, _, _, opts)
  if opts and opts.mon then ownedSprites = ownedSprites + 1
  else genericSprites = genericSprites + 1 end
  return "unsupported.gif", true
end
Assets.imageData = function(path)
  if path == "unsupported.gif" then
    decodedFrames = decodedFrames + 1
    return "decoded-frame.png"
  end
  return imageData(path)
end
T.love.graphics.draw = function(image, quad, x, y, rotation, sx, sy, ...)
  if fallbackPhase and image == fallbackImage then
    fallbackIcons = fallbackIcons + 1
    local r, g, b, a = T.love.graphics.getColor()
    fallbackIsWhite = r == 1 and g == 1 and b == 1 and a == 1
  end
  return drawImage(image, quad, x, y, rotation, sx, sy, ...)
end
T.love.graphics.newImage = function(path, ...)
  if path == "unsupported.gif" or path == "unavailable.gif" then
    error("unsupported image format")
  end
  local image = newImage(path, ...)
  if path == "official-icon.png" then fallbackImage = image end
  return image
end
PaletteFX.monPal = function(...)
  trueColorMonPalCalls = trueColorMonPalCalls + 1
  return monPal(...)
end
GbcPalette.available = function() return true end
for _ = 1, 32 do
  navigate(1)
  trigger.right = 0.8
  run.loader.hooks:call("input.step", function() end, game, 1 / 60)
  trigger.right = 0
  run.loader.hooks:call("input.step", function() end, game, 1 / 60)
  run.loader.hooks:call("render.compose", function() return false end, {}, {
    secondScreen = { detected = function() return displayDetected end,
                     pollTouch = function() return nil end,
                     push = function() return true end },
  })
  if decodedFrames > 0 and genericSprites > 0 and ownedSprites > 0 then break end
end
T.check(decodedFrames > 0,
  "unsupported hooked sprites use the shared image-data loader")
T.check(genericSprites > 0,
  "Guide sprites use the live sprite resolver")
T.check(ownedSprites > 0,
  "owned Pokemon screens pass their live Pokemon to the sprite resolver")
T.eq(fallbackIcons, 0,
  "decoded Party sprite frames do not use placeholder icons")
T.eq(trueColorMonPalCalls, 0,
  "full-color mod sprites bypass native palette remapping")
PaletteFX.monPal = function() return nativeMonColors end
GbcPalette.with = function(colors, body)
  if colors == nativeMonColors then
    nativeMonPaletteUses = nativeMonPaletteUses + 1
  end
  return body()
end
Sprites.path = function(_, _, _, opts)
  if opts and opts.mon then ownedSprites = ownedSprites + 1
  else genericSprites = genericSprites + 1 end
  return "decoded-frame.png", false
end
for _ = 1, 32 do
  navigate(1)
  trigger.right = 0.8
  run.loader.hooks:call("input.step", function() end, game, 1 / 60)
  trigger.right = 0
  run.loader.hooks:call("input.step", function() end, game, 1 / 60)
  run.loader.hooks:call("render.compose", function() return false end, {}, {
    secondScreen = { detected = function() return displayDetected end,
                     pollTouch = function() return nil end,
                     push = function() return true end },
  })
  if nativeMonPaletteUses > 0 then break end
end
T.check(nativeMonPaletteUses > 0,
  "Gen 1 Pokemon sprites use their native species palette")
Sprites.path = function() return "unavailable.gif", true end
fallbackPhase = true
Assets.imageData = function(path)
  if path == "unavailable.gif" then error("unavailable image data") end
  return imageData(path)
end
for _ = 1, 32 do
  navigate(1)
  trigger.right = 0.8
  run.loader.hooks:call("input.step", function() end, game, 1 / 60)
  trigger.right = 0
  run.loader.hooks:call("input.step", function() end, game, 1 / 60)
  run.loader.hooks:call("render.compose", function() return false end, {}, {
    secondScreen = { detected = function() return displayDetected end,
                     pollTouch = function() return nil end,
                     push = function() return true end },
  })
  if fallbackIcons > 0 then break end
end
Sprites.path, Assets.imageData = spritePath, imageData
PaletteFX.monPal, GbcPalette.with = monPal, paletteWith
GbcPalette.available = paletteAvailable
T.love.graphics.newImage = newImage
T.love.graphics.draw = drawImage
game.data.icons = originalIcons
T.check(fallbackIcons > 0,
  "unsupported Party sprites fall back to official Pokemon icons")
T.check(fallbackIsWhite, "fallback Party icons keep their original colors")

do
  local badgeLoads, badgeAlphas = 0, {}
  local badgePaletteUses = 0
  local palette = PaletteFX.pal
  local draw = T.love.graphics.draw
  local TrainerCard = require("src.ui.TrainerCard")
  local trainerCardNew = TrainerCard.new
  local dataBadges = game.data.constants.badges
  game.data.constants.badges = {
    { id = "BOULDERBADGE", item = "TEST_BADGE" },
    { id = "CASCADEBADGE" },
    { id = "THUNDERBADGE" }, { id = "RAINBOWBADGE" },
    { id = "SOULBADGE" }, { id = "MARSHBADGE" },
    { id = "VOLCANOBADGE" }, { id = "EARTHBADGE" },
  }
  game.save.inventory.TEST_BADGE = true
  local badgeColors = {
    { 255, 255, 255 }, { 248, 184, 112 }, { 152, 80, 136 }, { 0, 0, 0 },
  }
  PaletteFX.pal = function(data, name)
    if name == "MEWMON" then return badgeColors end
    return palette(data, name)
  end
  GbcPalette.available = function() return true end
  GbcPalette.with = function(colors, body)
    if colors == badgeColors then badgePaletteUses = badgePaletteUses + 1 end
    return body()
  end
  TrainerCard.new = function()
    badgeLoads = badgeLoads + 1
    local badges = { img = T.love.graphics.newImage({}), quads = {} }
    for i = 0, 7 do
      badges.quads[i] = T.love.graphics.newQuad(0, i * 32 + 16,
        16, 16, 16, 256)
    end
    return { badges = badges }
  end
  T.love.graphics.draw = function(image, quad, x, y, ...)
    if type(quad) == "table" and quad.w == 16 and quad.h == 16
        and y == 56 then
      assert(image ~= nil, "Trainer badge draw requires Recomp's texture")
      local _, _, _, alpha = T.love.graphics.getColor()
      badgeAlphas[#badgeAlphas + 1] = alpha
    end
    return draw(image, quad, x, y, ...)
  end
  run.loader.events:emit("game.ready", { game = game })
  local changePage = Inspect.get(Inspect.get(ownedHookUpvalue("render.compose", "touchEvent"), "tap"), "changePage")
  for _ = 1, 32 do
    changePage(1)
    trigger.right = 0.8
    run.loader.hooks:call("input.step", function() end, game, 1 / 60)
    trigger.right = 0
    run.loader.hooks:call("input.step", function() end, game, 1 / 60)
    run.loader.hooks:call("render.compose", function() return false end, {}, {
      secondScreen = { detected = function() return displayDetected end,
                       pollTouch = function() return nil end,
                       push = function() return true end },
    })
    if #badgeAlphas >= 8 then break end
  end
  TrainerCard.new, T.love.graphics.draw = trainerCardNew, draw
  PaletteFX.pal = palette
  GbcPalette.with = paletteWith
  GbcPalette.available = paletteAvailable
  game.data.constants.badges = dataBadges
  game.save.inventory.TEST_BADGE = nil
  T.eq(badgeLoads, 1, "Trainer badges reuse Recomp's Trainer Card sprites")
  T.eq(#badgeAlphas, 8, "Trainer draws all eight real badge silhouettes")
  local solid, faded = 0, 0
  for _, alpha in ipairs(badgeAlphas) do
    if alpha == 1 then solid = solid + 1
    elseif alpha == 0.25 then faded = faded + 1 end
  end
  T.eq(solid, 1, "owned badges draw at full strength")
  T.eq(faded, 7, "unearned badges remain visible as faded silhouettes")
  T.eq(badgePaletteUses, 1,
    "owned Gen 1 badges use the native Trainer Card palette")
end

run.loader.modOptions.kanto_gear.screen_swap = true
swapPressed = false
run.loader.hooks:call("input.step", function() end, game, 1 / 60)
swapPressed = true
run.loader.hooks:call("input.step", function() end, game, 1 / 60)
swapPressed = false
T.eq(run.loader.hooks:call("render.output_enabled",
  function() return false end), true,
  "the screen-swap action enables swapped output while connected")
local swappedRenderer = { uiAnchors = { { anchor = "topright" } } }
local preservedAnchors = swappedRenderer.uiAnchors
run.loader.hooks:call("render.compose", function() return false end,
  swappedRenderer, {
    secondScreen = { detected = function() return displayDetected end,
                     pollTouch = function() return nil end,
                     push = function() return true end },
  })
T.eq(swappedRenderer.uiAnchors, preservedAnchors,
  "screen swap preserves the native renderer's UI anchors")
displayDetected = false
local beforeDisconnectTime = T.love.timer.getTime
local disconnectedAt = beforeDisconnectTime() + 0.06
T.love.timer.getTime = function() return disconnectedAt end
T.eq(run.loader.hooks:call("render.output_enabled",
  function() return false end), false,
  "disconnect bypasses swapped output after the shared 50ms detection probe")
T.love.timer.getTime = beforeDisconnectTime
displayDetected = true
run.loader.modOptions.kanto_gear.screen_swap = false
run.loader.events:emit("mod.options_changed",
  { mod = "kanto_gear", key = "screen_swap" })
T.eq(run.loader.hooks:call("render.output_enabled",
  function() return false end), false,
  "disabling screen swap restores the configured display target")

run.release()
T.finish("Kanto Gear compatibility")
