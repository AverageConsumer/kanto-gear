-- Run from the host SDK checkout, with argument 1 or 2. No ROM/device needed.
package.path = "./?.lua;./?/init.lua;" .. package.path
local T = require("tests.modkit")
local generation = assert(tonumber(arg[1]), "choose generation 1 or 2")
local run = T.sdk.loadMod(assert(os.getenv("KANTO_GEAR_MOD_PATH")), {
  generation = generation, data = T.fixtures.load(),
})
T.eq(run.mod.state, "loaded", "complete mod loads within LuaJIT's upvalue limit")
local upvalue = assert(loadfile(assert(os.getenv("KANTO_GEAR_MOD_PATH")) .. "/tests/support/runtime.lua"))().get
local function hook(name)
  for _, entry in ipairs(run.loader.hooks.chains[name] or {}) do
    if entry.owner == "kanto_gear" then return entry.callback end
  end
end
local input = hook("input.step")
local display, runtime = upvalue(input, "displayRuntime"), upvalue(input, "hgssRuntime")
local theme = upvalue(display.drawContents, "THEME")
local H = theme.hgss
local drawBattle = upvalue(display.drawContents, "drawBattle")
local refreshBattle = upvalue(hook("render.compose"), "refreshBattle")
local attachBattleArtSprites = upvalue(refreshBattle, "attachBattleArtSprites")
local tap = upvalue(upvalue(hook("render.compose"), "touchEvent"), "tap")
local tapBattle = upvalue(tap, "tapBattle")
local api = upvalue(display.saveHome, "mod")
local world = { map = { id = "PALLET_TOWN", def = {} } }
local raw = { isBattleState = true, screenId = generation == 2 and "Gen2BattleState" or "BattleState",
  menuIndex = 1, moveIndex = 1 }
local stack = { states = { world, raw } }
function stack:top() return self.states[#self.states] end
local party = {}
for slot = 1, 6 do
  party[slot] = { slot = slot, species = "FIXMON_A", name = "PARTNER" .. slot,
    hp = slot == 5 and 0 or 30, maxHp = 50, level = 30, expProgress = 0.4,
    gender = generation == 2 and "male" or nil,
    status = slot == 6 and "SLP" or slot == 1 and "PAR" or nil,
    stats = { hp = 50 }, moves = {} }
end
local game = { data = run.data, world = world, overworld = world, stack = stack,
  input = { pressQueue = {} }, save = { generation = generation,
    player = { name = "RED", id = 7 }, party = party,
    inventory = {}, pokedex = { seen = {}, caught = {} }, boxes = {} } }
run.loader.events:emit("game.ready", { game = game })
local options = { theme_v3 = "hgss", battle_view = "hgss", move_details = true }
run.loader.modOptions.kanto_gear = options
run.loader.events:emit("mod.options_changed", { mod = "kanto_gear", key = "theme_v3" })
local battle = { prompt = "menu", menuIndex = 1, moveIndex = 1, revision = 1,
  party = party, player = party[1], enemy = party[2], kind = "trainer", moves = {} }
for slot = 1, 4 do
  battle.moves[slot] = { id = "FIX_MOVE_A", name = "MOVE " .. slot, pp = 10,
    maxPp = 15, type = "NORMAL", power = 35, accuracy = 95 }
end
local function snapshot()
  upvalue(tapBattle, "battle", battle, true)
end
snapshot()
local keys, intents = {}, {}
api.input.tap = function(_, received, key)
  T.eq(received, game, "touch delegates to the current native game")
  keys[#keys + 1] = key
end
api.battle = api.battle or {}
api.battle.submit = function(_, intent) intents[#intents + 1] = intent; return true end
api.battle.snapshot = function() return battle end
local function hit(x, y) tapBattle(x / 1.5, y / 1.5) end
love.graphics.arc = love.graphics.arc or function() end
love.graphics.polygon = love.graphics.polygon or function() end
love.graphics.transformPoint = love.graphics.transformPoint or function(x, y) return x, y end


local touch = upvalue(hook("render.compose"), "touchEvent")
local now = 1
love.timer.getTime = function() return now end
local function sync() display.syncTouchGuard() end
local function step(fn)
  input(function() if fn then fn() end end, game, 1/60)
end
local function phase(name)
  raw.phase = name == "advance" and "messages" or name == "moves"
    and (generation == 1 and "moveSelect" or "moves") or name
  raw.message = name == "advance" and {} or nil
  battle.prompt = name
end
local function clear()
  for i=#keys,1,-1 do keys[i]=nil end
  for i=#intents,1,-1 do intents[i]=nil end
end
stack.states = { world };sync() -- Gen 1 must have entered its overworld once.
stack.states = { world, raw }
phase("advance");sync()
touch("tap,80,124")
T.eq(#keys,1,"first text tap advances")
touch("tap,80,124")
T.eq(#keys,1,"a queued tap burst cannot submit a second native confirmation")
step(function() phase("menu") end)
clear()
now=1.02
touch("tap,80,124")
T.eq(#keys,0,"text-to-menu transition rejects the trailing tap")
now=1.2;touch("tap,80,124")
now=1.4;touch("tap,80,124")
T.eq(#keys,0,"continued rapid tapping cannot eventually choose a menu action")
now=1.7
touch("down,80,124");touch("up,80,124")
T.eq(#keys,1,"new gesture after a quiet interval is accepted")
T.eq(raw.menuIndex,4,"the intended Run button is selected instead of Fight")
step();clear()
-- The same screen object changes its controls while a finger is held.
now=2;phase("advance");sync();touch("down,80,64")
now=2.05;phase("menu");sync()
now=2.5;touch("up,80,64")
T.eq(#keys,0,"release from an old screen cannot activate the replacement controls")
-- Legacy hosts may send only tap, or down/tap/up for one gesture.
now=3;sync();touch("down,80,64");touch("tap,80,64")
T.eq(#keys,0,"synthetic tap inside an active gesture does not commit early")
touch("up,80,64")
T.eq(#keys,1,"down/tap/up commits exactly once")
step(function() phase("moves") end);clear()
now=3.02;touch("tap,30,65")
T.eq(#intents,0,"Fight-to-move-list transition cannot select a move from double tapping")
now=3.4;touch("tap,30,65")
T.eq(#intents,1,"move selection works after the transition settles")
step();clear()
-- A tap arriving between snapshots must dispatch against fresh battle state.
now=4;phase("menu");sync();now=4.4
local fresh = battle
local stale = {};for k,v in pairs(battle) do stale[k]=v end
stale.prompt="advance"
upvalue(tapBattle,"battle",stale,true)
api.battle.snapshot=function() return fresh end
touch("80,124")
T.eq(raw.menuIndex,4,"legacy coordinate-only input also uses the fresh battle state")
T.eq(#keys,1,"fresh battle action is sent once")
step();clear()
-- Fast text advancement stays responsive across native text boxes.
phase("advance");now=5;sync()
for i=1,4 do
  now=now+0.08;touch("tap,80,64");step()
end
T.eq(#keys,4,"consecutive text taps are not globally throttled")
clear()
phase("menu");now=6;sync()
runtime.animation = { started = 6, duration = 0.42 }
now=6.3;touch("tap,80,124")
T.eq(#keys,0,"buttons stay protected while a longer panel animation is running")
now=6.7;touch("tap,80,124")
T.eq(raw.menuIndex,4,"Run works once the animation and quiet interval finish")
step();clear();runtime.animation=nil
-- Simulate HeartGold's resolved command on the shared touch dispatcher.
-- Leaving the row and returning must still cancel the original tap.
do
  local original=display.dsCommandAt
  local actor={}
  display.dsCommandAt=function(x) return "menu",x<82 and 4 or 3,actor end
  local function press()
    now=now+.05
    touch("down,80,124")
    local down=assert(upvalue(touch,"session").touchDown)
    down.dsCommand,down.dsMove,down.dsUser=display.dsCommandAt(80)
  end
  for _,point in ipairs({"82,124","80,110"}) do
    press()
    touch("move,"..point)
    touch("move,80,124")
    touch("up,80,124")
    T.eq(#keys,0,"return swipe cannot issue a command")
  end
  press()
  touch("up,80,115")
  T.eq(#keys,0,"large drift without a move event cannot issue a command")
  press()
  touch("moved,81,124")
  touch("up,81,124")
  T.eq(#keys,1,"small drift within one command is accepted")
  display.dsCommandAt=original
  step();clear()
end
-- Held text acceleration must be released when buttons replace the text.
stack.states = { world, { isTextBox = true } }
api.battle.snapshot = function() return nil end
upvalue(tapBattle,"battle",nil,true)
local held,released=0,0
api.input.press=function() held=held+1;return "text-token" end
api.input.release=function(_,token)
  T.eq(token,"text-token","only Gear's own text hold is released")
  released=released+1
end
now=7;sync();touch("down,80,64")
T.eq(held,1,"holding text still accelerates its reveal")
stack.states = { world };sync()
T.eq(released,1,"text acceleration stops as soon as the text screen closes")
now=7.5;touch("up,80,64")
T.eq(#keys,0,"releasing the old text gesture cannot click the app beneath it")
-- Field conversations use the dimmed companion as A, independently of battle.
clear(); now=8
for i=1,3 do
  stack.states = { world, { isTextBox=true, waiting=true, done=true } }
  sync(); touch("down,80,90"); touch("up,80,90"); step()
  now=now+0.08
end
T.eq(#keys,3,"completed field dialogue pages accept consecutive bottom-screen taps")
for _,key in ipairs(keys) do T.eq(key,"a","field dialogue forwards A") end
clear(); now=9
stack.states = { world, { isTextBox=true, done=true, choice=function() end } }
sync(); now=10; touch("tap,80,90"); step()
T.eq(#keys,0,"completed field text awaiting a choice does not send blind A")
stack.states = { world }
local session = upvalue(display.syncTouchGuard, "session")
session.page, session.battle, session.toolsKey = "TOOLS", nil, "fish:OLD_ROD|bicycle"
session.tools = {page=1}
sync()
local epoch = display.touchGuard.epoch
session.tools = {page=1}
sync()
T.eq(display.touchGuard.epoch,epoch,"a fresh snapshot of the same tools keeps a held tap")
session.toolsKey = "bicycle"
sync()
T.check(not display.touchGuard:allow(now+1,epoch),"a rod release cannot mount the bike after turning")
epoch = display.touchGuard.epoch
session.tools.page = 2
sync()
T.check(not display.touchGuard:allow(now+1,epoch),"a page change invalidates the previous tool gesture")
-- Explorer controls and the active trip share one gesture owner. Crossing
-- another row and returning must not commit a new travel preference.
do
  local pointer=upvalue(touch,"journeyPointer")
  local state=upvalue(pointer,"screenState")
  upvalue(pointer,"screenState",function() return "active" end,true)
  session.page,session.battle,session.touchDown="LOCAL",nil,nil
  display.explorer.mapFull=true
  display.explorer.renderModel={placeY=29,optionsRight=73}
  local opts={explorer=true,open=true,menu=1,controls={{choices={1,2,3}}}}
  display.walk.options=opts
  local guard={allow=function() return true end}
  local model=display.explorer.renderModel
  model.placeX,model.optionsRight,opts.open=130,215,false
  T.eq(pointer("down",30,36,guard),nil,"old label position releases the sign")
  T.check(pointer("down",150,36,guard),"right label owns the press")
  pointer("cancel",nil,nil,guard)
  model.placeX,model.optionsRight,opts.open=5,73,true
  local chosen=0
  display.chooseJourney=function(t,column,index)
    T.check(t==opts and column==1 and index==2,"select only the intended mode")
    chosen=chosen+1
  end
  for _,trip in ipairs({false,true}) do
    opts.explorer=not trip
    display.walk.trip=trip and opts or nil
    for _,point in ipairs({{50,153},{84,123},{}}) do
      T.check(pointer("down",50,123,guard),"mode row owns the press")
      pointer("move",point[1],point[2],guard)
      pointer("move",50,123,guard)
      pointer("up",50,123,guard)
      T.eq(chosen,trip and 1 or 0,"a swipe cannot change mode")
    end
    pointer("down",50,123,guard)
    pointer("up",52,125,guard)
    T.eq(chosen,trip and 2 or 1,"small drift still selects a mode")
  end
  upvalue(pointer,"screenState",state,true)
end
-- A new press after a DS warp may use the quiet time already spent
-- walking. The same exception must never apply to a modal or an old map.
do
  local resume=upvalue(touch,"resumeFieldPress")
  local state=upvalue(resume,"screenState")
  upvalue(resume,"screenState",function() return "active" end,true)
  local model={mapFull=true,overview={mapId="UPSTAIRS"}}
  display.explorer.renderModel=model
  display.ds={four=true}
  display.sourceGame=game
  session.mapId,session.localMap,session.touchDown="UPSTAIRS",model.overview,nil
  runtime.animation=nil
  local blocked,hit,read,player=false,nil,nil,false
  api.world.isBusy=function() return blocked end
  H.explorerHit=function() return hit end
  display.readTile=function() return read end
  display.beginMapDrag=function(down) down.localMap={onPlayer=player} end
  local arrival={from="GROUND",to="UPSTAIRS",game=game,at=1,untilTime=3.25}
  local function accepted(msg,expected)
    local guard={quiet=.25,readyAt=3.25,epoch=42}
    resume(arrival,guard,130,70,3.05)
    T.eq(guard.readyAt<=3.05,expected,msg)
    T.eq(guard.epoch,42,"previous gesture epochs stay invalid")
  end
  accepted("fresh terrain tap after a walk",true)
  blocked=true;accepted("host still busy",false);blocked=false
  hit="label";accepted("travel controls retain the guard",false);hit=nil
  read={};accepted("a field sign is not terrain",false);read=nil
  player=true;accepted("do not start a player gesture",false);player=false
  arrival.at=3;accepted("ignore a rapid burst",false);arrival.at=1
  arrival.untilTime=3.01;accepted("expired arrival",false);arrival.untilTime=3.25
  session.localMap={mapId="UPSTAIRS"};accepted("stale painted layout",false);session.localMap=model.overview
  session.touchDown={};accepted("held touch",false);session.touchDown=nil
  runtime.animation={};accepted("animation owns input",false);runtime.animation=nil
  display.ds.four,display.ds.generation=false,5
  accepted("fresh terrain tap after a Unova door",true)
  hit="person";accepted("Unova NPC retains the guard",false);hit=nil
  arrival.at=3;accepted("ignore a rapid Unova burst",false);arrival.at=1
  display.ds.generation=nil;accepted("no exception on other hosts",false)
  upvalue(resume,"screenState",state,true)
end
T.eq(#run.errors,0,"guard produces no runtime errors")
T.finish("Touch transition guard Gen "..generation)
