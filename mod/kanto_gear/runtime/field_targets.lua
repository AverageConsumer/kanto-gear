-- Read live field objects without adding them to the discovery checklists.
-- Only ordinary input is allowed to start a conversation or change maps.
return function(compat, display, session)
  local Targets = {}
  local directions = { {"up",0,-1}, {"down",0,1}, {"left",-1,0}, {"right",1,0} }
  local lastCells = setmetatable({}, {__mode="k"})

  local function visible(actor)
    return actor and not actor.foreignMap and actor.visible ~= false
      and not actor.hidden and not actor.invisible and not actor.removed
  end

  Targets.visible = visible

  -- Project a live or detached actor through the same visibility rules.
  function Targets.unovaActor(ds,p,zone,obj)
    if not obj.script or obj.script<=0 or obj.passable then return end
    local game,px,py=ds.game,obj.x,obj.y
    local sprite,boulder,talk
    -- Story actors can inherit their model from the zone. Skip
    -- hidden actors, items and scenery already handled by the guide.
    local original = zone and zone.actors and zone.actors[obj.id]
    sprite = obj.look or obj.model or original and original.model
    if obj.rail then
      local rails=ds.unovaRails
      if rails and rails.spot then px,py=rails.spot(game.field,p,obj.x,obj.y,obj.rail)
      else px=nil end
    end
    if obj.script==10000 and (obj.model==8195 or obj.model==8197) and not obj.rail then
      boulder=game.field.solids and game.field.solids[obj.model]
    end
    -- Opelucid stores its version-specific leader in a textureless slot.
    local leader=p.map=="zone:121" and obj.id==4 and obj.script==1 and obj.model==162
    if leader then sprite=game.version=="white" and 92 or 180 end
    -- The castle dragons use event billboards instead of actor textures.
    -- The player's dragon is actor 4 in either edition.
    local dragon=p.map=="zone:278" and (obj.id==4 and obj.script==8 and obj.model==163
      or obj.id==5 and obj.script==7 and obj.model==162)
    if dragon then
      sprite=(obj.id==4)==(game.version=="black") and "RESHIRAM" or "ZEKROM"
    end
    talk = px and py and not obj.hidden and obj.kind~="stone"
      and obj.kind~="gift" and (obj.script<7000 or obj.script>7305)
      and sprite and (boulder or obj.look or leader or dragon or (obj.texture or 0)>0)
    if talk then return px,py,sprite,boulder end
  end

  local function field()
    return session.game.overworld or session.game.world
  end

  local function appearance(npc,id)
    local def = npc.def or {}
    local sprite = npc.spriteId or npc.spriteDef and npc.spriteDef.id or def.sprite
    if not sprite and not npc.graphicsId then return end
    return {id=id, spriteId=sprite, palette=def.palette, graphicsId=npc.graphicsId, facing=npc.facing}
  end

  local function neighborMarkers(world,overview,people,keys)
    if not overview.neighbors or overview.cave then return end
    local ball
    if display.gen3 then
      ball = require("src.core.game3.constants").of(display.gen3.profile.id):id("event_objects","OBJ_EVENT_GFX_ITEM_BALL")
    end
    local function collect(npc,n)
      local id = npc.localId or npc.id
      local actor = appearance(npc,id)
      if not actor then return end
      local x,y = n.x+npc.cellX,n.y+npc.cellY
      local item = actor.spriteId=="SPRITE_POKE_BALL" or ball and actor.graphicsId==ball
      local ready=not item and display.neighborTrainer and display.neighborTrainer(n,id,npc.def and npc.def.index)
      people[#people+1] = {kind=item and "item" or "person", state="open", actor=actor,
        neighbor=n, battleReady=ready, x=x, y=y}
      keys[#keys+1] = table.concat({n.id,tostring(id),x,y,tostring(actor.facing),
        tostring(actor.graphicsId or actor.spriteId),ready and "!" or ""},":")
    end
    for _,n in ipairs(overview.neighbors) do display.connections.actors(world,n,collect) end
  end

  function display.refreshPeople(model, now)
    if not model.mapFull or not (model.mapSnapshot or model.compact) or model.overview.disabled
        or model.overview.mapId ~= session.mapId or model.peopleAt and now < model.peopleAt then return false end
    local world, adapter = field(), display.gen3Field
    if not world or not world.map or world.map.id ~= session.mapId then return false end
    model.peopleAt = now + .15
    if not model.baseMarkers then
      model.baseMarkers, model.baseKey = model.markers, model.mapCacheKey
      model.taken, model.known, model.peopleAtCell, model.groups = {}, {}, {}, {}
      for i, m in ipairs(model.markers) do
        local cell = m.y*model.overview.width+m.x
        if m.kind == "trainer" or m.gift then
          local a = m.actor
          -- Several battles can share one actor (e.g. the Winstrates).
          -- A passerby on that actor's old tile must not inherit the badge.
          local group = a and (model.known[a.index] or model.known[a.id]) or {}
          if not group.entry or m.battleReady then group.entry = m end
          model.groups[i] = group
          if not a or not (a.index or a.id) then model.peopleAtCell[cell] = group end
          if a and a.index then model.known[a.index] = group end
          if a and a.id then model.known[a.id] = group end
        elseif m.kind ~= "warp" then
          model.taken[cell] = true
        end
      end
    end
    local people, keys, replaced, partner = {}, {}, {}, nil
    local function previousCell(npc,x,y)
      -- Keep the previous displayed cell briefly tappable across map redraws.
      local last = lastCells[npc]
      if not last or last.x~=x or last.y~=y or last.mapId~=session.mapId then
        local cell = {x=x, y=y, mapId=session.mapId}
        if last and last.mapId==session.mapId and now-last.seen<.35
            and math.abs(last.x-x)+math.abs(last.y-y)==1 then
          cell.previous = {x=last.x,y=last.y,expires=now+.18}
        end
        lastCells[npc],last = cell,cell
      end
      last.seen = now
      return last.previous
    end
    local function collect(npc, id)
      if not visible(npc) then return end
      local x,y = npc.cellX,npc.cellY
      local def = npc.def or {}
      local actor = appearance(npc,id)
      if not x or not y or x < 0 or y < 0 or x >= model.overview.width or y >= model.overview.height
          or model.taken[y*model.overview.width+x] or not actor then return end
      -- A live person owns the tap on the walking map, even when the guide
      -- also lists them as a trainer or gift. The guide keeps its snapshot.
      local group = model.known[id] or model.known[def.index] or model.peopleAtCell[y*model.overview.width+x]
      local entry = group and group.entry
      if group then replaced[group] = true end
      local ready=entry and entry.kind=="trainer" and entry.battleReady
      people[#people+1] = {kind="person", state=entry and entry.state or "open",
        actor=actor, npc=npc, battleReady=ready, x=x, y=y, previous=previousCell(npc,x,y)}
      keys[#keys+1] = table.concat({tostring(id),tostring(npc),x,y,tostring(npc.facing),
        tostring(npc.graphicsId or actor.spriteId),ready and "!" or ""},":")
    end
    local ds = display.ds
    if ds and (ds.four or ds.unovaRoute) and ds.origin and ds.origin.mapId == session.mapId then
      local game = ds.game
      local p = game.player
      -- DSWorldAPI keys the guide by map and object ID. Follow the live
      -- instance in walking mode, even after it leaves its original tile.
      local prefix=session.mapId.."_obj_"
      for i,m in ipairs(model.baseMarkers) do
        if (m.kind=="trainer" or m.gift) and m.actor and type(m.actor.id)=="string"
            and m.actor.id:sub(1,#prefix)==prefix then replaced[model.groups[i]]=true end
      end
      local objects = ds.four and game.world:objects(p.map) or game.field:actors(p)
      local zone = not ds.four and game.field:zone(p.map)
      if not ds.four and ds.filledRocks then
        for _,rock in ipairs(ds:filledRocks(session.mapId) or {}) do
          people[#people+1]=rock
          keys[#keys+1]="filled:"..rock.x..":"..rock.y
        end
      end
      for _,obj in ipairs(objects) do
        local talk = obj.script and obj.script > 0 and not obj.passable
        local sprite, boulder = obj.sprite
        local px,py=obj.x,ds.four and obj.z or obj.y
        local crystal=not ds.four and obj.kind=="stone" and obj.stone~=nil and not obj.hidden
        if crystal then
          talk=true
        elseif talk and ds.four then
          talk = game.world:level(p.map,obj,p.y)
        elseif talk then
          px,py,sprite,boulder=Targets.unovaActor(ds,p,zone,obj)
          talk=px and py
        end
        if talk then
          local x,y = px-ds.origin.x,py-ds.origin.y
          local cell = y*model.overview.width+x
          if x>=0 and y>=0 and x<model.overview.width and y<model.overview.height
              and not model.taken[cell] and not model.peopleAtCell[cell] then
            local group=model.known[prefix..tostring(obj.id)]
            local entry=group and group.entry
            if group then replaced[group]=true end
            local ready=entry and entry.kind=="trainer" and entry.battleReady
            local state=entry and entry.state or "open"
            people[#people+1] = {kind="person",state=state,npc=obj,script=obj.script,x=x,y=y,battleReady=ready,
              crystal=crystal,boulder=boulder,previous=not crystal and not boulder and previousCell(obj,x,y),source={sprite=sprite,facing=obj.dir}}
            -- Game5 rebuilds moved actor records on every read.
            local identity = ds.four and tostring(obj) or tostring(obj.kind)
            keys[#keys+1] = table.concat({tostring(obj.id),identity,obj.script,x,y,tostring(sprite),tostring(obj.dir),state,ready and "!" or ""},":")
          end
        end
      end
      -- A Castelia walker only accepts A while stopped beside the
      -- player. Passing background pedestrians must not intercept taps.
      local street=not ds.four and game.field.street
      if street and street.id==game.field.activeStreet and p.map==game.field:mapName(street.id) then
        for i,a in ipairs(street.slots or {}) do
          if a.active and a.script and math.abs(a.x-p.x)+math.abs(a.y-p.y)==1 then
            local x,y=a.x-ds.origin.x,a.y-ds.origin.y
            people[#people+1]={kind="person",state="open",npc=a,script=a.script,streetSlot=i,
              x=x,y=y,source={sprite=a.model,facing=a.dir}}
            keys[#keys+1]=table.concat({"street",i,a.id,a.script,x,y,a.model,a.dir},":")
          end
        end
      end
      partner = ds.mapPartner and ds:mapPartner()
      if partner then
        local art = partner.source
        people[#people+1] = partner
        keys[#keys+1] = table.concat({"partner",tostring(partner.partner),tostring(partner.lead),
          partner.x,partner.y,art.sprite,art.facing,tostring(art.shiny)},":")
      end
      if display.travelTargets and display.travelTargets.borderMarkers then
        display.travelTargets.borderMarkers(model,people,keys)
      end
    elseif adapter then
      local objects = adapter.Objects
      if objects._mapId == session.mapId then
        for _,id in ipairs(objects.listActive()) do collect(objects.find(id),id) end
      end
    else
      for _,npc in ipairs(world.npcs or {}) do collect(npc,npc.id) end
    end
    neighborMarkers(world,model.overview,people,keys)
    local key = table.concat(keys,"/")
    if key == model.peopleKey and model.peopleNeighbors == model.overview.neighbors then return false end
    model.peopleNeighbors = model.overview.neighbors
    local markers = {}
    for i,m in ipairs(model.baseMarkers) do if not replaced[model.groups[i]] then markers[#markers+1] = m end end
    for _,m in ipairs(people) do markers[#markers+1] = m end
    model.markers, model.peopleKey, model.partner = markers, key, partner
    model.mapCacheKey = (model.baseKey or "") .. "|" .. key
    return true
  end

  local function counter(world,x,y)
    if display.gen3Field then
      local C = display.gen3Field.Collision
      return C.cell and require("src.core.game3.scripting.collision_std").isCounter(C.cell(x,y))
    end
    if compat.isGen2() then
      return require("src.world.gen2.Permissions").isCounter(world.map:cellCollision(x,y))
    end
    return world.map.isCounterCell and world.map:isCounterCell(x,y)
  end

  -- Track the original object, never whichever actor occupies its old cell.
  -- A moving object reserves its landing before the sprite reaches it.
  function Targets.current(world, person)
    local npc = person.npc
    if not visible(npc) then return end
    local x,y = npc.cellX,npc.cellY
    if npc.moving and npc.targetX and npc.targetY then x,y=npc.targetX,npc.targetY end
    if display.gen3Field then
      local objects = display.gen3Field.Objects
      if objects._mapId ~= session.mapId or objects.at(x,y) ~= npc then return end
    elseif world:npcAtCell(npc.cellX,npc.cellY) ~= npc then return end
    if x==person.x and y==person.y then return person end
    return {npc=npc,x=x,y=y}
  end

  function Targets.waitForStep(person)
    local npc = person.npc
    if not display.gen3Field then
      return npc.moving and (npc.cellX~=person.x or npc.cellY~=person.y)
    end
    -- Game3 updates objects BEFORE resolving A. Objects.at already addresses
    -- the reserved cell during a step, even for continuously animated NPCs.
    -- Skip the tick on which the actor can reserve a different cell.
    if npc.moving then
      return npc.stepFrames and npc.progress and npc.progress+1>=npc.stepFrames
    end
    return npc.movement=="WALK" and npc.idleTimer==1 and not npc.frozen and not npc.scriptBusy
  end

  function Targets.present(world,person)
    return Targets.current(world,person)==person
      and (display.gen3Field or world:npcAtCell(person.x,person.y)==person.npc)
  end

  -- Breadth-first search stops at the closest cell from which A will
  -- address this particular person, including across a service counter.
  function Targets.talkCells(world, o, person)
    local goals = {}
    local function inside(x,y) return x>=0 and y>=0 and x<o.width and y<o.height end
    for _,d in ipairs(directions) do
      local x,y = person.x-d[2], person.y-d[3]
      if inside(x,y) and counter(world,x,y) then x,y = x-d[2], y-d[3] end
      if inside(x,y) then goals[y*o.width+x] = d[1] end
    end
    return goals
  end

  -- Some warps fire on arrival. Others require a direction from the mat,
  -- or (animated GBA doors) an upward press from the pavement below it.
  function Targets.transition(world,x,y,preview)
    if display.ds then return end
    local map = world.map
    if display.gen3Field then
      local C = display.gen3Field.Collision
      if not C.warpAt(x,y) then return end
      local behavior = C.behavior(x,y)
      local dir = C.arrowWarpDir and C.arrowWarpDir(behavior)
        or C.stairWarpDir and C.stairWarpDir(behavior)
      if dir then return dir end
      -- Escalators trigger by stepping onto them, not from a mat.
      if C.isEscalator and C.isEscalator(behavior) then return nil,nil,true end
      if preview then return end
      if C.isDoorWarp and C.isDoorWarp(display.sourceGame,x,y) then return "up",true end
      if C.isExitWarp and C.isExitWarp(display.sourceGame,x,y) then return "down" end
    elseif map:warpAtCell(x,y) then
      if compat.isGen2() then
        return require("src.world.gen2.Permissions").carpetDirection(map:cellCollision(x,y))
      elseif map.isWarpTileCell and not map:isWarpTileCell(x,y) then
        local Warp = require("src.world.Warp")
        local data = session.game.data.field
        for _,d in ipairs(directions) do
          if Warp.extraCheck(map,data and data.warpCarpets,x,y,d[1]) then return d[1] end
        end
      end
    end
  end
  function display.exitDirection(id,x,y)
    local world=field()
    if world and world.map and world.map.id==id then return Targets.transition(world,x,y,true) end
  end
  return Targets
end
