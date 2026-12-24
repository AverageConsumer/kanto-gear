-- The atlas contains only IDs, connection metadata and warp coordinates.
-- In particular, touching a distant Gen 3 midLayout would decode it for good.
local Journey = {}
local dirs = {{1,0,"right"},{-1,0,"left"},{0,1,"down"},{0,-1,"up"}}
local compass = {east="right",west="left",north="up",south="down"}
local function validWarp(w,maps)
  return w.x and w.y and maps[w.destMap] and w.destWarp~=-1 and w.destWarp~=255
end

function Journey.edge(id,dest,dir,w)
  return {to=dest,from=id,dir=dir,warp=w,key=id.."/"..dest.."/"..(dir or w.x..","..w.y)}
end

-- All host map tables use one-based destination indices, including GBA.
-- LAST_MAP means the outdoor side we actually entered from.
function Journey.landing(maps,row,origin)
  local id=row.destMap=="LAST_MAP" and origin or row.destMap
  local def=maps[id]
  return def and def.warps and def.warps[row.destWarp],id
end

local function outside(def)
  -- The GBA compatibility layer can label even interiors as TOWN.
  if def.mapType then return def.mapType==1 or def.mapType==2 or def.mapType==3 end
  return def.environment=="TOWN" or def.environment=="ROUTE" or def.tileset=="OVERWORLD"
end

function Journey.gate(maps,from,row)
  local source,gate=maps[from],maps[row.destMap]
  if not gate or not gate.warps then return end
  if gate.mapType then
    if gate.mapType~=8 or not source or not outside(source) then return end
  elseif gate.environment~="GATE" and gate.tileset~="GATE" and gate.tileset~="FOREST_GATE" then return end
  if gate.warps[row.destWarp] then return gate end
end

-- Both ends must lead back to the same building. Two halves of a
-- double door are one entrance, never a shortcut through a house.
function Journey.gateExit(maps,from,row,exit,exitMap)
  local arrival,dest=Journey.landing(maps,exit,from)
  if arrival and maps[dest].mapType and not outside(maps[dest]) then return end
  if arrival and arrival.destMap==(exitMap or row.destMap) and (dest~=from or
      math.abs(arrival.x-row.x)+math.abs(arrival.y-row.y)>1) then
    return arrival,dest
  end
end

function Journey.index(maps, section)
  local atlas = {maps=maps, exits={}, incoming={}, sections={}, gyms={}}
  -- Gen 1 remembers the last outdoor map. Resolve a return only if
  -- exactly one outdoor warp at that index points back to this interior.
  local returns={}
  for id,def in pairs(maps) do
    if not def.mapType and def.tileset=="OVERWORLD" then
      for i,w in ipairs(def.warps or {}) do
        if w.destMap then
          local key=w.destMap.."/"..i
          if returns[key] then returns[key]=false
          elseif returns[key]==nil then returns[key]=id end
        end
      end
    end
  end
  atlas.outdoor={}
  for id,def in pairs(maps) do
    local links = {}
    local function add(dest,dir,w)
      if not dest or not maps[dest] or dest==id then return end
      local e = Journey.edge(id,dest,dir,w)
      links[#links+1] = e
      local r = atlas.incoming[dest] or {}
      atlas.incoming[dest],r[#r+1] = r,e
    end
    for key,c in pairs(def.connections or {}) do
      local dir = type(c)=="table" and (c.dir or c.direction) or key
      dir = compass[dir] or compass[key]
      if dir then add(type(c)=="table" and (c.mapId or c.map) or c,dir) end
    end
    local outdoor = outside(def) or not def.mapType and #links>0
    atlas.outdoor[id]=outdoor
    for _,w in ipairs(def.warps or {}) do
      if w.destMap=="LAST_MAP" and w.destWarp and w.x and w.y then
        add(returns[id.."/"..w.destWarp],nil,w)
      elseif validWarp(w,maps) then
        local name = tostring(w.destMap):gsub("_","")
        if name:match("GYM$") or name:match("GYM1F$") then atlas.gyms[id]=atlas.gyms[id] or w end
        add(w.destMap,nil,w)
      end
    end
    atlas.exits[id]=links
    local key=section(id,def)
    if key~=nil and #links>0 then
      local prev=atlas.sections[key]
      local score=(outdoor and 1000 or 0)+(atlas.gyms[id] and 100 or 0)+#links
      if not prev or score>prev.score or score==prev.score and id<prev.id then
        atlas.sections[key]={id=id,score=score}
      end
    end
  end
  return atlas
end

-- Reverse distances let the current field choose among reachable exits.
-- A blocked crossing only excludes that crossing, never the whole region.
function Journey.distances(atlas,goal,skip,start)
  local q,dist = {goal},{[goal]=0}
  local i=1
  while q[i] do
    local id=q[i]
    for _,e in ipairs(atlas.incoming[id] or {}) do
      if id~=start and not skip[e.key] and not dist[e.from] then
        dist[e.from]=dist[id]+1
        q[#q+1]=e.from
      end
    end
    i=i+1
  end
  return dist
end

-- Shared search for a field or its visible connection. Store one number per queue entry, and
-- materialize a linked path only for the chosen exit. The caller budgets
-- work across input ticks and discards a stale search on any interruption.
function Journey.search(w,h,sx,sy,level,goals,enter,yieldWork,hop,cycling)
  -- A bridge and the path underneath can share coordinates. Remember
  -- the approach elevation so neither side cuts the other off.
  local area=w*h
  local left,top=goals.left or 0,goals.top or 0
  local right,bottom=left+w,top+h
  local root=(sy-top)*w+sx-left+(level or 0)*area
  local q,prev,direction,actions={root},{[root]=false},{},{}
  -- BFS settles a whole distance layer before visiting its children.
  -- On bike routes only, prefer a straighter approach at equal distance.
  -- Keep the queue and the shortest distance unchanged.
  local depth=cycling and {[root]=0}
  local bends=cycling and {[root]=0}
  local head,best,exit=1
  while q[head] do
    local key=q[head]
    local cell=key%area
    local x,y=left+cell%w,top+math.floor(cell/w)
    local height=level and math.floor(key/area)
    local g=goals[cell]
    -- On a split road a tied detour can immediately send us back from
    -- the neighboring map. Prefer the passage to the far side instead.
    if g and (not exit or g.cost<exit.cost or g.cost==exit.cost and g.via and not exit.via) then
      best,exit=key,g
      if g.cost==goals.minimum then break end
    end
    -- The arrival mat is inert until the player steps off it.
    if key==root or not (g and g.edge and g.edge.warp and not g.door) then
      for i,d in ipairs(dirs) do
        local nx,ny=x+d[1],y+d[2]
        local k=(ny-top)*w+nx-left
        if nx>=left and ny>=top and nx<right and ny<bottom and (level or cycling or prev[k]==nil) then
          local ok,z,action=enter(x,y,nx,ny,d[3],height,goals[k])
          -- One direction press can land two cells away. Never enqueue
          -- the lip itself or infer a reverse edge from the landing.
          if not ok and hop then
            local lx,ly,lz=hop(x,y,d[3],height)
            if lx and lx>=left and ly>=top and lx<right and ly<bottom then
              ok,k,z,action=true,(ly-top)*w+lx-left,lz,nil
            end
          end
          if ok then
            local dest=k+(z or 0)*area
            local fresh=prev[dest]==nil
            local turn=cycling and direction[key] and direction[key]~=i
            local cost=cycling and bends[key]+(turn and 1 or 0)
            if fresh or cycling and depth[dest]==depth[key]+1 and cost<bends[dest] then
              prev[dest],direction[dest],actions[dest]=key,i,action
              if cycling then depth[dest],bends[dest]=depth[key]+1,cost end
              if fresh then q[#q+1]=dest end
            end
          end
        end
      end
    end
    if head%16==0 then yieldWork() end
    head=head+1
  end
  if not exit then return end
  local node
  while best~=root do
    local d=dirs[direction[best]]
    node={x=left+best%w,y=top+math.floor((best%area)/w),dir=d[3],action=actions[best],next=node}
    best=prev[best]
  end
  return {x=sx,y=sy,next=node},exit
end

-- A single route can be split by a gate or forest. Find a passage
-- returning to a *different* doorway. Start with metadata only.
function Journey.passage(atlas,first,skip,reachable)
  local origin=first.from
  if not atlas.outdoor[origin] or atlas.outdoor[first.to] then return end
  -- The cheap atlas pass only needs map IDs. A terrain-aware pass can
  -- revisit a floor via another ladder, never the same landing twice.
  local function key(e)
    if reachable then return e.to.."/"..tostring(e.warp.destWarp) end
    return e.to
  end
  local q,seen={{edge=first}},{[key(first)]=true}
  local i=1
  while q[i] do
    local item=q[i]
    local exits=reachable and reachable(item.edge)
    for _,e in ipairs(atlas.exits[item.edge.to] or {}) do
      if e.warp and not skip[e.key] and (not reachable or exits[e.warp]) then
        if e.to==origin then
          -- A multi-floor passage can return through another interior.
          if Journey.gateExit(atlas.maps,origin,first.warp,e.warp,e.from) then
            local tail={edge=e}
            while item.parent do
              tail={edge=item.edge,next=tail}
              item=item.parent
            end
            return tail
          end
        elseif not seen[key(e)] and not atlas.outdoor[e.to] then
          seen[key(e)]=true
          q[#q+1]={edge=e,parent=item}
        end
      end
    end
    i=i+1
  end
end

function Journey.goals(atlas,id,target,w,h,skip,visits,landing,warp,via)
  local goals={}
  local function add(x,y,cost,e,dir,door,tail)
    if x<0 or y<0 or x>=w or y>=h then return end
    local k=y*w+x
    if goals[k] and goals[k].cost<=cost then return end
    goals[k]={x=x,y=y,cost=cost,edge=e,dir=dir,door=door,via=tail}
    goals.minimum=math.min(cost,goals.minimum or cost)
  end
  if target.id==id then
    if target.gym then add(target.gym.x,target.gym.y+1,0) end
    return goals
  end
  local dist=Journey.distances(atlas,target.id,skip,id)
  for _,e in ipairs(atlas.exits[id] or {}) do
    local count=visits[e.key] or 0
    -- Two adjacent cells of one doorway often have different warp IDs,
    -- and sometimes only one of them is walkable from this side.
    local paired=via and e.warp and via.edge.to==e.to
      and math.abs(e.warp.x-via.edge.warp.x)+math.abs(e.warp.y-via.edge.warp.y)==1
    if not skip[e.key] and count<2 and (not via or via.edge==e or paired) then
      local cost=dist[e.to] and dist[e.to]+count*1000
      if e.warp then
        local tail
        if via then cost,tail=0,via.next
        elseif dist[id] and count==0 and (not cost or cost>dist[id]+2) then
          tail=Journey.passage(atlas,e,skip)
          if tail then cost=dist[id]+2 end
        elseif cost and e.to~=target.id and Journey.gate(atlas.maps,id,e.warp) then
          -- Bind the far door for a gate between different outdoor maps
          -- just as we do for a split road. Do not bind a destination inside.
          for _,out in ipairs(atlas.exits[e.to]) do
            if out.warp and not skip[out.key] and dist[out.to] and dist[out.to]+1==dist[e.to]
                and Journey.gateExit(atlas.maps,id,e.warp,out.warp) then
              tail={edge=out}
              break
            end
          end
        end
        if cost then
          local x,y,dir,door=warp(e.warp)
          if x then add(x,y,cost,e,dir,door,tail) end
        end
      elseif cost then
        local vert=e.dir=="up" or e.dir=="down"
        for i=0,(vert and w or h)-1 do
          local x=vert and i or e.dir=="left" and 0 or w-1
          local y=not vert and i or e.dir=="up" and 0 or h-1
          if landing(e,x,y) then add(x,y,cost,e,e.dir) end
        end
      end
    end
  end
  return goals
end

return Journey
