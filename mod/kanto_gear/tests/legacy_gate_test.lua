-- Loaded Gen 1/2 terrain and native warp rules, with the fade and steps
-- supplied by the fixture. No live save, device input or rendered window.
local T=require("tests.modkit")
local path=assert(os.getenv("KANTO_GEAR_MOD_PATH"))
local up=dofile(path.."/tests/support/runtime.lua").get
local gen=tonumber(os.getenv("KANTO_GEAR_TEST_GEN"))
local base=os.getenv("KANTO_GEAR_NATIVE_GEN"..gen)
local start=gen==1 and "ROUTE_8" or "ROUTE_35"
if not base then
  print("Legacy gate fixture requires a local map cache")
  return
end
local function hook(run,name)
  for _,entry in ipairs(run.loader.hooks.chains[name] or {}) do
    if entry.owner=="kanto_gear" then return entry.callback end
  end
end
local run=T.sdk.loadMod(path,{generation=gen,data=T.fixtures.fresh()})
local p={facing="down"}
local world={isOverworld=true,map={id=start,def={}},player=p}
local game={data=run.data,world=world,overworld=world,generation=gen,
  save={generation=gen,player={name="GOLD",id=7,map=start},party={},inventory={},boxes={},pokedex={seen={},caught={}}},
  stack={states={world},top=function(self) return self.states[#self.states] end}}
run.loader.modOptions.kanto_gear={theme_v3="hgss",ui_motion=false,display_mode="combined",info_level="spoiler"}
run.loader.events:emit("game.ready",{game=game})
local display=up(hook(run,"input.step"),"displayRuntime")
local mod=up(display.localMapPosition,"mod")
mod.world=require(gen==1 and "src.world.WorldAPI" or "src.world.gen2.WorldAPI").new(game,"kanto_gear")
local session=up(display.walkTo,"session")
game.input=setmetatable({},{__index=require("src.core.Input")})
game.input:init()
game.input.pollPads=function()end
session.active,session.displayReady,session.page=true,true,"LOCAL"
display.explorer.mapFull=true
world.entities={p}
function world:acceptsMenuInput() return true end
function world:npcAt() end
local maps=dofile(base.."/maps.lua")
local tiles=dofile(base.."/tilesets.lua")
local World,Map,P,Warp
if gen==1 then
  game.data.maps,game.data.tilesets,game.data.field=maps,tiles,dofile(base.."/field.lua")
  World,Map,Warp=require("src.world.OverworldController"),require("src.world.Map"),require("src.world.Warp")
  require("src.world.Collision").load(game.data)
  function world:npcAtCell() end
else
  game.data.gen2Maps,game.data.gen2Tilesets=maps,tiles
  World,Map,P=require("src.world.gen2.World"),require("src.world.gen2.Map"),require("src.world.gen2.Permissions")
end
local walk=display.walk
function world:connectionMap(id)
  return Map.new(maps[id],tiles[maps[id].tileset])
end
local function place(id,x,y)
  world.map=world:connectionMap(id)
  p.cellX,p.cellY,p.moving=x,y,false
  world.neighbors=World.computeNeighbors(maps,id,1)
  for _,row in ipairs(world.neighbors) do
    if gen==1 then row.map=world:connectionMap(row.id) else row.image={} end
  end
end
local regional
local function tap(id,x,y,dest,tx,ty)
  place(id,x,y)
  session.mapId=id
  if regional then
    display.beginJourney({id=dest,name=dest,point=tx and {kind="cell",x=tx,y=ty}})
    return
  end
  local o={mapId=id,width=world.map.widthCells,height=world.map.heightCells,drawTerrain=true}
  display.connections.refresh(o)
  local model={mapFull=true,overview=o,walkLayout={left=320,top=320,tileSize=8,innerX=0,innerY=0,innerW=1024,innerH=1024}}
  if dest==id then return display.walkTo(model,8*tx+324,8*ty+324) end
  for _,n in ipairs(o.neighbors) do
    if n.id==dest then
      n.painted=true
      display.walkTo(model,8*(tx+n.x)+324,8*(ty+n.y)+324)
      return
    end
  end
  error("missing neighbor")
end
local function tick()
  if regional then display.stepJourney(game) else display.stepWalk(game) end
  game.input:step()
end
function world:warpsSuppressed() return false end
local function drive(opts)
  opts=opts or {}
  local seen={}
  function world:takeWarp(w)
    local from,to=self.map.id,w.destMap
    local a
    if Warp then
      if self.map.def.tileset=="OVERWORLD" then self.lastOutdoor={id=from} end
      local x,y
      to,x,y=Warp.destination(game.data,w,self.lastOutdoor)
      a={x=x,y=y}
    else
      a=maps[to].warps[w.destWarp]
    end
    seen[#seen+1]=to
    run.loader.events:emit("player.warped",{fromMap=from,toMap=to,warp=w,toWarp=w.destWarp,
      x=a.x+(opts.rerouted and 1 or 0),y=a.y})
    if Warp then
      run.loader.events:emit("screen.pushed",{state=setmetatable({},require("src.render.Transition"))})
    end
    tick()
    place(to,a.x,a.y)
    run.loader.events:emit("map.entered",{mapId=to,fromMapId=from,map=self.map})
    if P and P.doorForcedDirection(self.map:cellCollision(a.x,a.y)) then
      p.moving=true
      tick()
      p.cellY,p.moving=a.y+1,false
    end
    return true
  end
  for i=1,600 do
    tick()
    if not walk.node and not walk.paused and not walk.trip then break end
    local n=(walk.trip or walk).node
    local dir
    for _,key in ipairs({"left","right","up","down"}) do if game.input:isDown(key) then dir=key end end
    if dir and n then
      if opts.battle then
        opts.battle=nil
        run.loader.events:emit("battle.started",{game=game})
        run.loader.events:emit("battle.ended",{game=game,result="win"})
        game.input:step()
      elseif n.next then
        T.eq(n.next.dir,dir,"planned step agrees with the issued input")
        p.cellX,p.cellY=n.next.x,n.next.y
        -- Release before arrival to exercise standing carpet presses.
        world.heldDir=opts.hold and dir or nil
        if opts.guard and #seen==1 then
          opts.guard=nil
          run.loader.events:emit("script.started",{})
          -- A guard moves the player back to the tile before the trigger.
          p.cellX,p.cellY=n.x,n.y
          game.input:step()
        elseif not Warp then
          World.checkWarpOnArrive(world)
        elseif not world.map:inBounds(p.cellX,p.cellY) then
          local edge,from=walk.edge,world.map.id
          seen[#seen+1]=edge.id
          place(edge.id,p.cellX-edge.x,p.cellY-edge.y)
          run.loader.events:emit("map.entered",{mapId=edge.id,fromMapId=from,via="connection",map=world.map})
        else
          local trigger=Warp.onArrive(world.map,p.cellX,p.cellY)
          if trigger then world:takeWarp(trigger.def) end
        end
      elseif walk.trip and walk.trip.expected and walk.trip.expected.dir then
        local from,to=world.map.id,walk.trip.expected.to
        for _,edge in ipairs(world.neighbors) do
          if (edge.id or edge.map and edge.map.id)==to then
            seen[#seen+1]=to
            place(to,p.cellX+(dir=="right" and 1 or -1)-edge.ox/16,p.cellY-edge.oy/16)
            run.loader.events:emit("map.entered",{mapId=to,fromMapId=from,via="connection",map=world.map})
            break
          end
        end
      elseif Warp then
        local trigger=Warp.onCollision(world.map,game.data.field.warpCarpets,p.cellX,p.cellY,dir)
        if trigger then world:takeWarp(trigger.def) end
      else
        world.heldDir=dir
        World.checkCarpetWhileStanding(world)
      end
    end
  end
  T.check(not walk.node and not walk.paused and not walk.trip,"route terminates")
  return table.concat(seen,",")
end
for _,mode in ipairs({false,true}) do
  regional=mode
  if gen==1 then
    local road,city,gate="ROUTE_8","SAFFRON_CITY","ROUTE_8_GATE"
    -- The closer half of the doorway at y=9 is only a landing cell.
    tap(road,10,9,city,37,17)
    T.eq(drive(),gate..","..road..","..city,"leave LAST_MAP gate before crossing the seam")
    T.check(p.cellX==37 and p.cellY==17,"retain the tapped city tile after reloading the route")
    tap(city,37,17,road,10,9)
    T.eq(drive(),road..","..gate..","..road,"cross the seam before entering the gate")
    T.check(p.cellX==10 and p.cellY==9,"retain the final route tile")
    tap(road,10,9,city,37,17)
    T.eq(drive({guard=true}),gate,"do not retry when a guard walks the player back")
    tap("ROUTE_11",47,9,"ROUTE_11",59,9)
    T.eq(drive(),"ROUTE_11_GATE_1F,ROUTE_11","cross a gate entirely on one route")
    T.check(p.cellX==59 and p.cellY==9,"finish on the opposite side")
  else
    local road,city,gate="ROUTE_35","GOLDENROD_CITY","ROUTE_35_GOLDENROD_GATE"
    tap(road,9,29,city,20,6)
    T.eq(drive(),gate..","..city,"cross both carpets from Route 35")
    T.check(world.map.id==city and p.cellX==20 and p.cellY==6,"reach the tapped city tile")
    tap(city,20,6,road,9,29)
    T.eq(drive(),gate..","..road,"return through the door in the opposite direction")
    T.check(world.map.id==road and p.cellX==9 and p.cellY==29,"rebase a negative neighbor offset")
    tap(road,10,29,city,21,6)
    T.eq(drive({battle=true,hold=true}),gate..","..city,"a battle on approach retains the gate route")
    T.check(p.cellX==21 and p.cellY==6,"a battle preserves the final destination")
    tap(road,9,29,city,20,6)
    T.eq(drive({rerouted=true}),gate,"an unexpected landing cancels the command")
    tap(road,9,29,city,0,0)
    T.eq(drive(),"","an impassable target never starts the gate crossing")
    T.check(p.cellX==9 and p.cellY==29,"stay put for an unreachable target")
    tap("ROUTE_31",7,6,"VIOLET_CITY",37,24)
    T.eq(drive(),"ROUTE_31_VIOLET_GATE,VIOLET_CITY","cross a westbound gate")
    T.check(p.cellX==37 and p.cellY==24,"preserve the target across a horizontal gate")
  end
end
-- Whole-town destinations exercise the regional graph without a detail tap.
if gen==1 then
  tap("ROUTE_8",10,9,"SAFFRON_CITY")
  T.eq(drive(),"ROUTE_8_GATE,ROUTE_8,SAFFRON_CITY","town via a split route")
  tap("ROUTE_8",10,9,"SAFFRON_CITY")
  T.eq(drive({guard=true}),"ROUTE_8_GATE","a guard also interrupts a town trip")
else
  tap("ROUTE_35",9,29,"GOLDENROD_CITY")
  T.eq(drive(),"ROUTE_35_GOLDENROD_GATE,GOLDENROD_CITY","town via a connecting gate")
  tap("ROUTE_35",9,29,"GOLDENROD_CITY")
  T.eq(drive({rerouted=true}),"ROUTE_35_GOLDENROD_GATE","check the exact town gate landing")
end
T.eq(#run.errors,0,"no error in walk hooks")
run.release()
T.finish("Legacy Explorer and Travel gates")
