-- What other mods are told about the Gear's screen (runtime/screens.lua) in a
-- native Gen 3 battle and over a field question.
local path = assert(os.getenv("KANTO_GEAR_MOD_PATH"))
local T = require("tests.modkit")
local up = assert(loadfile(path .. "/tests/support/runtime.lua"))().get
_G.KANTO_GEAR_RENDER_CAPTURE = function(run, display, game)
  local compose
  for _, entry in ipairs(run.loader.hooks.chains["render.compose"]) do
    if entry.owner == "kanto_gear" then compose = entry.callback end
  end
  local refresh = up(compose, "refreshBattle")
  local session = up(refresh, "session")
  local screens = up(display.saveHome, "mod").exports.screens
  local Battle = require("src.core.game3.battle")
  local State = require("src.core.game3.battle.state")
  local Ui = require("src.core.game3.battle.ui")
  local Schema = require("src.core.game3.save_schema_firered")
  local Party = require("src.core.game3.party")
  local Pokemon = require("src.core.game3.pokemon")
  local Stack = require("src.ui.game3.stack")
  local Message = require("src.ui.game3.message")
  local Choice = require("src.ui.game3.choice")
  local foes = Schema.newGame({ version = os.getenv("POKEPORT_VERSION"), rngSeed = 4081 })
  Party.giveMon(foes, Pokemon.speciesFromNational(19), 20)
  local options = run.loader.modOptions.kanto_gear
  options.ui_motion, options.display_mode, options.display_target = false, "separate", "secondary"
  session.companion = { detected = function() return true end }
  session.displayReady = true
  local now = 100
  love.timer.getTime = function() return now end
  local function sync() now = now + 1; display.gen3.syncScreens(); refresh() end
  local function parts()
    local list = {}
    local battle = screens.state().battle
    for _, part in ipairs({ "words", "commands", "boxes", "question", "answers", "stats" }) do
      if battle[part] then list[#list + 1] = part end
    end
    return table.concat(list, " ")
  end

  Stack.clear(); Message.reset(); sync()
  T.eq(screens.state().up, true, "the Gear is up")
  T.eq(screens.state().battle, nil, "no battle on the field")
  display.drawContents()
  T.eq(screens.state().answers, false, "nothing to answer on the field")
  Message.showStay("A QUESTION?", { speed = 0 })
  Choice.yesNo(function() end); sync()
  display.drawContents()
  T.eq(screens.state().answers, true, "a field question's answers are on the Gear")
  Stack.clear(); Message.reset(); Choice.active = false; sync()
  display.drawContents()
  T.eq(screens.state().answers, false, "...until it is answered")

  local st = State.new({ playerParty = game.session.party, foeParty = foes.party, wild = true })
  Battle._active, Battle._auto, Battle._phase, Battle._st = true, false, "command", st
  Ui.reset({ headless = true }); Ui.bindState(st, game.session); Ui.openMenu(0)
  for view, expected in pairs({
    standard = "commands question answers stats", info = "",
    gear = "words commands question answers stats",
    full = "words commands boxes question answers stats",
  }) do
    options.battle_view = view; sync()
    T.eq(parts(), expected, view .. " shows its own parts of the battle")
    local owns = display.gen3Presentation.owns
    T.eq(screens.state().battle.words, owns("panel"), view .. " agrees on the game's own box")
    T.eq(screens.state().battle.boxes, owns("hud"), view .. " agrees on the game's HP boxes")
    session.displayReady = false
    T.eq(parts(), "", view .. " has nothing of it without a display")
    session.displayReady = true
  end

  options.battle_view = "gear"
  for _ = 1, 100 do screens.state() end
  local least = math.huge
  for _ = 1, 4 do
    sync(); screens.state()
    collectgarbage(); collectgarbage("stop")
    local before = collectgarbage("count")
    for _ = 1, 100 do screens.state() end
    least = math.min(least, collectgarbage("count") - before)
    collectgarbage("restart")
  end
  T.check(least < 1, "a battle's state makes no garbage (" .. least .. " KB)")
  Battle._active, Battle._st = false, nil
  Ui.reset({ headless = true }); Stack.clear(); Message.reset()
end
dofile(path .. "/tests/gen3_fixture.lua")
