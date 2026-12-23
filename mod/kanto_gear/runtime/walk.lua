return function(assist, compat, display, mod, screenState, session)
  local Walk = assert(load(mod:read("features/walk.lua"), "@kanto_gear/features/walk.lua"))()
  local Targets = assert(load(mod:read("runtime/field_targets.lua"), "@kanto_gear/runtime/field_targets.lua"))()(compat,display,session)
  local Connections = assert(load(mod:read("runtime/connections.lua"), "@kanto_gear/runtime/connections.lua"))()(compat,display,session)
  display.connections = Connections
  local state = {}
  local buttons = {"up","down","left","right","a","b","start","select"}
  display.walk = state
  display.walkSites = Walk.sites

  local function release()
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
    state.title, state.preview, state.finish = nil, nil, nil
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
    down.localMap = { x = x, y = y, layout = l, overview = model.overview, onPlayer = onPlayer, panOnly = not cell,
      target = { mapFull=true, walkLayout=l, overview=model.overview, sites=model.sites, snap=model.snap },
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
    if not layout.neighbors and layout.tileSize * drag.overview.width <= layout.innerW
        and layout.tileSize * drag.overview.height <= layout.innerH then return true end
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
        or game ~= display.sourceGame or not game or not game.input or game.arena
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
    if display.gen3 then return not display.gen3Field:busy() end
    if compat.isGen2() then return world:acceptsMenuInput() end
    return not (world.emote or world.pikaHop or world.healAnim or world.player.spinning)
  end

  -- Inspect terrain, never call tryMove or dispatch another mod's collision
  -- hook during search. The real movement handler gets the final say.
  local function terrain(world, p, tx, ty)
    local map = world.map
    if display.gen3 then
      local C = display.gen3Field.Collision
      local Forced = require("src.core.game3.forced_movement")
      return function(fx, fy, x, y, dir, elevation)
        if (x ~= tx or y ~= ty) and (C.warpAt(x,y)
            or Forced.isForcedMovementTile(C.behavior(x,y))) then return false end
        -- Each planned step starts at the preceding cell's elevation. Live
        -- checks still start at the actual player's height, even on bridges.
        local level = elevation or p.currentElevation
        if not C.canEnter(display.sourceGame, x, y, { fromX = fx, fromY = fy,
            elevation = level, surfing = p.surfing == true, dir = dir }) then return false end
        if C.nextElevation then level = C.nextElevation(C._mapDef, level, x, y, fx, fy) end
        return true, level
      end
    end
    local gen2 = compat.isGen2()
    local permissions = gen2 and require("src.world.gen2.Permissions")
    local collision = not gen2 and require("src.world.Collision")
    local spinners = session.game.data.field and session.game.data.field.spinners
    local moves = spinners and spinners[map.id] or {}
    return function(fx, fy, x, y, dir)
      local finish = x == tx and y == ty
      if not finish and map:warpAtCell(x,y) then return false end
      if gen2 then
        local tile = map:cellCollision(x,y)
        if not finish and (permissions.isIce(tile) or permissions.currentDirection(tile)
            or permissions.doorForcedDirection(tile)) then return false end
        if not map:stepPermitted(fx,fy,dir) or not map:isWalkable(x,y) then return false end
        if world:npcAt(x,y) then return false end
      else
        if not map:isWalkableCell(x,y) or collision.pairBlocked(map,p,fx,fy,x,y) then return false end
        for _, spin in ipairs(moves) do
          if not finish and spin.x == x and spin.y == y then return false end
        end
      end
      for _, npc in ipairs(world.entities or {}) do
        if npc ~= p and not npc.passable and (npc.cellX == x and npc.cellY == y
            or npc.moving and npc.targetX == x and npc.targetY == y) then return false end
      end
      return true
    end
  end

  local function preview(node, x, y)
    local step, count = node, 0
    while step and step.next do
      step, count = step.next, count + 1
    end
    return {node=node, x=x, y=y, count=node and count}
  end

  -- A guide pin is information, never an instruction to start walking.
  function display.focusTarget(model)
    local pin, o = model.selectedMarker, model.overview
    if not pin or o.cave or o.mapId ~= session.mapId then return end
    state.focus = pin
    local world, p = available(display.sourceGame, true)
    if not p or p.moving or p.biking or not idle(world) then return end
    if math.abs(p.cellX-pin.x)+math.abs(p.cellY-pin.y)==1 then
      state.preview = preview({x=p.cellX, y=p.cellY}, p.cellX, p.cellY)
      return
    end
    local enter = terrain(world, p)
    local node, x, y = Walk.plan(p.cellX, p.cellY, pin.x, pin.y, o.width, o.height,
      function(fx, fy, cx, cy, dir, elevation)
        if cx == pin.x and cy == pin.y then return false end
        return enter(fx, fy, cx, cy, dir, elevation)
      end, {x=pin.x, y=pin.y, adjacent=true})
    if node then state.preview = preview(node, x, y) end
  end

  local function waterTarget(world,edge,x,y)
    if edge then x,y=x-edge.x,y-edge.y end
    if display.gen3 then
      local C=display.gen3Field.Collision
      if edge then return edge.def and C.isWaterOn and C.isWaterOn(edge.def,x,y) end
      return C.isWater and C.isWater(x,y)
    end
    local map=edge and edge.view and edge.view.map or world.map
    return map.isWaterCell and map:isWaterCell(x,y)
  end

  function display.walkTo(model, x, y, run, planning, person)
    local old, actor, oldWorld, oldGame = state.node, state.player, state.world, state.game
    local oldX, oldY = state.tx, state.ty
    if old and not planning then display.stopWalk() end
    local overview, game = model.overview, display.sourceGame
    if not model.mapFull or overview.mapId ~= session.mapId then return end
    local tx, ty, site, nearby = Walk.destination(model, x, y)
    if person then tx,ty,site,nearby = person.x,person.y,nil,nil end
    if not tx or (not person and not planning and not run and tx == oldX and ty == oldY) then return end
    local world, p = available(game, true)
    if not p or (old and (actor ~= p or oldWorld ~= world or oldGame ~= game)) then return end
    local sx, sy = p.cellX, p.cellY
    if p.moving then
      -- Only redirect a step we actually requested. Native movement owns
      -- the landing, including any encounter or warp that cancels our path.
      if not old or not old.next or p.targetX ~= old.next.x or p.targetY ~= old.next.y then return end
      sx, sy = p.targetX, p.targetY
    elseif not idle(world) then return end
    local edge = not person and Walk.neighbor(overview,tx,ty)
    -- Check the pointed tile before land snapping. The ordinary walker
    -- cannot board Surf and may substitute the adjacent shore instead.
    if not person and not site and not overview.cave and not p.underwater
        and (tx~=sx or ty~=sy) and waterTarget(world,edge,tx,ty) then
      local canSurf=p.surfing or display.canSurf()
      if planning then return {x=tx,y=ty,node=canSurf and {x=tx,y=ty} or nil} end
      if not canSurf then return display.endJourney("NEED SURF") end
      return display.surfTo(edge,tx,ty,p.biking)
    end
    if p.biking then return end
    local finish, goals
    if person then
      person = Targets.current(world,person)
      if not person then return end
      tx,ty = person.x,person.y
      goals = Targets.talkCells(world, overview, person)
      finish = {person=person, overview=overview, corrections=0}
    elseif not edge then
      local dir, door = Targets.transition(world,tx,ty)
      if dir then
        finish = {dir=dir, x=tx, y=ty, door=door}
        if door then ty = ty+1 end
        goals = { [ty*overview.width+tx]=dir }
        nearby = nil
      end
    end
    local enter = terrain(world, p, not person and tx, not person and ty)
    if edge then enter = Connections.enter(overview,edge,world,p,enter) end
    if overview.cave then
      local cave, layout, player = overview.cave, model.walkLayout, { x = p.cellX, y = p.cellY }
      if not cave.visible(layout, player, x, y) then return end
      local check = enter
      enter = function(fx, fy, cx, cy, dir, elevation)
        if not cave.visible(layout, player, layout.left + (cx + 0.5) * layout.tileSize,
            layout.top + (cy + 0.5) * layout.tileSize) then return false end
        return check(fx, fy, cx, cy, dir, elevation)
      end
    end
    local node, endX, endY = Walk.plan(sx, sy, tx, ty, overview.width, overview.height, enter, nearby, goals, edge)
    if planning then return preview(node, endX or tx, endY or ty) end
    -- In a narrow passage a walking actor may temporarily block both
    -- the departure and landing cells. Retry only after that step ends.
    if not node and person and person.npc.moving and not overview.cave
        and (person.npc.cellX~=tx or person.npc.cellY~=ty) then
      node,endX,endY = {x=sx,y=sy},sx,sy
      finish.blocked = true
    end
    if not node or (not person and not run and endX==oldX and endY==oldY) then return end
    if p.moving then node = { x = old.x, y = old.y, next = node } end
    if finish then finish.dir = goals[endY*overview.width+endX] end
    state.finish, state.edge, state.landing = finish, edge, nil
    state.focus, state.preview = nil, nil
    state.run = run
    state.tx, state.ty, state.title = endX, endY, site and site.label
    state.node, state.game, state.world, state.player = node, game, world, p
    state.mapId, state.enter, state.wait = session.mapId, enter, 0
    session.dirty = true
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
    if not x and state.aim then return true end
    if x and (x-drag.x)^2+(y-drag.y)^2 >= 36 then target.precise = true end
    if not target.precise then x, y = drag.x, drag.y end
    local cx, cy = Walk.cell(drag.layout, x, y, drag.overview)
    local aim = state.aim
    if aim and aim.cx == cx and aim.cy == cy and aim.precise == target.precise then return true end
    aim = cx and display.walkTo(target, x, y, true, true) or {}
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
    if aim and aim.node and not down.blockedUntilRelease then
      display.walkTo(down.localMap.target, aim.px, aim.py, display.Home.longPress(now-down.at, 0, 0))
    elseif down.redirect then display.stopWalk() end
  end

  mod.events:on("world.stepped", function()
    local drag = session.touchDown and session.touchDown.localMap
    if state.aim or state.focus and not (drag and drag.moved) then display.stopWalk() end
  end)

  local function waitForPerson(finish)
    runButton(nil,false)
    finish.wait = (finish.wait or 0)+1
    if finish.wait>60 then display.stopWalk() end
  end

  -- Recomp emits map.entered before it starts the crossing step. Carry
  -- only the commanded seam across it, never a warp or an unrelated load.
  function display.crossMap(payload)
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
    state.edge, state.enter, state.wait = nil, nil, 0
    return true
  end

  display.walkField = {targets=Targets, available=available, idle=idle, terrain=terrain, transition=Targets.transition}

  function display.stepWalk(game)
    if not state.node and not state.stick then return end
    if state.crossing then
      state.crossing = nil
      if display.gen3 and session.game.world and session.game.world.map.id ~= session.mapId then
        display.gen3.syncScreens()
      end
    end
    -- Drop only our own button before looking for overlapping physical input.
    release()
    local world, p = available(game, true)
    if state.stick then
      local down = state.stick
      if not p or session.touchDown ~= down or down.blockedUntilRelease
          or down.localMap.overview ~= session.localMap and down.localMap.crossed ~= session.mapId
          or not display.touchGuard:allow(love.timer.getTime(), down.epoch)
          or not p.moving and not idle(world) then return display.stopWalk() end
      local dir = down.localMap.dir
      runButton(game, dir and down.localMap.run and (not p.moving or state.runToken))
      if dir and not p.moving then state.token = mod.input:press(game, dir) end
      return
    end
    if game ~= state.game or world ~= state.world or p ~= state.player or session.mapId ~= state.mapId then
      return display.stopWalk()
    end
    local node = state.node
    if p.moving then
      if not node.next or p.targetX ~= node.next.x or p.targetY ~= node.next.y then display.stopWalk() end
      return
    end
    if not idle(world) then return display.stopWalk() end
    if session.touchDown and session.touchDown.redirect then
      runButton(game, false)
      return
    end
    if node.next and p.cellX == node.next.x and p.cellY == node.next.y then
      node = node.next
      state.node, state.wait = node, 0
    end
    if p.cellX ~= node.x or p.cellY ~= node.y or state.wait >= 18 then return display.stopWalk() end
    if state.landing then
      local size = state.landing
      state.landing = nil
      state.enter = terrain(world,p,state.tx,state.ty)
      node = Walk.plan(p.cellX,p.cellY,state.tx,state.ty,size.w,size.h,state.enter)
      if not node then return display.stopWalk() end
      state.node,session.dirty = node,true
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
        local nextPath,x,y = Walk.plan(p.cellX,p.cellY,current.x,current.y,o.width,o.height,state.enter,nil,goals)
        if not nextPath and current.npc.moving then
          finish.blocked = true
          return waitForPerson(finish)
        end
        if not nextPath then return display.stopWalk() end
        finish.blocked = nil
        finish.corrections,finish.person,finish.dir = finish.corrections+1,current,goals[y*o.width+x]
        node,state.node,state.tx,state.ty,state.wait = nextPath,nextPath,x,y,0
        session.dirty = true
      end
      if not node.next and Targets.waitForStep(current) then
        return waitForPerson(finish)
      end
    end
    local dest = node.next
    if not dest and finish then
      runButton(game,false)
      if session.touchDown or game.input:isDown("b") then return display.stopWalk() end
      if finish.person then
        if not Targets.present(world, finish.person) or Targets.talkCells(world,finish.overview,
            finish.person)[node.y*finish.overview.width+node.x] ~= finish.dir then return display.stopWalk() end
        if p.facing == finish.dir then
          if (p.turnTimer or 0)>0 then return end
          display.stopWalk()
          display.touchGuard.pending = true
          mod.input:tap(game,"a")
          return
        end
      else
        local dir,door = Targets.transition(world,finish.x,finish.y)
        if dir ~= finish.dir or door ~= finish.door then return display.stopWalk() end
      end
      state.wait = state.wait + 1
      state.token = mod.input:press(game,finish.dir)
      return
    end
    if not dest or not dest.dir
        or not state.enter(node.x, node.y, dest.x, dest.y, dest.dir) then return display.stopWalk() end
    state.wait = state.wait + 1
    runButton(game, state.run)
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
  mod.events:on("script.started",function()
    if not (display.gen3 and state.crossing) then display.stopWalk() end
  end)

  for _, event in ipairs({"map.reloaded", "player.warped", "save.loading", "screen.pushed",
      "battle.started", "session.ending", "checkpoint.restored"}) do
    mod.events:on(event, display.stopWalk)
  end
end
