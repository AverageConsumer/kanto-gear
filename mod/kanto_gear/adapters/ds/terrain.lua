-- Orthographic thumbnails. The field and a detached preview each load
-- the visible footprint and nearby overhangs. Single rooms can use one static canvas.
local source = [[
#ifdef VERTEX
uniform vec3 offset;
uniform float lean;
vec4 position(mat4 transform_projection, vec4 p) {
  vec3 v = p.xyz + offset;
  vec4 clip = transform_projection * vec4(v.x * .5 + 128., (v.z - lean * max(v.y, 0.)) * .5 + 128., 0., 1.);
  // The straight-down cliff pass only fills untouched depth.
  clip.z = lean == 0. ? 1. : -(v.y + lean * v.z) / 2048.;
  return clip;
}
#endif
#ifdef PIXEL
vec4 effect(vec4 tint, Image tex, vec2 uv, vec2 screen) {
  vec4 c = Texel(tex, uv);
  if (c.a < .5) discard;
  return vec4(c.rgb * vec3(.91,.93,.95), 1.);
}
#endif
]]

-- Only detached previews lack a player's floor. A cliff under a
-- restored pan can report zero, and the river beneath Route 48's bridge
-- is lower than the walkable deck. World:height chooses the surface
-- nearest its last argument. Prefer the top plate for dry paths.
local function previewFloor(view,origin,x,z)
  local fx,fz=x-origin.x,z-origin.y
  local row=view.rows[fz+1]
  local tile=row and fx>=0 and row:sub(fx+1,fx+1)
  local above=2048
  if tile=="." or tile=="+" then return x,z,above end
  -- Limit shore searches so distant surf destinations stay at water level.
  local radius=tile=="~" and 2 or 14
  local nearest,level=math.huge,nil
  for j=math.max(0,fz-radius),math.min(view.height-1,fz+radius) do
    local line=view.rows[j+1]
    for i=math.max(0,fx-radius),math.min(view.width-1,fx+radius) do
      local d=(i-fx)^2+(j-fz)^2
      if d<nearest and line and line:sub(i+1,i+1)=="." then
        nearest,x,z,level=d,origin.x+i,origin.y+j,above
      end
    end
  end
  return x,z,level
end

local function ground(x,z)
  return z>=0 and x==0
end

local function propVisible(x,z)
  return math.abs(x)<=416 and math.abs(z)<=416
end

-- Keep this test identical to the geometry submitted by bake. A model
-- can occur at several offsets around the same thumbnail.
local function contributes(land,x,z)
  if ground(x,z) then return true end
  for _,prop in ipairs(land.props) do
    if propVisible(x+prop.x,z+prop.z) then return true end
  end
  return false
end

-- Some outdoor plateaus end at the cell boundary with no vertical
-- face down to the next river. Reuse the native top surface behind
-- the tilted scene. The depth test preserves every existing layer.
local function fillCliffs(G,shader,parts)
  local started=false
  for _,part in ipairs(parts) do
    local name=part.material and part.material.name
    if name and name:match("^cliff") and part.alpha>=.5 and part.mesh:getTexture() then
      if not started then
        shader:send("offset",{0,0,0})
        shader:send("lean",0)
        G.setDepthMode("equal",false)
        G.setMeshCullMode("none")
        started=true
      end
      G.draw(part.mesh)
    end
  end
end

local function bake(G, shader, canvas, neighbors, indoor, incomplete, floor)
  G.reset()
  G.setCanvas({canvas, depth=true})
  -- Keep the underlying map visible through holes until the south
  -- cell supplies the projected cliff face, trees or bridge.
  if incomplete then G.clear(0,0,0,0,0,1) else G.clear(.095,.14,.18,1,0,1) end
  G.setDepthMode("lequal", true)
  G.setShader(shader)
  local mode = "none"
  local function paint(parts,x,y,z)
    shader:send("offset", {x,y,z})
    for _,part in ipairs(parts) do
      if part.alpha >= .5 and part.mesh:getTexture() then
        local faces = part.material and part.material.faces
        local nextMode = faces == 2 and "back" or faces == 1 and "front" or "none"
        if mode ~= nextMode then G.setMeshCullMode(nextMode); mode = nextMode end
        G.draw(part.mesh)
      end
    end
  end
  -- Trees are part of the ground mesh in HGSS. Project all geometry
  -- from the same floor, including overhangs from adjacent land cells.
  shader:send("lean", indoor and .50 or .84)
  for _,neighbor in ipairs(neighbors) do
    if ground(neighbor.x,neighbor.z) then
      paint(neighbor.land.parts,neighbor.x,neighbor.y,neighbor.z)
    end
    for _,prop in ipairs(neighbor.land.props) do
      local x,z = neighbor.x + prop.x, neighbor.z + prop.z
      if propVisible(x,z) then
        paint(prop.parts,x,neighbor.y + prop.y,z)
      end
    end
  end
  if floor and not incomplete then fillCliffs(G,shader,floor) end
end

-- A single-cell room has a complete footprint, so its thumbnail does not
-- need the live camera, props from adjacent cells or a second full Scene.
local function roomImage(ds, G, number)
  local Scene = require("src.core.game4.Scene")
  local cart = ds.game.cart
  local world = require("src.core.game4.World").new(cart)
  local cell = world:cell(number, 0, 0)
  if not cell or cell.map ~= number then return end
  local scene = setmetatable({cart=cart, world=world, areas={}, lands={}, frame=0}, Scene)
  local land = scene:land(cell)
  ds.terrainShader = ds.terrainShader or G.newShader(source)
  local image = G.newCanvas(256,256,{dpiscale=1})
  image:setFilter("nearest","nearest")
  G.push("all")
  local ok, err = pcall(bake, G, ds.terrainShader, image, {{land=land,x=0,y=0,z=0}}, true)
  G.pop()
  if not ok then image:release(); error(err) end
  return image
end

return function(ds, view, room, preview)
  local game, G = ds.game, love.graphics
  if not (ds.four and game.scene and game.scene.lands and game.world and G and G.newShader) then return end
  if room then
    local header = ds.maps[room]
    if header and header.kind == 4 and view.width == 32 and view.height == 32 then
      local ok, image = pcall(roomImage, ds, G, room)
      if ok then return image end
      ds.mod.log:warn("DS room fallback: %s", tostring(image))
    end
    return
  end
  local origin = ds.origin
  if preview then
    -- Give detached maps their own land cache. Panning a preview must
    -- not evict, furnish, or change the timestamps of live scene meshes.
    local Scene=require("src.core.game4.Scene")
    local world=preview.world
    origin={x=preview.x0,y=preview.y0}
    local focus=preview.focus or {x=math.floor(view.width/2),y=math.floor(view.height/2)}
    game={world=world,player={map=preview.ds,x=origin.x+math.floor(focus.x),z=origin.y+math.floor(focus.y)},
      scene=setmetatable({cart=game.cart,world=world,areas={},lands={},frame=0},Scene)}
  end
  local header = ds.maps and ds.maps.all[game.player.map]
  local indoor = header and header.kind == 4
  view.indoorLand = indoor
  -- Small Game4 interiors occupy the top left of one 32x32 land cell.
  -- Read the solid perimeter once. Only ignore padding if every tile
  -- outside the perimeter is plain floor with no exits or other rooms.
  local player = game.player
  if (indoor or header and header.kind==3) and view.width==32 and view.height==32 and view.rows and #view.rows==32 then
    -- Alph chambers have one column of plain padding to the left
    -- and a break in the decorative row above the solid north wall.
    local left = view.rows[1]:sub(1,2)==". " and 2 or 1
    local north = left==2 and 2 or 1
    local right = (view.rows[north]:find("[^ ]",left) or 33)-1
    local h = 0
    while h<32 and view.rows[h+1]:sub(left,left)==" " do h=h+1 end
    local px,pz = player.x-origin.x,player.z-origin.y
    if right-left>=3 and h-north>=3 and right<32 and h<32
        and px>=left-1 and px<right and pz>=north-1 and pz<h then
      local valid = not view.rows[h]:sub(left,right):find("[^ ]")
      for i,row in ipairs(view.rows) do
        if (i<=h and row:sub(right,right)~=" ") or row:find("[^.]",i<=h and right+1 or 1)
            or (left==2 and row:sub(1,1)~=".") then
          valid=false
          break
        end
      end
      -- Keep the original tile origin for taps. Balance the left margin.
      local w = right+left-1
      for _,marker in ipairs(view.markers or {}) do
        if marker.x<left-1 or marker.x>=right or marker.y>=h then valid=false; break end
      end
      if valid then
        -- Some enclosed single rooms are classified as dungeons.
        view.indoorLand=true
        view.roomBounds={width=w,height=h}
      end
    end
  end
  local bx,bz,level=player.x,player.z,player.y
  if preview and header and header.matrix==0 and view.rows then
    bx,bz,level=previewFloor(view,origin,bx,bz)
  end
  local ok, base = pcall(game.world.height, game.world, player.map, bx, bz, level)
  if not ok or type(base) ~= "number" then base = 0 end
  local cache, count, serial = {}, 0, 0
  local deferred, budget, capacity = false, nil, 8
  -- The field streams land after map.entered. Watch only missing models
  -- in the visible footprint, including neighbors contributing overhangs.
  local missing, nextCheck, mapId = {}, 0, player.map
  -- Panning can expose a cell the field camera never streams. Keep only
  -- the last visible footprint and warm one missing cell per refresh.
  local pending,failed,retryAt={},{},{}
  -- A depth target can fail during the first draw after a transition.
  -- Allow one retry per overview, driven by the existing land poll.
  local retryDraw, retried = false, false
  -- Zone.arrange replaces each Safari cell's placed list even when the
  -- model and encounter strengths remain unchanged.
  local decorations = {}
  if preview then
    function view.releaseLand()
      for _,entry in pairs(cache) do entry.canvas:release() end
      cache,game.scene.lands,game.scene.areas={},{},{}
      view.drawLand,view.refreshLand,view.releaseLand=nil,nil,nil
    end
  end
  function view.refreshLand(now)
    if now < nextCheck or game.player.map ~= mapId then return false end
    nextCheck = now + .12
    local changed = deferred or retryDraw
    deferred, retryDraw = false, false
    for cell, placed in pairs(decorations) do
      if cell.placed ~= placed then
        decorations[cell] = nil
        -- Safari edits can remove geometry as well as add it.
        for _,entry in pairs(cache) do entry.dirty=true end
        changed = true
      end
    end
    for key,cell in pairs(pending) do
      if game.scene.lands[key] or failed[key] then
        pending[key]=nil
      elseif game.scene.land and (not retryAt[key] or now>=retryAt[key]) then
        pending[key]=nil
        local ok,land=pcall(game.scene.land,game.scene,cell)
        if ok and land and preview then
          local n,oldest,oldKey=0,math.huge
          for k,v in pairs(game.scene.lands) do
            n=n+1
            if k~=key and (v.used or 0)<oldest then oldest,oldKey=v.used or 0,k end
          end
          if n>12 and oldKey then game.scene.lands[oldKey]=nil end
        end
        if not ok or not land then
          -- A transient failure must not strand the fallback until a
          -- map change. Retry once while still in the latest viewport.
          if retryAt[key] then
            failed[key],changed=true,true
          else
            retryAt[key],pending[key]=now+.48,cell
          end
          ds.mod.log:warn("DS terrain cell %s unavailable: %s",key,tostring(land))
        end
        break
      end
    end
    for key in pairs(missing) do
      local land=game.scene.lands[key]
      if land then
        missing[key],retryAt[key],failed[key],changed=nil,nil,nil,true
        -- The viewport still needs a redraw, but only rebake tiles that
        -- lacked this neighbor and can actually receive its overhangs.
        for _,entry in pairs(cache) do
          if not entry.dirty then
            for _,ref in ipairs(entry.waiting) do
              if ref.key==key and contributes(land,ref.x,ref.z) then
                entry.dirty=true
                break
              end
            end
          end
        end
      end
    end
    if changed then view.landRevision = (view.landRevision or 0) + 1 end
    return changed
  end
  -- Only live outdoor maps share tile coordinates. Do not fetch
  -- neighboring meshes just to move the viewport past a boundary.
  local outdoor = header and header.matrix==0 and not view.cave
  local seamless = not preview and outdoor
  local function resident(map,i,j,visible,southern)
    local cell = game.world:cell(map, origin.x+i*32, origin.y+j*32)
    local adjacent=seamless and (i<0 or j<0 or i*32>=view.width or j*32>=view.height)
    -- A gate or cliff can project north over an outdoor map boundary.
    -- A preview may borrow that geometry, never the neighboring tile itself.
    if cell and (cell.map == map or (adjacent or southern) and cell.map and cell.map~=0) then
      local key = cell.model.."/"..cell.area
      if cell.placed then
        decorations[cell] = cell.placed
        key = key.."/"..cell.cx.."/"..cell.cz
      end
      local land = game.scene.lands[key]
      if land and cell.placed and land.placed ~= cell.placed then
        -- A distant cell may still have the old props until the field
        -- camera visits it. Ask the host to refresh that resident mesh.
        land = game.scene:land(cell)
      end
      if preview and land then land.used=serial end
      if not land then
        missing[key] = true
        if visible and cell.map==map and not failed[key] then pending[key]=cell end
      end
      return land, cell.altitude or 0, cell.map, key, cell
    end
  end

  if seamless then
    -- Require the full exposed strip to be resident. Keep the camera
    -- clamped on the other axis so corners cannot expose a third map.
    function view.extendLand(left,top,w,h,size,fx,fy)
      if not view.drawLand or view.cave or size<8 then return left,top end
      local function ready(i,j)
        local land,_,id=resident(mapId,i,j)
        return land and id~=mapId
      end
      local nx=math.floor(w/2-fx*size+.5)
      local ny=math.floor(h/2-fy*size+.5)
      local stride=32*size
      -- A wide city can join a one-cell route. Align the viewport
      -- with that route when the adjacent strip ends at its corner.
      local function align(offset,span,focus,edge,horizontal)
        local at=math.floor(focus/32)
        local function available(k)
          if horizontal then return ready(edge,k) end
          return ready(k,edge)
        end
        if span>stride or not available(at) then return end
        if -offset<at*stride and not available(at-1) then return -at*stride end
        if span-offset>(at+1)*stride and not available(at+1) then return span-(at+1)*stride end
        return offset
      end
      if fx<0 or fy<0 or fx>=view.width or fy>=view.height then return left,top end
      if nx~=left then
        local aligned=align(top,h,fy,nx>left and -1 or view.width/32,true)
        if aligned then return nx,aligned end
      end
      if ny~=top then
        local aligned=align(left,w,fx,ny>top and -1 or view.height/32,false)
        -- The top and bottom rows are only partly visible at a
        -- centered 8px zoom. Expose the whole outer tile on the seam.
        if aligned then
          local extra=math.floor(size/2)
          -- The notification shade owns y < 29, above the first
          -- tappable row. Leave room for it on the northern edge.
          return aligned,ny+(ny>top and extra+4 or -extra)
        end
      end
      return left,top
    end
    function view.connectedLand(x,y)
      if view.cave or not view.drawLand then return end
      local outsideX=x<0 or x>=view.width
      local outsideY=y<0 or y>=view.height
      if outsideX==outsideY or x< -32 or y< -32 or x>=view.width+32 or y>=view.height+32 then return end
      local land,_,id=resident(mapId,math.floor(x/32),math.floor(y/32))
      if land and id~=mapId then return id end
    end
  end

  -- Normally eight RGBA8 thumbnails (2 MiB). Only a full 3x3 overview
  -- needs a ninth texture. Keep it to avoid recycling a visible tile.
  local function thumbnail(map,i,j)
    local key = j * view.width + i
    local entry = cache[key]
    if entry and not entry.dirty then
      entry.used = serial
      return entry.canvas
    end
    local land,_,owner = resident(map,i,j,true)
    if not land then return end
    if budget == 0 then
      deferred = true
      if entry then entry.used = serial; return entry.canvas end
      return
    end
    local neighbors,waiting,south = {},{},nil
    for y=j-1,j+1 do
      for x=i-1,i+1 do
        local southern=outdoor and owner==map and x==i and y==j+1
        local other,altitude,id,sourceKey,cell=resident(map,x,y,false,southern)
        local dx,dz=(x-i)*512,(y-j)*512
        if other then
          neighbors[#neighbors+1]={land=other,x=dx,y=altitude*8-base,z=dz}
        elseif sourceKey then
          waiting[#waiting+1]={key=sourceKey,x=dx,z=dz,cell=(id==map or southern) and cell or nil}
          if (id==map or southern) and dx==0 and dz>0 then south=true end
        end
      end
    end
    if budget then
      -- Every cell of the overview is already scheduled for loading.
      -- Avoid baking a partial tile just before its neighbors arrive.
      if game.scene.land then
        for _,ref in ipairs(waiting) do
          if ref.cell and ref.cell.map == map and not failed[ref.key] then
            return entry and entry.canvas
          end
        end
      end
      budget = budget - 1
    end
    ds.terrainShader = ds.terrainShader or G.newShader(source)
    if not entry and count < capacity then
      entry = { canvas=G.newCanvas(256,256,{dpiscale=1}) }
      entry.canvas:setFilter("nearest","nearest")
      count = count+1
    elseif not entry then
      local oldest
      for id,row in pairs(cache) do
        if not entry or row.used < entry.used then oldest,entry = id,row end
      end
      cache[oldest] = nil
    end
    G.push("all")
    local ok, err = pcall(bake,G,ds.terrainShader,entry.canvas,neighbors,indoor,south,outdoor and land.parts)
    G.pop()
    if not ok then
      -- This may have been a dirty cache hit or a recycled canvas.
      -- Never read or release the failed texture again.
      cache[key] = nil
      count = count - 1
      entry.canvas:release()
      error(err)
    end
    entry.dirty,entry.waiting=false,waiting
    entry.used,cache[key] = serial,entry
    return entry.canvas
  end

  local function draw(left,top,size,x,y,w,h)
    local map = game.player.map
    if map ~= mapId then return end
    local stride = 32 * size
    local pad=seamless and 1 or 0
    local firstX = math.max(-pad,math.floor((x-left)/stride))
    local firstY = math.max(-pad,math.floor((y-top)/stride))
    local lastX = math.min(math.ceil(view.width/32)+pad,math.ceil((x+w-left)/stride))-1
    local lastY = math.min(math.ceil(view.height/32)+pad,math.ceil((y+h-top)/stride))-1
    if next(pending) then pending={} end
    deferred, budget = false, nil
    if (lastX-firstX+1)*(lastY-firstY+1) > 8 then
      -- National Park (both modes), Mt. Mortar and Battle Frontier.
      -- Stage cold bakes while leaving walking and close zoom untouched.
      if view.width ~= 96 or view.height ~= 96 or firstX ~= 0 or firstY ~= 0
          or lastX ~= 2 or lastY ~= 2 then return end
      capacity, budget = 9, 2
    end
    serial = serial+1
    for j=firstY,lastY do
      for i=firstX,lastX do
        local canvas = thumbnail(map,i,j)
        if canvas then G.draw(canvas,left+i*stride,top+j*stride,0,size/8,size/8) end
      end
    end
    -- Visible land first. Route 47 cliffs project over twelve tiles north.
    -- Props can also reach across side, north and diagonal seams. Test
    -- both axes against the viewport before warming a contributing neighbor.
    if next(pending) then return end
    for j=firstY,lastY do
      for i=firstX,lastX do
        local entry=cache[j*view.width+i]
        if entry then
          for _,ref in ipairs(entry.waiting) do
            if ref.cell and missing[ref.key] and not failed[ref.key] then
              local sx=left+i*stride
              local sy=top+j*stride
              if (ref.x>=0 or x-sx<=7*size) and (ref.x<=0 or sx+stride-(x+w)<=7*size)
                  and (ref.z>=0 or y-sy<=5*size) and (ref.z<=0 or sy+stride-(y+h)<=14*size) then
                pending[ref.key]=ref.cell
              end
            end
          end
        end
      end
    end
  end
  view.drawLand = function(...)
    if retryDraw or not view.drawLand then return end
    local ok,err = pcall(draw,...)
    if not ok then
      if retried then
        view.drawLand = nil
        ds.mod.log:warn("DS map fallback: %s",tostring(err))
      else
        retryDraw, retried = true, true
        ds.mod.log:warn("DS map draw failed, retrying on refresh: %s",tostring(err))
      end
    end
  end
end
