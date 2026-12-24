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
  R.wants=function(k) return k=="map.entered" or k=="script.started" or k=="screen.pushed"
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
  local function start(selection)
    local dest=display.journeyDestination({id=maps.EM_FORTREE_CITY.regionMapSectionId,name="Fortree"})
    T.check(dest and dest.gym and dest.id=="EM_FORTREE_CITY","resolve gym from region section")
    display.beginJourney(dest,true,selection)
  end

  -- Exercise the same native field actions through a plain Explorer tap.
  -- No travel options, synthetic movement, bag changes or script confirmations.
  do
    local mon=a.session.party[1]
    local oldMoves=mon.moves
    local store=a:flagStore()
    local function route(id,sx,sy,tx,ty,action)
      place(id,sx,sy)
      Map._def=maps[id]
      local model={mapFull=true,snap=true,overview={mapId=id,width=maps[id].width,height=maps[id].height},
        walkLayout={left=100-tx*10,top=100-ty*10,tileSize=10,innerX=0,innerY=0,innerW=240,innerH=216}}
      if action then
        mon.moves={action}
        a.Flags.setFlag(store,nil,a.FieldMoves.badgeFlag(action),true)
        local treeOrRock=display.gen3Field.Objects.at(sx+1,sy)
        local direct=display.walkTo(model,95,105,true,true,{npc=treeOrRock,x=sx+1,y=sy})
        T.check(direct and direct.node and direct.node.next.action==action and not direct.node.next.next,
          "the obstacle marker requests a field move instead of a conversation "..id)
      end
      local aim=display.walkTo(model,105,105,true,true)
      T.check(aim.node and aim.node.next.action==action and not display.walk.node,"preview does not act "..id)
      display.walkTo(model,105,105)
      T.check(display.walk.node and not display.walk.trip,"direct path without a travel menu "..id)
      local first=display.walk.node.next
      if not action then
        T.check(first.x==tx and not first.next and not display.walk.enter(tx,ty,sx,sy,"right",p.currentElevation),
          "one native westbound jump, no reverse climb")
      end
      for i=1,600 do
        now=now+1/60
        display.stepWalk(game)
        game.input:step()
        updateField()
        if not display.walk.node then break end
      end
      T.check(p.cellX==tx and p.cellY==ty and not p.moving and not display.walk.node,
        "reach the tile beyond the obstacle "..id)
    end
    route("EM_LILYCOVE_CITY",50,15,48,15)
    route("EM_ROUTE104",34,22,36,22,"CUT")
    route("EM_RUSTURF_TUNNEL",23,5,25,5,"ROCK_SMASH")
    mon.moves=oldMoves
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
  local function event(x,y)
    for _,entry in ipairs(run.loader.hooks.chains["render.compose"]) do
      if entry.owner=="kanto_gear" then
        local touch=up(entry.callback,"touchEvent")
        touch(x..","..y,240,216)
        return
      end
    end
  end
  display.syncTouchGuard(); now=now+1
  event(120,190)
  T.eq(display.walk.trip.menu,2,"open the speed picker during ordinary field text")
  event(120,152)
  T.eq(display.walk.trip.textSpeed,"fast","speed changes on the current text page")
  event(120,190)
  display.stepJourney(game);game.input:step()
  T.check(not game.input:wasPressed("a"),"picker pauses automatic A")
  event(45,126)
  T.check(not display.walk.trip.menu,"dismiss without advancing the page")
  game.input:step()
  T.check(not game.input:wasPressed("a"),"dismissal does not send game input")
  display.stepJourney(game);game.input:step()
  T.check(game.input:wasPressed("a"),"resume with the selected speed")
  game.input:step()
  text.choice=true
  T.check(not display.journeyDialogue("textbox",text),"choices own their entire touch surface")
  display.stepJourney(game);game.input:step()
  T.check(not game.input:wasPressed("a"),"never confirm a generic dialogue choice")
  stack[2]=nil
  display.endJourney()
  -- Use the host's map, badges, bag and flight sequence. Only image
  -- loading and the virtual filesystem need stand-ins in the CLI.
  place("EM_MAUVILLE_CITY",15,9)
  Map._def=maps.EM_MAUVILLE_CITY
  local kit=require("src.ui.game3.rse.scene_kit")
  kit.loadLua=function(file) return dofile((file:gsub("^data/generated/gba",os.getenv("POKEPORT_GBA_CACHE")))) end
  kit.image=function() return {getDimensions=function() return 256,160 end} end
  love.graphics.newQuad=function() return {} end
  local road=display.journeyDestination({id=maps.EM_ROUTE118.regionMapSectionId,name="Road"})
  display.beginJourney(road,false,{mode="bike",textSpeed="fast"})
  walk(12)
  T.check(not p.biking,"never borrow an unowned bike")
  display.endJourney()
  game.input:step()
  place("EM_MAUVILLE_CITY",15,9)
  display.gen3Field.Bag.add(a.session.bag,"MACH_BIKE",1)
  display.beginJourney({id="EM_MAUVILLE_CITY",name="Road",point={kind="cell",x=27,y=9}})
  local speeds = {}
  for i=1,42 do
    walk(1)
    if p.moving and p.progress==0 then speeds[#speeds+1]=p.stepFrames end
  end
  T.same({speeds[1],speeds[2],speeds[3]}, {16,8,4}, "Mach Bike gains native speed across consecutive tiles")
  T.check(p.biking,"use owned bike on a long stretch")
  T.eq(walk(65),"ARRIVED","coast to the selected tile without a slow walking approach")
  T.check(p.cellX==27 and p.cellY==9 and not p.moving and not p.biking,"no overshoot after full speed")
  place("EM_MAUVILLE_CITY",15,9)
  display.beginJourney(road)
  walk(42)
  local trip=display.walk.trip
  local function pick(column,index)
    display.chooseJourney(trip,column)
    display.chooseJourney(trip,column,index)
  end
  pick(1,1)
  walk(32)
  T.check(not p.biking and display.walk.trip==trip,"switch to walking at the next safe step")
  pick(1,2)
  walk(42)
  T.check(p.biking and display.walk.trip==trip,"ride again on the same road")
  T.eq(walk(850),"ARRIVED","reach next map on bike route")
  T.check(not p.biking,"dismount before the map seam")
  place("EM_MAUVILLE_CITY",15,9)
  Map._def=maps.EM_MAUVILLE_CITY
  local store=a:flagStore()
  a.session.party[1].moves={"FLY"}
  a.Flags.setFlag(store,nil,a.FieldMoves.badgeFlag("FLY"),true)
  local visited=require("src.core.game3.constants").active(a.session):flag("FLAG_VISITED_OLDALE_TOWN")
  a.Flags.setFlag(store,nil,visited,true)
  local route=display.journeyDestination({id=maps.EM_ROUTE101.regionMapSectionId,name="Route 101"})
  display.beginJourney(road,false,{mode="both",textSpeed="fast"})
  display.endJourney()
  session.page="MAP"
  display.openDeparture(route)
  event(134,196)
  T.check(not display.walk.trip,"the gesture opening the panel cannot also start it")
  for _,entry in ipairs(run.loader.hooks.chains["input.step"]) do
    if entry.owner=="kanto_gear" then entry.callback(function() end,game,1/60) end
  end
  display.syncTouchGuard(); now=now+1
  local draft=display.prepareTravelPreview()
  T.check(draft and draft.mode=="both" and draft.textSpeed=="fast","preselect saved flight and dialogue")
  for i=1,120 do display.stepJourney(game);game.input:step() end
  T.check(not F.locked and not display.walk.trip and not p.biking,"no auto-departure even with Fly available")
  event(52,64); event(45,133)
  T.check(draft.mode=="walk" and draft.textSpeed=="manual","override flight before the first tick")
  T.check(draft.encounters=="manual" and not draft.stopUncaught,"encounter automation is opt-in")
  event(120,165);event(170,100);event(120,128)
  T.check(draft.encounters=="both" and draft.stopUncaught and display.journeyDefaults().encounters=="manual",
    "editing the encounter draft does not spend or persist anything")
  event(134,196)
  T.check(display.walk.trip.encounters=="both" and display.journeyDefaults().stopUncaught,
    "departure saves encounter choices")
  for _,entry in ipairs(run.loader.hooks.chains["input.step"]) do
    if entry.owner=="kanto_gear" then entry.callback(function() end,game,1/60) end
  end
  display.syncTouchGuard(); now=now+1
  event(195,190);event(175,88);event(120,147);event(45,88)
  T.check(display.walk.trip.encounters=="manual" and not display.journeyDefaults().stopUncaught,
    "change encounter choices on the road")
  T.check(display.walk.trip and display.walk.trip.mode=="walk" and display.walk.trip.textSpeed=="manual",
    "confirmed walking and text choices reach the trip")
  T.check(display.journeyDefaults().mode=="walk" and display.journeyDefaults().textSpeed=="manual",
    "Start remembers the new choices")
  walk(12)
  T.check(not F.locked and not p.biking,"owned shortcuts stay off for walkers")
  display.endJourney()
  game.input:step()
  place("EM_MAUVILLE_CITY",15,9)
  local before=#seen
  display.beginJourney(route)
  trip=display.walk.trip
  walk(28)
  pick(1,4)
  for i=1,1000 do
    now=now+1/60
    display.stepJourney(game)
    if not display.walk.trip then break end
    game.input:step()
    updateField()
  end
  T.eq(seen[before+1],"EM_OLDALE_TOWN","fly to the unlocked town near the destination")
  T.eq(seen[before+2],"EM_ROUTE101","resume walking after landing")
  T.eq(display.walk.message,"ARRIVED","end on the correct road")
  T.eq(display.journeyDefaults().mode,"both","retain a mode changed on the road")
  seen={}
  place("EM_MAUVILLE_CITY",35,9)
  -- A late-game party with the bridge open, previous trainers defeated
  -- and random wild encounters stubbed. Keep native Surf, dialogue, scripts and movement.
  store=a:flagStore()
  a.session.party[1].moves={"SURF"}
  require("src.core.game3.encounters").onStep=function() end
  a.Flags.setFlag(store,nil,a.FieldMoves.badgeFlag("SURF"),true)
  for i=1,850 do a.Flags.setFlag(store,nil,a.Flags.trainerFlagId(i),true) end
  do
    local function hook(name)
      for _,entry in ipairs(run.loader.hooks.chains[name]) do
        if entry.owner=="kanto_gear" then return entry.callback end
      end
    end
    local touch=up(hook("render.compose"),"touchEvent")
    local input=hook("input.step")
    local function tick()
      now=now+1/60
      input(function() end,game,1/60)
      game.input:step()
      updateField()
    end
    -- Pan north from Mauville past both breakable rocks. Keep the actual
    -- neighbor objects, directional input, crossing and live field action.
    do
      local from,to="EM_MAUVILLE_CITY","EM_ROUTE111"
      local ghosts=require("src.core.game3.ghosts")
      local renderer=display.gen3Map
      local function canvas()
        return {width=maps[from].width,height=maps[from].height,prepare=function() return true end,
          draw=function() end,release=function() end,new=canvas}
      end
      place(from,15,9)
      Map._def=maps[from]
      display.gen3Map=canvas()
      display.clearExplorerSnapshot()
      for i=1,20 do tick() end
      local events=a.Space.bundle.events[to]
      ghosts._pools[to]=O.spawnFromDefs(events.objects or events.objectEvents,maps[to],to)
      display.drawContents()
      display.syncTouchGuard()
      now=now+1
      local function pointer(key,x,y)
        now=now+.04
        touch(("%s,%d,%d"):format(key,x,y),240,216)
        display.drawContents()
      end
      for i=1,4 do
        pointer("down",165,55)
        pointer("move",165,155)
        pointer("up",165,155)
      end
      local view=display.explorer.renderModel
      local edge
      for _,n in ipairs(view.overview.neighbors) do if n.id==to then edge=n end end
      T.check(edge.painted and display.walk.focus,"the swipe reveals Route 111")
      local l=view.walkLayout
      local x,y=l.left+(edge.x+18.5)*l.tileSize,l.top+(edge.y+99.5)*l.tileSize
      local function tap()
        pointer("down",x,y)
        pointer("up",x,y)
        T.check(display.walk.search and display.walk.focus,"do not recenter during the budgeted search")
        for i=1,2400 do
          tick()
          if not display.walk.node then break end
        end
      end
      tap()
      T.check(display.walk.message=="NEED ROCK SMASH" and display.walk.focus and p.cellX==15 and p.cellY==9,
        "explain the missing move and keep the panned view")
      display.drawContents()
      T.eq(display.explorer.renderModel.walkLayout.top,l.top,"the same screen position still addresses the target")
      a.session.party[1].moves={"SURF","ROCK_SMASH"}
      a.Flags.setFlag(store,nil,a.FieldMoves.badgeFlag("ROCK_SMASH"),true)
      tap()
      T.check(session.mapId==to and p.cellX==18 and p.cellY==99 and not p.moving
        and not display.walk.focus and not display.walk.node and not display.walk.message,
        "the same tap crosses the border and reaches the far side of the rocks")
      display.clearExplorerSnapshot()
      display.gen3Map=renderer
      store=a:flagStore()
      a.session.party[1].moves={"SURF"}
      seen={}
    end
    -- Stand beside the Winstrate house and tap the painted map. Only
    -- the terrain canvas is a stand-in. Keep the native player and bike.
    local renderer,zoom=display.gen3Map,display.explorer.mapZoom
    local id="EM_ROUTE111"
    place(id,21,114)
    Map._def,p.facing=maps[id],"left"
    display.gen3Map={prepare=function() return true end,width=maps[id].width,height=maps[id].height,
      draw=function() end}
    display.explorer.mapZoom=3
    local function mount(item)
      T.check(display.gen3Field.ItemUse.useBike(a.session,item),"native bike toggle "..item)
    end
    do
      local function tap(x,y)
        display.syncTouchGuard()
        now=now+.5
        touch(("down,%d,%d"):format(x,y),240,216)
        now=now+.06
        touch(("up,%d,%d"):format(x,y),240,216)
        display.drawContents()
      end
      local function target(y)
        local l=display.explorer.renderModel.walkLayout
        tap(l.left+21.5*l.tileSize,l.top+(y+.5)*l.tileSize)
      end
      local function arrive(y)
        for i=1,240 do
          tick()
          if not display.walk.node then break end
        end
        T.check(p.cellX==21 and p.cellY==y and not p.moving,"land exactly on the tapped tile")
        display.drawContents()
      end
      display.clearExplorerSnapshot()
      for i=1,20 do tick() end
      display.drawContents()
      local options=display.explorerControls()
      local travel=display.journeyDefaults()
      T.check(options.mode=="walk" and options.textSpeed=="manual" and not options.open,
        "Explorer starts with safe defaults independent of Travel")
      tap(19,37)
      T.check(options.open and not display.walk.node,"the location icon opens the controls without moving")
      tap(199,190);tap(170,86);tap(120,145)
      T.check(options.encounters=="flee" and options.stopUncaught and options.menu==3,
        "select automatic escape with the uncaught species exception")
      T.check(display.journeyDefaults().encounters=="manual" and not display.journeyDefaults().stopUncaught,
        "Explorer cannot enable automatic escape in Travel")
      tap(45,191); tap(45,125); tap(120,191); tap(120,150)
      T.check(options.mode=="run" and options.textSpeed=="fast" and not options.menu,"pick running and fast text")
      target(113)
      tick()
      T.check(display.walk.node and not options.open and game.input:isDown("b"),"first map tap immediately runs even one tile")
      arrive(113)
      display.walk.options=nil
      options=display.explorerControls()
      T.check(options.mode=="run" and options.textSpeed=="fast" and not options.open,"reload just the Explorer choices")
      T.check(options.encounters=="flee" and options.stopUncaught,"reload the Explorer encounter policy")
      tap(19,37);tap(197,191);tap(120,145);tap(44,88);tap(19,37)
      T.check(not options.open and options.encounters=="manual" and not options.stopUncaught,
        "turn automation back off")
      target(109)
      local stack=session.game.stack.states
      local box={isTextBox=true,done=true}
      stack[2]=box
      run.loader.events:emit("script.started",{})
      run.loader.events:emit("screen.pushed",{state=box})
      local function textTick()
        display.stepWalk(game)
        game.input:step()
        return game.input:wasPressed("a")
      end
      T.check(textTick(),"advance an incoming call before the first step")
      box.choice=true;now=now+1
      T.check(not textTick(),"never accept a choice")
      box.choice=nil
      display.syncTouchGuard(); now=now+1
      event(120,190); event(120,124)
      T.check(options.textSpeed=="read" and not textTick(),"read along starts a fresh delay")
      now=now+2.1
      T.check(textTick(),"read along advances after the same delay as Travel")
      event(120,190)
      T.check(options.menu==2,"open the text picker during the call")
      stack[2]=nil;game.input:step()
      for i=1,8 do tick() end
      T.check(not options.menu,"physical dismissal does not leave an invisible picker")
      T.check(display.walk.node and display.walk.ty==109,"resume the same target after the call")
      display.drawContents()
      tap(40,37); tap(45,191); tap(45,150)
      T.check(options.mode=="bike" and display.walk.ty==109,"change mode in motion without cancelling")
      arrive(109)
      T.check(p.biking and display.journeyDefaults().mode==travel.mode and display.journeyDefaults().textSpeed==travel.textSpeed,
        "ride an owned bike without changing the saved flight or text mode")
      tap(45,191); tap(45,95);target(110);arrive(110)
      T.check(not p.biking,"selecting walking dismounts at the next safe opportunity")
      tap(20,37); tap(45,191); tap(45,150);target(111);arrive(111)
      T.check(p.biking,"one tile also accepts the bike")
      tap(20,37); tap(45,191); tap(45,95);tap(120,191);tap(120,95)
      target(114);arrive(114)
      T.check(not p.biking and options.textSpeed=="manual","walk back with manual text")
      display.clearExplorerSnapshot()
      now=now+1
    end
    mount("MACH_BIKE")
    for frame=1,20 do tick() end
    -- Route 111 has four family battles behind a single visible actor.
    local flag=a.Flags.trainerFlagId(292)
    a.Flags.setFlag(store,nil,flag,false)
    display.clearExplorerSnapshot()
    display.drawContents()
    local badges=0
    for _,marker in ipairs(display.explorer.renderModel.markers) do
      if marker.battleReady then
        badges=badges+1
        T.check(marker.npc==O.find(1),"mark the live Winstrate actor, never a duplicate guide portrait")
      end
    end
    T.eq(badges,1,"only the outstanding battle is marked")
    local edge={id=id}
    T.check(not display.neighborTrainer(edge,1) and not edge.trainers,"do not load unseen terrain for badges")
    edge.painted=true
    T.check(display.neighborTrainer(edge,1) and not display.neighborTrainer(edge,5),
      "a painted neighbor distinguishes open and completed trainers by its own actor IDs")
    opts.info_level="vanilla"
    display.clearExplorerSnapshot()
    display.drawContents()
    T.check(not display.neighborTrainer(edge,1),"cached neighbor badges respect the current spoiler policy")
    for _,marker in ipairs(display.explorer.renderModel.markers) do
      T.check(not marker.battleReady,"vanilla does not reveal trainers")
    end
    opts.info_level="spoiler"
    a.Flags.setFlag(store,nil,flag,true)
    display.clearExplorerSnapshot()
    display.drawContents()
    local l=display.explorer.renderModel.walkLayout
    local x,y=math.floor(l.left+21.5*l.tileSize),math.floor(l.top+109.5*l.tileSize)
    display.syncTouchGuard()
    now=now+1
    touch(("down,%d,%d"):format(x,y),240,216)
    now=now+.07
    touch(("up,%d,%d"):format(x,y),240,216)
    T.check(display.walk.node and not display.walk.trip,"stationary rider accepts a Route 111 map tap")
    for frame=1,110 do tick() end
    T.check(p.cellX==21 and p.cellY==109 and p.biking and not p.moving,"stop on the tapped tile, still mounted")
    -- Drive the actual Explorer touch and input hooks through Field.interact.
    -- Capture the script at the VM boundary so the test cannot enter dialogue.
    do
      local space=a.Space
      local active,start,calls=space.active,space.startScript,0
      space.active=true
      local sign=display.travelTargets.readableAt(16,114)
      space.startScript=function(key,lid)
        T.check(key==sign.script and not lid,"read the sign, not an adjacent NPC")
        calls=calls+1
        return true
      end
      for pass=1,2 do
        display.clearExplorerSnapshot()
        display.drawContents()
        local view=display.explorer.renderModel
        local layout=view.walkLayout
        view.canScan=true
        view.markers[#view.markers+1]={kind="person",x=15,y=114,npc={}}
        local sx=math.floor(layout.left+16.5*layout.tileSize)
        local sy=math.floor(layout.top+114.5*layout.tileSize)
        display.syncTouchGuard()
        now=now+1
        touch(("down,%d,%d"):format(sx,sy),240,216)
        now=now+.07
        touch(("up,%d,%d"):format(sx,sy),240,216)
        T.check(display.walk.finish and display.walk.finish.read,"exact sign beats the scan and nearby NPC hit regions")
        for frame=1,360 do
          tick()
          if not display.walk.node then break end
        end
        for frame=1,5 do tick() end
        T.eq(calls,pass,"read from the bike on approach and again while adjacent, once per tap")
      end
      space.active,space.startScript=active,start
    end
    display.clearExplorerSnapshot()
    display.gen3Map,display.explorer.mapZoom=renderer,zoom
    id="EM_MAUVILLE_CITY"
    local model={mapFull=true,overview={mapId=id,width=maps[id].width,height=maps[id].height},
      walkLayout={tileSize=10,innerX=0,innerY=0,innerW=240,innerH=216}}
    local function target(tx,ty)
      model.walkLayout.left,model.walkLayout.top=100-tx*10,100-ty*10
      display.walkTo(model,105,105,true)
    end
    place(id,15,9)
    Map._def=maps[id]
    target(25,15)
    local fastTurn=false
    for frame=1,180 do
      tick()
      if p.facing=="down" and p.moving and p.stepFrames==4 then fastTurn=true end
    end
    T.check(fastTurn and p.cellX==25 and p.cellY==15 and not p.moving,"keep Mach speed through a clear bend")
    place(id,15,9)
    target(27,9)
    for frame=1,32 do tick() end
    T.check(p.moving and p.stepFrames==4 and not game.input:isDown("b"),"Explorer pedals without a run hold")
    target(18,9)
    for frame=1,150 do tick() end
    T.check(not display.walk.node and p.cellX==18 and p.cellY==9 and not p.moving,
      "short redirect survives native coasting")
    mount("MACH_BIKE")
    place(id,35,9)
  end
  a.Flags.setFlag(store,nil,890,true) -- Team Aqua has left Route 119.
  a.Flags.setVar(store,nil,16498,1) -- Rival battle already completed.
  display.gen3Field.Bag.add(a.session.bag,"DEVON_SCOPE",1)
  start({mode="walk",textSpeed="fast"})
  T.eq(walk(12500),"ARRIVED","native route including a bridge, Surf and the Scope")
  T.eq(table.concat(seen,","),"EM_ROUTE118,EM_ROUTE119,EM_FORTREE_CITY","no detour or unintended warp")
  T.check(p.cellX==22 and p.cellY==12 and not p.moving,"stop outside the gym")
  -- Start at the western shore of Mossdeep with the story passage open.
  -- Both westbound ledges are necessary to reach the lower town from the sea.
  place("EM_MOSSDEEP_CITY",0,26)
  Map._def=maps.EM_MOSSDEEP_CITY
  store=a:flagStore()
  a.Flags.setFlag(store,nil,112,true) -- Team Aqua has escaped in the submarine.
  a.Flags.setFlag(store,nil,852,true) -- The grunts have left Lilycove.
  seen={}
  do
    local o={mapId=session.mapId,width=80,height=40,drawTerrain=true}
    display.connections.refresh(o)
    local west
    for _,edge in ipairs(o.neighbors) do if edge.id=="EM_ROUTE124" then west=edge end end
    local model={mapFull=true,snap=true,overview=o,walkLayout={
      left=100,top=-160,tileSize=10,innerX=0,innerY=0,innerW=240,innerH=216}}
    display.walkTo(model,95,105)
    T.check(not display.walk.node and not display.walk.trip,"unpainted water is not a target")
    west.painted=true
    a.session.party[1].moves={}
    display.walkTo(model,105,115)
    T.eq(display.walk.message,"NEED SURF","water at the player's feet does not snap back to land")
    a.session.party[1].moves={"SURF"}
    model.walkLayout.left=200
    local aim=display.walkTo(model,45,105,true,true)
    T.check(aim and (aim.node or aim.job) and not display.walk.node and not display.walk.trip,
      "aiming offshore cannot start Surf")
    display.walkTo(model,45,105)
    T.check(display.walk.node and not display.walk.trip and not display.walk.message,
      "Explorer starts with no Travel controls or stale Surf warning")
    local interrupted=false
    for i=1,2000 do
      now=now+1/60
      display.stepWalk(game)
      game.input:step()
      updateField()
      if not interrupted and session.mapId=="EM_ROUTE124" and p.cellX==74 and not p.moving then
        interrupted=true
        F.lock("test-wipe")
        display.stepWalk(game)
        T.check(display.walk.paused and not game.input:isDown("left"),"wild wipe precedes battle.started")
        local bridge=require("src.core.game3.battle_bridge")
        T.check(bridge.startWild(rt._mod,game,{species=129,level=5},{fade=false}),"start a native wild encounter")
        game.input:sourcePress("up","battle")
        display.stepWalk(game)
        game.input:sourceRelease("up","battle")
        T.check(display.walk.paused and display.walk.paused.phase=="battle",
          "battle input before the first snapshot leaves the route intact")
        bridge.finishPending("run")
        for frame=1,8 do display.stepWalk(game) end
        T.check(display.walk.paused and display.walk.paused.phase=="return"
          and not display.walk.node and not game.input:isDown("left"),"wait for the field to unlock")
        F.unlock("test-wipe")
      end
      if not display.walk.node and not display.walk.paused then break end
    end
    T.check(interrupted,"crossing includes an encounter after the map boundary")
    T.check(not display.walk.node and not game.input:isDown("left"),"Explorer stops after the crossing")
    T.check(session.mapId=="EM_ROUTE124" and p.surfing and p.cellX==64 and p.cellY==66,
      "exact offshore target uses both neighbor offsets")
    T.eq(display.journeyDefaults().textSpeed,"fast","Explorer preserves the navigator preference")
  end
  local house="EM_LILYCOVE_CITY_HOUSE3"
  display.beginJourney({id=house,name="House",point={kind="cell",x=3,y=5}},false,
    {mode="walk",textSpeed="fast"})
  local jumps,airborne,checked=0,false,false
  for i=1,5200 do
    now=now+1/60
    display.stepJourney(game)
    local t=display.walk.trip
    if not t then break end
    local n=t.node
    local step=n and n.next
    if not checked and step and n.x-step.x==2 then
      checked=true
      T.check(not t.enter(step.x,step.y,n.x,n.y,"right",p.currentElevation),
        "cannot climb a westbound ledge in reverse")
      -- A walker reserved the landing since the search. Revalidate it
      -- against the actual object collision layer before issuing input.
      local npc=O.find(O.listActive()[1])
      local moving,x,y,z=npc.moving,npc.targetX,npc.targetY,npc.currentElevation
      npc.moving,npc.targetX,npc.targetY,npc.currentElevation=true,step.x,step.y,0
      T.check(not t.enter(n.x,n.y,step.x,step.y,step.dir,p.currentElevation),
        "an incoming NPC blocks the landing")
      npc.moving,npc.targetX,npc.targetY,npc.currentElevation=moving,x,y,z
    end
    game.input:step()
    updateField()
    -- Surf also uses a jump animation, but covers only one tile.
    if p.jumping and not airborne and p.cellX-p.targetX==2 then jumps=jumps+1 end
    airborne=p.jumping
  end
  T.eq(display.walk.message,"ARRIVED","reach a precise indoor destination beyond ledges")
  T.eq(table.concat(seen,","),"EM_ROUTE124,EM_LILYCOVE_CITY,"..house,"surf west and use the correct door")
  T.check(checked and jumps==2 and p.cellX==3 and p.cellY==5,"two native jumps and a precise landing")
  -- A detached preview can cross a door without moving the live player.
  -- Mock texture uploads only. Use native layouts, events and transitions.
  local tiles=require("src.core.game3.tileset_native")
  tiles.get=function() return {image={}} end
  tiles.hasMid=function() return true end
  tiles.slotFor=function(_,mid) return mid end
  tiles.quad=function() return {} end
  love.graphics.newSpriteBatch=function() local function noop() end;return {add=noop,flush=noop,release=noop} end
  place("EM_OLDALE_TOWN",9,14)
  session.page="MAP"
  opts.info_level="enhanced"
  local point={id=maps.EM_OLDALE_TOWN.regionMapSectionId,name="OLDALE TOWN"}
  local town=display.journeyDestination(point)
  T.check(town.detail and not display.travelTargets.allowed("EM_OLDALE_TOWN_HOUSE1"),
    "visiting a town does not reveal the interiors")
  local targets=display.travelTargets
  local atlas=display.travelAtlas()
  local function count(id,kind)
    local n=0
    for _,m in ipairs(targets.markers(atlas,id)) do
      if m.kind==kind or kind=="trainer" and m.trainer then n=n+1 end
    end
    return n
  end
  T.check(count("EM_ROUTE104","item")>0 and count("EM_ROUTE104","trainer")>0,"test map has items and trainers")
  session.discoveryPolicy.trainers,session.discoveryPolicy.items=false,false
  T.check(count("EM_ROUTE104","item")==0 and count("EM_ROUTE104","trainer")==0,"respect custom marker settings")
  session.discoveryPolicy.trainers,session.discoveryPolicy.items=true,true
  local cave="EM_GRANITE_CAVE_B1F"
  local policy=session.discoveryPolicy
  policy.unvisited_maps,policy.stamp_totals,policy.hidden_items=true,true,true
  T.check(targets.allowed("EM_OLDALE_TOWN_HOUSE1") and not targets.allowed(cave),
    "custom item and completion options never lift cave darkness")
  opts.info_level="spoiler"
  T.check(targets.allowed(cave),"full spoilers allow the cave")
  opts.info_level="enhanced"
  T.check(not targets.allowed(cave),"enhanced keeps remote caves dark")
  local theme=up(display.drawContents,"THEME").hgss
  local guard={allow=function()return true end,epoch=1}
  local function pointer(event,x,y) display.travelPointer(event,x,y,guard) end
  local function view()
    local v=display.prepareTravelPreview()
    T.check(v and v.overview,"remote overview built")
    theme:travelDetail(v)
    return v
  end
  local function hit(v,x,y)
    pointer("tap",v.frame.left+v.size*(x+.5),v.frame.top+v.size*(y+.5))
  end
  display.openTravelPreview(town)
  local v=view()
  pointer("down",120,50); pointer("move",120,150); pointer("up",120,150)
  v=view()
  T.check(v.focus and not v.point,"drag pans without selecting a field")
  hit(v,5,7)
  T.check(display.travelPreview==v and not v.point and v.hint,"locked interiors cannot be opened")
  opts.info_level="spoiler"
  town=display.journeyDestination(point)
  display.openTravelPreview(town)
  v=view()
  v.focus={x=6,y=7}
  v=view()
  hit(v,5,7)
  v=view()
  T.eq(v.id,"EM_OLDALE_TOWN_HOUSE1","open a house from its doorway")
  T.eq(session.mapId,town.id,"preview keeps live world in place")
  hit(v,3,8)
  v=view()
  T.check(v.id==town.id and v.focus.y==7,"walking out restores the previous camera")
  hit(v,5,7)
  v=view()
  hit(v,6,4)
  T.check(v.point and v.point.key==1,"select the indoor actor by local ID")
  local script=v.point.script
  pointer("tap",132,196)
  T.check(display.travelPreview.previous==v and not display.walk.trip,"person destination waits for Start")
  pointer("tap",168,94)
  pointer("tap",45,133)
  pointer("tap",40,196)
  T.check(display.journeyDefaults().mode=="walk" and display.journeyDefaults().textSpeed=="fast",
    "back from an edited draft leaves the last trip intact")
  T.check(display.travelPreview==v and v.point.script==script,"back keeps the exact indoor target")
  pointer("tap",132,196)
  pointer("tap",132,196)
  T.check(not display.travelPreview and display.walk.trip,"confirm releases preview and starts travel")
  trip=display.walk.trip
  pick(2,1)
  pick(2,3)
  local presses=0
  for i=1,1200 do
    now=now+1/60
    display.stepJourney(game)
    game.input:step()
    if game.input:wasPressed("a") then
      T.check(not display.walk.trip,"stop auto text before the very first A")
      presses=presses+1
    end
    updateField()
    if presses>0 and a.Message.isWaiting() then break end
  end
  T.eq(presses,1,"only the initial interaction is automatic")
  T.eq(a.Space.vm._scriptKey,script,"the selected person still owns the open conversation")
end
dofile(path.."/tests/gen3_fixture.lua")
