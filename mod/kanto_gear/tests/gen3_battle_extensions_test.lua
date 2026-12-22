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
  local hgss = up(refresh, "hgssRuntime")
  local Battle = require("src.core.game3.battle")
  local State = require("src.core.game3.battle.state")
  local Ui = require("src.core.game3.battle.ui")
  local Types = require("src.core.game3.battle.types")
  local Schema = require("src.core.game3.save_schema_firered")
  local Party = require("src.core.game3.party")
  local Stack = require("src.ui.game3.stack")
  local Message = require("src.ui.game3.message")
  local Pokemon = require("src.core.game3.pokemon")
  local foes = Schema.newGame({ version = os.getenv("POKEPORT_VERSION"), rngSeed = 4081 })
  for _, dex in ipairs({ 130, 19 }) do Party.giveMon(foes, Pokemon.speciesFromNational(dex), 20) end
  local mon = game.session.party[1]
  mon.moves, mon.pp = { 85, 53, 89, 33 }, { 15, 15, 10, 35 }
  local api = up(display.saveHome, "mod")
  local options = run.loader.modOptions.kanto_gear
  options.info_level, options.ui_motion, options.battle_view = "enhanced", false, "gear"
  Stack.clear(); Message.reset()
  local st = State.new({ playerParty = game.session.party, foeParty = foes.party, wild = true })
  Battle._active, Battle._auto, Battle._phase, Battle._st = true, false, "command", st
  Ui.reset({ headless = true }); Ui.bindState(st, game.session); Ui.openMenu(0)
  local function sync() display.gen3.syncScreens(); refresh() end
  -- live types come from the native battler, not the species
  sync()
  local status = hgss.battleStatus("player", session.battle.player)
  T.check(type(status.types) == "table" and #status.types >= 1, "the player card carries live types")
  local fairy = Types.ID and Types.ID.FAIRY
  local water = assert(Types.ID and Types.ID.WATER)
  st.player.type1, st.player.type2 = water, nil
  sync()
  status = hgss.battleStatus("player", session.battle.player)
  T.eq(table.concat(status.types, ","), "WATER", "a changed native type (Soak) reaches the card")
  T.eq(hgss.battleMon().types[1], "WATER", "the move view's own types follow the live battler")
  if fairy then
    st.player.type2 = fairy; sync()
    T.eq(table.concat(hgss.battleStatus("player", session.battle.player).types, ","), "WATER,FAIRY",
      "a ruleset's extra type is named")
  end

  local move = hgss.moveView({ id = "TACKLE", pp = 5, maxPp = 20 })
  T.eq(move.pp, 5, "move cards retain the numeric PP for the warning")
  T.eq(move.maxPp, 20, "the warning uses the adjusted maximum")
  T.eq(hgss.moveView({ id = "TACKLE", pp = 0, maxPp = 20 }).pp, 0, "zero PP stays zero")
  options.info_level = "vanilla"
  sync()
  T.eq(hgss.battleStatus("enemy").types, nil, "Vanilla hides opponent typing")
  options.info_level = "enhanced"
  sync()
  T.check(hgss.battleStatus("enemy").types, "Guide allows opponent typing")
  Message.reset(); Battle._active, Battle._st = false, nil; Ui.reset({ headless = true })
end
dofile(path .. "/tests/gen3_fixture.lua")
