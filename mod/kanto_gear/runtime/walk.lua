return function(assist, compat, display, mod, screenState, session)
  local Walk = assert(load(mod:read("features/walk.lua"), "@kanto_gear/features/walk.lua"))()
  local Targets = assert(load(mod:read("runtime/field_targets.lua"), "@kanto_gear/runtime/field_targets.lua"))()(compat,display,session)
  local Connections = assert(load(mod:read("runtime/connections.lua"), "@kanto_gear/runtime/connections.lua"))()(compat,display,session)
  display.connections = Connections
  local field = {targets=Targets, transition=Targets.transition, goals=Walk.goals, inside=Walk.inside}
  display.walkField = field
  local state = {}
  local buttons = {"up","down","left","right","a","b","start","select"}
  display.walk = state
  display.walkSites = Walk.sites
  display.walkDestination = Walk.destination

  local ds

  local function release()
    state.held = nil
    if state.token then mod.input:release(state.token); state.token = nil end
  end

  -- Keep one continuous hold across steps. Repeated presses would send
  -- a new B edge every frame to the game and other mods.
  local function runButton(game, wantRun)
    if not wantRun and state.runToken then
      mod.input:release(state.runToken)
      state.runToken = nil
    elseif wantRun and not state.runToken then
      state.runToken = mod.input:press(game, "b")
    end
  end

  function display.stopWalk()
    release()
    state.lift,state.patrol,state.unovaLanding=nil,nil,nil
    state.warp, state.stuck, state.overview = nil, nil, nil
    if state.options then state.options.readAt=nil end
    state.mode,state.holdRun,state.dismount,state.bikeAttempt,state.mounted=nil,nil,nil,nil,nil
    state.paused = nil
    state.title, state.preview, state.finish = nil, nil, nil
    state.search, state.used, state.actionWait = nil, nil, nil
    state.request, state.replans, state.coasting = nil, nil, nil
    state.gate,state.armedGate=nil,nil
    if state.aim then
      if session.touchDown then session.touchDown.blockedUntilRelease = true end
      state.aim, session.dirty = nil, true
    end
    runButton(nil, false)
    state.run, state.edge, state.landing, state.crossing = nil, nil, nil, nil
    if state.stick then
      state.stick.blockedUntilRelease = true
      state.stick = nil
    end
    if state.focus then state.focus, session.dirty = nil, true end
    if state.node then
      if session.touchDown and session.touchDown.redirect then
        session.touchDown.blockedUntilRelease = true
      end
      state.node, state.player, state.world, state.game, state.enter = nil, nil, nil, nil, nil
      state.tx, state.ty = nil, nil
      session.dirty = true
    end
  end

  function display.beginMapDrag(down, x, y)
    local model = display.explorer.renderModel
    if session.page ~= "LOCAL" or not display.explorer.mapFull or not model or not model.mapFull
        or display.explorer.locationPreview or display.nativeHandoff or session.battle
        or session.radarOpen or session.pendingAction or session.fieldChoice or session.moveInfo then return end
    local l, p = model.walkLayout, model.player
    local cell = Walk.cell(l,x,y,model.overview)
    if not cell and not (l and l.neighbors and x>=l.innerX and x<l.innerX+l.innerW
        and y>=l.innerY and y<l.innerY+l.innerH) then return end
    local onPlayer = p and p.x and p.y
      and math.abs(l.left + (p.x + 0.5)*l.tileSize - x) <= math.max(6, l.tileSize/2)
      and math.abs(l.top + (p.y + 0.5)*l.tileSize - y) <= math.max(6, l.tileSize/2)
    if onPlayer and display.readTile(model,x,y) then onPlayer=false end
    down.localMap = { x = x, y = y, layout = l, overview = model.overview, onPlayer = onPlayer, panOnly = not cell,
      target = { mapFull=true, walkLayout=l, rideButton=model.rideButton, markers=model.markers, overview=model.overview, sites=model.sites, snap=model.snap },
      playerX = p and p.x, playerY = p and p.y, facing = p and p.facing }
  end

  function display.dragLocalMap(down, x, y)
    local drag = down.localMap
    if not drag then return false end
    local dx, dy = x - drag.x, y - drag.y
    if not drag.moved and dx*dx + dy*dy < (drag.person and 100 or 36) then return false end
    drag.moved = true
    state.preview = nil
    if drag.onPlayer then
      if down == session.touchDown and not down.blockedUntilRelease then
        state.stick, state.focus = down, nil
        -- A little hysteresis keeps thumb jitter from switching speeds.
        local threshold = drag.run and 22 or 28
        drag.run = dx*dx + dy*dy >= threshold*threshold
        if dx*dx + dy*dy < 64 then
          drag.dir = nil
        elseif math.abs(dx) > math.abs(dy) then
          drag.dir = dx < 0 and "left" or "right"
        else
          drag.dir = dy < 0 and "up" or "down"
        end
      end
      return true
    end
    local layout = drag.layout
    local extent = drag.overview.drawLand and drag.overview.roomBounds or drag.overview
    if not layout.neighbors and layout.tileSize * extent.width <= layout.innerW
        and layout.tileSize * extent.height <= layout.innerH then return true end
    if drag.overview == session.localMap and not drag.overview.cave and display.explorer.mapFull then
      state.focus = {
        x = (layout.innerX + layout.innerW/2 - layout.left - dx)/layout.tileSize - 0.5,
        y = (layout.innerY + layout.innerH/2 - layout.top - dy)/layout.tileSize - 0.5,
      }
      session.dirty = true
    end
    return true
  end

  local function available(game, movingInput)
    if not session.active or not session.displayReady or session.page ~= "LOCAL"
        or not display.explorer.mapFull or display.explorer.locationPreview
        or display.overlayHidden or display.nativeHandoff or display.noticeShadeActive()
        or display.gearModules.anyShown() or not assist("area_map")
        or session.battle or session.radarOpen or session.fieldChoice or session.pendingAction
        or game ~= display.sourceGame or not game or not game.input then return end
    if display.ds then
      local p = session.game.world and session.game.world.player
      if not p or screenState() ~= "active" then return end
      p.moving = select(2, mod.world:isBusy()) == "moving"
      return session.game.world, p
    end
    if game.arena
        or game.linkSession or game.battle or game.transitioning or screenState() ~= "active" then return end
    local input = game.input
    if not input.isDown or not mod.input or not mod.input.press then return end
    -- Both a physical B and our own hold are compatible with movement.
    -- Keep standalone edges and interactions separate.
    local heldB = movingInput and input:isDown("b")
    if input.pressQueue then
      for _, key in ipairs(input.pressQueue) do
        if key ~= "b" or not heldB then return end
      end
    end
    for _, key in ipairs(buttons) do
      if input:isDown(key) and not (key == "b" and heldB) then return end
    end
    local world = session.game.overworld or session.game.world
    if not world or not world.map or world.map.id ~= session.mapId then return end
    local p = world.player
    if not p or p.inputLocked or not p.cellX or not p.cellY then return end
    if display.gen3 then
      if not display.gen3Field or game.phase ~= "field" or game.session ~= display.gen3.session
          or not game.session or game.session.map ~= session.mapId or p.boulderPush then return end
    elseif world.engaging or world.spinnerSliding or world.transitioning
        or world.runner and world.runner.isRunning and world.runner:isRunning()
        or #(world.scriptMoves or {}) > 0 then return end
    return world, p
  end

  local function idle(world)
    if display.ds then return not mod.world:isBusy() end
    if display.gen3 then return not display.gen3Field:busy() end
    if compat.isGen2() then return world:acceptsMenuInput() end
    return not (world.emote or world.pikaHop or world.healAnim or world.player.spinning)
  end

  local function steps(node)
    local step, count = node, 0
    while step and step.next do
      step, count = step.next, count + 1
    end
    return count
  end

  field.available, field.idle = available, idle

  function field.steering(game)
    local input=game.input
    return input:isDown("left") or input:isDown("right") or input:isDown("up") or input:isDown("down")
  end

  function field.settled(route)
    if route.idle>=3 then return true end
    route.idle=route.idle+1
  end

  -- Small paths resolve during the tap. Longer ones retain only the current
  -- search and yield on the same budget as Travel. Dropping it cancels it.
  local function resume(route)
    local ok,node,goal,reason,enter=coroutine.resume(route.job)
    if not ok then
      mod.log:warn("Explorer search failed: %s",tostring(node))
      route.job=nil
      return route
    end
    if coroutine.status(route.job)=="dead" then
      route.job,route.reason,route.enter=nil,reason,enter
      if node then
        route.node,route.x,route.y,route.dir=node,goal.x,goal.y,goal.dir
        route.gate=goal.through and goal
        route.count,route.actionLabel=steps(node),goal.actionLabel
      end
      session.dirty=true
    end
    return route
  end

  local function search(world,p,touch)
    touch.sx,touch.sy=touch.sx or p.cellX,touch.sy or p.cellY
    local opts=display.explorerControls()
    return resume({x=touch.x,y=touch.y,touch=touch,job=field.routeJob({touch=touch,mode=opts.mode},world,p)})
  end

  function display.recenterExplorer()
    display.stopWalk()
    local e = display.explorer
    e.mapFull, e.selected, e.view, e.page = true, nil, nil, 1
    session.dirty = true
  end

  -- A guide pin is information, never an instruction to start walking.
  function display.focusTarget(model)
    local pin, o = model.selectedMarker, model.overview
    if not pin or o.cave or o.mapId ~= session.mapId then return end
    state.focus = pin
    local world, p = available(display.sourceGame, true)
    if not p or p.moving or not idle(world) then return end
    if display.ds then return ds.preview(o,pin.x,pin.y,model.selected) end
    if math.abs(p.cellX-pin.x)+math.abs(p.cellY-pin.y)==1 then
      state.preview = {node={x=p.cellX,y=p.cellY},x=p.cellX,y=p.cellY,count=0}
      return
    end
    local route=search(world,p,{overview=o,x=pin.x,y=pin.y,nearby={x=pin.x,y=pin.y,adjacent=true}})
    if route.node or route.job then state.preview=route end
  end

  local function accept(route)
    local finish=state.finish
    local person=finish and finish.person
    local node=route.node
    if route.job then
      state.search=route
      if person and person.npc.moving then finish.blocked=true end
      return
    end
    state.search=nil
    if state.player and state.player.biking then
      mod.log:info("Explorer bike route: %s (%d,%d) -> (%d,%d) %s",
        tostring(state.mapId),route.touch.sx,route.touch.sy,route.x,route.y,
        node and tostring(route.count).." steps" or route.reason or "unreachable")
    end
    if not node then
      if person and person.npc.moving and not finish.overview.cave then
        finish.blocked=true
        return
      end
      local focus=state.focus
      display.stopWalk()
      state.focus=focus
      if route.reason or focus or route.touch.edge or route.touch.gateTarget then field.blocked(route.reason) end
      return
    end
    -- Keep the tapped area on screen until we actually have a route.
    state.focus=nil
    if finish then finish.dir,finish.blocked=route.dir,nil end
    state.gate,state.armedGate=route.gate,nil
    if route.gate then
      state.edge=nil
      state.finish=route.dir and route.gate or nil
    end
    state.request=route.touch
    state.node,state.enter,state.wait=node,route.enter,0
    state.tx,state.ty=route.x,route.y
    session.dirty=true
    return node
  end

  local function startRoute(world,p,route,finish,run,title)
    local touch=route.touch
    if state.untilTime then display.endJourney() end
    state.paused,state.preview,state.landing=nil,nil,nil
    state.finish,state.edge,state.holdRun,state.title=finish,touch.edge,run,title
    field.setPace(display.explorerControls())
    state.tx,state.ty=touch.x,touch.y
    state.node,state.game,state.world,state.player={x=touch.sx,y=touch.sy},display.sourceGame,world,p
    state.mapId,state.enter,state.wait,state.replans=session.mapId,nil,0,0
    accept(route)
    session.dirty=true
  end

  -- Resolve the actual tile before the forgiving doorway/ground hit areas.
  -- Never probe through a dark map mask or into an unloaded neighbor.
  function display.readTile(model,x,y)
    local o=model.overview
    if display.ds and (display.ds.four or display.ds.generation==5) and model.mapFull then
      local cx,cy=Walk.cell(model.walkLayout,x,y,o)
      for _,marker in ipairs(o.markers or {}) do
        if marker.kind=="sign" and marker.x==cx and marker.y==cy then return marker end
      end
      if o.fieldEvents and cx and cx>=0 and cy>=0 and cx<o.width and cy<o.height then
        return o.fieldEvents[cy*o.width+cx]
      end
    end
    if display.ds or not model.mapFull or o.cave or o.mapId~=session.mapId or not display.travelTargets then return end
    local cx,cy=Walk.cell(model.walkLayout,x,y,o)
    if cx and cx>=0 and cy>=0 and cx<o.width and cy<o.height then
      return display.travelTargets.readableAt(cx,cy)
    end
  end

  function display.walkTo(model, x, y, run, planning, person)
    if display.ds then
      return ds.walkTo(model, x, y, run, planning, person)
    end
    if state.paused and not planning then display.stopWalk() end
    local old, actor, oldWorld, oldGame = state.node, state.player, state.world, state.game
    local oldX, oldY = state.tx, state.ty
    if old and not planning then display.stopWalk() end
    local overview, game = model.overview, display.sourceGame
    if not model.mapFull or overview.mapId ~= session.mapId then return end
    local tx, ty, site, nearby = Walk.destination(model, x, y)
    local read=not person and display.readTile(model,x,y)
    local target=person or read
    if target then tx,ty,site,nearby = target.x,target.y,nil,nil end
    if not tx or (not target and not planning and not run and tx == oldX and ty == oldY) then return end
    local world, p = available(game, true)
    if not p then
      local bike=display.gen3Field and display.gen3Field.Player
      if bike and bike.biking and not planning and game and game.input and game.input.isDown then
        mod.log:info("Explorer bike tap blocked: screen=%s map=%s live=%s input=%s pending=%s",
          tostring(screenState()),tostring(session.mapId),tostring(game.session and game.session.map),
          tostring(field.steering(game)),tostring(not not (session.pendingAction or session.fieldChoice)))
      end
      return
    end
    if old and (actor ~= p or oldWorld ~= world or oldGame ~= game) then return end
    local sx, sy = p.cellX, p.cellY
    if p.moving then
      -- Only redirect a step we actually requested. Native movement owns
      -- the landing, including any encounter or warp that cancels our path.
      if p.biking and old and old.next and old.next.x==sx and old.next.y==sy then old=old.next end
      if not old or not old.next or p.targetX ~= old.next.x or p.targetY ~= old.next.y then return end
      sx, sy = p.targetX, p.targetY
    elseif not idle(world) then
      if p.biking and not planning then mod.log:info("Explorer bike tap blocked: field busy") end
      return
    end
    local edge = not person and Walk.neighbor(overview,tx,ty)
    if tx==sx and ty==sy and not person and not edge and not Targets.transition(world,tx,ty) then return end
    local finish, goals
    if person then
      person = Targets.current(world,person)
      if not person then return end
      tx,ty = person.x,person.y
      if field.obstacle(person.npc) then
        person=nil -- The obstacle itself is the destination. Never talk to its empty cell.
      else
        goals = Targets.talkCells(world, overview, person)
        finish = {person=person, overview=overview, corrections=0}
      end
    elseif read then
      finish={read=read}
    elseif not edge then
      local dir, door = Targets.transition(world,tx,ty)
      if dir then
        finish = {dir=dir, x=tx, y=ty, door=door}
        if door then ty = ty+1 end
        goals = { [ty*overview.width+tx]=dir }
        nearby = nil
      end
    end
    local visible
    if overview.cave then
      local cave, layout, player = overview.cave, model.walkLayout, { x = p.cellX, y = p.cellY }
      if not cave.visible(layout, player, x, y) then return end
      visible=function(cx,cy)
        return cave.visible(layout, player, layout.left + (cx + 0.5) * layout.tileSize,
          layout.top + (cy + 0.5) * layout.tileSize)
      end
    end
    local route=search(world,p,{overview=overview,sx=sx,sy=sy,x=tx,y=ty,goals=goals,
      nearby=nearby,edge=edge,visible=visible,person=person,read=read})
    if planning then return route end
    if not person and not read and not run and route.x==oldX and route.y==oldY then return end
    startRoute(world,p,route,finish,run,site and site.label)
    if state.node and p.moving then
      state.node={x=old.x,y=old.y,next=state.node}
    end
  end

  -- Lock the gesture before panning starts. Keep the camera from touch-down
  -- and only search again when the finger crosses into another cell.
  function display.updateWalkAim(now, x, y)
    local down = session.touchDown
    local drag = down and down.localMap
    if not drag or drag.moved or drag.noAim or drag.panOnly or drag.onPlayer or drag.overview.cave
        or not down.at or now-down.at < 0.30 or down.blockedUntilRelease then return false end
    if session.localMap ~= drag.overview or not display.touchGuard:allow(now, down.epoch) then
      if state.aim then display.stopWalk() end
      return false
    end
    local target = drag.target
    if not x and state.aim then
      if state.aim.job then resume(state.aim) end
      return true
    end
    if x and (x-drag.x)^2+(y-drag.y)^2 >= 36 then target.precise = true end
    if not target.precise then x, y = drag.x, drag.y end
    local cx, cy = Walk.cell(drag.layout, x, y, drag.overview)
    local aim = state.aim
    if aim and aim.cx == cx and aim.cy == cy and aim.precise == target.precise then return true end
    aim = cx and display.walkTo(target, x, y, true, true) or {}
    if display.ds and aim.job then resume(aim) end
    aim.cx, aim.cy, aim.precise = cx, cy, target.precise
    aim.px, aim.py, aim.left = x, y, x >= 120
    state.aim, session.dirty = aim, true
    return true
  end

  function display.finishWalkAim(now, x, y)
    local down = session.touchDown
    display.updateWalkAim(now, x, y)
    local aim = state.aim
    state.aim, session.touchDown, session.dirty = nil, nil, true
    if aim and (aim.node or aim.job or aim.reason) and not down.blockedUntilRelease then
      display.walkTo(down.localMap.target, aim.px, aim.py, display.Home.longPress(now-down.at, 0, 0))
    elseif down.redirect then display.stopWalk() end
  end

  mod.events:on("world.stepped", function()
    if display.ds then ds.stepped() end
    local drag = session.touchDown and session.touchDown.localMap
    if state.aim or state.focus and not (drag and drag.moved) then display.stopWalk() end
  end)

  local function waitForPerson(finish)
    runButton(nil,false)
    finish.wait = (finish.wait or 0)+1
    if finish.wait>60 then display.stopWalk() end
  end

  function field.transitionReady(world,g)
    local row=g.through and g.edge.warp or g
    local dir,door=Targets.transition(world,row.x,row.y)
    return dir==g.dir and door==g.door
  end

  function field.gateEntered(leg,payload)
    return payload.fromMapId==leg.mapId and payload.mapId==leg.touch.overview.mapId
  end

  function field.expectExit(t,g)
    if t~=state then t.expected,t.nextVia=g.edge,g.via end
    t.armedGate=g.through and g
  end

  function field.gateCancelled(leg,game)
    leg.wait=leg.wait+1
    return leg.wait>180 or field.steering(game)
  end

  -- A gate needs a matching player.warped first. Ordinary connections
  -- emit map.entered before the crossing step and keep their live path.
  function display.crossMap(payload)
    local saved=state.paused
    if saved and saved.phase=="gate" then
      if not field.gateEntered(saved,payload) then return false end
      saved.mapId,saved.phase,saved.idle=payload.mapId,"return",0
      return true
    end
    if payload.via ~= "connection" or not state.token then return false end
    local stick = state.stick
    if stick and session.touchDown == stick and stick.localMap.dir then
      stick.localMap.crossed, state.crossing = payload.mapId, true
      release()
      return true
    end
    local n, node = state.edge, state.node
    if not n or payload.fromMapId ~= state.mapId or payload.mapId ~= n.id
        or not node or not node.next or node.next.dir ~= n.dir
        or not Walk.inside(n,node.next.x,node.next.y) then return false end
    release()
    state.tx, state.ty = state.tx-n.x, state.ty-n.y
    while node do
      node.x, node.y = node.x-n.x, node.y-n.y
      node = node.next
    end
    state.mapId, state.landing, state.crossing = n.id, {w=n.w,h=n.h}, true
    state.bikeAttempt=nil
    state.edge, state.enter, state.wait = nil, nil, 0
    return true
  end


  local function gateRequest(request)
    -- Keep the actual target rather than the doorway. The next search
    -- must start from the player's new position after an interruption.
    return {x=request.x,y=request.y,overview=request.overview,edge=request.edge,
      nearby=request.nearby,gateTarget=request.gateTarget,arrival=request.arrival}
  end

  -- The host can walk the player during a gate check. Both controllers
  -- resume only on the remaining path, never after being pushed back.
  local function gatePath(t,p)
    if not t.node or not p then return end
    field.advance(t,p)
    return t.node
  end

  function field.onGatePath(n,p)
    while n and (p.cellX~=n.x or p.cellY~=n.y) do n=n.next end
    return n~=nil
  end

  -- The field can lock for a trainer approach or a wild encounter wipe
  -- before battle.started. Plain field text can also interrupt a route.
  function field.pauseForBattle(started)
    if display.ds then
      if started then return ds.pause() end
      return
    end
    local trip=state.trip
    if trip then
      if trip.gateTarget and not started and not trip.gatePath then
        local world=session.game.overworld or session.game.world
        trip.gatePath=gatePath(trip,world and world.player)
      end
      return
    end
    if state.paused then
      if started then state.paused.phase="battle" end
      return
    end
    local request=state.search and state.search.touch or state.request
    if not state.node or not request or state.stick or session.touchDown and session.touchDown.redirect then
      return display.stopWalk()
    end
    local landing=state.landing
    local saved={game=state.game,mapId=state.mapId,run=state.holdRun,title=state.title,
      phase=started and "battle" or "pending",finish=state.finish,
      touch={x=state.tx,y=state.ty,edge=state.edge,visible=request.visible,
        overview=landing and {width=landing.w,height=landing.h} or request.overview,
        goals=request.goals,person=request.person,read=request.read}}
    if state.gate or request.gateTarget or request.arrival and not landing then
      saved.finish,saved.touch=nil,gateRequest(request)
      if request.gateTarget and not started then
        saved.gatePath=gatePath(state,state.player)
      end
    end
    display.stopWalk()
    state.paused=saved
  end

  local function afterBattle(game,saved)
    if game~=saved.game or game~=display.sourceGame or not session.active or session.mapId~=saved.mapId
        or game.arena or game.linkSession or display.overlayHidden or not assist("area_map")
        or not session.displayReady then return display.stopWalk() end
    -- Input can precede the first rendered battle snapshot.
    if saved.phase=="battle" or session.battle or game.battle or display.gen3 and game.phase~="field" then return end
    if saved.phase=="gate" then
      if field.gateCancelled(saved,game) then display.stopWalk() end
      return
    end
    if session.page~="LOCAL" or not display.explorer.mapFull then return display.stopWalk() end
    local mode,top=screenState()
    if mode=="title" then return display.stopWalk() end
    if mode=="textbox" and field.explorerText(game,mode,top) then
      saved.text,saved.idle=true,0
      return
    end
    if state.options then state.options.readAt=nil end
    if mode~="active" or display.gen3 and display.gen3.Choice.active then saved.idle=0; return end
    if field.steering(game) then return display.stopWalk() end
    local world,p=available(game,true)
    if p and p.moving and (saved.arriving or saved.gatePath) then saved.idle=0; return end
    if p and p.moving then return display.stopWalk() end
    if not p or not idle(world) or session.touchDown then saved.idle=0; return end
    if saved.phase=="pending" then
      -- A gate's eligibility script can finish silently. A guard who
      -- moves the player back must not trigger an automatic retry.
      if saved.gatePath then
        if not field.onGatePath(saved.gatePath,p) then return display.stopWalk() end
      elseif not saved.text then return display.stopWalk() end
      saved.phase="return"
    end
    if saved.phase~="return" or not field.settled(saved) then return end
    local touch,finish=saved.touch,saved.finish
    if touch.rejoin then
      -- Gen 1 gates often exit on the original route just before the
      -- connection. Rebuild the neighbor view after the warp.
      local o=touch.overview
      o.drawTerrain=true
      Connections.refresh(o)
      for _,n in ipairs(o.neighbors or {}) do
        if n.id==touch.rejoin and Walk.inside(n,touch.x,touch.y) then touch.edge=n end
      end
      if not touch.edge then display.stopWalk();return field.blocked() end
      touch.rejoin=nil
    end
    if finish and finish.person then
      local person=Targets.current(world,finish.person)
      if not person then return display.stopWalk() end
      finish.person,finish.wait,finish.corrections=person,nil,0
      touch.person,touch.x,touch.y=person,person.x,person.y
      touch.goals=Targets.talkCells(world,touch.overview,person)
    end
    startRoute(world,p,search(world,p,touch),finish,saved.run,saved.title)
  end

  function display.stepWalk(game)
    -- A physical A press can dismiss a call with its picker still open.
    local opts=state.options
    if opts and opts.menu and not opts.open and not display.journeyDialogue(screenState()) then
      opts.menu,session.dirty=nil,true
    end
    if display.ds then
      local preview=state.preview
      if preview and preview.job then
        local start,now=preview.start,display.ds:current()
        if not now or now.mapId~=start.mapId or now.x~=start.x or now.y~=start.y
            or game.motion or game.route or session.battle or state.trip then
          state.preview=nil
          session.dirty=true
        elseif not resume(preview).job and not preview.node then
          state.preview=nil
          display.endJourney(preview.reason or "PATH BLOCKED")
        end
      end
      return ds.step(game)
    end
    if state.paused then return afterBattle(game,state.paused) end
    if state.preview and state.preview.job then resume(state.preview) end
    if not state.node and not state.stick then return end
    if state.crossing then
      state.crossing = nil
      if display.gen3 and session.game.world and session.game.world.map.id ~= session.mapId then
        display.gen3.syncScreens()
      end
    end
    -- Drop only our own button before looking for overlapping physical input.
    release()
    if session.battle or game.battle then return field.pauseForBattle(true) end
    if state.player and state.player.ledgeHop and state.node and state.node.next
        and game==state.game and session.active and not session.battle then return end
    if state.actionWait and game==state.game and session.active and not session.battle
        and session.page=="LOCAL" and session.mapId==state.mapId and display.explorer.mapFull then
      local mode,top=screenState()
      if mode=="textbox" then field.explorerText(game,mode,top);return end
      if mode~="active" or not idle(state.world) then return end
      if state.actionWait>0 then state.actionWait=state.actionWait-1; return end
      state.actionWait=nil
    end
    if state.node and game==state.game and screenState()=="textbox" then
      field.pauseForBattle(false)
      if state.paused then afterBattle(game,state.paused) end
      return
    end
    local world, p = available(game, true)
    if state.stick then
      local down = state.stick
      if not p or session.touchDown ~= down or down.blockedUntilRelease
          or down.localMap.overview ~= session.localMap and down.localMap.crossed ~= session.mapId
          or not display.touchGuard:allow(love.timer.getTime(), down.epoch)
          or not p.moving and not idle(world) then return display.stopWalk() end
      local dir = down.localMap.dir
      runButton(game, dir and not p.biking and down.localMap.run and (not p.moving or state.runToken))
      if dir and (not p.moving or p.biking and display.gen3 and display.gen3.hoenn) then
        state.token = mod.input:press(game, dir)
      end
      return
    end
    if not p and game==state.game and state.world and (state.world.engaging or state.player.inputLocked
        or display.gen3 and game.phase~="field" or not state.player.moving and not idle(state.world)) then
      return field.pauseForBattle(false)
    end
    if game ~= state.game or world ~= state.world or p ~= state.player or session.mapId ~= state.mapId then
      return display.stopWalk()
    end
    if p.moving then
      field.ride(state,p)
      local node=state.node
      if not node.next or p.targetX ~= node.next.x or p.targetY ~= node.next.y then
        -- A short redirect can leave too little room to brake. Follow
        -- the native coast without pressing anything, then plan afresh.
        if not (p.biking and p.bikeType=="mach" and not p.jumping and p.targetX and p.targetY)
            or state.finish or state.landing then return display.stopWalk() end
        state.request=state.search and state.search.touch or state.request
        state.coasting,state.search,state.enter=true,nil,nil
        state.node={x=p.cellX,y=p.cellY,next={x=p.targetX,y=p.targetY,dir=p.facing}}
      end
      return
    end
    if not idle(world) then return field.pauseForBattle(false) end
    if state.options and state.options.menu or session.touchDown and (session.touchDown.redirect or session.touchDown.journey) then
      runButton(game, false)
      return
    end
    field.advance(state,p)
    local node=state.node
    if p.cellX ~= node.x or p.cellY ~= node.y or state.wait >= 18 then return display.stopWalk() end
    if state.coasting then
      state.coasting=nil
      return accept(search(world,p,{overview=state.request.overview,x=state.tx,y=state.ty,
        edge=state.edge,visible=state.request.visible}))
    end
    if state.search then
      runButton(game,false)
      node=accept(resume(state.search))
      if not node then return end
    end
    if state.landing then
      runButton(game,false)
      local size=state.landing
      state.landing=nil
      node=accept(search(world,p,{overview={mapId=session.mapId,width=size.w,height=size.h},x=state.tx,y=state.ty}))
      if not node then return end
    end
    local finish = state.finish
    if finish and finish.person then
      local o = finish.overview
      local current = Targets.current(world,finish.person)
      if not current then return display.stopWalk() end
      if finish.blocked and current.npc.moving then return waitForPerson(finish) end
      if current ~= finish.person or finish.blocked then
        -- Reconsider at cell boundaries only. Never chase off into the
        -- dark or keep the player walking after a wandering NPC indefinitely.
        if o.cave or finish.corrections>=3 then return display.stopWalk() end
        local goals = Targets.talkCells(world,o,current)
        finish.corrections,finish.person=finish.corrections+1,current
        node=accept(search(world,p,{overview=o,x=current.x,y=current.y,goals=goals,person=current}))
        if not node then return end
      end
      if not node.next and Targets.waitForStep(current) then
        return waitForPerson(finish)
      end
    end
    local dest = node.next
    if not dest and finish then
      runButton(game,false)
      if session.touchDown or game.input:isDown("b") then return display.stopWalk() end
      if finish.person or finish.read then
        if finish.read then
          if display.travelTargets.ready(finish.read,p,finish)~="ready" then return display.stopWalk() end
        elseif not Targets.present(world, finish.person) or Targets.talkCells(world,finish.overview,
            finish.person)[node.y*finish.overview.width+node.x] ~= finish.dir then return display.stopWalk() end
        if p.facing == finish.dir then
          if (p.turnTimer or 0)>0 then return end
          display.stopWalk()
          display.touchGuard.pending = true
          mod.input:tap(game,"a")
          return
        end
      else
        if not field.transitionReady(world,finish) then return display.stopWalk() end
      end
      state.wait = state.wait + 1
      if state.gate then field.expectExit(state,state.gate) end
      state.token = mod.input:press(game,finish.dir)
      return
    end
    if not dest or not dest.dir then return display.stopWalk() end
    if field.explorerBike(world,p,dest) then
      runButton(game,false)
      return
    end
    local ok,_,action,script=state.enter(node.x,node.y,dest.x,dest.y,dest.dir,p.currentElevation)
    if not ok or action and action~=dest.action then
      -- A walker may have moved into the path since the plan was made.
      -- Retry the exact landing only, never snap to a different target.
      if finish and not state.gate or state.replans>=2 then return display.stopWalk() end
      runButton(game,false)
      state.replans=state.replans+1
      state.node={x=p.cellX,y=p.cellY}
      local request=(state.gate or state.request.arrival) and gateRequest(state.request) or
        {overview=state.request.overview,x=state.tx,y=state.ty,edge=state.edge,visible=state.request.visible}
      state.gate,state.armedGate,state.finish=nil,nil,nil
      accept(search(world,p,request))
      return
    end
    state.wait = state.wait + 1
    if action then
      runButton(game,false)
      if not field.interact(state,game,p,dest,action,script) then
        display.stopWalk()
        field.blocked()
      end
      return
    end
    field.repel(world,dest)
    if state.gate and not dest.next then field.expectExit(state,state.gate) end
    runButton(game, state.run and not p.biking)
    state.token = mod.input:press(game, dest.dir)
  end

  -- Hold on the player, then lift to interact once. Short taps still scan.
  -- Revalidate on release so a dialog opening under the thumb never gets A.
  function display.releasePlayer(down)
    local drag = down.localMap
    if not drag or not drag.onPlayer or drag.moved or drag.person
        or not display.Home.longPress(love.timer.getTime() - down.at, 0, 0) then return false end
    local world, p = available(display.sourceGame)
    if p and not p.moving and idle(world) and session.localMap == drag.overview
        and p.cellX == drag.playerX and p.cellY == drag.playerY and p.facing == drag.facing then
      display.touchGuard.pending = true
      mod.input:tap(display.sourceGame, "a")
    end
    return true
  end

  -- Gen 3 runs synchronous map setup scripts inside a seamless load.
  -- Revalidate the live field before issuing any more movement.
  mod.events:on("script.started",function(payload)
    if display.ds and display.ds.four then return ds.scriptStarted(payload) end
    if not state.actionWait and not (display.gen3 and state.crossing) then field.pauseForBattle(false) end
  end)

  mod.events:on("script.ended",function(payload)
    if display.ds and display.ds.four then ds.scriptEnded(payload) end
  end)

  -- The field move owns its message and Gen 1 Surf flash. Other menus cancel.
  local flash,battleReturn
  mod.events:on("screen.pushed",function(payload)
    local top=payload and payload.state
    if state.paused and state.paused.phase=="battle" then return end
    if top and state.paused and state.paused.phase=="gate" and not display.gen3 and not compat.isGen2()
        and getmetatable(top)==require("src.render.Transition") then return end
    if top and (state.node or state.paused) then
      if compat.isBattleScreen(top) then return field.pauseForBattle(true) end
      -- Gen 1 emits battle.ended before pushing its return fade.
      if state.paused and state.paused.phase=="return" and not display.gen3 and not compat.isGen2() then
        battleReturn=battleReturn or getmetatable(require("src.render.Transition").battleReturn(state.paused.game))
        if getmetatable(top)==battleReturn then return end
      end
      if top.screenId=="Gen2BattleTransition"
          or not display.gen3 and not compat.isGen2() and getmetatable(top)==require("src.render.BattleTransition") then
        return field.pauseForBattle(false)
      end
      if top.isTextBox and not state.actionWait then return field.pauseForBattle(false) end
    end
    if state.actionWait and top then
      if top.isTextBox then return end
      if not display.gen3 and not compat.isGen2() and top.isOpaque and top.onDone then
        flash=flash or getmetatable(require("src.render.Transition").whiteFlash(state.game,1))
        if getmetatable(top)==flash then return end
      end
    end
    display.stopWalk()
  end)

  -- The host announces the resolved warp before fading out. A change to
  -- either endpoint cancels the command, just like an unrelated warp.
  local function gateWarp(goal,payload)
    local warp=payload and payload.warp
    if not goal or not warp then return end
    local e,landing=goal.edge,goal.landing
    if not landing or payload.fromMap~=e.from or payload.toMap~=e.to
        or payload.x~=landing.x or payload.y~=landing.y then return end
    -- Gen 3 reports the resolved destination in warp, Gen 1/2 the source.
    local check=display.gen3 and landing or e.warp
    if warp.x~=check.x or warp.y~=check.y or display.gen3 and warp.map~=e.to then return end
    return {mapId=e.from,phase="gate",arriving=true,wait=0,touch=goal.through}
  end

  mod.events:on("player.warped",function(payload)
    local t=state.trip or state
    local saved=gateWarp(t.armedGate,payload)
    if state.trip then
      if t.armedGate or t.gateTarget or t.gateWarp or t.goal and t.goal.through then
        if not saved or t.gateWarp then return display.endJourney() end
        t.gateWarp,t.armedGate=saved,nil
      end
      return
    end
    if not saved then return display.stopWalk() end
    saved.game,saved.run=state.game,state.holdRun
    display.stopWalk()
    state.paused=saved
  end)

  ds = assert(load(mod:read("adapters/ds/walk.lua"), "@kanto_gear/adapters/ds/walk.lua"))()(
    display, session, mod, state, { release = release, run = runButton, available = available, cell = Walk.cell,
      blocked = function(reason) return field.blocked(reason) end })

  for _, event in ipairs({"map.reloaded", "save.loading",
      "session.ending", "checkpoint.restored"}) do
    mod.events:on(event, display.stopWalk)
  end
end
