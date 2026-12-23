-- Build a read-only view of the current field. The speculative pass is
-- for explaining a missing prerequisite only. It never supplies input.
return function(Journey, compat, display, session, THEME)
  local move = display.walkField
  local dx,dy = {right=1,left=-1},{up=-1,down=1}
  local function tree(map,x,y)
    if not map.cellTile or not map.blockAt then return end
    local tile,ts = map:cellTile(x,y),map.def.tileset
    if not (ts=="OVERWORLD" and tile==0x3d or ts=="GYM" and tile==0x50) then return false end
    local block = map:blockAt(math.floor(x/2),math.floor(y/2))
    for _,swap in ipairs(session.game.data.field.cutTreeSwaps or {}) do
      if swap.before==block then return true end
    end
  end

  -- Only the Fortree gate has this interaction. A generic invisible
  -- object, even one with the same sprite, must never receive A.
  local function scopeGate(a,obj,id)
    if not id:match("_FORTREE_CITY$") or not obj.def or not obj.def.flag then return end
    local constants=require("src.core.game3.constants").of(a.profile.id)
    if obj.def.flag~=constants:flag("FLAG_HIDE_FORTREE_CITY_KECLEON")
        and obj.def.flag~=constants:flag("FLAG_HIDE_KECLEON_FORTREE") then return end
    local scripts=a.Space.bundle.scripts
    local checked=false
    for _,cmd in ipairs(scripts[obj.def.scriptKey] or {}) do
      if cmd.op=="checkitem" and cmd[1]==288 and cmd[2]==1 then checked=true end
      if checked and cmd.op=="goto_if" then
        for _,op in ipairs(scripts[cmd.target] or {}) do
          if op.op=="callstd" and op.std==5 then return {prompt=cmd.target,root=obj.def.scriptKey} end
        end
        return
      end
    end
  end

  local function gen3(world,p,id)
    local a,field=display.gen3,display.gen3Field
    local C,G=field.Collision,a.FieldMoves.GFX_IDS
    local forced=require("src.core.game3.forced_movement")
    local layout=C._mapDef.midLayout
    local function step(fx,fy,x,y,dir,level,warp)
      if not warp and (C.warpAt(x,y) or forced.isForcedMovementTile(C.behavior(x,y))) then return end
      local water=C.isWater(x,y)
      local afloat=C.isWater(fx,fy)
      local board=water and not afloat
      if board then
        if not C.isSurfable(C.behavior(x,y)) then return end
        level=C.elevationAt(x,y)
      end
      local ok,why=C.canEnter(display.sourceGame,x,y,{dir=dir,fromX=fx,fromY=fy,
        surfing=afloat or board,elevation=level})
      local action,script
      if not ok then
        if why~="entity" or water or not C.isWalkable(x,y) then return end
        local obj=field.Objects.at(x,y)
        if not obj then return end
        local gfx=obj.graphicsId or obj.gfx
        if gfx and gfx==G.CUT_TREE then action="CUT"
        elseif gfx and gfx==G.ROCK_SMASH_ROCK then action="ROCK_SMASH"
        else
          script=scopeGate(a,obj,id)
          if not script then return end
          action="DEVON_SCOPE"
        end
      elseif board then action="SURF" end
      return true,C.nextElevation(C._mapDef,level,x,y,fx,fy),action,script
    end
    local function hop(fx,fy,dir,level)
      -- Match Player's native jump direction, then require a safe landing.
      local lx,ly=C.ledgeLanding(display.sourceGame,fx,fy,dir)
      if not lx or C.isWater(fx,fy) or C.warpAt(lx,ly)
          or forced.isForcedMovementTile(C.behavior(lx,ly)) then return end
      local z=C.nextElevation(C._mapDef,level,lx,ly,fx,fy)
      if not C.canEnter(display.sourceGame,lx,ly,{surfing=false,elevation=z}) then return end
      return lx,ly,z
    end
    return layout.trueWidth or layout.width,layout.trueHeight or layout.height,step,C.isWater,C.ledgeLanding and hop
  end

  local function legacy(world,p)
    local map=world.map
    local gen2=compat.isGen2()
    local P=gen2 and require("src.world.gen2.Permissions")
    local normal=move.terrain(world,p)
    local function water(x,y) return map.isWaterCell and map:isWaterCell(x,y) end
    local function step(fx,fy,x,y,dir,level,warp)
      if not warp and map:warpAtCell(x,y) then return end
      if gen2 and not map:stepPermitted(fx,fy,dir) then return end
      if water(x,y) then
        if gen2 then
          local tile=map:cellCollision(x,y)
          if world:npcAt(x,y) or P.currentDirection(tile) or P.isWaterfall(tile) or P.isWhirlpool(tile) then return end
        else
          for _,a in ipairs(world.entities or {}) do
            if a~=p and not a.passable and a.cellX==x and a.cellY==y then return end
          end
        end
        return true,nil,not water(fx,fy) and "SURF" or nil
      end
      if (warp and move.terrain(world,p,x,y) or normal)(fx,fy,x,y,dir) then return true end
      if gen2 then
        if P.isCutTree(map:cellCollision(x,y)) then return true,nil,"CUT" end
      elseif not map:isWalkableCell(x,y) and tree(map,x,y) then return true,nil,"CUT" end
    end
    return map.widthCells,map.heightCells,step,water
  end

  return function(atlas,t,world,p,yieldWork)
    local id=session.mapId
    local w,h,step,water,hop=(display.gen3 and gen3 or legacy)(world,p,id)
    local o={mapId=id,width=w,height=h,drawTerrain=true}
    display.connections.refresh(o)
    local landings={}
    for _,n in ipairs(o.neighbors or {}) do
      local check=display.connections.enter(o,n,world,p,function() return false end)
      landings[n.id..n.dir]=function(x,y)
        return check(x,y,x+(dx[n.dir] or 0),y+(dy[n.dir] or 0),n.dir,nil,not not water(x,y))
      end
    end
    local function landing(e,x,y)
      local f=landings[e.to..e.dir]
      return f and f(x,y)
    end
    local function warp(row)
      local dir,door=move.transition(world,row.x,row.y)
      return row.x,row.y+(door and 1 or 0),dir,door
    end
    local goals
    if t.target.id==id and t.target.point then
      local reason
      goals,reason=display.travelTargets.goals(t.target.point,o)
      if reason then return nil,nil,reason end
    else
      goals=Journey.goals(atlas,id,t.target,w,h,t.skip,t.visits,landing,warp,t.via)
    end
    local unlocked,missing={},{}
    local function allowed(action)
      if unlocked[action]==nil then
        if action=="DEVON_SCOPE" then
          unlocked[action]=display.gen3Field.Bag.has(display.gen3.session.bag,action,1)==true
        elseif display.gen3 then unlocked[action]=display.gen3:toolUnlocked({move=action})==true
        else unlocked[action]=THEME.fieldTools.unlocked({move=action},session.game.save,compat.isGen2())==true end
      end
      return unlocked[action]
    end
    local diagnose=false
    local function enter(fx,fy,x,y,dir,level,g)
      local ok,z,action,script=step(fx,fy,x,y,dir,level,g and g.edge and g.edge.warp and not g.door)
      if action and not allowed(action) then
        missing[action]=true
        if not diagnose then return end
      end
      return ok,z,action,script
    end
    local function search()
      if goals.minimum then
        return Journey.search(w,h,p.cellX,p.cellY,p.currentElevation,goals,enter,yieldWork,hop)
      end
    end
    local node,goal=search()
    -- Do not send a player around the entire region because a distant
    -- shortcut *might* bypass an unavailable move. Prefer local detours.
    if next(missing) and (not node or goal.cost>goals.minimum+6) then
      diagnose=true
      local path,alternative=search()
      while path and (not goal or alternative.cost<goal.cost) do
        if missing[path.action] then return nil,nil,path.action end
        path=path.next
      end
    end
    if goal then goal.overview=o end
    local function recheck(fx,fy,x,y,dir,level,g)
      if math.abs(x-fx)+math.abs(y-fy)==2 then
        if not hop then return end
        local lx,ly=hop(fx,fy,dir,level)
        return lx==x and ly==y
      end
      return enter(fx,fy,x,y,dir,level,g)
    end
    return node,goal,nil,recheck
  end
end
