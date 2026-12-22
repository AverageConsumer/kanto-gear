-- Third-party battle extensions (runtime/battle_extensions.lua): the registry,
-- its refusals, fault isolation, button order, snapshot annotation and the
-- hosting() answer other mods use to stand their own controls down.
local factory = assert(loadfile("mod/kanto_gear/runtime/battle_extensions.lua"))()

local warnings = {}
local mod = { log = {
  warn = function(_, fmt, ...) warnings[#warnings + 1] = fmt:format(...) end,
  info = function() end,
} }
local session = { active = true, dirty = false, nextPoll = 99 }
local owned = true
local displayRuntime = {
  gearModules = { shown = false },
  gen3 = {},
  gen3Presentation = { owns = function(kind) return kind == "panel" and owned end },
}
local E = factory(displayRuntime, mod, session)
local api = E.exports
local passed, failed = 0, 0
local function check(ok, label)
  if ok then passed = passed + 1 else failed = failed + 1; print("FAIL " .. label) end
end

check(displayRuntime.battleExtensions == E, "the registry is reachable from the display runtime")
check(api.api == 1, "the exported interface carries an api version")
check(not E.any(), "nothing registered at first")

-- refusals
local ok, why = api.registerMoveCardProvider("Bad Id", function() end)
check(ok == nil and why:match("lowercase"), "an id outside [a-z0-9_] is refused")
ok, why = api.registerMoveCardProvider("woobledex", "not a function")
check(ok == nil and why:match("must be a function"), "a provider must be a function")
check(api.registerMoveCardProvider("woobledex", function() end) == true, "a well-formed provider registers")
ok, why = api.registerMoveCardProvider("woobledex", function() end)
check(ok == nil and why:match("already registered"), "one provider of a kind per mod")
check(api.registerEffectivenessProvider("woobledex", function() end) == true, "the same mod may register other kinds")
ok = api.registerActionButton({ id = "max_raids", state = function() end })
check(ok == nil, "an action button needs press")
ok = api.registerActionButton({ id = "max_raids", order = "first", state = function() end, press = function() end })
check(ok == nil, "an action button's order must be a number")
check(#warnings >= 5, "each refusal is logged")
check(E.any(), "registered providers are reported")
check(api.unregister("woobledex") == true and not E.any(), "unregister removes every kind a mod registered")

-- hosting(): the panel is the Gear's, unless it stands down or is inactive
check(api.hosting() == true, "hosting while the Gear owns the battle panel")
owned = false
check(api.hosting() == false, "not hosting when the panel is the game's")
owned = true
displayRuntime.gearModules.shown = true
check(api.hosting() == false, "not hosting while a store module has the screen")
displayRuntime.gearModules.shown = false
session.active = false
check(api.hosting() == false, "not hosting while the Gear is inactive")
session.active = true
local gen3 = displayRuntime.gen3
displayRuntime.gen3 = nil
check(api.hosting() == false, "Gen 1/2 is not hosted yet")
displayRuntime.gen3 = gen3
displayRuntime.gen3Presentation.owns = function() error("boom") end
check(api.hosting() == false, "a failing ownership test is not hosting")
displayRuntime.gen3Presentation.owns = function(kind) return kind == "panel" and owned end

-- annotate: cards, effectiveness, categories, types, marks, chips and buttons
local armed = false
local cardCalls = 0
api.registerMoveCardProvider("woobledex", function(slot, ctx)
  cardCalls = cardCalls + 1
  assert(ctx.raw and ctx.battler, "the context carries the native battle")
  if armed and slot == 1 then
    return { name = "Z-INFERNO OVERDRIVE LONG NAME PAST THE LIMIT", type = 10, power = 175, accuracy = 0,
      category = "spec", desc = "Z-Power.", ignored = true }
  end
  if armed and slot == 2 then return { name = "-", disabled = true, disabledLabel = "NO Z-MOVE" } end
end)
api.registerEffectivenessProvider("woobledex", function(slot, target)
  if slot == 1 then return target and target.weak and 2 or 1 end
end)
api.registerMoveCategoryProvider("woobledex", function(move)
  if move == "TACKLE" then return "PHYSICAL" end
end)
api.registerBattlerTypesProvider("woobledex", function(battler)
  if battler.tera then return { types = { "FIRE", "FIRE", 18, "WATER", "GRASS" }, mark = { label = "TERA", type = "FIRE" } } end
end)
api.registerBattlerChipsProvider("woobledex", function(battler)
  if battler.boosted then return { { text = "ATK 2x", up = true }, { text = "SPE 0.5x" }, "junk" } end
end)
api.registerActionButton({ id = "woobledex", order = 20,
  state = function() return { label = armed and "Z-MOVE" or "Z-MOVE", armed = armed } end,
  press = function() armed = not armed; return true end })
api.registerActionButton({ id = "max_raids", order = 10,
  state = function() return nil end, press = function() return true end })
api.registerActionButton({ id = "broken", order = 5,
  state = function() error("state blew up") end, press = function() return true end })

local function snapshot()
  return {
    prompt = "moves",
    player = { nativeBattler = { tera = true, boosted = true }, battleTypes = { "NORMAL" } },
    enemy = { nativeBattler = {}, battleTypes = { "WATER" } },
    moves = { { slot = 1, id = "EMBER", effectiveness = 10 }, { slot = 2, id = "TACKLE" } },
  }
end
local ctx = { raw = {}, battler = {}, target = { weak = true },
  typeName = function(id) return ({ [10] = "FIRE", [18] = "FAIRY" })[id] end }

local first = snapshot()
E.annotate(first, ctx)
check(first.player.extTypes and table.concat(first.player.extTypes, ",") == "FIRE,FAIRY,WATER",
  "types are named, de-duplicated and capped at three")
check(first.player.extMark and first.player.extMark.label == "TERA" and first.player.extMark.type == "FIRE",
  "a battler's mark is kept")
check(first.player.extChips and #first.player.extChips == 2 and first.player.extChips[1].up == true
  and first.player.extChips[2].up == false, "chips are copied; malformed ones are dropped")
check(first.enemy.extTypes == nil, "no answer leaves the live types")
check(first.moves[1].extCard == nil, "no card while nothing is armed")
check(first.moves[1].effectiveness == 20, "effectiveness factors become the Gear's tenths")
check(first.moves[2].extCategory == "PHYSICAL", "a move category is normalized")
check(first.actionButtons and #first.actionButtons == 1 and first.actionButtons[1].id == "woobledex",
  "buttons that offer nothing, or fail, are left out")
check(warnings[#warnings]:match("broken") ~= nil, "a failing provider is logged")

check(E.press("woobledex", ctx) == true and armed, "a press arms through the provider")
check(session.nextPoll == 0 and session.dirty, "a press asks for a fresh snapshot")
local second = snapshot()
E.annotate(second, ctx)
local card = second.moves[1].extCard
check(card and #card.name == 24 and card.type == "FIRE" and card.power == 175
  and card.category == "SPECIAL" and card.description == "Z-Power." and card.ignored == nil,
  "a card is reduced to the fields the Gear draws")
check(second.moves[2].disabled == true and second.moves[2].disabledReason == "NO Z-MOVE",
  "a disabled card disables the move's slot")
check(second.extSignature ~= first.extSignature, "arming changes the snapshot signature")
check(second.actionButtons[1].armed == true, "the button reports its armed state")

-- the broken provider stays off until the next bind, then gets another chance
local before = #warnings
E.annotate(snapshot(), ctx)
check(#warnings == before, "a faulted provider is not asked again")
E.reset()
E.annotate(snapshot(), ctx)
check(#warnings == before + 1, "a new game gives a faulted provider another chance")

-- outside the move menu: no cards, buttons or matchups; types still answer
local root = snapshot()
root.prompt = "menu"
E.annotate(root, ctx)
check(root.moves[1].extCard == nil and root.actionButtons == nil and root.moves[1].effectiveness == 10,
  "move providers are only asked in the move menu")
check(root.player.extTypes ~= nil, "battler providers answer on every prompt")

-- one mod's types and another's mark are both kept
api.registerBattlerTypesProvider("max_raids", function(battler)
  if battler.tera or battler.giant then return { mark = { label = "DYNAMAX" } } end
end)
local merged = snapshot()
merged.enemy.nativeBattler.giant = true
E.annotate(merged, ctx)
check(merged.player.extMark.label == "TERA" and #merged.player.extTypes == 3,
  "the first provider's mark and types stand")
check(merged.enemy.extMark and merged.enemy.extMark.label == "DYNAMAX" and merged.enemy.extTypes == nil,
  "a later provider adds a mark where the first gave nothing")

-- an input hold
api.registerInputHold("max_raids", function() return true end)
local held = snapshot()
E.annotate(held, ctx)
check(held.inputHold == true, "an input hold is copied onto the snapshot")

-- a press on a button nobody registered, and a press that errors
check(E.press("nobody", ctx) == false, "an unknown button does nothing")
api.registerActionButton({ id = "explodes", state = function() return { label = "X" } end,
  press = function() error("press blew up") end })
check(E.press("explodes", ctx) == false, "a failing press is contained")
check(E.press("explodes", ctx) == false, "and stays off")

print(("%d/%d checks passed  (battle extensions)"):format(passed, passed + failed))
if failed > 0 then print("FAILURES") os.exit(1) end
