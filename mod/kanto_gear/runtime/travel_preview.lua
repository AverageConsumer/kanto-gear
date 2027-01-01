-- The atlas owns one detached renderer. Back history stores coordinates
-- only, so browsing a tower never keeps ten floors of textures resident.
return function(display,compat,session,THEME,mod,render,areaName,assist)
  local T=display.travelTargets
  local function release(view)
    if not view then return end
    if view.overview and view.overview.releaseLand then view.overview.releaseLand() end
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

  -- Only the live map has reliable script visibility and actor identity.
  -- Keep the static door/item layer when refreshing moving people.
  local function liveTargets(v,ds)
    local view=v.overview
    local count=#v.markers
    ds:addSigns(view,v.x0,v.y0,v.markers)
    for i=count+1,#v.markers do
      local m=v.markers[i]
      v.cells[m.y*view.width+m.x]=m
    end
    local fixed=#v.markers
    local people,nextCheck={},0
    v.player={}
    v.drawPlayer=function(player,x,y,size)
      compat.drawMapMarker(x,y,size/16,true,player.facing)
    end
    v.drawTrainer=function(m,x,y,size)
      ds:drawPerson(THEME.hgss,x,y,size,false,m.source)
    end
    function v.refreshPeople(now)
      if now<nextCheck or session.touchDown or session.mapId~=v.id then return end
      nextCheck=now+.15
      local p,world=ds.game.player,ds.game.world
      if not p or p.map~=v.ds then return end
      local trainers=assist("trainers")
      local player=v.player
      local sprite=ds:mapSprite()
      local moved=player.x~=p.x-v.x0 or player.y~=p.z-v.y0 or player.facing~=p.dir or player.sprite~=sprite
      player.sprite=sprite
      player.x,player.y,player.facing=p.x-v.x0,p.z-v.y0,p.dir
      local n,changed=0,false
      for _,obj in ipairs(world:objects(p.map)) do
        local x,y=obj.x-v.x0,obj.z-v.y0
        if obj.script and obj.script>0 and not obj.item and not obj.passable and (not obj.trainer or trainers)
            and x>=0 and y>=0 and x<view.width and y<view.height and world:level(p.map,obj,p.y) then
          n=n+1
          local old=people[n]
          local graphic=assist("berries") and ds:treeSprite(p.map,obj) or obj.sprite
          if not old or old.npc~=obj or old.x~=x or old.y~=y or old.script~=obj.script
              or old.source.sprite~=graphic or old.source.facing~=obj.dir then
            people[n]={kind="person",mapId=v.id,x=x,y=y,npc=obj,script=obj.script,
              source={sprite=graphic,facing=obj.dir}}
            changed=true
          end
        end
      end
      if not changed and #people==n then return moved end
      for i=#people,n+1,-1 do people[i]=nil end
      for i=#v.markers,fixed+1,-1 do
        local m=v.markers[i]
        v.cells[m.y*view.width+m.x],v.markers[i]=nil,nil
      end
      local selected=v.point and v.point.kind=="person" and v.point
      if selected then v.point=nil end
      for _,m in ipairs(people) do
        local cell=m.y*view.width+m.x
        if not v.cells[cell] then
          v.cells[cell],v.markers[#v.markers+1]=m,m
          if selected and m.npc==selected.npc and m.script==selected.script then v.point=m end
        end
      end
      if selected and not v.point then v.hint="PATH BLOCKED" end
      return true
    end
    v.refreshPeople(love.timer.getTime())
  end

  local function buildUnova(v,ds)
    local map=ds.lifecycle.mapNumber(ds.game,v.id)
    if not map then return end
    local view,markers,x0,y0=ds:readMap(v.id,true)
    if not view then return end
    v.overview,v.markers,v.cells=view,{},{}
    v.ds,v.x0,v.y0=v.id,x0,y0
    v.size=math.max(6,math.ceil(228/view.width),math.ceil(147/view.height))
    ds:unovaWater(view,x0,y0,map)
    if v.id==session.mapId then
      local at=mod.world:current()
      if at and at.mapId==v.id then
        v.player={x=at.x-x0,y=at.y-y0,facing=ds.game.player.dir}
        v.focus=v.focus or v.player
        v.drawPlayer=function(player,x,y,size)
          compat.drawMapMarker(x,y,size/16,true,player.facing)
        end
      end
    end
    local field=ds.game.field
    local zone=field:zone(map)
    local probe=ds:unovaProbe(map)
    ds:unovaDoors(v,probe,zone)
    ds:addSigns(view,x0,y0,markers,map)
    local items=assist("items")
    for _,m in ipairs(markers) do
      local key=m.y*view.width+m.x
      if m.kind=="sign" and not v.cells[key] then
        v.cells[key]=m
      elseif items and m.kind=="item" and not m.taken and m.id and m.item then
        m.itemId,m.mapId=m.item,v.id
        if T.pickup(m) then v.cells[key]=m end
      end
      if v.cells[key]==m and not m.hitOnly then v.markers[#v.markers+1]=m end
    end
    for _,obj in ipairs(field:actors(probe)) do
      local x,y,sprite,rock=display.walkField.targets.unovaActor(ds,probe,zone,obj)
      if x and not rock and obj.id then
        x,y=x-x0,y-y0
        local key=y*view.width+x
        if x>=0 and y>=0 and x<view.width and y<view.height and not v.cells[key] then
          local m={kind="person",mapId=v.id,x=x,y=y,objectId=obj.id,script=obj.script,
            sprite=sprite,facing=obj.dir,trainer=obj.trainer}
          v.cells[key]=m
          v.markers[#v.markers+1]=m
        end
      end
    end
    v.drawTrainer=function(m,x,y,size) ds:drawPerson(THEME.hgss,x,y,size,false,m) end
    if view.roomBounds then
      v.room=true
      v.size=math.floor(math.min(224/view.width,143/view.height,16))
    elseif zone.indoor and view.width==32 and view.height==32 then
      local right,bottom=0,0
      for y,row in ipairs(view.rows) do
        local last=row:match(".*()[.+~]")
        if last then right,bottom=math.max(right,last),y end
      end
      -- Include actors and signs against walls when fitting the room.
      -- Tall interiors can scroll vertically while staying centered.
      for _,m in ipairs(v.markers) do
        right,bottom=math.max(right,m.x+1),math.max(bottom,m.y+1)
      end
      if right>0 and right<=26 and bottom<=30 then
        view.roomBounds={width=right+1,height=bottom+1}
        v.room=true
        v.focus=v.focus or {x=right/2,y=bottom/2}
        v.size=math.max(8,math.floor(math.min(224/(right+1),143/(bottom+1),16)))
      end
    end
    v.focus=v.focus or {x=math.floor(view.width/2),y=math.floor(view.height/2)}
    local path="adapters/ds/unova_terrain.lua"
    ds.attachTerrain=ds.attachTerrain or assert(load(mod:read(path),"@kanto_gear/"..path))()
    ds.attachTerrain(ds,view,{map=map,x=x0,y=y0,focus=v.focus})
    return true
  end

  local function build(v)
    if display.ds and display.ds.generation==5 then return buildUnova(v,display.ds) end
    if display.ds and display.ds.four then
      local view,markers,x0,y0=display.ds:readMap(v.id,true)
      if not view then return end
      v.overview,v.markers,v.cells,v.size=view,{},{},6
      v.ds,v.x0,v.y0=display.ds.ids.mapNumber(v.id),x0,y0
      -- Match only fixed ROM doors. A lift return belongs to the live
      -- script, so a detached preview cannot infer its destination.
      local ds=display.ds
      if ds.maps[v.ds] and ds.maps[v.ds].kind==4 then v.size=12 end
      local world=require("src.core.game4.World").new(ds.game.cart)
      ds:markExits(view,x0,y0,world,v.ds)
      local buildings=ds:buildingDoors(view,x0,y0,world,v.ds)
      v.sites=buildings and display.walkSites(buildings,function() end,function() return true end) or {}
      local doors={}
      for _,w in ipairs(world:warps(v.ds)) do
        local id=ds.ids.map(w.map)
        if id and id~=v.id and ds.maps[w.map] and w.anchor~=256 and world:warps(w.map)[w.anchor+1] then
          doors[(w.z-y0)*view.width+w.x-x0]=id
        end
      end
      local items=assist("items")
      for _,m in ipairs(markers) do
        local key=m.y*view.width+m.x
        if m.kind=="warp" then
          m.to=doors[key]
          if m.to then
            if m.escalator then
              v.sites[#v.sites+1]={kind="escalator",x=m.x,y=m.y,stairSide=m.stairSide}
            end
            v.cells[key]=m
            if not v.focus and m.to==v.from then v.focus={x=m.x,y=m.y} end
          end
          v.markers[#v.markers+1]=m
        elseif items and m.kind=="item" and not m.taken and m.id and m.item then
          m.itemId,m.mapId=m.item,v.id
          v.cells[key]=m
          v.markers[#v.markers+1]=m
        end
      end
      -- Reserve known rewards before adding ordinary NPCs. Never pass
      -- a detached actor to a live interaction.
      if items and v.id~=session.mapId and assist("gifts") then
        for _,row in ipairs(ds:rewardRows(v.id)) do
          local key=row.y*view.width+row.x
          if row.available and row.mapVisible and not v.cells[key]
              and row.x>=0 and row.x<view.width and row.y>=0 and row.y<view.height then
            v.cells[key]=row
            v.markers[#v.markers+1]=row
          end
        end
      end
      if v.id~=session.mapId then
        local function add(m)
          local key=m.y*view.width+m.x
          if m.x>=0 and m.x<view.width and m.y>=0 and m.y<view.height and not v.cells[key] then
            v.cells[key],v.markers[#v.markers+1]=m,m
          end
        end
        world:setPlayer(ds.game.player)
        for _,obj in ipairs(world:objects(v.ds)) do
          if obj.id and obj.script and obj.script>0 and not obj.item and not obj.passable
              and (not obj.trainer or assist("trainers")) then
            add({kind="person",mapId=v.id,x=obj.x-x0,y=obj.z-y0,objectId=obj.id,
              script=obj.script,trainer=obj.trainer,sprite=assist("berries") and ds:treeSprite(v.ds,obj) or obj.sprite,facing=obj.dir})
          end
        end
        local signs={}
        ds:addSigns(view,x0,y0,signs,v.ds)
        for _,m in ipairs(signs) do add(m) end
        v.drawTrainer=function(m,x,y,size) ds:drawPerson(THEME.hgss,x,y,size,false,m) end
      end
      if v.id==session.mapId then
        liveTargets(v,ds)
        local p=display.sourceGame.player
        if not v.focus then
          local x,y=p.x-x0,p.z-y0
          v.focus={x=x,y=y}
          -- Near an indoor exit the lower half of a player-centered view
          -- can be empty, clipping the counter. Keep both the exit and
          -- the player visible, just as when following a door remotely.
          if v.size==12 and view.width==32 and view.height==32 then
            for _,m in ipairs(v.markers) do
              if m.kind=="warp" and m.exit=="down" and math.abs(m.x-x)<=3
                  and y<=m.y and y>m.y-4 then
                v.focus.y=m.y-4
                break
              end
            end
          end
        end
        local cached=session.localMap
        if cached and cached.mapId==v.id and cached.drawLand then
          view.drawLand,view.landRevision=cached.drawLand,cached.landRevision
          view.refreshLand=function(now)
            local changed=cached.refreshLand and cached.refreshLand(now)
            view.landRevision=cached.landRevision
            return changed
          end
        elseif ds.origin and ds.origin.mapId==v.id then
          ds.attachTerrain=ds.attachTerrain or assert(load(mod:read("adapters/ds/terrain.lua"),"@kanto_gear/adapters/ds/terrain.lua"))()
          ds.attachTerrain(ds,view)
        end
      elseif view.width==32 and view.height==32 then
        -- Frame the room just inside the entry, keeping the return mat
        -- within reach. Leave an explicit pan restored by Back untouched.
        if v.from and v.focus then
          local x,y=v.focus.x,v.focus.y
          local function floorAt(row)
            return row and row:sub(x+1,x+1)=="."
          end
          local above,below=floorAt(view.rows[y]),floorAt(view.rows[y+2])
          if above~=below then v.focus.y=y+(above and -4 or 4) end
        end
        ds.attachTerrain=ds.attachTerrain or assert(load(mod:read("adapters/ds/terrain.lua"),"@kanto_gear/adapters/ds/terrain.lua"))()
        v.locationImage=ds.attachTerrain(ds,view,v.ds)
        if v.locationImage then
          view.drawTerrain=function(x,y,size) render.G.draw(v.locationImage,x,y,0,size/8,size/8) end
        end
      end
      if v.id~=session.mapId and not v.locationImage then
        v.size=math.max(v.size,math.ceil(228/view.width),math.ceil(147/view.height))
        ds.attachTerrain=ds.attachTerrain or assert(load(mod:read("adapters/ds/terrain.lua"),"@kanto_gear/adapters/ds/terrain.lua"))()
        ds.attachTerrain(ds,view,nil,{world=world,ds=v.ds,x0=x0,y0=y0,focus=v.focus})
      end
      return true
    end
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
    if dest.ds and display.ds and display.ds.railDirection and display.ds:railDirection(dest.ds) then
      v.allowRail=true
    end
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
    if v.ds then label=display.explorerLocationName(id,label) end
    open(id,label~="" and label or areaName(id),h,nil,v.id)
  end
  local function valid(v)
    if session.page~="MAP" or not assist("area_map") or v.policy~=session.discoveryPolicy.signature then return false end
    -- A region marker can be a valid travel target without permission
    -- to inspect its terrain. Only detail selections require that access.
    if v.departure then return not v.previous or valid(v.previous) end
    return (display.ds and (display.ds.four or display.ds.generation==5) or display.travelAtlas()) and T.allowed(v.id)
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
    if v.ds then
      local row=v.overview.rows[y+1]
      local tile=x>=0 and row and row:sub(x+1,x+1)
      if tile=="~" and display.ds.four and display.sourceGame.player.travel~="surf" then
        local reason=display.ds:surfRequirement()
        return not reason,reason
      end
      return tile=="." or tile=="~"
    end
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
    local tileX,tileY=(x-l.left)/l.tileSize,(y-l.top)/l.tileSize
    local cx,cy=math.floor(tileX),math.floor(tileY)
    if cx<0 or cy<0 or cx>=o.width or cy>=o.height then return end
    local key=cy*o.width+cx
    local marker=v.cells[key] or (o.fieldEvents and o.fieldEvents[key])
    -- DS sprites are drawn feet-first at up to 1.5 tiles tall. Accept the
    -- head above the feet cell without taking its neighbor's center or markers.
    if v.ds and not marker and cy+1<o.height and tileY-cy>=.75 and math.abs(tileX-cx-.5)<=1/3 then
      local below=v.cells[key+o.width]
      if below and (below.kind=="person" or below.dsGift) then marker=below end
    end
    -- Only blocked artwork can stand in for a validated fixed warp.
    if not marker and v.sites and o.rows[cy+1]:sub(cx+1,cx+1)==" " then
      local tx,ty,site=display.walkDestination({overview=o,walkLayout=l,sites=v.sites},x,y)
      local door=site and v.cells[ty*o.width+tx]
      if door and door.to then marker=door end
    end
    v.point,v.hint=nil,nil
    if marker and marker.to then return follow(v,marker) end
    if marker then v.point=marker
    else
      local allowed,reason=selectable(v,cx,cy)
      if allowed then v.point={x=cx,y=cy,kind="cell"}
      else v.hint=reason or "PATH BLOCKED" end
    end
    session.dirty=true
  end
  function display.travelPointer(event,x,y,guard)
    local v=display.travelPreview
    if not v or not valid(v) then display.closeTravelPreview();return end
    local down=session.touchDown
    if event=="cancel" then session.touchDown=nil;return end
    if not x or not y then
      if down and down.detail==v and (event=="up" or event=="move") then
        session.touchDown,session.dirty=nil,true
      end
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
    -- Go can start a local interaction immediately. Leaving the button
    -- cancels it even if the finger comes back before release.
    if down.hit~="field" and (dx*dx+dy*dy>=144 or event=="move" and down.hit~=action(v,x,y)) then
      session.touchDown=nil
      session.dirty=true
      return
    end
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
      if down.hit=="rail" then v.allowRail=not v.allowRail
      elseif down.hit=="encounters" then v.menu=v.menu~=3 and 3 or nil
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
    if not v.point then return end
    if v.ds and (v.id~=session.mapId or display.ds.generation==5) and v.point.kind~="cell" then
      local target=T.interaction(v.point)
      if not target then v.point,v.hint=nil,"PATH BLOCKED";return end
      local item=target.itemId and session.game.data.items[target.itemId]
      return display.openDeparture({id=v.id,name=v.point.label or item and item.name or v.name,
        ds=v.ds,interaction=target})
    end
    if v.ds and v.point.kind~="cell" then
      local point=v.point
      local function replan()
        if point.kind=="item" then
          if not assist("items") then return end
          return display.ds:pickupRoute(point)
        end
        return display.ds:interactionRoute(point,assist("trainers"))
      end
      local plan,reason,approach=replan()
      -- Local ground pickups behind field obstacles use the same journey
      -- as the Explorer list. Validate access before leaving the atlas.
      local pickup=approach and point.kind=="item" and T.pickup(point)
      if not plan and not pickup then v.point,v.hint=nil,reason or "PATH BLOCKED";return end
      display.closeTravelPreview()
      display.endJourney()
      display.stopWalk()
      display.closeExplorerControls()
      display.regionCursor.selected=false
      local e=display.explorer
      e.mapFull,e.selected,e.view,e.locationPreview,e.page=true,nil,nil,nil,1
      session.page,display.touchGuard.pending="LOCAL",true
      if pickup then return T.startPickup(pickup) end
      display.followInteraction(plan,replan)
      return
    end
    if v.ds then v.point.worldX,v.point.worldZ=v.point.x+v.x0,v.point.y+v.y0 end
    display.openDeparture({id=v.id,name=v.name,point=v.point,ds=v.ds})
  end
end
