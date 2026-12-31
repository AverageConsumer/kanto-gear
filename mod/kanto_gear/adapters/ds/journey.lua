-- Search with the same collision, elevation and warp checks as Game4.
-- Keep future legs in world coordinates until the gate script finishes.
local directions = {"up","left","right","down"}
local function key(s)
  return table.concat({s.map,s.x,s.z,math.floor((s.y or 0)/16),s.travel or "",s.liftUp and 1 or 0},":")
end

local function localize(node,origin)
  local at=node
  while at do
    at.x,at.y=at.x-origin.x,at.y-origin.y
    at=at.next
  end
  return node
end

local function leg(last,origin,continuous)
  local node
  while last do
    local step={x=last.x,y=last.z,dir=last.input,action=last.action,map=last.map,next=node}
    if not continuous and last.parent and last.parent.map~=last.map and node then
      step.onward={entry=key(last),x=last.x,y=last.z,map=last.map,next=node}
      step.next=nil
    end
    node,last=step,last.parent
  end
  return localize(node,origin)
end

-- Predict the first stable tile beyond the obstacle. Actual movement is
-- always performed by Game4, then the route is rebuilt from the live player.
local delta={up={0,-1},down={0,1},left={-1,0},right={1,0}}
local function crossing(world,from,dir,moves)
  local water=from.travel=="surf"
  if (water and not (moves.pool or moves.fall)) or (not water and not moves.climb) then return end
  local dx,dz=delta[dir][1],delta[dir][2]
  local map,x,z,y=from.map,from.x+dx,from.z+dz,from.y
  local attr=(world:tile(map,x,z) or 0)%256
  local action
  if water and moves.fall and attr==19 and dx==0 then
    action="waterfall"
    y=dir=="up" and 0x10000 or 0
  elseif water and moves.pool and attr==17 then action="whirlpool"
  elseif not water and moves.climb and attr==(dx==0 and 75 or 76) then action="rock_climb"
  else return end
  for i=1,32 do
    if attr~=19 then y=world:height(map,x,z,y) end
    x,z=x+dx,z+dz
    local cell=world:cell(map,x,z)
    if not cell or cell.map~=map then return end
    if (world:tile(map,x,z) or 0)%256~=attr then
      y=world:height(map,x,z,y)
      if world:canStand(map,x,z,from.liftUp,{travel=from.travel,y=y}) then
        return {map=map,x=x,z=z,y=y,action=action}
      end
      return
    end
    if attr==19 then return end
  end
end

-- A closed interior with a single exit back through the entry door
-- cannot shorten a walking route. Never prune the destination, another
-- exit, a dynamic return or a matrix with walkable map connections.
local function deadEnd(world,from,step,target)
  if not step.warp or step.map==from.map or step.map==target or not world.matrices then return false end
  local maps=require("src.core.game4.Maps")
  local header=maps[step.map]
  local matrix=header and world.matrices[header.matrix]
  if not matrix or matrix.ids then return false end
  local exits=world:warps(step.map)
  local back=exits[1]
  if #exits~=1 or back.map~=from.map or back.anchor==256 then return false end
  local entry=world:warps(from.map)[back.anchor+1]
  return entry and entry.x==step.fromX and entry.z==step.fromZ
end

-- Interior coordinates repeat on every floor. Trace paired doors backwards
-- to give the outdoor search a direction, without treating any door as open.
-- Only the real step checks can admit an edge. Ignore one-way and lift warps.
local function buildingAccess(world,maps,target)
  if not maps or not maps[target] or maps[target].kind~=4 or not world.warps then return end
  local queue,seen,doors={target},{[target]=true},{}
  local outside
  for i=1,16 do
    local id=queue[i]
    if not id then break end
    for index,w in ipairs(world:warps(id)) do
      local map=maps[w.map]
      if map and not seen[w.map] and w.anchor and w.anchor>=0 and w.anchor<256 then
        local entry=world:warps(w.map)[w.anchor+1]
        if entry and entry.map==id and entry.anchor==index-1 then
          if map.matrix==0 then
            if outside and outside~=w.map then return end
            outside=w.map
            doors[#doors+1]=entry
          elseif map.kind==4 then
            seen[w.map]=true
            queue[#queue+1]=w.map
          end
        end
      end
    end
  end
  if #queue>16 or not outside then return end
  return outside,seen,doors
end

local function buildingEstimate(world,maps,target)
  local outside,seen,doors=buildingAccess(world,maps,target)
  if not outside then return end
  return function(s)
    if seen[s.map] then return 0 end
    if not maps[s.map] or maps[s.map].matrix~=0 then return s.parent and s.parent.distance or 0 end
    local best=math.huge
    for _,door in ipairs(doors) do
      best=math.min(best,math.abs(door.x-s.x)+math.abs(door.z-s.z))
    end
    -- A ledge jump can cover two tiles in a single input.
    return math.floor(best/2)
  end
end

-- Bias longer searches toward the destination's outdoor cells. These
-- coordinates affect ordering only. Gates and caves can take shortcuts,
-- so never use distance to reject a step or promise a shortest path.
local function estimate(world,target)
  local m=world.matrices and world.matrices[0]
  if not m or not m.ids then return end
  local maps=require("src.core.game4.Maps")
  if not maps[target] then return end
  if maps[target].matrix~=0 then return buildingEstimate(world,maps,target) end
  local left,right,top,bottom=m.width*32,-1,m.height*32,-1
  for i=0,m.width*m.height-1 do
    if m.reader.u16(m.ids+2*i)==target then
      local x,z=i%m.width*32,math.floor(i/m.width)*32
      left,right=math.min(left,x),math.max(right,x+31)
      top,bottom=math.min(top,z),math.max(bottom,z+31)
    end
  end
  if right<0 then return end
  return function(s)
    if maps[s.map] and maps[s.map].matrix==0 then
      return math.max(0,left-s.x,s.x-right)+math.max(0,top-s.z,s.z-bottom)
    end
    return s.parent and s.parent.distance or 0
  end
end

-- FIFO within each score, including ordinary breadth-first searches
-- where the target has no outdoor location.
local function frontier(distance)
  local buckets,first,last={},math.huge,0
  local function push(s)
    s.depth=s.parent and s.parent.depth+1 or 0
    s.distance=distance and distance(s) or 0
    local score=s.depth+s.distance
    local bucket=buckets[score] or {head=1}
    bucket[#bucket+1]=s
    buckets[score]=bucket
    first,last=math.min(first,score),math.max(last,score)
  end
  local function pop()
    while first<=last do
      local bucket=buckets[first]
      if bucket and bucket.head<=#bucket then
        local item=bucket[bucket.head]
        bucket.head=bucket.head+1
        return item
      end
      buckets[first]=nil
      first=first+1
    end
  end
  return push,pop
end

local obstacles={
  [86]={action="cut",move=15,reason="NEED CUT"},
  [85]={action="rock_smash",move=249,reason="NEED ROCK SMASH"}
}

local function reached(point,x,z)
  if not point or point.interact then return true end
  if point.besideItem then return math.abs(point.worldX-x)+math.abs(point.worldZ-z)==1 end
  return x==point.worldX and z==point.worldZ
end

local function plan(game,target,origin,blocked,landing,point,moves,takeoff,probe)
  local p,world = landing or game.player,game.world
  local start = {map=p.map,x=p.x,z=p.z,y=p.y,travel=p.travel,liftUp=p.liftUp}
  local seen = {[key(start)]=true}
  local push,pop=frontier(not takeoff and estimate(world,target))
  push(start)
  for at=probe and probe.used+1 or 1,24000 do
    local from = pop()
    if not from then return end
    if probe then
      -- A sealed local destination can exhaust the whole outdoor map.
      -- Leave a few batches for testing nearby field obstacles.
      if probe.reserve and at>24000-probe.reserve then return end
      probe.used=at
    end
    if at%48==0 then coroutine.yield() end
    local source = key(from)
    for _,dir in ipairs(directions) do
      if not blocked[source..dir] then
        local s,why,obj = world:step(from.map,from.x,from.z,dir,p.starter,from.liftUp,from)
        -- A descent can also be returned as an animated step. Only
        -- admit that special edge through the same badge and tile checks.
        if moves and not why and (not s or (s.play and dir=="down" and moves.fall)) then
          s=crossing(world,from,dir,moves) or s
        end
        if not s and moves and from.travel~="surf" then
          if probe and why=="object" and obj and not obj.from and obstacles[obj.sprite]
              and not moves[obj.sprite] then
            probe[obj.sprite]=true
            if not probe.trial and point and not point.interact and from.map==target
                and math.abs(obj.x-point.worldX)+math.abs(obj.z-point.worldZ)<=12 then
              probe.reserve=192
              probe.near=obj.sprite
            end
          end
          if why=="object" and obj and moves[obj.sprite] and not obj.from
              and world:canStand(from.map,obj.x,obj.z,from.liftUp,from,true) then
            -- A provisional edge only. Replan against actual collision after the script.
            s={map=from.map,x=obj.x,z=obj.z,y=from.y,action=moves[obj.sprite]}
          elseif moves.surf and not why then
            s=world:canSurf(from.map,from.x,from.z,dir,from.y)
            if s then s.action="surf" end
          end
        end
        -- Local edge taps are continuous outdoor walks. Never substitute
        -- a door, another region or a long detour for a blocked border.
        if s and probe and probe.room and s.map~=probe.room and s.map~=target then s=nil end
        if s and point and point.besideItem and (s.warp or s.map~=target) then s=nil end
        if s and point and point.seam and (s.warp or s.map~=target and s.map~=start.map
            or math.abs(s.x-start.x)>math.abs(point.worldX-start.x)+12
            or math.abs(s.z-start.z)>math.abs(point.worldZ-start.z)+12) then s=nil end
        if s and not s.play and not s.panel and not s.lift then
          local tile = (world:tile(s.map,s.x,s.z) or 0)%256
          s.travel = s.action=="surf" and "surf" or not s.land and from.travel or nil
          local id = key(s)
          if not seen[id] and not deadEnd(world,from,s,target) and tile~=32 and (tile<64 or tile>67) then
            seen[id],s.parent,s.input = true,from,dir
            if takeoff and takeoff[s.map] and takeoff[s.map].fly then return leg(s,origin) end
            if s.map==target and reached(point,s.x,s.z) then
              return leg(s,origin,point and point.seam and point.preview)
            end
            push(s)
          end
        end
      end
    end
  end
end

-- Only diagnose a failed walk. Try one missing skill at a time, sharing
-- the original search budget. Never hand a hypothetical leg to the walker.
local function journeyPlan(ds,game,target,origin,blocked,point,moves,takeoff)
  local probe=not takeoff and {used=0} or nil
  local path=plan(game,target,origin,blocked,nil,point,moves,takeoff,probe)
  if path or not probe then return path end
  local function surfHint(room)
    if moves.surf or not game.world.canSurf or probe.used>=24000 then return end
    local reason=ds:surfRequirement()
    if reason~="NEED SURF" and reason~="NEED BADGE" then return end
    local trial=setmetatable({surf=true},{__index=moves})
    local trialProbe={used=probe.used,trial=true,room=room}
    local possible=plan(game,target,origin,blocked,nil,point,trial,nil,trialProbe)
    probe.used=trialProbe.used
    if possible then return reason end
  end
  -- Test a direct cave exit before distant outdoor trees can consume
  -- the remaining search budget. Ignore detours through other rooms.
  local here=ds.maps and ds.maps[origin.map]
  if not point and not moves.surf and here and here.kind==3 and game.world.warps then
    for _,door in ipairs(game.world:warps(origin.map)) do
      if door.map==target then
        local reason=surfHint(origin.map)
        if reason then return nil,reason end
        break
      end
    end
  end
  for _,sprite in ipairs(probe.near==85 and {85,86} or {86,85}) do
    if probe[sprite] and probe.used<24000 then
      local obstacle=obstacles[sprite]
      local trial=setmetatable({[sprite]=obstacle.action},{__index=moves})
      local trialProbe={used=probe.used,trial=true}
      local possible=plan(game,target,origin,blocked,nil,point,trial,nil,trialProbe)
      probe.used=trialProbe.used
      if possible then
        for _,mon in ipairs(game.player.party or {}) do
          for _,id in ipairs(not mon.egg and mon.moves or {}) do
            if id==obstacle.move then return nil,"NEED BADGE" end
          end
        end
        return nil,obstacle.reason
      end
    end
  end
  if point and point.besideItem then return nil,surfHint() end
end

-- A refusal indoors says nothing about the next map. Only search for
-- a launch point with an eligible party and an unlocked destination.
-- Game4 still decides whether to fly after the player reaches open air.
local function canFlyOutside(ds,p)
  local here=ds.maps and ds.maps[p.map]
  if not here or here.fly or not (p.badgeSet or {})["4"] then return false end
  local flags=p.flags or {}
  if flags["2401"] or flags["2409"] or flags["2417"] or flags["2407"] or ds:contestActive() then return false end
  for _,mon in ipairs(p.party or {}) do
    for _,move in ipairs(not mon.egg and mon.moves or {}) do
      if move==19 then return true end
    end
  end
  return false
end

-- For routes, check the onward path from a closer, unlocked landing
-- before asking the host to fly. Never change the live player's position.
local function connection(game,ds,target,indoors,point)
  local atlas=ds.mod.world:townMap()
  if not atlas then return end
  -- Rooms don't have their own Fly marker. Use the building's exterior
  -- for the atlas lookup only, retaining the actual floor for the walk.
  local outside,rooms=buildingAccess(game.world,ds.maps,target)
  if outside and (rooms[game.player.map] or game.player.map==outside) then return end
  local goal,id=nil,ds.ids.map(outside or target)
  for _,point in ipairs(atlas.places) do
    if point.mapId==id then goal=point;break end
  end
  if not goal then return end
  if indoors and goal.fly and not outside then return goal.mapId end
  local function distance(x,y) return (x-goal.x)^2+(y-goal.y)^2 end
  local best,cost=nil,distance(atlas.x,atlas.y)
  for _,point in ipairs(atlas.places) do
    local d=distance(point.x,point.y)
    if point.fly and not point.current and point.region==goal.region and d<cost then
      best,cost=point.mapId,d
    end
  end
  if not best then return end
  local spawns=require("src.core.game4.field.Spawns")
  local town=spawns.town(ds.ids.mapNumber(best))
  if not town then return end
  local spot=spawns[town].land
  local from={map=spot.map,x=spot.x,z=spot.z,starter=game.player.starter}
  if plan(game,target,{map=spot.map,x=spot.x,y=spot.z},{},from,outside and point or nil,ds:routeMoves()) then return best end
end

-- Station stairs lead to an empty platform. The ticket event, ride and
-- arrival scripts do the actual transfer. Expect only those map changes.
local east={city=76,station=197,platform=519,arrival=401,exit=400,outside=59}
local west={city=59,station=400,platform=520,arrival=198,exit=197,outside=76}
local trains={east=east,west=west}

return function(display,mod,session,reset)
  local function step(t,game)
    local p,ds = game.player,display.ds
    if not ds or not p or game.title or game.route then return display.endJourney() end
    if display.walkField.steering(game) then return display.endJourney() end
    if session.touchDown or t.menu or display.noticeShadeActive() then return end
    if ds:advanceTravelText(t,game) then return end
    if display.nativeHandoff or mod.world:isBusy() or game.motion then return end
    local point=t.approach or t.target and t.target.point
    if p.map==t.destination and reached(point,p.x,p.z) then
      if ds.travel then ds.travel.stop(game) end
      if t.target and t.target.interaction then
        if not ds.origin or ds.origin.mapId~=t.target.id or session.mapId~=t.target.id then
          t.syncWait=(t.syncWait or 0)+1
          if t.syncWait>120 then return display.endJourney("PATH BLOCKED") end
          return
        end
        local target=display.travelTargets.interaction(t.target.interaction)
        local path,reason,approach
        local original=t.target.point
        if target and target.kind=="item" and original and original.interact then
          target.x,target.y=original.worldX-ds.origin.x,original.worldZ-ds.origin.y
        end
        if target then path,reason,approach=ds:arrivalInteraction(target) end
        -- Native item routes cannot clear field obstacles. Walk to a
        -- neighbour once, then resolve the live pickup again before use.
        if approach and not t.approach and not reached(approach,p.x,p.z) then
          t.approach=approach
          return reset(t)
        end
        if not path then return display.endJourney(reason or "PATH BLOCKED") end
        display.endJourney()
        local options={encounters=t.encounters,stopUncaught=t.stopUncaught,textSpeed=t.textSpeed}
        display.followInteraction(path,function()
          local live=display.travelTargets.interaction(target)
          if live then return ds:arrivalInteraction(live) end
        end,options)
        return
      end
      return display.endJourney("ARRIVED")
    end
    if not ds.origin or ds.origin.mapId~=ds.ids.map(p.map) then return end
    if display.caveMask() then
      if t.flashMap==p.map or not mod.world.useFieldAction or not mod.world:useFieldAction("flash") then
        return display.endJourney("NEED FLASH")
      end
      t.flashMap=p.map
      return reset(t)
    end
    t.flashMap=nil
    local destination=t.destination
    if not t.railChecked then
      t.railChecked=true
      if t.allowRail and ds.railDirection then t.rail=trains[ds:railDirection(destination)] end
    end
    local rail=t.rail
    if rail then
      if p.map==rail.exit then
        t.rail,t.flightChecked,t.connection=nil,nil,nil
        if destination~=rail.exit then t.exitCity=rail.outside end
        return reset(t)
      end
      if p.map==rail.platform or p.map==rail.arrival then
        -- A platform without a running event must never be treated as
        -- an ordinary walking connection to the other region.
        return display.endJourney("PATH BLOCKED")
      end
      if p.map==rail.station then
        destination=rail.platform
      elseif p.map==rail.city then
        destination=rail.station
      else
        destination=rail.city
      end
      point=nil
    end
    -- First find the station door. A distant destination can be
    -- unreachable on foot but a valid flight once we are outside.
    if t.exitCity then
      if p.map==t.exitCity then
        t.exitCity=nil
      else
        destination,point=t.exitCity,nil
      end
    end
    -- Use only destinations the host has unlocked. A refused flight
    -- continues overland, as does a route with no landing point.
    if (not rail or destination==rail.city) and not t.exitCity and p.map~=destination
        and not t.flightChecked and t.noFlyHere~=p.map and (t.mode=="fly" or t.mode=="both") then
      local ready=mod.world.canFly and mod.world:canFly()
      local stop=ds.ids.map(destination)
      if ready and not t.connection and mod.world:flyTo(stop) then
        t.expected,t.flew,t.flightChecked={to=stop},true,true
        return reset(t)
      end
      if ready or canFlyOutside(ds,p) then
        t.connection=t.connection or coroutine.create(function() return connection(game,ds,destination,not ready,point) end)
        local ok,id=coroutine.resume(t.connection)
        if coroutine.status(t.connection)~="dead" then return end
        t.connection=nil
        if ok and id then
          if not ready then
            t.noFlyHere=p.map
          elseif mod.world:flyTo(id) then
            t.expected,t.flew,t.flightChecked={to=id},true,true
            return reset(t)
          end
        end
      end
      t.flightChecked=t.noFlyHere~=p.map
    end
    local bike=t.mode=="bike" or t.mode=="both"
    if t.bikeAttempt~=p.map and bike~=(p.travel=="bike") and mod.world.useFieldAction and not ds:contestActive() then
      t.bikeAttempt=p.map
      if mod.world:useFieldAction("bicycle") then return reset(t) end
    end
    if t.onward then
      -- A gate may move the player or dismount the bike. Only reuse
      -- the planned leg when the host confirms the predicted state.
      if key(p)==t.onward.entry then
        t.node,session.dirty=localize(t.onward,ds.origin),true
      end
      t.onward=nil
    end
    if not t.node then
      if not t.job then
        local origin = {map=p.map,x=ds.origin.x,y=ds.origin.y}
        local moves=ds:routeMoves()
        local takeoff=t.noFlyHere==p.map and not t.flightChecked and ds.maps
        t.job = coroutine.create(function() return journeyPlan(ds,game,destination,origin,t.blocked,point,moves,takeoff) end)
      end
      local ok,node,reason = coroutine.resume(t.job)
      if not ok then mod.log:warn("DS travel: %s",tostring(node)); return display.endJourney("PATH BLOCKED") end
      if coroutine.status(t.job)~="dead" then return end
      if not node then return display.endJourney(reason or "PATH BLOCKED") end
      t.job,t.node,session.dirty = nil,node,true
    end
    local x,y = p.x-ds.origin.x,p.z-ds.origin.y
    local nextNode = t.node.next
    if nextNode and nextNode.map==p.map and nextNode.x==x and nextNode.y==y then
      t.node,t.wait,session.dirty = nextNode,0,true
      nextNode = t.node.next
    end
    if not nextNode or t.node.x~=x or t.node.y~=y or t.wait>=40 then
      if nextNode and t.wait>=40 then t.blocked[key(p)..nextNode.dir]=true end
      t.failures=t.failures+1
      if t.failures>6 then return display.endJourney("PATH BLOCKED") end
      t.expected=nil
      return reset(t)
    end
    if nextNode.action then
      if t.runToken then mod.input:release(t.runToken); t.runToken=nil end
      if p.dir~=nextNode.dir then
        t.wait=t.wait+1
        t.token=mod.input:press(game,nextNode.dir)
        return
      end
      local edge=key(p)..nextNode.dir
      if nextNode.map~=p.map then t.expected={to=ds.ids.map(nextNode.map)} end
      -- A native script can return without clearing the obstacle. Never
      -- trigger it twice at the same edge unless the player starts over.
      t.attempted=t.attempted or {}
      if t.attempted[edge] or not mod.world:useFieldAction(nextNode.action) then
        t.expected=nil
        t.blocked[edge]=true
      else
        t.attempted[edge],t.bikeAttempt=true,nil
      end
      return reset(t)
    end
    t.wait=t.wait+1
    if nextNode.map~=p.map then
      t.expected={to=ds.ids.map(nextNode.map),onward=nextNode.onward}
      if rail and p.map==rail.station and nextNode.map==rail.platform then
        t.expected.after={to=ds.ids.map(rail.arrival),after={to=ds.ids.map(rail.exit)}}
      end
    end
    if t.mode=="run" and not t.runToken then t.runToken=mod.input:press(game,"b") end
    t.token=mod.input:press(game,nextNode.dir)
  end

  -- Reuse the live travel rules without issuing inputs or starting
  -- a trip. Only directly connected outdoor maps share preview coordinates.
  local crossings={rock_climb=431,waterfall=127,whirlpool=250}
  local function preview(game,x,y,target,approach)
    local ds,p=display.ds,game.player
    local origin={map=p.map,x=ds.origin.x,y=ds.origin.y}
    local point={worldX=x+origin.x,worldZ=y+origin.y,seam=target~=nil,preview=true}
    local moves=ds:routeMoves()
    return coroutine.create(function()
      local node,reason
      if approach then
        node,reason=journeyPlan(ds,game,origin.map,origin,{},approach,moves)
      else
        node=plan(game,target or origin.map,origin,{},nil,point,moves)
      end
      if not node then return nil,nil,reason or "PATH BLOCKED" end
      local last=node
      while last.next do last=last.next end
      if approach then return node,{x=last.x,y=last.y,dir=last.dir} end
      if last.onward then return nil,nil,"PLAN TRIP" end
      local move=node.next==last and crossings[last.action]
      local id=move and ds.records.name(game,"move",move)
      local label=id and ((ds.data.moves[id] or {}).name or id:gsub("_"," "))
      return node,{x=x,y=y,dir=last.dir,actionLabel=label}
    end)
  end
  return step,preview
end
