return function(DS)
  local NOWHERE = { EVERYWHERE = true, NOTHING = true, UNDERGROUND = true }
  local LASTS = 600

  function DS:readMap(id, detailRequested)
    local ok, view = pcall(self.mod.world.mapOverview, self.mod.world, id, { taken = true, detail = not id or detailRequested == true })
    if not ok or type(view) ~= "table" or not view.rows then return nil end
    local x0, y0 = view.x0 or 0, view.y0 or 0
    local left, top = x0 - (view.originX or 0), y0 - (view.originY or 0)
    local rows, markers, present = {}, {}, {}
    local detail = view.detailRows and {}
    if detail then for y = top + 1, view.height do detail[#detail + 1] = view.detailRows[y]:sub(left + 1) end end
    for y = top + 1, view.height do rows[#rows + 1] = view.rows[y]:sub(left + 1) end
    for _, marker in ipairs(view.markers or {}) do
      local row = { kind = marker.kind, x = marker.x - x0, y = marker.y - y0, defeated = marker.defeated,
        taken = marker.taken == true, id = marker.id, trainerId = marker.trainerId, item = marker.item,
        count = marker.count, name = marker.name, facing = marker.facing, sprite = marker.sprite }
      markers[#markers + 1] = row
      if not row.taken then present[#present + 1] = row end
    end
    return { mapId = view.mapId, width = view.width - left, height = view.height - top, rows = rows, detailRows = detail,
      markers = present }, markers, x0, y0
  end

  function DS:noteMarkers(id, markers)
    local done = 0
    for _, marker in ipairs(markers) do if marker.defeated or marker.taken then done = done + 1 end end
    local before = self.readings[id]
    if not before or before.done ~= done or #before.rows ~= #markers then
      self.progressKey = (self.progressKey or 0) + 1
    end
    self.readings[id] = { rows = markers, done = done, at = love.timer.getTime() }
  end

  function DS:reading(id)
    local kept = self.readings[id]
    if kept and (id == self.world.map.id or love.timer.getTime() - kept.at < LASTS) then return kept.rows end
    local _, markers = self:readMap(id)
    self.readings[id] = { rows = markers or {}, done = 0, at = love.timer.getTime() }
    for _, marker in ipairs(markers or {}) do
      if marker.defeated or marker.taken then self.readings[id].done = self.readings[id].done + 1 end
    end
    return self.readings[id].rows
  end

  function DS:hasReadings(maps)
    for _, id in ipairs(maps or {}) do if not self.readings[id] then return false end end
    return true
  end

  -- Warm at most one map per background slice, never from the widget draw.
  function DS:prepareStampGroup(maps)
    for _, id in ipairs(maps) do
      if not self.readings[id] then
        self:reading(id)
        break
      end
    end
    return self:hasReadings(maps)
  end

  -- HeartGold/SoulSilver field scripts. The actor and local script must
  -- agree. One-off offers use script receipts. Repeatable prizes are
  -- optional caught-species goals, independent of where they were caught.
  -- Each location starts with its actor id and script id.
  local offers = {
    [101]={0,1,{loan=7,level=20,variable=16660}},
    [106]={1,2,{trade=11,flag=357,contact=33,days={[2]=true,[5]=true,[7]=true}}},
    [138]={0,1,{trade=5,flag=358,contact=38,requires=194,any=true}},
    [157]={4,3,{egg=175,flag=112}},
    [158]={8,5,{egg=179,flag=345,optional=true},{egg=194,flag=346,optional=true},
      {egg=218,flag=347,optional=true}},
    [162]={1,2,{trade=0,flag=113}},
    [195]={2,4,{trade=1,flag=141,blocked=2409}},
    [203]={0,1,{species=133,flag=149,level=5}},
    [228]={0,1,{trade=2,flag=190}},
    [232]={0,1,{loan=6,level=20,flag=191}},
    [236]={4,3,{species=72,level=15,rescue=true,optional=true}},
    [252]={1,1,{species=236,flag=268,level=10}},
    [288]={0,1,{species=147,flag=220,requires=218,level=15}},
    [290]={0,1,{trade=3,flag=208,female=true}},
    [400]={4,8,{trade=10,flag=354}},
    [402]={2,5,{species=252,flag=375,level=5,choice=true},
      {species=255,flag=375,level=5,choice=true},{species=258,flag=375,level=5,choice=true},
      {trade=12,flag=359,requires=375}},
    [467]={4,7,{trade=8,flag=289}},
    [475]={6,2,{trade=9,flag=307}},
    [489]={4,6,{trade=8,flag=289}},
    [536]={2,5,{species=63,coins=200},{species=23,silver=27,coins=700},{species=147,coins=2100}},
  }

  local function hasPartner(self,p,number,female)
    for _,mon in ipairs(p.party) do
      if not mon.egg and (not number or mon.species==number) then
        if not female or require("src.core.game4.battle.Roster").mon(self.game.cart,mon).gender==1 then return true end
      end
    end
    return false
  end

  -- Map -> actor, script, item, receipt flag. Only permanent key items
  -- whose scripts check ownership omit the flag. Keep time-limited and
  -- story battle bonuses optional for the stamp album.
  local rewards = {
    [29]={{7,2,92,290,battle=true,optional=true}},
    [33]={{10,4,248,216,day=2}},
    [36]={{0,1,332,110},{1,2,239,116,badge=0,requires=112},{14,6,245,217,day=5}},
    [40]={{0,9,425},{6,2,238,177,day=4}},
    [41]={{3,2,242,165,day=0}},
    [50]={{2,3,412,302}},
    [67]={{3,5,243,243}},
    [84]={{0,1,471,163}},
    [89]={{8,7,237,212,day=6}},
    [94]={{4,2,244,215,day=1}},
    [96]={{7,1,217,270}},
    [117]={{4,12,420,128,optional=true}},
    [123]={{0,1,240,223}},
    [127]={{0,1,468,109}},
    [156]={{3,3,397,118,battle=true,optional=true}},
    [169]={{4,2,445,117},{6,3,494,372,count=2}},
    [171]={{1,1,339,131}},
    [181]={{0,1,221,122}},
    [182]={{0,1,450,137}},
    [214]={{1,2,410,171,requires=170}},
    [215]={{0,1,434,256,requires=170}},
    [230]={{0,1,446,189}},
    [233]={{0,1,464,185,var=16549,value=1}},
    [294]={{0,1,337,199}},
    [322]={{0,1,364,233,friendship=150}},
    [362]={{0,1,50,248},{3,3,479,764,requires=281}},
    [405]={{0,1,480,135,alternate=3,bring=479}},
    [88]={{9,6,241,213,day=3},{3,2,478,201,battle=true,optional=true}},
    [143]={{0,1,216,108,requires=201,bring=478}},
    [38]={{7,9,271,progress=16535,ready={[2]=true},received={[3]=true}}},
    -- Kenya's letter and the gate guard can be completed in either order
    -- when the first reward could not fit in the bag.
    [35]={{2,2,371,progress=16660,ready={[2]=true,[4]=true},received={[3]=true,[5]=true},letter=true}},
    [101]={{0,1,45,progress=16660,ready={[2]=true,[3]=true},received={[4]=true,[5]=true}}},
    [378]={{4,10,502,badge=15}},
    [380]={{0,1,247,344,night=true}},
    [399]={{0,1,356,303}},
    [402]={{1,2,252,304}},
    [417]={{0,1,92,308}},
    [418]={{0,1,44,309}},
    [510]={{0,1,374,311}},
    [517]={{0,1,224,305}},
    [533]={{0,1,447}},
    [536]={{0,3,444}},
    [537]={{0,4,444}},
    [54]={{1,1,53,247,minVar=16693,min=8}},
    [184]={{0,1,477,badge=2,blocked=181,optional=true}},
    [187]={{4,6,338,143,radio=true,permit=476}},
    [188]={{4,5,213,145,radio=true}},
    -- A gym TM can be offered for collection after a win. Never send
    -- an item tap into the battle branch of the leader's script.
    [135]={{0,2,378,115,badge=0}},
    [180]={{5,2,416,127,badge=1}},
    [137]={{0,1,372,133,badge=2}},
    [80]={{1,2,357,166,badge=3}},
    [139]={{0,1,328,186,badge=4}},
    [138]={{0,1,350,194,badge=5}},
    [140]={{0,1,334,210,battle=true,optional=true}},
    [141]={{0,1,386,218,requires=234}},
    [473]={{1,1,407,383,badge=8}},
    [427]={{6,1,330,384,badge=9}},
    [365]={{9,24,361,385,badge=10}},
    [395]={{8,1,346,292,badge=11}},
    [480]={{2,2,411,301,badge=12}},
    [410]={{5,1,375,386,badge=13}},
    [457]={{0,1,377,381,badge=14}},
    [496]={{5,1,419,382,badge=15}},
  }

  -- Some field scripts change only a variable or a key item, after the
  -- interaction event has fired. Observe those inputs at party refresh
  -- time, without visiting maps or scanning the whole bag in the draw loop.
  local storyKeys={"16503","16535","16549","16633","16660","16693"}
  local keyItems={"425","444","447","476","477","478","479","480","502"}
  function DS:updateOfferProgress(p)
    local vars,bag=p.vars or {},p.inventory or {}
    local clock=os.date("*t")
    local parts={clock.wday,self:encounterPeriod(clock.hour),#(p.box or {})==0 and 1 or 0}
    for _,k in ipairs(storyKeys) do parts[#parts+1]=vars[k] or 0 end
    for _,k in ipairs(keyItems) do parts[#parts+1]=(bag[k] or 0)>0 and 1 or 0 end
    -- The two phone trades depend on registration. A box swap can also
    -- replace Blackthorn's requested female with a male of the same species.
    local contacts=p.contacts or {}
    parts[#parts+1]=contacts["33"] and 1 or 0
    parts[#parts+1]=contacts["38"] and 1 or 0
    for _,mon in ipairs(p.party or {}) do
      parts[#parts+1]=mon.egg and 0 or mon.species or mon.starter or 0
      parts[#parts+1]=mon.gender or "-"
      parts[#parts+1]=mon.item or 0
      parts[#parts+1]=(mon.hp or 0)>0 and 1 or 0
      parts[#parts+1]=(mon.friendship or 0)>=150 and 1 or 0
    end
    local key=table.concat(parts,":")
    if self.offerKey~=key then
      self.offerKey=key
      self.progressKey=(self.progressKey or 0)+1
    end
  end

  local function offerActor(self,id,map,number,script)
    local game,p = self.game,self.game.player
    local world = game.world
    -- Detached stamp previews must not spawn or move live map actors.
    if p.map~=map then
      self.offerWorld = self.offerWorld or require("src.core.game4.World").new(game.cart)
      world = self.offerWorld
      world:setPlayer(p)
    end
    local actor = world:object(map,number)
    if not actor or actor.script~=script then return end
    local visible = false
    for _,obj in ipairs(world:objects(map)) do if obj==actor then visible=true; break end end
    local left,top
    if map==p.map and self.origin and self.origin.mapId==id then
      left,top=self.origin.x,self.origin.y
    else
      left,top=world:bounds(map)
    end
    if not left then return end
    return actor,visible,left,top
  end

  local function itemReady(self,p,spec)
    local flags,vars=p.flags or {},p.vars or {}
    if spec.bring then
      if self.inventory.count(p,spec.bring)==0 then return false end
      if spec[3]==480 and self.inventory.count(p,480)>0 then return false end
      -- Mr. Pokémon prioritizes the other story sequence at stages 2 and 3.
      local stage=vars["16633"] or 0
      if spec.bring==478 and (stage==2 or stage==3) then return false end
    end
    if spec.progress then
      local stage=vars[tostring(spec.progress)] or 0
      if spec.letter and (stage==1 or stage==6) then
        local mail=require("src.core.game4.Mail")
        -- Mail.held repairs older saves in place. Inspect a detached
        -- record so opening the album cannot modify the player's mail.
        for _,mon in ipairs(p.party) do
          if mail.is(mon.item) and mail.carried(self.game.cart,{party={{item=mon.item,mail=mon.mail}}},0,false) then return true end
        end
        return false
      end
      return spec.ready[stage]==true
    end
    if spec.battle or spec.blocked and flags[tostring(spec.blocked)] then return false end
    if spec.minVar and (vars[tostring(spec.minVar)] or 0)<spec.min then return false end
    if spec.radio and vars["16503"]==4 and (not spec.permit or self.inventory.count(p,spec.permit)==0) then return false end
    if spec.requires and not flags[tostring(spec.requires)] then return false end
    if spec.badge and not (p.badgeSet or {})[tostring(spec.badge)] then return false end
    if spec.var and vars[tostring(spec.var)]~=spec.value then return false end
    if spec.day and os.date("*t").wday-1~=spec.day then return false end
    if spec.night and self:encounterPeriod()~="NITE" then return false end
    if spec.friendship then
      local roster=require("src.core.game4.battle.Roster")
      local lead=p.party[roster.first(p) or 1]
      return lead and roster.friendship(self.game.cart,lead)>=spec.friendship or false
    end
    return true
  end

  local function itemRows(self,id,out)
    local map,p = self.ids.mapNumber(id),self.game.player
    if not rewards[map] then return end
    for _,spec in ipairs(rewards[map]) do
      local number,script,n,flag = spec[1],spec[2],spec[3],spec[4]
      local actor,visible,left,top = offerActor(self,id,map,number,script)
      if spec.alternate and not visible then
        local other,shown,x,y=offerActor(self,id,map,spec.alternate,script)
        if shown or not actor then actor,visible,left,top=other,shown,x,y end
      end
      local itemId = self.records.name(self.game,"item",n)
      local item = self.data.items[itemId]
      if actor and item then
        local done
        if spec.progress then done=spec.received[(p.vars or {})[tostring(spec.progress)]]==true
        elseif flag then done=(p.flags or {})[tostring(flag)]==true
        else done=self.inventory.count(p,n)>0 end
        local needed=spec.bring and self.data.items[self.records.name(self.game,"item",spec.bring)]
        local available = visible and not done and itemReady(self,p,spec)
        out[#out+1]={id=id..":reward:"..n,mapId=id,kind="item",itemId=itemId,
          gift=true,dsGift=true,needsItemName=needed and needed.name,actorId=id.."_obj_"..actor.id,script=script,
          npc=p.map==map and actor or nil,event=flag,mapVisible=visible,
          x=actor.x-left,y=actor.z-top,sprite=actor.sprite,
          label=item.name..(spec.count and " x"..spec.count or ""),
          optional=spec.optional or spec.day~=nil,choiceGroup=n==444 and "reward:coinCase" or nil,
          done=done,available=available,status=done and "RECORDED" or available and "READY" or "LATER"}
      end
    end
  end

  function DS:rewardRows(id)
    local rows={}
    if self.four and self:player() then itemRows(self,id,rows) end
    return rows
  end

  local function offerRows(self,id,out,seen)
    local map = self.ids.mapNumber(id)
    local list = offers[map]
    if not list then return end
    local game,p = self.game,self.game.player
    local actor,visible,left,top=offerActor(self,id,map,list[1],list[2])
    if not actor then return end
    local flags = p.flags or {}
    for i=3,#list do
      local spec = list[i]
      local n = spec.silver and game.cart.version=="soulsilver" and spec.silver or spec.species or spec.egg
      local request
      if spec.trade or spec.loan then
        local data=game.cart:member("a/1/1/2",spec.trade or spec.loan)
        n=data:byte(1)+256*data:byte(2)
        if spec.trade and not spec.any then request=data:byte(77)+256*data:byte(78) end
      end
      -- The two versions of the Power Plant share a trade receipt.
      -- Steven stores one receipt for the entire starter choice. After
      -- selection there is no evidence for which of the three was given.
      local chosen = spec.choice and flags[tostring(spec.flag)]==true
      local key = chosen and id..":starter" or spec.trade and "trade:"..spec.trade or id..":offer:"..i
      local species = self.records.name(game,"species",n)
      local def = species and self.data.pokemon[species]
      if def and not seen[key] then
        seen[key]=true
        local done = spec.flag and flags[tostring(spec.flag)]==true
          or spec.variable and ((p.vars or {})[tostring(spec.variable)] or 0)>0
          or (spec.coins or spec.rescue) and (p.caught or {})[tostring(n)]==true or false
        local ready = visible and not done and (not spec.requires or flags[tostring(spec.requires)])
          and (not spec.blocked or not flags[tostring(spec.blocked)]) and (not spec.contact or (p.contacts or {})[tostring(spec.contact)])
          and (not spec.rescue or (#p.party==1 and #(p.box or {})==0))
          and (not spec.days or spec.days[os.date("*t").wday])
        local room = spec.trade~=nil or #p.party<6
        local available = ready and room and (not spec.trade or hasPartner(self,p,request,spec.female)) or false
        out[#out+1]={id=key,mapId=id,kind="pokemon",gift=true,actorId=id.."_obj_"..actor.id,
          x=actor.x-left,y=actor.z-top,sprite=actor.sprite,mapVisible=visible,
          label=chosen and self.translate("NPC GIFT") or spec.egg and self.translate("EGG") or def.name,
          species=not chosen and species or nil,order=spec.egg and 0 or n,
          event=spec.flag,trade=spec.trade~=nil,tradeId=spec.trade,loan=spec.loan~=nil,
          level=spec.level,isEgg=spec.egg~=nil,needsSpecies=request and self.records.name(game,"species",request),
          needsGender=spec.female and "TRADE_GENDER_FEMALE" or nil,coinCost=spec.coins,
          catchGoal=spec.coins~=nil or spec.rescue==true,optional=spec.optional or spec.coins~=nil,
          choiceGroup=spec.choice and id..":starter" or nil,
          done=done,noRoom=not room,available=available,receiptOnly=chosen,
          status=done and "RECORDED" or available and "READY" or "LATER"}
      end
    end
  end

  function DS:areaRows(maps, checkpoint)
    self:refreshMarkers()
    local out, seen = { {}, {}, {}, {} }, {}
    for _, id in ipairs(maps) do
      for _, marker in ipairs(self:reading(id)) do
        local section = marker.kind == "trainer" and 1 or marker.kind == "item" and 2 or marker.kind == "hidden" and 3
        if section then
          local item = marker.item and self.data.items[marker.item]
          local label = section == 1 and (marker.name or "TRAINER") or item and item.name
            or section == 2 and "ITEM" or "HIDDEN ITEM"
          if (marker.count or 1) > 1 then label = label .. " x" .. marker.count end
          out[section][#out[section] + 1] = { id = marker.id or marker.kind .. ":" .. marker.x .. ":" .. marker.y,
            mapId = id, facing = marker.facing, sprite = marker.sprite, label = label, kind = marker.kind,
            itemId = marker.item, x = marker.x, y = marker.y, available = true,
            choiceGroup = marker.trainerId and "trainer:" .. marker.trainerId or nil,
            done = marker.defeated == true or marker.taken == true }
        end
      end
      if self.four and self.ids and self.game.player then
        itemRows(self,id,out[2])
        offerRows(self,id,out[4],seen)
      end
      if checkpoint then checkpoint() end
    end
    return out
  end

  -- Group only the item guide by map section. Never expand the walking
  -- overlay, radar range or wild encounter tables to other floors.
  function DS:findMaps(id, known)
    local current = self.maps and self.ids and self.maps[self.ids.mapNumber(id)]
    if not current then return { id } end
    self.findSections = self.findSections or {}
    local group = self.findSections[current.section]
    if not group then
      group = {}
      for number, map in pairs(self.maps.all) do
        if self.maps[number] and map.section == current.section then
          local name = self.ids.map(number)
          if name and not NOWHERE[name] then group[#group + 1] = name end
        end
      end
      table.sort(group)
      self.findSections[current.section] = group
    end
    local out = { id }
    for _, name in ipairs(group) do
      if name ~= id and known(name) then out[#out + 1] = name end
    end
    return out
  end

  -- Read the ROM's fixed entrances once, without populating the live
  -- world's event cache or following the player's last dynamic warp.
  local function doorIndex(self, preview)
    local World = require("src.core.game4.World")
    local world = World.new(self.game.cart)
    local floors = require("src.core.game4.field.ops.Lift").floors
    local maps, incoming = {}, {}
    for number, map in pairs(self.maps.all) do
      local id = self.ids.map(number)
      if self.maps[number] and id and not NOWHERE[id] then
        maps[id] = { outdoor = map.kind == 1 or map.kind == 2, number = number }
        incoming[id] = {}
      end
    end
    for id, map in pairs(maps) do
      for _, warp in ipairs(world:warps(map.number)) do
        local dest = self.ids.map(warp.map)
        local anchor = incoming[dest] and dest ~= id and warp.anchor ~= 256
          and world:warps(warp.map)[warp.anchor + 1]
        if anchor then
          local list = incoming[dest]
          list[#list + 1] = { mapId = id, x = warp.x, y = warp.z }
          -- Each served floor has a fixed door into the same lift.
          -- Its return door is chosen by script, never by a static anchor.
          if floors[map.number] ~= nil and anchor.anchor == 256 then
            local back = incoming[id]
            back[#back + 1] = { mapId = dest }
          end
        end
      end
    end
    return preview.fromIncoming(maps, 4, incoming)
  end

  function DS:findEntrance(preview, target, current, known)
    if self.doors == nil then
      local ok, resolve = pcall(doorIndex, self, preview)
      self.doors = ok and resolve or false
    end
    if not self.doors then return end
    local door = self.doors(target, current, known)
    if not door then return end
    local number = self.ids.mapNumber(door.mapId)
    local left, top, right, bottom = self.game.world:bounds(number)
    if not left then return end
    local points = {}
    for _, p in ipairs(door.points) do
      if p.x >= left and p.x < right and p.y >= top and p.y < bottom then
        points[#points + 1] = { x = p.x - left, y = p.y - top }
      end
    end
    if points[1] then
      return { mapId = door.mapId, x = points[1].x, y = points[1].y, points = points }
    end
  end

  local function isApricorn(obj)
    return obj.script==2800 and obj.sprite==require("src.core.game4.field.Trees").bare
      and type(obj.param0)=="number" and obj.param0>=0 and obj.param0<=30
  end

  -- Game4 ends its search on the Violet Gym lift. Plan from the
  -- arrival floor too, but let the host execute and validate every step.
  function DS:fieldRoute(goal)
    local game,p=self.game,self.game.player
    -- Also protect taps on the region map and the plain walking view.
    if goal.actor and goal.actor.script==10201 then
      local gift,full=self:waitingGift()
      if full then return nil,self:giftSpaceReason(gift) end
    end
    if goal.actor and goal.actor.script==10202 then
      local _,full=self:momParcel()
      if full then return nil,"NEED SPACE" end
    end
    if goal.actor and goal.actor.trainer then
      local _,full=self:trainerGift(goal.actor)
      if full then return nil,"NEED SPACE" end
      if goal.actor.movement==20 then goal.gearPatrol=goal.actor.script end
    end
    if goal.actor and isApricorn(goal.actor) then
      local color=require("src.core.game4.field.Trees").color(goal.actor)
      if ((p.apricorns or {})[tostring(color)] or 0)>=99 then return nil,"NEED SPACE" end
    end
    local path=self.route.plan(game,p,goal)
    if p.map~=135 or goal.map~=135 or not p.towerCleared or not path or not path.short
        or game.world:onLift(goal.x,goal.z) then return path end
    local upstairs=p.liftUp
    if upstairs==nil then upstairs=p.z<=18 end
    if upstairs==(goal.z<=18) then return path end
    local first=self.route.plan(game,p,{map=135,x=15,z=20})
    local lift=first and first.nodes[#first.nodes]
    if not lift or not lift.lift or lift.liftUp==upstairs then return path end
    local last=self.route.plan(game,lift,goal)
    if not last or last.short or goal.use and not last.face then return path end
    first.gearLift={goal=goal,up=lift.liftUp,player=p,script=goal.actor and goal.actor.script}
    return first
  end

  -- Game4 clears its native route during the ride. Only resume a Gear
  -- approach that actually boarded, with a fresh target and path check.
  function DS:afterLift(ride)
    local game,p=self.game,self:player()
    if not p or p~=ride.player or p.map~=135 or p.x~=15 or p.z~=20 or p.liftUp~=ride.up
        or game.motion or game.route or not game:roaming() then return end
    if ride.reward then return self:pickupRoute(ride.reward) end
    local actor=ride.goal.actor
    if not actor or actor.script~=ride.script then return end
    for _,obj in ipairs(game.world:objects(p.map)) do
      if obj==actor then
        local path=self.route.plan(game,p,{map=p.map,x=obj.x,z=obj.z,actor=obj,use=true})
        if path and path.face then return path end
      end
    end
  end

  function DS:arrivalInteraction(target)
    local p=self:player()
    if not p or not target or target.mapId~=self.ids.map(p.map) then return end
    if target.kind=="warp" and target.border==p.map then
      local world=self.game.world
      for _,door in ipairs(world:warps(p.map)) do
        if door.x==target.worldX and door.z==target.worldZ and door.map==target.toMap
            and door.anchor==target.anchor and world:leadsOut(p.map,door.x,door.z) then
          local path=self.route.plan(self.game,p,{map=p.map,x=door.x,z=door.z,warp=true})
          if path and not path.short then return path end
        end
      end
      return
    elseif target.kind=="person" then
      local obj=self.game.world:object(p.map,target.objectId)
      if not obj or obj.trainer~=target.trainer then return end
      return self:interactionRoute({kind="person",mapId=target.mapId,npc=obj,script=target.script},target.trainer)
    elseif target.kind=="sign" or target.kind=="inspect" then
      for _,event in ipairs(self.game.events:mapData(p.map).background or {}) do
        if event.kind==(target.kind=="sign" and 1 or 0) and event.x==target.x and event.z==target.z and event.id==target.id then
          return self:interactionRoute({kind=target.kind,mapId=target.mapId,event=event})
        end
      end
      return
    end
    if not target.dsGift then return self:pickupRoute(target) end
    local live={}
    itemRows(self,target.mapId,live)
    for _,row in ipairs(live) do
      if row.id==target.id and row.itemId==target.itemId and row.actorId==target.actorId
          and row.script==target.script then return self:pickupRoute(row) end
    end
  end

  function DS:treeSprite(map,obj)
    if isApricorn(obj) then
      return require("src.core.game4.field.Trees").sprite(self.game.player,map,obj)
    end
    return obj.sprite
  end

  -- Local trees are live field actors. The host resolves the colour
  -- from param0 and keys the day's harvest by map and object ID.
  function DS:apricornRows(id)
    local p,origin=self:player(),self.origin
    local rows={}
    if not self.four or not p or not origin or origin.mapId~=id or self.ids.map(p.map)~=id then return rows end
    local trees=require("src.core.game4.field.Trees")
    local world=self.game.world
    for _,obj in ipairs(world:objects(p.map)) do
      if isApricorn(obj) and world:level(p.map,obj,p.y) then
        local color=trees.color(obj)
        rows[#rows+1]={kind="fruit",mapId=id,map=p.map,npc=obj,script=obj.script,
          key="apricorn:"..id..":"..obj.id,x=obj.x-origin.x,y=obj.z-origin.y,
          apricorn=color,label=self:text(21,7+color),tree=obj.id}
      end
    end
    return rows
  end

  -- A full colour compartment still consumes the fruit in Game4.
  local function treeStatus(ds,p,row)
    local trees=require("src.core.game4.field.Trees")
    if trees.picked(p,row.map,row.npc) then return "PICKED TODAY" end
    if ds.inventory.count(p,468)==0 then return "NEED APRICORN BOX" end
    if ((p.apricorns or {})[tostring(row.apricorn)] or 0)>=99 then return "NEED SPACE" end
    return "READY TO PICK"
  end

  -- Only look up outdoor locations that this player has visited. A
  -- calendar read must not set the game's day or reset its picked flags.
  function DS:apricornCalendar()
    if not self.four or not self.maps then return end
    local p=self:player()
    if not p or self.inventory.count(p,468)==0 then return end
    local visits=self.mod.save and self.mod.save:get("achievement_visits",{})
    local places,seen={},{}
    local function collect(set)
      if type(set)~="table" then return end
      for id,visited in pairs(set) do
        local n=visited and self.ids.mapNumber(id)
        local header=n and self.maps[n]
        if header and header.matrix==0 and not seen[n] then
          places[#places+1]=n
          seen[n]=true
        end
      end
    end
    collect(self.save.visited)
    collect(visits)
    table.sort(places,function(a,b)
      if a==p.map or b==p.map then return a==p.map and a~=b end
      return a<b
    end)
    local list={}
    for _,n in ipairs(places) do
      for _,obj in ipairs(self.game.world:objects(n)) do
        if isApricorn(obj) then
          local color=require("src.core.game4.field.Trees").color(obj)
          if treeStatus(self,p,{map=n,npc=obj,apricorn=color})=="READY TO PICK" then
            local name=self:mapName(self.ids.map(n))
            local label=self:text(21,7+color)
            if name and label then list[#list+1]=name.." - "..label end
          end
        end
      end
    end
    if #list==0 then return end
    local tr=self.translate
    return {kind="berries",tag="BERRIES",key="apricorns",state="open",facts={},
      title=#list==1 and tr("1 TREE READY") or tr("%d TREES READY"):format(#list),
      status=tr("REGROWS DAILY"),detailItems=list}
  end

  function DS:apricornKey(rows)
    local p=self:player()
    if not p or not rows or not rows[1] then return "" end
    local states={}
    for i,row in ipairs(rows) do states[i]=treeStatus(self,p,row) end
    return table.concat(states,"/")
  end

  function DS:updateApricorn(row)
    local p=self:player()
    row.status=treeStatus(self,p,row)
    row.picked=row.status=="PICKED TODAY"
    row.sprite=require("src.core.game4.field.Trees").sprite(p,row.map,row.npc)
  end

  local function treeRoute(ds,p,row)
    local obj=row.npc
    if not obj or not isApricorn(obj) or p.map~=row.map or ds.origin.mapId~=row.mapId or ds.ids.map(p.map)~=row.mapId
        or obj.id~=row.tree or obj.script~=row.script
        or obj.x~=row.x+ds.origin.x or obj.z~=row.y+ds.origin.y
        or require("src.core.game4.field.Trees").color(obj)~=row.apricorn
        or treeStatus(ds,p,row)~="READY TO PICK" then return end
    return ds:interactionRoute({kind="person",mapId=row.mapId,npc=obj,script=row.script},false)
  end

  -- Recheck the live object before routing. Never collect by changing
  -- inventory or flags, and never interact with a replacement NPC.
  function DS:pickupRoute(row)
    local p, world = self:player(), self.game.world
    if not p or not self.four or not self.route or not self.origin or not row or row.done then return end
    if row.kind=="fruit" and row.apricorn then return treeRoute(self,p,row) end
    if row.kind ~= "item" or self.ids.map(p.map) ~= row.mapId or self.origin.mapId ~= row.mapId
        or self.mod.world:isBusy() then return end
    if row.wonderGift then
      if not row.npc or row.npc.script~=10201 or row.script~=10201 then return end
      local gift,full,slot=self:waitingGift()
      if gift~=row.wonderGift or slot~=row.wonderSlot then return end
      if full then return nil,self:giftSpaceReason(gift) end
      return self:interactionRoute({mapId=row.mapId,kind="person",npc=row.npc,script=row.script},false)
    end
    if row.parcel then
      if not row.npc or row.npc.script~=10202 or row.script~=10202 then return end
      local item,full,count=self:momParcel()
      if item~=row.parcel or count~=row.parcelCount then return end
      if full then return nil,"NEED SPACE" end
      return self:interactionRoute({mapId=row.mapId,kind="person",npc=row.npc,script=row.script},false)
    end
    if row.phoneItem then
      if not row.npc or row.npc.script~=row.script then return end
      local item,full,contact=self:trainerGift(row.npc)
      if contact~=row.contact or item~=row.phoneItem then return end
      if full then return nil,"NEED SPACE" end
      return self:interactionRoute({mapId=row.mapId,kind="person",npc=row.npc,script=row.script},true)
    end
    if row.dsGift then
      if not row.available or not row.npc then return end
      local live={}
      itemRows(self,row.mapId,live)
      for _,gift in ipairs(live) do
        if gift.id==row.id and gift.itemId==row.itemId and gift.available
            and gift.npc==row.npc and gift.script==row.script then
          local path=self:interactionRoute({mapId=row.mapId,kind="person",npc=gift.npc,script=gift.script},false)
          if path and path.gearLift then path.gearLift.reward=row end
          return path
        end
      end
      return
    end
    for _, actor in ipairs(world:objects(p.map)) do
      if actor.item and actor.id and row.id == row.mapId .. "_obj_" .. actor.id
          and row.itemId and self:number("item", row.itemId) == actor.item
          and actor.x == row.x + self.origin.x and actor.z == row.y + self.origin.y
          and world:level(p.map, actor, p.y) then
        local plan = self.route.plan(self.game, p, {map=p.map, x=actor.x, z=actor.z, actor=actor, use=true})
        if plan and plan.face then return plan end
        -- Only a validated ground pickup may request a field-move approach.
        return nil,nil,{worldX=actor.x,worldZ=actor.z,besideItem=true}
      end
    end
  end

  -- Route.plan checks Events:ahead against goal.actor, including signs
  -- and NPCs behind a counter. Use the actual live object in both cases.
  function DS:interactionRoute(row, trainers)
    local p, game = self:player(), self.game
    if not p or not self.four or not self.route or not row or self.ids.map(p.map) ~= row.mapId
        or self.mod.world:isBusy() then return end
    local function plan(target)
      local path,reason = self:fieldRoute({map=p.map,x=target.x,z=target.z,actor=target,use=true})
      if reason then return nil,reason end
      if path and (path.face or path.gearLift) then return path end
    end
    if row.kind=="sign" or row.kind=="inspect" then
      for _,ev in ipairs(game.events:mapData(p.map).background or {}) do
        if ev==row.event and ev.kind==(row.kind=="sign" and 1 or 0) and ev.id>0 and ev.id<8800 then return plan(ev) end
      end
    elseif row.kind=="person" then
      for _,obj in ipairs(game.world:objects(p.map)) do
        if obj==row.npc and obj.script==row.script and not obj.item and not obj.passable
            and (not obj.trainer or trainers) and game.world:level(p.map,obj,p.y) then return plan(obj) end
      end
    end
  end

  function DS:stampPlaces()
    if self.places then return self.places.maps, self.places.locations end
    local maps, locations = {}, {}
    local function add(id)
      local name = self:mapName(id)
      if NOWHERE[id] or not name or name == "" then return end
      local kind = name:find("Forest", 1, true) and "forest"
        or (name:find("Cave", 1, true) or name:find("Tunnel", 1, true) or name:find("Victory Road", 1, true)) and "cave" or "route"
      maps[id], locations[id] = {}, { name = name, progressGroup = name, progressKind = kind }
    end
    if self.four then
      for number in pairs(self.maps and self.maps.all or {}) do
        local ok, id = pcall(self.ids.map, number)
        if ok and id then add(id) end
      end
    else
      for number = 0, 426 do add("ZONE_" .. number) end
    end
    self.places = { maps = maps, locations = locations }
    return maps, locations
  end
end
