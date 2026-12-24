-- Build a read-only view of the current field. The speculative pass is
-- for explaining a missing prerequisite only. It never supplies input.
return function(Journey, compat, display, session, THEME)
  local move = display.walkField
  local dx,dy = {right=1,left=-1},{up=-1,down=1}
  local function tree(map,x,y)
    if not map.cellTile or not map.blockAt or not map.def then return end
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

  function move.obstacle(obj)
    if not display.gen3 then return end
    local gfx,G=obj.graphicsId or obj.gfx,display.gen3.FieldMoves.GFX_IDS
    if gfx and gfx==G.CUT_TREE then return "CUT" end
    if gfx and gfx==G.ROCK_SMASH_ROCK then return "ROCK_SMASH" end
  end

  local function gen3(world,p,id)
    local a,field=display.gen3,display.gen3Field
    local C=field.Collision
    local forced=require("src.core.game3.forced_movement")
    local layout=C._mapDef and C._mapDef.midLayout or {}
    local water=C.isWater or function() return false end
    local function step(fx,fy,x,y,dir,level,warp)
      if not warp and (C.warpAt(x,y) or forced.isForcedMovementTile(C.behavior(x,y))) then return end
      local wet=water(x,y)
      local afloat=water(fx,fy)
      local board=wet and not afloat
      if board then
        if not C.isSurfable(C.behavior(x,y)) then return end
        level=C.elevationAt(x,y)
      end
      local ok,why=C.canEnter(display.sourceGame,x,y,{dir=dir,fromX=fx,fromY=fy,
        surfing=afloat or board,elevation=level})
      local action,script
      if not ok then
        if why~="entity" or wet or not C.isWalkable(x,y) then return end
        local obj=field.Objects.at(x,y)
        if not obj then return end
        action=move.obstacle(obj)
        if not action then
          script=scopeGate(a,obj,id)
          if not script then return end
          action="DEVON_SCOPE"
        end
      elseif board then action="SURF" end
      return true,C.nextElevation and C.nextElevation(C._mapDef,level,x,y,fx,fy) or level,action,script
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
    return layout.trueWidth or layout.width,layout.trueHeight or layout.height,step,water,C.ledgeLanding and hop
  end

  local function legacy(world,p)
    local map=world.map
    local gen2=compat.isGen2()
    local P=gen2 and require("src.world.gen2.Permissions")
    local collision=not gen2 and require("src.world.Collision")
    local data=session.game.data.field or {}
    local spinners=data.spinners and data.spinners[map.id] or {}
    local function water(x,y) return map.isWaterCell and map:isWaterCell(x,y) end
    local function occupied(x,y)
      if gen2 and world:npcAt(x,y) then return true end
      for _,a in ipairs(world.entities or {}) do
        if a~=p and not a.passable and (a.cellX==x and a.cellY==y
            or a.moving and a.targetX==x and a.targetY==y) then return true end
      end
    end
    local function step(fx,fy,x,y,dir,level,warp)
      if not warp and map:warpAtCell(x,y) then return end
      if gen2 and not map:stepPermitted(fx,fy,dir) then return end
      if occupied(x,y) then return end
      if water(x,y) then
        if gen2 then
          local tile=map:cellCollision(x,y)
          if P.currentDirection(tile) or P.isWaterfall(tile) or P.isWhirlpool(tile) then return end
        end
        return true,nil,not water(fx,fy) and "SURF" or nil
      end
      if gen2 then
        local tile=map:cellCollision(x,y)
        if not warp and (P.isIce(tile) or P.currentDirection(tile) or P.doorForcedDirection(tile)) then return end
        if P.isCutTree(tile) then return true,nil,"CUT" end
        return map:isWalkable(x,y)
      end
      if not map:isWalkableCell(x,y) then
        if tree(map,x,y) then return true,nil,"CUT" end
        return
      end
      if collision.pairBlocked(map,p,fx,fy,x,y) then return end
      for _,spin in ipairs(spinners) do
        if not warp and spin.x==x and spin.y==y then return end
      end
      return true
    end

    -- Gen 2 reads the facing mask under the player. Gen 1 matches the
    -- pair of standing/front tiles and runs a two-cell scripted hop.
    local function hop(x,y,dir)
      local ax,ay=dx[dir] or 0,dy[dir] or 0
      local lx,ly=x+2*ax,y+2*ay
      if not map.inBounds or not map:inBounds(lx,ly) or water(x,y) then return end
      if gen2 then
        local facings=P.ledgeFacings(map:cellCollision(x,y))
        if not (facings and facings[dir] and map:isWalkable(lx,ly)) then return end
      else
        if not map.cellTile or not map.def or not data.ledges then return end
        local standing,front=map:cellTile(x,y),map:cellTile(x+ax,y+ay)
        local found=false
        for _,l in ipairs(data.ledges) do
          if (l.tileset or "OVERWORLD")==map.def.tileset and l.facing==dir and l.input==dir
              and l.standingTile==standing and l.ledgeTile==front then found=true; break end
        end
        if not found or not map:isWalkableCell(lx,ly) then return end
      end
      if not occupied(lx,ly) and not map:warpAtCell(lx,ly) and not water(lx,ly) then return lx,ly end
    end
    return map.widthCells,map.heightCells,step,water,hop
  end

  -- Only refine the chosen Gen 1 passage. The entrance and exit can
  -- share a map ID while belonging to disconnected parts of that floor.
  -- Flood from each landing with the ordinary search budget. Real NPCs
  -- and step permissions are checked again on every live floor.
  local function passageRoute(atlas,first,skip,yieldWork,allowed,world)
    local data=session.game.data
    local dark=data.field and data.field.darkMaps
    if session.discoveryPolicy and session.discoveryPolicy.mode~="spoiler"
        and not (session.game.save and session.game.save.flashLit) then
      for _,name in ipairs(dark and dark.maps or {}) do
        if first.to==name then
          -- Use the same eligibility hook as the host, including HM mods.
          local canLight
          if world.partyKnows then canLight=world:partyKnows("FLASH")
          else canLight=allowed("FLASH") end
          if not canLight then return nil,"FLASH" end
        end
      end
    end
    local Map=require("src.world.Map")
    local function reachable(edge)
      local def=atlas.maps[edge.to]
      local start=def.warps and def.warps[edge.warp.destWarp]
      local tiles=data.tilesets[def.tileset]
      local exits={}
      if not start or not tiles then return exits end
      local map=Map.new(def,tiles)
      local view={map=map}
      local w,h,step,_,hop=legacy(view,{})
      local function enter(fx,fy,x,y,dir)
        local warp=map:warpAtCell(x,y)
        local ok,_,action=step(fx,fy,x,y,dir,nil,warp)
        if not ok or action and not allowed(action) then return end
        if not warp then return true end
        if map:isWarpTileCell(x,y) or move.transition(view,x,y) then
          exits[warp.def]=true
        end
        -- Stepping onto a ladder ends this floor's search in that direction.
      end
      Journey.search(w,h,start.x,start.y,nil,{},enter,yieldWork,hop)
      return exits
    end
    return Journey.passage(atlas,first,skip,reachable)
  end

  -- A gate can cross a map boundary (Johto and Kanto remakes), or
  -- connect two separated parts of a single route (including LAST_MAP).
  -- Keep only the next two doorways and the final tapped tile. Never
  -- retain the rendered neighbor across a load or bind speculative maps.
  local function gateMaps()
    local data=session.game.data
    return compat.isGen2() and data.gen2Maps or data.maps
  end

  local function doorway(world,row)
    local dir,door=move.transition(world,row.x,row.y)
    -- Some double doors have two landing cells but only one usable
    -- entrance. Check the live collision rules before routing to either.
    if display.gen3 then
      if not display.gen3Field.Collision.warpAt(row.x,row.y) then return end
    elseif not compat.isGen2() and not dir and not world.map:isWarpTileCell(row.x,row.y) then
      return
    end
    return row.x,row.y+(door and 1 or 0),dir,door
  end

  -- A local tap and an atlas leg both become the same pair of door
  -- commands. Keep the final point in its own coordinate system.
  local function crossing(gate,id,exit,target)
    local scale=display.gen3 and 1 or 2
    target.arrival=exit.destWarp
    return {overview={mapId=id,width=gate.width*scale,height=gate.height*scale},
      x=exit.x,y=exit.y,gateTarget=target}
  end

  local function gateGoal(goals,world,width,row,landing,nextLeg)
    local x,y,dir,door=doorway(world,row)
    if not x then return end
    goals[y*width+x]={x=x,y=y,cost=0,warp=not door,dir=dir,door=door,
      edge=Journey.edge(session.mapId,nextLeg.overview.mapId,nil,row),through=nextLeg,landing=landing}
    goals.minimum=0
  end

  local function gateExits(world,width,target)
    local maps=gateMaps()
    local def=maps[session.mapId]
    local goals={left=0,top=0}
    local dest=target.overview.mapId
    local landing=maps[dest].warps[target.arrival]
    for _,row in ipairs(def.warps or {}) do
      if row.destWarp==target.arrival and (row.destMap==dest or row.destMap=="LAST_MAP") then
        gateGoal(goals,world,width,row,landing,target)
      end
    end
    return goals
  end

  local function gateEntries(world,o,edge,remote,reachable)
    local maps=gateMaps()
    local id=remote and edge.id or session.mapId
    local source=maps and maps[id]
    local goals={left=0,top=0}
    if not source or not source.warps then return goals end
    local checked,connects={},false
    for _,row in ipairs(source.warps) do
      local gate=Journey.gate(maps,id,row)
      if gate then
        for _,exit in ipairs(gate.warps) do
          local arrival,dest=Journey.gateExit(maps,id,row,exit)
          local localExit=dest==session.mapId
          local nextMap=edge and dest==edge.id
          if arrival and (localExit and not remote or nextMap) then
            if nextMap then connects=true end
            local x=arrival.x+(nextMap and edge.x or 0)
            local y=arrival.y+(nextMap and edge.y or 0)
            if checked[arrival]==nil then checked[arrival]=reachable(x,y,nextMap) or false end
            local goal=checked[arrival]
            if goal then
              if remote then
                -- Reach the neighbor first. Its live field will select
                -- the doorway, including any local actors or restrictions.
                for _,d in ipairs({{1,0},{-1,0},{0,1},{0,-1}}) do
                  local ax,ay=edge.x+row.x+d[1],edge.y+row.y+d[2]
                  if move.inside(edge,ax,ay) then
                    goals[#goals+1]={x=ax,y=ay,target=goal}
                  end
                end
              else
                local target={overview={mapId=dest,width=nextMap and edge.w or o.width,
                  height=nextMap and edge.h or o.height},
                  x=goal.x-(nextMap and edge.x or 0),y=goal.y-(nextMap and edge.y or 0)}
                if localExit and edge then target.rejoin=edge.id end
                gateGoal(goals,world,o.width,row,Journey.landing(maps,row),crossing(gate,row.destMap,exit,target))
              end
              break
            end
          end
        end
      end
    end
    return goals,connects
  end

  local function destinations(atlas,t,world,p,id,w,h,water)
    local o={mapId=id,width=w,height=h,drawTerrain=true}
    if t.target.id==id and t.target.point then
      local goals,reason=display.travelTargets.goals(t.target.point,o)
      return goals,o,reason
    end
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
      return doorway(world,row)
    end
    return Journey.goals(atlas,id,t.target,w,h,t.skip,t.visits,landing,warp,t.via),o
  end

  -- A detail-map cell uses exactly the same coordinate space and terrain
  -- search as a precise Explorer tap once it is in the loaded neighborhood.
  local function nearby(t,id,w,h,p)
    if t.gateTarget or t.via then return end
    local dest=t.target
    local point=dest.point
    if not point or point.kind~="cell" then return end
    local o={mapId=id,width=w,height=h,drawTerrain=true}
    local r={overview=o,sx=p.cellX,sy=p.cellY,x=point.x,y=point.y,arrival=t.arrival}
    if dest.id==id then return r end
    display.connections.refresh(o)
    for _,edge in ipairs(o.neighbors or {}) do
      if edge.id==dest.id then
        r.edge,r.x,r.y=edge,point.x+edge.x,point.y+edge.y
        return r
      end
    end
  end

  local function plan(atlas,t,world,p,yieldWork,regional)
    local id=session.mapId
    local w,h,step,water,hop=(display.gen3 and gen3 or legacy)(world,p,id)
    local touch=t.touch or not regional and nearby(t,id,w,h,p)
    local goals,o,reason
    local localStep=step
    local sx,sy=p.cellX,p.cellY
    local request=touch or t
    if request.gateTarget then
      goals=gateExits(world,w,request.gateTarget)
      o={mapId=id,width=w,height=h}
    elseif touch then
      o,sx,sy=touch.overview,touch.sx,touch.sy
      local edge=touch.edge
      if edge then
        local localWater=water
        local cross=display.connections.enter(o,edge,world,p,localStep)
        water=function(x,y)
          if not move.inside(edge,x,y) then return localWater(x,y) end
          x,y=x-edge.x,y-edge.y
          if edge.def then return display.gen3Field.Collision.isWaterOn(edge.def,x,y) end
          local map=edge.view.map
          return map.isWaterCell and map:isWaterCell(x,y)
        end
        step=function(fx,fy,x,y,dir,level)
          local inNext=move.inside(edge,x,y)
          if not inNext and (x<0 or y<0 or x>=o.width or y>=o.height) then return end
          local fromNext=move.inside(edge,fx,fy)
          if inNext or fromNext then
            -- Boarding inside the neighbor is speculative until we land
            -- and plan again against the live field. Never board on a seam.
            local afloat=not not water(fx,fy)
            local board=fromNext and inNext and not afloat and water(x,y)
            if board and edge.def then
              local C=display.gen3Field.Collision
              if not C.isSurfable(C.behaviorOn(edge.def,x-edge.x,y-edge.y)) then return end
              level=C.elevationOn(edge.def,x-edge.x,y-edge.y)
            end
            -- Budget Cut and Rock Smash like local actions. Once across,
            -- replan on the live map before issuing input.
            local ok,z,action=cross(fx,fy,x,y,dir,level,afloat or board)
            return ok,z,ok and board and "SURF" or action
          end
          return localStep(fx,fy,x,y,dir,level)
        end
      end
      if touch.read then
        goals=display.travelTargets.goals(touch.read,o)
        w,h=o.width,o.height
        goals.left,goals.top=0,0
      else
        goals,w,h=move.goals(touch,water)
      end
    else
      goals,o,reason=destinations(atlas,t,world,p,id,w,h,water)
      if reason then return nil,nil,reason end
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
    if touch and not touch.goals and not touch.read and not touch.visible and not p.surfing and not p.underwater
        and water(touch.x,touch.y) and not water(sx,sy) and not allowed("SURF") then
      return nil,nil,"SURF"
    end
    local diagnose=false
    local function enter(fx,fy,x,y,dir,level,g)
      if touch and touch.visible and not touch.visible(x,y) then return end
      local ok,z,action,script=step(fx,fy,x,y,dir,level,g and (g.warp or g.edge and g.edge.warp and not g.door))
      if action and not allowed(action) then
        missing[action]=true
        if not diagnose then return end
      end
      return ok,z,action,script
    end
    if hop and touch then
      local jump=hop
      hop=function(x,y,dir,level)
        if x<0 or y<0 or x>=o.width or y>=o.height then return end
        if touch.visible and not touch.visible(x+(dx[dir] or 0),y+(dy[dir] or 0)) then return end
        local lx,ly,z=jump(x,y,dir,level)
        if lx and lx>=0 and ly>=0 and lx<o.width and ly<o.height
            and (not touch.visible or touch.visible(lx,ly)) then return lx,ly,z end
      end
    end
    local function search()
      if goals.minimum then
        local cycling=display.gen3 and display.gen3.hoenn and (p.biking or t.mode=="bike" or t.mode=="both")
        return Journey.search(w,h,sx,sy,p.currentElevation,goals,enter,yieldWork,hop,cycling)
      end
    end
    local node,goal=search()
    local connects
    local localTarget=touch and not touch.goals and not touch.read and not touch.person
        or not touch and t.target.id==id
    if not node and localTarget and goals.minimum and not request.visible and not o.cave
        and not request.arrival and not request.gateTarget then
      local function landing(x,y,neighbor)
        local level
        if display.gen3 then
          local C,e=display.gen3Field.Collision,request.edge
          level=neighbor and C.elevationOn(e.def,x-e.x,y-e.y) or C.elevationAt(x,y)
        end
        local _,reachable=Journey.search(w,h,x,y,level,goals,enter,yieldWork,hop)
        return reachable
      end
      local entrances
      entrances,connects=gateEntries(world,o,request.edge,false,landing)
      if not entrances.minimum and request.edge then
        local approaches=gateEntries(world,o,request.edge,true,landing)
        if #approaches>0 then
          local approach={left=goals.left,top=goals.top,minimum=0}
          for _,a in ipairs(approaches) do
            approach[(a.y-goals.top)*w+a.x-goals.left]={x=a.target.x,y=a.target.y,cost=0}
          end
          goals=approach
          node,goal=search()
        end
      end
      if entrances.minimum then
        step=localStep
        goals,w,h=entrances,o.width,o.height
        node,goal=search()
      end
    end
    -- Do not send a player around the entire region because a distant
    -- shortcut *might* bypass an unavailable move. Prefer local detours.
    if next(missing) and (not node or goal.cost>goals.minimum+(touch and 0 or 6)) then
      diagnose=true
      local path,alternative=search()
      while path and (not goal or alternative.cost<goal.cost) do
        if missing[path.action] then return nil,nil,path.action end
        path=path.next
      end
    end
    diagnose=false
    if goal and goal.via and not goal.via.next and not t.via then
      local row,exit=goal.edge.warp,goal.via.edge.warp
      local gate=Journey.gate(atlas.maps,id,row)
      local arrival,dest=Journey.gateExit(atlas.maps,id,row,exit)
      if gate and arrival and dest==goal.via.edge.to then
        goal.landing=Journey.landing(atlas.maps,row)
        goal.through=crossing(gate,row.destMap,exit,{overview={mapId=dest}})
      end
    end
    if goal and goal.via and not goal.through and not t.via and not touch and not display.gen3 and not compat.isGen2()
        and session.game.data.tilesets and atlas.maps[goal.edge.to].tileset then
      local entry=goal.edge
      goal.via,reason=passageRoute(atlas,entry,t.skip,yieldWork,allowed,world)
      if not goal.via then return nil,nil,reason end
    end
    if touch and not t.touch and touch.edge then
      if not node then
        -- A distant connection (e.g. a cave) can still bypass a split
        -- road. Never propose a gate whose far side just failed the search.
        if connects then return end
        return plan(atlas,t,world,p,yieldWork,true)
      elseif not goal.through then
        -- Travel owns the final point. Commit only up to the boundary,
        -- then resolve the rest against the live field after map.entered.
        local edge,n=touch.edge,node
        while n.next and not move.inside(edge,n.next.x,n.next.y) do n=n.next end
        if not n.next or n.next.dir~=edge.dir then return end
        goal={x=n.x,y=n.y,dir=edge.dir,edge=Journey.edge(id,edge.id,edge.dir)}
        n.next=nil
      end
    end
    if goal then goal.overview=o end
    local function recheck(fx,fy,x,y,dir,level,g)
      if math.abs(x-fx)+math.abs(y-fy)==2 then
        if not hop then return end
        local lx,ly=hop(fx,fy,dir,level)
        return lx==x and ly==y
      end
      if touch then
        g=goals[(y-goals.top)*w+x-goals.left]
        unlocked={}
      end
      return enter(fx,fy,x,y,dir,level,g)
    end
    return node,goal,nil,recheck
  end
  return plan
end
