-- Local walking only. The host still owns every turn, step and encounter.
local Walk = {}
local directions = { {1,0,"right"}, {-1,0,"left"}, {0,1,"down"}, {0,-1,"up"} }

-- Breadth first, bounded even on very large imported maps. No movement or
-- collision hooks run speculatively: canEnter must be a read-only query.
function Walk.plan(sx, sy, tx, ty, width, height, canEnter, nearby, goals, edge)
  local left,top,right,bottom = 0,0,width,height
  if edge then
    left,top = math.min(0,edge.x),math.min(0,edge.y)
    right,bottom = math.max(width,edge.x+edge.w),math.max(height,edge.y+edge.h)
    width = right-left
  end
  if tx < left or ty < top or tx >= right or ty >= bottom then return end
  local root = { x = sx, y = sy }
  if goals and goals[sy*width+sx] then return root,sx,sy end
  if sx == tx and sy == ty then return end
  local queue, seen = { root }, { [sy * width + sx] = true }
  local head, best, score = 1, nil, 1.51
  while head <= #queue and head <= 2048 do
    local prev = queue[head]
    head = head + 1
    for _, d in ipairs(directions) do
      local x, y = prev.x + d[1], prev.y + d[2]
      local key = y * width + x
      local allowed, elevation
      if x >= left and y >= top and x < right and y < bottom and not seen[key] then
        allowed, elevation = canEnter(prev.x, prev.y, x, y, d[3], prev.elevation)
      end
      if allowed then
        local node = { x = x, y = y, dir = d[3], prev = prev, elevation = elevation }
        if goals and goals[key] or not goals and x == tx and y == ty then
          best = node
          break
        end
        if nearby and math.abs(x-tx)<=1 and math.abs(y-ty)<=1
            and (not edge or Walk.inside(edge,x,y)) then
          local ds = (nearby.x-x)^2 + (nearby.y-y)^2
          if ds < score then best, score = node, ds end
        end
        seen[key] = true
        queue[#queue + 1] = node
      end
    end
    if best and (goals or best.x==tx and best.y==ty or nearby and nearby.adjacent and score==1) then break end
  end
  if not best then return end
  local node = best
  while node.prev do
    local parent = node.prev
    node.prev, parent.next = nil, node
    node = parent
  end
  return node,best.x,best.y
end

-- Only fixed public destinations, never elevators, return warps or
-- guessed coordinates. Imported editions spell these names differently.
function Walk.sites(def, name, building)
  local sites = {}
  for _,w in ipairs(def.warps or {}) do
    local id = type(w.destMap)=="string" and w.destMap or ""
    local key = id:upper():gsub("[^A-Z0-9]","")
    local store = key:find("DEPTSTORE1F") or key:find("DEPARTMENTSTORE1F")
    local kind = (key:match("POKECENTER1F$") or key:match("POKEMONCENTER1F$")
        or key:match("POKECENTER$")) and "center"
      or (key:match("MART$") or store) and "shop"
      or building and building(id,w) and "door"
    if kind and type(w.x)=="number" and type(w.y)=="number" and w.destWarp~=255 and w.destWarp~=-1 then
      sites[#sites+1]={ x=w.x,y=w.y,kind=kind,label=kind~="door" and name(id) or nil,wide=not not store }
    end
  end
  return sites
end

function Walk.destination(model,x,y)
  local l,o=model.walkLayout,model.overview
  local cx,cy=Walk.cell(l,x,y,o)
  if not cx or o.cave or model.precise then return cx,cy end
  local fx,fy=(x-l.left)/l.tileSize-.5,(y-l.top)/l.tileSize-.5
  local edge = Walk.neighbor(o,cx,cy)
  if edge then return cx,cy,nil,model.snap and {x=fx,y=fy} or nil end
  local nearest,dist
  for _,s in ipairs(model.sites or {}) do
    local dx,dy=fx-s.x,fy-s.y
    local d=dx*dx+dy*dy
    local hit
    if s.kind=="escalator" then
      hit=math.abs(dx)<.9 and dy>=-1.5 and dy<.6
    else
      hit=dx>=-1.5 and dx<(s.wide and 4.5 or s.kind=="door" and 1.5 or 2.5)
        and dy>=(s.wide and -5.5 or s.kind=="door" and -2.5 or -3.5) and dy<.5
    end
    if hit and (not dist or d<dist) then nearest,dist=s,d end
  end
  if nearest then return nearest.x,nearest.y,nearest end
  return cx,cy,nil,model.snap and {x=fx,y=fy} or nil
end

function Walk.inside(n,x,y)
  return x>=n.x and y>=n.y and x<n.x+n.w and y<n.y+n.h
end

function Walk.neighbor(o,x,y)
  if o.cave or not o.neighbors then return end
  for _, n in ipairs(o.neighbors) do
    if n.painted and Walk.inside(n,x,y) then return n end
  end
end

function Walk.cell(layout, x, y, overview)
  if not layout or overview.disabled
      or x < layout.innerX or y < layout.innerY
      or x >= layout.innerX + layout.innerW or y >= layout.innerY + layout.innerH then return end
  local cx = math.floor((x - layout.left) / layout.tileSize)
  local cy = math.floor((y - layout.top) / layout.tileSize)
  if cx >= 0 and cy >= 0 and cx < overview.width and cy < overview.height
      or Walk.neighbor(overview,cx,cy) then return cx, cy end
end

return Walk
