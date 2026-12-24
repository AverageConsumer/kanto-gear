-- Third-party battle extensions in a native Gen 3 battle: live battle types,
-- a provider's cards, matchups, marks and chips reach the Gear's battle view,
-- its action button arms before the Gear's own move submit, and an input hold
-- keeps taps away from the native menu.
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
  local tap = up(up(up(compose, "touchEvent"), "tap"), "tapBattle")
  local function tapAt(x, y) tap(x / 1.5, y / 1.5) end
  local function tapMove(slot)
    tapAt(6 + (slot - 1) % 2 * 116 + 35, 33 + math.floor((slot - 1) / 2) * 85 + 35)
  end
  local function renders(label)
    for _, mode in ipairs({ "gear", "full" }) do
      options.battle_view = mode; sync()
      T.check(pcall(display.drawContents), label .. " renders in " .. mode)
    end
    options.battle_view = "gear"; sync()
  end

  local B = api.exports and api.exports.battleUi
  T.check(B ~= nil and B.api == 1, "the Gear exports battleUi api 1")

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

  -- Recomp 0.4.20's unified snapshot only names the original 18 type IDs.
  -- Simulate a ruleset registering Fairy after Gear has built its type table.
  do
    local Moves = require("src.core.game3.battle.moves")
    local get, mode, oldSecond = Moves.get, Ui._mode, st.player.type2
    local id = fairy or 18
    local oldName = display.gen3.typeNames[id]
    Types.ID.FAIRY, display.gen3.typeNames[id] = id, nil
    Moves.get = function(moveId)
      local row = get(moveId)
      if row.numId == 85 then row.type = id end
      return row
    end
    Ui._mode = "moves"
    local raw = api.battle:snapshot()
    raw.moves[1].type = nil
    raw.moves[2].type = "WATER"
    raw.moves[3].id, raw.moves[3].type = "NO_SUCH_MOVE", nil
    display.gen3:battleSnapshot(raw)
    T.eq(raw.moves[1].type, "FAIRY", "missing type recovered from the native move row")
    T.eq(raw.moves[2].type, "WATER", "an explicit battle type beats the base move")
    T.eq(raw.moves[3].type, nil, "a missing move row leaves the type unset")
    display.gen3.typeNames[id] = nil
    st.player.type2 = id
    sync()
    T.eq(hgss.battleMon().moves[1].type, "FAIRY", "a Fairy move reaches the card without a provider")
    T.eq(hgss.battleMon().types[2], "FAIRY", "the same late type reaches the live badges")
    T.eq(display.gen3:battleContext(session.battle).typeName(id), "FAIRY", "providers see the card's type")
    renders("a Fairy move")
    Moves.get, Ui._mode, st.player.type2 = get, mode, oldSecond
    Types.ID.FAIRY, display.gen3.typeNames[id] = fairy, oldName
    sync()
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

  -- hosting follows the battle view
  -- (a fixture with no Gear display leaves the menu to the game in every view)
  local shown = session.displayReady and true or false
  T.eq(B.hosting(), shown, shown and "GEAR hosts the move menu" or "no Gear display: GEAR does not host")
  options.battle_view = "full"; sync()
  T.eq(B.hosting(), shown, shown and "FULL GEAR hosts the move menu" or "no Gear display: FULL GEAR does not host")
  options.battle_view = "standard"; sync()
  T.check(not B.hosting(), "STANDARD leaves the move menu to the game")
  options.battle_view = "gear"; sync()

  -- a provider's types, mark, chips, cards, categories and matchups
  local armed, pressed = false, 0
  T.check(B.registerBattlerTypesProvider("ext_probe", function(battler, ctx)
    if battler == ctx.raw.player then return { types = { "FIRE" }, mark = { label = "TERA", type = "FIRE" } } end
  end), "a types provider registers")
  T.check(B.registerBattlerChipsProvider("ext_probe", function(battler, ctx)
    if battler == ctx.raw.enemy then return { { text = "DEF 1.5x", up = true } } end
  end), "a chips provider registers")
  T.check(B.registerMoveCardProvider("ext_probe", function(slot)
    if armed and slot == 1 then return { name = "GIGAVOLT HAVOC", type = "ELECTRIC", power = 160, category = "SPECIAL",
      description = "A Z-Move." } end
    if armed and slot == 4 then return { name = "-", disabled = true, disabledLabel = "NO Z-MOVE" } end
  end), "a card provider registers")
  T.check(B.registerEffectivenessProvider("ext_probe", function(slot, target)
    if slot == 2 and target then return 4 end
  end), "an effectiveness provider registers")
  T.check(B.registerMoveCategoryProvider("ext_probe", function(move)
    if move == 33 or move == "TACKLE" then return "PHYSICAL" end
  end), "a category provider registers")
  T.check(B.registerActionButton({ id = "ext_probe", order = 20,
    state = function(ctx)
      assert(ctx.battler == st.player, "the context names the choosing battler")
      return { label = "Z-MOVE", armed = armed, type = "ELECTRIC" }
    end,
    press = function() armed = not armed; pressed = pressed + 1; st.player.__extProbe = armed; return true end,
  }), "an action button registers")

  Ui._mode = "moves"; sync()
  status = hgss.battleStatus("player", session.battle.player)
  T.eq(status.types and status.types[1], "FIRE", "a provider's types replace the live types")
  T.eq(status.mark and status.mark.label, "TERA", "a provider's mark reaches the card")
  local foe = hgss.battleStatus("enemy", session.battle.enemy)
  T.eq(foe.chips and foe.chips[1].text, "DEF 1.5x", "a provider's stat chips reach the foe card")
  local moves = hgss.battleMon().moves
  T.eq(moves[2].effectiveness, 40, "a provider's matchup replaces the base hint")
  T.eq(moves[4].category, "PHYSICAL", "a provider's category reaches the card")
  local baseName = moves[1].name
  T.check(baseName ~= "GIGAVOLT HAVOC", "an unarmed card keeps its move")
  local button = hgss.battleMon().actionButton
  T.check(button and button.label == "Z-MOVE" and not button.armed, "the action button is offered unarmed")
  renders("an unarmed provider")
  local skin = up(display.drawContents, "THEME").hgss
  for _, wild in ipairs({ true, false }) do
    local rect = wild and skin.battleWildActionRect or skin.battleActionRect
    T.eq(rect.x * 2 + rect.w, 92 + (wild and 136 or 148), "action centered in the available strip")
    T.check(skin:battleActionHit(rect.x, rect.y, wild), "first action pixel hits")
    T.check(not skin:battleActionHit(rect.x + rect.w, rect.y, wild), "outside the action stays inactive")
  end
  options.info_level = "vanilla"; sync()
  T.eq(hgss.battleStatus("enemy").chips, nil, "Vanilla hides opponent stat changes")
  T.eq(hgss.battleMon().moves[4].category, nil, "Vanilla hides mod category")
  T.eq(hgss.battleMon().moves[2].effectiveness, nil, "Vanilla hides mod matchups")
  T.check(hgss.battleMon().actionButton, "mechanic controls remain available")
  options.info_level = "enhanced"; sync()

  -- the button arms through a tap; the Gear's own submit then commits it
  tapAt(120, 15)
  T.eq(pressed, 1, "a tap on the action button presses it")
  sync()
  moves = hgss.battleMon().moves
  T.eq(moves[1].name, "GIGAVOLT HAVOC", "an armed card replaces the move's name")
  T.eq(moves[1].power, 160, "an armed card replaces the move's power")
  T.check(moves[4].disabled, "a slot without a gimmick move is disabled while armed")
  T.check(hgss.battleMon().actionButton.armed, "the button shows the armed state")
  renders("an armed provider")
  local attempts, seen, submit = 0, nil, api.battle.submit
  api.battle.submit = function(self, request, ...)
    attempts = attempts + 1
    if type(request) == "table" and request.kind == "move" then seen = st.player.__extProbe end
    return true
  end
  tapMove(4)
  T.eq(attempts, 0, "a disabled gimmick slot cannot be submitted")
  tapMove(1)
  T.eq(attempts, 1, "an armed move is submitted through the Gear")
  T.eq(seen, true, "the arm is still set when the move is submitted")

  -- a move screen draws the move menu while it wants it; taps keep choosing moves
  local H = up(display.drawContents, "THEME") and up(display.drawContents, "THEME").hgss
  local drawn, lastScreen = {}, nil
  local calls = {}
  if H then
    for _, name in ipairs({ "battleMoves", "battleFullMoves" }) do
      local base = H[name]
      H[name] = function(...) calls[name] = (calls[name] or 0) + 1; return base(...) end
    end
  end
  T.check(B.registerMoveScreen and B.registerMoveScreen({ id = "ext_probe",
    active = function() return armed and "z" or nil end,
    draw = function(screen)
      drawn[#drawn + 1] = (screen.full and "full:" or "gear:") .. screen.key
      lastScreen = screen
      screen:drawStatus()
      for slot = 1, 4 do screen:drawCard(slot) end
      screen:drawActionButton()
    end,
  }), "a move screen registers")
  sync()
  T.eq(session.battle.moveScreen and session.battle.moveScreen.key, "z", "the armed move screen reaches the snapshot")
  if shown then
    calls = {}
    renders("a move screen")
    T.eq(table.concat(drawn, ","), "gear:z,full:z", "the move screen draws in GEAR and FULL GEAR")
    T.check(not calls.battleMoves and not calls.battleFullMoves, "the Gear's own move screen stands down")
    T.check(lastScreen and #lastScreen.cards == 4 and lastScreen.actionRect and lastScreen.mon
      and lastScreen.mon.moves[1].name == "GIGAVOLT HAVOC", "the screen carries the cards, button and move view")
  end
  tapMove(1)
  T.eq(attempts, 2, "a move is still chosen through the Gear under a move screen")
  B.unregister("ext_probe")
  T.check(B.registerActionButton({ id = "ext_probe", order = 20,
    state = function() return { label = "Z-MOVE", armed = armed, type = "ELECTRIC" } end,
    press = function() armed = not armed; pressed = pressed + 1; st.player.__extProbe = armed; return true end,
  }), "the action button registers again")
  B.registerMoveCardProvider("ext_probe", function(slot)
    if armed and slot == 1 then return { name = "GIGAVOLT HAVOC", type = "ELECTRIC", power = 160 } end
  end)
  B.registerMoveScreen({ id = "ext_probe", active = function() return armed and "z" or nil end,
    draw = function() error("broken move screen") end })
  sync()
  calls = {}
  renders("a failing move screen")
  if shown then
    T.check(calls.battleMoves, "a failing move screen leaves the Gear's own")
  end
  sync()
  T.check(session.battle.moveScreen == nil, "a failed move screen is not asked again")

  -- an input hold keeps taps away from the move menu
  T.check(B.registerInputHold("ext_probe", function() return true end), "an input hold registers")
  sync()
  T.check(session.battle.inputHold, "the hold reaches the snapshot")
  tapMove(1); tapAt(120, 15)
  T.eq(attempts, 2, "a held move menu ignores move taps")
  T.eq(pressed, 1, "a held move menu ignores the action button")
  renders("an input hold")

  -- a provider that throws is contained and the battle view keeps drawing
  B.unregister("ext_probe")
  B.registerMoveCardProvider("ext_broken", function() error("broken card provider") end)
  B.registerBattlerTypesProvider("ext_broken", function() error("broken types provider") end)
  sync()
  T.eq(hgss.battleMon().moves[1].name, baseName, "a failing provider leaves the move alone")
  renders("a failing provider")
  B.unregister("ext_broken")
  sync()
  T.check(session.battle.actionButtons == nil and not session.battle.inputHold, "unregistering clears the snapshot")

  -- Galar Rising and WoobleDex can contribute to the same battler.
  local picked, giant, scene, toggles = false, false, false, 0
  local basePP = hgss.battleMon().moves[1].pp
  B.registerBattlerTypesProvider("dex", function(b)
    if b == st.player then return { types = { "WATER", "FIRE", "GRASS" } } end
  end)
  B.registerActionButton({ id = "dex", order = 20,
    state = function() if not giant then return { label = "MEGA" } end end,
    press = function() return false end })
  B.registerActionButton({ id = "max_raids", order = 10,
    state = function() if not giant then return { label = "DYNAMAX", armed = picked } end end,
    press = function() picked, toggles = not picked, toggles + 1; return true end })
  B.registerBattlerTypesProvider("max_raids", function(b)
    if giant and b == st.player then return { mark = { label = "DYNAMAX" } } end
  end)
  B.registerMoveCardProvider("max_raids", function(slot)
    if not (picked or giant) then return end
    if slot == 1 then return { name = "G-MAX VOLT CRASH", power = 130, category = "SPECIAL" } end
    if slot == 4 then return { name = "MAX GUARD", type = "NORMAL", power = 0, category = "STATUS" } end
  end)
  B.registerInputHold("max_raids", function() return scene end)
  sync()
  T.eq(hgss.battleMon().actionButton.id, "max_raids", "Dynamax wins even when registered last")
  tapAt(120, 15); sync()
  moves = hgss.battleMon().moves
  T.eq(moves[1].name, "G-MAX VOLT CRASH", "Dynamax previews a G-Max move")
  T.eq(moves[1].pp, basePP, "a G-Max card keeps the original PP")
  T.eq(moves[4].category, "STATUS", "Max Guard overrides the base category")
  T.eq(moves[4].powerText, "--", "Max Guard has no displayed power")
  tapAt(120, 15); sync()
  T.eq(hgss.battleMon().moves[1].name, baseName, "cancel restores the original move")
  tapAt(120, 15)
  scene = true; sync()
  tapAt(120, 15); tapMove(1)
  T.eq(toggles, 3, "the Dynamax scene blocks another toggle")
  T.eq(attempts, 2, "the Dynamax scene blocks submission")
  picked, scene, giant = false, false, true
  sync()
  status = hgss.battleStatus("player", session.battle.player)
  T.eq(table.concat(status.types, ","), "WATER,FIRE,GRASS", "the mark preserves the other provider's types")
  T.eq(status.mark.label, "DYNAMAX", "Dynamax adds a mark")
  T.check(not hgss.battleMon().actionButton and not session.battle.inputHold, "giant state releases the menu")
  renders("a Dynamaxed battler with three types")
  display.gearModules.shown = true; sync()
  T.check(not B.hosting() and not session.battle.extSignature, "a Max Raid module takes over completely")
  display.gearModules.shown = false; sync()
  T.eq(B.hosting(), shown, "hosting resumes when the raid module closes")
  B.unregister("dex"); B.unregister("max_raids")
  sync()
  api.battle.submit = submit
  st.player.__extProbe = nil
  Message.reset(); Battle._active, Battle._st = false, nil; Ui.reset({ headless = true })
end
dofile(path .. "/tests/gen3_fixture.lua")
