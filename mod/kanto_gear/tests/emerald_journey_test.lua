-- Standalone SDK field fixture. No window, live save or device input.
local T=require("tests.modkit")
local path=assert(os.getenv("KANTO_GEAR_MOD_PATH"))
local up=dofile(path.."/tests/support/runtime.lua").get
_G.KANTO_GEAR_RENDER_CAPTURE=function(run,display,game,maps)
  local session=up(display.walkTo,"session")
  local a,F=display.gen3,display.gen3.Field
  local world=session.game.world
  local p,C,O,Map=world.player,display.gen3Field.Collision,display.gen3Field.Objects,display.gen3Field.Map
  local now=100
  T.love.timer.getTime=function() return now end
  game.input=setmetatable({}, {__index=require("src.core.Input")})
  game.input:init()
  game.input.pollPads=function() end
  local opts=run.loader.modOptions.kanto_gear
  opts.info_level="spoiler"
  session.active,session.displayReady,session.page,session.battle=true,true,"LOCAL",nil
  session.game.stack.states={world}
  display.explorer.mapFull=true
  local R=require("src.mods.Runtime")
  local rt=require("src.core.game3.runtime")
  local seen={}
  R.wants=function(k) return k=="map.entered" or k=="script.started" or k=="screen.pushed" end
  R.emit=function(k,d)
    if k=="map.entered" then seen[#seen+1]=d.mapId end
    if R.wants(k) then run.loader.events:emit(k,d) end
  end
  rt._game,rt._session,rt.active,rt.session=game,game.session,true,game.session
  F.running,F._game,F._session=true,game,game.session
  local function place(id,x,y)
    session.mapId,world.map.id,game.session.map,game.currentMap=id,id,id,id
    C.bindMap(game,id,maps[id])
    O.loadMap(game,id,maps[id])
    p.cellX,p.cellY,p.moving,p.facing=x,y,false,"right"
    p.px,p.py,p.turnArmed,p.turnTimer,p.currentElevation=x*16,y*16,true,0,C.elevationAt(x,y)
    Map.current,Map._announced=id,id
    Map.loadNeighborsDepth1(game,maps[id])
  end
  local function walk(limit)
    for i=1,limit do
      now=now+1/60
      display.stepJourney(game)
      if not display.walk.trip then return display.walk.message end
      game.input:step()
      F.update(1/60)
      a.Hud.update(game,1/60)
      a.syncScreens()
    end
  end
  local function start()
    local dest=display.journeyDestination({id=maps.EM_FORTREE_CITY.regionMapSectionId,name="Fortree"})
    T.check(dest and dest.gym and dest.id=="EM_FORTREE_CITY","resolve gym from region section")
    display.beginJourney(dest,true)
  end

  place("EM_FORTREE_CITY",1,9)
  start()
  T.eq(walk(100),"DEVON SCOPE / ROUTE 120","a proven obstacle gives a specific hint")
  place("EM_ROUTE118",0,9)
  start()
  T.eq(walk(180),"NEED SURF","avoid a speculative detour across Hoenn")

  place("EM_MAUVILLE_CITY",35,9)
  start()
  session.battle={}
  for i=1,8 do display.stepJourney(game) end
  T.check(display.walk.trip and not display.walk.trip.node and not game.input:isDown("right"),
    "battle owns all input while the target survives")
  session.battle=nil
  run.loader.events:emit("battle.ended",{result="win"})
  for i=1,5 do display.stepJourney(game);game.input:step() end
  T.check(display.walk.trip and game.input:isDown("right"),"travel replans after a win")
  run.loader.events:emit("battle.ended",{result="lose"})
  T.check(not display.walk.trip,"losing cancels travel")

  game.input:step()
  start()
  local stack=session.game.stack.states
  local text={isTextBox=true,done=true}
  stack[2]=text
  display.stepJourney(game);game.input:step()
  T.check(not game.input:wasPressed("a"),"default dialogue remains manual")
  opts.travel_text="fast"
  text.choice=true
  display.stepJourney(game);game.input:step()
  T.check(not game.input:wasPressed("a"),"never confirm a generic dialogue choice")
  stack[2]=nil
  display.endJourney()
  -- A late-game party with the bridge open, previous trainers defeated
  -- and random wild encounters stubbed. Keep native Surf, dialogue, scripts and movement.
  a.session.party[1].moves={"SURF"}
  require("src.core.game3.encounters").onStep=function() end
  local store=a:flagStore()
  a.Flags.setFlag(store,nil,a.FieldMoves.badgeFlag("SURF"),true)
  for i=1,1300 do a.Flags.setFlag(store,nil,a.Flags.trainerFlagId(i),true) end
  a.Flags.setFlag(store,nil,890,true) -- Team Aqua has left Route 119.
  a.Flags.setVar(store,nil,16498,1) -- Rival battle already completed.
  display.gen3Field.Bag.add(a.session.bag,"DEVON_SCOPE",1)
  opts.travel_text="fast"
  start()
  T.eq(walk(12500),"ARRIVED","native route including a bridge, Surf and the Scope")
  T.eq(table.concat(seen,","),"EM_ROUTE118,EM_ROUTE119,EM_FORTREE_CITY","no detour or unintended warp")
  T.check(p.cellX==22 and p.cellY==12 and not p.moving,"stop outside the gym")
end
dofile(path.."/tests/gen3_fixture.lua")
