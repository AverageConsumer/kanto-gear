local T = require("tests.modkit")
local path = assert(os.getenv("KANTO_GEAR_MOD_PATH"))
local up = dofile(path .. "/tests/support/runtime.lua").get
local Walk = dofile(path .. "/features/walk.lua")
local gen = tonumber(os.getenv("KANTO_GEAR_TEST_GEN"))
if gen==1 then
  local Journey=dofile(path.."/features/journey.lua")
  local maps={
    ROAD={tileset="OVERWORLD",connections={north={map="CITY"}},warps={
      {x=3,y=2,destMap="NORTH_GATE"},{x=3,y=9,destMap="SOUTH_GATE"},{x=5,y=9,destMap="HOUSE"}}},
    SOUTH_GATE={warps={{x=1,y=0,destMap="FOREST"},{x=2,y=0,destMap="FOREST"},
      {x=1,y=7,destMap="LAST_MAP",destWarp=2}}},
    FOREST={warps={{x=1,y=0,destMap="NORTH_GATE"},{x=1,y=7,destMap="SOUTH_GATE"}}},
    NORTH_GATE={warps={{x=1,y=0,destMap="LAST_MAP",destWarp=1},{x=1,y=7,destMap="FOREST"}}},
    HOUSE={warps={{x=1,y=7,destMap="LAST_MAP",destWarp=3}}},CITY={}}
  local atlas=Journey.index(maps,function(id) return id end)
  local function warp(w) return w.x,w.y end
  local goals=Journey.goals(atlas,"ROAD",{id="CITY"},10,14,{},{},function() return true end,warp)
  local gate=goals[93]
  T.check(gate and gate.via and gate.via.edge.to=="FOREST" and gate.via.next.edge.to=="NORTH_GATE"
    and gate.via.next.next.edge.to=="ROAD" and not goals[95],"rejoin a split road without entering a dead-end house")
  local doors=Journey.goals(atlas,"SOUTH_GATE",{id="CITY"},5,8,{},{},function()end,warp,gate.via)
  local function walkable(_,_,x,y) return x~=1 or y~=0 end
  local _,door=Journey.search(5,8,1,7,nil,doors,walkable,function()end)
  T.check(door and door.x==2,"the second half of a gate can be the only walkable tile")
  local _,exit=Journey.search(10,14,3,2,nil,goals,walkable,function()end)
  T.check(exit and exit.edge.to=="CITY","leave the arrival mat and continue north instead of re-entering")
  local function compare(cycling)
    local function clear(_,_,x,y) return not (x==3 and y==0 or x==4 and y==1) end
    local n=Journey.search(7,3,0,0,0,{minimum=0,[20]={x=6,y=2,cost=0}},clear,function() end,nil,cycling)
    local count,bends=0,0
    while n.next do
      if n.dir and n.next.dir~=n.dir then bends=bends+1 end
      count,n=count+1,n.next
    end
    T.eq(count,8,"bike preference never lengthens the route")
    return bends
  end
  T.check(compare(true)<compare(false),"prefer fewer bends around staggered obstacles")
end
local function hook(run,name)
  for _,entry in ipairs(run.loader.hooks.chains[name] or {}) do
    if entry.owner == "kanto_gear" then return entry.callback end
  end
end

local function emeraldField(display,game,maps,session,world,p,run)
  local C,O = display.gen3Field.Collision,display.gen3Field.Objects
  local original, current = game.session.map,game.currentMap
  local model
  local function loadField(id,x,y)
    local def = maps[id]
    session.mapId,world.map.id,game.session.map,game.currentMap = id,id,id,id
    C.bindMap(game,id,def)
    O.loadMap(game,id,def)
    p.cellX,p.cellY,p.moving,p.facing = x,y,false,"down"
    model = {mapFull=true, mapSnapshot={}, markers={},
      overview={mapId=id,width=def.width,height=def.height},
      walkLayout={left=0,top=0,innerX=0,innerY=0,innerW=512,innerH=512,tileSize=8}}
    display.refreshPeople(model,100)
  end
  local function target(x,y,person)
    display.walkTo(model,x*8+4,y*8+4,false,false,person)
    T.check(display.walk.node,"native Emerald route exists")
  end
  local function tick()
    display.stepWalk(game)
    game.input:step()
  end
  local function reset()
    display.stopWalk()
    game.input:step()
  end
  local Map = display.gen3Field.Map
  local loadMap = Map.load
  local function road(from,to,sx,tx,dir)
    loadField(from,sx,9)
    p.px,p.py,p.turnArmed,p.turnTimer,p.currentElevation=sx*16,144,true,0,C.elevationAt(sx,9)
    p.facing=dir
    Map.loadNeighborsDepth1(game,maps[from])
    local o = model.overview
    o.drawTerrain = function() end
    display.connections.refresh(o)
    model.walkLayout.left=48
    local edge
    for _,n in ipairs(o.neighbors) do if n.id==to then edge=n end end
    T.check(edge and not edge.painted,"only visible terrain can receive a touch")
    local x,y = 48+(tx+edge.x)*8+4,9*8+4
    T.check(not Walk.cell(model.walkLayout,x,y,o),"unpainted neighbor is inert")
    edge.painted=true
    local Ghosts = require("src.core.game3.ghosts")
    local saved = Ghosts._pools[to]
    local event = require("src.core.game3.scripting.space").bundle.events[to]
    local pool = O.spawnFromDefs(event.objects or event.objectEvents,maps[to],to)
    Ghosts._pools[to] = pool
    local visible = Ghosts.forDraw(to)
    T.check(#visible>0,"real neighbor contains visible objects")
    display.refreshPeople(model,101)
    local count = 0
    for _,m in ipairs(model.markers) do
      if m.neighbor==edge then
        local a = pool.byId[m.actor.id]
        T.check(m.x==a.cellX+edge.x and m.y==a.cellY+edge.y and not m.source,
          "project only the neighbor's own actor, without a local guide entry")
        count=count+1
      end
    end
    T.check(count>0 and count<=#visible,"native ghost pool appears on the map")
    local a = visible[1]
    local gfx = a.graphicsId
    a.graphicsId=59
    display.refreshPeople(model,102)
    local ball
    for _,m in ipairs(model.markers) do
      if m.neighbor==edge and m.actor.id==a.localId then ball=m end
    end
    T.check(ball and ball.kind=="item","Emerald pickup uses the same item ball across the connection")
    a.hidden=true
    display.refreshPeople(model,103)
    for _,m in ipairs(model.markers) do
      T.check(m.neighbor~=edge or m.actor.id~=a.localId,"hidden neighbor no longer appears")
    end
    a.hidden,a.graphicsId=false,gfx
    Ghosts._pools[to]=saved
    local preview = display.walkTo(model,x,y,true,true)
    T.check(preview and preview.node and not display.walk.node,"preview extends across the seam")
    display.walkTo(model,x,y,false)
    -- Keep native tryConnection and player timers. Substitute just the
    -- map loader to avoid music, rendering and persistent game state.
    Map.load = function(_,g,id,opts)
      T.check(opts.seamless and id==to,"host chose the expected connection")
      loadField(id,opts.x,opts.y)
      run.loader.events:emit("map.entered",{game=g,mapId=id,fromMapId=from,via="connection"})
      run.loader.events:emit("script.started",{key="onTransition"})
    end
    for frame=1,200 do
      tick()
      p.update(game,game.input)
      if not display.walk.node then break end
    end
    Map.load = loadMap
    T.check(session.mapId==to and p.cellX==tx and p.cellY==9 and not p.moving
      and not display.walk.node and not game.input:isDown(dir),"one tap reaches "..to.." past the seam")
    reset()
  end
  road("EM_MAUVILLE_CITY","EM_ROUTE118",35,4,"right")
  road("EM_ROUTE118","EM_MAUVILLE_CITY",4,35,"left")
  local bridge = maps.EM_ROUTE119
  Map.ensureMidLayout(game,"EM_ROUTE119",bridge)
  local n = {id="EM_ROUTE119",x=40,y=-140,w=40,h=140,def=bridge}
  local enter = display.connections.enter({width=80,height=20},n,world,p,function() return false end)
  T.check(enter(n.x+23,n.y+85,n.x+22,n.y+85,"left",C.elevationOn(bridge,23,85)),
    "a Route 119 bridge without a warp event stays traversable")
  loadField("EM_OLDALE_TOWN",9,14)
  for _,w in ipairs(maps[session.mapId].warps) do
    target(w.x,w.y)
    T.check(display.walk.finish and display.walk.finish.door and display.walk.tx==w.x and display.walk.ty==w.y+1,
      "approach each Oldale house, shop and Center from below")
    reset()
  end
  p.cellX,p.cellY = 6,17
  target(6,16); tick()
  T.check(game.input:isDown("up"),"native upward press enters Center from doorstep")
  reset()
  loadField("EM_OLDALE_TOWN_POKEMON_CENTER_1F",7,8)
  target(7,8); tick()
  T.check(game.input:isDown("down"),"press down when already standing on exit mat")
  reset()
  target(6,8)
  T.check(display.walk.finish and display.walk.finish.dir=="down","both Center exit cells lead out")
  reset()
  local nurse
  for _,marker in ipairs(model.markers) do
    if marker.x==7 and marker.y==2 then nurse=marker end
  end
  T.check(nurse and nurse.kind=="person" and nurse.actor.graphicsId==58,"live Emerald nurse appears on the map")
  target(7,2,nurse)
  T.check(display.walk.tx==7 and display.walk.ty==4 and display.walk.finish.dir=="up","reach across real Center counter")
  reset()
  p.cellX,p.cellY = 7,4
  target(7,2,nurse); tick()
  T.check(game.input:isDown("up") and not game.input:wasPressed("a"),"turn before talking")
  p.facing,p.turnTimer = "up",2
  tick()
  T.check(not game.input:wasPressed("a"),"wait for turn animation")
  p.turnTimer = 0
  tick()
  T.check(game.input:wasPressed("a") and not display.walk.node,"interact once after facing the nurse")
  tick()
  T.check(not game.input:wasPressed("a"),"do not click through the dialogue")
  target(7,2,nurse)
  nurse.npc.invisible=true
  tick()
  T.check(not display.walk.node and not game.input:wasPressed("a"),"disappearing NPC cancels the interaction")
  display.refreshPeople(model,101)
  for _,marker in ipairs(model.markers) do T.check(marker.npc~=nurse.npc,"invisible object removed") end
  nurse.npc.invisible=false
  local guideTrainer={kind="trainer", x=7, y=2, actor={index=2}, state="open", battleReady=true}
  local guideGift={kind="item", gift=true, x=10, y=6, actor={index=3}, state="open"}
  model.baseMarkers,model.peopleKey,model.markers=nil,nil,{guideTrainer,guideGift}
  display.refreshPeople(model,102)
  T.eq(#model.markers,4,"walking view never duplicates live people with guide portraits")
  local localPerson
  for _,marker in ipairs(model.markers) do
    T.check(marker.kind=="person","the walking map gives live interactions priority")
    T.eq(not not marker.battleReady,marker.npc==O.find(2),"a nurse on the trainer's old tile and gift NPCs stay unmarked")
    if marker.x==4 and marker.y==4 then localPerson=marker end
  end
  T.check(localPerson and localPerson.npc==O.find(2),"a guide entry stays attached to the live actor")
  p.cellX,p.cellY,p.facing=4,5,"up"
  target(4,4,localPerson); tick()
  T.check(game.input:wasPressed("a"),"A works on a person away from the service counter")
  reset()
  guideTrainer.state,guideTrainer.battleReady="beaten",false
  display.refreshPeople(model,103)
  for _,marker in ipairs(model.markers) do
    T.check(not marker.battleReady and (marker.npc~=O.find(2) or marker.state=="beaten"),
      "the badge disappears when the battle is complete")
  end
  local elevation = p.currentElevation
  for _,floor in ipairs({"1F","2F"}) do
    loadField("EM_OLDALE_TOWN_POKEMON_CENTER_"..floor,7,6)
    p.currentElevation = C.elevationAt(p.cellX,p.cellY)
    local _,_,escalator=display.exitDirection(session.mapId,1,6)
    T.check(escalator,"native escalator has an enlarged touch target")
    model.sites={{x=1,y=6,kind="escalator"}}
    target(1,5)
    T.check(display.walk.tx==1 and display.walk.ty==6,"upper part of escalator selects its entrance")
    local step = display.walk.node
    while step.next do
      local d = step.next
      tick()
      T.check(game.input:isDown(d.dir),"replay the planned direction at the real elevation")
      T.check(C.canEnter(game,d.x,d.y,{fromX=p.cellX,fromY=p.cellY,elevation=p.currentElevation,dir=d.dir}),
        "each escalator step is legal at its own elevation")
      if not d.next then
        T.check(p.currentElevation==0 and d.dir=="left" and C.isEscalatorWarp(game,d.x,d.y,d.dir),
          "approach the native escalator through the height change")
      end
      p.currentElevation=C.nextElevation(C._mapDef,p.currentElevation,d.x,d.y,p.cellX,p.cellY)
      p.cellX,p.cellY,step=d.x,d.y,d
    end
    reset()
  end
  p.currentElevation=elevation
  -- Keep the real Game3 order: NPCs tick after input is queued but before
  -- Field resolves A. Capture the selected script at the VM boundary.
  local Field = require("src.core.game3.field")
  local Space = require("src.core.game3.scripting.space")
  local running,source,save = Field.running,Field._game,Field._session
  local active,start = Space.active,Space.startScript
  Field.running,Field._game,Field._session = true,game,game.session
  Space.active = true
  local function conversation(lid,x,y,motion)
    loadField("EM_MOSSDEEP_CITY",x,y)
    p.px,p.py,p.turnArmed,p.turnTimer,p.currentElevation=x*16,y*16,true,0,C.elevationAt(x,y)
    local npc,marker = O.find(lid)
    for _,m in ipairs(model.markers) do if m.npc==npc then marker=m end end
    T.check(marker and npc.def.scriptKey,"scripted Mossdeep NPC is tappable")
    local calls = 0
    Space.startScript = function(script,id)
      T.eq(id,lid,"A addresses the original actor")
      T.eq(script,npc.def.scriptKey,"native field dispatches the correct conversation")
      calls = calls+1
      return true
    end
    if motion=="passage" then
      T.check(O.scriptStep(npc,"down",false,false,false,1),"position walker at the narrow passage")
    end
    O.update(game)
    if motion=="departure" then
      p.facing,npc.idleTimer = "up",1
    elseif motion=="passage" then
      T.check(O.scriptStep(npc,"right"),"walker temporarily occupies both cells")
    else
      T.check(npc.moving and npc.targetX==npc.cellX and npc.targetY==npc.cellY,
        "this actor animates continuously on one tile")
    end
    target(marker.x,marker.y,marker)
    for frame=1,240 do
      tick()
      if motion=="departure" and frame==1 then
        T.check(display.walk.node and not game.input:wasPressed("a"),"do not address a cell about to be vacated")
      elseif motion=="passage" and frame==1 then
        T.check(display.walk.finish and display.walk.finish.blocked,"wait for the approach cell to clear")
      end
      O.update(game)
      p.update(game,game.input)
      if game.input:wasPressed("a") then T.check(Field.interact(game),"native A interaction accepted") end
      if not display.walk.node then break end
    end
    T.eq(calls,1,"one tap starts one native conversation")
    tick()
    T.check(not game.input:wasPressed("a"),"no follow-up A after native dispatch")
    reset()
  end
  conversation(9,22,14,"passage")
  conversation(15,19,28)
  conversation(17,28,29)
  conversation(4,26,22,"departure")
  local function read(id,x,y,tx,ty,expected)
    loadField(id,x,y)
    p.px,p.py,p.turnArmed,p.turnTimer,p.currentElevation=x*16,y*16,true,0,C.elevationAt(x,y)
    model.snap,model.sites=true,Walk.sites(maps[id],function(name) return name end)
    model.walkLayout.top=120-ty*8
    local calls=0
    Space.startScript=function(script,lid)
      T.check(not lid and script==expected,"native A starts the requested background script")
      calls=calls+1
      return true
    end
    display.walkTo(model,tx*8+4,124)
    T.check(display.walk.finish and display.walk.finish.read,"recognize the exact tile before snapping to a nearby door")
    for frame=1,240 do
      tick()
      O.update(game)
      p.update(game,game.input)
      if game.input:wasPressed("a") then T.check(Field.interact(game),"native A reads "..id) end
      if not display.walk.node then break end
    end
    T.eq(calls,1,"one tap reads exactly once")
    tick()
    T.check(not game.input:wasPressed("a"),"do not advance the resulting text")
    reset()
  end
  local function scriptAt(id,x,y)
    for _,s in ipairs(Space.bundle.events[id].bgEvents) do
      if s.x==x and s.y==y then return s.scriptKey end
    end
  end
  read("EM_ROUTE111",21,114,16,114,scriptAt("EM_ROUTE111",16,114))
  T.check(not display.travelTargets.readableAt(26,70),"a hidden pickup is not a readable sign")
  read("EM_OLDALE_TOWN",9,18,8,16,scriptAt("EM_OLDALE_TOWN",8,16))
  T.check(p.cellX==8 and p.cellY==17 and p.facing=="up","approach a one-sided sign from below")
  local center="EM_OLDALE_TOWN_POKEMON_CENTER_1F"
  read(center,10,2,10,1,"EventScript_PC")
  read(center,11,4,11,1,"EventScript_RegionMap")
  read(center,3,4,3,1,"EventScript_PokemonCenterBookShelf")
  Field.running,Field._game,Field._session = running,source,save
  Space.active,Space.startScript = active,start
  p.currentElevation=elevation
  session.mapId,world.map.id,game.session.map,game.currentMap = original,original,original,current
  display.touchGuard.pending = false
end

local function test(run, display, game, maps)
  local compose, input = hook(run,"render.compose"), hook(run,"input.step")
  local touch = up(compose, "touchEvent")
  local session = up(display.walkTo, "session")
  local world = session.game.overworld or session.game.world
  local p = world.player
  local now = 100
  T.love.timer.getTime = function() return now end
  game.input = setmetatable({}, { __index = require("src.core.Input") })
  game.input:init()
  game.input.pollPads = function() end
  run.loader.modOptions.kanto_gear.info_level = "spoiler"
  session.active,session.displayReady,session.page = true,true,"LOCAL"
  local id = gen == 3 and game.session.map or "PALLET_TOWN"
  session.mapId,world.map.id = id,id
  display.explorer.mapFull = true
  local map = world.map
  local blocker
  local function free(x,y)
    return (x ~= 4 or y ~= 3) and not (blocker and blocker.x==x and blocker.y==y)
  end
  map.warpAtCell = function(_,x,y) return x == 4 and y == 2 end
  map.isWalkableCell = function(_,x,y) return free(x,y) end
  map.isWalkable = map.isWalkableCell
  map.cellCollision = function() return 0 end
  map.stepPermitted = function() return true end
  world.acceptsMenuInput = function() return true end
  world.npcAt = function() end
  world.entities = {p}
  if gen == 3 then
    session.battle = nil -- Emerald's shared fixture ends on a synthetic battle.
    display.gen3Field.busy = function() return false end
    session.game.stack.states = { world }
    if os.getenv("POKEPORT_VERSION")=="emerald" then emeraldField(display,game,maps,session,world,p,run) end
    display.gen3Field.Collision = {
      canEnter = function(_,x,y) return free(x,y) end, behavior = function() return 0 end,
      warpAt = function(x,y) return map:warpAtCell(x,y) end }
  end
  p.cellX,p.cellY,p.moving,p.px,p.py = 2,3,false,32,48
  local model = { mapFull=true, overview={ mapId=id,width=10,height=8 },
    walkLayout={left=30,top=80,innerX=30,innerY=80,innerW=160,innerH=128,tileSize=16} }
  local function begin()
    display.walkTo(model,134,136)
    T.check(display.walk.node,"map tap plans a route")
  end
  local function tick()
    display.stepWalk(game)
    game.input:step()
  end
  if gen~=3 then
    local mod=up(display.journeyDefaults,"mod")
    local opts=display.explorerControls()
    local oldSubmit,oldScript=mod.battle.submit,world.scriptRunning
    local oldEncounters,oldGrass=game.data.encounters,map.isGrassCell
    local save=game.save
    local oldBag,oldOrder=save.inventory,save.bagOrder
    opts.encounters="both"
    begin()
    save.inventory,save.bagOrder={REPEL=2},{"REPEL"}
    if gen==1 then
      game.data.encounters={[id]={grass={rate=20}}}
      map.isGrassCell=function() return true end
    else
      local World=require("src.world.gen2.World")
      world.game,world.useRepel,world.wildTables=game,World.useRepel,World.wildTables
      world.encounters={grass={[id]={rates={DAY=20}}}}
      map.def.environment="CAVE"
      world.busy=function() return false end
      world.scriptRunning=function() return false end
    end
    local dest={x=2,y=2}
    display.walkField.repel(world,dest)
    display.walkField.repel(world,dest)
    T.check(save.inventory.REPEL==1 and save.repelSteps==100,"the engine spends one Repel on encounter terrain")
    save.inventory,save.bagOrder,save.repelSteps=oldBag,oldOrder,nil
    game.data.encounters,map.isGrassCell=oldEncounters,oldGrass
    if gen==2 then
      world.encounters,world.busy,map.def.environment=nil,nil,nil
      world.game,world.useRepel,world.wildTables=nil,nil,nil
    end
    local mon={species="PIDGEY",shiny=false,level=3}
    local st={kind="wild",checkpointOrigin={kind="wild_encounter"},battleType=0,wild=true,
      player={curStats={speed=10},mon={}},enemy={mon=mon,curStats={speed=15}},
      effectiveSpeed=function(self,b) return b.curStats.speed end}
    local screen=st
    if gen==2 then st.enemy.species,st.enemy.shiny=mon.species,false;screen={battle=st,screenId="Gen2BattleState"}
    else screen.isBattleState=true end
    game.stack.states[2]=screen
    session.battle={revision=1,kind="wild",prompt="menu",moves={}}
    local commands={}
    mod.battle.submit=function(_,cmd) commands[#commands+1]=cmd;return true end
    local function expect(count,why)
      display.walkField.startEncounter({kind="wild"})
      display.stepEncounter(game)
      T.eq(#commands,count,why)
    end
    opts.stopUncaught=true
    expect(0,"never flee an unowned species when requested")
    opts.stopUncaught=false
    st.roaming=1
    expect(0,"never flee roaming Pokemon")
    st.roaming=nil
    if gen==2 then
      mon.shiny=true
      expect(0,"never flee a shiny")
      mon.shiny=false
      st.battleType=4
    else st.checkpointOrigin=nil end
    expect(0,"never flee a scripted encounter")
    st.battleType,st.checkpointOrigin=nil,{kind="wild_encounter"}
    expect(1,"run in a normal wild encounter")
    session.battle.revision=2
    display.stepEncounter(game)
    T.check(#commands==1 and commands[1].choice=="run","failed escape never spends another turn")
    session.battle.moves={{id="TELEPORT",slot=3,pp=1}}
    expect(2,"select fight for Teleport")
    session.battle.revision,session.battle.prompt=3,"moves"
    display.stepEncounter(game)
    T.check(commands[2] and commands[2].choice=="fight" and commands[3] and commands[3].slot==3,
      "use Teleport in its actual slot")
    display.cancelEscape()
    opts.encounters="manual"
    mod.battle.submit,world.scriptRunning=oldSubmit,oldScript
    game.stack.states[2],session.battle=nil,nil
    display.stopWalk()
  end
  T.eq(Walk.cell(model.walkLayout,190,136,model.overview),nil,"panel edge is inert")
  T.eq(Walk.cell(model.walkLayout,134,136,model.overview),6,"tile center")
  if gen ~= 3 then
    local warpAt, coll, tiles = map.warpAtCell, map.cellCollision, map.isWarpTileCell
    local oldHeight = map.heightCells
    map.heightCells = 8
    map.isWarpTileCell = function() return false end
    map.warpAtCell = function(_,x,y) return x==2 and y==7 end
    map.cellCollision = function() return 0x70 end
    T.eq(display.exitDirection(id,2,7),"down","exit mat points towards the outside")
    p.cellX,p.cellY = 2,7
    display.walkTo(model,70,200)
    tick()
    T.check(game.input:isDown("down"),"press out from an occupied carpet")
    display.stopWalk(); tick()
    p.cellY = 3
    map.heightCells,map.warpAtCell,map.cellCollision,map.isWarpTileCell = oldHeight,warpAt,coll,tiles
  end
  display.walkTo(model,102,136)
  T.eq(display.walk.node,nil,"unreachable wall is inert")
  if gen~=3 then
    local oldDef,oldSign,oldNpc=map.def,map.signAtCell,world.npcAtCell
    local sign={x=2,y=2,kind=1,scriptKey="SIGN",text="SIGN"}
    if gen==2 then map.def={bgEvents={sign}}
    else map.signAtCell=function(_,x,y) if x==2 and y==2 then return sign end end end
    world.npcAtCell=function() end
    p.facing="up"
    display.walkTo(model,70,120)
    tick()
    T.check(game.input:wasPressed("a") and not display.walk.node,"read an adjacent sign")
    tick()
    T.check(not game.input:wasPressed("a"),"never skip text")
    display.walkTo(model,70,120)
    world.npcAtCell=function() return {} end
    tick()
    T.check(not game.input:wasPressed("a") and not display.walk.node,"a new occupant cancels the read")
    world.npcAtCell=function() end
    display.walkTo(model,70,120)
    sign.text,sign.scriptKey="OTHER","OTHER"
    tick()
    T.check(not game.input:wasPressed("a") and not display.walk.node,"a changed sign cancels the read")
    local field,collision=session.game.data.field,map.cellCollision
    if gen==2 then
      map.def={bgEvents={}}
      map.cellCollision=function(_,x,y) return x==2 and y==2 and 0x93 or 0 end
    else
      map.signAtCell=function() end
      session.game.data.field={hiddenExtras={pcTiles={[id]={{x=2,y=2,facing="up"}}}}}
    end
    display.walkTo(model,70,120)
    tick()
    T.check(game.input:wasPressed("a") and not display.walk.node,"interact with a PC using the native map data")
    tick()
    session.game.data.field,map.cellCollision=field,collision
    map.def,map.signAtCell,world.npcAtCell=oldDef,oldSign,oldNpc
  end
  begin()
  blocker=display.walk.node.next
  tick()
  local detour=display.walk.node and display.walk.node.next
  T.check(detour and (detour.x~=blocker.x or detour.y~=blocker.y) and display.walk.tx==6,
    "a newly occupied step triggers a detour to the same tile")
  blocker=nil
  display.stopWalk()
  model.snap = true
  local plan = display.walkTo(model,96,136,true,true)
  T.check(plan.x==3 and plan.y==3 and plan.count==1 and not display.walk.node,"nearest free landing is a preview")
  model.precise = true
  T.check(not display.walkTo(model,96,136,true,true).node,"fine aiming never snaps across a wall")
  model.precise,model.snap = nil,nil
  model.sites = Walk.sites({warps={
    {destMap="TEST_MART", x=4, y=2}, {destMap="TEST_POKECENTER_1F",x=9,y=7},
    {destMap="RETURN", x=6, y=1}, {destMap="TEST_MART",destWarp=255,x=3,y=1}
  }},function(name) return name end)
  T.check(#model.sites==2 and model.sites[2].kind=="center","only fixed public entrances")
  display.walkTo(model,120,88)
  T.check(display.walk.tx==4 and display.walk.ty==2 and display.walk.title=="TEST_MART","facade routes to door")
  display.stopWalk()
  model.sites = nil
  model.selectedMarker={kind="trainer",x=4,y=3}
  display.focusTarget(model)
  T.check(display.walk.preview.count==1 and not display.walk.node,"show on map stops before trainer without walking")
  display.stopWalk()
  T.check(not display.walk.preview,"recenter clears guide path")
  model.overview.cave = dofile(path .. "/core/cave.lua")
  display.walkTo(model,134,136)
  T.eq(display.walk.node,nil,"cannot plan through the dark")
  display.walkTo(model,86,136)
  T.check(display.walk.node,"visible cave step")
  display.stopWalk()
  model.overview.cave = nil
  begin()
  local nx = display.walk.node
  local count = 0
  while nx.next do
    nx = nx.next
    T.check(free(nx.x,nx.y) and not map:warpAtCell(nx.x,nx.y),"no wall or unrequested warp")
    tick()
    T.check(game.input:isDown(nx.dir),"native input starts step")
    p.moving,p.targetX,p.targetY = true,nx.x,nx.y
    tick()
    T.check(not game.input:isDown(nx.dir),"direction released in motion")
    p.cellX,p.cellY,p.moving = nx.x,nx.y,false
    count = count+1
  end
  tick()
  T.eq(count,6,"shortest route around wall")
  T.eq(display.walk.node,nil,"stops at destination")
  p.cellX,p.cellY = 2,3
  begin(); tick()
  p.moving,p.targetX,p.targetY = true,3,3
  display.walkTo(model,86,104)
  tick()
  T.check(display.walk.node and display.walk.node.next.x == 3 and not game.input:isDown("right"),
    "keep the committed step without holding the previous direction")
  display.walkTo(model,86,168)
  p.cellX,p.cellY,p.moving = 3,3,false
  tick()
  T.check(game.input:isDown("down") and not game.input:isDown("up"),"latest goal wins on landing")
  display.walkTo(model,102,136)
  T.check(not display.walk.node and not game.input:isDown("down"),"wall cancels previous route")
  p.cellX,p.cellY = 2,3
  begin()
  p.moving,p.targetX,p.targetY = true,2,4
  display.walkTo(model,86,104)
  T.check(not display.walk.node,"never redirect an unexpected step")
  p.moving = false
  begin()
  p.moving,p.targetX,p.targetY = true,3,3
  display.walkTo(model,86,104)
  p.moving = false
  tick()
  T.check(not display.walk.node,"interrupted landing discards the new path")
  begin(); tick()
  T.check(not game.input:isDown("b"),"a short tap walks")
  game.input:sourcePress("b","pad")
  tick()
  T.check(display.walk.node and game.input:wasPressed("b") and game.input:isDown("right"),
    "pressing B mid-route keeps direction and native B edge")
  display.walkTo(model,70,104)
  tick()
  T.check(game.input:isDown("up") and game.input:isDown("b"),"redirect with B held")
  display.stopWalk()
  T.check(game.input:isDown("b") and not game.input:isDown("up"),"stop only releases owned input")
  begin(); tick()
  game.input:sourceRelease("b","pad")
  tick()
  T.check(display.walk.node and not game.input:isDown("b"),"release B to walk on")
  game.input:sourcePress("b","pad")
  game.input:sourceRelease("b","pad")
  tick()
  T.check(not display.walk.node and game.input:wasPressed("b"),"queued B tap still takes over")
  display.walkTo(model,134,136,true); tick()
  T.check(game.input:isDown("b") and game.input:wasPressed("b") and game.input:isDown("right"),
    "running only needs a touch gesture")
  p.moving,p.targetX,p.targetY = true,3,3
  tick()
  T.check(game.input:isDown("b") and not game.input:wasPressed("b"),"continuous run with no repeat edge")
  display.walkTo(model,86,104)
  T.check(not game.input:isDown("b") and display.walk.node,"short redirect returns to walking")
  display.walkTo(model,86,104,true)
  p.cellX,p.moving = 3,false
  tick()
  T.check(game.input:isDown("b") and game.input:isDown("up"),"hold same destination to accelerate")
  game.input:sourcePress("b","pad")
  display.stopWalk()
  T.check(game.input:isDown("b") and not display.walk.runToken,"release only Explorer's B")
  game.input:sourceRelease("b","pad")
  p.cellX = 2
  display.walkTo(model,134,136,true); tick()
  run.loader.events:emit("screen.pushed",{})
  T.check(not game.input:isDown("b") and not display.walk.node,"menu releases B immediately")
  display.walkTo(model,134,136,true); tick()
  session.battle = {}
  tick()
  T.check(not game.input:isDown("b") and not display.walk.node,"battle releases B before input")
  session.battle = nil
  do
    local function emit(name,payload) run.loader.events:emit(name,payload or {}) end
    local function finish(result)
      emit("battle.ended",{result=result})
      session.battle=nil
      if gen==1 and result~="lose" then
        emit("screen.pushed",{state=require("src.render.Transition").battleReturn(game)})
      end
      for i=1,7 do input(function() end,game,1/60); game.input:step() end
    end
    local function encounter()
      if gen==1 then
        emit("screen.pushed",{state=setmetatable({},require("src.render.BattleTransition"))})
      elseif gen==2 then
        emit("screen.pushed",{state={screenId="Gen2BattleTransition"}})
      end
      emit("battle.started")
      session.battle={}
      emit("screen.pushed",{state={screenId="bag"}})
      game.input:sourcePress("left","test")
      tick()
      game.input:sourceRelease("left","test")
      T.check(display.walk.paused and not display.walk.node and not game.input:isDown("b")
        and not game.input:isDown("right"),"battle menus own the controls")
    end
    finish("win")
    T.check(display.walk.tx==6 and game.input:isDown("right") and game.input:isDown("b"),
      "the input hook resumes running after a win")
    emit("script.started")
    emit("screen.pushed",{state={isTextBox=true}})
    encounter()
    if gen==2 then emit("battle.started") end
    blocker={x=3,y=3}
    finish("run")
    T.check(display.walk.tx==6 and display.walk.node and not game.input:isDown("right")
      and (game.input:isDown("up") or game.input:isDown("down")),
      "escape replans around a newly occupied step without losing the destination")
    blocker=nil
    encounter()
    finish("caught")
    T.check(display.walk.tx==6 and game.input:isDown("right"),"catching also resumes")
    encounter()
    finish("lose")
    T.check(not display.walk.paused and not display.walk.node and not game.input:isDown("b"),
      "a loss discards the destination")
    begin(); encounter()
    game.input:sourcePress("up","test")
    finish("win")
    T.check(not display.walk.paused and not display.walk.node and game.input:isDown("up"),
      "manual steering on return cancels the destination")
    game.input:sourceRelease("up","test")
    begin(); encounter()
    emit("player.warped")
    finish("win")
    T.check(not display.walk.paused and not display.walk.node,"no restart at an unrelated landing")
    begin(); encounter()
    emit("battle.ended",{result="win"})
    session.battle=nil
    display.walkTo(model,86,104)
    for i=1,7 do tick() end
    T.check(not display.walk.paused and display.walk.tx==3 and display.walk.ty==1,
      "a new tap replaces the suspended destination")
    display.stopWalk()
    begin()
    emit("script.started")
    tick()
    T.check(not display.walk.paused and not display.walk.node,"a script without a battle still stops walking")
  end
  begin(); tick()
  game.input:sourcePress("left","test")
  tick()
  T.check(not display.walk.node and game.input:isDown("left"),"physical input takes over")
  game.input:sourceRelease("left","test")
  begin(); tick()
  run.loader.events:emit("screen.pushed",{})
  T.check(not display.walk.node and not game.input:isDown("right"),"menu releases direction")
  begin()
  session.displayReady = false
  tick()
  T.eq(display.walk.node,nil,"lost display stops movement")
  session.displayReady = true
  do
    -- This target is beyond the old synchronous 2,048-cell search limit.
    local far={mapFull=true,overview={mapId=id,width=72,height=64},
      walkLayout={left=-550,top=-480,tileSize=10,innerX=0,innerY=0,innerW=240,innerH=216}}
    display.walkTo(far,105,105)
    T.check(display.walk.search and not game.input:isDown("right"),"large route yields before driving")
    begin()
    T.check(not display.walk.search and display.walk.tx==6,"new tap replaces even an unfinished search")
    display.stopWalk()
    display.walkTo(far,105,105)
    for i=1,100 do
      tick()
      if not display.walk.search then break end
    end
    local last=display.walk.node
    while last and last.next do last=last.next end
    T.check(last and last.x==65 and last.y==58,"reach the exact far tile over multiple budgets")
    display.stopWalk()
    tick()
  end
  if gen ~= 3 then
    -- Exercise the real cell and turn timers without starting the app.
    setmetatable(p,{__index=require(gen == 2 and "src.world.gen2.Player" or "src.world.Player")})
    p.turnTimer,p.turnArmed,p.stepFrames,p.facing,p.animClock = 0,true,8,"left",0
    p.targetX,p.targetY = nil,nil
    map.inBounds = function(_,x,y) return x>=0 and x<10 and y>=0 and y<8 end
    do
      local oldDef,cell,coll,data=map.def,map.cellTile,map.cellCollision,session.game.data.field
      p.cellX=3
      if gen==2 then
        map.cellCollision=function(_,x,y) return x==3 and y==3 and 0xa0 or 0 end
      else
        map.def={tileset="OVERWORLD"}
        map.cellTile=function(_,x,y) return y==3 and x or 0 end
        session.game.data.field={ledges={{standingTile=3,ledgeTile=4,input="right",facing="right"}}}
      end
      local aim=display.walkTo(model,118,136,true,true)
      T.check(aim and aim.count==1 and aim.node.next.x==5 and not aim.enter(5,3,3,3,"left"),
        "the ledge permits a single forward jump only")
      map.def,map.cellTile,map.cellCollision,session.game.data.field=oldDef,cell,coll,data
      p.cellX=2
      begin()
      display.walk.actionWait=10
      run.loader.events:emit("screen.pushed",{state={isTextBox=true}})
      if gen==1 then
        local flash=require("src.render.Transition").whiteFlash(game,1,function() end)
        run.loader.events:emit("screen.pushed",{state=flash})
      end
      T.check(display.walk.node,"field action keeps its path while the native message is open")
      run.loader.events:emit("screen.pushed",{state={screenId="bag"}})
      T.check(not display.walk.node,"opening a menu still cancels a field action")
    end
    begin()
    for frame=1,160 do
      tick()
      for _,dir in ipairs({"up","down","left","right"}) do
        if game.input:isDown(dir) then p:tryMove(dir,map,world.entities) end
      end
      p:update()
      if not display.walk.node then break end
    end
    T.check(not display.walk.node and p.cellX==6 and p.cellY==3,"native turn, detour and landing")
    p.cellX,p.cellY,p.px,p.py = 2,3,32,48
    local rows = {}
    for i=1,8 do rows[i] = string.rep(" ",10) end
    model.overview.rows,model.overview.markers = rows,{}
    session.localMap = model.overview
    display.explorer.data = nil
    display.explorer.mapZoom = 3
    display.drawContents()
    local rendered = display.explorer.renderModel
    local l = rendered.walkLayout
    local x,y = l.left+5.5*l.tileSize,l.top+3.5*l.tileSize
    display.syncTouchGuard(); now=now+1
    local drag = {}
    display.beginMapDrag(drag,x,y)
    display.dragLocalMap(drag,x-14,y+3)
    T.check(display.walk.focus and not display.walk.node,"pan without moving")
    display.stopWalk()
    touch(("down,%d,%d"):format(x,y),240,216)
    touch(("move,%d,%d"):format(x-14,y),240,216)
    touch(("up,%d,%d"):format(x,y),240,216)
    T.eq(display.walk.node,nil,"drag back to origin cannot trigger walking")
    display.stopWalk()
    display.drawContents()
    touch(("tap,%d,%d"):format(x,y),240,216)
    T.check(display.walk.node,"rendered map accepts an actual Explorer tap")
    input(function() end,game,1/60)
    T.check(game.input:isDown("right"),"input hook holds the first direction")
    game.input:step()
    now=now+1
    touch(("tap,%d,%d"):format(x,y),240,216)
    T.check(not display.walk.node and not game.input:isDown("right"),"tap again to stop")
    now = now+1
    display.drawContents()
    l = display.explorer.renderModel.walkLayout
    local px,py = l.left+2.5*l.tileSize,l.top+3.5*l.tileSize
    local function pointer(action,dx,dy)
      touch(("%s,%d,%d"):format(action,px+dx,py+dy),240,216)
    end
    local edge = math.ceil(l.tileSize*2.5)
    local npc={id="local",cellX=2,cellY=2,def={sprite="SPRITE_YOUNGSTER"}}
    world.npcs={npc}
    world.npcAtCell=function(_,x,y) if x==npc.cellX and y==npc.cellY then return npc end end
    local sample={mapFull=true,mapSnapshot={},overview=display.explorer.renderModel.overview,
      markers={{kind="trainer",x=1,y=2,actor={id="local"},state="open",battleReady=true}}}
    display.refreshPeople(sample,now+1)
    T.check(#sample.markers==1 and sample.markers[1].npc==npc and sample.markers[1].battleReady
      and sample.markers[1].x==2,"the battle badge follows the live trainer by ID")
    display.refreshPeople(display.explorer.renderModel,now+1)
    p.facing="up"
    pointer("down",10,-l.tileSize); pointer("up",2,-l.tileSize); tick()
    T.check(game.input:wasPressed("a"),"touch an adjacent local NPC to talk")
    tick()
    T.check(not game.input:wasPressed("a"),"one NPC touch never advances dialogue")
    local actor = {kind="person",npc=npc,x=2,y=2}
    npc.moving,npc.targetX,npc.targetY=true,3,2
    display.walkTo(model,70,120,false,false,actor)
    T.check(display.walk.finish and display.walk.finish.person.x==3,"aim for a walking NPC's landing")
    npc.cellX,npc.moving=3,false
    npc.cellY=3
    tick()
    T.check(display.walk.finish and display.walk.finish.dir=="right","same person can move during approach")
    p.facing="right"
    tick()
    T.check(game.input:wasPressed("a") and not display.walk.node,"confirm once after following the person")
    tick()
    display.touchGuard.pending=false
    world.npcs={}
    display.refreshPeople(display.explorer.renderModel,now+2)
    p.facing="down"
    pointer("down",3*l.tileSize,0); now=now+.31
    display.updateWalkAim(now)
    T.check(display.walk.aim and display.walk.aim.x==5 and not display.walk.node,"hold previews without moving")
    pointer("move",3*l.tileSize,l.tileSize)
    T.check(display.walk.aim.y==4 and not display.walk.focus,"precision drag adjusts instead of panning")
    pointer("up",3*l.tileSize,l.tileSize)
    T.check(display.walk.tx==5 and display.walk.ty==4 and not display.walk.aim,"release commits corrected tile")
    display.stopWalk()
    pointer("down",3*l.tileSize,0); now=now+.5
    display.updateWalkAim(now)
    pointer("cancel",3*l.tileSize,0); tick()
    T.check(not display.walk.aim and not display.walk.node and not game.input:isDown("b"),"cancel clears loupe and run")
    begin(); tick()
    touch("down,40,190",240,216)
    touch("up,40,190",240,216)
    T.check(not display.walk.node and display.explorer.view=="wild" and not display.explorer.mapFull,
      "one tap opens the guide during a walk")
    display.explorer.view,display.explorer.mapFull = nil,true
    display.syncTouchGuard(); now=now+1
    display.drawContents()
    pointer("down",edge+1,0); now=now+0.5
    pointer("move",edge-2,0); pointer("up",edge-2,0); tick()
    T.check(display.walk.tx == 5 and game.input:isDown("b"),"hold selects first tile across slight drift")
    pointer("down",l.tileSize,-2*l.tileSize)
    pointer("up",l.tileSize,-2*l.tileSize); tick()
    T.check(display.walk.ty == 1 and not game.input:isDown("b"),"short touch changes back to walking")
    pointer("down",l.tileSize,-2*l.tileSize); now=now+0.5
    pointer("up",l.tileSize,-2*l.tileSize); tick()
    T.check(display.walk.ty == 1 and game.input:isDown("b"),"hold when redirecting runs")
    pointer("tap",0,0)
    T.check(not display.walk.node and not game.input:isDown("b"),"avatar stops a run")
    pointer("down",edge+1,0); now=now+0.5; pointer("cancel",edge+1,0); tick()
    T.check(not display.walk.node and not game.input:isDown("b"),"cancelled hold stays idle")
    begin(); tick()
    p.moving,p.targetX,p.targetY = true,3,3
    pointer("down",l.tileSize,-2*l.tileSize)
    pointer("tap",l.tileSize,-2*l.tileSize)
    tick()
    display.drawContents()
    pointer("up",l.tileSize,-2*l.tileSize)
    T.check(display.walk.tx == 3 and display.walk.ty == 1,"one gesture redirects mid-step")
    p.cellX,p.moving = 3,false
    tick()
    T.check(game.input:isDown("up"),"next direction on first free frame")
    pointer("tap",0,0)
    T.check(not display.walk.node and not game.input:isDown("up"),"tap painted player to stop")
    p.cellX = 2
    begin()
    pointer("down",l.tileSize,-2*l.tileSize)
    T.check(session.touchDown.redirect,"gesture starts on an open tile")
    pointer("move",0,-2*l.tileSize)
    pointer("up",l.tileSize,-2*l.tileSize)
    T.check(not display.walk.node,"drag cannot redirect")
    pointer("down",0,0); pointer("move",18,0); tick()
    T.check(display.walk.stick and game.input:isDown("right"),"dragging player steers")
    pointer("move",30,0); tick()
    T.check(game.input:isDown("b") and game.input:isDown("right"),"far drag runs")
    pointer("move",25,0); tick()
    T.check(game.input:isDown("b") and not game.input:wasPressed("b"),"drift keeps speed")
    pointer("move",18,0); tick()
    T.check(not game.input:isDown("b") and game.input:isDown("right"),"near drag walks")
    game.input:sourcePress("b","pad")
    pointer("move",0,-18); tick()
    T.check(game.input:isDown("up") and not game.input:isDown("right") and game.input:isDown("b"),
      "change direction while holding B")
    game.input:sourceRelease("b","pad")
    pointer("move",0,0); tick()
    T.check(not game.input:isDown("up"),"return to rest")
    pointer("up",0,0); tick()
    T.check(not display.walk.stick and not game.input:wasPressed("a"),"drag never interacts")
    pointer("down",0,0); pointer("move",0,16); tick()
    pointer("cancel",0,16); tick()
    T.check(not display.walk.stick and not game.input:isDown("down"),"cancel releases direction")
    pointer("down",0,0); now=now+1; p.cellX=3; pointer("up",0,0)
    game.input:step()
    T.check(not game.input:wasPressed("a"),"do not interact after player moved")
    p.cellX=2
    game.input:sourcePress("b","pad")
    pointer("down",0,0); now=now+1; pointer("up",0,0)
    game.input:step()
    T.check(not game.input:wasPressed("a"),"do not combine hold interaction with B")
    game.input:sourceRelease("b","pad")
    pointer("down",0,0); now=now+1; pointer("up",0,0)
    game.input:step()
    T.check(game.input:wasPressed("a") and not game.input:isDown("a"),"hold and lift interacts once")
    game.input:step()
    T.check(not game.input:wasPressed("a"),"no second confirm")
    input(function() end,game,1/60)
    now = now+1
    display.drawContents()
    display.syncTouchGuard()
    begin()
    pointer("down",l.tileSize,-2*l.tileSize)
    T.check(session.touchDown.redirect,"redirect before opening menu")
    run.loader.events:emit("screen.pushed",{})
    pointer("up",l.tileSize,-2*l.tileSize)
    T.check(not display.walk.node,"menu during gesture discards the new goal")
    run.loader.events:emit("map.entered",{game=game,mapId=id})
    T.check(display.explorer.mapFull and display.explorer.mapZoom==3,"map changes preserve walking view")

    local dest = {id="ROAD",widthCells=12,heightCells=16,warpAtCell=function() end,
      isWalkable=map.isWalkable,isWalkableCell=map.isWalkableCell,cellCollision=map.cellCollision,
      stepPermitted=map.stepPermitted}
    map.connection = function(_,dir)
      if dir=="north" then return {map="ROAD",mapId="ROAD",offset=-1} end
    end
    world.connectionMap = function() return dest end
    local entry = {ox=-32,oy=-256}
    if gen==2 then entry.id,entry.image = "ROAD",{} else entry.map = dest end
    world.neighbors={entry}
    local o = model.overview
    o.drawTerrain = function() end
    display.connections.refresh(o)
    local n = o.neighbors[1]
    T.check(n.x==-2 and n.y==-16 and n.dir=="up","convert native pixel offsets to walking cells")
    local layout = {left=80,top=90,tileSize=8,innerX=0,innerY=24,innerW=240,innerH=146}
    model.walkLayout = layout
    n.painted=true
    T.check(not Walk.cell(layout,60,78,o),"empty corners never select a destination")
    o.cave=true
    T.check(not Walk.cell(layout,100,78,o),"dark cave cannot reveal a connection")
    o.cave=nil
    local walker = {id="ROAD_obj_1",cellX=5,cellY=15,def={sprite="SPRITE_YOUNGSTER"}}
    local item = {id="ROAD_obj_2",cellX=4,cellY=14,def={sprite="SPRITE_POKE_BALL"}}
    local function ghost(a) return {npc=a,map=dest,ox=entry.ox,oy=entry.oy} end
    world.ghosts={ghost(walker),ghost(item),ghost({cellX=6,cellY=12,hidden=true,def=walker.def})}
    local nearby = {overview=o,mapFull=true,mapSnapshot={},markers={}}
    display.refreshPeople(nearby,now)
    local seen={}
    for _,m in ipairs(nearby.markers) do if m.neighbor then seen[#seen+1]=m end end
    T.check(#seen==2 and seen[1].kind=="person" and seen[1].x==3 and seen[1].y==-1
      and seen[2].kind=="item" and seen[2].y==-2,"visible people and balls use the neighbor offset")
    p.cellX,p.cellY,p.moving,p.facing = 2,0,false,"up"
    local blocked = display.walkTo(model,100,78,true,true)
    T.check(not blocked or not blocked.node,"cannot route onto a live pickup")
    walker.cellX,item.removed = 6,true
    display.refreshPeople(nearby,now+1)
    local count=0
    for _,m in ipairs(nearby.markers) do
      if m.neighbor then
        T.check(m.x==4 and m.kind=="person","walker position updates without the collected ball")
        count=count+1
      end
    end
    T.eq(count,1,"only the walker remains")
    -- Region points can name a different flight spawn. Use their
    -- landmark for walking and keep normal directional input in charge.
    local data=session.game.data
    local oldMaps,oldG2,oldLandmarks=data.maps,data.gen2Maps,data.gen2Landmarks
    local oldTownMap=data.field and data.field.townMap
    local fields={
      [id]={connections={north={map="ROAD",mapId="ROAD"}}},
      ROAD={landmark=2,connections={south={map=id,mapId=id}},warps={{x=6,y=4,destMap="ROAD_GYM"}}},
      ROAD_GYM={}}
    if gen==2 then
      data.gen2Maps=fields
      data.gen2Landmarks={landmarks={PLACE={index=2}},order={[3]="PLACE"}}
    else
      data.maps=fields
      data.field.townMap={locations={ROAD={name="Road",x=2,y=6},CAVE={name="Road",x=2,y=6}}}
      T.eq(display.journeyDestination({id="CAVE",name="Road"}).id,"ROAD","shared marker selects the outdoor route")
    end
    map.widthCells,map.heightCells=o.width,o.height
    local point={id=gen==2 and "SPAWN" or "ROAD",landmark="PLACE",name="Road"}
    local target=display.journeyDestination(point)
    T.check(target and target.id=="ROAD" and target.gym.x==6,"resolve walking destination and gym")
    do
      local mod=up(display.journeyDefaults,"mod")
      local storage,stored,writes=mod.storage,nil,0
      mod.storage={
        read=function(_,_,key) if key=="journey/preferences" then return stored end end,
        write=function(_,_,key,values)
          T.eq(key,"journey/preferences","use playthrough storage")
          stored,writes=values,writes+1
          return true
        end}
      local opts=run.loader.modOptions.kanto_gear
      local mode,speed=opts.travel_mode,opts.travel_text
      opts.travel_mode,opts.travel_text="fly","read"
      local legacy=display.journeyDefaults()
      T.check(legacy.mode=="fly" and legacy.textSpeed=="read" and writes==0,
        "an older build's preferences are available without committing a draft")
      stored={mode="invalid",textSpeed=12,encounters="all",stopUncaught="yes"}
      local safe=display.journeyDefaults()
      T.check(safe.encounters=="manual" and not safe.stopUncaught,"only explicit encounter options are accepted")
      T.check(safe.mode=="walk" and safe.textSpeed=="manual","bad data cannot enable automation")
      opts.travel_mode,opts.travel_text=mode,speed
      stored=nil
      display.beginJourney(target,false)
      local t=display.walk.trip
      display.syncTouchGuard(); now=now+1
      touch("down,40,190",240,216)
      touch("40,190",240,216)
      T.check(t.menu==nil and session.touchDown.journey==t,"duplicate tap waits for release")
      touch("up,40,190",240,216)
      T.eq(t.menu,1,"mode picker owns the rail")
      for i=1,7 do display.stepJourney(game);game.input:step() end
      T.check(display.walk.trip==t and not t.job and not t.node and not game.input:isDown("up"),
        "picking pauses only automated movement")
      touch("down,40,95",240,216)
      touch("cancel,40,95",240,216)
      T.check(t.mode=="walk" and t.menu==1,"cancelled selection changes nothing")
      touch("40,95",240,216)
      T.check(t.mode=="bike" and not t.menu,"bike applies to this journey")
      touch("120,190",240,216)
      touch("120,152",240,216)
      T.eq(t.textSpeed,"fast","change dialogue speed without losing the target")
      touch("40,190",240,216)
      touch("198,68",240,216)
      T.check(not t.menu and display.walk.trip==t,"outside tap dismisses only the picker")
      T.check(opts.travel_mode==mode and opts.travel_text==speed,"travel controls leave legacy options untouched")
      T.check(stored.mode=="bike" and stored.textSpeed=="fast" and not stored.target and writes==3,
        "persist only start and changed choices, never the destination")
      mod.save:set("journey_preferences",nil)
      display.beginJourney(target,false)
      T.eq(writes,3,"same choices do not rewrite playthrough storage")
      mod.storage=storage
      T.check(display.walk.trip.mode=="bike" and display.walk.trip.textSpeed=="fast",
        "next journey inherits the last live choices")
    end
    for i=1,5 do display.stepJourney(game);game.input:step() end
    T.check(game.input:isDown("up") and display.walk.trip.expected.to=="ROAD","travel follows native exit")
    game.input:sourcePress("left","physical")
    display.stepJourney(game)
    T.check(not display.walk.trip and not game.input:isDown("up") and game.input:isDown("left"),
      "manual steering cancels the destination and releases only our button")
    game.input:sourceRelease("left","physical")
    game.input:step()
    data.maps,data.gen2Maps,data.gen2Landmarks=oldMaps,oldG2,oldLandmarks
    if data.field then data.field.townMap=oldTownMap end
    local function leave()
      display.walkTo(model,100,78)
      tick()
      T.check(game.input:isDown("up") and display.walk.ty==-2,"route starts with a seam step")
    end
    leave()
    run.loader.events:emit("map.entered",{game=game,mapId="ROAD",via="warp",fromMapId=id})
    T.check(not display.walk.node and not game.input:isDown("up"),"same destination via warp cancels")
    session.mapId = id
    leave()
    world.map=dest
    run.loader.events:emit("map.entered",{game=game,mapId="ROAD",via="connection",fromMapId=id})
    p.cellX,p.cellY,p.moving,p.targetX,p.targetY = 4,16,true,4,15
    tick()
    T.check(display.walk.tx==4 and display.walk.ty==14,"translate both axes before the first landing")
    p.cellY,p.moving=15,false
    tick()
    T.check(game.input:isDown("up"),"resume with live terrain")
    p.cellY=14
    tick()
    T.check(not display.walk.node and not game.input:isDown("up"),"stop at the tapped cell")

    session.mapId,world.map,session.localMap = id,map,o
    p.cellX,p.cellY,p.moving = 2,0,false
    display.syncTouchGuard()
    now=now+1
    local down={epoch=display.touchGuard.epoch,localMap={overview=o,dir="up",onPlayer=true}}
    display.walk.stick,session.touchDown = down,down
    tick()
    world.map=dest
    run.loader.events:emit("map.entered",{game=game,mapId="ROAD",via="connection",fromMapId=id})
    display.syncTouchGuard()
    p.cellX,p.cellY = 4,15
    tick()
    T.check(display.walk.stick and game.input:isDown("up"),"stick survives a connection while held")
    touch("up,120,70",240,216)
    tick()
    T.check(not display.walk.stick and not game.input:isDown("up"),"lift releases on the new map")
  end
end

if gen == 3 then
  _G.KANTO_GEAR_RENDER_CAPTURE = test
  dofile(path .. "/tests/gen3_fixture.lua")
else
  local run = T.sdk.loadMod(path,{generation=gen,data=T.fixtures.fresh()})
  local world = {isOverworld=true,map={id="PALLET_TOWN",def={}},player={facing="down"}}
  local game = {data=run.data,world=world,overworld=world,generation=gen,
    save={generation=gen,player={name="RED",id=7,map="PALLET_TOWN"},
      party={},inventory={},boxes={},pokedex={seen={},caught={}}},
    stack={states={world},top=function(self) return self.states[#self.states] end}}
  run.loader.modOptions.kanto_gear={theme_v3="hgss",ui_motion=false,display_mode="combined"}
  run.loader.events:emit("game.ready",{game=game})
  local display = up(hook(run,"input.step"),"displayRuntime")
  local mod = up(display.localMapPosition,"mod")
  mod.world = require(gen==2 and "src.world.gen2.WorldAPI" or "src.world.WorldAPI").new(game,"kanto_gear")
  mod.world.availableFieldActions=function() return {} end
  test(run,display,game)
  T.eq(#run.errors,0,"no error in walk hooks")
  run.release()
  T.finish("Explorer walking")
end
