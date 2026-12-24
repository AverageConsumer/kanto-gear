-- Use the imported Gen 1 collision data, without starting a game or writing a save.
local T=require("tests.modkit")
local path=assert(os.getenv("KANTO_GEAR_MOD_PATH"))
local base=os.getenv("KANTO_GEAR_NATIVE_GEN1")
local Journey=dofile(path.."/features/journey.lua")

-- A cave can visit the same two maps repeatedly through different ladders.
local function door(x,to,index) return {x=x,y=1,destMap=to,destWarp=index} end
local simple={
  ROAD={tileset="OVERWORLD",warps={door(1,"A",1),door(9,"A",2)}},
  A={warps={door(1,"ROAD",1),door(9,"ROAD",2),door(2,"B",1),door(8,"B",2)}},
  B={warps={door(1,"A",3),door(2,"A",4)}}}
local function section(id) return id end
local graph=Journey.index(simple,section)
local function accessible(e)
  local w=simple[e.to].warps
  if e.to=="B" then return {[w[2]]=true} end
  return {[w[e.warp.destWarp==1 and 3 or 2]]=true}
end
local first=graph.exits.ROAD[1]
local via=Journey.passage(graph,first,{},accessible)
T.check(via and via.edge.to=="B" and via.next.edge.to=="A" and via.next.next.edge.to=="ROAD",
  "revisit a disconnected floor via a different ladder")
T.check(not Journey.passage(graph,first,{[via.edge.key]=true},accessible),"respect blocked ladders")
T.check(not Journey.passage(graph,first,{},function(e)
  return {[simple[e.to].warps[e.to=="B" and 1 or 3]]=true}
end),"a closed ladder cycle terminates")

if base then
  local data={}
  for _,k in ipairs({"maps","tilesets","field"}) do data[k]=dofile(base.."/"..k..".lua") end
  local maps=data.maps
  local atlas=Journey.index(maps,section)
  local Map=require("src.world.Map")
  local Warp=require("src.world.Warp")
  local World=require("src.world.OverworldController")
  require("src.world.Collision").load(data)
  local world={}
  local session={game={world=world,data=data,save={}},discoveryPolicy={mode="enhanced",area_map=true}}
  local compat={isGen2=function()return false end}
  local display={walkField={}}
  display.connections=dofile(path.."/runtime/connections.lua")(compat,display,session)
  local targets=dofile(path.."/runtime/field_targets.lua")(compat,display,session)
  display.walkField.targets,display.walkField.transition=targets,targets.transition
  display.travelTargets=dofile(path.."/runtime/travel_targets.lua")(display,compat,session,function() return true end)
  local theme={fieldTools={unlocked=function(d) return d.move=="CUT" end}}
  local plan=dofile(path.."/runtime/journey_field.lua")(Journey,compat,display,session,theme)
  local function loadMap(id)
    return Map.new(maps[id],data.tilesets[maps[id].tileset])
  end
  function world:npcAtCell(x,y)
    for _,e in ipairs(self.npcs) do if e.cellX==x and e.cellY==y then return e end end
  end
  local work=0
  local function solve(t,id,x,y)
    world.map,session.mapId=loadMap(id),id
    world.neighbors=World.computeNeighbors(maps,id,1)
    for _,n in ipairs(world.neighbors) do n.map=loadMap(n.id) end
    world.entities={}
    world.npcs=world.entities
    for i,n in ipairs(maps[id].objects or {}) do
      table.insert(world.npcs,{cellX=n.x,cellY=n.y,id=id.."_obj_"..i,def=n})
    end
    world.player={cellX=x,cellY=y}
    return plan(atlas,t,world,world.player,function()work=work+1 end)
  end
  local point={kind="person",key="ROUTE_8_GATE_obj_1"}
  local function trip(id,person) return {target={id=id,point=person},skip={},visits={}} end
  local t=trip("ROUTE_8_GATE",point)
  local node,_,reason=solve(t,"ROUTE_10",13,10)
  T.check(not node and reason=="FLASH","report missing Flash before entering the tunnel")
  session.discoveryPolicy.mode="spoiler"
  local _,lit=solve(t,"ROUTE_10",13,10)
  T.check(lit and lit.via,"respect the existing cave visibility setting")
  session.discoveryPolicy.mode="enhanced"
  local _,west=solve(trip("ROUTE_9"),"ROUTE_10",13,10)
  T.check(west and west.edge.to=="ROUTE_9","the direct westbound crossing remains available")
  function world:partyKnows(move) return move=="FLASH" end
  local function travel(trip,x,y,route)
    local id,last="ROUTE_10"
    for _,dest in ipairs(route) do
      local root,g=solve(trip,id,x,y)
      T.check(root and g and g.edge and g.edge.to==dest,"planned crossing "..id.." -> "..dest)
      if not root or not g or not g.edge or g.edge.to~=dest then return end
      local e=g.edge
      trip.visits[e.key]=(trip.visits[e.key] or 0)+1
      trip.via=g.via
      if atlas.outdoor[id] then last={id=id} end
      if e.warp then
        id,x,y=Warp.destination(data,e.warp,last)
      else
        id,x,y=e.to,e.dir=="left" and maps[e.to].width*2-1 or g.x,e.dir=="down" and 0 or g.y
      end
    end
    return id,x,y
  end
  local a,b="ROCK_TUNNEL_1F","ROCK_TUNNEL_B1F"
  local id,x,y=travel(t,13,10,{a,b,a,b,a,"ROUTE_10","LAVENDER_TOWN","ROUTE_8","ROUTE_8_GATE"})
  if id then
    local _,g=solve(t,id,x,y)
    T.check(g and g.dir=="up" and display.travelTargets.ready(point,{cellX=g.x,cellY=g.y},g,g.overview)=="ready",
      "finish facing the requested guard across the counter")
  end
  T.check(work>0,"terrain search shares the frame budget")
  travel(trip("ROUTE_9"),8,54,{a,b,a,b,a,"ROUTE_10","ROUTE_9"})
end
T.finish("Gen 1 passage planning")
