-- What other mods are told about the Gear's screen (runtime/screens.lua): the
-- look of every theme, where the Gear is, and which battle parts it shows.
local T = require("tests.modkit")
local path = assert(os.getenv("KANTO_GEAR_MOD_PATH"))
local gen = tonumber(os.getenv("KANTO_GEAR_TEST_GEN")) or 2
local up = assert(loadfile(path .. "/tests/support/runtime.lua"))().get
local PARTS = { "words", "commands", "boxes", "question", "answers", "stats" }
local function parts(battle)
  local list = {}
  for _, part in ipairs(PARTS) do
    T.eq(type(battle[part]), "boolean", part .. " is a plain yes or no")
    if battle[part] then list[#list + 1] = part end
  end
  return table.concat(list, " ")
end

-- ------- in a running Gear

local run = T.sdk.loadMod(path, { generation = gen, data = T.fixtures.load() })
T.eq(run.mod.state, "loaded", "the Gear loads")
local function hook(name)
  for _, entry in ipairs(run.loader.hooks.chains[name] or {}) do
    if entry.owner == "kanto_gear" then return entry.callback end
  end
  error("missing hook " .. name)
end
local compose = hook("render.compose")
local display, refresh = up(hook("input.step"), "displayRuntime"), up(compose, "refreshBattle")
local api = up(display.saveHome, "mod")
local screens = api.exports.screens
T.eq(screens.api, 1, "the exported interface carries an api version")
T.eq(screens.state().up, false, "nothing is up before a game")
T.eq(screens.state().battle, nil, "...and there is no battle")

local raw = { isBattleState = true, screenId = gen == 2 and "Gen2BattleState" or "BattleState",
  menuIndex = 1, moveIndex = 1 }
local mon = { species = "FIXMON_A", name = "PARTNER", level = 10, hp = 20,
  maxHp = 30, stats = { hp = 30 }, moves = {} }
local world = { map = { id = "FIX_ROUTE", def = {} } }
local stack = { states = { world }, top = function(self) return self.states[#self.states] end }
local game = { data = run.data, world = world, overworld = world, stack = stack,
  input = { pressQueue = {} }, save = { generation = gen,
    player = { name = "RED", id = 7 }, party = { mon }, inventory = {}, boxes = {},
    pokedex = { seen = {}, caught = {} } } }
run.loader.events:emit("game.ready", { game = game })
run.loader.modOptions.kanto_gear = run.loader.modOptions.kanto_gear or {}
local options = run.loader.modOptions.kanto_gear
options.ui_motion, options.display_mode = false, "separate"
local function change(key, value)
  options[key] = value
  run.loader.events:emit("mod.options_changed", { mod = "kanto_gear", key = key, value = value })
end

-- the look
local look = screens.look()
local PaletteFX = up(up(hook("render.compose"), "refreshTheme"), "PaletteFX")
  or require("src.render.PaletteFX")
for _, row in ipairs({
  { "hgss", "hgss", false, 0xc3e6cf, 0xf8f8f0, 0x2f8c76, 0x383c44, 0xf09838 },
  { "hgss_dark", "hgss_dark", true, 0x1f2b47, 0x2d3748, 0x2c7f8f, 0xeef1f6, 0xe08a30 },
  { "cgear", "cgear", false, 0xe2e9ee, 0xfbfcfd, 0x1ea5d8, 0x24303a, 0x1ea5d8 },
  { "cgear_dark", "cgear_dark", true, 0x1b232c, 0x212a33, 0x4cc8f0, 0xf4f8fb, 0x4cc8f0 },
  { "modern_light", "modern_light", false, 0xf8f9fc, 0xdee2eb, 0x34358f, 0x0c0f16, 0xe31b23 },
  { "modern_dark", "modern_dark", true, 0x0c0f16, 0x1f2532, 0x34358f, 0xf5f7fb, 0xe31b23 },
  { "kanto", "kanto", false, 0x9bbc0f, 0x8bac0f, 0x306230, 0x0f380f, 0x306230 },
}) do
  local before = look.revision
  change("theme_v3", row[1])
  T.eq(screens.look(), look, row[1] .. " fills in the same table")
  T.eq(look.theme, row[2], row[1] .. " is named")
  T.eq(look.dark, row[3], row[1] .. " is light or dark")
  T.eq(look.background, row[4], row[1] .. " background")
  T.eq(look.paper, row[5], row[1] .. " paper")
  T.eq(look.accent, row[6], row[1] .. " accent")
  T.eq(look.ink, row[7], row[1] .. " ink")
  T.eq(look.selected, row[8], row[1] .. " selection")
  T.check(row[1] == "hgss" or look.revision > before, row[1] .. " counts the change")
  before = look.revision
  screens.look()
  T.eq(look.revision, before, row[1] .. " stays at its count while nothing changes")
end
local compat = up(up(compose, "refreshTheme"), "compat")
local autoDark = compat.autoThemeDark
for _, skin in ipairs({ "hgss", "cgear" }) do
  for _, night in ipairs({ false, true }) do
    compat.autoThemeDark = function() return night end
    change("theme_v3", skin .. "_auto")
    screens.look()
    T.eq(look.theme, night and skin .. "_dark" or skin, skin .. "'s AUTO is worked out")
    T.eq(look.dark, night, skin .. "'s AUTO is light by day and dark by night")
  end
end
compat.autoThemeDark = autoDark
local mode = PaletteFX.mode
for name, theme in pairs({ og = "og", og_inv = "og_inv", classic = "kanto", gbc = "sgb", ogred = "version" }) do
  PaletteFX.mode = name
  change("theme_v3", "match")
  screens.look()
  T.eq(look.theme, theme, "MATCH names the palette of " .. name)
  T.eq(look.dark, name == "og_inv", "MATCH " .. name .. " is light or dark")
end
PaletteFX.mode = mode
change("theme_v3", "hgss")

-- the state
local state = screens.state()
local session = display.session
session.companion = { detected = function() return true end }
session.displayReady = false
T.eq(screens.state().up, false, "a display that has shown nothing yet is not up")
session.displayReady = true
T.eq(screens.state(), state, "the same table is filled in")
T.eq(state.up, true, "a connected display is up")
T.eq(state.kind, "display", "...of its own")
T.eq(state.page, session.page, "the Gear's page is named")
T.eq(state.battle, nil, "no battle on the field")
T.eq(state.answers, false, "nothing to answer")

local choice = { onChoose = function() end, index = 1, labels = { "YES", "NO" } }
stack.states = { world, choice }
display.drawContents()
T.eq(screens.state().answers, true, "a question's answers are on the Gear")
session.displayReady = false
T.eq(screens.state().answers, false, "...but not while it shows nothing")
session.displayReady = true
stack.states = { world }
display.drawContents()
T.eq(screens.state().answers, false, "answered: nothing is asked")

local snapshot = { prompt = "menu", kind = "wild", revision = 1, party = { mon },
  player = mon, enemy = mon, moves = { { id = "FIX_MOVE_A", pp = 10, maxPp = 10 } } }
api.battle = api.battle or {}
api.battle.snapshot = function() return snapshot end
stack.states = { world, raw }
local VIEWS = {
  standard = "commands question answers stats", info = "",
  gear = "words commands question answers stats",
  full = "words commands boxes question answers stats",
}
for view, expected in pairs(VIEWS) do
  options.battle_view = view
  refresh()
  T.eq(parts(screens.state().battle), expected, view .. " shows its own parts of the battle")
  local function visible(name) return hook(name)(function() return true end, raw) end
  T.eq(state.battle.words, not visible("battle.bottom_ui_visible"), view .. " agrees on the game's own box")
  T.eq(state.battle.boxes, not visible("battle.status_hud_visible"), view .. " agrees on the game's HP boxes")
  stack.states = { world, raw, choice }
  display.drawContents()
  T.eq(screens.state().answers, view ~= "info", view .. " and a battle's question")
  stack.states = { world, raw }
  display.drawContents()
  session.displayReady = false
  T.eq(parts(screens.state().battle), "", view .. " has nothing of it without a display")
  session.displayReady = true
end
options.battle_view = "full"
raw.kind = "link"; refresh()
T.eq(screens.state().battle and screens.state().battle.words or false, false, "a link battle stays with the game")
raw.kind = nil; refresh()

-- a store module's own screen: asked from inside its shown() as well
local rows, showing, inner = {}, false, nil
for i = 1, 24 do rows[i] = string.rep("a", 24) end
T.eq(api.exports.modules.register({
  id = "screens_probe", label = "PROBE", category = "TESTING", description = { "A TEST MODULE." },
  icon = { pal = { a = "e04838" }, rows = rows }, open = function() return true end,
  shown = function() inner = screens.state(); return showing end,
}), true, "a module registers")
T.eq(screens.state().up, true, "a module that shows nothing changes nothing")
T.eq(inner, state, "a module's shown() may ask too")
showing = true
T.eq(screens.state().up, false, "the Gear is not up behind a module's screen")
T.eq(parts(state.battle), "", "...and has nothing of the battle")
showing = false

-- the window and the phone
options.display_mode = "combined"
T.eq(screens.state().kind, "window", "beside the game in its window")
options.display_mode = "fullscreen"
display.swapped = false
T.eq(screens.state().up, false, "the full screen view is the game's until it is swapped")
options.display_mode = "phone"
T.eq(screens.state().kind, "phone", "on a phone")
T.eq(state.up, false, "...that is not paired")
options.display_mode = "separate"

-- no garbage, and no error out of it
for _, call in ipairs({ screens.state, screens.look }) do
  for _ = 1, 200 do call() end
  local least = math.huge
  for _ = 1, 4 do
    collectgarbage(); collectgarbage("stop")
    local before = collectgarbage("count")
    for _ = 1, 200 do call() end
    least = math.min(least, collectgarbage("count") - before)
    collectgarbage("restart")
  end
  T.check(least < 1, "two hundred calls make no garbage (" .. least .. " KB)")
end
local active = display.gearModules
display.gearModules = { anyShown = function() error("broken") end }
T.eq(screens.state().up, false, "an error inside is a no")
T.eq(parts(state.battle), "", "...for every part")
display.gearModules = active
T.eq(screens.state().up, true, "and it recovers")

-- ------- the DS games, over stand-ins

local native = { mode = "choose" }
local ds = { four = true, splitAvailable = true, battleNative = function() return native end }
local theme = { style = "hgss", resolvedTheme = "hgss", displayMode = function() return "separate" end }
local view = "full"
local dsSession = { active = true, displayReady = true, page = "HOME", battle = {} }
local runtime = { ds = ds }
local S = assert(loadfile(path .. "/runtime/screens.lua"))()(theme,
  function() return native end,
  function(enabled, active, available, ready, battle, snap)
    return enabled and active and available and ready and battle ~= nil and snap ~= nil or false
  end,
  function() return view end, function() return view == "gear" or view == "full" end,
  runtime, function() return view == "full" end, function() return true end,
  function() return false end, { options = {} }, {}, dsSession)
T.eq(parts(S.state().battle), "words commands boxes answers stats",
  "HeartGold's question keeps its words on the upper screen")
view = "standard"
T.eq(parts(S.state().battle), "commands answers stats", "HeartGold's Companion")
ds.four, ds.generation, view = false, 5, "gear"
T.eq(parts(S.state().battle), "words commands question answers stats", "Black's question has its words")
native.mode, native.offered = "ask", true
T.eq(S.state().battle.question, false, "...but not in the party picker of an offered switch")
native.mode, native.offered, theme.style = "choose", nil, "classic"
T.eq(S.state().battle.question, false, "...nor in the plain themes")
ds.splitAvailable = false
T.eq(parts(S.state().battle), "", "a battle the Gear has no part in")
runtime.answersDrawn = true
T.eq(S.state().answers, true, "the page drawn last has the answers")

run.release()
T.finish("Screens Gen " .. gen)
