-- Game5 canStep accepts another zone and returns the landing even for
-- seamless crossings. Keep its absolute coordinates across map changes.
local directions={"up","left","right","down"}
local function key(p)
  local r=p.rail
  return table.concat({p.mapId,p.x,p.y,p.upper and 1 or 0,p.wet and 1 or 0,r and r.line or "",r and r.distance or "",r and r.lane or ""},":")
end

-- canStep inherits the live Surf flag, including the current map.
-- Give speculative steps their own player and services so a path can
-- leave the water again or cross a seam before the player gets there.
local offsets={up={0,-1},left={-1,0},right={1,0},down={0,1}}
-- These two approaches open the return path through Chargestone 1F.
-- Leave unrelated crystals and pushes from the wrong side alone.
local function cavePush(field,p,dir)
  local x,y,index,steps
  if p.x==41 and p.y==12 and dir=="left" then x,y,index,steps=40,12,8,2
  elseif p.x==60 and p.y==41 and dir=="down" then x,y,index,steps=60,42,9,3
  else return end
  local actor=field:objectAt(p,x,y)
  if not actor or actor.kind~="stone" or actor.stone~=index or actor.still then return end
  local delta=offsets[dir]
  for i=1,steps do
    x,y=x+delta[1],y+delta[2]
    local attr=field:attribute(p,x,y)
    if (attr~=10 and attr~=48) or field:tile(p,x,y)~="floor" then return end
  end
  if field:attribute(p,x+delta[1],y+delta[2])~=50 then return end
  local moved={map=p.map}
  local saved=p.services and p.services.stones
  if saved and saved.map==p.map then for k,v in pairs(saved) do moved[k]=v end end
  moved[index]={x=x,y=y}
  return moved
end

local function navigator(ds,world,game,allowPush)
  local api=ds.unovaWorld and ds.unovaWorld.world
  local services=ds.unovaServices
  local player,field=game.player,game.field
  if not (api and api.stepFrom and services and services.user and world.useFieldAction)
      or player.services and player.services.dive then
    return function(here,dir) return world:canStep(here.x,here.y,dir,here) end
  end
  local p={}
  for k,v in pairs(player) do p[k]=v end
  p.services=setmetatable({surf=false},{__index=player.services or {}})
  local shadow=setmetatable({player=p},{__index=game})
  local canSurf=services.user(player,57)
  local maps={}
  local liveSurf=player.services and player.services.surf
  return function(here,dir)
    local map=maps[here.mapId] or api.map(game,here.mapId)
    if not map then return end
    maps[here.mapId]=map
    p.map,p.x,p.y,p.dir=map,here.x,here.y,dir
    p.upper,p.rail=here.upper or nil,nil
    p.services.surf=here.wet and map or false
    local to,push
    p.services.stones=here.stones
    if allowPush and map=="zone:195" and not here.wet then
      push=cavePush(field,p,dir)
      if push then p.services.stones=push end
    end
    if not here.wet and not liveSurf and not here.stones and not push then
      to=world:canStep(here.x,here.y,dir,here)
    else
      to=api.stepFrom(shadow,map,here.x,here.y,dir,here)
      if to then to.mapId,to.map=api.name(game,to.map),nil end
    end
    if to then
      if to.mapId==here.mapId and (push or here.stones) then
        to.stones,to.push=push or here.stones,push~=nil
      end
      local sand=ds.unovaSand
      if sand and to.mapId==here.mapId and sand.uses(p) and sand.pitAt(field,p,to.x,to.y) then
        if sand.falls(field,p,to.x,to.y,false) then return end
        to.quicksand=true
      end
      if not here.wet then return to end
      -- Field:water only reports tiles belonging to the probe's map.
      -- On a seamless crossing the far bank belongs to the new zone.
      if to.mapId~=here.mapId then
        p.map=api.map(game,to.mapId)
        p.x,p.y=to.x,to.y
        if p.map and field:water(p,to.x,to.y) then to.wet=true;return to end
        return
      end
      -- A flat sandbar is a regular step. Game5 clears Surf on landing.
      to.wet=field:water(p,to.x,to.y)
      return to
    end
    if here.upper or here.rail then return end
    local delta=offsets[dir]
    local x,y=here.x+delta[1],here.y+delta[2]
    local attr=field:attribute(p,x,y)
    if attr==65 or attr==68 then
      if field:objectAt(p,x,y) then return end
      x,y=x+delta[1],y+delta[2]
    elseif not here.wet and not field:water(p,x,y) then return end
    local wet=field:water(p,x,y)
    if wet==(here.wet==true) or field:objectAt(p,x,y) then return end
    local _,owner=field:gridCell(p,x,y)
    if field:mapName(owner)~=map then return end
    p.services.surf=wet and map or false
    p.x,p.y=x,y
    local kind=field:tile(p,x,y)
    if kind~="floor" and (wet or kind~="grass") then return end
    return {mapId=here.mapId,x=x,y=y,wet=wet,surf=true,missing=wet and not canSurf}
  end
end

local function reached(at,goal,point)
  return at.mapId==goal and (not point or at.x==point.worldX and at.y==point.worldZ)
end

local mountain={ZONE_199=true,ZONE_200=true,ZONE_201=true,ZONE_202=true}
local function search(step,start,goal,blocked,limit,takeoff,point)
  -- A terrace pickup can cross several tunnels. Avoid searching the
  -- rest of Unova if a trainer blocks a passage out of the excavation.
  local terrace=point and point.terrace
  -- Never let an unavailable shortcut hide a longer walkable path.
  -- Defer those water edges until all reachable tiles are exhausted.
  local queue,seen={start},{[key(start)]=true}
  local pending,diagnostic={},false
  -- Route 1 to Black City with Surf needs over 41,700 visits.
  -- Keep the per-frame budget and the smaller preview limits unchanged.
  for i=1,limit or 49152 do
    if not queue[i] and not diagnostic then
      diagnostic=true
      for _,edge in ipairs(pending) do queue[#queue+1]=edge end
    end
    local here=queue[i]
    if not here then return end
    -- Retain parents only through live descendants. A false slot keeps
    -- the array dense for appends and lets exhausted branches be freed.
    queue[i]=false
    if i%24==0 then coroutine.yield() end
    local source=key(here)
    for _,dir in ipairs(directions) do
      if not blocked[source..dir] then
        local to=step(here,dir)
        if to and (not terrace or mountain[to.mapId]) then
          local id=key(to)
          if not seen[id] then
            seen[id]=true
            to.dir,to.parent=dir,here
            if reached(to,goal,point) or takeoff and to.mapId~=start.mapId and takeoff(to.mapId) then
              if diagnostic then return "NEED SURF" end
              while to.parent do
                local previous=to.parent
                to.parent,previous.next=nil,to
                to=previous
              end
              return to
            end
            local list=to.missing and not diagnostic and pending or queue
            list[#list+1]=to
          end
        end
      end
    end
  end
end

-- Draw just the current leg. The next zone can use a different origin.
local function overlay(at,origin,neighbor)
  if not origin or origin.mapId~=at.mapId then return end
  local first,tail
  while at and (at.mapId==origin.mapId or at.mapId==neighbor) do
    local cell={x=at.x-origin.x,y=at.y-origin.y}
    if tail then tail.next=cell else first=cell end
    tail,at=cell,at.next
  end
  return first
end

-- Only try a connection if the landing is closer on the Town Map
-- and the field planner can reach the requested area from its spawn.
local function landing(ds,world,game,destination)
  local atlas=ds:travelAtlas()
  if not atlas then return end
  local goal,here
  for _,place in ipairs(atlas.places) do
    if place.mapId==destination then goal=place end
    if place.current then here=place end
  end
  if not goal or goal.current then return end
  if goal.fly then return destination end
  if not here then return end
  local function distance(point)
    return (point.x-goal.x)^2+(point.y-goal.y)^2
  end
  local best,cost=nil,distance(here)
  for _,place in ipairs(atlas.places) do
    if place.fly and not place.current and distance(place)<cost then
      best,cost=place,distance(place)
    end
  end
  local api=ds.unovaWorld and ds.unovaWorld.world
  local map=best and api and api.map(game,best.mapId)
  local zone=map and game.field:zone(map)
  if not zone then return end
  local start={mapId=best.mapId,x=zone.x,y=zone.y}
  if game.field.isRailMap and game.field:isRailMap(map) then
    -- Castelia and Victory Road store a rail and distance in the header.
    local rails=ds.unovaRails
    if not (rails and rails.spot) then return end
    local at=setmetatable({map=map,rail=zone.x,x=zone.startHeight,y=zone.y},{__index=game.player})
    start.x,start.y=rails.spot(game.field,at,at.x,at.y,at.rail)
    if not start.x then return end
    start.rail={line=at.rail,distance=at.x,lane=at.y}
  end
  local path=search(navigator(ds,world,game),start,destination,{},start.rail and 7200 or 2400)
  if type(path)=="table" then
    return best.mapId,path
  end
end

return function(display,mod,session)
  local world=mod.world
  local function preview(game,x,y,target)
    local origin=display.ds.origin
    return coroutine.create(function()
      local p=world:current()
      if not p or not origin or p.mapId~=origin.mapId then return end
      p.upper=game.player.upper
      p.wet=game.player.services and game.player.services.surf==game.player.map
      local point={worldX=origin.x+x,worldZ=origin.y+y,terrace=mountain[target] and p.mapId==target}
      -- Winter connects enough terraces to exhaust the normal preview
      -- before TM90. Keep the 24-visit frame budget and stay in the mine.
      local path=search(navigator(display.ds,world,game),p,target,{},point.terrace and 6500 or 2400,nil,point)
      if type(path)~="table" then return nil,nil,path or "PATH BLOCKED" end
      return overlay(path,origin,target),{x=x,y=y}
    end)
  end
  return function(t,game)
    if display.walkField.steering(game) then return display.endJourney() end
    -- Never walk back into a failed cutscene after dismissing its error.
    if game.mode=="dialogue" and type(game.scriptError)=="string" and game.page
        and game.page[1] and game.page[1]~="" and game.scriptError:find(game.page[1],1,true)==1 then
      return display.endJourney("PATH BLOCKED")
    end
    if game.route then
      if game.route==t.pickupRoute then return end
      return display.endJourney()
    end
    -- The host discards its tap route when a trainer interrupts it.
    -- Only a battle can restart this leg. A cancelled walk stays cancelled.
    if t.pickupRoute then
      local goal=t.pickupRoute.goal
      if not goal or goal.gearOwner~=game.player or goal.map~=game.player.map
          or game.player.flags[goal.pickupFlag] then return display.endJourney() end
      -- A battle can be the gift event itself. Once the story has
      -- advanced, there is no longer an active trigger to retry.
      if goal.giftVariable and ((game.player.vars or {})[goal.giftVariable] or 0)~=(goal.giftStage or 0) then
        return display.endJourney()
      end
      if not t.pickupBattle then
        if not game.script and not world:isBusy() then
          if goal.hiddenPickup and not session.touchDown and not t.menu and not game.motion then
            display.finishHiddenPickup(game,t.pickupRoute,t.target.interaction)
          end
          return display.endJourney()
        end
        return
      end
    end
    -- A guard may speak on the next tile and walk the player back to
    -- the previous one. Do not keep triggering the same story event.
    if game.mode=="dialogue" and t.path and t.path.next then
      local at=world:current()
      local nextStep=t.path.next
      if at and at.mapId==nextStep.mapId and at.x==nextStep.x and at.y==nextStep.y then
        t.guardFrom=key(t.path)
      end
    end
    if session.touchDown or t.menu or display.noticeShadeActive() or display.nativeHandoff then return end
    if game.mode=="dialogue" then
      local dest=t.path and t.path.next
      display.ds:unovaText(dest and dest.surfScript and dest.surfScript==game.script and dest or t)
      return
    end
    t.repelScript=nil
    if world:isBusy() or game.motion then return end
    local p=world:current()
    if not p then return display.endJourney() end
    local point=t.target and t.target.point
    if reached(p,t.destination,point) then
      local item=t.target and t.target.interaction
      if not item then return display.endJourney("ARRIVED") end
      -- A warp can precede the companion's map refresh by one frame.
      if session.mapId~=p.mapId or not display.ds.origin or display.ds.origin.mapId~=p.mapId then
        t.syncWait=(t.syncWait or 0)+1
        if t.syncWait>60 then return display.endJourney("PATH BLOCKED") end
        return
      end
      if item.kind=="person" or item.kind=="sign" then
        local actor=display.travelTargets.interaction(item)
        local path=actor and display.unovaTalkPlan(actor)
        if not path then return display.endJourney("TARGET UNAVAILABLE") end
        display.endJourney()
        game.route,game.tapMark=path,nil
        return
      end
      local target=display.travelTargets.pickup(item)
      if not target or target.mapId~=p.mapId then return display.endJourney("TARGET UNAVAILABLE") end
      if t.pickupRoute then
        if t.lastPickupX==p.x and t.lastPickupY==p.y then return display.endJourney("PATH BLOCKED") end
        t.lastPickupX,t.lastPickupY=p.x,p.y
        t.pickupBattle=nil
      end
      local bank=display.pickupUnova(target,t.pickupRoute and t.pickupRoute.goal)
      if bank then
        if point then return display.endJourney("PATH BLOCKED") end
        if mountain[p.mapId] then bank.terrace=true end
        t.target.point=bank
        t.job,t.path,t.node,t.expected=nil,nil,nil,nil
        return
      end
      if not game.route then return end -- pickupUnova reported the failure
      t.pickupRoute=game.route
      t.path,t.node,t.expected=nil,nil,nil
      return
    end
    p.upper=game.player.upper
    p.wet=game.player.services and game.player.services.surf~=nil and game.player.services.surf==game.player.map
    local id=key(p)
    if t.guardFrom==id then return display.endJourney("PATH BLOCKED") end
    t.guardFrom=nil
    if p.mapId~=t.destination and not t.flew and (t.mode=="fly" or t.mode=="both") and t.noFlyHere~=p.mapId then
      if not world.canFly or not world.flyTo or not world:canFly() then
        t.noFlyHere=p.mapId
      elseif not t.flightChecked then
        if not t.flightJob or t.flightStart~=id then
          t.flightStart=id
          t.flightJob=coroutine.create(function() return landing(display.ds,world,game,t.destination) end)
        end
        local ok,stop,onward=coroutine.resume(t.flightJob)
        if coroutine.status(t.flightJob)~="dead" then return end
        t.flightJob,t.flightChecked=nil,true
        if not ok then
          mod.log:warn("Unova flight: %s",tostring(stop))
        elseif stop and world:canFly() then
          t.expected={to=stop,flight=true}
          if world:flyTo(stop) then
            t.flew,t.path,t.node=true,onward,nil
            return
          end
          t.expected=nil
        end
      end
    end
    local n=t.path
    if n and n.next and key(n.next)==id then
      n=n.next
      t.path,t.wait=n,0
      t.node=t.node and t.node.next
    end
    -- An indoor leg ends at takeoff. Replan from there if Fly was refused.
    if n and (not n.next or key(n)~=id) then
      t.path,t.wait,t.node,t.expected=nil,0,nil,nil
      n=nil
    end
    if not n then
      if not t.job or t.start~=id then
        t.start=id
        local takeoff
        local api=display.ds.unovaWorld and display.ds.unovaWorld.world
        local from=api and t.noFlyHere==p.mapId and game.field:zone(game.player.map)
        if p.mapId~=t.destination and from and not from.fly and not t.flew and (t.mode=="fly" or t.mode=="both") then
          takeoff=function(id)
            local map=api.map(game,id)
            local zone=map and game.field:zone(map)
            return zone and zone.fly
          end
        end
        t.job=coroutine.create(function()
          return search(navigator(display.ds,world,game,true),p,t.destination,t.blocked,nil,takeoff,point)
        end)
      end
      local ok,result=coroutine.resume(t.job)
      if not ok then
        mod.log:warn("Unova journey: %s",tostring(result))
        return display.endJourney("PATH BLOCKED")
      end
      if coroutine.status(t.job)~="dead" then return end
      if result=="NEED SURF" then return display.endJourney(result) end
      t.job,t.path=nil,result
      n=result
      if not n then return display.endJourney("PATH BLOCKED") end
    end
    if not t.node then
      t.node=overlay(n,display.ds.origin,point and point.seam and t.destination)
      session.dirty=true
    end
    local dest=n.next
    if dest.surf then
      if t.runToken then mod.input:release(t.runToken);t.runToken=nil end
      if game.player.dir~=dest.dir and t.wait<15 then
        t.token=mod.input:press(game,dest.dir)
        t.wait=t.wait+1
        return
      end
      if game.player.dir==dest.dir and not dest.attempted then
        dest.attempted=true
        if world:useFieldAction("surf") then
          dest.surfScript,dest.textSpeed=game.script,"fast"
          return
        end
      end
      return display.endJourney("PATH BLOCKED")
    end
    if not p.wet and display.ds:unovaBike(t,t.mode) then return end
    local step=world:canStep(p.x,p.y,dest.dir,p)
    -- Let the game perform the push. After the animation the next
    -- canStep must succeed normally or this edge is blocked.
    if not step and dest.push and game.player.map=="zone:195" and not dest.attempted and t.wait<45
        and cavePush(game.field,game.player,dest.dir) then
      if game.player.dir==dest.dir then dest.attempted=true end
      t.token=mod.input:press(game,dest.dir)
      t.wait=t.wait+1
      return
    end
    if step and p.wet then
      step.wet=step.mapId~=p.mapId or game.field:water(game.player,step.x,step.y)
    end
    if not step or key(step)~=key(dest) or t.wait>=45 then
      t.failures=t.failures+1
      if t.failures>8 then return display.endJourney("PATH BLOCKED") end
      t.blocked[id..dest.dir]=true
      t.path,t.wait,t.node,t.expected=nil,0,nil,nil
      return
    end
    if display.ds:unovaRepel(t,dest.x,dest.y,dest.mapId,dest.upper) then return end
    t.expected=dest.mapId~=p.mapId and {to=dest.mapId} or nil
    if dest.quicksand then
      if t.runToken then mod.input:release(t.runToken);t.runToken=nil end
    elseif t.mode=="run" and not t.runToken then t.runToken=mod.input:press(game,"b") end
    t.token=mod.input:press(game,dest.dir)
    t.wait=t.wait+1
  end,preview
end
