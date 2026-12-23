-- Read live field objects without adding them to the discovery checklists.
-- Only ordinary input is allowed to start a conversation or change maps.
return function(compat, display, session)
  local Targets = {}
  local directions = { {"up",0,-1}, {"down",0,1}, {"left",-1,0}, {"right",1,0} }

  local function visible(actor)
    return actor and not actor.foreignMap and actor.visible ~= false
      and not actor.hidden and not actor.invisible and not actor.removed
  end

  local function field()
    return session.game.overworld or session.game.world
  end

  function display.refreshPeople(model, now)
    if not model.mapFull or not model.mapSnapshot or model.overview.disabled
        or model.overview.mapId ~= session.mapId or model.peopleAt and now < model.peopleAt then return false end
    local world, adapter = field(), display.gen3Field
    if not world or not world.map or world.map.id ~= session.mapId then return false end
    model.peopleAt = now + .15
    if not model.baseMarkers then
      model.baseMarkers, model.baseKey = model.markers, model.mapCacheKey
      model.taken, model.known = {}, {}
      for _, m in ipairs(model.markers) do
        if m.kind ~= "warp" then
          model.taken[m.y*model.overview.width+m.x] = true
          local a = m.actor
          if a and a.index then model.known[a.index] = true end
          if a and a.id then model.known[a.id] = true end
        end
      end
    end
    local people, keys = {}, {}
    local function collect(npc, id)
      if not visible(npc) or model.known[id] then return end
      local x,y = npc.cellX,npc.cellY
      local def = npc.def or {}
      local sprite = npc.spriteId or npc.spriteDef and npc.spriteDef.id or def.sprite
      if not x or not y or x < 0 or y < 0 or x >= model.overview.width or y >= model.overview.height
          or model.taken[y*model.overview.width+x] or (not sprite and not npc.graphicsId) then return end
      local actor = {spriteId=sprite, palette=def.palette, graphicsId=npc.graphicsId, facing=npc.facing}
      people[#people+1] = {kind="person", state="open", actor=actor, npc=npc, x=x, y=y}
      keys[#keys+1] = table.concat({tostring(id),tostring(npc),x,y,tostring(npc.facing),tostring(npc.graphicsId or sprite)},":")
    end
    if adapter then
      local objects = adapter.Objects
      if objects._mapId == session.mapId then
        for _,id in ipairs(objects.listActive()) do collect(objects.find(id),id) end
      end
    else
      for _,npc in ipairs(world.npcs or {}) do collect(npc,npc.id) end
    end
    local key = table.concat(keys,"/")
    if key == model.peopleKey then return false end
    local markers = {}
    for _,m in ipairs(model.baseMarkers) do markers[#markers+1] = m end
    for _,m in ipairs(people) do markers[#markers+1] = m end
    model.markers, model.peopleKey = markers, key
    model.mapCacheKey = (model.baseKey or "") .. "|" .. key
    return true
  end

  local function counter(world,x,y)
    if display.gen3Field then
      local C = display.gen3Field.Collision
      return C.cell and require("src.core.game3.scripting.collision_std").isCounter(C.cell(x,y))
    end
    if compat.isGen2() then
      return require("src.world.gen2.Permissions").isCounter(world.map:cellCollision(x,y))
    end
    return world.map.isCounterCell and world.map:isCounterCell(x,y)
  end

  function Targets.present(world, person)
    local npc = person.npc
    if not visible(npc) or npc.moving or npc.cellX ~= person.x or npc.cellY ~= person.y then return false end
    if display.gen3Field then
      local objects = display.gen3Field.Objects
      return objects._mapId == session.mapId and objects.at(person.x,person.y) == npc
    end
    return world:npcAtCell(person.x,person.y) == npc
  end

  -- Breadth-first search stops at the closest cell from which A will
  -- address this particular person, including across a service counter.
  function Targets.talkCells(world, o, person)
    local goals = {}
    local function inside(x,y) return x>=0 and y>=0 and x<o.width and y<o.height end
    for _,d in ipairs(directions) do
      local x,y = person.x-d[2], person.y-d[3]
      if inside(x,y) and counter(world,x,y) then x,y = x-d[2], y-d[3] end
      if inside(x,y) then goals[y*o.width+x] = d[1] end
    end
    return goals
  end

  -- Some warps fire on arrival. Others require a direction from the mat,
  -- or (animated GBA doors) an upward press from the pavement below it.
  function Targets.transition(world,x,y,preview)
    local map = world.map
    if display.gen3Field then
      local C = display.gen3Field.Collision
      if not C.warpAt(x,y) then return end
      local dir = C.arrowWarpDir and C.arrowWarpDir(C.behavior(x,y))
      if dir then return dir end
      if preview then return end
      if C.isDoorWarp and C.isDoorWarp(display.sourceGame,x,y) then return "up",true end
      if C.isExitWarp and C.isExitWarp(display.sourceGame,x,y) then return "down" end
    elseif map:warpAtCell(x,y) then
      if compat.isGen2() then
        return require("src.world.gen2.Permissions").carpetDirection(map:cellCollision(x,y))
      elseif map.isWarpTileCell and not map:isWarpTileCell(x,y) then
        local Warp = require("src.world.Warp")
        local data = session.game.data.field
        for _,d in ipairs(directions) do
          if Warp.extraCheck(map,data and data.warpCarpets,x,y,d[1]) then return d[1] end
        end
      end
    end
  end
  function display.exitDirection(id,x,y)
    local world=field()
    if world and world.map and world.map.id==id then return Targets.transition(world,x,y,true) end
  end
  return Targets
end
