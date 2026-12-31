-- Local walking only. The host still owns every turn, step and encounter.
local Walk = {}
-- Explorer coordinates stay relative to the live map, including negative
-- cells on the north/west side. Journey.search indexes the enclosing rectangle.
function Walk.goals(request, water)
  local o,edge=request.overview,request.edge
  local left,top,right,bottom=0,0,o.width,o.height
  if edge then
    left,top=math.min(0,edge.x),math.min(0,edge.y)
    right,bottom=math.max(right,edge.x+edge.w),math.max(bottom,edge.y+edge.h)
  end
  local w,h=right-left,bottom-top
  local goals={left=left,top=top}
  local function add(x,y,cost,dir,warp)
    if x<left or x>=right or y<top or y>=bottom then return end
    if edge and not Walk.inside(edge,x,y) then return end
    local k=(y-top)*w+x-left
    goals[k]={x=x,y=y,cost=cost,dir=dir,warp=warp}
    goals.minimum=math.min(cost,goals.minimum or cost)
  end
  local tx,ty,near=request.x,request.y,request.nearby
  if request.goals then
    for cell,dir in pairs(request.goals) do
      add(cell%o.width,math.floor(cell/o.width),0,dir,not request.person)
    end
  elseif not near or not near.adjacent then
    add(tx,ty,0,nil,not edge)
  end
  -- Snap only as a fallback. Never replace a water target with the bank.
  if near and (near.adjacent or not water(tx,ty)) then
    for x=tx-1,tx+1 do
      for y=ty-1,ty+1 do
        local d=(near.x-x)^2+(near.y-y)^2
        if d<1.51 and (x~=tx or y~=ty) and (x~=request.sx or y~=request.sy) then
          add(x,y,d)
        end
      end
    end
  end
  return goals,w,h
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
      local reach = s.stairSide and dx*s.stairSide > 0 and 1.5 or .9
      hit=math.abs(dx)<reach and dy>=-1.5 and dy<.6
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
      or Walk.neighbor(overview,cx,cy) or overview.connectedLand and overview.connectedLand(cx,cy) then return cx, cy end
end

return Walk
