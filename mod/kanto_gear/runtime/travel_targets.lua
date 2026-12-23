-- A preview never spawns objects. Only transfer stable map-local identity
-- from the atlas to the live field, never an old screen position or sprite.
return function(display,compat,session,assist,mod)
  local Targets=display.walkField.targets
  local T={}
  local function world() return session.game.overworld or session.game.world end

  function T.allowed(id)
    if not assist("area_map") then return false end
    if id==session.mapId then return not display.caveMask() end
    if display.discoveryMode()~="spoiler" then
      if display.gen3 then
        local def=display.travelAtlas().maps[id]
        if def and (tonumber(def.cave) or 0)~=0 then return false end
      elseif compat.isGen2() then
        if session.game.data.gen2Maps[id].palette=="PALETTE_DARK" then return false end
      else
        local dark=session.game.data.field and session.game.data.field.darkMaps
        for _,name in ipairs(dark and dark.maps or {}) do if name==id then return false end end
      end
    end
    if assist("unvisited_maps") then return true end
    local visits=mod.save:get("achievement_visits",{})
    local save=session.game.save
    return type(visits)=="table" and visits[id]==true
      or save and save.visited and save.visited[id]==true or false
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
    local data=events(id,def)
    return data.bgEvents or data.signs or {}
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
      if sign.x and sign.y and (not sign.kind or sign.kind<=4)
          and (not display.gen3 or sign.type=="sign") and (sign.scriptKey or sign.text) then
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
  local function signAt(point,dir,level)
    local id=session.mapId
    local def=(compat.isGen2() and session.game.data.gen2Maps or session.game.data.maps)[id]
    for _,s in ipairs(signs(id,def)) do
      if s.x==point.x and s.y==point.y and (s.scriptKey or s.text)==point.script then
        if display.gen3 then
          return require("src.core.game3.scripting.interaction_scripts").backgroundMatches(s,s.x,s.y,level or s.elevation,delta[dir][3])
        end
        return not s.kind or s.kind==0 or s.kind==({up=1,down=2,left=4,right=3})[dir]
      end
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
    elseif point.kind=="sign" then
      for dir,d in pairs(delta) do
        if signAt(point,dir) then add(point.x-d[1],point.y-d[2],dir) end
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
    elseif point.kind=="sign" then
      local occupied
      if display.gen3Field then occupied=display.gen3Field.Objects.at(point.x,point.y)
      else occupied=world():npcAtCell(point.x,point.y) end
      if occupied or not signAt(point,g.dir,p.currentElevation) then return "missing" end
    end
    return "ready"
  end
  return T
end
