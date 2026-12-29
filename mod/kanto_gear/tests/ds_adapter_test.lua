local DS = assert(loadfile("mod/kanto_gear/adapters/ds/init.lua"))()
for _, name in ipairs({ "battle", "stamps", "gear", "calendar" }) do
  assert(loadfile("mod/kanto_gear/adapters/ds/" .. name .. ".lua"))()(DS)
end
local function word(label) return label end
local Home = assert(loadfile("mod/kanto_gear/core/home_layout.lua"))()

local function adapter(four, native, count)
  local log = {}
  local game = { player = {} }
  if native then native.count = count end
  local self = setmetatable({ game = game, generation = four and 4 or 5, four = four, art = {}, readings = {},
    translate = word, syncScreens = function() end, data = { items = {}, moves = {} },
    save = { inventory = {}, party = { { moves = { { id = "CUT" } } } } },
    mod = { input = { tap = function(_, owner, key)
      assert(owner == game)
      log[#log + 1] = "press:" .. key .. ":" .. tostring(native.cursor)
    end }, battle = {
      snapshot = function() return { revision = 7 } end,
      submit = function(_, intent) log[#log + 1] = "submit:" .. intent.kind; return true end,
    } } }, DS)
  self.battleNative = function() return native end
  self.battle = function() return native and { revision = 7 } or nil end
  return self, log
end

local black, log = adapter(false, { mode = "commands", cursor = 1 }, 4)
assert(black:battlePrompt() == "menu")
assert(black:submitBattle({ kind = "menu", choice = "fight", revision = 7 }) and log[1] == "submit:menu")

black, log = adapter(false, { mode = "moves", cursor = 1 }, 2)
assert(black:battlePrompt() == "moves")
assert(adapter(false, { mode = "moves", picks = {} }):battlePrompt() == nil)
assert(adapter(false, { mode = "bag" }):battlePrompt() == nil)

local gold = adapter(true, { phase = "choose", menu = "field" })
assert(gold:battlePrompt() == "menu")
assert(adapter(true, { phase = "choose", menu = "command" }):battlePrompt() == "menu")
assert(adapter(true, { phase = "choose", menu = "moves" }):battlePrompt() == "moves")
assert(adapter(true, { phase = "choose", menu = "moves", panel = {} }):battlePrompt() == nil)
assert(adapter(true, { phase = "script", menu = "field" }):battlePrompt() == nil)
gold, log = adapter(true, { phase = "choose", menu = "field" })
assert(gold:submitBattle({ kind = "menu", choice = "fight", revision = 7 }) and log[1] == "submit:menu")

assert(gold:toolUnlocked({ move = "CUT" }) and not gold:toolUnlocked({ move = "FLY" }))
assert(not gold:toolUnlocked({ item = "BICYCLE" }))
gold.save.inventory.BICYCLE = 1
assert(gold:toolUnlocked({ item = "BICYCLE" }))

gold.data = { pokemon = {}, moves = {
  WRING_OUT = { type = "NORMAL", power = 0, accuracy = 100 }, COIL = { type = "POISON", power = 0 },
  EMBER = { type = "FIRE", power = 40, accuracy = 100 } } }
local shown = gold:prepareBattle({ moves = { { id = "WRING_OUT", power = 1, accuracy = 100 },
  { id = "COIL", power = 0, accuracy = 0 }, { id = "EMBER" } } }).moves
assert(shown[1].power == 0 and shown[1].accuracy == 100, "a varying power is not shown as 1")
assert(shown[2].accuracy == nil, "a move that cannot miss has no accuracy")
assert(shown[3].power == 40 and shown[3].type == "FIRE")

local catalog = { packages = { map = { installed = true }, bag = { installed = true } },
  surfaces = { map_app = { package = "map" }, bag_app = { package = "bag" } } }
local layout = { tiles = { { id = "map_app", page = 1, column = 1, row = 1 },
  { id = "bag_app", page = 1, column = 4, row = 1 } } }
assert(#Home.tiles(layout, catalog, 1) == 2)
catalog.surfaces.map_app.unsupported = true
assert(#Home.tiles(layout, catalog, 1) == 1 and #layout.tiles == 2,
  "an unsupported app leaves the screen but keeps its saved slot")
catalog.surfaces.map_app.unsupported = nil
assert(#Home.tiles(layout, catalog, 1) == 2)

love = { timer = { getTime = function() return 0 end } }
local reason, used
local facade = { four = true, generation = 4, game = {}, art = {}, visited = {}, readings = {}, translate = word, save = { player = { name = "GOLD", id = 7 },
  inventory = {}, bagOrder = {}, party = {} }, data = { pokemon = { PIDGEY = { types = { "NORMAL" } } },
  constants = { badges = { { id = "ZEPHYRBADGE" } } } }, mod = { world = {
    isBusy = function() return reason ~= nil, reason end,
    describe = function(_, kind, id) return { id = id, name = kind .. " " .. id, description = "TEXT" } end,
    bag = function() return { { id = "MEDICINE", items = { { id = "POTION", count = 3, usable = true } } },
      { id = "BALLS", items = { { id = "POKE_BALL", count = 5, usable = false } } } } end,
    useItem = function(_, id, opts) used = id .. ":" .. tostring(opts and opts.slot); return true end,
    mapOverview = function() return { mapId = "ROUTE_30", width = 6, height = 5, x0 = 2, y0 = 1,
      rows = { "      ", "  ....", "  ....", "  ....", "  ...." }, markers = {
        { kind = "trainer", x = 4, y = 2, defeated = true, id = "ROUTE_30_obj_3", name = "Youngster Joey", facing = "left", sprite = 12 }, { kind = "trainer", x = 5, y = 3, defeated = false } } } end,
  } } }
setmetatable(facade, DS)
facade.mons = {}
for _, case in ipairs({ { nil, false }, { "moving", false }, { "dialog", true }, { "menu", true } }) do
  reason = case[1]
  assert(facade:busy() == case[2], tostring(case[1]))
end
local mon = facade:mon({ species = 16 }, { species = "PIDGEY", level = 9, hp = 5, maxHp = 9, gender = "female", nature = "LONELY",
  ability = "KEEN_EYE", form = 0, friendship = 70, ivs = { hp = 1, attack = 2, defense = 3, speed = 4, specialAttack = 5, specialDefense = 6 },
  experience = { now = 750, level = 729, next = 1000, progress = 0.25 } })
assert(mon.experience == 750 and mon.expLow == 729 and mon.expHigh == 1000 and mon.expProgress == 0.25)
assert(mon.gender == "F" and mon.nature == "nature LONELY" and mon.ability == "ability KEEN_EYE" and mon.abilityDescription == "TEXT")
assert(mon.ivs.spa == 5 and mon.ivs.spe == 4 and mon.evs == nil)
local egg = facade:mon({ species = 16 }, { species = "PIDGEY", level = 1, isEgg = true })
assert(egg.nature == nil and egg.expHigh == nil and egg.isEgg)

facade:refreshBag({ badgeSet = { ["0"] = true } })
assert(facade.save.inventory.POTION == 3 and facade.save.bagOrder[2] == "POKE_BALL" and facade.save.inventory.ZEPHYRBADGE == 1)
assert(facade:useItem("POTION") and used == "POTION:nil")
assert(facade:useItem("POTION", 2) and used == "POTION:2")
assert(not facade:useItem("POKE_BALL") and used == "POTION:2", "an item without a field use never reaches the game")

love = love or { timer = { getTime = function() return 0 end } }
facade.world = facade.world or { map = { id = "ROUTE_30" } }
facade:overview()
local trainers = facade:areaRows({ "ROUTE_30" })[1]
assert(#trainers == 2 and trainers[1].done and not trainers[2].done and trainers[1].id ~= trainers[2].id)
assert(trainers[1].x == 2 and trainers[1].y == 1)
assert(trainers[1].id == "ROUTE_30_obj_3" and trainers[1].label == "Youngster Joey" and trainers[1].sprite == 12
  and trainers[1].facing == "left" and trainers[2].label == "TRAINER")

facade.world = { map = { id = "ROUTE_30" } }
facade.region = function() return "johto" end
facade.townMap = function() return { image = {}, width = 360, height = 136, x = 100, y = 50, places = {
  { mapId = "ROUTE_30", name = "Route 30", x = 100, y = 50, width = 8, height = 96, fly = false },
  { mapId = "VIOLET_CITY", name = "Violet City", x = 60, y = 50, fly = true, visited = true },
  { mapId = "AZALEA_TOWN", name = "Azalea Town", x = 60, y = 100, fly = false, visited = false },
  { mapId = "PEWTER_CITY", name = "Pewter City", x = 300, y = 50, fly = true, visited = true } } } end
local model = facade:regionModel("Route 30")
assert(model.width == 208 and #model.flyPoints == 2 and model.playerX == 100)
assert(model.pick(63, 52).flyable and not model.pick(60, 98).flyable and model.pick(60, 98).flyPoint)
assert(not model.pick(100, 50).flyPoint and model.pick(150, 120) == nil and model.pick(100, 94).id == "ROUTE_30")
facade.region = function() return "kanto" end
model = facade:regionModel("Route 30")
assert(model.width == 192 and model.playerX == -68 and model.pick(132, 50).id == "PEWTER_CITY")

local walks = assert(loadfile("mod/kanto_gear/adapters/ds/walk.lua"))()({}, {}, {}, {}, {})
local field = { "....#", ".  ..", "...+.", "~~..." }
for index, row in ipairs(field) do field[index] = row:gsub("#", " ") end
local first, count, last = walks.plan(field, 5, 4, 0, 0, 3, 1, {}, {})
assert(count == 4 and last.x == 3 and last.y == 1 and first.next.dir == "right", "straight along the wall, then down")
assert(not walks.plan(field, 5, 4, 0, 0, 4, 0, {}, {}), "no route into a wall")
assert(not walks.plan(field, 5, 4, 0, 2, 0, 3, {}, {}), "no route from land into water")
first, count = walks.plan(field, 5, 4, 0, 2, 4, 2, {}, {})
assert(count > 4, "a door on the way is walked around")
first, count = walks.plan(field, 5, 4, 0, 2, 3, 2, {}, {})
assert(count == 3 and first.next.dir == "right", "a door is a goal")
assert(not walks.plan({ "..." }, 3, 1, 0, 0, 2, 0, { [1] = true }, {}), "someone stands in the way")
assert(not walks.plan({ "..." }, 3, 1, 0, 0, 2, 0, {}, { ["0right"] = true }), "a blocked step is remembered")

local shifted = setmetatable({ readings = {}, mod = { world = { mapOverview = function()
  return { mapId = "ZONE_214", width = 4, height = 3, originX = -2, originY = -1, x0 = -1, y0 = 0,
    rows = { "    ", " .+ ", " .. " }, markers = { { kind = "warp", x = 0, y = 0 } } }
end } } }, DS):overview()
assert(shifted.width == 3 and shifted.height == 2 and shifted.rows[1] == ".+ " and shifted.markers[1].x == 1
  and shifted.markers[1].y == 0, "a map that starts below zero lines up with its markers")

local Daycare = assert(loadfile("mod/kanto_gear/features/daycare.lua"))()
assert(Daycare.compatibility(4, 70).chance == 70 and Daycare.compatibility(5, 70).chance == 4)
print("Kanto Gear DS adapter: OK")

local days = { "SUNDAY", "MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY" }
local clock = { weekday = 2, hour = 12, minute = 0, period = "DAY", season = "WINTER" }
local events = {
  { id = "TUSCANY", kind = "sibling", mapId = "A", place = "A", days = { 2 }, item = "POTION", state = "open" },
  { id = "MONICA", kind = "sibling", mapId = "A", place = "A", days = { 1 }, item = "POTION", state = "done" },
  { id = "EARLY", kind = "shop", mapId = "A", place = "A", days = { 2 }, hours = { from = 4, to = 10 }, state = "later" },
  { id = "EVENING", kind = "scene", mapId = "A", place = "A", days = { 2 }, hours = { from = 20, to = 4 }, state = "later" },
  { id = "CONE", kind = "shop", mapId = "A", place = "A", days = { 2 }, seasons = { "SUMMER" }, state = "later" },
  { id = "SECRET", kind = "battle", mapId = "A", place = "A", days = { 2 }, state = "locked" },
}
local week = setmetatable({ translate = word, save = {}, data = { items = { POTION = { name = "Potion" } }, pokemon = {} },
  mod = { world = { clock = function() return clock end, weeklyEvents = function() return events end } } }, { __index = DS })
local calendar = week:calendar({ schedule = true, gifts = true }, function() return false end, days)
assert(#calendar.now == 1 and calendar.now[1].key == "TUSCANY" and calendar.now[1].facts[2][2] == "Potion")
local states = {}
for _, row in ipairs(calendar.today) do states[row.key] = row.state end
assert(#calendar.today == 3 and states.EARLY == "missed" and states.EVENING == "later" and #calendar.days[1] == 0)
assert(#week:calendar({}, function() return false end, days).today == 0)
