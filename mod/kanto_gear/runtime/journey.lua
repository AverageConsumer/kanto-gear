return function(assist,compat,display,mod,screenState,session,THEME,textTouch,locationEntry,dialogueChoice,canFly,flyTargets)
  local Journey=assert(load(mod:read("features/journey.lua"),"@kanto_gear/features/journey.lua"))()
  local plan=assert(load(mod:read("runtime/journey_field.lua"),"@kanto_gear/runtime/journey_field.lua"))()(
    Journey,compat,display,session,THEME)
  local transport=assert(load(mod:read("runtime/journey_transport.lua"),
    "@kanto_gear/runtime/journey_transport.lua"))()(Journey,display,session,compat,mod,canFly,flyTargets)
  local walk,field=display.walk,display.walkField
  assert(load(mod:read("runtime/journey_encounters.lua"),"@kanto_gear/runtime/journey_encounters.lua"))()(
    display,compat,session,mod,assist)
  local atlas
  display.travelTargets=assert(load(mod:read("runtime/travel_targets.lua"),
    "@kanto_gear/runtime/travel_targets.lua"))()(display,compat,session,assist)
  function display.travelAtlas() return atlas end
  local function translate(key) return THEME:translate(key) end
  local reasons={MISSING="TARGET UNAVAILABLE",CUT="NEED CUT",SURF="NEED SURF",ROCK_SMASH="NEED ROCK SMASH",
    FLASH="NEED FLASH",["NEED SPACE"]="NEED SPACE",["PARTY FULL"]="PARTY FULL",["NEED BADGE"]="NEED BADGE",
    ["NEED SURF"]="NEED SURF",DEVON_SCOPE="DEVON SCOPE / ROUTE 120"}

  -- Gen 1 shares a Town Map point between the road and its interiors.
  -- Resolve the outdoor member even if cursor tie-breaking picked a cave.
  local function sectionKey(id,def)
    if display.gen3 then return def and def.regionMapSectionId end
    local entry=locationEntry(id)
    if compat.isGen2() then return entry end
    if not entry then return id end
    local c=entry.coords or entry
    local x,y=c.x or c.col,c.y or c.row
    local name=entry.name or entry.label
    if x and y and name then return name.."/"..x.."/"..y end
    return id
  end

  local function ensureAtlas(data)
    local maps=compat.isGen2() and data.gen2Maps or data.maps
    if not maps or not maps[session.mapId] then return false end
    if not atlas or atlas.maps~=maps then atlas=Journey.index(maps,sectionKey) end
    return true
  end

  function display.journeyDestination(point)
    local data=session.game and session.game.data
    if display.ds then
      local ds=display.ds
      local number=ds.four and ds.ids and point and ds.ids.mapNumber(point.id)
      if ds.generation==5 and point and mod.world.canStep then number=point.id end
      if number and assist("area_map") then
        local detail=display.travelTargets.allowed(point.id)
        if point.id==session.mapId and not detail then return end
        return {id=point.id,name=point.name,ds=number,detail=detail,here=point.id==session.mapId}
      end
      return
    end
    if not point or not data or not assist("area_map") or not ensureAtlas(data) then return end
    local key=point.walkId or point.id
    if compat.isGen2() then key=data.gen2Landmarks.landmarks[point.landmark or key]
    elseif not display.gen3 then key=sectionKey(key) end
    local section=atlas.sections[key]
    if not section then return end
    local id=section.id
    local detail=display.travelTargets.allowed(id)
    if id==session.mapId and not detail then return end
    return {id=id,name=point.name,gym=atlas.gyms[id],detail=detail,here=id==session.mapId}
  end

  local function release(t,keepRun)
    if t.runToken and not keepRun then mod.input:release(t.runToken); t.runToken=nil end
    if t.token then mod.input:release(t.token); t.token=nil end
  end
  local function reset(t)
    release(t)
    t.node,t.goal,t.job,t.enter,t.wait,t.onward=nil,nil,nil,nil,0,nil
    t.flightJob=nil
    session.dirty=true
  end
  function display.endJourney(reason)
    local game=display.sourceGame
    if walk.trip and walk.trip.pickupRoute and game and game.route==walk.trip.pickupRoute then
      display.ds.unovaRoute.cancel(game)
    end
    if walk.trip then reset(walk.trip) end
    walk.trip=nil
    walk.message=reason and translate(reason)
    walk.untilTime=reason and love.timer.getTime()+4
    session.dirty=true
  end
  local controls={
    {label="TRAVEL MODE",choices={
      {"ON FOOT","walk"},{"USE BIKE","bike"},{"FLY + WALK","fly"},{"FLY + BIKE","both"}}},
    {label="TRAVEL TEXT",choices={{"MANUAL","manual"},{"READ ALONG","read"},{"FAST","fast"}}},
    {label="ENCOUNTERS",choices={{"MANUAL","manual"},{"FLEE","flee"},{"REPEL","repel"},{"BOTH","both"}}}
  }
  local localControls={
    {label="TRAVEL MODE",choices={{"WALKING","walk"},{"RUNNING","run"},{"USE BIKE","bike"}}},
    controls[2],controls[3],
  }
  local dsControls={{label="TRAVEL MODE",choices={{"WALKING","walk"},{"RUNNING","run"}}},controls[2],controls[3]}
  local function unovaControls()
    return display.ds:ownsUnovaBike() and localControls or dsControls
  end
  local dsTravel={{label="TRAVEL MODE",choices={{"WALKING","walk"},{"RUNNING","run"},
    {"USE BIKE","bike"},{"FLY + WALK","fly"},{"FLY + BIKE","both"}}},controls[2],controls[3]}
  local flyWalk={{label="TRAVEL MODE",choices={{"WALKING","walk"},{"RUNNING","run"},
    {"FLY + WALK","fly"}}},controls[2],controls[3]}
  local function regionalControls()
    local ds=display.ds
    if ds.four then return dsTravel end
    local services=ds.unovaServices
    if mod.world.flyTo and mod.world.canFly and services and services.canUse
        and services.canUse(ds.game.player,19) then
      return ds:ownsUnovaBike() and dsTravel or flyWalk
    end
    return unovaControls()
  end
  -- Like Home, store UI preferences per playthrough without requiring a
  -- game save. Never persist destinations, actors, routes or input state.
  local function remember(t)
    local values={mode=t.mode,textSpeed=t.textSpeed,encounters=t.encounters,stopUncaught=t.stopUncaught}
    local name=t.explorer and "explorer" or "journey"
    mod.save:set(name.."_preferences",values)
    if session.game and mod.storage and mod.storage.write then
      mod.storage:write(display.sourceGame or session.game,name.."/preferences",values)
    end
  end
  local function validChoice(row,value)
    for _,choice in ipairs(row.choices) do
      if choice[2]==value then return value end
    end
    return row.choices[1][2]
  end
  function display.explorerControls()
    if walk.options then
      if display.ds and display.ds.generation==5 then
        local choices=unovaControls()
        if walk.options.controls~=choices then
          walk.options.controls=choices
          walk.options.mode=validChoice(choices[1],walk.options.mode)
          walk.options.menu=nil
        end
      end
      return walk.options
    end
    local saved
    if session.game and mod.storage and mod.storage.read then
      saved=mod.storage:read(display.sourceGame or session.game,"explorer/preferences")
    end
    if type(saved)~="table" then saved=mod.save:get("explorer_preferences") end
    if type(saved)~="table" then saved={} end
    local choices=display.ds and not display.ds.four and unovaControls() or localControls
    walk.options={explorer=true,controls=choices,
      encounters=not choices[3] and "manual" or validChoice(controls[3],saved.encounters),stopUncaught=saved.stopUncaught==true,
      mode=validChoice(choices[1],saved.mode),textSpeed=validChoice(localControls[2],saved.textSpeed)}
    return walk.options
  end
  function display.closeExplorerControls()
    if walk.options then walk.options.open,walk.options.menu=nil,nil end
  end
  local function resetControls() walk.options=nil end
  mod.events:on("save.loaded",resetControls)
  mod.events:on("save.created",resetControls)
  function display.journeyDefaults()
    local saved
    if session.game and mod.storage and mod.storage.read then
      saved=mod.storage:read(display.sourceGame or session.game,"journey/preferences")
    end
    if type(saved)~="table" then saved=mod.save:get("journey_preferences") end
    -- Earlier builds kept these two options in Controls. Import them only
    -- until the player confirms a choice in the navigator.
    local previous=type(saved)=="table" and saved or nil
    saved=previous or {mode=mod.options:get("travel_mode"),textSpeed=mod.options:get("travel_text")}
    if display.ds then
      local modes=regionalControls()
      return {controls=modes,mode=validChoice(modes[1],saved.mode),
        encounters=modes[3] and validChoice(modes[3],saved.encounters) or "manual",
        stopUncaught=saved.stopUncaught==true,
        textSpeed=modes[2] and validChoice(modes[2],saved.textSpeed) or "manual",previousChoices=previous}
    end
    return {controls=controls,mode=validChoice(controls[1],saved.mode),
      encounters=validChoice(controls[3],saved.encounters),stopUncaught=saved.stopUncaught==true,
      textSpeed=validChoice(controls[2],saved.textSpeed),previousChoices=previous}
  end
  function display.pickEncounter(t,index)
    if index==5 then
      if t.encounters~="flee" and t.encounters~="both" then return end
      t.stopUncaught=not t.stopUncaught
    else
      local value=t.controls[3].choices[index][2]
      if t.encounters==value then return end
      t.encounters=value
      if value~="flee" and value~="both" then t.menu=nil end
    end
    if not t.departure then remember(t) end
  end
  function display.chooseJourney(t,column,index)
    if t~=walk.trip and t~=walk.options then return end
    session.dirty=true
    if t.explorer and column==-1 then
      t.open,t.menu=not t.open,nil
      return
    end
    if not index then
      t.menu=column~=0 and column~=t.menu and column or nil
      return
    end
    if column~=t.menu then return end
    if column==3 then return display.pickEncounter(t,index) end
    local value=t.controls[column].choices[index][2]
    t.menu=nil
    if column==2 then
      if value==t.textSpeed then return end
      t.textSpeed,t.readAt=value,nil
    elseif value~=t.mode and t.explorer then
      t.mode=value
      t.dismount=value~="bike"
      -- An explicit choice overrides the long press that started this route.
      walk.holdRun=nil
      if walk.paused then walk.paused.run=nil end
      if walk.node then field.setPace(t) end
    elseif value~=t.mode then
      -- The DS search may be headed for an exit instead of the final
      -- destination. Rebuild that leg when the flight choice changes.
      local wasFlying=t.mode=="fly" or t.mode=="both"
      if t.destination and not t.flew and wasFlying~=(value=="fly" or value=="both") then
        reset(t)
        if t.expected then t.expected.onward=nil end
      end
      t.mode,t.bikeAttempt=value,nil
      t.dismount=value=="walk" or value=="fly"
      -- Never interrupt a warp or a flight already in progress.
      if not t.flew then t.flightChecked,t.noFlyHere,t.connection=nil,nil,nil end
    else return end
    remember(t)
  end
  function display.beginJourney(dest,gym,selection)
    if not dest or gym and not dest.gym or not gym and dest.here and not dest.point then return end
    if not dest.ds and not ensureAtlas(session.game.data) then return end
    selection=selection or display.journeyDefaults()
    display.endJourney()
    display.closeExplorerControls()
    display.stopWalk()
    display.regionCursor.selected=false
    display.explorer.locationPreview,display.explorer.view=nil,nil
    display.explorer.mapFull,session.page=true,"LOCAL"
    walk.trip={target={id=dest.id,gym=gym and dest.gym,point=dest.point,interaction=dest.interaction},name=gym and translate("GYM").." "..dest.name or dest.name,
      destination=dest.ds,allowRail=selection.allowRail,blocked={},controls=dest.ds and regionalControls() or controls,mode=selection.mode,textSpeed=selection.textSpeed,
      encounters=validChoice(controls[3],selection.encounters),stopUncaught=selection.stopUncaught==true,
      visits={},skip={},idle=0,wait=0,failures=0,hops=0}
    local last=selection.previousChoices
    if not selection.explorer and (not last or last.mode~=selection.mode or last.textSpeed~=selection.textSpeed
        or last.encounters~=walk.trip.encounters or last.stopUncaught~=walk.trip.stopUncaught) then
      remember(walk.trip)
    end
    session.dirty=true
  end

  mod.events:on("save.loaded",function() atlas=nil; display.endJourney() end)
  mod.events:on("map.entered",function(payload)
    local t=walk.trip
    if not t then return end
    local e=t.expected
    if not e or e.to~=payload.mapId or t.hops>=96 then return display.endJourney() end
    if t.destination then
      reset(t)
      t.hops,t.expected,t.failures,t.onward=t.hops+1,e.after,0,e.onward
      return
    end
    local gate=t.gateWarp
    if t.armedGate or gate and not field.gateEntered(gate,payload) then return display.endJourney() end
    local leg=gate and gate.touch
    t.gateTarget,t.arrival=leg and leg.gateTarget,leg and leg.arrival
    t.gateWarp,t.gatePath=nil,nil
    reset(t)
    t.via,t.nextVia=t.nextVia,nil
    t.visits[e.key]=(t.visits[e.key] or 0)+1
    t.hops,t.expected,t.failures,t.idle=t.hops+1,nil,0,0
    t.scope,t.used,t.bikeAttempt=nil,nil,nil
  end)
  mod.events:on("battle.started",function(payload)
    field.pauseForBattle(true)
    field.startEncounter(payload)
    local t=walk.trip
    if t then
      if t.pickupRoute then t.pickupBattle=true end
      reset(t)
      t.idle,t.scope,t.expected,t.armedGate,t.gatePath=0,nil,nil,nil,nil
    end
  end)
  mod.events:on("battle.ended",function(payload)
    display.cancelEscape()
    local result=payload and payload.result
    local lost=result=="lose" or result=="loss" or result=="blackout" or result=="whiteout"
    if walk.trip and lost then display.endJourney() end
    if walk.paused then
      if lost then display.stopWalk()
      else walk.paused.phase,walk.paused.idle="return",0 end
    end
  end)

  function field.routeJob(t,world,p)
    local count,start=0,love.timer.getTime()
    local function budget()
      count=count+16
      if count>=128 or love.timer.getTime()-start>=0.001 then
        coroutine.yield()
        count,start=0,love.timer.getTime()
      end
    end
    return coroutine.create(function() return plan(atlas,t,world,p,budget) end)
  end

  local function retry(t,reason)
    reset(t)
    t.expected,t.nextVia,t.armedGate=nil,nil,nil
    t.idle=-8
    t.failures=t.failures+1
    if t.failures<3 then return end
    if t.via and not t.gateTarget then
      t.skip[t.via.edge.key]=true
      t.via,t.failures=nil,0
      return
    end
    field.blocked(reason)
  end

  function field.blocked(reason)
    if reason=="DEVON_SCOPE" and not assist("future_tasks") then reason=nil end
    display.endJourney(reasons[reason] or "PATH BLOCKED")
  end

  -- Both controllers issue only native inputs. Travel replans after a VM,
  -- while Explorer keeps its exact touch target and rechecks the next step.
  function field.interact(t,game,p,step,action,script)
    if p.facing~=step.dir then
      t.token=mod.input:press(game,step.dir)
      return true
    end
    if (p.turnTimer or 0)>0 then return true end
    local key=session.mapId.."/"..step.x..","..step.y..action
    if t.used==key then return false end
    if t==walk then
      t.actionWait=10
    else
      reset(t)
      t.idle=-10
    end
    t.used=key
    if action=="DEVON_SCOPE" and script then
      if t~=walk then
        t.scope=script
        t.scope.generation=display.gen3.Choice.generation
      end
      mod.input:tap(game,"a")
      return true
    end
    local api=display.gen3Field or mod.world
    if display.gen3Field and action=="CUT" then
      local result=api:result(action)
      if not result or result.action~="cut_tree" then return false end
    end
    return api and api.useFieldAction and api:useFieldAction(action:lower())
  end

  local function dialogue(t,game,top)
    local a=display.gen3
    local choice=a and a.Choice
    local scope,vm=t.scope,a and a.Space.vm
    if scope and (not vm or vm._scriptKey~=scope.root) then t.scope,scope=nil,nil end
    if game.input:isDown("a") or game.input:isDown("b") or #(game.input.pressQueue or {})>0 then return end
    if choice and choice.active then
      local ctx=vm and vm.ctx
      local caller=ctx and ctx.stack[#ctx.stack]
      if scope and not scope.answered and choice.kind=="yesno" and choice.style~="battle" and choice.cursor==1
          and choice.generation==scope.generation+1 and ctx.pc and ctx.pc.listKey=="std:5"
          and caller and caller.listKey==scope.prompt then
        scope.answered=true
        mod.input:tap(game,"a")
      end
      return
    end
    local speed=t.textSpeed
    if speed~="read" and speed~="fast" and not t.scope then return end
    if not top or not top.isTextBox or top.choice or dialogueChoice() or textTouch(top)~="advance" then
      t.readAt=nil
      return
    end
    local now=love.timer.getTime()
    t.readAt=t.readAt or now
    if now-t.readAt>=(speed=="read" and 2 or 0) then
      mod.input:tap(game,"a")
      t.readAt=now+0.15
    end
  end

  -- Ordinary travel text shares the controls. Prompts and choices retain
  -- their native hit areas, including the first conversation at the goal.
  function display.journeyDialogue(mode,top)
    local localText=walk.options and (walk.node or walk.paused and walk.paused.phase=="pending")
    return (walk.trip or localText) and THEME.style=="hgss" and session.page=="LOCAL" and not session.battle
      and mode=="textbox" and top and top.isTextBox and not top.choice
      and not (display.gen3 and display.gen3.Choice.active) and not dialogueChoice()
  end

  function field.explorerText(game,mode,top)
    if not display.journeyDialogue(mode,top) then return end
    local opts=walk.options
    if not opts.menu and not session.touchDown and not display.noticeShadeActive()
        and not display.nativeHandoff then dialogue(opts,game,top) end
    return true
  end

  function field.setPace(opts)
    walk.mode=opts.mode=="bike" and "bike" or nil
    walk.dismount=opts.dismount or opts.mode=="run"
    walk.bikeAttempt,walk.mounted=nil,nil
    walk.run=opts.mode=="run" or opts.mode=="walk" and walk.holdRun
  end

  function field.explorerBike(world,p,step)
    if not walk.mode and not walk.dismount then return end
    local changed=transport.bike(walk,world,p,step,true)
    if not walk.dismount then walk.options.dismount=nil end
    return changed
  end

  function field.advance(t,p)
    local nextNode=t.node.next
    if nextNode and p.cellX==nextNode.x and p.cellY==nextNode.y then
      t.node,t.wait,t.used=nextNode,0,nil
      session.dirty=true
    end
  end

  function field.ride(t,p)
    if not t.node or not p.biking or not display.gen3 or not display.gen3.hoenn then return end
    -- The host may have started another tile without an idle frame.
    field.advance(t,p)
    if p.cellX==t.node.x and p.cellY==t.node.y and not session.touchDown then transport.pedal(t,p) end
  end

  local dsStep,dsPreview,unovaStep,unovaPreview
  local function loadUnova()
    if unovaStep then return end
    unovaStep,unovaPreview=assert(load(mod:read("adapters/ds/unova_journey.lua"),"@kanto_gear/adapters/ds/unova_journey.lua"))()(display,mod,session)
  end
  local function loadTravel()
    if dsStep then return end
    dsStep,dsPreview=assert(load(mod:read("adapters/ds/journey.lua"),"@kanto_gear/adapters/ds/journey.lua"))()(display,mod,session,reset)
  end
  function display.previewFieldTrip(game,x,y,target,approach)
    if display.ds.generation==5 then
      loadUnova()
      return unovaPreview(game,x,y,target)
    end
    loadTravel()
    return dsPreview(game,x,y,target,approach)
  end
  function display.stepJourney(game)
    if not game or game~=display.sourceGame then return end
    if walk.untilTime and love.timer.getTime()>=walk.untilTime then display.endJourney() end
    local t=walk.trip
    if not t then return end
    -- Game5 keeps its battle engine allocated even on the overworld.
    local unova=display.ds and display.ds.generation==5
    local fighting=session.battle or (not unova and game.battle) or (unova and game.adopted and game.adopted.battle)
    -- Game4 gives a new B press priority over direction input. Keep B
    -- held across steps, releasing it on every pause or cancellation.
    release(t,display.ds and t.destination and t.mode=="run" and not t.menu and not session.touchDown
      and not fighting and not display.noticeShadeActive()
      and not display.nativeHandoff and not display.ds:busy())
    if not session.active or game.arena or game.linkSession or not assist("area_map")
        or display.overlayHidden then return display.endJourney() end
    if fighting or display.gen3 and game.phase~="field" then t.menu=nil;return end
    if session.page~="LOCAL" or not display.explorer.mapFull then return display.endJourney() end
    if t.destination then
      if unova then
        loadUnova()
        return unovaStep(t,game)
      end
      loadTravel()
      return dsStep(t,game)
    end
    if t.gateWarp then
      if field.gateCancelled(t.gateWarp,game) then display.endJourney() end
      return
    end
    if display.gen3 then
      local world=session.game.world
      if not world or not world.map or world.map.id~=session.mapId then display.gen3.syncScreens() end
    end
    local mode,top=screenState()
    if mode=="title" then return display.endJourney() end
    if session.touchDown or display.noticeShadeActive() or display.nativeHandoff then return end
    if mode~="active" or display.gen3 and display.gen3.Choice.active then
      if t.menu and display.journeyDialogue(mode,top) then return end
      if t.menu then t.menu=nil;session.dirty=true end
      if t.node or t.job then reset(t) end
      t.idle=0
      if mode=="textbox" or t.scope then dialogue(t,game,top) end
      return
    end
    t.readAt=nil
    if field.steering(game) then return display.endJourney() end
    if t.menu then return end
    local world,p=field.available(game,true)
    if p and p.moving then
      field.ride(t,p)
      return
    end
    if not p or not field.idle(world) then
      if t.job or t.node then reset(t) end
      t.idle=0
      return
    end
    if not field.settled(t) then return end
    if t.gatePath then
      if not field.onGatePath(t.gatePath,p) then return display.endJourney() end
      t.gatePath=nil
      reset(t)
    end
    t.scope=nil
    if t.target.id==session.mapId and not t.target.gym and not t.target.point then return display.endJourney("ARRIVED") end
    if not t.gateTarget and transport.fly(t,atlas) then return end
    if display.caveMask() then
      local api=display.gen3Field or mod.world
      if t.used=="FLASH" or not api or not api.useFieldAction or not api:useFieldAction("flash") then
        return display.endJourney("NEED FLASH")
      end
      reset(t)
      t.used,t.idle="FLASH",-10
      return
    end
    if not t.node then
      t.job=t.job or field.routeJob(t,world,p)
      local ok,node,goal,reason,enter=coroutine.resume(t.job)
      if not ok then
        mod.log:warn("journey search failed: %s",tostring(node))
        return display.endJourney("PATH BLOCKED")
      end
      if coroutine.status(t.job)~="dead" then return end
      if not node then return retry(t,reason) end
      t.node,t.goal,t.enter,t.job=node,goal,enter,nil
      session.dirty=true
    end
    field.advance(t,p)
    local n,g=t.node,t.goal
    if p.cellX~=n.x or p.cellY~=n.y then return retry(t) end
    t.wait=t.wait+1
    if t.wait>48 then
      if g.edge then t.skip[g.edge.key]=true end
      return retry(t)
    end
    local step=n.next
    if transport.bike(t,world,p,step) then return end
    if not step then
      if not g.edge then
        local point=t.target.point
        if not point or not g.dir then return display.endJourney("ARRIVED") end
        local status=display.travelTargets.ready(point,p,g,g.overview)
        if status=="missing" then return display.endJourney("TARGET UNAVAILABLE") end
        if status=="replan" then return retry(t) end
        if status=="wait" or (p.turnTimer or 0)>0 then return end
        if p.facing~=g.dir then t.token=mod.input:press(game,g.dir); return end
        -- End the trip BEFORE the one A edge. Even an immediate textbox
        -- or a shop prompt must belong exclusively to the player.
        display.endJourney()
        display.touchGuard.pending=true
        mod.input:tap(game,"a")
        return
      end
      if g.through and not field.transitionReady(world,g) then return retry(t) end
      field.expectExit(t,g)
      if g.dir then t.token=mod.input:press(game,g.dir) end
      return
    end
    local ok,_,action,script=t.enter(n.x,n.y,step.x,step.y,step.dir,p.currentElevation,not step.next and g)
    if not ok or action~=step.action then return retry(t) end
    if action then
      if not field.interact(t,game,p,step,action,script) then display.endJourney("PATH BLOCKED") end
      return
    end
    field.repel(world,step)
    if not step.next and g.edge and g.edge.warp then field.expectExit(t,g) end
    t.token=mod.input:press(game,step.dir)
  end
end
