-- The atlas owns one detached renderer. Back history stores coordinates
-- only, so browsing a tower never keeps ten floors of textures resident.
return function(display,compat,session,THEME,mod,render,areaName,assist)
  local T=display.travelTargets
  local function release(view)
    if not view then return end
    for _,name in ipairs({"locationImage","locationRenderer","tiles"}) do
      if view[name] and view[name].release then view[name]:release() end
      view[name]=nil
    end
  end
  function display.closeTravelPreview()
    local v=display.travelPreview
    release(v and v.previous or v)
    display.travelPreview=nil
    session.dirty=true
  end
  local function terrain(view,def)
    local data=session.game.data
    local second=compat.isGen2()
    local copy={}
    for k,v in pairs(def) do copy[k]=v end
    copy.id,copy.connections=view.id,{}
    if display.gen3 then
      -- Decode a detached definition instead of forcing the entire lazy
      -- midLayout to stay attached to the game's map table.
      if not copy.midLayout then
        local dataset=require("src.core.game3.dataset")
        dataset.attachMidLayouts({[view.id]=copy},dataset.cache())
      end
      local native=assert(load(mod:read("adapters/gen3/map.lua"),"@kanto_gear/adapters/gen3/map.lua"))()
      local r=native.new(render.G,require("src.core.game3.tileset_native"))
      view.locationRenderer=r
      if not r:prepare(copy) then return end
      view.layout=copy.midLayout
      return r.width,r.height,function(x,y,size) r:draw(x,y,size) end
    end
    local tiles=(second and data.gen2Tilesets or data.tilesets)[copy.tileset]
    local map=require(second and "src.world.gen2.Map" or "src.world.Map").new(copy,tiles)
    local world=session.game.overworld or session.game.world
    view.map=map
    if second then
      -- Bound the size of the detached canvas on low-memory devices.
      if map.widthCells*map.heightCells>4096 or not world.bakeMapImage then return end
      local image=world:bakeMapImage(map,world.daytime)
      if not image then return end
      view.locationImage=image
      return map.widthCells,map.heightCells,function(x,y,size) render.G.draw(image,x,y,0,size/16,size/16) end
    end
    view.tiles=require("src.render.TileRenderer").new(map,data)
    map.renderer=view.tiles
    local r=assert(load(mod:read("adapters/native_map.lua"),"@kanto_gear/adapters/native_map.lua"))().new(render.G)
    view.locationRenderer=r
    local detached={map=map}
    if world.paletteNameFor then
      function detached:paletteNameFor(m) return world:paletteNameFor(m) end
    end
    if not r:prepare(detached,data,false) then return end
    return map.widthCells,map.heightCells,function(x,y,size) r:draw(x,y,size) end
  end

  local function drawActor(m,x,y,size)
    local a=m.actor
    if display.gen3 then
      if display.gen3:drawExplorerSprite(render.G,a,a.facing,x,y-size/2,size) then return end
      return display.gen3:drawActor(render.G,a,x,y-size/2,size/16,false,nil,size+4)
    end
    return compat.drawMapActor(a,x,y,size/16,true)
  end

  local function build(v)
    local atlas=display.travelAtlas()
    local def=atlas.maps[v.id]
    local ok,w,h,draw=pcall(terrain,v,def)
    if not ok or not w then
      release(v)
      if not ok then mod.log:warn("travel preview: %s",tostring(w)) end
      if display.gen3 then return end
      display.loadAchievementLocation({mapId=v.id},v)
      if not v.locationImage then return end
      w,h=def.width*2,def.height*2
      draw=function(x,y,size)
        local scale=size/v.locationDensity
        render.G.draw(v.locationImage,x,y,0,scale,scale)
      end
    end
    v.overview={mapId=v.id,width=w,height=h,rows={},drawTerrain=draw}
    v.drawTrainer=drawActor
    v.size=math.max(14,math.min(22,math.floor(math.min(224/w,144/h))))
    v.markers=T.markers(atlas,v.id)
    v.cells={}
    for _,m in ipairs(v.markers) do
      if m.x>=0 and m.y>=0 and m.x<w and m.y<h then v.cells[m.y*w+m.x]=m end
    end
    if not v.focus then
      local p=(session.game.overworld or session.game.world).player
      if v.id==session.mapId then v.focus={x=p.cellX,y=p.cellY}
      elseif v.from then
        for _,m in ipairs(v.markers) do
          if m.to==v.from then v.focus={x=m.x,y=m.y};break end
        end
      elseif atlas.gyms[v.id] then
        local gym=atlas.gyms[v.id]
        v.focus={x=gym.x,y=gym.y}
      end
    end
    return true
  end

  local function open(id,name,history,focus,from)
    if not T.allowed(id) then return end
    display.closeTravelPreview()
    display.travelPreview={id=id,name=name,history=history,focus=focus,from=from,
      policy=session.discoveryPolicy.signature}
    display.touchGuard.pending=true
  end
  function display.openTravelPreview(dest)
    open(dest.id,dest.name,{})
  end
  -- Keep the exact cursor, indoor history and terrain until Start. A
  -- departure is a preview, never an active trip with a countdown.
  function display.openDeparture(dest)
    local previous=display.travelPreview
    if previous and previous.departure or not assist("area_map") then return end
    local v=display.journeyDefaults()
    v.departure,v.previous,v.name=dest,previous,dest.name or ""
    v.policy=session.discoveryPolicy.signature
    display.travelPreview=v
    display.touchGuard.pending=true
    session.dirty=true
  end
  local function back(v)
    if v.departure then
      display.travelPreview=v.previous
      display.touchGuard.pending=true
      session.dirty=true
      return
    end
    local last=table.remove(v.history)
    if last then open(last.id,last.name,v.history,last.focus)
    else display.closeTravelPreview();display.touchGuard.pending=true end
  end
  local function follow(v,m)
    local id=m.to
    if not T.allowed(id) then v.point=nil;v.hint=not assist("unvisited_maps") and "VISIT FIRST" or "MAP PREVIEW UNAVAILABLE";return end
    local h=v.history
    if h[#h] and h[#h].id==id then return back(v) end
    h[#h+1]={id=v.id,name=v.name,focus=v.focus}
    if #h>32 then table.remove(h,1) end
    local label=display.sectionName(id,areaName(id))
    open(id,label~="" and label or areaName(id),h,nil,v.id)
  end
  local function valid(v)
    if session.page~="MAP" or not assist("area_map") or v.policy~=session.discoveryPolicy.signature then return false end
    -- A region marker can be a valid travel target without permission
    -- to inspect its terrain. Only detail selections require that access.
    if v.departure then return not v.previous or valid(v.previous) end
    return display.travelAtlas() and T.allowed(v.id)
  end
  function display.prepareTravelPreview()
    local v=display.travelPreview
    if not v then return end
    if not valid(v) then display.closeTravelPreview();return end
    if v.departure then return v end
    if not v.overview and not v.failed then
      local ok,result=pcall(build,v)
      if not ok then mod.log:warn("detail map: %s",tostring(result)) end
      if not ok or not result then release(v);v.failed=true;v.overview=nil end
    end
    return v
  end

  local function selectable(v,x,y)
    if v.map then return v.map:isWalkableCell(x,y) or v.map:isWaterCell(x,y) end
    local P=require("src.core.CollPermissions")
    local cell=v.layout:collAt(x,y)
    return not P.isLedge(cell) and (P.isWalkable(cell) or P.isWater(cell))
  end
  local function action(v,x,y)
    if y<24 and x<33 then return "back" end
    if v.departure then return THEME.hgss:departureHit(x,y,v) end
    if x>=6 and x<234 and y>=29 and y<176 and v.frame then return "field" end
    if y>=182 and y<210 then
      if x>=6 and x<72 then return "back" end
      if x>=78 and x<234 and v.point then return "go" end
    end
  end
  local function select(v,x,y)
    local l,o=v.frame,v.overview
    local cx,cy=math.floor((x-l.left)/l.tileSize),math.floor((y-l.top)/l.tileSize)
    if cx<0 or cy<0 or cx>=o.width or cy>=o.height then return end
    local marker=v.cells[cy*o.width+cx]
    v.point,v.hint=nil,nil
    if marker and marker.to then return follow(v,marker) end
    if marker then v.point=marker
    elseif selectable(v,cx,cy) then v.point={x=cx,y=cy,kind="cell"}
    else v.hint="PATH BLOCKED" end
    session.dirty=true
  end
  function display.travelPointer(event,x,y,guard)
    local v=display.travelPreview
    if not v or not valid(v) then display.closeTravelPreview();return end
    local down=session.touchDown
    if event=="cancel" then session.touchDown=nil;return end
    if not x or not y then
      if event=="up" then session.touchDown=nil end
      return
    end
    local now=love.timer.getTime()
    if event=="down" or event=="tap" then
      if event=="tap" and down or not guard:allow(now) then return end
      down={x=x/THEME.hgssScale,y=y/THEME.hgssScale,at=now,epoch=guard.epoch,
        startX=x,startY=y,detail=v,hit=action(v,x,y),frame=v.frame}
      if event=="down" then session.touchDown=down;session.dirty=true;return end
    end
    if not down or down.detail~=v or not guard:allow(now,down.epoch) then
      if event=="up" then session.touchDown=nil end
      return
    end
    local dx,dy=x-down.startX,y-down.startY
    if v.departure and dx*dx+dy*dy>=144 then down.drag=true end
    if down.hit=="field" and (down.drag or dx*dx+dy*dy>=36) then
      local l=down.frame
      down.drag=true
      v.focus={x=(l.innerX+l.innerW/2-l.left-dx)/l.tileSize-0.5,
        y=(l.innerY+l.innerH/2-l.top-dy)/l.tileSize-0.5}
      session.dirty=true
    end
    if event~="up" and event~="tap" then return end
    session.touchDown=nil
    session.dirty=true
    if down.drag or not down.hit or down.hit~=action(v,x,y) then return end
    if down.hit=="back" then
      if v.departure and v.menu then v.menu=nil;return end
      return back(v)
    end
    if v.departure then
      if down.hit=="encounters" then v.menu=v.menu~=3 and 3 or nil
      elseif type(down.hit)=="number" then display.pickEncounter(v,down.hit)
      elseif down.hit=="start" then
        display.closeTravelPreview()
        display.touchGuard.pending=true
        display.beginJourney(v.departure,false,v)
      else
        local button=down.hit
        v[button.field]=v.controls[button.row].choices[button.index][2]
      end
      return
    end
    if down.hit=="field" then return select(v,down.startX,down.startY) end
    display.openDeparture({id=v.id,name=v.name,point=v.point})
  end
end
