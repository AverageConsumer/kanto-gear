-- A preview never spawns objects. Only transfer stable map-local identity
-- from the atlas to the live field, never an old screen position or sprite.
return function(display,compat,session,assist)
  local Targets=display.walkField.targets
  local T={}
  local function world() return session.game.overworld or session.game.world end

  function T.allowed(id)
    if not assist("area_map") then return false end
    if id==session.mapId then return not display.caveMask() end
    -- Match Cave.active. Individual checklist permissions never lift darkness.
    if session.discoveryPolicy.mode~="spoiler" then
      if display.ds and (display.ds.four or display.ds.generation==5) then
        if display.ds:darkCave(id) then return false end
      elseif display.gen3 then
        local def=display.travelAtlas().maps[id]
        if def and (tonumber(def.cave) or 0)~=0 then return false end
      elseif compat.isGen2() then
        if session.game.data.gen2Maps[id].palette=="PALETTE_DARK" then return false end
      else
        local dark=session.game.data.field and session.game.data.field.darkMaps
        for _,name in ipairs(dark and dark.maps or {}) do if name==id then return false end end
      end
    end
    return display.knownMap(id)
  end

  -- Carry only stable identifiers through a warp. A detached room's
  -- actor is never the object the host will actually talk to.
  function T.pickup(row)
    local ds=display.ds
    if ds and ds.generation==5 and ds.unovaRoute and row and row.kind=="hidden" then
      local e=display.explorer
      local scanned=e and e.scanMapId==row.mapId and e.scanRevealed and e.scanRevealed[row.key]
      if row.remote or row.mapId~=session.mapId or row.done or row.available==false or row.outsideMap
          or not row.itemId or not row.x or not row.y or type(row.id)~="string"
          or row.id:match("^(ZONE_%d+)_hidden_%d+$")~=row.mapId or not T.allowed(row.mapId)
          or not assist("items") or not (assist("hidden_items") or scanned and assist("item_radar") and ds:hasItemfinder()) then return end
      return {mapId=row.mapId,id=row.id,kind=row.kind,itemId=row.itemId,x=row.x,y=row.y,key=row.key}
    end
    local pokemon=ds and ds.generation==5 and row and row.kind=="pokemon" and row.dsGift and row.species
    if not ds or not (ds.four or ds.generation==5 and ds.unovaRoute) or not row or not row.id
        or not pokemon and (row.kind~="item" or not row.itemId or not assist("items"))
        or row.done or row.available==false or row.outsideMap or not row.mapId
        or not T.allowed(row.mapId) then return end
    if ds.generation==5 and row.stepGift then
      if not row.dsGift or row.remote or not assist("gifts") or not ds:unovaGiftTrigger(row) then return end
      return {mapId=row.mapId,id=row.id,kind="item",itemId=row.itemId,script=row.script,stepGift=true,dsGift=true}
    elseif ds.generation==5 and row.dsGift then
      if row.remote or not ds.unovaGiftActor or not ds:unovaGiftActor(row) then return end
    elseif ds.generation==5 and (row.remote or not row.x or not row.y
        or type(row.id)~="string" or not row.id:match("^ZONE_%d+_obj_%d+$")
        or row.id:match("^(ZONE_%d+)_")~=row.mapId) then return end
    if row.dsGift and (not assist("gifts") or not row.actorId or not row.script) then return end
    return {mapId=row.mapId,id=row.id,kind=row.kind,species=row.species,itemId=row.itemId,dsGift=row.dsGift,
      script=row.script,actorId=row.actorId,x=row.x,y=row.y}
  end

  function T.interaction(row)
    if row.kind=="item" then return T.pickup(row) end
    if not T.allowed(row.mapId) then return end
    if row.kind=="person" and row.objectId and row.script and (not row.trainer or assist("trainers")) then
      return {kind="person",mapId=row.mapId,objectId=row.objectId,script=row.script,trainer=row.trainer}
    elseif row.kind=="warp" and row.border and row.toMap and row.anchor then
      return {kind="warp",mapId=row.mapId,border=row.border,toMap=row.toMap,anchor=row.anchor,
        worldX=row.worldX,worldZ=row.worldZ}
    elseif row.kind=="sign" and display.ds and display.ds.generation==5 then
      if row.id and row.script then return {kind="sign",mapId=row.mapId,id=row.id,script=row.script} end
    elseif row.kind=="sign" or row.kind=="inspect" then
      local event=row.event or row
      return {kind=row.kind,mapId=row.mapId,x=event.x,z=event.z,id=event.id}
    end
  end

  function T.startPickup(row)
    local target=T.pickup(row)
    if not target then return end
    local ds=display.ds
    if session.page~="LOCAL" and not display.openHomeApp("explorer") then return end
    if display.explorer.locationPreview then display.clearExplorerSnapshot() end
    display.explorer.selected=nil
    display.beginJourney({id=target.mapId,ds=ds.generation==5 and target.mapId or ds.ids.mapNumber(target.mapId),
      name=row.label,interaction=target},false,display.explorerControls())
  end

  -- Only inspect the cells of the outdoor strip already on screen.
  -- Keep these targets separate from the current area's checklist.
  function T.borderMarkers(model,people,keys)
    local ds,l,v=display.ds,model.walkLayout,model.overview
    if not l or not v.connectedLand or v.cave then return end
    local x0=math.floor((l.innerX-l.left)/l.tileSize)
    local z0=math.floor((l.innerY-l.top)/l.tileSize)
    local x1=math.ceil((l.innerX+l.innerW-l.left)/l.tileSize)-1
    local z1=math.ceil((l.innerY+l.innerH-l.top)/l.tileSize)-1
    if ds.generation~=5 and x0>=0 and z0>=0 and x1<v.width and z1<v.height then return end
    local seen={}
    local function collect(x,z)
      local map=v.connectedLand(x,z)
      if not map or seen[map] then return end
      seen[map]=true
      if ds.generation==5 then
        if not T.allowed(map) then return end
        local name=ds.lifecycle.mapNumber(ds.game,map)
        local field=ds.game.field
        local zone=name and field:zone(name)
        if not zone then return end
        local probe=ds:unovaProbe(name)
        local function add(kind,px,py,obj,sprite)
          local u,w=px-ds.origin.x,py-ds.origin.y
          if u<x0 or u>x1 or w<z0 or w>z1 or v.connectedLand(u,w)~=map then return end
          people[#people+1]={kind=kind,border=map,mapId=map,x=u,y=w,script=obj.script,
            id=kind=="sign" and obj.id or nil,objectId=obj.id,trainer=obj.trainer,
            source=sprite and {sprite=sprite,facing=obj.dir}}
          keys[#keys+1]=table.concat({map,kind,obj.id,obj.script,u,w,tostring(sprite),tostring(obj.dir)},":")
        end
        for _,sign in ipairs(zone.signs or {}) do
          local px,py=ds:unovaSign(probe,sign)
          if px then add("sign",px,py,sign) end
        end
        for _,obj in ipairs(field:actors(probe)) do
          local px,py,sprite,rock=Targets.unovaActor(ds,probe,zone,obj)
          if px and not rock and obj.id and (not obj.trainer or assist("trainers")) then
            add("person",px,py,obj,sprite)
          end
        end
        return
      end
      local id=ds.ids.map(map)
      if not id or not T.allowed(id) then return end
      local world=ds.game.world
      local function onStrip(o)
        local u,w=o.x-ds.origin.x,o.z-ds.origin.y
        return u>=x0 and u<=x1 and w>=z0 and w<=z1 and v.connectedLand(u,w)==map
      end
      for _,event in ipairs(ds.game.events:mapData(map).background or {}) do
        if event.kind==1 and event.id<8800 and onStrip(event) then
          people[#people+1]={kind="sign",border=map,mapId=id,event=event,
            x=event.x-ds.origin.x,y=event.z-ds.origin.y}
          keys[#keys+1]=table.concat({id,"sign",event.id,event.x,event.z},":")
        end
      end
      for _,door in ipairs(world:warps(map)) do
        if onStrip(door) and door.map~=map and ds.maps[door.map] and door.anchor~=256
            and world:warps(door.map)[door.anchor+1] and world:leadsOut(map,door.x,door.z) then
          people[#people+1]={kind="warp",border=map,mapId=id,toMap=door.map,anchor=door.anchor,
            x=door.x-ds.origin.x,y=door.z-ds.origin.y,worldX=door.x,worldZ=door.z}
          keys[#keys+1]=table.concat({id,"door",door.x,door.z,door.map,door.anchor},":")
        end
      end
      for _,o in ipairs(world:objects(map)) do
        local u,w=o.x-ds.origin.x,o.z-ds.origin.y
        if onStrip(o) and o.id and o.script and o.script>0 and not o.passable
            and (not o.trainer or assist("trainers")) and (not o.item or assist("items")) then
          local sprite=assist("berries") and ds:treeSprite(map,o) or o.sprite
          local m={kind=o.item and "item" or "person",state="open",border=map,mapId=id,
            x=u,y=w,objectId=o.id,script=o.script,trainer=o.trainer,source={sprite=sprite,facing=o.dir}}
          if o.item then
            m.id=id.."_obj_"..o.id
            m.itemId=ds.records.name(ds.game,"item",o.item)
          end
          people[#people+1]=m
          keys[#keys+1]=table.concat({id,o.id,u,w,o.script,tostring(sprite),tostring(o.dir),tostring(o.item)},":")
        end
      end
    end
    collect(x0,z0)
    collect(x1,z0)
    collect(x0,z1)
    collect(x1,z1)
  end

  local function events(id,def)
    if display.gen3 then
      local bundle=display.gen3.Space.bundle
      return bundle and bundle.events and bundle.events[id] or def
    end
    return def
  end

  local function visible(id,obj)
    if obj.removed or obj.invisible or obj.runtime then return false end
    if display.gen3 then
      local flag=obj.flag or obj.flagId
      return not flag or flag==0 or flag==65535
        or not display.gen3.Flags.getFlag(display.gen3:flagStore(),nil,flag)
    elseif compat.isGen2() then
      local w=world()
      return w.events and w.events:objectVisible(obj.eventFlag) and w:objectTimeVisible(obj)
    end
    return require("src.world.OverworldController").objectVisible(session.game.save,id,obj)
  end

  local function isTrainer(obj)
    if obj.trainerClass or obj.trainer or (obj.trainerType or 0)~=0 or compat.isGen2() and obj.type==2 then return true end
    if display.gen3 and obj.scriptKey then
      local scripts=display.gen3.Space.bundle.scripts
      for _,cmd in ipairs(scripts[obj.scriptKey] or {}) do
        if cmd.op=="trainerbattle" then return true end
      end
    end
    return false
  end

  local function kind(obj,ball)
    if obj.item or obj.sprite=="SPRITE_POKE_BALL" or ball and obj.graphicsId==ball
        or compat.isGen2() and obj.type==1 then
      if assist("items") then return "item" end
      return
    end
    if not assist("trainers") and isTrainer(obj) then return end
    if display.gen3 then
      local gfx=display.gen3.FieldMoves.GFX_IDS
      if not obj.scriptKey or not obj.graphicsId or obj.graphicsId==gfx.CUT_TREE
          or obj.graphicsId==gfx.PUSHABLE_BOULDER or obj.graphicsId==gfx.ROCK_SMASH_ROCK then return end
    elseif type(obj.sprite)~="string" or obj.sprite:find("BOULDER") or obj.sprite:find("ROCK") then return end
    return "person"
  end

  local function actor(id,key)
    if id~=session.mapId then return end
    if display.gen3Field then
      local objs=display.gen3Field.Objects
      if objs._mapId==id then return objs.find(key) end
    else
      for _,npc in ipairs(world().npcs or {}) do if npc.id==key then return npc end end
    end
  end

  local function signs(id,def)
    if def and def.bgEvents then return def.bgEvents end
    local data=events(id,def)
    return data and (data.bgEvents or data.signs) or {}
  end

  local function readableSign(s)
    return (not s.kind or s.kind<=4) and (not display.gen3 or s.type=="sign")
      and (s.scriptKey or s.text)
  end

  function T.markers(atlas,id)
    local def=atlas.maps[id]
    local data=events(id,def)
    local out={}
    local ball=display.gen3 and require("src.core.game3.constants").of(display.gen3.profile.id)
      :id("event_objects","OBJ_EVENT_GFX_ITEM_BALL")
    for _,e in ipairs(atlas.exits[id] or {}) do
      if e.warp then
        out[#out+1]={kind="warp",x=e.warp.x,y=e.warp.y,to=e.to}
      end
    end
    for _,sign in ipairs(signs(id,def)) do
      if sign.x and sign.y and readableSign(sign) then
        out[#out+1]={kind="sign",x=sign.x,y=sign.y,script=sign.scriptKey or sign.text}
      end
    end
    for _,obj in ipairs(data.objects or data.objectEvents or {}) do
      local what=kind(obj,ball)
      local key=display.gen3 and obj.localId or obj.index and id.."_obj_"..obj.index
      if what and key and obj.x and obj.y and visible(id,obj) then
        local npc=actor(id,key)
        if id~=session.mapId or npc and Targets.visible(npc) then
          local x,y=obj.x,obj.y
          if npc then x,y=npc.cellX,npc.cellY end
          local sprite={id=key,graphicsId=obj.graphicsId,spriteId=obj.sprite,palette=obj.palette,
            facing=npc and npc.facing or "down"}
          out[#out+1]={kind=what,x=x,y=y,key=key,script=obj.scriptKey or obj.text,
            actor=sprite,trainer=isTrainer(obj)}
        end
      end
    end
    return out
  end

  local delta={up={0,-1,2},down={0,1,1},left={-1,0,3},right={1,0,4}}
  -- Gen 2 World.interactTile's standard furniture scripts. These are
  -- collision types, not map coordinates or hidden object locations.
  local furniture={[0x91]=true,[0x93]=true,[0x94]=true,[0x95]=true,
    [0x96]=true,[0x97]=true,[0x9d]=true,[0x9f]=true}
  local function tileScript(x,y,dir,level)
    local map=world().map
    if display.gen3Field then
      local C=display.gen3Field.Collision
      local behavior=C.behavior(x,y)
      if behavior==nil then return require("src.core.game3.scripting.collision_std").scriptFor(C.cell(x,y)) end
      local layout=C._mapDef and C._mapDef.midLayout
      return require("src.core.game3.scripting.interaction_scripts").scriptFor(behavior,dir,
        not level or not layout or layout:elevAt(x,y)==level)
    elseif compat.isGen2() then
      local coll=map.cellCollision and map:cellCollision(x,y)
      if furniture[coll] then return coll end
    else
      local data=session.game.data
      local extras=data.field and data.field.hiddenExtras
      for _,pc in ipairs(extras and extras.pcTiles and extras.pcTiles[map.id] or {}) do
        if pc.x==x and pc.y==y and (not dir or not pc.facing or pc.facing==dir) then return pc end
      end
      if not dir or dir=="up" then
        for _,statue in ipairs(extras and extras.gymStatues and extras.gymStatues[map.id] or {}) do
          if statue.x==x and statue.y==y then return statue end
        end
        local shelves=require("src.world.FieldDefaults").field(data,"bookshelves")
        local tiles=shelves and map.def and shelves[map.def.tileset]
        if tiles and map.cellTile then return tiles[map:cellTile(x,y)] end
      end
    end
  end

  local function eventAt(x,y)
    local map=world().map
    if not display.gen3 and not compat.isGen2() and map.signAtCell then return map:signAtCell(x,y) end
    local maps=session.game.data.maps
    local def=display.gen3 and maps and maps[session.mapId] or map.def
    for _,s in ipairs(signs(session.mapId,def)) do
      if s.x==x and s.y==y then return s end
    end
  end

  function T.readableAt(x,y)
    local w=world()
    if not w or not w.map or w.map.id~=session.mapId then return end
    local s=eventAt(x,y)
    if s then
      local script=readableSign(s)
      if script then return {kind="sign",x=x,y=y,script=script} end
      return -- Hidden pickups and other events are not signs.
    end
    local script=tileScript(x,y,display.gen3 and "up" or nil)
    if script then return {kind="tile",x=x,y=y,script=script} end
  end

  local function readableFrom(point,dir,p)
    local x,y=point.x,point.y
    local level
    if p and display.gen3Field then
      local def=display.gen3Field.Collision._mapDef
      local layout=def and def.midLayout
      level=layout and layout:elevAt(p.cellX,p.cellY) or 0
      if level==0 then level=p.elevation or 0 end
    end
    local s=eventAt(x,y)
    if point.kind=="tile" then
      return not s and tileScript(x,y,dir,level)==point.script
    end
    if s and readableSign(s)==point.script then
      if display.gen3 then
        return require("src.core.game3.scripting.interaction_scripts").backgroundMatches(s,x,y,level or s.elevation,delta[dir][3])
      end
      return not s.kind or s.kind==0 or s.kind==({up=1,down=2,left=4,right=3})[dir]
    end
  end

  function T.person(point)
    if point.kind=="item" and not assist("items") or point.trainer and not assist("trainers") then return end
    local npc=actor(session.mapId,point.key)
    if not npc or not Targets.visible(npc) then return end
    local d=npc.def or {}
    if point.script and (d.scriptKey or d.text)~=point.script then return end
    return Targets.current(world(),{npc=npc,x=npc.cellX,y=npc.cellY})
  end

  function T.goals(point,o)
    local goals={}
    local function add(x,y,dir)
      if x<0 or y<0 or x>=o.width or y>=o.height then return end
      goals[y*o.width+x]={x=x,y=y,cost=0,dir=dir}
      goals.minimum=0
    end
    if point.key then
      local person=T.person(point)
      if not person then return goals,"MISSING" end
      for cell,dir in pairs(Targets.talkCells(world(),o,person)) do
        add(cell%o.width,math.floor(cell/o.width),dir)
      end
    elseif point.kind=="sign" or point.kind=="tile" then
      for dir,d in pairs(delta) do
        if readableFrom(point,dir) then add(point.x-d[1],point.y-d[2],dir) end
      end
    else add(point.x,point.y) end
    return goals
  end

  function T.ready(point,p,g,o)
    if point.key then
      local current=T.person(point)
      if not current then return "missing" end
      if Targets.waitForStep(current) then return "wait" end
      if not Targets.present(world(),current)
          or Targets.talkCells(world(),o,current)[p.cellY*o.width+p.cellX]~=g.dir then return "replan" end
    elseif point.kind=="sign" or point.kind=="tile" then
      local d=delta[g.dir]
      if not d or p.cellX+d[1]~=point.x or p.cellY+d[2]~=point.y then return "missing" end
      local occupied
      if display.gen3Field then occupied=display.gen3Field.Objects.at(point.x,point.y)
      else occupied=world():npcAtCell(point.x,point.y) end
      if occupied or not readableFrom(point,g.dir,p) then return "missing" end
    end
    return "ready"
  end
  return T
end
