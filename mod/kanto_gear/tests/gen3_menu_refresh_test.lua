-- Drive the real compose/dirty path. Disabling the clock refresh makes missing
-- menu invalidations visible instead of hiding them behind its five-second tick.
local path = assert(os.getenv("KANTO_GEAR_MOD_PATH"))
local T = require("tests.modkit")
local up = assert(loadfile(assert(os.getenv("KANTO_GEAR_MOD_PATH")) .. "/tests/support/runtime.lua"))().get
_G.KANTO_GEAR_RENDER_CAPTURE = function(run, display, game)
  local compose
  for _, entry in ipairs(run.loader.hooks.chains["render.compose"]) do
    if entry.owner == "kanto_gear" then compose = entry.callback end
  end
  local Stack = require("src.ui.game3.stack")
  local Bag = require("src.ui.game3.bag_menu")
  local Screens = require("src.ui.game3.screens")
  local Items = require("src.core.game3.bag")
  local now, draws = 100, 0
  love.timer.getTime = function() return now end
  run.loader.modOptions.kanto_gear.display_mode = "separate"
  run.loader.modOptions.kanto_gear.display_target = "secondary"
  run.loader.modOptions.kanto_gear.ui_motion = false
  run.loader.events:emit("mod.options_changed", { mod="kanto_gear", key="ui_motion" })
  up(compose, "nextClock", math.huge)
  local draw = display.drawContents
  display.drawContents = function(...) draws = draws + 1; return draw(...) end
  local canvas = up(up(compose, "pumpDisplay"), "canvas")
  canvas.requestImageData, canvas.pollImageData = nil, nil
  canvas.newImageData = function() return {} end
  local context = { secondScreen = { detected=function() return true end,
    pollTouch=function() end, push=function() return true end } }
  local function tick()
    now = now + 0.06
    compose(function() end, {}, context)
  end
  local function changed(label, action)
    local count = draws
    action(); tick()
    T.check(draws > count, label .. " redraws within one 50ms poll")
    count = draws
    tick(); tick()
    T.eq(draws, count, label .. " stays cached when unchanged")
  end
  local function input(key)
    return { wasPressed=function(_, k) return k==key end, isDown=function() return false end }
  end
  Stack.clear(); require("src.ui.game3.message").reset()
  Items.add(game.session.bag, 13, 10)
  Bag.show(game.session.bag, { session=game.session, pocket="ITEMS" }); Bag.settle()
  tick(); tick(); tick()
  changed("pocket switch at the same cursor", function()
    Screens.handleInput("bag", Bag, input("right"), game.session); Bag.settle()
  end)
  Bag.close(); Stack.clear()
  Bag.show(game.session.bag, { session=game.session, pocket="ITEMS" }); Bag.settle(); tick()
  changed("item actions", function()
    Screens.handleInput("bag", Bag, input("a"), game.session)
  end)
  local menu = assert(display.startMenu())
  for i, row in ipairs(menu.items) do if row.label=="TOSS" then display.StartMenu.select(menu,i) end end
  Screens.handleInput("bag", Bag, input("a"), game.session); tick()
  changed("toss quantity", function()
    Screens.handleInput("bag", Bag, input("up"), game.session)
  end)
  Bag.showMessage("First notice."); tick()
  changed("replacement notice", function() Bag.showMessage("Second notice.") end)
  Bag.close(); Stack.clear(); tick()
  local Naming = require("src.ui.game3.naming")
  Naming.open({ title="NAME", session=game.session }); tick()
  changed("name typed with native A", function() Naming.handleInput(input("a")) end)
  Naming.dismiss(); Stack.clear()
  local mon = game.session.party[1]
  local oldPokerus = mon.pokerus
  T.check(display.openHomeApp("party"), "open Gear party for live Pokérus refresh")
  tick(); tick()
  changed("party Pokérus infection", function() mon.pokerus = 0x34 end)
  changed("party Pokérus recovery", function() mon.pokerus = 0x30 end)
  T.check(display.openPartySummary(1), "open Gear summary for live Pokérus refresh")
  tick(); tick()
  changed("summary Pokérus change", function() mon.pokerus = 0 end)
  local theme = up(draw, "THEME")
  local tap = up(up(compose, "touchEvent"), "tap")
  tap(12/theme.hgssScale, 15/theme.hgssScale)
  tap(12/theme.hgssScale, 15/theme.hgssScale)
  display.home.help, display.home.helpSeen = false, true
  tick(); tick()
  changed("Home Pokérus infection", function() mon.pokerus = 0x34 end)
  T.eq(display.home.widgetCache.model.lead.pokerus, "active", "Home refreshes its cached partner model")
  changed("Home Pokérus recovery", function() mon.pokerus = 0x30 end)
  T.eq(display.home.widgetCache.model.lead.pokerus, "cured", "Home discards its cache when Pokérus clears")
  local Party = require("src.ui.game3.party_menu")
  Party.show(game.session.party, { session=game.session })
  for _=1,40 do Party.update(1/60) end
  tick(); tick()
  changed("native party Pokérus change", function() mon.pokerus = 0x34 end)
  mon.pokerus = oldPokerus
  Party.close(); Stack.clear()
  display.drawContents = draw
  -- Returning to the title drops the save while the second display still polls.
  game.phase, game.session, game.save = "boot", nil, nil
  for _, page in ipairs({ "HOME", "PARTY", "BAG" }) do
    up(compose, "page", page)
    local ok, err = pcall(tick)
    T.check(ok, page .. " polls before a save exists: " .. tostring(err))
    T.eq(display.gen3.save, nil, "title polling does not invent a save")
  end
end
dofile(path .. "/tests/gen3_fixture.lua")
