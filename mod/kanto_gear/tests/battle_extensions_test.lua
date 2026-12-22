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

-- OmniUI: its battle drawing pauses while the Gear hosts, and resumes after
local omniCalls = {}
local omni = { exports = { setBattleChromePaused = function(paused) omniCalls[#omniCalls + 1] = paused end } }
mod.find = function(id) return id == "omni_ui" and omni or nil end
owned = false
E.syncOmni()
check(#omniCalls == 0, "OmniUI is not told anything while the game owns the panel")
owned = true
E.syncOmni()
check(omniCalls[1] == true, "OmniUI's battle view pauses when the Gear starts hosting")
E.syncOmni(); E.syncOmni()
check(#omniCalls == 1, "OmniUI is told once, not every update")
owned = false
E.syncOmni()
check(omniCalls[2] == false and #omniCalls == 2, "OmniUI's battle view resumes when hosting ends")
E.syncOmni()
check(#omniCalls == 2, "and is not resumed again")
mod.find = function() return nil end
owned = true
E.syncOmni()
mod.find = function(id) return id == "omni_ui" and omni or nil end
owned = false
E.syncOmni()
check(#omniCalls == 2, "the Gear resumes only a pause it set (OmniUI arrived mid-battle)")
local omniWarnings = #warnings
omni.exports.setBattleChromePaused = function() error("omni down") end
owned = true
E.syncOmni()
check(#warnings == omniWarnings + 1 and E.omniPaused == false, "a failing OmniUI pause is logged and not counted")
omni.exports.setBattleChromePaused = function(paused) omniCalls[#omniCalls + 1] = paused end
owned = false
E.syncOmni()
check(#omniCalls == 2, "and nothing is resumed that was never paused")
mod.find = nil
owned = true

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

-- a move screen: asked with the move providers, drawn in place of the Gear's, protected
ok = api.registerMoveScreen({ id = "screen_probe", active = function() end })
check(ok == nil, "a move screen needs draw")
ok = api.registerMoveScreen("screen_probe")
check(ok == nil, "a move screen spec must be a table")
local wants, drew = nil, 0
local screenSpec = { id = "screen_probe",
  active = function(c) assert(c == ctx, "the move screen is asked with the context"); return wants end,
  draw = function(screen) drew = drew + 1; screen.seen = screen.key end }
check(api.registerMoveScreen(screenSpec) == true, "a move screen registers")
check(api.registerMoveScreen(screenSpec) == nil, "one move screen per mod")
local quiet = snapshot()
E.annotate(quiet, ctx)
check(quiet.moveScreen == nil, "no move screen while it wants none")
local quietSig = quiet.extSignature
wants = "mega"
local armedSnap = snapshot()
E.annotate(armedSnap, ctx)
check(armedSnap.moveScreen and armedSnap.moveScreen.id == "screen_probe" and armedSnap.moveScreen.key == "mega",
  "the move screen that wants the menu is named on the snapshot")
check(armedSnap.extSignature ~= quietSig, "arming a move screen changes the signature (a repaint)")
wants = true
local onSnap = snapshot()
E.annotate(onSnap, ctx)
check(onSnap.moveScreen and onSnap.moveScreen.key == "on", "true is the key \"on\"")
local menuSnap = snapshot()
menuSnap.prompt = "menu"
E.annotate(menuSnap, ctx)
check(menuSnap.moveScreen == nil, "a move screen is only asked in the move menu")

-- drawing: a stand-in graphics stack and skin
local depth = 1
local G = {
  getStackDepth = function() return depth end,
  push = function() depth = depth + 1 end,
  pop = function() depth = depth - 1 end,
}
local H = { pressActive = false, textShadow = true, shadowSuspended = false }
local screen = {}
check(E.drawMoveScreen(nil, screen, G, H) == nil, "no move screen named: the Gear draws its own")
check(E.drawMoveScreen({ id = "nobody", key = "x" }, screen, G, H) == nil, "an unknown move screen is not drawn")
check(E.drawMoveScreen(onSnap.moveScreen, screen, G, H) == true and drew == 1 and screen.seen == "on",
  "the named move screen draws with its key")
check(depth == 1, "the graphics stack is put back")
H.motionEnabled, H.frozenTime = false, 12
local originalDraw = E.screens[1].draw
local observedTime
E.screens[1].draw = function() observedTime = H.frozenTime end
E.drawMoveScreen(onSnap.moveScreen, screen, G, H)
check(observedTime == 0 and H.frozenTime == 12, "disabled motion freezes only the extension clock")
E.screens[1].draw = originalDraw
local leaky = 0
E.screens[1].draw = function()
  G.push(); G.push(); H.pressActive, H.textShadow, H.shadowSuspended = true, false, true
  leaky = leaky + 1
  error("screen blew up")
end
before = #warnings
check(E.drawMoveScreen(onSnap.moveScreen, screen, G, H) == false, "a failing move screen reports it")
check(depth == 1, "a failing move screen's pushes are popped")
check(H.pressActive == false and H.textShadow == true and H.shadowSuspended == false,
  "the skin's per-draw flags are put back")
check(#warnings == before + 1, "a failing move screen is logged once")
check(E.drawMoveScreen(onSnap.moveScreen, screen, G, H) == nil and leaky == 1, "and is not drawn again")
local after = snapshot()
E.annotate(after, ctx)
check(after.moveScreen == nil, "nor asked again until the next game")
E.reset()
local again = snapshot()
E.annotate(again, ctx)
check(again.moveScreen ~= nil, "a new game gives it another chance")
check(api.unregister("screen_probe") == true and #E.screens == 0, "unregister removes a move screen")

-- Long Japanese strings must remain readable and valid after clipping.
local language = factory({}, mod, session)
local label, accuracy = string.rep("技", 25), 90
language.exports.registerMoveCardProvider("japanese", function()
  return { name = label, accuracy = accuracy, power = math.huge }
end)
local ja = snapshot()
language.annotate(ja, ctx)
check(ja.moves[1].extCard.name == string.rep("技", 24), "trim by character, never by byte")
check(ja.moves[1].extCard.power == nil, "infinite power is ignored")
accuracy = 95
local newer = snapshot()
language.annotate(newer, ctx)
check(newer.extSignature ~= ja.extSignature, "a change to accuracy alone requests a redraw")
label = "x\227\129"
local broken = snapshot()
language.annotate(broken, ctx)
check(broken.moves[1].extCard.name == nil, "incomplete UTF-8 never reaches the font")
local function offer(id, order)
  language.exports.registerActionButton({ id = id, order = order,
    state = function() return { label = id } end, press = function() end })
end
offer("late", 20); offer("early", 10); offer("another", 10)
local ordered = snapshot()
language.annotate(ordered, ctx)
check(ordered.actionButtons[1].id == "another" and ordered.actionButtons[2].id == "early"
  and ordered.actionButtons[3].id == "late", "button choices sort by priority then ID")

print(("%d/%d checks passed  (battle extensions)"):format(passed, passed + failed))
if failed > 0 then print("FAILURES") os.exit(1) end
