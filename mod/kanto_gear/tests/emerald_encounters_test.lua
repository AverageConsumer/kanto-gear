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
  R.wants=function(k) return k=="map.entered" or k=="script.started" or k=="screen.pushed"
    or k=="battle.started" or k=="battle.ended" end
  R.emit=function(k,d)
    if R.wants(k) then run.loader.events:emit(k,d) end
  end
  rt._game,rt._session,rt.active,rt.session=game,game.session,true,game.session
  F.running,F._game,F._session=true,game,game.session
  local inputHook
  for _,entry in ipairs(run.loader.hooks.chains["input.step"]) do
    if entry.owner=="kanto_gear" then inputHook=entry.callback end
  end
  local function place(id,x,y)
    session.mapId,world.map.id,game.session.map,game.currentMap=id,id,id,id
    C.bindMap(game,id,maps[id])
    O.loadMap(game,id,maps[id])
    p.cellX,p.cellY,p.moving,p.facing=x,y,false,"right"
    p.px,p.py,p.turnArmed,p.turnTimer,p.currentElevation=x*16,y*16,true,0,C.elevationAt(x,y)
    Map.current,Map._announced=id,id
    Map.loadNeighborsDepth1(game,maps[id])
  end
  local function updateField()
    rt.drainDeferred()
    require("src.ui.game3.fade").tick(1/60)
    require("src.core.game3.task").update(1/60)
    F.update(1/60)
    a.Hud.update(game,1/60)
    a.syncScreens()
  end
  -- Exercise the native Emerald item and battle implementations in isolation.
  do
    place("EM_MAUVILLE_CITY",15,9)
    Map._def=maps.EM_MAUVILLE_CITY
    for i=1,20 do updateField() end
    local mod=up(display.journeyDefaults,"mod")
    local B=a.Battle
    local function snapshot()
      session.battle=a:battleSnapshot(mod.battle:snapshot())
    end
    local function activate()
      local d=display.journeyDefaults()
      d.encounters="both"
      display.beginJourney({name="Route",id="EM_ROUTE112"},false,d)
    end
    activate()
    local items,bag=display.gen3Field.Bag,a.session.bag
    local sem=require("src.core.game3.field_semantics")
    local function remaining() return sem.getVar(a.session,"repelSteps") or 0 end
    for _,id in ipairs({"REPEL","SUPER_REPEL","MAX_REPEL"}) do items.set(bag,id,1) end
    display.walkField.repel(world,{x=16,y=9})
    T.check(remaining()==0 and items.get(bag,"REPEL")==1,"do not spend items crossing a city")
    place("EM_ROUTE124",0,0)
    local step={x=0,y=0}
    for _,pair in ipairs({{"REPEL",100},{"SUPER_REPEL",200},{"MAX_REPEL",250}}) do
      sem.setVar(a.session,"repelSteps",0)
      display.walkField.repel(world,step)
      display.walkField.repel(world,step)
      T.check(remaining()==pair[2] and items.get(bag,pair[1])==0,"consume exactly one "..pair[1])
    end
    sem.setVar(a.session,"repelSteps",0)
    display.walkField.repel(world,step)
    T.eq(remaining(),0,"empty bag never grants free steps")
    display.endJourney()
    place("EM_ROUTE111",21,114)
    Map._def=maps.EM_ROUTE111
    local bridge=require("src.core.game3.battle_bridge")
    for _,expected in ipairs({"run","player_teleported"}) do
      activate()
      T.check(bridge.startWild(rt._mod,game,{species=129,level=5},{fade=false}),"native wild encounter")
      local st=B.getState()
      local mon=st.player.mon
      local oldMoves,oldPp,oldSpeed=mon.moves,mon.pp,mon.speed
      mon.moves,mon.pp,mon.speed={100},{20},expected=="run" and 100 or 1
      st.enemy.mon.speed,st.enemy.mon.isShiny=50,false
      local ordinary=up(display.stepEncounter,"ordinary")
      local screen=a:battleState()
      local policy=display.walk.trip
      T.check(ordinary(st,screen,policy),"ordinary wild battle may flee")
      for _,flag in ipairs({"legendary","roamer","wildScripted","safari","firstBattle","tutorial","double"}) do
        local before=st[flag]
        st[flag]=true
        T.check(not ordinary(st,screen,policy),"leave "..flag.." to the player")
        st[flag]=before
      end
      st.enemy.mon.isShiny=true
      T.check(not ordinary(st,screen,policy),"shiny Pokemon are always protected")
      st.enemy.mon.isShiny=false
      local hunts=display.shinyHunt.data
      display.shinyHunt.data=display.ShinyHunt.normalize(nil)
      display.ShinyHunt.setTarget(display.shinyHunt.data,129,"Magikarp",100)
      T.check(not ordinary(st,screen,policy),"active hunt species stays manual")
      display.shinyHunt.data=hunts
      for i=1,1800 do
        now=now+1/60
        if i%3==1 then snapshot();display.drawContents() end
        inputHook(function() end,game,1/60)
        game.input:step()
        require("src.ui.game3.fade").tick(1/60)
        require("src.core.game3.task").update(1/60)
        B.update(1/60,game)
        a.Message.tick()
        a.Hud.update(game,1/60)
        rt.drainDeferred()
        a.syncScreens()
        if not B.isActive() then break end
      end
      T.check(not B.isActive() and st.result==expected,"finish through battle commands: "..expected)
      T.check(display.walk.trip and display.walk.trip.target.id=="EM_ROUTE112","successful escape keeps the trip")
      if B.isActive() then bridge.finishPending("run") end
      mon.moves,mon.pp,mon.speed=oldMoves,oldPp,oldSpeed
      display.endJourney()
      session.battle=nil
    end
  end
end
dofile(path.."/tests/gen3_fixture.lua")
