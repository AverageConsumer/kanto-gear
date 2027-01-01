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
    local ds=display.ds
    local field=ds.generation==5 and ds.game and ds.game.field
    -- The static overview calls the whole passage floor. Block the
    -- live curtain before routing so failed steps never become permanent
    -- walls after the player solves a switch.
    if field and field.curtains and overview.mapId=="ZONE_7" and ds.origin and ds.origin.mapId==overview.mapId then
      for _,gate in ipairs(field:curtains(ds.game.player) or {}) do
        for x=gate.x,gate.x+6 do
          out[(gate.y-ds.origin.y)*overview.width+x-ds.origin.x]=true
        end
      end
    end
    local cave=overview.mapId=="ZONE_195" or overview.mapId=="ZONE_196" or overview.mapId=="ZONE_197"
    if field and (field.solids or cave) and ds.origin and ds.origin.mapId==overview.mapId then
      for _,obj in ipairs(field:actors(ds.game.player)) do
        local size=not obj.passable and not obj.hidden and not obj.rail and field.solids and field.solids[obj.model]
        -- Walking into a crystal starts a push, even from the wrong
        -- side. Only an explicit tap on it should request that action.
        if obj.kind=="stone" then
          out[(obj.y-ds.origin.y)*overview.width+obj.x-ds.origin.x]=true
        elseif size and obj.script==10000 then
          for y=obj.y-size.depth+1,obj.y do
            for x=obj.x,obj.x+size.width-1 do
              out[(y-ds.origin.y)*overview.width+x-ds.origin.x]=true
            end
          end
        end
      end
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

  -- Unova shore tiles (65/68) are crossed in a single field action.
  -- Keep them out of the walking graph and mark the actual landing.
  local function shoreRoute(view, pos, tx, ty, blocked, shut, pickup)
    local ds, game = display.ds, display.sourceGame
    local services, origin = ds.unovaServices, ds.origin
    if not origin or origin.mapId ~= view.mapId then return end
    local p, field = game.player, game.field
    local wet = p.services and p.services.surf == p.map or false
    local target = tile(view, tx, ty)
    if not pickup and target ~= "~" and target ~= "." and target ~= "+" then return end
    local canSurf = services.user(p, 57)
    if not wet and target == "~" and not canSurf then return { reason = "NEED SURF" } end
    -- A land-only route was already tried. Search without a Surf user
    -- only to distinguish an inaccessible bank from a missing move.
    local width = view.width
    local root = { x = pos.x, y = pos.y, wet = wet }
    local queue, seen = {root}, {[pos.y * width + pos.x] = true}
    for i = 1, math.min(24000, width * view.height) do
      local here = queue[i]
      if not here then break end
      for _, way in ipairs(ways) do
        local x, y = here.x + way[2], here.y + way[3]
        local letter = tile(view, x, y)
        local shore = false
        if letter == " " and not blocked[y * width + x] then
          local attr = field:attribute(p, x + origin.x, y + origin.y)
          if attr == 65 or attr == 68 then
            x, y, shore = x + way[2], y + way[3], true
            letter = tile(view, x, y)
          end
        end
        local at, goal = y * width + x, x == tx and y == ty
        if pickup then goal=letter=="." and math.abs(x-tx)+math.abs(y-ty)==1 end
        local water = letter == "~"
        local crossing = here.wet ~= water
        if (water or letter == "." or goal and letter == "+") and not seen[at] and not blocked[at]
            and (not shore or crossing) and (not crossing or not water or canSurf or not wet)
            and not shut[(here.y * width + here.x) .. way[1]] then
          local node = { x=x, y=y, dir=way[1], wet=water, surf=crossing and (water or shore), parent=here }
          if goal then
            local plan = {node=root, x=x, y=y, dir=node.dir, count=0, warp=letter=="+"}
            while node.parent do
              if node.surf then plan.crossing=true end
              local prev = node.parent
              prev.next, node.parent, plan.count = node, nil, plan.count + 1
              node = prev
            end
            if pickup and not plan.crossing then return end
            if not wet and not canSurf then return { reason = "NEED SURF" } end
            return plan
          end
          queue[#queue+1], seen[at] = node, true
        end
      end
    end
    return {}
  end

  -- The curved slide back to the entrance is a rail above solid tiles.
  -- Only accept taps on actual samples, never the surrounding void.
  local function returnSlide(field,p,x,y,ice)
    if p.map~="zone:114" or field:tile(p,x,y)~="wall" then return end
    if not field.icePaths and ice.available then ice.available(field) end
    for _,run in pairs(field.icePaths and field.icePaths.paths or {}) do
      local points=run.path
      if not run.scripted and not run.reverse and points and points[1]
          and points[1].x==9 and points[1].y==22 then
        for i=2,#points-1 do
          local v=points[i]
          if math.floor(v.x+.5)==x and math.floor(v.y+.5)==y then
            return points[1],points[#points]
          end
        end
      end
    end
  end

  -- Follow the host's exact stopping points on ice and on stacked
  -- surfaces. A partial route may end below the requested walkway.
  local function nativeStops(view,p,tx,ty,visible,warp,entry)
    local ds,game=display.ds,display.sourceGame
    local origin=ds.origin
    local path=ds.unovaRoute.plan(game,{map=p.map,x=tx,y=ty,warp=warp},false)
    local nodes=path and path.nodes
    local last=nodes and nodes[#nodes]
    if not last then return {} end
    if entry then
      local prev=nodes[#nodes-1]
      if not prev or prev.x~=entry.x or prev.y~=entry.y or last.dir~="left" then return {} end
    end
    local first,count,dir=nil,#nodes-1,last.dir
    if warp and path.face then
      first={x=tx-origin.x,y=ty-origin.y,dir=path.face}
      count,dir=count+1,path.face
    elseif last.x~=tx or last.y~=ty then return {} end
    local shut=learned(view.mapId)
    for i=#nodes,1,-1 do
      local n=nodes[i]
      local nx,ny=n.x-origin.x,n.y-origin.y
      if visible and not visible(nx,ny) then return {} end
      if first and shut[(ny*view.width+nx)..first.dir] then return {} end
      first={x=nx,y=ny,dir=n.dir,upper=n.upper,next=first}
    end
    return {node=first,x=tx-origin.x,y=ty-origin.y,count=count,dir=dir,warp=warp}
  end

  -- Ice permits turns only at a stop. A flat path can otherwise keep
  -- reversing between two walls while trying to turn halfway across.
  local function iceRoute(view,p,x,y,visible,ice)
    local ds,game=display.ds,display.sourceGame
    local origin=ds.origin
    local tx,ty=x+origin.x,y+origin.y
    local dx,dy=tx-p.x,ty-p.y
    local warp=tile(view,x,y)=="+"
    local entry,landing=returnSlide(game.field,p,tx,ty,ice)
    if landing then
      tx,ty=landing.x,landing.y
    elseif not warp and (dx==0)~=(dy==0) and game.field:attribute(p,tx,ty)==24 then
      local dir=dx==0 and (dy<0 and "up" or "down") or (dx<0 and "left" or "right")
      local ax,ay=ice.preview(game.field,p,dir)
      if ax and math.abs(ax-p.x)+math.abs(ay-p.y)>=math.abs(dx)+math.abs(dy) then
        tx,ty=ax,ay
      end
    end
    return nativeStops(view,p,tx,ty,visible,warp,entry)
  end

  -- The flat grid misses one-way jumps and the two levels of the
  -- hollow logs. Use only a complete native path, never a partial
  -- approach or an ice slide mistaken for a ledge.
  local function terrainRoute(view,x,y,visible)
    local ds,game=display.ds,display.sourceGame
    local origin=ds.origin
    if ds.generation~=5 or not ds.unovaRoute or not origin or origin.mapId~=view.mapId
        or not game or not game.player or not game.field or not game.field.ledge then return end
    local p=game.player
    if p.rail or p.services and (p.services.dive or p.services.surf==p.map) then return end
    local tx,ty=x+origin.x,y+origin.y
    local path=ds.unovaRoute.plan(game,{x=tx,y=ty,map=p.map},false)
    local nodes=path and path.nodes
    local last=nodes and nodes[#nodes]
    if not last or last.x~=tx or last.y~=ty or #nodes<2 then return end
    local special,shut=false,learned(view.mapId)
    for i,n in ipairs(nodes) do
      if visible and not visible(n.x-origin.x,n.y-origin.y) then return end
      if n.upper and p.map=="zone:155" then special=true end
      if i>1 then
        local prev=nodes[i-1]
        if shut[((prev.y-origin.y)*view.width+prev.x-origin.x)..n.dir] then return end
        local dx,dy=n.x-prev.x,n.y-prev.y
        if math.abs(dx)+math.abs(dy)~=1 then
          if math.abs(dx)+math.abs(dy)~=2 or dx~=0 and dy~=0 then return end
          local mx,my=prev.x+dx/2,prev.y+dy/2
          if visible and not visible(mx-origin.x,my-origin.y) then return end
          local probe=setmetatable({x=prev.x,y=prev.y,upper=prev.upper or false},{__index=p})
          local _,lx,ly=game.field:ledge(probe,mx,my)
          if lx~=n.x or ly~=n.y then return end
          special=true
        end
      end
    end
    if not special then return end
    local first
    for i=#nodes,1,-1 do
      local n=nodes[i]
      first={x=n.x-origin.x,y=n.y-origin.y,dir=n.dir,upper=n.upper,next=first}
    end
    return {node=first,x=x,y=y,count=#nodes-1,dir=last.dir}
  end

  local function route(overview, position, x, y, fx, fy, beside)
    if position.rail then return not beside and mod.world.canStep and railRoute(overview, position, x, y, fx, fy) or {} end
    local ds=display.ds
    local filled=ds.generation==5 and ds.filledRocks and ds:filledRocks(overview.mapId)
    if filled then
      local rows=setmetatable({},{__index=overview.rows})
      for _,rock in ipairs(filled) do
        for row=rock.y-rock.depth+2,rock.y+1 do
          local line=rows[row]
          if line and rock.x>=0 and rock.x+rock.width<=#line then
            rows[row]=line:sub(1,rock.x)..string.rep(".",rock.width)..line:sub(rock.x+rock.width+1)
          end
        end
      end
      overview=setmetatable({rows=rows},{__index=overview})
    end
    local sx, sy = position.x, position.y
    local visible=sight(overview,position)
    if visible and not visible(x,y) then return {} end
    local ice=ds.unovaIce
    local player=display.sourceGame and display.sourceGame.player
    if ice and ice.uses and ice.preview and ds.unovaRoute and ds.origin and ds.origin.mapId==overview.mapId
        and not beside and player and ice.uses(player) and tile(overview,x,y)~="~"
        and not (player.services and player.services.surf==player.map) then
      return iceRoute(overview,player,x,y,visible,ice)
    end
    -- On quicksand only a deliberate tap on the center should drop a
    -- floor. The native walking planner knows which rim cells are safe.
    if not beside and player and ds.unovaRoute and ds.origin and ds.origin.mapId==overview.mapId
        and (overview.mapId=="ZONE_208" and player.map=="zone:208"
          or ds.unovaSand and ds.unovaSand.uses(player)) then
      return nativeStops(overview,player,x+ds.origin.x,y+ds.origin.y,visible,tile(overview,x,y)=="+")
    end
    local forest=overview.mapId=="ZONE_155"
    if forest and not beside then
      local plan=terrainRoute(overview,x,y,visible)
      if plan then return plan end
    end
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
    local p = ds.generation == 5 and display.sourceGame and display.sourceGame.player
    local unova = p and not p.upper and not (p.services and p.services.dive)
      and ds.unovaServices and ds.unovaServices.user and mod.world.useFieldAction
      and not beside and not visible
    local surfing = unova and p.services and p.services.surf == p.map
    for _, goal in ipairs(goals) do
      local exact = unova and goal.x == x and goal.y == y
      local first, count, last
      if not surfing then
        first, count, last = M.plan(overview.rows, overview.width, overview.height, sx, sy, goal.x, goal.y, blocked, shut, visible)
      end
      if not first and not beside and not forest and goal.x==x and goal.y==y and tile(overview,x,y)=="." then
        local plan=terrainRoute(overview,x,y,visible)
        if plan then return plan end
      end
      if not first and (exact or surfing) then
        local plan = shoreRoute(overview, position, goal.x, goal.y, blocked, shut)
        if plan and (plan.node or plan.reason or exact and (surfing or tile(overview, x, y) == "~")) then return plan end
      end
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

  local pickupPlan
  function M.preview(overview, x, y, selected)
    local position = display.ds:current()
    if not position or position.mapId ~= overview.mapId then return end
    local ds=display.ds
    local talk=ds.unovaRoute and selected and selected.kind=="trainer" and selected.talk
    if (ds.four or ds.unovaRoute) and selected and (selected.kind=="item" or talk) and not selected.remote
        and not selected.done and type(selected.id)=="string" and selected.mapId==position.mapId
        and (talk or selected.id:sub(1,#position.mapId+5)==position.mapId.."_obj_" or ds.generation==5 and selected.dsGift) then
      -- A ground item may be behind a live actor or water. Copy the native
      -- path without installing it, or ask Travel for a field approach.
      local native,reason,approach
      if ds.four then native,reason,approach=ds:pickupRoute(selected)
      elseif talk then native=display.unovaTalkPlan(talk)
      else
        local shore
        native,shore=pickupPlan(selected)
        if shore and shore.detour then
          state.preview={job=display.previewFieldTrip(display.sourceGame,shore.x,shore.y,selected.mapId),
            start=position}
          return
        end
        if shore and shore.node then state.preview=shore;return end
        reason=shore and shore.reason
      end
      if native and native.nodes then
        local node,last
        for i=#native.nodes,1,-1 do
          local step=native.nodes[i]
          local px,py=step.x,step.z or step.y
          if not ds.four and step.rail then
            px,py=ds.unovaRails.spot(ds.game.field,ds.game.player,step.x,step.y,step.rail)
            if not px then return end
          end
          node={x=px-ds.origin.x,y=py-ds.origin.y,dir=step.dir,next=node}
          if not node.next then last=node end
        end
        state.preview={node=node,x=last.x,y=last.y,count=#native.nodes-1}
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

  -- A route can leave a curved street for a normal grid. Field:step
  -- treats even false as a rail, so never inherit the starting plane.
  local function atNode(player,node,dir)
    local at={x=node.x,y=node.y,rail=node.rail,upper=node.upper,dir=dir}
    return setmetatable(at,{__index=function(_,key)
      if key~="rail" and key~="upper" then return player[key] end
    end})
  end

  -- A fixed mound can cover a hidden-item sign (Twist Mountain).
  -- Field:objectAt returns the mound first. Never bypass a moving actor.
  local function hiddenSign(field,p,x,y)
    local obj=field:objectAt(p,x,y)
    if not obj or obj.kind=="sign" then return obj end
    if obj.kind~="actor" or obj.model~=8200 or obj.script~=2000 or obj.movement~=0
        or obj.x~=x or obj.y~=y or obj.rail or obj.hidden or obj.passable then return end
    local zone=field:zone(p.map)
    local moved=p.services and p.services.signs and p.services.signs[p.map]
    for _,sign in ipairs(zone and zone.signs or {}) do
      if sign.x==x and sign.y==y and sign.type==2 and not (moved and moved[sign.id]) then
        return sign,obj.id
      end
    end
  end

  -- Follow Game5's own tap-to-talk path. A counter is the actual A
  -- target, and the final direction must point at the selected actor.
  local function sameActor(game, target)
    local p,field=game.player,game.field
    if p~=target.gearOwner or p.map~=target.map then return false end
    if target.streetSlot then
      local street=field.street
      local a=street and street.slots[target.streetSlot]
      return a and a==target.walker and a.active and street.id==field.activeStreet
        and field:mapName(street.id)==p.map and a.script==target.script
        and a.x==target.ax and a.y==target.ay and math.abs(a.x-p.x)+math.abs(a.y-p.y)==1
    end
    if target.stepGift then
      local trigger=field:triggerAt(p,target.x,target.y)
      return trigger and trigger.script==target.script
    end
    if target.gearPC then return field:attribute(p,target.x,target.y)==214 end
    local at=p
    if (p.rail or target.map=="zone:121") and not target.rail then
      at=atNode(p,{x=target.ax,y=target.ay,upper=target.upper},p.dir)
    end
    local obj
    if target.hiddenPickup then
      local mound
      obj,mound=hiddenSign(field,at,target.ax,target.ay)
      if mound~=target.mound then return false end
    else
      obj=field:objectAt(at,target.ax,target.ay,target.rail)
    end
    if not obj or obj.rail~=target.rail or obj.id~=target.actorId or obj.script~=target.script or obj.model~=target.model
        or obj.hidden or obj.passable or obj.kind~=target.actorKind then return false end
    if target.stone and (obj.still or obj.stone~=target.stone) then return false end
    if target.rockX and (obj.x~=target.rockX or obj.y~=target.rockY) then return false end
    if target.hiddenPickup then return not p.flags[target.pickupFlag] end
    if target.pickupFlag and (obj.flag~=target.pickupFlag or p.flags[obj.flag]) then return false end
    if target.counter then
      return field:attribute(p,target.x,target.y)==212 and not field:objectAt(p,target.x,target.y)
    end
    return true
  end

  -- Game5 reads B for each step but normally cancels a tap route on
  -- a new B press. Its first-step exception needs the running flag too.
  local function nativePlan(ds,game,target)
    local opts=state.trip or state.options
    if target.gearRun==nil then
      target.gearRun=not game.player.cycling and opts~=nil and opts.mode=="run"
    end
    if ds.unovaSand and ds.unovaSand.uses(game.player) then target.gearRun=false end
    local path=ds.unovaRoute.plan(game,target,target.gearRun)
    if path and target.gearRun then path.running=true end
    return path
  end

  local function nativePace(game,goal)
    local run=goal and goal.gearRun and game.route.index<#game.route.nodes
    if run or state.nativeRun then hands.run(game,run) end
    state.nativeRun=run or nil
  end

  local function interactionPlan(ds,game,person,pickup)
    local obj,origin=person.npc,ds.origin
    if not obj or not origin or origin.mapId~=session.mapId or not ds.unovaRoute then return end
    local x,y=person.x+origin.x,person.y+origin.y
    local target={map=game.player.map,x=x,y=y,use=true,gearOwner=game.player,
      ax=x,ay=y,actorKind=obj.kind,actorId=obj.id,model=obj.model,script=person.script}
    -- Both tower pickups are on the base grid. Standing on the fallen
    -- column directly south of the potion cannot reach it through the floor.
    if pickup and target.map=="zone:208" then target.upper=false end
    -- Check the actor on its own floor. Tom stands below the stairs,
    -- while Clara is on the raised walkway directly above the floor.
    if target.map=="zone:121" and not obj.rail then
      target.upper=game.player.upper or nil
      if not sameActor(game,target) then target.upper=not target.upper or nil end
    end
    -- Lift controls only work from the platform facing north.
    if person.panel then target.panel=true end
    if obj.rail then
      local rails=ds.unovaRails
      if not (rails and rails.spot) then return end
      local px,py=rails.spot(game.field,game.player,obj.x,obj.y,obj.rail)
      if x~=px or y~=py then return end
      target.x,target.y,target.ax,target.ay,target.rail=obj.x,obj.y,obj.x,obj.y,obj.rail
    end
    if person.streetSlot then target.streetSlot,target.walker=person.streetSlot,obj end
    if person.crystal then target.stone=obj.stone end
    if person.boulder then target.rockX,target.rockY=obj.x,obj.y end
    if person.hiddenFlag then
      target.hiddenPickup,target.pickupFlag,target.mound=true,person.hiddenFlag,person.mound
    elseif pickup then target.pickupFlag=obj.flag end
    if not sameActor(game,target) then return end
    -- In Cold Storage the story can leave Zinzolin one tile beyond
    -- the exit. Stop on the indoor landing instead of taking the warp.
    if target.map=="zone:193" and game.player.postgame and obj.id==2 and obj.flag==716
        and obj.model==192 and obj.script==2 and x==4 and y==18 and not game.player.flags[716]
        and ds.unovaStory and ds.unovaStory.talk and type(game.field:tile(game.player,4,17))=="table" then
      target.x,target.y,target.use,target.coldDoor=4,16,nil,true
      local path=nativePlan(ds,game,target)
      if path and not path.short then return path end
      return
    end
    if obj.rail or game.player.rail then
      local path=nativePlan(ds,game,target)
      if not path or not path.face then return end
      local last=path.nodes[#path.nodes]
      -- Game5 looks up the actor on the player's rail. At a junction
      -- the shortest route can face it from the wrong rail. Approach
      -- from a reachable tile on the actor's own rail instead.
      if last.rail~=obj.rail then
        if not obj.rail then return end
        local best
        for _,way in ipairs(ways) do
          local x,y=target.x-way[2],target.y-way[3]
          local approach=nativePlan(ds,game,{map=target.map,x=x,y=y,rail=obj.rail})
          local tail=approach and approach.nodes[#approach.nodes]
          if tail and not approach.short and tail.rail==obj.rail and tail.x==x and tail.y==y
              and (not best or #approach.nodes<#best.nodes) then
            local at=atNode(game.player,tail,way[1])
            local kind,tx,ty,line=game.field:step(at,way[1])
            if kind==obj.kind and tx==target.x and ty==target.y and line==obj.rail then
              approach.goal,approach.face=target,way[1]
              best=approach
              if #best.nodes==1 then break end
            end
          end
        end
        return best
      end
      local at=atNode(game.player,last,path.face)
      local kind,tx,ty,line=game.field:step(at,path.face)
      if kind==obj.kind and tx==target.x and ty==target.y and line==obj.rail then return path end
      return
    end
    local cx,cy=x,y+1
    if obj.model==77 then
      -- Black City's market reuses the same clerk on three sides.
      -- Prefer the usual west counter, then east, otherwise south.
      if game.field:attribute(game.player,x-1,y)==212 then cx,cy=x-1,y
      elseif game.field:attribute(game.player,x+1,y)==212 then cx,cy=x+1,y end
    end
    if not pickup and not person.crystal and not person.streetSlot and obj.kind~="sign" and game.field:attribute(game.player,cx,cy)==212 and not game.field:objectAt(game.player,cx,cy) then
      target.x,target.y,target.counter=cx,cy,true
    end
    local path=nativePlan(ds,game,target)
    if not path or not path.face then return end
    local last=path.nodes[#path.nodes]
    local distance=target.counter and 2 or 1
    for _,way in ipairs(ways) do
      if way[1]==path.face and last.x+distance*way[2]==x and last.y+distance*way[3]==y then
        return path
      end
    end
  end

  -- Never talk to a preview snapshot. Resolve the current position and
  -- verify the script again after entering the requested room.
  function display.unovaTalkPlan(row)
    local ds,game=display.ds,display.ds.game
    if not ds.origin or row.mapId~=ds.origin.mapId or row.mapId~=session.mapId then return end
    local p=game.player
    if row.kind=="sign" then
      local zone=game.field:zone(p.map)
      if row.lobbyPanel and p.map=="zone:98" then
        local obj=game.field:objectAt(p,9,3)
        if not obj or obj.id~=0 or obj.model~=0 or obj.script~=1 then return end
        return interactionPlan(ds,game,{npc=obj,script=obj.script,x=9-ds.origin.x,y=3-ds.origin.y,panel=true})
      end
      local sign=zone and zone.signs[row.id+1]
      if not sign or sign.id~=row.id or sign.script~=row.script then return end
      local x,y,obj=ds:unovaSign(p,sign)
      if not x then return end
      local panel=p.map=="zone:97" or p.map=="zone:98" and sign.script==5
      return interactionPlan(ds,game,{npc=obj,script=obj.script,x=x-ds.origin.x,y=y-ds.origin.y,panel=panel})
    end
    for _,obj in ipairs(game.field:actors(p)) do
      if obj.id==row.objectId and obj.script==row.script then
        local x,y,_,rock=display.walkField.targets.unovaActor(ds,p,game.field:zone(p.map),obj)
        if x and not rock then
          return interactionPlan(ds,game,{npc=obj,script=obj.script,x=x-ds.origin.x,y=y-ds.origin.y})
        end
      end
    end
  end

  -- The excavation is one map split into terraces by the tunnels.
  -- Each of these balls has a walkable approach immediately south.
  local terraceScripts={
    ZONE_199_obj_1=7112,ZONE_199_obj_2=7115,ZONE_199_obj_4=7109,ZONE_199_obj_6=7119,
    ZONE_201_obj_13=7117,ZONE_202_obj_8=7113,
  }
  pickupPlan=function(row,preview)
    local ds,game=display.ds,display.sourceGame
    local origin,p,position=ds.origin,game.player,ds:current()
    if not origin or row.mapId~=origin.mapId or not position or row.mapId~=position.mapId
        or (row.kind~="item" and row.kind~="hidden" and not (row.kind=="pokemon" and row.dsGift)) or row.done or row.remote or (not preview and not hands.available(game,true))
        or mod.world:isBusy() then return end
    if ds.needsSnow and ds:needsSnow(row.id) then return nil,{reason="WINTER ONLY"} end
    local obj
    if row.kind=="hidden" then
      -- A discovered item is a sign, not an actor. A passerby can
      -- occupy its tile, so check the live object before routing to it.
      if not display.travelTargets or not display.travelTargets.pickup(row)
          or not ds.unovaStory or not ds.unovaStory.talk or not ds.unovaRewards or not ds.unovaRewards.hiddenFlag or p.rail then return end
      local mound
      obj,mound=hiddenSign(game.field,p,row.x+origin.x,row.y+origin.y)
      if mound and not ds.unovaStory.common then return end
      if not obj or obj.kind~="sign" or obj.rail or not obj.script or obj.script<8000 or obj.script>8176
          or row.id~=row.mapId.."_hidden_"..obj.id then return end
      local flag=ds.unovaRewards.hiddenFlag(game.cart,obj.script)
      if not flag or p.flags[flag] then return end
      return interactionPlan(ds,game,{npc=obj,x=row.x,y=row.y,script=obj.script,hiddenFlag=flag,mound=mound},true)
    end
    if row.stepGift then
      local x,y,variable,stage=ds:unovaGiftTrigger(row)
      if not x then return end
      local target={map=p.map,x=x,y=y,gearOwner=p,stepGift=true,script=row.script,giftVariable=variable,giftStage=stage}
      if sameActor(game,target) then return nativePlan(ds,game,target) end
      return
    end
    if row.dsGift then
      local a=ds:unovaGiftActor(row)
      if not a then return end
      return interactionPlan(ds,game,{npc=a,x=a.x-origin.x,y=a.y-origin.y,script=a.script},true)
    end
    if ds.unovaRails and game.field.supportsRail and game.field:supportsRail(p.map) then
      -- A guide pin is in world tiles. Match its object ID and position
      -- before letting the native route approach the rail coordinates.
      for _,candidate in ipairs(game.field:actors(p)) do
        if row.id==row.mapId.."_obj_"..candidate.id then
          local x,y=ds.unovaRails.spot(game.field,p,candidate.x,candidate.y,candidate.rail)
          if x==row.x+origin.x and y==row.y+origin.y then obj=candidate end
          break
        end
      end
    else
      obj=game.field:objectAt(p,row.x+origin.x,row.y+origin.y)
    end
    local smoke=row.itemId=="SMOKE_BALL" and ds.casteliaBall and ds:casteliaBall(p,obj)
    if not obj or not obj.script or not smoke and (obj.script<7000 or obj.script>7305) or not obj.flag or obj.flag==0
        or row.id~=row.mapId.."_obj_"..obj.id then return end
    local path=interactionPlan(ds,game,{npc=obj,x=row.x,y=row.y,script=obj.script},true)
    if path then return path end
    if terraceScripts[row.id]==obj.script and p.map=="zone:"..row.mapId:sub(6)
        and not (obj.hidden or obj.passable or p.flags[obj.flag] or p.upper or p.rail)
        and game.field:tile(p,obj.x,obj.y+1)=="floor" then
      -- Snow opens the entrances to the TM90 and Metal Coat rooms.
      -- A player already inside can still use the direct plan above.
      if row.mapId~="ZONE_199" and p.season~=4 then return nil,{reason="WINTER ONLY"} end
      return nil,{detour=true,x=row.x,y=row.y+1,count="DETOUR"}
    end
    -- Snow opens the west ledge, but the only crossing is in Icirrus.
    -- Travel can leave the map and return. Recheck the item on arrival.
    if p.map=="zone:205" and row.id=="ZONE_205_obj_5" and obj.flag==1410
        and obj.script==7008 and obj.x==174 and obj.y==147 and not p.flags[obj.flag]
        and not obj.hidden and not obj.passable then
      if p.season~=4 then return nil,{reason="WINTER ONLY"} end
      if p.x>=177 then
        return nil,{detour=true,x=obj.x-origin.x,y=obj.y+1-origin.y,count="DETOUR"}
      end
    end
    -- Native tap routes cannot board or leave Surf. Find a dry approach
    -- for Travel, then check the live pickup again after landing.
    if obj.hidden or obj.passable or obj.rail or p.rail or p.upper or p.flags[obj.flag] or p.services and p.services.dive
        or not ds.unovaServices or not ds.unovaServices.user or not mod.world.useFieldAction then return end
    local model=display.explorer and display.explorer.renderModel
    local view=model and model.overview
    if not view or view.mapId~=row.mapId or not view.rows then return end
    for _,line in ipairs(view.rows) do
      if line:find("~",1,true) then
        local blocked=solid(view)
        blocked[row.y*view.width+row.x]=true
        return nil,shoreRoute(view,position,row.x,row.y,blocked,learned(view.mapId),true)
      end
    end
  end

  -- The detail card closes the interactive map. Only measure the
  -- approach here. The actual pickup still requires active map controls
  -- and plans again against the live object before installing a route.
  local estimate
  function display.unovaPickupSteps(row)
    if not row then estimate=nil;return end
    local game=display.sourceGame
    local p=game and game.player
    if not p or game.motion or game.script or game.route then estimate=nil;return false end
    if estimate and estimate.player==p and estimate.id==row.id and estimate.map==p.map and estimate.season==p.season
        and estimate.x==p.x and estimate.y==p.y and estimate.rail==p.rail and estimate.upper==p.upper
        and estimate.tx==row.x and estimate.ty==row.y and not row.done then
      if not estimate.water or estimate.surf==not not display.ds.unovaServices.user(p,57) then
        return estimate.steps,estimate.reason
      end
    end
    local plan,shore=pickupPlan(row,true)
    local steps=plan and #plan.nodes-1 or shore and shore.count or false
    local water=shore and not shore.detour and shore.reason~="WINTER ONLY"
    estimate={player=p,id=row.id,map=p.map,season=p.season,x=p.x,y=p.y,rail=p.rail,upper=p.upper,tx=row.x,ty=row.y,
      steps=steps,reason=shore and shore.reason,water=water,surf=water and not not display.ds.unovaServices.user(p,57)}
    return steps,estimate.reason
  end

  function display.pickupUnova(row,previous)
    local path,shore=pickupPlan(row)
    if shore and (shore.node or shore.detour) and not previous then
      local origin=display.ds.origin
      return {worldX=origin.x+shore.x,worldZ=origin.y+shore.y}
    end
    if previous and (not path or path.goal.pickupFlag~=previous.pickupFlag
        or path.goal.script~=previous.script or path.goal.actorId~=previous.actorId) then
      return hands.blocked("MISSING")
    end
    if not path then return hands.blocked() end
    local game=display.sourceGame
    if path.goal.hiddenPickup then
      -- Game5:interact ignores hidden signs on walkable floor. Keep the
      -- native path but dispatch the sign event ourselves after arrival.
      path.hiddenFace,path.face=path.face,nil
    end
    game.route,game.tapMark=path,nil
  end

  function display.finishHiddenPickup(game,path,row)
    local p,goal,face=game.player,path.goal,path.hiddenFace
    local last=path.nodes[#path.nodes]
    if not face or path.index~=#path.nodes or p.x~=last.x or p.y~=last.y or p.upper~=last.upper
        or p.rail or game.mode~="field" or game.motion or game.script or game.route
        or not display.travelTargets.pickup(row) or not sameActor(game,goal) then return end
    for _,way in ipairs(ways) do
      if way[1]==face and p.x+way[2]==goal.x and p.y+way[3]==goal.y then
        p.dir=face
        -- A normal talk here would dispatch the mound's script 2000.
        if goal.mound then return display.ds.unovaStory.common(game,goal.script) end
        game:event(display.ds.unovaStory.talk,"sign",goal.x,goal.y)
        return true
      end
    end
  end

  -- Match the full rail doorway, preferring its marked center. A
  -- normal canStep result is already on the destination map, so route
  -- to the native door and verify the final step before handing off.
  local function railDoor(ds,game,x,y)
    local p,field,rails=game.player,game.field,ds.unovaRails
    if not (rails and rails.spot and ds.unovaRoute and ds.origin) then return end
    local zone=field:zone(p.map)
    for i=0,zone.warpCount-1 do
      local w=zone.warps[i]
      if w.rail then
        local tx,ty,best
        for dx=0,w.width-1 do
          for dy=0,w.height-1 do
            local px,py=ds:railDoorSpot(p,w,w.x+dx,w.y+dy)
            if px==x+ds.origin.x and py==y+ds.origin.y then
              local distance=(dx-math.floor(w.width/2))^2+(dy-math.floor(w.height/2))^2
              if not best or distance<best then tx,ty,best=w.x+dx,w.y+dy,distance end
            end
          end
        end
        if tx then
          local target={map=p.map,x=tx,y=ty,rail=w.rail,warp=true,gearDoor=true}
          local path=nativePlan(ds,game,target)
          if path and path.face then
            local last=path.nodes[#path.nodes]
            local at=atNode(p,last,path.face)
            local to,nx,ny,line=field:step(at,path.face)
            if type(to)=="table" and to.map==field:mapName(w.zone) then return path end
            -- Victory Road's summit is a scripted floor tile with no
            -- destination anchor. Let the host walk onto the trigger.
            if w.zone==65535 and to=="floor" and nx==tx and ny==ty and line==w.rail
                and field.triggerAt and field:triggerAt(at,nx,ny) then return path end
          end
          return false
        end
      end
    end
  end

  local function walkBusy()
    local busy,why=mod.world:isBusy()
    local ds=display.ds
    if why=="script" and ds.openingField and ds:openingField() then return false end
    return busy,why
  end

  function display.coasterReady()
    local game=display.sourceGame
    if not game or not game.player or game.player.map~="zone:63" or not game.walk
        or game.motion or game.route or game.script or game.mode~="field" then return false end
    local ok,coaster=pcall(require,"src.core.game5.field.Coaster")
    return ok and coaster.canBoard and coaster.route and coaster.canBoard(game.field,game.player,"up")
        and coaster.route(game.field,game.player)~=nil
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
    local busy, why = walkBusy()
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
    if ds.generation==5 and overview.connectedLand and ds.origin then
      local id=overview.connectedLand(cx,cy)
      if person and person.border then
        id=overview.connectedLand(person.x,person.y)
        if id~=person.border then return end
      end
      if id then
        if planning then
          return {x=cx,y=cy,fieldMove=true,job=display.previewFieldTrip(game,cx,cy,id)}
        end
        local name=display.knownMap(id) and ds:mapName(id) or ds.translate("UNKNOWN AREA")
        local dest=display.journeyDestination({id=id,name=name})
        if not dest then return hands.blocked() end
        if not person then
          for _,m in ipairs(model.markers or {}) do
            if m.border==id and m.x==cx and m.y==cy then person=m;break end
          end
        end
        if person then
          dest.interaction=display.travelTargets.interaction(person)
          if not dest.interaction then return hands.blocked() end
        else
          dest.point={explorer=true,kind="cell",seam=true,x=cx,y=cy,
            worldX=cx+ds.origin.x,worldZ=cy+ds.origin.y}
        end
        local opts=display.explorerControls()
        if run and opts.mode=="walk" then opts=setmetatable({mode="run"},{__index=opts}) end
        return display.beginJourney(dest,false,opts)
      end
    end
    if ds.generation==5 and not planning then
      local goal=game.route and game.route.goal
      if goal and (goal.gearOwner or goal.gearDoor) then ds.unovaRoute.cancel(game) end
      local cannons=ds.unovaCannons
      if not person and cannons and game.player.map==cannons.map and ds.origin then
        local tx,ty=cx+ds.origin.x,cy+ds.origin.y
        for _,shot in ipairs(cannons.launches) do
          local arrow=shot.stepX==tx and shot.stepY==ty
          if arrow or shot.cx==tx and shot.cy==ty then
            local target={map=cannons.map,x=shot.cx,y=shot.cy,cannon=shot.cannon,
              preferred=arrow and shot.dir or nil,gearDoor=true}
            local path=nativePlan(ds,game,target)
            -- The host may substitute the other side when a preferred
            -- entry is unreachable. An explicit arrow must never do that.
            if not path or not path.face or arrow and path.face~=shot.dir then return hands.blocked() end
            game.route,game.tapMark=path,nil
            return
          end
        end
      end
      -- The boarding tile above a coaster platform is solid. Game5
      -- checks boarding before collision when stepping north from it.
      if not person and not busy and overview.mapId=="ZONE_63" then
        local ride=model.rideButton
        local hit=ride and x>=ride.x and x<ride.x+ride.w and y>=ride.y and y<ride.y+11
        if hit or cx==position.x and cy==position.y-1 then
          if display.coasterReady() then game:walk("up");return end
          if hit then return hands.blocked() end
        end
      end
      if not person then
        for _,marker in ipairs(overview.markers or {}) do
          if marker.kind=="sign" and marker.x==cx and marker.y==cy then
            local path=display.unovaTalkPlan(marker)
            if not path then return hands.blocked() end
            game.route,game.tapMark=path,nil
            return
          end
        end
      end
      local rails=ds.unovaRails
      -- The dragons join the ordinary floor to curved paths. A tap can
      -- land on a projected rail cell before the player boards it.
      if not person and game.player.map=="zone:121" and rails and rails.plan
          and ds.unovaRoute and ds.origin then
        local tx,ty=cx+ds.origin.x,cy+ds.origin.y
        -- Floor, balcony and dragon can share a tile. Compare exact
        -- routes so a nearby tap does not take a long loop upstairs.
        -- A warp needs a final directional step from the adjacent tile.
        local zone=game.field.zone and game.field:zone(game.player.map)
        for i=0,(zone and zone.warpCount or 0)-1 do
          local w=zone.warps[i]
          if w.zone~=65535 and tx>=w.x and tx<w.x+w.width and ty>=w.y and ty<w.y+w.height then
            local path=nativePlan(ds,game,{map=game.player.map,x=tx,y=ty,warp=true,gearDoor=true})
            if path and path.face then game.route,game.tapMark=path,nil;return end
          end
        end
        local projection=rails.plan(game.field,game.player)
        local spot=projection and projection.spots[tx..":"..ty]
        local best
        local function consider(x,y,upper,rail)
          local path=nativePlan(ds,game,{map=game.player.map,x=x,y=y,
            upper=upper,rail=rail,gearDoor=true})
          if path and not path.short and #path.nodes>1
              and (not best or #path.nodes<#best.nodes) then best=path end
        end
        local upper=game.player.upper or nil
        consider(tx,ty,upper)
        if spot then consider(spot.x,spot.y,nil,spot.rail) end
        consider(tx,ty,not upper or nil)
        if best then
          game.route,game.tapMark=best,nil
          return
        end
      end
      -- The projected exit of a spiral staircase can overlap an ordinary
      -- floor tile. Plan the full climb even before entering the rail.
      if not person and (position.rail or (rails and rails.isMixed and rails.isMixed(game.player.map))) then
        local door=railDoor(ds,game,cx,cy)
        if door==false then return hands.blocked() end
        if door then game.route,game.tapMark=door,nil;return end
        -- Victory Road's long slides can land beyond the viewport.
        -- Accept the tile directly below the player at a confirmed lip.
        if not busy and not planning and game.player.map=="zone:214"
            and cx==position.x and cy==position.y+1 then
          local kind,_,_,_,_,_,move=game.field:step(game.player,"down")
          if kind=="floor" and move and move.victory=="slide" then
            game.route,game.tapMark=nil,nil
            game:walk("down")
            return
          end
        end
      end
      -- The PC is a wall attribute, not an actor. A normal walk ends
      -- beside it without turning towards it or pressing A.
      if not person and not position.rail and ds.unovaRoute and ds.origin
          and ds.origin.mapId==overview.mapId and game.field and game.field.attribute then
        local tx,ty=cx+ds.origin.x,cy+ds.origin.y
        if game.field:attribute(game.player,tx,ty)==214 then
          local target={gearPC=true,gearOwner=game.player,map=game.player.map,x=tx,y=ty,use=true}
          local path=nativePlan(ds,game,target)
          if not path or not path.face then return hands.blocked() end
          game.route,game.tapMark=path,nil
          return
        end
      end
      if person then
        if person.boulder then
          -- Prefer the side the player is already pushing from. A tap on
          -- the far half must not send them around to the other side.
          local x1,y2=person.x,person.y
          local x2,y1=x1+person.boulder.width-1,y2-person.boulder.depth+1
          local x=math.max(x1,math.min(x2,position.x))
          local y=math.max(y1,math.min(y2,position.y))
          if math.abs(position.x-x)+math.abs(position.y-y)~=1 then x,y=cx,cy end
          person={npc=person.npc,script=person.script,x=x,y=y,boulder=person.boulder}
        end
        local path=interactionPlan(ds,game,person)
        if not path then return hands.blocked() end
        game.route,game.tapMark=path,nil
        return
      end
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
    if plan.reason then return hands.blocked(plan.reason) end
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
    local pending=state.unovaLanding
    if pending and game.battle and game.battle.kind=="wild" and game.player==pending.player
        and game.player.map==pending.map and session.mapId==pending.mapId and session.page=="LOCAL"
        and game.player.x==pending.x and game.player.y==pending.y and not game.route then
      display.stopWalk()
      pending.phase,pending.idle="battle",0
      state.paused=pending
      return
    end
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
    if saved.unovaGoal then
      display.stopWalk()
      local target=saved.unovaGoal
      if saved.phase~="return" or game.route or game.motion or game.script or game.pendingTap
          or game.player.x~=saved.x or game.player.y~=saved.y or not sameActor(game,target) then return end
      local path=nativePlan(display.ds,game,target)
      if path and path.face then
        game.route,game.tapMark=path,nil
        nativePace(game,target)
      end
      return
    end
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
    -- Game5 cancels the native route before battle.started. Remember only
    -- this landing, never an old tap or a journey owned by the regional map.
    state.unovaLanding=nil
    if ds.generation==5 and goal and goal.gearOwner==game.player and not state.trip
        and not goal.rockX and not goal.stone and not goal.rail and session.page=="LOCAL" then
      local p=game.player
      state.unovaLanding={game=game,player=p,mapId=session.mapId,map=p.map,
        x=p.x,y=p.y,unovaGoal=goal}
      -- Game5 advances eggs before world.stepped and Repel after it.
      -- A field script may still take precedence over either event.
      local landing=state.unovaLanding
      landing.expiring=p.repelSteps==1
      for slot,mon in ipairs(p.party or {}) do
        if mon.egg and mon.friendship==0 then
          landing.egg,landing.slot=mon,slot
          break
        end
      end
      return
    end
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
    if nextNode and nextNode.surf then return hold(nil) end
    if display.ds.four then
      if not nextNode and display.ds.travel then display.ds.travel.stop(display.sourceGame) end
      if state.options and game==state.game and game.player.starter then ds:repelBefore(state.options,position) end
    elseif nextNode and ds.origin and state.options then
      -- Game5 can chain steps during the landing tick. Release direction
      -- here to give the Bag an idle frame before entering wild terrain.
      if ds:unovaRepel(state.options,nextNode.x+ds.origin.x,nextNode.y+ds.origin.y,nil,nil,true) then
        return hold(nil)
      end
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

  -- In 0.4.35 the hideout script despawns actor 9 before playing any
  -- movement. Prepare the live cast for that command, leaving the reward,
  -- dialogue and removal entirely to the native script.
  local prepared
  local function prepareHideout(game,field,p)
    if prepared and not game.script and not game.route then
      if field.animation==prepared then field:clearAnimation() end
      prepared=nil
    end
    local path=game.route
    if not path or not path.face or path.index~=#path.nodes
        or game.script or game.mode~="field" or field.animation then return end
    local goal=path.goal
    if not goal or goal.actorId~=9 or not sameActor(game,goal) then return end
    local a=field:objectAt(p,goal.ax,goal.ay)
    if not display.ds:casteliaBall(p,a) or field:zone(p.map).script~=112 then return end
    local reader=require("src.import.gen5.Binary").reader
    field:animate(p,{commands={},script=reader(game.cart:member("a/0/5/7",112))},0)
    prepared=field.animation
  end

  -- Game5 may keep drawing the pickup animation's cast after the script
  -- sets the item flag. Hide only the stale copy, never the zone actor.
  local checkedPose
  local coldRoute
  function display.finishUnovaPickup(game)
    local field,p=game.field,game.player
    -- Route.update can clear the route in the same frame as the last
    -- step. Only dispatch on the indoor landing of this exact walk.
    if coldRoute and game.route~=coldRoute then
      local path,goal=coldRoute,coldRoute.goal
      coldRoute=nil
      if not game.route and not game.pendingTap and not game.motion and not game.script
          and game.mode=="field" and path.index==#path.nodes and p and p.x==4 and p.y==16
          and p.postgame and not p.flags[716] and sameActor(game,goal)
          and type(field:tile(p,4,17))=="table" then
        p.dir="down"
        game:event(display.ds.unovaStory.talk,"actor",goal.ax,goal.ay)
      end
    end
    if prepared or p and p.map=="zone:56" then prepareHideout(game,field,p) end
    local pose=field and field.animation
    if not pose or game.script or game.mode~="field" then checkedPose=nil;return end
    if checkedPose==pose or not p or pose.map~=p.map or not pose.list or not p.flags then return end
    checkedPose=pose
    local zone=field.zone and field:zone(p.map)
    if not zone or not zone.actors then return end
    for _,copy in ipairs(pose.list) do
      local obj=zone.actors[copy.id]
      if obj and obj~=copy and type(obj.script)=="number" and obj.script>=7000 and obj.script<=7305
          and obj.flag and obj.flag>0 and p.flags[obj.flag] then
        copy.hidden=true
      end
    end
  end

  local function checkLanding(game,pending)
    if not pending.interrupt and game.script and (game.mode=="encounter"
        or game.mode=="fade" or game.mode=="battle") then return end
    local p=game.player
    if (pending.egg or pending.expiring) and game==pending.game and p==pending.player
        and p.map==pending.map and session.mapId==pending.mapId and session.page=="LOCAL"
        and p.x==pending.x and p.y==pending.y and not game.route and not game.pendingTap
        and not state.trip and not state.paused then
      if game.script and (not pending.interrupt or pending.interrupt==game.script) then
        pending.interrupt=game.script
        return
      end
      -- Only resume a confirmed hatch or expiry. The ordinary return
      -- path checks manual input, actor identity and the path again.
      if pending.interrupt and not game.script and game.mode=="field" and not game.scriptError
          and (pending.expiring and not p.repelSteps or pending.egg
          and p.party[pending.slot]==pending.egg and not pending.egg.egg) then
        pending.phase,pending.idle="return",0
        state.paused=pending
      end
    end
    state.unovaLanding=nil
  end

  function M.step(game)
    if state.unovaLanding then checkLanding(game,state.unovaLanding) end
    local goal = game.route and game.route.goal
    if display.ds and display.ds.generation==5 then
      if goal and (goal.gearOwner or goal.gearDoor) then
        if goal.gearOwner and not sameActor(game,goal) or not hands.available(game,true) then
          coldRoute=nil
          display.ds.unovaRoute.cancel(game)
          goal=nil
        elseif goal.coldDoor then
          coldRoute=game.route
        end
        nativePace(game,goal)
        return
      end
      if state.nativeRun then nativePace(game,nil) end
    end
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
    local busy, why = walkBusy()
    if why == "battle" or session.battle then return M.pause() end
    if busy and why ~= "moving" then
      hold(nil); hands.run(game, false)
      local crossing = state.node and state.node.next
      if crossing and crossing.surfScript and game.script == crossing.surfScript then
        if game.mode == "dialogue" and not session.touchDown and not display.noticeShadeActive() then
          display.ds:unovaText(crossing)
        end
        return
      end
      if display.ds.generation==5 and game.mode=="dialogue" and state.node and state.options
          and not session.touchDown and not state.options.menu and not display.noticeShadeActive()
          and display.ds:unovaText(state.options) then return end
      if why=="dialog" and state.node and state.options and display.ds.four
          and not session.touchDown and not state.options.menu and not display.noticeShadeActive()
          and display.ds:advanceTravelText(state.options,game) then return end
      -- Game5's encounter animation can outlast the stall timeout before
      -- battle.started has a chance to save the destination.
      if display.ds.generation==5 and game.mode=="encounter" and game.script
          and state.node and not state.stick and not touched(game) then
        state.stuck=nil
        return
      end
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
    if dest.surf then
      hands.run(game, false)
      if busy or game.motion then return hold(nil) end
      if game.player.dir ~= dest.dir and state.wait < 15 then
        state.wait = state.wait + 1
        return hold(dest.dir)
      end
      hold(nil)
      if not dest.attempted and game.player.dir == dest.dir then
        dest.attempted = true
        if mod.world:useFieldAction("surf") then
          dest.surfScript, dest.textSpeed = game.script, "fast"
          return
        end
      end
      display.stopWalk()
      return hands.blocked()
    end
    local opts=display.explorerControls()
    if display.ds.generation==5 and not busy and not game.motion then
      opts.repelScript=nil
      local origin=display.ds.origin
      if origin and display.ds:unovaRepel(opts,dest.x+origin.x,dest.y+origin.y,nil,dest.upper) then return hold(nil) end
      if display.ds:unovaBike(state,state.holdRun and "run" or opts.mode) then return hold(nil) end
    elseif display.ds.four and not busy and not game.motion then
      local bike=opts.mode=="bike" and not state.holdRun
      if state.bikeAttempt~=opts.mode and bike~=(game.player.travel=="bike") and not display.ds:contestActive() then
        state.bikeAttempt=opts.mode
        hold(nil)
        if mod.world:useFieldAction("bicycle") then return end
      end
    end
    local run=state.holdRun or opts.mode=="run"
    local sand,origin=display.ds.unovaSand,display.ds.origin
    if run and sand and origin and sand.uses(game.player)
        and sand.pitAt(game.field,game.player,dest.x+origin.x,dest.y+origin.y) then run=false end
    hands.run(game,run)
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
