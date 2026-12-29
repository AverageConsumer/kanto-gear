return function(display, session, mod, state, hands)
  local M = {}
  local ways = { { "up", 0, -1 }, { "down", 0, 1 }, { "left", -1, 0 }, { "right", 1, 0 } }
  local walls, wallMap = {}, nil

  function M.plan(rows, width, height, sx, sy, tx, ty, blocked, shut)
    local function open(x, y)
      if x < 0 or y < 0 or x >= width or y >= height then return false end
      local at = y * width + x
      if x == sx and y == sy then return true end
      if blocked[at] then return false end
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

  local function route(overview, position, x, y, fx, fy, beside)
    if position.rail then return not beside and mod.world.canStep and railRoute(overview, position, x, y, fx, fy) or {} end
    local sx, sy = position.x, position.y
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
      local first, count, last = M.plan(overview.rows, overview.width, overview.height, sx, sy, goal.x, goal.y, blocked, shut)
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
    state.focus, state.preview, state.paused, state.finish = nil, nil, nil, nil
    state.node, state.tx, state.ty, state.holdRun = plan.node, plan.x, plan.y, run
    state.game, state.mapId, state.overview = display.sourceGame, overview.mapId, overview
    state.warp, state.lastDir, state.wait, state.replans, state.strays = plan.warp, plan.dir, 0, 0, 0
    session.dirty = true
  end

  function M.preview(overview, x, y)
    local position = display.ds:current()
    if not position or position.mapId ~= overview.mapId then return end
    local plan = route(overview, position, x, y, x, y, true)
    if plan.node then state.preview = plan end
  end

  function M.walkTo(model, x, y, run, planning)
    local overview, game = model.overview, display.sourceGame
    local l = model.walkLayout
    if not model.mapFull or not l or overview.mapId ~= session.mapId then return end
    local cx, cy = hands.cell(l, x, y, overview)
    local oldX, oldY = state.tx, state.ty
    if not planning then display.stopWalk() end
    if not cx or not planning and not run and cx == oldX and cy == oldY then return end
    if not hands.available(game, true) then return end
    local busy, why = mod.world:isBusy()
    if busy and why ~= "moving" then return end
    local position = display.ds:current()
    if not position or position.mapId ~= overview.mapId or cx == position.x and cy == position.y then return end
    local fx, fy = (x - l.left) / l.tileSize - 0.5, (y - l.top) / l.tileSize - 0.5
    if model.precise then fx, fy = cx, cy end
    local plan = route(overview, position, cx, cy, fx, fy)
    if planning then return plan end
    if not plan.node or plan.count == 0 then return hands.blocked() end
    if not run and plan.x == oldX and plan.y == oldY then return end
    start(overview, plan, run)
  end

  function M.pause()
    if state.paused then return end
    if not state.node or state.finish then return display.stopWalk() end
    local saved = { game = state.game, mapId = state.mapId, x = state.tx, y = state.ty, run = state.holdRun,
      overview = state.overview, phase = "battle", idle = 0 }
    display.stopWalk()
    state.paused = saved
  end

  local function resume(game, saved)
    if game ~= saved.game or session.mapId ~= saved.mapId then return display.stopWalk() end
    if session.battle or mod.world:isBusy() then saved.idle = 0; return end
    if touched(game) or session.page ~= "LOCAL" or not display.explorer.mapFull then return display.stopWalk() end
    if not hands.available(game, true) or session.touchDown then saved.idle = 0; return end
    saved.idle = saved.idle + 1
    if saved.idle < 12 then return end
    local position = display.ds:current()
    if not position or position.mapId ~= saved.mapId then return display.stopWalk() end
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
      for _, dir in ipairs({ state.lastDir or "down", "down", "up", "left", "right" }) do
        for _, way in ipairs(ways) do
          local letter = way[1] == dir and tile(state.overview, position.x + way[2], position.y + way[3])
          if letter == "" or letter == " " then finish[#finish + 1] = dir end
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
    if not state.node or state.finish then return end
    local position = display.ds:current()
    if not position or position.mapId ~= state.mapId or not follow(position) then return hold(nil) end
    hold(state.node.next and state.node.next.dir or nil)
  end

  function M.step(game)
    if state.paused then return resume(game, state.paused) end
    if not state.node and not state.stick then return end
    local busy, why = mod.world:isBusy()
    if why == "battle" or session.battle then return M.pause() end
    if busy and why ~= "moving" then
      hold(nil); hands.run(game, false)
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
      if session.touchDown ~= down or down.blockedUntilRelease or down.localMap.overview.mapId ~= position.mapId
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
      return display.stopWalk()
    end
    hands.run(game, state.holdRun or display.explorerControls().mode == "run")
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
