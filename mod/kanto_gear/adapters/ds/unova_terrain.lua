-- Game5 stores a 32-tile field block in 512 world units. Its props
-- rotate around a local origin. Render heights and rotations together
-- in a depth buffer, leaving the collision grid and NPCs to Explorer.
local source=[[
#if defined(UNDERPASS) || defined(TOWER)
varying vec3 bridge;
#endif
#ifdef VERTEX
uniform vec3 offset;
uniform vec2 turn;
uniform float tilt;
vec4 position(mat4 transform_projection, vec4 p) {
  vec3 v=offset+vec3(dot(p.xz,turn),p.y,dot(p.xz,vec2(-turn.y,turn.x)));
#if defined(UNDERPASS) || defined(TOWER)
  bridge=v;
#endif
  vec4 c=transform_projection*vec4(v.x*.5+128.,(v.z-tilt*max(0.,v.y))*.5+128.,0.,1.);
  c.z=-(v.y+tilt*v.z)/2048.;
  return c;
}
#endif
#ifdef PIXEL
#ifdef UNDERPASS
uniform vec4 crossing;
#endif
vec4 effect(vec4 tint,Image tex,vec2 uv,vec2 screen) {
#ifdef TOWER
  // Block 407 has two passages under row 9, at x=11..14 and
  // x=18..23. Keep the solid piers and a shadow on the floor.
  if(abs(bridge.z+104.)<19. && ((bridge.x>=-80. && bridge.x<-16.) ||
      (bridge.x>=32. && bridge.x<128.))) {
    if(bridge.y>24.) discard;
    tint.rgb*=mix(.62,1.,smoothstep(5.,19.,abs(bridge.z+104.)));
  }
#endif
#ifdef UNDERPASS
  // Project onto the axis across the path, keeping the ground below.
  if(abs(dot(bridge.xz,crossing.xy)-crossing.z)<64.) {
    if(bridge.y>crossing.w) discard;
    // Keep a soft shadow between the projected ends of the Route 4
    // highway so the cutaway does not look like a level junction.
    if(crossing.x>0.) tint.rgb*=mix(.67,1.,smoothstep(74.,98.,abs(bridge.z+96.)));
  }
#endif
  vec4 c=Texel(tex,uv);
  if(c.a<.5) discard;
  // Some floors store the pattern in vertex colors on a white texture.
  return vec4(c.rgb*tint.rgb*vec3(.92,.94,.96),1.);
}
#endif
]]
local function paint(G,shader,canvas,blocks,tilt,underpass)
  G.reset()
  G.setCanvas({canvas,depth=true})
  G.clear(.09,.13,.17,1,0,1)
  G.setDepthMode("lequal",true)
  G.setShader(shader)
  shader:send("tilt",tilt)
  if underpass then shader:send("crossing",underpass) end
  for _,block in ipairs(blocks) do
    for _,model in ipairs(block.models) do
      if not model.smoke and not model.scripted then
        shader:send("offset",{block.x+model.x,model.y-block.floor,block.z+model.z})
        shader:send("turn",{math.cos(model.angle),math.sin(model.angle)})
        for _,part in ipairs(model.parts) do
          -- Skyarrow's cloud sheet sits above the entire walkway.
          if part.alpha>=.5 and part.material~="h1_kumo_lm1" and part.mesh:getTexture() then
            G.setMeshCullMode(part.cull or "none")
            G.draw(part.mesh)
          end
        end
      end
    end
  end
end

-- Read through to the host's meshes. Newly visited cells while panning
-- must not pin their meshes or texture banks in the active game scene.
local function previewScene(scene)
  return setmetatable({
    blocks=setmetatable({}, {__index=scene.blocks}),
    textures={},banks={},
  }, {__index=scene})
end

return function(ds,view,previewMap)
  local g,G,origin=ds.game,love and love.graphics,ds.origin
  local field,p=g.field,g.player
  if previewMap then
    -- A Stamp Book pin can be outdoors while the player is in a room.
    -- Keep its origin, elevation and mesh cache independent of the live scene.
    local scene=field and field.scene
    if not (p and scene and scene.block and scene.season) then return end
    origin=previewMap
    local at={}
    for k,v in pairs(p) do at[k]=v end
    at.map,at.x,at.y=previewMap.map,origin.x+previewMap.focus.x,origin.y+previewMap.focus.y
    at.rail,at.upper,at.liftHeight=nil,nil,nil
    p=at
    -- Black City and White Forest each allocate generated block IDs
    -- per field instance. Only ROM indices are safe to share.
    local blocks=field.blocks
    field=setmetatable({blocks=setmetatable({}, {__index=function(_,id)
      if id<65536 then return blocks[id] end
    end})},{__index=field})
    field.scene={field=field,cart=scene.cart,block=scene.block,map=p.map,season=scene.season,blocks={}}
  end
  if not (field and p and origin and G and G.newShader and field.cell and field.zone) then return end
  local map=p.map
  local zone=field:zone(map)
  if not zone then return end
  -- Rail scenery is centered on matrix cells, independent of walkable
  -- coordinates. Skyarrow Bridge spans 128 tiles per mesh instead of 32.
  local rail=p.rail or field.supportsRail and field:supportsRail(map)
  local span=zone.id==249 and 128 or rail and 32
  if span and (not zone.matrix or zone.matrix.width*zone.matrix.height>6) then return end
  -- A slight lean reveals street entrances in Castelia. Elevated paths
  -- need a vertical projection to keep the walkway under its markers.
  -- The fallen columns rise more than five tiles above their
  -- underpasses. Keep both surfaces centered on the same tap cells.
  local tilt=zone.id==28 and .15 or (span or zone.id==208) and 0 or zone.indoor and .48 or .73
  local ok,height=pcall(require,"src.core.game5.field.Forest")
  local function lowerDeck()
    if zone.id==208 then
      return not p.upper and p.x>=6 and p.x<=24 and p.y>=5 and p.y<=14
    end
    return zone.id==249 and (p.rail==0 or p.rail==1 or p.rail==6 or p.rail==13)
  end
  local lower
  local cache,cold,stamp={},true,0
  local season,root,room,base
  -- The courtyard floor has a hole for a separate, moving statue.
  -- Reuse the live scene's meshes only when baking a map canvas.
  local league,statue
  if zone.id==137 and not previewMap then
    local loaded,api=pcall(require,"src.core.game5.field.LeagueStatueView")
    if loaded and api.props then league=api end
  end
  local missing={}
  local function invalidate()
    for _,entry in pairs(cache) do entry.canvas:release() end
    cache,missing={},{}
    cold=true
  end
  -- The Castelia mesh only contains the tracks. Read the host's
  -- doorway data once. Individual switches can open more than one gate.
  local honey,doors
  if zone.id==29 and not previewMap then
    local loaded,api=pcall(require,"src.core.game5.field.CasteliaGates")
    if loaded and api.load and api.wallOpen then
      honey,doors=api,api.load(field)
    end
  end
  local function closedDoors()
    local mask=0
    for i=0,6 do
      if not honey.wallOpen(p,doors.walls[i]) then mask=mask+2^i end
    end
    return mask
  end
  local function drawBarriers(ax,ay,size,mask)
    for i=0,6 do
      local wall=doors.walls[i]
      if wall and math.floor(mask/2^i)%2==1 then
        local x,y=ax+(wall.x-1)*size,ay+wall.y*size
        local u=size/8
        G.setColor(.24,.09,.04,1)
        G.rectangle("fill",x,y+u,3*size,6*u)
        G.setColor(.89,.34,.06,1)
        G.rectangle("fill",x,y+2*u,3*size,4*u)
        G.setColor(1,.83,.3,1)
        G.rectangle("fill",x,y+2*u,3*size,u)
        for j=0,2 do G.rectangle("fill",x+(j*8+3)*u,y+u,2*u,6*u) end
      end
    end
    G.setColor(1,1,1,1)
  end
  -- Striaton uses separate curtain actors and scripted floor switches.
  -- Draw them over the cached mesh so progress never rebuilds the room.
  local returnPad
  if not previewMap and zone.id and zone.id>=140 and zone.id<=143 then
    for _,t in ipairs(zone.triggers or {}) do
      if t.script==3 and t.var==16394 and t.value==555 then returnPad=t break end
    end
  end
  local function puzzleStage()
    if returnPad and p.vars and p.vars[returnPad.var]==returnPad.value then return returnPad end
    if doors then return closedDoors() end
    if zone.id==114 then
      local v=p.vars or {}
      return (v[0x4001] or 0)+2*(v[0x4002] or 0)+4*(v[0x4003] or 0)
    end
    if zone.id==7 and field.curtains then return p.vars and p.vars[0x4082] or 0 end
  end
  -- The room mesh contains neither the turntables nor the pressure
  -- plates. Match the three collision pivots and their floor triggers.
  local pivots={{18,54},{55,43},{17,33}}
  local function drawIce(ax,ay,size,mask)
    local u=size/8
    for _,t in ipairs(zone.triggers or {}) do
      local i=t.script and t.script-3
      local pivot=pivots[i]
      if pivot and t.var==16399 and t.width==1 and t.height==1 then
        local moved=math.floor(mask/2^(i-1))%2==1
        local x,y=ax+t.x*size,ay+t.y*size
        G.setColor(.25,.18,.15,1)
        G.rectangle("fill",x-u,y-u,10*u,10*u)
        if moved then G.setColor(.09,.49,.95,1) else G.setColor(1,.32,.05,1) end
        G.rectangle("fill",x,y,size,size)
        G.setColor(1,.95,.8,1)
        G.rectangle("fill",x+u,y+u,6*u,u)
        local dx=(i==2)~=moved and 1 or -1
        local dy=moved and -1 or 1
        x,y=ax+(pivot[1]+.5)*size,ay+(pivot[2]+.5)*size
        G.setColor(.21,.17,.14,1)
        G.rectangle("fill",x+math.min(0,dx)*size-4*u,y-4*u,16*u,8*u)
        G.rectangle("fill",x-4*u,y+math.min(0,dy)*size-4*u,8*u,16*u)
        G.setColor(.79,.6,.35,1)
        G.rectangle("fill",x+math.min(0,dx)*size-2*u,y-2*u,12*u,4*u)
        G.rectangle("fill",x-2*u,y+math.min(0,dy)*size-2*u,4*u,12*u)
        G.setColor(.41,.44,.49,1)
        G.rectangle("fill",x-2*u,y-2*u,4*u,4*u)
      end
    end
    G.setColor(1,1,1,1)
  end
  -- Model 185 has collision but no mesh. Reuse the matching bookcase
  -- from the other side of the aisle in the already rendered room.
  local shelf
  local function drawShelf(ax,ay,size)
    local room=cache["0:0"]
    if not room or not G.newQuad then return end
    local moved=p.services and p.services.signs and p.services.signs[map]
    local first=moved and moved[22] or zone.signs and zone.signs[23]
    if not first then return end
    shelf=shelf or G.newQuad(32,56,32,32,256,256)
    G.draw(room.canvas,shelf,ax+first.x*size,ay+(first.y-3)*size,0,size/8,size/8)
  end
  local stage
  local function drawPuzzle(ax,ay,size)
    if zone.id==18 then return drawShelf(ax,ay,size) end
    stage=puzzleStage()
    if zone.id==114 then return drawIce(ax,ay,size,stage) end
    if doors then return drawBarriers(ax,ay,size,stage) end
    if not stage then return end
    if returnPad then
      local x,y=ax+stage.x*size,ay+stage.y*size
      local u=size/8
      G.setColor(.04,.31,.23,1)
      G.rectangle("fill",x-u,y-u,10*u,10*u)
      G.setColor(.72,1,.85,1)
      G.rectangle("fill",x,y,size,size)
      G.setColor(.05,.81,.45,1)
      G.rectangle("fill",x+u,y+u,6*u,6*u)
      G.setColor(1,1,1,1)
      G.rectangle("fill",x+3*u,y+3*u,2*u,2*u)
      return
    end
    for _,gate in ipairs(field:curtains(p) or {}) do
      local x,y=ax+gate.x*size,ay+gate.y*size
      G.setColor(.39,.05,.11,1)
      G.rectangle("fill",x,y,7*size,size)
      G.setColor(.82,.14,.23,1)
      for i=0,6 do G.rectangle("fill",x+(i+.125)*size,y,.625*size,.8*size) end
    end
    for _,tile in ipairs(zone.triggers or {}) do
      if tile.var==0x4082 and tile.value==stage and tile.width==1 and tile.height==1 then
        local x,y=ax+tile.x*size,ay+tile.y*size
        G.setColor(.18,.16,.22,1)
        G.rectangle("fill",x,y,size,size)
        G.setColor(1,.79,.27,1)
        G.rectangle("fill",x+size/8,y+size/8,size*.75,size*.625)
        G.setColor(1,.96,.78,1)
        G.rectangle("fill",x+size*.25,y+size/8,size*.5,size/8)
      end
    end
    G.setColor(1,1,1,1)
  end
  local function draw(left,top,size,x,y,w,h,whole)
    local scene=field.scene
    if not scene or scene.map~=map or p.map~=map or not scene.blocks then return end
    local level=(span or zone.id==208) and 0 or ok and height.height(field,p,p.x,p.y,p.upper) or 0
    local single=not span and field:room(p)
    local roomBlock=single and field:block(single)
    if lower~=lowerDeck() or root~=scene.blocks or season~=scene.season or single~=room or base~=level
        or league and statue~=scene.leagueStatueMeshes then
      invalidate()
      statue=league and scene.leagueStatueMeshes
      lower=lowerDeck()
      root,season,room,base=scene.blocks,scene.season,single,level
    end
    local stride=32*size
    local ax,ay=left-origin.x*size,top-origin.y*size
    local firstX,firstY=math.floor((x-ax)/stride),math.floor((y-ay)/stride)
    local lastX,lastY=math.ceil((x+w-ax)/stride)-1,math.ceil((y+h-ay)/stride)-1
    cold=false
    if (lastX-firstX+1)*(lastY-firstY+1)>12 then return end
    stamp=stamp+1
    local preview
    local budget=2
    for cy=firstY,lastY do for cx=firstX,lastX do
      local index=span or field:cell(p,cx,cy)
      -- A single mesh may span several 32-tile canvases. The League
      -- entrance has just one matrix cell, but a 64 by 64 floor.
      if roomBlock and roomBlock.width and cx>=0 and cy>=0
          and cx*32<roomBlock.width and cy*32<roomBlock.height then index=single end
      if index then
        local key=cx..":"..cy
        local entry=cache[key]
        if not entry or entry.index~=index then
          if budget<=0 then cold=true
          else
            local blocks={}
            local x1,x2,y1,y2=cx-1,cx+1,cy,cy+1
            if single then
              x1,x2,y1,y2=0,0,0,0
            elseif span then
              -- Keep one tile block of overlap at mesh seams.
              x1=math.max(0,math.floor((cx-1)*32/span))
              x2=math.min(zone.matrix.width-1,math.floor((cx+1)*32/span))
              y1=math.max(0,math.floor((cy-1)*32/span))
              y2=math.min(zone.matrix.height-1,math.floor((cy+1)*32/span))
            end
            for j=y1,y2 do for i=x1,x2 do
              local id,owner=field:cell(p,i,j)
              -- P2 Laboratory has a disconnected second block whose
              -- props belong to a different bank. Keep the lab intact.
              if id and not (zone.id==239 and id==632) then
                local area=field:zone(field:mapName(owner))
                preview=preview or previewScene(scene)
                local models
                if area then
                  models=preview:block(id,area,p)
                elseif not missing[id] then
                  -- Unassigned scenery can reference a different building
                  -- bank (e.g. block 250 west of Route 4). Keep valid neighbors.
                  local loaded,result=pcall(preview.block,preview,id,zone,p)
                  if loaded then models=result else missing[id]=true end
                end
                local dx,dz=(i-cx)*512,(j-cy)*512
                if span then
                  dx=((i+.5)*span-(cx+.5)*32)*16
                  dz=((j+.5)*span-(cy+.5)*32)*16
                elseif roomBlock and roomBlock.width then
                  dx=dx+(roomBlock.width-32)*8
                  dz=dz+(roomBlock.height-32)*8
                end
                if models then blocks[#blocks+1]={models=models,x=dx,z=dz,floor=level} end
              end
            end end
            if statue and cy==1 and (cx==0 or cx==1) then
              local models={}
              for _,item in ipairs(league.props(field,p,0)) do
                local parts=statue[item.id]
                -- The animated texture defaults to lit. Only add the
                -- blue light for a cleared room, never the shaft beam.
                if parts and (item.id==0 or item.id~=1 and item.active) then
                  models[#models+1]={parts=parts,x=item.x*16,y=0,z=item.z*16,angle=0}
                end
              end
              blocks[#blocks+1]={models=models,x=-(cx+.5)*512,z=-(cy+.5)*512,floor=level}
            end
            local crossing
            if lower and cy==8 then
              -- Skyarrow lower deck runs east-west at z=276.
              crossing={0,1,(276-(cy+.5)*32)*16,352}
            elseif zone.id==326 and cx==13 and cy==16 and index==30 then
              -- Route 4's northbound path spans local x=-128..-16.
              -- The highway deck begins at height 64 above the path.
              crossing={1,0,-72,48}
            end
            local shader
            if lower and zone.id==208 and index==407 then
              ds.towerShader=ds.towerShader or G.newShader("#define TOWER\n"..source)
              shader=ds.towerShader
            elseif crossing then
              ds.underpassShader=ds.underpassShader or G.newShader("#define UNDERPASS\n"..source)
              shader=ds.underpassShader
            else
              ds.unovaShader=ds.unovaShader or G.newShader(source)
              shader=ds.unovaShader
            end
            local canvas=entry and entry.canvas or G.newCanvas(256,256,{dpiscale=1})
            canvas:setFilter("nearest","nearest")
            G.push("all")
            local success,err=pcall(paint,G,shader,canvas,blocks,tilt,crossing)
            G.pop()
            if not success then
              if not entry then canvas:release() end
              error(err)
            end
            entry={index=index,canvas=canvas,cx=cx,cy=cy}
            cache[key]=entry
            budget=budget-1
          end
        end
        if entry then
          entry.stamp=stamp
          if not whole then G.draw(entry.canvas,ax+cx*stride,ay+cy*stride,0,size/8,size/8) end
        end
      end
    end end
    for key,entry in pairs(cache) do
      if entry.stamp~=stamp then entry.canvas:release();cache[key]=nil
      elseif whole and not cold then
        -- Keep a static pin preview on one map style until every cell is ready.
        G.draw(entry.canvas,ax+entry.cx*stride,ay+entry.cy*stride,0,size/8,size/8)
      end
    end
    if not whole or not cold then drawPuzzle(ax,ay,size) end
  end
  if previewMap then
    function view.releaseLand()
      invalidate()
      view.drawLand,view.refreshLand,view.releaseLand=nil,nil,nil
    end
  end
  -- Outdoor zones share a matrix. Draw through its edges using the
  -- same two-canvas budget, without enlarging the current collision grid.
  if not previewMap and not span and not zone.indoor and zone.matrix and not field:room(p)
      and field.mapName and view.width and view.height then
    function view.connectedLand(x,y)
      if not view.drawLand or view.cave or p.map~=map then return end
      local i,j=math.floor((x+origin.x)/32),math.floor((y+origin.y)/32)
      if i<0 or j<0 or i>=zone.matrix.width or j>=zone.matrix.height then return end
      local block,id=field:cell(p,i,j)
      if not block or not id or id==zone.id then return end
      local name=field:mapName(id)
      local other=name and field:zone(name)
      if other and not other.indoor and other.matrix==zone.matrix
          and not (field.supportsRail and field:supportsRail(name)) then
        return "ZONE_"..id
      end
    end
    function view.extendLand(left,top,w,h,size,fx,fy)
      if size<8 or fx<0 or fy<0 or fx>=view.width or fy>=view.height then return left,top end
      local nx=math.floor(w/2-fx*size+.5)
      local ny=math.floor(h/2-fy*size+.5)
      if nx~=left and view.connectedLand(nx>left and -1 or view.width,fy) then left=nx end
      if ny~=top and view.connectedLand(fx,ny>top and -1 or view.height) then top=ny end
      return left,top
    end
  end
  view.indoorLand=zone.indoor
  view.drawLand=function(...)
    local success,err=pcall(draw,...)
    if not success then
      view.drawLand,view.refreshLand=nil,nil
      invalidate()
      ds.mod.log:warn("Unova map fallback: %s",tostring(err))
    end
  end
  view.refreshLand=function()
    local scene=field.scene
    if p.map==map and scene and scene.blocks and scene.map==map and (cold or stage~=puzzleStage() or lower~=lowerDeck() or root~=scene.blocks or season~=scene.season
        or league and statue~=scene.leagueStatueMeshes) then
      view.landRevision=(view.landRevision or 0)+1
      return true
    end
  end
end
