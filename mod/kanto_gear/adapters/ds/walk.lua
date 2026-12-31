return function(display, session, mod, state, hands)
  local M = {}
  local ways = { { "up", 0, -1 }, { "down", 0, 1 }, { "left", -1, 0 }, { "right", 1, 0 } }
  local walls, wallMap = {}, nil

  function M.plan(rows, width, height, sx, sy, tx, ty, blocked, shut, visible)
    local function open(x, y)
      if x < 0 or y < 0 or x >= width or y >= height then return false end
      local at = y * width + x
      if x == sx and y == sy then return true end
      if blocked[at] or visible and not visible(x,y) then return false end
      local tile = rows[y + 1]:sub(x + 1, x + 1)
      if tile == "+" then return x == tx and y == ty end
      return tile == "." or tile == "~" and rows[sy + 1]:sub(sx + 1, sx + 1) == "~"
    end
    if sx < 0 or sy < 0 or sx >= width or sy >= height or not open(tx, ty) then return end
    local far, queue, at = { [ty * width + tx] = 0 }, { tx, ty }, 1
    while queue[at] and not far[sy * width + sx] do
      local x, y = queue[at], queue[at + 1]
      at = at + 2
      local cost = far[y * width + x] + 1
      for _, way in ipairs(ways) do
        local fx, fy = x - way[2], y - way[3]
        local key = fy * width + fx
        if open(fx, fy) and not far[key] and not shut[key .. way[1]] then
          far[key] = cost
          queue[#queue + 1], queue[#queue + 2] = fx, fy
        end
      end
    end
    local left = far[sy * width + sx]
    if not left then return end
    local first = { x = sx, y = sy }
    local node, count = first, left
    while left > 0 do
      local pick
      for _, way in ipairs(ways) do
        local nx, ny = node.x + way[2], node.y + way[3]
        if nx >= 0 and ny >= 0 and nx < width and ny < height and far[ny * width + nx] == left - 1
            and not shut[(node.y * width + node.x) .. way[1]] and (not pick or way[1] == node.dir) then
          pick = { x = nx, y = ny, dir = way[1] }
        end
      end
      node.next = pick
      node, left = pick, left - 1
    end
    return first, count, node
  end

  local function tile(overview, x, y)
    local row = overview.rows[y + 1]
    return x >= 0 and row and row:sub(x + 1, x + 1) or ""
  end

  local function learned(mapId)
    if wallMap ~= mapId then walls, wallMap = {}, mapId end
    return walls
  end

  local function solid(overview)
    local out = {}
    for _, marker in ipairs(overview.markers or {}) do
      if marker.kind == "trainer" or marker.kind == "item" then out[marker.y * overview.width + marker.x] = true end
    end
    return out
  end

  local function railKey(row)
    local rail = row.rail
    return rail and ("%s:%s:%s"):format(rail.line, rail.distance, rail.lane) or row.x .. "," .. row.y
  end

  local function railRoute(overview, position, x, y, fx, fy)
    local origin = display.ds.origin or { x = 0, y = 0 }
    local root = { x = position.x, y = position.y, rail = position.rail, key = railKey(position), cost = 0 }
    local queue, seen, best, score, at = { root }, { [root.key] = true }, nil, nil, 1
    while queue[at] and at <= 3000 do
      local node = queue[at]
      at = at + 1
      local near = (node.x - x) ^ 2 + (node.y - y) ^ 2
      local reach = (node.x - fx) ^ 2 + (node.y - fy) ^ 2
      if near < 2.5 and (not score or reach < score) then best, score = node, reach end
      if near == 0 then break end
      if not node.warp then
        for _, way in ipairs(ways) do
          local to = mod.world:canStep(node.x + origin.x, node.y + origin.y, way[1], node.from or position.rail and { rail = position.rail } or nil)
          if to and (to.mapId == overview.mapId) then
            local child = { x = to.x - origin.x, y = to.y - origin.y, rail = to.rail, from = to, back = node, dir = way[1],
              warp = to.warp, cost = node.cost + 1 }
            child.key = railKey(child)
            if not seen[child.key] then seen[child.key] = true; queue[#queue + 1] = child end
          end
        end
      end
    end
    if not best then return {} end
    local count, last, node = best.cost, best.dir, best
    while node.back do
      node.back.next = { x = node.x, y = node.y, key = node.key, dir = node.dir, next = node.next }
      node = node.back
    end
    return { node = node, x = best.x, y = best.y, count = count, dir = last }
  end

  local function sight(overview,position)
    if not overview.cave then return end
    local grid={left=0,top=0,tileSize=2}
    return function(x,y) return overview.cave.visible(grid,position,2*x+1,2*y+1) end
  end

  local function route(overview, position, x, y, fx, fy, beside)
    if position.rail then return not beside and mod.world.canStep and railRoute(overview, position, x, y, fx, fy) or {} end
    local sx, sy = position.x, position.y
    local visible=sight(overview,position)
    if visible and not visible(x,y) then return {} end
    local goals = {}
    for dy = -1, 1 do
      for dx = -1, 1 do
        local near = dx == 0 and dy == 0
        local letter = tile(overview, x + dx, y + dy)
        if letter ~= "" and letter ~= " " and not (beside and (near or dx ~= 0 and dy ~= 0)) then
          local cost = (x + dx - fx) ^ 2 + (y + dy - fy) ^ 2
          if near then cost = -1 elseif letter == "+" then cost = cost - 1 end
          if near or cost < 1.51 then goals[#goals + 1] = { x = x + dx, y = y + dy, cost = cost } end
        end
      end
    end
    table.sort(goals, function(a, b)
      if a.cost ~= b.cost then return a.cost < b.cost end
      return a.y * overview.width + a.x < b.y * overview.width + b.x
    end)
    local blocked, shut = solid(overview), learned(overview.mapId)
    for _, goal in ipairs(goals) do
      local first, count, last = M.plan(overview.rows, overview.width, overview.height, sx, sy, goal.x, goal.y, blocked, shut, visible)
      if first then
        return { node = first, x = goal.x, y = goal.y, count = count, dir = last.dir, warp = tile(overview, goal.x, goal.y) == "+" }
      end
    end
    return {}
  end

  local function hold(dir)
    if state.held == dir and (state.token or not dir) then return end
    hands.release()
    state.held = dir
    if dir then state.token = mod.input:press(display.sourceGame, dir) end
  end

  local function touched(game)
    for _, key in ipairs({ "up", "down", "left", "right", "a", "b", "start", "select" }) do
      if key ~= state.held and not (key == "b" and state.runToken) and game.input:isDown(key) then return true end
    end
  end

  local function follow(position)
    local node, key = state.node, railKey(position)
    local function here() return node.key and node.key == key or not node.key and node.x == position.x and node.y == position.y end
    for _ = 1, 4 do
      if not node or here() then break end
      node = node.next
    end
    if not node or not here() then return false end
    if node ~= state.node then
      state.node, state.wait, state.replans, session.dirty = node, 0, 0, true
    end
    return true
  end

  local function start(overview, plan, run)
    state.bikeAttempt = nil
    state.focus, state.preview, state.paused, state.finish = nil, nil, nil, nil
    state.node, state.tx, state.ty, state.holdRun = plan.node, plan.x, plan.y, run
    state.game, state.mapId, state.overview = display.sourceGame, overview.mapId, overview
    state.warp, state.lastDir, state.wait, state.replans, state.strays = plan.warp, plan.dir, 0, 0, 0
    session.dirty = true
  end

  -- A player tap normally scans. On a directional exit the path has
  -- zero steps, but the game still needs one input to cross the mat.
  function display.tryStandingExit(model, x, y)
    local ds, game = display.ds, display.sourceGame
    if not ds or not ds.four or not model.mapFull or not model.player
        or model.overview.mapId ~= session.mapId or state.node or state.stick then return end
    local cx, cy = hands.cell(model.walkLayout, x, y, model.overview)
    if not cx or cx ~= model.player.x or cy ~= model.player.y
        or not hands.available(game, true) or game.motion or game.route or mod.world:isBusy() then return end
    local pos, p = ds:current(), game.player
    if not pos or pos.mapId ~= session.mapId or pos.x ~= cx or pos.y ~= cy
        or not p or not game.world.leadsOut then return end
    local exit, dir = game.world:leadsOut(p.map, p.x, p.z)
    if not exit or not dir then return end
    display.stopWalk()
    state.message, state.untilTime = nil, nil
    start(model.overview, {node={x=cx,y=cy},x=cx,y=cy,warp=true,dir=dir}, false)
    session.dirty = true
    return true
  end

  function M.preview(overview, x, y, selected)
    local position = display.ds:current()
    if not position or position.mapId ~= overview.mapId then return end
    local ds=display.ds
    if ds.four and selected and selected.kind=="item" and not selected.remote
        and not selected.done and type(selected.id)=="string" and selected.mapId==position.mapId
        and selected.id:sub(1,#position.mapId+5)==position.mapId.."_obj_" then
      -- A ground item may be behind a live actor or water. Copy the native
      -- path without installing it, or ask Travel for a field approach.
      local native,reason,approach=ds:pickupRoute(selected)
      if native and native.nodes then
        local node
        for i=#native.nodes,1,-1 do
          local step=native.nodes[i]
          node={x=step.x-ds.origin.x,y=step.z-ds.origin.y,dir=step.dir,next=node}
        end
        local last=native.nodes[#native.nodes]
        state.preview={node=node,x=last.x-ds.origin.x,y=last.z-ds.origin.y,count=#native.nodes-1}
      elseif approach then
        state.preview={job=display.previewFieldTrip(display.sourceGame,x,y,nil,approach),
          start=position}
      else
        display.endJourney(reason or "PATH BLOCKED")
      end
      return
    end
    local plan = route(overview, position, x, y, x, y, true)
    if plan.node then state.preview = plan end
  end

  -- A local tile flood cannot model a multi-cell field move. Pass taps
  -- across these obstacles to the same live planner as region journeys.
  local function acrossBarrier(world,p,x,z)
    if x~=p.x and z~=p.z then return false end
    local n=math.abs(x-p.x)+math.abs(z-p.z)
    if n<2 or n>64 then return false end
    local dx,dz=(x-p.x)/n,(z-p.z)/n
    for i=1,n-1 do
      local attr=(world:tile(p.map,p.x+i*dx,p.z+i*dz) or 0)%256
      if p.travel=="surf" then
        if attr==17 or (attr==19 and dx==0) then return true end
      elseif attr==(dx==0 and 75 or 76) then return true end
    end
    return false
  end

  -- A local tap can use the multi-map planner for a crossing or
  -- field move. Repeating that tap stops just like a local walk.
  function display.atExplorerGoal(model,x,y,trip)
    local point=trip.target and trip.target.point
    local origin=display.ds and display.ds.origin
    if not x or not y or not point or not point.explorer or not model or not model.mapFull or not model.walkLayout
        or not origin or origin.mapId~=session.mapId or model.overview.mapId~=session.mapId then return false end
    local cx,cy=hands.cell(model.walkLayout,x,y,model.overview)
    return cx~=nil and cx+origin.x==point.worldX and cy+origin.y==point.worldZ
  end

  -- Check the native A-button result at the proposed approach. Guest
  -- layouts cannot be edited. The game still asks for confirmation.
  local function decoration(game, ds, overview, x, z)
    local p, world = game.player, game.world
    local cell = world:cell(p.map,x,z)
    if not cell or not cell.covered or not cell.covered[x%32+z%32*32] then return end
    if not overview.editableBlocks() then return false end
    local goal = {map=p.map,x=x,z=z,use=true,gearBlocks=cell.covered,editable=overview.editableBlocks}
    local path = ds.route.plan(game,p,goal)
    local last = path and path.face and path.nodes[#path.nodes]
    if last then
      local at = setmetatable({map=last.map,x=last.x,z=last.z,y=last.y,dir=path.face},{__index=p})
      local kind, script = game.events:ahead(at)
      if kind=="script" and script==8801 then return path end
    end
    return false
  end

  -- Route.follow can replace the path around a moving actor while
  -- retaining the goal. Track only requests initiated by Gear.
  local interactions = setmetatable({}, {__mode="k"})
  function display.followInteraction(path, replan, options)
    local game = display.sourceGame
    if path.goal and replan and not path.gearLift then
      interactions[path.goal] = {game=game, player=game.player, mapId=session.mapId,
        map=game.player.map, replan=replan, options=options or display.explorerControls()}
    end
    game.route=path
  end

  function M.walkTo(model, x, y, run, planning, person)
    local overview, game = model.overview, display.sourceGame
    local l = model.walkLayout
    if not model.mapFull or not l or overview.mapId ~= session.mapId then return end
    local cx, cy = hands.cell(l, x, y, overview)
    -- Only the actual touch has to be in the viewport. The entrance under
    -- a visible pin or upper stair may be just below its bottom edge.
    local entrance
    if cx and not person and display.ds.four and model.sites and not model.precise
        and cx>=0 and cy>=0 and cx<overview.width and cy<overview.height
        and tile(overview,cx,cy)==" " and not display.readTile(model,x,y) then
      local tx,ty,site=display.walkDestination(model,x,y)
      if site then cx,cy,entrance=tx,ty,true end
    end
    local oldX, oldY = state.tx, state.ty
    if not planning then display.stopWalk() end
    if not cx or not planning and not run and cx == oldX and cy == oldY then return end
    if not hands.available(game, true) then return end
    local busy, why = mod.world:isBusy()
    if busy and why ~= "moving" then return end
    local position = display.ds:current()
    if not position or position.mapId ~= overview.mapId or cx == position.x and cy == position.y then return end
    local ds = display.ds
    local visible=sight(overview,position)
    if visible and (not visible(cx,cy) or not overview.cave.visible(l,position,x,y)) then return end
    local function usable(path)
      if not path or not (path.face or path.gearLift) then return false end
      if visible then
        for _,node in ipairs(path.nodes) do
          if not visible(node.x-ds.origin.x,node.z-ds.origin.y) then return false end
        end
      end
      return true
    end
    -- A new destination replaces the previous tap's warning, including
    -- routes to an actor that Game4 takes over directly.
    if not planning and state.message then
      state.message,state.untilTime,session.dirty=nil,nil,true
    end
    local previous
    if ds.four and ds.route then
      if not planning then
        previous=game.route
        game.route, game.tapMark = nil, nil
      end
      if overview.refreshBlocks and overview.refreshBlocks() then walls = {} end
      if not person then
        for _,marker in ipairs(model.markers or {}) do
          if (marker.kind=="person" or marker.border) and marker.x==cx and marker.y==cy then person=marker; break end
        end
      end
      if person and person.partner then
        if not planning and not busy and ds:talkPartner(person) then session.dirty = true end
        return
      end
      if person and person.border then
        if planning or busy or not overview.connectedLand or not ds.origin
            or overview.connectedLand(person.x,person.y)~=person.border then return end
        local target=display.travelTargets.interaction(person)
        if not target then return hands.blocked("PATH BLOCKED") end
        return display.beginJourney({id=person.mapId,name=ds:mapName(person.mapId),ds=person.border,
          interaction=target,point={explorer=true,seam=true,interact=true,worldX=person.x+ds.origin.x,
            worldZ=person.y+ds.origin.y}},false,display.explorerControls())
      end
      local outside=overview.connectedLand and (cx<0 or cy<0 or cx>=overview.width or cy>=overview.height)
      local neighbor=outside and overview.connectedLand(cx,cy) or nil
      if outside and (not neighbor or not ds.origin or person) then return end
      if not person and (not busy or neighbor) and ds.origin then
        local p=game.player
        local tx,tz=cx+ds.origin.x,cy+ds.origin.y
        if overview.refreshBlocks and not planning then
          local path = decoration(game,ds,overview,tx,tz)
          if path ~= nil then
            if usable(path) then game.route = path; return end
            return hands.blocked()
          end
        end
        local water=not neighbor and tile(overview,cx,cy)=="~" and p.travel~="surf"
        if neighbor or water or acrossBarrier(game.world,p,tx,tz) then
          local reason=water and ds:surfRequirement()
          if planning then
            if reason then return {x=cx,y=cy,reason=reason,fieldMove=true} end
            return {x=cx,y=cy,job=display.previewFieldTrip(game,cx,cy,neighbor),fieldMove=true}
          end
          if reason then return hands.blocked(reason) end
          local opts=display.explorerControls()
          if run and opts.mode=="walk" then opts=setmetatable({mode="run"},{__index=opts}) end
          local id=neighbor and ds.ids.map(neighbor) or overview.mapId
          local name=display.knownMap(id) and ds:mapName(id) or ds.translate("UNKNOWN AREA")
          return display.beginJourney({id=id,name=name,ds=neighbor or p.map,
            point={explorer=true,x=cx,y=cy,worldX=tx,worldZ=tz,kind="cell",seam=neighbor~=nil}},false,opts)
        end
        local furniture=game.events and game.events.furniture
        local attr=furniture and game.world:tile(p.map,tx,tz)
        local use=attr and furniture[attr%256]
        local sign
        for _,marker in ipairs(overview.markers or {}) do
          if marker.kind=="sign" and marker.x==cx and marker.y==cy then use,sign=true,marker;break end
        end
        local scene=not outside and overview.fieldEvents and overview.fieldEvents[cy*overview.width+cx]
        -- Game4 opens a PC only from below. The monitor occupies a solid
        -- backdrop in the Center and a second PC tile in the Day Care.
        if not planning and not outside and not entrance and not scene and not sign
            and (attr==0x8080 and not use or attr==0x8083 and use==2010)
            and cy+1<overview.height and furniture[131]==2010
            and game.world:tile(p.map,tx,tz+1)==0x8083
            and (not visible or visible(cx,cy+1)) then
          tz,use=tz+1,true
        end
        if scene and not use and not planning then
          local path=ds:interactionRoute(scene)
          if usable(path) then
            display.followInteraction(path, not visible and function() return ds:interactionRoute(scene) end)
            return
          end
        end
        if use and not planning then
          local path=ds.route.plan(game,p,{map=p.map,x=tx,z=tz,use=true})
          if usable(path) then
            display.followInteraction(path, sign and not visible and function() return ds:interactionRoute(sign) end)
            return
          end
          return hands.blocked()
        end
      end
      if person and person.npc and not planning then
        local p = game.player
        for _,actor in ipairs(game.world:objects(p.map)) do
          if actor == person.npc and not busy and (not person.script or actor.script==person.script)
              and not actor.passable and game.world:level(p.map,actor,p.y) then
            -- Let the host test the actual A-button target, including counters.
            local goal = {map=p.map,x=actor.x,z=actor.z,actor=actor,use=true}
            local path,reason = ds:fieldRoute(goal)
            if reason then return hands.blocked(reason) end
            if usable(path) and (not visible or visible(actor.x-ds.origin.x,actor.z-ds.origin.y)) then
              local row={kind="person",mapId=overview.mapId,npc=actor,script=actor.script}
              display.followInteraction(path, not visible and function() return ds:interactionRoute(row,true) end)
              return
            end
          end
        end
        return hands.blocked()
      end
    end
    local fx, fy = (x - l.left) / l.tileSize - 0.5, (y - l.top) / l.tileSize - 0.5
    if model.precise or entrance then fx, fy = cx, cy end
    local plan = route(overview, position, cx, cy, fx, fy)
    if planning then return plan end
    if not plan.node or plan.count == 0 then
      -- A stray terrain tap after a dialogue can land inside solid trees.
      -- Keep the live Gear interaction only if no replacement exists.
      local request=previous and interactions[previous.goal]
      if not plan.node and request and request.game==game and request.player==game.player
          and request.map==game.player.map and request.mapId==session.mapId then
        game.route=previous
      end
      return hands.blocked()
    end
    if not run and plan.x == oldX and plan.y == oldY then return end
    start(overview, plan, run)
  end

  -- Game4 clears its native route when a field script takes control.
  -- Preserve Gear's request across Repel expiry and trainer sight. The
  -- latter takes control several seconds before battle.started.
  function M.scriptStarted(event)
    local game=display.sourceGame
    if not game or not event or not event.ctx or event.ctx.game~=game then return end
    if state.paused and state.paused.phase=="expiry" then return display.stopWalk() end
    if session.page~="LOCAL" or state.paused or not game.route then return end
    local goal=game.route.goal
    local request=interactions[goal]
    if not request or request.player~=game.player or request.mapId~=session.mapId then return end
    if event.key==3739 then
      local npc=event.ctx.npc
      local eyes=game.events and game.events.eyes
      if not npc or not npc.trainer or not eyes or not eyes[1] or eyes[1].actor~=npc
          or goal.actor==npc or request.map~=game.player.map then return end
      request.sighting,request.phase=npc,"approach"
    elseif event.key==2022 then
      local speed=request.options.textSpeed
      if speed~="fast" and speed~="read" then return end
      request.phase="expiry"
    else return end
    game.route=nil
    display.stopWalk()
    request.idle=0
    state.paused=request
  end

  function M.scriptEnded(event)
    local saved=state.paused
    if not saved or not event or not event.ctx or event.ctx.game~=saved.game then return end
    if saved.sighting then
      if event.key~=3739 or event.ctx.npc~=saved.sighting then return end
      local trainers=saved.player.trainers
      if saved.phase~="return" or not trainers or not trainers[tostring(saved.sighting.trainer)] then
        return display.stopWalk()
      end
      saved.sighting=nil
    elseif saved.phase~="expiry" or event.key~=2022 then return end
    if not event.completed then return display.stopWalk() end
    saved.phase="return"
  end

  function M.pause()
    if state.paused then return end
    local game=display.sourceGame
    local goal=game.route and game.route.goal
    local request=goal and interactions[goal]
    if request and request.player==game.player and game.battle and not game.battle.trainer
        and not (game.events and game.events.thread) and session.page=="LOCAL" then
      game.route=nil
      display.stopWalk()
      request.phase,request.idle="battle",0
      state.paused=request
      return
    end
    if not state.node or state.finish then return display.stopWalk() end
    local saved = { game = state.game, mapId = state.mapId, x = state.tx, y = state.ty, run = state.holdRun,
      overview = state.overview, phase = "battle", idle = 0 }
    display.stopWalk()
    state.paused = saved
  end

  local function resume(game, saved)
    if game ~= saved.game or session.mapId ~= saved.mapId then return display.stopWalk() end
    if saved.sighting then
      if game.player~=saved.player or game.player.map~=saved.map or not game.events
          or game.events.id~=3739 or not game.events.thread then return display.stopWalk() end
      return
    end
    if saved.phase=="expiry" then
      if not game.events or game.events.id~=2022 or not game.events.thread or game.player~=saved.player
          or session.page~="LOCAL" or game.battle or touched(game) then return display.stopWalk() end
      if not session.touchDown and not saved.options.menu and not display.noticeShadeActive() then
        display.ds:advanceTravelText(saved.options,game)
      end
      return
    end
    -- Respect manual steering during the fade back to the field.
    if saved.phase=="return" and not game.battle and touched(game) then return display.stopWalk() end
    if session.battle or mod.world:isBusy() then saved.idle = 0; return end
    if touched(game) or session.page ~= "LOCAL" or not display.explorer.mapFull then return display.stopWalk() end
    if not hands.available(game, true) or session.touchDown then saved.idle = 0; return end
    saved.idle = saved.idle + 1
    if saved.idle < 12 then return end
    local position = display.ds:current()
    if not position or position.mapId ~= saved.mapId then return display.stopWalk() end
    if saved.replan then
      display.stopWalk()
      if game.route or game.player~=saved.player or game.player.map~=saved.map or saved.phase~="return" then return end
      local path,reason=saved.replan()
      if not path then return hands.blocked(reason or "PATH BLOCKED") end
      return display.followInteraction(path,saved.replan,saved.options)
    end
    local plan = route(saved.overview, position, saved.x, saved.y, saved.x, saved.y)
    if not plan.node or plan.count == 0 then return display.stopWalk() end
    start(saved.overview, plan, saved.run)
  end

  local function replan(position)
    state.replans, state.strays = state.replans + 1, state.strays + 1
    if state.replans > 6 or state.strays > 24 then display.stopWalk(); return hands.blocked() end
    local plan = route(state.overview, position, state.tx, state.ty, state.tx, state.ty)
    if not plan.node then display.stopWalk(); return hands.blocked() end
    state.node, state.wait, state.lastDir, session.dirty = plan.node, 0, plan.dir or state.lastDir, true
    return true
  end

  local function leave(position)
    local finish = state.finish
    if not finish then
      finish = { wait = 0 }
      -- Both ends of a Game4 ladder can be walkable. Only the host
      -- knows the direction that triggers the warp underfoot.
      local world = display.ds.four and state.game.world
      if world and world.leadsOut then
        local p = state.game.player
        local exit, dir = world:leadsOut(p.map, p.x, p.z)
        if exit and dir then finish[1] = dir end
      end
      if not finish[1] then
        for _, dir in ipairs({ state.lastDir or "down", "down", "up", "left", "right" }) do
          for _, way in ipairs(ways) do
            local letter = way[1] == dir and tile(state.overview, position.x + way[2], position.y + way[3])
            if letter == "" or letter == " " then finish[#finish + 1] = dir end
          end
        end
      end
      state.finish = finish
    end
    finish.wait = finish.wait + 1
    local dir = finish[math.ceil(finish.wait / 30)]
    if not dir then return display.stopWalk() end
    hold(dir)
  end

  function M.stepped()
    -- Game4 follows interaction routes itself. At this point the actual
    -- landing is known, before the host decrements Repel and rolls for wilds.
    local game,ds=display.sourceGame,display.ds
    local goal=game and game.route and game.route.goal
    local request=goal and interactions[goal]
    if request then
      local p=game.player
      if request.game==game and request.player==p and p.map==request.map and p.starter
          and session.mapId==request.mapId and ds.origin and ds.origin.mapId==request.mapId then
        ds:repelBefore(request.options,{x=p.x-ds.origin.x,y=p.z-ds.origin.y})
      end
      return
    end
    -- A travel input can be blocked even after planning succeeds.
    -- Only charge for a completed step on the current leg.
    local trip=state.trip
    if trip and trip.destination then
      local dest=trip.node and trip.node.next
      local p,origin=game.player,ds.origin
      if dest and not dest.action and p and p.starter and p.map==dest.map
          and origin and origin.mapId==session.mapId
          and p.x==origin.x+dest.x and p.z==origin.y+dest.y then
        ds:repelBefore(trip,dest)
      end
      return
    end
    if not state.node or state.finish then return end
    local position = display.ds:current()
    if not position or position.mapId ~= state.mapId or not follow(position) then return hold(nil) end
    local nextNode=state.node.next
    if display.ds.four then
      if not nextNode and display.ds.travel then display.ds.travel.stop(display.sourceGame) end
      if state.options and game==state.game and game.player.starter then ds:repelBefore(state.options,position) end
    end
    hold(nextNode and nextNode.dir or nil)
  end

  -- A patrolling trainer can cross the player's path between two
  -- steps. Wait beside the lane for that one step instead of chasing
  -- the old position and exhausting the host's route retries.
  local function meetPatrol(game)
    local pending=state.patrol
    state.patrol=nil
    if game~=display.sourceGame or not session.active or session.battle or session.touchDown
        or not game:roaming() or touched(game) then return end
    local p=game.player
    if pending and not game.route then
      local goal=pending.goal
      if p~=pending.player or p.map~=goal.map or goal.actor.script~=goal.gearPatrol
          or game.world:object(p.map,goal.actor.id)~=goal.actor then return end
      if game.motion then
        if game.time<pending.untilTime then state.patrol=pending end
        return
      end
      local near=math.abs(p.x-goal.actor.x)+math.abs(p.z-goal.actor.z)==1
      if not near and game.time<pending.untilTime then state.patrol=pending;return end
      goal.x,goal.z=goal.actor.x,goal.actor.z
      local path,why=display.ds:fieldRoute(goal)
      if not path or not path.face then return hands.blocked(why) end
      path.tries=pending.tries
      game.route=path
      return
    end
    local route=game.route
    local goal=route and route.goal
    if not goal or not goal.gearPatrol or p.map~=goal.map then return end
    local actor=goal.actor
    if actor.script~=goal.gearPatrol or game.world:object(p.map,actor.id)~=actor then
      game.route=nil
      return
    end
    -- Game4 counts every step by the trainer against its 12 retries.
    -- On long approaches, grant another window only after the player
    -- actually advanced and closed the gap. A stalled chase still ends.
    local gap=math.abs(p.x-actor.x)+math.abs(p.z-actor.z)
    if not goal.gearGap then
      goal.gearGap,goal.gearX,goal.gearZ=gap,p.x,p.z
    elseif (route.tries or 0)>=8 and gap+2<=goal.gearGap and not route.short
        and (p.x~=goal.gearX or p.z~=goal.gearZ) and (goal.gearWindows or 0)<3 then
      goal.gearGap,goal.gearX,goal.gearZ=gap,p.x,p.z
      goal.gearWindows=(goal.gearWindows or 0)+1
      route.tries=0
    end
    if goal.gearWaited then return end
    local at=game.motion and game.motion.dest or p
    if not at.x or not at.z or at.map~=p.map then return end
    local o=goal.actor
    local dx,dz=at.x-o.x,at.z-o.z
    if math.abs(dx)~=1 or math.abs(dz)~=1 then return end
    if o.dir==(dx==1 and "right" or "left") or o.dir==(dz==1 and "down" or "up") then
      goal.gearWaited=true
      state.patrol={goal=goal,player=p,untilTime=game.time+.65,tries=route.tries}
      game.route=nil
    end
  end

  function M.step(game)
    local goal = game.route and game.route.goal
    -- A field tap installs a native route before the current step ends.
    -- Release Gear's held direction now or Game4 cancels the new route
    -- when the player lands. An old marker can outlive its own route.
    if goal and game.tapMark and game.tapMark.goal == goal
        and (state.node or state.stick or state.paused or state.lift or state.patrol) then
      return display.stopWalk()
    end
    if goal and goal.gearBlocks then
      local cell = game.player.map == goal.map and game.world:cell(goal.map,goal.x,goal.z)
      if not cell or cell.covered ~= goal.gearBlocks or not goal.editable() then game.route = nil end
    end
    if state.patrol or game.route and game.route.goal and game.route.goal.gearPatrol then meetPatrol(game) end
    if state.lift then
      if not session.active or session.touchDown or session.battle or game~=display.sourceGame or touched(game) then
        state.lift=nil
      elseif not game.motion and not game.scene:lifting() then
        local ride=state.lift
        state.lift=nil
        if not game.route then game.route=display.ds:afterLift(ride) end
      end
    end
    if state.paused then return resume(game, state.paused) end
    if not state.node and not state.stick then return end
    local busy, why = mod.world:isBusy()
    if why == "battle" or session.battle then return M.pause() end
    if busy and why ~= "moving" then
      hold(nil); hands.run(game, false)
      if why=="dialog" and state.node and state.options and display.ds.four
          and not session.touchDown and not state.options.menu and not display.noticeShadeActive()
          and display.ds:advanceTravelText(state.options,game) then return end
      state.stuck = (state.stuck or 0) + 1
      if why == "dialog" or state.stick or touched(game) or state.stuck > 240 then display.stopWalk() end
      return
    end
    state.stuck = nil
    if not hands.available(game, true) or touched(game) then return display.stopWalk() end
    local position = display.ds:current()
    if not position then return display.stopWalk() end
    if state.stick then
      local down = state.stick
      -- The gesture keeps its original layout while crossMap records
      -- each seamless connection. A door or unrelated warp still stops it.
      local expected = down.localMap.crossed or down.localMap.overview.mapId
      if session.touchDown ~= down or down.blockedUntilRelease or expected ~= position.mapId
          or not display.touchGuard:allow(love.timer.getTime(), down.epoch) then return display.stopWalk() end
      hands.run(game, down.localMap.dir and down.localMap.run)
      return hold(down.localMap.dir)
    end
    if game ~= state.game or position.mapId ~= state.mapId then return display.stopWalk() end
    if state.finish then return leave(position) end
    if not follow(position) then
      if busy then return hold(nil) end
      if not replan(position) then return end
    end
    local dest = state.node.next
    if not dest then
      if state.warp then return leave(position) end
      if display.ds.travel then display.ds.travel.stop(game) end
      return display.stopWalk()
    end
    local opts=display.explorerControls()
    if display.ds.four and not busy and not game.motion then
      local bike=opts.mode=="bike" and not state.holdRun
      if state.bikeAttempt~=opts.mode and bike~=(game.player.travel=="bike") and not display.ds:contestActive() then
        state.bikeAttempt=opts.mode
        hold(nil)
        if mod.world:useFieldAction("bicycle") then return end
      end
    end
    hands.run(game, state.holdRun or opts.mode == "run")
    hold(dest.dir)
    if busy then return end
    state.wait = state.wait + 1
    if state.wait < 45 then return end
    learned(state.mapId)[(state.node.y * state.overview.width + state.node.x) .. dest.dir] = true
    hold(nil)
    replan(position)
  end

  return M
end
