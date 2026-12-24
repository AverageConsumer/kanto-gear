-- Direct outdoor connections only. Keep the active map's cell coordinates
-- everywhere, including negative positions to the north and west.
return function(compat, display, session)
  local directions = {north="up", south="down", west="left", east="right"}
  local edges = {}

  function edges.release(o)
    if not o then return end
    for _, n in ipairs(o.neighbors or {}) do
      if n.renderer then n.renderer:release() end
    end
    o.neighbors, o.neighborSource, o.neighborCount = nil, nil, nil
  end

  local function draw(n, x, y, size)
    local base = display.gen3Map or display.nativeMap
    if not base then return end
    local renderer = n.renderer or base.new(base.graphics, base.tilesets)
    n.renderer = renderer
    if n.def then
      if not renderer:prepare(n.def) then return end
    elseif not renderer:prepare(n.view, session.game.data, n.view.mapImage ~= nil) then return end
    renderer:draw(x,y,size)
    n.painted = true
  end

  function edges.refresh(o)
    local world = session.game.overworld or session.game.world
    local native = display.gen3Field and display.gen3Field.Map
    local source = native and native.neighborList or world and world.neighbors
    if not source or not world or not world.map or world.map.id ~= o.mapId
        or o.cave or o.disabled or not o.drawTerrain then return edges.release(o) end
    if o.neighborSource == source and o.neighborCount == #source then return end
    edges.release(o)
    local list = {}
    local function add(id,dir,x,y,w,h,def,view)
      if not directions[dir] or not w or not h or id == o.mapId then return end
      list[#list+1] = {id=id,dir=directions[dir],x=x,y=y,w=w,h=h,
        def=def,view=view,draw=draw}
    end
    if native then
      local C = require("src.core.game3.connections")
      for _, row in ipairs(source) do
        if row.def and row.def.midLayout and directions[row.dir] then
          local l = row.def.midLayout
          local offset = row.offset or 0
          local x,y = C.localPos(row,offset,offset,o.width,o.height)
          add(row.map,row.dir,offset-x,offset-y,l.trueWidth or l.width,l.trueHeight or l.height,row.def)
        end
      end
    elseif world.map.connection then
      local gen2 = compat.isGen2()
      for _, row in ipairs(source) do
        local id = row.id or row.map.id
        local x,y = row.ox/16,row.oy/16
        for dir in pairs(directions) do
          local c = world.map:connection(dir)
          if c and (c.mapId or c.map) == id then
            local map = gen2 and world:connectionMap(id) or row.map
            if map and (not gen2 or row.image) then
              local view = {map=map,mapImage=row.image}
              if not gen2 and world.paletteNameFor then
                function view:paletteNameFor(m) return world:paletteNameFor(m) end
              end
              add(id,dir,x,y,map.widthCells,map.heightCells,nil,view)
            end
          end
        end
      end
    end
    if #list>0 then o.neighbors = list end
    o.neighborSource, o.neighborCount = source,#source
  end

  -- Read the host's visible neighbor pools only. A map definition also
  -- contains hidden events, removed pickups and story-dependent actors.
  function edges.actors(world,n,visit)
    local function emit(a)
      if not a or a.foreignMap or a.visible==false or a.hidden or a.invisible or a.removed
          or a.disguise or not a.cellX or not a.cellY or a.cellX<0 or a.cellY<0
          or a.cellX>=n.w or a.cellY>=n.h then return end
      visit(a,n)
    end
    if n.def then
      local pool = require("src.core.game3.ghosts").forDraw(n.id)
      if pool then for _,a in ipairs(pool) do emit(a) end end
    else
      for _,g in ipairs(world.ghosts or {}) do
        if g.map and g.map.id==n.id and g.ox==n.x*16 and g.oy==n.y*16 then emit(g.npc) end
      end
    end
  end

  -- A preview cannot bind a second map to the live collision engine.
  -- Check static terrain here, then replan against live actors on arrival.
  function edges.enter(o,n,world,p,localEnter)
    local gen2 = compat.isGen2()
    local P = n.def and require("src.core.CollPermissions") or gen2 and require("src.world.gen2.Permissions")
    local C = n.def and display.gen3Field.Collision
    local Forced = C and require("src.core.game3.forced_movement")
    local blocked = C and {up=C.isNorthBlocked,down=C.isSouthBlocked,
      left=C.isWestBlocked,right=C.isEastBlocked}
    local collision = not C and not gen2 and require("src.world.Collision")
    local map = n.view and n.view.map
    local occupied = {}
    -- Gen 3 also classifies ordinary bridge tiles as warp behavior.
    -- Avoid actual warp coordinates while planning through a neighbor.
    for _,w in ipairs(n.def and n.def.warps or {}) do
      if w.x and w.y then occupied[w.y*n.w+w.x] = true end
    end
    edges.actors(world,n,function(a)
      if a.passable then return end
      -- A stationary field obstacle may be cleared after crossing. Reserve
      -- warps, people and moving actors unconditionally, even on shared cells.
      local key=a.cellY*n.w+a.cellX
      local action=C and not a.moving and display.walkField.obstacle(a)
      occupied[key] = not occupied[key] and action or true
      if a.moving and a.targetX and a.targetY then occupied[a.targetY*n.w+a.targetX] = true end
    end)
    local function localCell(x,y)
      return x>=0 and y>=0 and x<o.width and y<o.height
    end
    return function(fx,fy,x,y,dir,level,afloat)
      local crossing = localCell(fx,fy)
      if localCell(x,y) then
        if not crossing then return false end
        return localEnter(fx,fy,x,y,dir,level)
      end
      if crossing and dir~=n.dir then return false end
      x,y = x-n.x,y-n.y
      if x<0 or y<0 or x>=n.w or y>=n.h then return false end
      local action=occupied[y*n.w+x]
      if action==true or crossing and action then return false end
      if not crossing then fx,fy = fx-n.x,fy-n.y end
      if C then
        local def = n.def
        local tile = def.midLayout:collAt(x,y)
        local behavior = C.behaviorOn(def,x,y)
        if P.isLedge(tile) or Forced.isForcedMovementTile(behavior) then return false end
        local water = C.isWaterOn(def,x,y,tile)
        if afloat==nil then afloat=p.surfing end
        if water and (not afloat or action) or not P.isWalkable(tile) and not (water and P.isWater(tile)) then return false end
        if crossing then
          if blocked[dir](C.behavior(fx,fy)) then return false end
          fx,fy = nil,nil
        end
        level = level or p.currentElevation
        if C.directionallyImpassableOn(def,fx,fy,x,y,dir)
            or not crossing and C.elevationMismatchOn(def,level,x,y) then return false end
        return true,C.nextElevation(def,level,x,y,fx,fy),action
      end
      if map:warpAtCell(x,y) then return false end
      if gen2 then
        local tile = map:cellCollision(x,y)
        if P.isIce(tile) or P.currentDirection(tile) or P.doorForcedDirection(tile)
            or not (map:isWalkable(x,y) or afloat and map:isWaterCell(x,y)) then return false end
        if crossing then
          local wall = P.sideBlocks(world.map:cellCollision(fx,fy))
          return not (wall and wall[dir]) and P.neighborBlocks(dir,tile)~=dir
        end
        return map:stepPermitted(fx,fy,dir)
      end
      return (map:isWalkableCell(x,y) or afloat and map:isWaterCell(x,y)) and (crossing or not collision.pairBlocked(map,p,fx,fy,x,y))
    end
  end
  return edges
end
