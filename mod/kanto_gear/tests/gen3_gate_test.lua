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
  R.wants=function(k) return k=="player.warped" or k=="map.entered" or k=="script.started" or k=="screen.pushed"
    or k=="battle.started" or k=="battle.ended" end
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
  local function updateField()
    rt.drainDeferred()
    require("src.ui.game3.fade").tick(1/60)
    require("src.core.game3.task").update(1/60)
    F.update(1/60)
    a.Hud.update(game,1/60)
    a.syncScreens()
  end
  local function drive(regional)
    local w=display.walk
    for i=1,900 do
      now=now+1/60
      if regional then display.stepJourney(game) else display.stepWalk(game) end
      game.input:step()
      updateField()
      if not w.node and not w.paused and not w.trip then break end
    end
    T.check(not w.node and not w.paused and not w.trip,"gate route terminates")
  end
  local function travel(regional,id,x,y,tx,ty,gate)
    seen={}
    place(id,x,y)
    local l=maps[id].midLayout
    local o={mapId=id,width=l.trueWidth or l.width,height=l.trueHeight or l.height,drawTerrain=true}
    display.connections.refresh(o)
    local model={mapFull=true,overview=o,precise=true,
      walkLayout={left=0,top=0,tileSize=8,innerX=0,innerY=0,innerW=1024,innerH=1024}}
    if regional then
      local opts=display.journeyDefaults()
      opts.mode=display.explorerControls().mode
      display.beginJourney({id=id,name=id,point={kind="cell",x=tx,y=ty}},false,opts)
    else
      display.walkTo(model,4+tx*8,4+ty*8)
    end
    drive(regional)
    T.eq(table.concat(seen,","),gate..","..id,"enter the gate once and exit onto the original route")
    T.check(session.mapId==id and p.cellX==tx and p.cellY==ty,"reach the tapped tile")
  end
  local id="FR_ROUTE_11"
  if a.hoenn then
    id=assert(({ruby="RU",sapphire="SA",emerald="EM"})[os.getenv("POKEPORT_VERSION")]).."_ROUTE110"
    display.gen3Field.Bag.add(a.session.bag,"MACH_BIKE",1)
    display.explorerControls().mode="bike"
  end
  for _,regional in ipairs({false,true}) do
    if a.hoenn then
      -- The cycling road script controls the avatar briefly inside the gate.
      travel(regional,id,18,17,15,17,id.."_SEASIDE_CYCLING_ROAD_NORTH_ENTRANCE")
    else
      travel(regional,id,55,10,68,10,id.."_EAST_ENTRANCE_1F")
    end
  end
  -- The regional graph must resolve the same two doors even before a
  -- destination is close enough for a local terrain search.
  local Journey=dofile(path.."/features/journey.lua")
  local atlas=display.travelAtlas()
  local checked=0
  for _,edge in ipairs(atlas.exits[id]) do
    if edge.warp and edge.to==seen[1] then
      local via=Journey.passage(atlas,edge,{})
      local back=via and maps[id].warps[via.edge.warp.destWarp]
      T.check(back and back.destMap==edge.to and back.x~=edge.warp.x,"return through the opposite GBA door")
      checked=checked+1
    end
  end
  T.eq(checked,2,"both sides of the gate are in the regional graph")
  if not a.hoenn then
    seen={}
    place(id,55,10)
    display.beginJourney({id="FR_ROUTE_12",name="Route 12"})
    drive(true)
    T.eq(table.concat(seen,","),"FR_ROUTE_11_EAST_ENTRANCE_1F,FR_ROUTE_11,FR_ROUTE_12",
      "traverse the gate before crossing into the next route")
    T.eq(session.mapId,"FR_ROUTE_12","arrive on Route 12")
  end
end
dofile(path.."/tests/gen3_fixture.lua")
