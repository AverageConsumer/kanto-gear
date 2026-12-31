package.path = "./?.lua;./?/init.lua;" .. package.path
local T = require("tests.modkit")
local path = os.getenv("KANTO_GEAR_MOD_PATH") or "mods/kanto_gear"
local run = T.sdk.loadMod(path, { generation = 2, data = T.fixtures.load() })
T.eq(#run.errors, 0, "Notes package boots")
local function hook(id)
  for _, entry in ipairs(run.loader.hooks.chains[id] or {}) do
    if entry.owner == "kanto_gear" then return entry.callback end
  end
end
local up = assert(loadfile(assert(os.getenv("KANTO_GEAR_MOD_PATH")) .. "/tests/support/runtime.lua"))().get
local world = { map = { id = "ROUTE_32" } }
local game = { data = run.data, world = world,
  save = { generation = 2, version = "gold", meta = { playthroughId = "notes-test" },
    player = { name = "GOLD", id = 7, map = "ROUTE_32" }, party = {}, inventory = {}, boxes = {},
    pokedex = { seen = {}, caught = {} } },
  stack = { top = function() return world end, states = { world } } }
run.loader.modOptions.kanto_gear = { theme_v3 = "hgss", display_mode = "separate", display_target = "secondary" }
run.loader.events:emit("game.ready", { game = game })
local compose, pointer = hook("render.compose"), hook("input.pointer")
local display = up(hook("input.step"), "displayRuntime")
local theme = up(display.drawContents, "THEME")
local touch = up(compose, "touchEvent")
display.notes:bind(game, { read = function() return nil, "not_found" end, write = function() return true end })
T.check(display.setPackageInstalled("notes", true), "Notes installs from Silph Store")
T.check(display.openHomeApp("notes"), "Notes opens from Home")
T.check(display.notesShown(), "Notes owns active overworld Gear input")
local notes = display.notes
T.eq(display.optionRow("keyboard_layout").default, "qwerty", "new and existing installs default to QWERTY")
notes:action("new")
local function keyAt(x, y, expected)
  theme.hgss:notes(notes)
  local action, character = notes:hit(x, y)
  T.eq(action, "char", "keyboard cell is tappable")
  T.eq(character, expected, "key label and touch character follow the selected layout")
  local before = notes.draft
  notes:pointer("tap", x, y)
  T.eq(notes.draft, before .. expected, "touch inserts the displayed character")
end
keyAt(130, 100, "y")
keyAt(38, 164, "z")
local function layout(value)
  run.loader.modOptions.kanto_gear.keyboard_layout = value
  run.loader.events:emit("mod.options_changed",
    { mod = "kanto_gear", key = "keyboard_layout", value = value })
  T.eq(notes.ctx.keyboardLayout(), value, "Notes reads the changed host option while editing")
end
local beforeLayout = notes.draft
notes:pointer("down", 130, 100)
layout("qwertz")
theme.hgss:notes(notes)
notes:pointer("up", 130, 100)
T.eq(notes.draft, beforeLayout, "releasing Y after switching to QWERTZ does not type Z")
keyAt(130, 100, "z")
keyAt(38, 164, "y")
notes:action("shift")
keyAt(130, 100, "Z")
notes:action("symbols")
keyAt(130, 100, "6")
keyAt(40, 164, "Ä")
keyAt(67, 164, "Ö")
keyAt(93, 164, "Ü")
layout("qwerty")
keyAt(130, 100, "6")
notes:action("symbols")
keyAt(130, 100, "Y")
notes:action("shift")
notes:action("finish")
notes:action("edit", "text")
keyAt(130, 100, "y")
notes:action("finish")
notes:action("addTask")
keyAt(130, 100, "y")
notes:action("finish")
notes:action("new"); notes:type("Test"); notes:action("finish"); notes:action("view", "draw")
touch("down,101,201", 960, 864)
touch("move,181,241", 960, 864)
touch("up,221,281", 960, 864)
T.eq(notes:note().strokes[1].points[1], 15.25, "secondary scaling keeps subpixel points")
T.eq(#notes:note().strokes[1].points, 6, "secondary route forwards movement and release")

notes:action("pen","eraser")
touch("down,152,152", 960, 864)
touch("move,152,352", 960, 864)
touch("up,152,360", 960, 864)
T.eq(#notes:note().strokes, 0, "sparse secondary motion erases the crossed line")
notes:action("undo")
T.eq(notes:note().pointCount, 3, "undo recovers all secondary points")
notes:action("pen","pen")

-- Freeze unrelated snapshot/clock work and the display transport. The real
-- compose hook must still drain motion every frame between its 50ms polls.
local now, queue, drained = 1, {}, 0
love.timer.getTime = function() return now end
local companion = { detected = function() return true end, setEnabled = function() end,
  pollTouch = function() local event = table.remove(queue, 1); if event then drained = drained + 1 end; return event end }
up(compose, "nextPoll", 10); up(compose, "nextClock", 10)
up(compose, "pumpDisplay", function() return true end)
display.updateStepRefresh = function() end
local canvas = up(compose, "canvas")
local w, h = canvas:getWidth(), canvas:getHeight()
local function event(action, x, y) return string.format("%s,%d,%d", action, x*w/240, y*h/216) end
queue = { event("down", 30, 70) }
compose(function() end, {}, { secondScreen = companion })
now = 1.016; queue = { event("move", 40, 75), event("move", 45, 78) }
compose(function() end, {}, { secondScreen = companion })
T.eq(drained, 3, "motion is drained before the next 50ms snapshot tick")
T.eq(#notes.stroke.points, 6, "both queued points reach the active stroke")
now = 1.032; queue = { event("up", 50, 80) }
compose(function() end, {}, { secondScreen = companion })
T.check(not notes.stroke, "release is handled in the next frame")
notes:takeChanged(); now = 1.040
compose(function() end, {}, { secondScreen = companion })
T.check(not notes:takeChanged(), "idle Notes does not request a redraw")

run.loader.modOptions.kanto_gear.display_mode = "combined"
local primary = up(pointer, "primaryTouch")
up(primary, "primaryBottomRect", { x = 100, y = 200, w = 480, h = 432 })
theme.nativeWindowLayout = { gameOnTop = true, game = { x = 0, y = 0, w = 100, h = 100 } }
local gameEvents = 0
local function nextPointer() gameEvents = gameEvents + 1 end
pointer(nextPointer, game, { phase = "pressed", x = 140.5, y = 300.5 })
pointer(nextPointer, game, { phase = "moved", x = 180.5, y = 340.5 })
T.eq(notes.stroke.points[1], 10.25, "primary mouse/stylus route preserves fractional coordinates")
pointer(nextPointer, game, { phase = "released", x = 50, y = 50 })
T.check(not notes.stroke, "release outside the drawing panel ends the captured stroke")
T.eq(gameEvents, 0, "captured drawing movement does not reach the game")
pointer(nextPointer, game, { phase = "pressed", x = 50, y = 50 })
T.eq(gameEvents, 1, "fresh top-screen input still reaches the game")

-- The theme may recase UI labels, but must preserve user text at the actual
-- font output, including the editor loaded after the v4 theme extension.
local G = up(theme.hgss.notesInk, "G")
local originalPrint, originalPrintf = G.print, G.printf
local printed = {}
G.print = function(value, ...) printed[tostring(value)] = true; return originalPrint(value, ...) end
G.printf = function(value, ...) printed[tostring(value)] = true; return originalPrintf(value, ...) end
local function preserves(value, message)
  printed = {}
  theme.hgss:notes(notes)
  T.check(printed[value], message)
end
notes:action("new"); notes:type("MY NOTE"); notes:action("finish")
preserves("MY NOTE", "note title keeps the user's capitalization")
notes:action("edit", "text"); notes:type("KEEP MY CAPS")
preserves("KEEP MY CAPS", "note editor keeps uppercase user text")
notes:action("finish")
preserves("KEEP MY CAPS", "note body keeps uppercase user text")
notes:action("view", "tasks"); notes:action("addTask"); notes:type("CATCH THEM ALL"); notes:action("finish")
preserves("CATCH THEM ALL", "checklist keeps uppercase user text")
G.print, G.printf = originalPrint, originalPrintf
run.release()
T.finish("Notes touch integration")
