return function(DS)
  local NOWHERE = { EVERYWHERE = true, NOTHING = true, UNDERGROUND = true }
  local LASTS = 600

  -- Identical Game5 scripts on the same tile. objectAt resolves the
  -- first sign. A shared receipt alone is not enough (Route 2 has two
  -- Rare Candy locations on different tiles with the same flag).
  local firstSign={
    ZONE_120_hidden_8="ZONE_120_hidden_7",
    ZONE_120_hidden_9="ZONE_120_hidden_6",
    ZONE_240_hidden_3="ZONE_240_hidden_1",
    ZONE_370_hidden_10="ZONE_370_hidden_3",
    ZONE_387_hidden_3="ZONE_387_hidden_2",
  }
  local function duplicateSign(marker,rows,x0,y0)
    if marker.kind~="hidden" then return false end
    local first=firstSign[marker.id]
    if not first then return false end
    for _,row in ipairs(rows) do
      if row.id==first and row.kind=="hidden" and row.item==marker.item
          and row.x==marker.x-x0 and row.y==marker.y-y0 then return true end
    end
  end

  local function copyMarkers(source,x0,y0,markers,present)
    for _, marker in ipairs(source or {}) do
      if not duplicateSign(marker,markers,x0,y0) then
        local row = { kind = marker.kind, x = marker.x - x0, y = marker.y - y0, defeated = marker.defeated,
          taken = marker.taken == true, id = marker.id, trainerId = marker.trainerId, item = marker.item,
          count = marker.count, name = marker.name, facing = marker.facing, sprite = marker.sprite }
        markers[#markers + 1] = row
        if present and not row.taken then present[#present + 1] = row end
      end
    end
  end

  -- The overview always marks the static door rectangles, even when
  -- a generated Black City block has no building at that position.
  local function cityDoors(ds,view,rows,detail,x0,y0,markers,present)
    if view.mapId~="ZONE_0" or not ds.unovaCity or not ds.unovaCity.shut then return end
    local field,p=ds.game.field,ds:unovaProbe("zone:0")
    local zone=field:zone(p.map)
    local function remove(list,x,y)
      for i=#list,1,-1 do
        local m=list[i]
        if m.kind=="warp" and m.x==x and m.y==y then table.remove(list,i) end
      end
    end
    local function replace(lines,x,y,tile)
      local line=lines and lines[y+1]
      if line and line:sub(x+1,x+1)=="+" then
        lines[y+1]=line:sub(1,x)..tile..line:sub(x+2)
      end
    end
    for i,w in pairs(zone.warps) do
      if ds.unovaCity.shut(field,p,zone.id,i) then
        local x,y=w.x-x0,w.y-y0
        remove(markers,x,y)
        remove(present,x,y)
        for dy=0,w.height-1 do
          for dx=0,w.width-1 do
            local tile=field:walkable(p,w.x+dx,w.y+dy) and "." or " "
            replace(rows,x+dx,y+dy,tile)
            replace(detail,x+dx,y+dy,tile)
          end
        end
      end
    end
  end

  -- The two indoor challenge pairs use script flags, independently
  -- of Black City's outdoor residents and cumulative win counter.
  local challenges={
    ZONE_5={map="zone:5",member=10,[14]={16,615,333},[15]={17,528,334}},
    ZONE_426={map="zone:426",member=852,[4]={5,529,335},[5]={6,530,336}},
  }
  local function indoorChallenges(ds,id,left,top,rows,present)
    local spec=challenges[id]
    if not spec or ds.generation~=5 then return end
    local field=ds.game.field
    local zone=field and field.zone and field:zone(spec.map)
    if not zone or zone.script~=spec.member then return end
    local p=ds:unovaProbe(spec.map)
    local closed=id=="ZONE_5" and ds.game.player.map~=spec.map and ds.unovaCity
      and ds.unovaCity.shut and ds.unovaCity.shut(field,ds:unovaProbe("zone:0"),0,4)
    local known={}
    for _,row in ipairs(rows) do if row.trainerId then known[row.trainerId]=true end end
    for _,actor in ipairs(field:actors(p)) do
      local match=spec[actor.id]
      if match and actor.script==match[1] and not actor.hidden and not known[match[2]] then
        local row={kind="trainer",id=id.."_obj_"..actor.id,trainerId=match[2],
          x=actor.x-left,y=actor.y-top,sprite=actor.look or actor.model,
          name=ds:text(190,match[2]),facing=actor.dir,defeated=not not p.flags[match[3]],
          later=closed and not p.flags[match[3]] or nil}
        rows[#rows+1]=row
        if present then present[#present+1]=row end
      end
    end
  end

  -- The native overview scans static pickups and ordinary trainers.
  -- These two maps generate their actors from today's resident list.
  local function cityMarkers(ds,id,left,top,rows,present)
    if id~="ZONE_0" and id~="ZONE_424" then return end
    local game,api=ds.game,ds.unovaCity
    local p=game.player
    local city=p and p.services and p.services.city
    if not city or not api or not api.append or not api.find or not api.person
        or id~=(city.forest and "ZONE_424" or "ZONE_0") then return end
    local actors,known={},{}
    for _,row in ipairs(rows) do if row.id then known[row.id]=true end end
    -- Include already collected finds in the daily total without
    -- changing the player's flags or putting them back on the map.
    api.append(game.field,{services=p.services,flags={}},city.forest and 424 or 0,actors)
    for _,a in ipairs(actors) do
      local key=id.."_obj_"..a.id
      if not known[key] then
        local row
        if city.forest and a.script>=7000 and a.script<=7305 and ds.unovaRewards then
          local n,count=ds.unovaRewards.holds(game.cart,a.script)
          row={kind="item",item=ds.records.name(game,"item",n),count=count,taken=not not p.flags[a.flag]}
        elseif not city.forest then
          local resident=api.find(city,a.id)
          if resident then
            local n=api.person(game.cart,resident.id).trainer
            row={kind="trainer",trainerId=n,name=ds:text(190,n),sprite=a.model,
              facing=a.dir,defeated=resident.flags%2==0}
          end
        end
        if row then
          row.id,row.x,row.y=key,a.x-left,a.y-top
          rows[#rows+1]=row
          if present and not row.taken then present[#present+1]=row end
        end
      end
    end
  end

  -- The Route 3 twins are ordinary talk actors. The path trigger starts
  -- their shared battle and advances variable 0x407e instead of setting
  -- defeatedTrainers[18]. Use the same receipt for local and remote scans.
  local function routeThreeTwins(ds, id, left, top, rows, present)
    if id ~= "ZONE_321" or ds.generation ~= 5 then return end
    local game = ds.game
    local field = game.field
    if not game.player or not field or not field.zone or not field.actors then return end
    local map = "zone:321"
    local zone = field:zone(map)
    for _, trigger in ipairs(zone and zone.triggers or {}) do
      if trigger.script == 15 and trigger.var == 0x407e and trigger.value == 0 then
        local known = {}
        for _, row in ipairs(rows) do
          if row.kind == "trainer" and row.id then known[row.id] = true end
        end
        local player = ds:unovaProbe(map)
        local done = ((player.vars or {})[trigger.var] or 0) > trigger.value
        local name = ds:text(190, 18)
        for _, actor in ipairs(field:actors(player)) do
          if (actor.id == 1 and actor.script == 19 or actor.id == 2 and actor.script == 18)
              and not actor.hidden and not known[id .. "_obj_" .. actor.id] then
            local row = {kind="trainer", id=id .. "_obj_" .. actor.id, trainerId=18,
              x=actor.x-left, y=actor.y-top, sprite=actor.look or actor.model,
              name=name, facing=actor.dir, defeated=done}
            rows[#rows+1] = row
            if present then present[#present+1] = row end
          end
        end
        return
      end
    end
  end

  -- Bianca moves after Wellspring Cave and leaves when the player gets
  -- three Heal Balls. Her hide flag is shared with the girl, so only
  -- credit the story variable, even after the balls have been used.
  local bianca={map="ZONE_321",id="ZONE_321:reward:14",item="HEAL_BALL",
    actor=6,script=9,flag=572,variable=16533,ready=4}

  local function giftActor(field,p,spec)
    if spec.postgame and not p.postgame then return end
    if spec.variable and (p.vars or {})[spec.variable]~=spec.ready then return end
    if spec.flag~=0 and (p.flags or {})[spec.flag] then return end
    for _,a in ipairs(field:actors(p)) do
      if a.id==spec.actor and a.script==spec.script and a.flag==spec.flag
          and not a.hidden and not a.passable then return a end
    end
  end

  local function routeThreeGift(ds,id,left,top,rows)
    local spec=bianca
    if id~=spec.map or ds.generation~=5 then return end
    local game=ds.game
    local field=game.field
    local zone=field and field.zone and field:zone("zone:321")
    local base=zone and zone.actors and zone.actors[spec.actor]
    if not base or base.script~=spec.script or base.flag~=spec.flag or not game.player then return end
    for _,trigger in ipairs(zone.triggers or {}) do
      if trigger.script==11 and trigger.var==spec.variable and trigger.value==spec.ready then
        local p=ds:unovaProbe("zone:321")
        local actor=giftActor(field,p,spec)
        -- Detached actors use their spawn tiles until the entry script runs.
        local x,y=trigger.x,trigger.y+1
        if actor and p==game.player then x,y=actor.x,actor.y end
        rows[#rows+1]={kind="reward",id=spec.id,item=spec.item,count=3,
          actorId=id.."_obj_"..spec.actor,script=spec.script,sprite=base.model,x=x-left,y=y-top,
          available=actor~=nil,taken=((p.vars or {})[spec.variable] or 0)>spec.ready}
        return
      end
    end
  end

  -- Common event 2800 takes an item, quantity and receipt flag. Only
  -- recognize complete, unconditional calls with literal arguments.
  local function giftEntry(r,entry,base)
    local pos=entry*4
    if pos>=base then return end
    local at=pos+r.s32(pos-4)
    if at<base or at+108>r.size then return end
    local function word(i) return r.u16(at+i) end
    if word(0)~=0x2e or word(66)~=0xcc or word(68)~=0x8006
        or word(70)~=0x1c or word(72)~=2800 or word(102)~=0x30
        or word(104)~=0x2f or word(106)~=2 then return end
    for i=0,6 do
      if word(2+4*i)~=9 or word(4+4*i)~=0x8000+i
          or word(98-4*i)~=10 or word(100-4*i)~=0x8000+i then return end
    end
    for i=0,5 do
      if word(30+6*i)~=0x2a or word(32+6*i)~=0x8000+i or word(34+6*i)>=0x4000 then return end
    end
    local item,count,flag=word(34),word(40),word(46)
    if item>0 and item<=626 and count>0 and count<=999 and flag>0 then return item,count,flag end
  end

  -- Looker removes each sage after the TM handoff. The Dreamyard
  -- encounter is triggered by stepping on a tile instead of talking.
  local sages={
    ZONE_181={file=362,actor=0,script=1,model=189,flag=809,item=331},
    ZONE_193={file=386,actor=2,script=2,model=192,flag=716,item=328},
    ZONE_197={file=394,actor=5,script=1,model=188,flag=706,item=396},
    ZONE_374={file=748,actor=5,script=1,model=101,flag=705,item=335},
    ZONE_387={file=774,actor=9,script=1,model=191,flag=708,item=359},
  }

  -- Cache only the fixed script metadata. Visibility, receipt and
  -- position must come from the current save on every map refresh.
  local function readGifts(ds,id,map)
    local game=ds.game
    local zone=game.field:zone(map)
    if not zone or not zone.script or not zone.list or not game.cart then return end
    local reader=require("src.import.gen5.Binary").reader
    local r,base,found
    for _,a in ipairs(zone.list) do
      if a.script and a.script>0 and a.script<2000 and not a.rail then
        if not r then
          r=reader(game.cart:member("a/0/5/7",zone.script))
          for offset=0,math.min(r.size-2,4095*4),4 do
            if r.u16(offset)==0xfd13 then base=offset+2;break end
          end
          if not base then return end
        end
        local n,count,receipt=giftEntry(r,a.script,base)
        local sage=sages[id]
        local postgame=sage and zone.script==sage.file and a.id==sage.actor and a.script==sage.script
          and a.model==sage.model and a.flag==sage.flag
        -- Clyde explains the gym puzzle in the same script as his gift.
        if not n and id=="ZONE_29" and a.id==10 and a.script==21 and a.model==187 then
          n,count,receipt=30,1,120
        elseif not n and id=="ZONE_63" and a.id==1 and a.script==11 and a.model==187 then
          n,count,receipt=30,1,121
        elseif not n and id=="ZONE_98" and a.id==1 and a.script==3 and a.model==187 then
          n,count,receipt=30,1,122
        elseif not n and id=="ZONE_108" and a.id==0 and a.script==3 and a.model==187 then
          n,count,receipt=30,1,123
        elseif not n and id=="ZONE_114" and a.id==1 and a.script==2 and a.model==187 then
          n,count,receipt=30,1,124
        elseif not n and id=="ZONE_121" and a.id==8 and a.script==9 and a.model==187 then
          n,count,receipt=30,1,125
        elseif id=="ZONE_194" and a.id==0 and a.script==1 and a.model==148 and a.flag==583 then
          -- Clay delivers TM78 when the web is removed.
          n,count,receipt=405,1,583
        elseif id=="ZONE_196" and zone.script==392 and a.id==1 and a.script==1 and a.model==24 then
          -- Both brothers give a Nugget in one conversation.
          n,count,receipt=92,2,169
        elseif id=="ZONE_272" and zone.script==544 and a.id==3 and a.script==4 and a.model==99 then
          -- The first Ultra Ball sets a receipt. Later emergency refills
          -- belong to the same conversation and must not reopen the card.
          n,count,receipt=2,1,362
        elseif postgame then
          n,count,receipt=sage.item,1,sage.flag
        end
        -- Both fossils set the same receipt. Inventory cannot identify
        -- the original choice after revival, so keep one neutral card.
        local fossil=id=="ZONE_160" and zone.script==320 and a.id==3 and a.script==3 and a.model==49
        if fossil then count,receipt=1,145 end
        if n or fossil then
          local item=fossil and "FOSSIL_CHOICE" or ds.records.name(game,"item",n)
          if item then
            found=found or {}
            found[#found+1]={id=id..":gift:"..receipt,item=item,count=count,receipt=receipt,
              actor=a.id,script=a.script,flag=a.flag,x=a.x,y=a.y,sprite=a.model,
              postgame=postgame,
              variable=id=="ZONE_194" and receipt==583 and 0x409a or nil,ready=1,
              potion=zone.script==634 and a.script==2 and receipt==132}
          end
        end
      end
    end
    return found
  end

  local function gifts(ds,id,map)
    ds.unovaGifts=ds.unovaGifts or {}
    if ds.unovaGifts[id]==nil then
      local ok,result=pcall(readGifts,ds,id,map)
      ds.unovaGifts[id]=ok and result or false
    end
    return ds.unovaGifts[id]
  end

  local function received(p,spec)
    -- Sage departure flags can also be set before the first clear.
    if spec.postgame and not p.postgame then return false end
    return (p.flags or {})[spec.receipt] or spec.potion and p.potionGift or false
  end

  local monkeys={[0]=515,[1]=511,[2]=513}
  local function pokemonGift(ds,id,left,top,rows)
    if id~="ZONE_152" and id~="ZONE_388" then return end
    local egg=id=="ZONE_388"
    local map=egg and "zone:388" or "zone:152"
    local field=ds.game.field
    local zone=field and field.zone and field:zone(map)
    local base=zone and zone.actors and zone.actors[0]
    if not base or base.script~=1 or base.flag~=(egg and 0 or 531) then return end
    if egg and (zone.script~=776 or base.model~=36) then return end
    local p=ds:unovaProbe(map)
    local n=egg and 636 or p.vars and monkeys[p.vars[0x4030]]
    if not n then return end
    -- Route 18 flag 314 only marks the introduction. At the Dreamyard
    -- a full team leaves the story variable at 1.
    local done
    if egg then done=not not (p.flags or {})[315] else done=p.vars[0x4083]==2 end
    local actor=not done and giftActor(field,p,{actor=0,script=1,flag=base.flag})
    rows[#rows+1]={kind="pokemon",id=id..":offer:0",actorId=id.."_obj_0",
      number=n,level=egg and 1 or 10,isEgg=egg,sprite=base.model,taken=done,visible=not not actor,
      x=(actor or base).x-left,y=(actor or base).y-top}
    return actor,n
  end

  -- Cheren meets the player on the road, not at his actor spawn.
  -- This variable advances again at the museum and never counts berries.
  local cheren={map="ZONE_16",zone="zone:16",id="ZONE_16:story:10",item="CHESTO_BERRY",
    script=10,variable=16530,width=1,height=6,dx=0,dy=1,count=3}
  local steps={ZONE_16=cheren,ZONE_35={zone="zone:35",id="ZONE_35:story:5",item="TM70",
    script=5,variable=16574,width=5,height=1,dx=2,dy=0,count=1},
    -- The Day-Care Man hands over the Bicycle after the Plasma battle.
    ZONE_62={zone="zone:62",id="ZONE_62:story:1",item="BICYCLE",trainer=279,sprite=98,
      script=1,variable=16521,width=7,height=1,dx=3,dy=0,count=1},
    -- Bianca challenges the player after the Quake Badge, then gives Fly.
    ZONE_96={zone="zone:96",id="ZONE_96:story:16",item="HM02",first=491,sprite=134,
      script=16,variable=16527,stage=4,width=1,height=5,dx=0,dy=2,count=1},
    ZONE_152={zone="zone:152",id="ZONE_152:story:8",item="TM75",postgame=true,
      script=8,variable=16610,width=1,height=1,dx=0,dy=0,count=1},
    -- Alder gives Surf after Cheren at the Twist Mountain entrance.
    ZONE_198={zone="zone:198",id="ZONE_198:story:2",item="HM03",first=539,sprite=7,
      script=2,variable=16564,stage=1,width=1,height=3,dx=0,dy=1,count=1},
    -- Bianca stops the player immediately before the Tubeline Bridge gate.
    ZONE_345={zone="zone:345",id="ZONE_345:story:8",item="FULL_RESTORE",first=494,sprite=134,
      script=8,variable=16587,stage=0,width=1,height=1,dx=0,dy=0,count=1},
    -- Bianca gives two Max Revives after Cheren on Route 10.
    ZONE_355={zone="zone:355",id="ZONE_355:story:1",item="MAX_REVIVE",first=588,sprite=7,
      script=1,variable=16568,stage=3,width=1,height=3,dx=0,dy=1,count=2},
    -- Cedric gives the Old Gateau on the approach to Dragonspiral Tower.
    ZONE_205={zone="zone:205",id="ZONE_205:story:1",item="OLD_GATEAU",
      script=1,variable=16551,stage=1,width=6,height=1,dx=2,dy=0,count=1},
    ZONE_195={zone="zone:195",id="ZONE_195:story:1",item="LUCKY_EGG",
      script=1,variable=16539,stage=1,width=4,height=1,dx=1,dy=0,count=1},
    ZONE_90={zone="zone:90",id="ZONE_90:story:4",item="ULTRA_BALL",
      script=4,variable=16578,width=6,height=1,dx=3,dy=0,count=10}}
  local function stepEvent(ds,spec)
    local field=ds.game.field
    local zone=field and field.zone and field:zone(spec.zone)
    if not zone or not ds.game.player then return end
    if spec.postgame and not ds.game.player.postgame then return end
    local stage=spec.stage or 0
    local vars=ds.game.player.vars or {}
    local current=vars[spec.variable] or 0
    if current<stage then return end
    for _,t in ipairs(zone.triggers or {}) do
      if t.script==spec.script and t.var==spec.variable and t.value==stage
          and t.width==spec.width and t.height==spec.height and not t.rail then
        return t.x+spec.dx,t.y+spec.dy,current>stage
      end
    end
  end

  -- The museum return shares Cheren's variable, but has its own trigger.
  local stone={zone="zone:16",id="ZONE_16:story:12",script=12,variable=16530,
    stage=6,width=9,height=1,dx=4,dy=0}
  local stones={black="LIGHT_STONE",white="DARK_STONE"}
  function DS:unovaGiftTrigger(row)
    local spec=steps[row.mapId]
    if row.mapId==cheren.map and row.id==stone.id then spec=stone end
    if not spec or row.id~=spec.id or row.script~=spec.script
        or not row.itemId or row.itemId~=(spec.item or stones[self.game.version]) or row.kind~="item" then return end
    local x,y,done=stepEvent(self,spec)
    if x and not done then return x,y,spec.variable,spec.stage or 0 end
  end

  -- N only appears during the cutscene (temporary actor 251, model 103).
  -- The museum story variable advances on victory, never on a loss.
  local function museumEvents(ds,id,left,top,rows)
    local field=ds.game.field
    local zone=field and field.zone and field:zone("zone:16")
    if not zone or not ds.game.player then return end
    local item=stones[ds.game.version]
    if item then
      local x,y,done=stepEvent(ds,stone)
      if x then
        rows[#rows+1]={kind="reward",id=stone.id,item=item,count=1,stepGift=true,
          script=stone.script,x=x-left,y=y-top,available=not done,taken=done}
      end
    end
    for _,trigger in ipairs(zone.triggers or {}) do
      if trigger.script==11 and trigger.var==cheren.variable and trigger.value==1
          and trigger.width==1 and trigger.height==1 then
        local stage=(ds.game.player.vars or {})[trigger.var] or 0
        if stage<1 then return end
        -- Bianca hands over the Dowsing Machine five steps south of
        -- the museum entrance. The scene is automatic on the way out.
        if stage>=4 then
          rows[#rows+1]={kind="reward",id=id..":story:dowsing",item="DOWSING_MCHN",
            count=1,x=trigger.x-left,y=trigger.y+5-top,available=false,taken=true}
        end
        for _,marker in ipairs(rows) do
          if marker.kind=="trainer" and marker.trainerId==65 then return end
        end
        rows[#rows+1]={kind="trainer",id=id..":story:11",trainerId=65,name=ds:text(190,65),
          storyTrainer=true,sprite=103,x=trigger.x-left,y=trigger.y-top,defeated=stage>1}
        return
      end
    end
  end

  -- The library battles run through the book puzzle, so their wins
  -- never reach defeatedTrainers. Lydia moves before the shelf opens.
  local scriptedBattles={
    ZONE_18={{actor=0,script=6,trainer=88,flag=128,stage=3},
             {actor=2,script=5,trainer=87,flag=129,stage=6}},
    ZONE_19={{actor=0,script=2,trainer=21,badge=2,stage=7}},
    ZONE_108={{actor=1,script=5,trainer=25,badge=6,stage=0}},
    ZONE_114={{actor=11,script=1,trainer=131,badge=7,stage=0}},
    ZONE_121={{actor=4,script=1,versions={black=133,white=132},badge=8,stage=0}},
    -- The League resets these flags for each new challenge.
    ZONE_140={{actor=0,script=1,trainer=228,flag=0x969,stage=0}},
    ZONE_141={{actor=0,script=1,trainer=230,flag=0x96a,stage=0}},
    ZONE_142={{actor=0,script=1,trainer=229,flag=0x96b,stage=0}},
    ZONE_143={{actor=0,script=1,trainer=231,flag=0x96c,stage=0}},
    -- Cheren takes the left side of the container. Each opponent on
    -- the right sets an independent flag in any battle order.
    ZONE_193={{actor=5,script=6,trainer=81,flag=282,stage=3},
              {actor=7,script=8,trainer=278,flag=283,stage=3},
              {actor=9,script=10,trainer=276,flag=284,stage=3},
              {actor=10,script=11,trainer=610,flag=285,stage=3}},
  }
  local function scriptedRows(ds,id,left,top,rows)
    local field=ds.game.field
    local map="zone:"..id:sub(6)
    local zone=field and field.zone and field:zone(map)
    if not zone or not zone.actors or not ds.game.player then return end
    local p=ds:unovaProbe(map)
    local stage=(p.vars or {})[id=="ZONE_193" and 16523 or 0x408a] or 0
    -- These rewards are delivered within the entrance and victory
    -- scenes. There is no separate pickup or NPC interaction to offer.
    if id=="ZONE_18" and stage>=1 then
      for _,t in ipairs(zone.triggers or {}) do
        if t.var==0x408a and t.script==3 and t.value==0 then
          rows[#rows+1]={kind="reward",id=id..":story:3",item="FRESH_WATER",count=1,
            x=t.x+1-left,y=t.y-top,taken=true,available=false}
          break
        end
      end
    elseif id=="ZONE_108" and (p.badges or {})[6] and ((p.vars or {})[16537] or 0)>=2 then
      local a=zone.actors[1]
      if a and a.script==5 then
        rows[#rows+1]={kind="reward",id=id..":story:5",item="TM62",count=1,
          x=a.x-left,y=a.y-top,taken=true,available=false}
      end
    elseif (id=="ZONE_114" or id=="ZONE_121") then
      local dragon=id=="ZONE_121"
      local a=zone.actors[dragon and 4 or 11]
      if a and a.script==1 and (p.badges or {})[dragon and 8 or 7]
          and ((p.inventory or {})[dragon and 409 or 406] or 0)>0 then
        rows[#rows+1]={kind="reward",id=id..":story:1",item=dragon and "TM82" or "TM79",count=1,
          x=a.x-left,y=a.y-top,taken=true,available=false}
      end
    elseif id=="ZONE_19" and (p.badges or {})[2] and ((p.vars or {})[16524] or 0)>0 then
      local a=zone.actors[0]
      if a and a.script==2 then
        rows[#rows+1]={kind="reward",id=id..":story:2",item="TM67",count=1,
          x=a.x-left,y=a.y-top,taken=true,available=false}
      end
    end
    local present,known={},{}
    for _,a in ipairs(field:actors(p)) do if not a.hidden then present[a.id]=a end end
    for _,m in ipairs(rows) do if m.kind=="trainer" and m.trainerId then known[m.trainerId]=true end end
    -- Hugo moves along the dragon when the approach trigger fires.
    -- His actor coordinates are a distance along a rail, not map tiles.
    if id=="ZONE_121" and not known[274] and ds.unovaRails and ds.unovaRails.spot then
      local a=present[9]
      if a and a.script==12 and a.rail==40 then
        local x,y=ds.unovaRails.spot(field,p,a.x,a.y,a.rail)
        if x and y then
          rows[#rows+1]={kind="trainer",id=id.."_obj_9",trainerId=274,
            name=ds:text(190,274),sprite=a.model,facing=a.dir,x=x-left,y=y-top,
            defeated=(p.defeatedTrainers or {})[274]==true}
        end
      end
    end
    for _,spec in ipairs(scriptedBattles[id]) do
      local a=present[spec.actor] or zone.actors[spec.actor]
      local trainer=spec.trainer or spec.versions[ds.game.version]
      if trainer and a and a.script==spec.script and not known[trainer] then
        local done=spec.badge and (p.badges or {})[spec.badge] or spec.flag and (p.flags or {})[spec.flag]
        rows[#rows+1]={kind="trainer",id=id.."_obj_"..spec.actor,trainerId=trainer,
          name=ds:text(190,trainer),sprite=a.look or a.model,facing=a.dir,
          x=a.x-left,y=a.y-top,defeated=not not done,absent=not present[spec.actor],
          later=not done and stage<spec.stage}
      end
    end
  end

  -- The four Pinwheel pursuit battles share a hide flag. Each win
  -- advances the next trigger, without changing defeatedTrainers.
  local pursuit={
    {actor=24,script=16,trigger=13,trainer=295},
    {actor=25,script=18,trigger=17,trainer=309},
    {actor=5,script=20,trigger=19,trainer=296},
    {actor=26,script=2000,trigger=21,trainer=297},
  }
  -- The common trainer script reads the gift at offset 18. Cache the
  -- item ID, never the victory state, so loading a save remains safe.
  local function rangerGift(ds,n)
    local game=ds.game
    local record=require("src.import.gen5.Binary").reader(game.cart:member("a/0/9/2",n))
    if record.size<20 then return end
    local class=record.u8(1)
    if class~=24 and class~=25 then return end
    local item=record.u16(18)
    if item>0 then return ds.records.name(game,"item",item) end
  end

  local function rangerRows(ds,id,rows)
    local seen={}
    for i=1,#rows do
      local m=rows[i]
      local n=m.trainerId
      if m.kind=="trainer" and m.defeated and n and not seen[n] then
        seen[n]=true
        ds.rangerGifts=ds.rangerGifts or {}
        if ds.rangerGifts[n]==nil then
          local ok,item=pcall(rangerGift,ds,n)
          ds.rangerGifts[n]=ok and item or false
        end
        local item=ds.rangerGifts[n]
        if item then
          rows[#rows+1]={kind="reward",id=id..":story:ranger:"..n,item=item,count=1,
            x=m.x,y=m.y,taken=true,available=false}
        end
      end
    end
  end

  local function forestRows(ds,id,left,top,rows)
    local field=ds.game.field
    local zone=field and field.zone and field:zone("zone:155")
    if not zone or not zone.actors or not ds.game.player then return end
    local p=ds:unovaProbe("zone:155")
    local vars=p.vars or {}
    local stage=vars[16554] or 0
    local present,known,triggers={},{},{}
    for _,a in ipairs(field:actors(p)) do if not a.hidden then present[a.id]=a end end
    for _,t in ipairs(zone.triggers or {}) do
      if t.var==16554 then triggers[t.script]=t end
    end
    local function receipt(key,item,x,y)
      rows[#rows+1]={kind="reward",id=id..":story:"..key,item=item,count=1,
        x=x,y=y,taken=true,available=false}
    end
    for i=1,#rows do
      local m=rows[i]
      if m.kind=="trainer" and m.trainerId and not known[m.trainerId] then
        known[m.trainerId]=true
      end
    end
    for i,spec in ipairs(pursuit) do
      local t=triggers[spec.trigger]
      local a=present[spec.actor] or zone.actors[spec.actor]
      if t and t.value==i-1 and a and a.script==spec.script and a.flag==549 then
        if not known[spec.trainer] then
          rows[#rows+1]={kind="trainer",id=id.."_obj_"..spec.actor,trainerId=spec.trainer,
            name=ds:text(190,spec.trainer),sprite=a.look or a.model,facing=a.dir,
            x=a.x-left,y=a.y-top,defeated=stage>=i,absent=not present[spec.actor],
            later=stage<i and (stage<i-1 or (vars[16525] or 0)<2)}
        end
        if i==4 and stage>=4 then receipt("moon", "MOON_STONE",t.x-left,t.y-2-top) end
      end
    end
  end

  -- Three Grunts guard the building, but only the middle one battles
  -- the player. All three leave together after the street encounter.
  local function casteliaStreet(ds,id,left,top,rows)
    local field=ds.game.field
    local zone=field and field.zone and field:zone("zone:31")
    local a=zone and zone.actors and zone.actors[2]
    if not a or a.script~=15 or a.flag~=796 or not ds.game.player then return end
    local p=ds:unovaProbe("zone:31")
    local stage=(p.vars or {})[16559] or 0
    if stage<2 then return end
    for _,m in ipairs(rows) do
      if m.kind=="trainer" and m.trainerId==552 then return end
    end
    for _,t in ipairs(zone.triggers or {}) do
      if t.script==8 and t.var==16559 and t.value==2 then
        local live=giftActor(field,p,{actor=2,script=15,flag=796})
        if live then a=live end
        rows[#rows+1]={kind="trainer",id=id.."_obj_2",trainerId=552,
          name=ds:text(190,552),sprite=a.look or a.model,facing=a.dir,
          x=a.x-left,y=a.y-top,defeated=stage>=3,absent=not live}
        return
      end
    end
  end

  -- The hideout uses a local script rather than the standard item table.
  function DS:casteliaBall(p,a)
    return p.map=="zone:56" and (p.vars or {})[16601]==2 and a and a.id==9
      and a.model==110 and a.script==2 and a.flag==843 and a.x==5 and a.y==4
  end

  local function hideoutRows(ds,id,left,top,rows)
    local field=ds.game.field
    local zone=field and field.zone and field:zone("zone:56")
    local a=zone and zone.actors and zone.actors[9]
    if not a or zone.script~=112 or not ds.game.player then return end
    local p=ds:unovaProbe("zone:56")
    if not ds:casteliaBall(p,a) then return end
    rows[#rows+1]={kind="reward",id=id..":story:1",item="YACHE_BERRY",count=1,
      x=7-left,y=9-top,taken=true,available=false}
    for _,m in ipairs(rows) do if m.id==id.."_obj_9" then return end end
    rows[#rows+1]={kind="item",id=id.."_obj_9",item="SMOKE_BALL",count=1,
      x=a.x-left,y=a.y-top,taken=(p.flags or {})[843]==true}
  end

  -- Two clowns appear only after stepping on their switches. Track
  -- their battle flags, since the switch variables reset on entry.
  local honeyBattles={
    [15]={actor=7,script=18,variable=16392,trainer=199,flag=130},
    [16]={actor=8,script=19,variable=16393,trainer=200,flag=131},
  }
  local function casteliaGym(ds,id,left,top,rows)
    local field=ds.game.field
    local zone=field and field.zone and field:zone("zone:29")
    if not zone or not zone.actors or not ds.game.player then return end
    local p=ds.game.player
    local known={}
    for _,m in ipairs(rows) do if m.trainerId then known[m.trainerId]=true end end
    for _,t in ipairs(zone.triggers or {}) do
      local spec=honeyBattles[t.script]
      local a=spec and zone.actors[spec.actor]
      if a and a.script==spec.script and t.var==spec.variable and t.value==0 and not known[spec.trainer] then
        known[spec.trainer]=true
        rows[#rows+1]={kind="trainer",id=id..":story:"..t.script,trainerId=spec.trainer,
          name=ds:text(190,spec.trainer),sprite=a.model,storyTrainer=true,
          x=t.x-left,y=t.y-top,defeated=(p.flags or {})[spec.flag]==true}
      end
    end
    local a=zone.actors[9]
    if not a or a.script~=20 then return end
    local done=(p.badges or {})[3]==true
    if not known[22] then
      rows[#rows+1]={kind="trainer",id=id.."_obj_9",trainerId=22,
        name=ds:text(190,22),sprite=a.model,facing=a.dir,
        x=a.x-left,y=a.y-top,defeated=done,later=not done and ((p.vars or {})[16599] or 0)<1}
    end
    if done and ((p.vars or {})[16559] or 0)>=4 then
      rows[#rows+1]={kind="reward",id=id..":story:20",item="TM76",count=1,
        x=a.x-left,y=a.y-top,taken=true,available=false}
    end
  end

  -- The two passengers appear only after boarding. Use the actual
  -- platform rather than their off-track actor positions.
  local passengers={[1]=67,[2]=69}
  local function nimbasaGym(ds,id,left,top,rows)
    local field,p=ds.game.field,ds.game.player
    local zone=field and field.zone and field:zone("zone:63")
    if not p or not zone or not zone.actors then return end
    local known={}
    for _,m in ipairs(rows) do if m.trainerId then known[m.trainerId]=true end end
    local ok,coaster=pcall(require,"src.core.game5.field.Coaster")
    local data=ok and coaster.load and coaster.load(field)
    if data then
      for slot,n in ipairs(passengers) do
        local spec=data.tracks[slot].trainer
        local station=spec and data.stations[spec.station]
        local actor=spec and zone.actors[spec.actor]
        if actor and station and spec.slot==slot and not known[n] then
          rows[#rows+1]={kind="trainer",id=id..":car:"..slot,trainerId=n,name=ds:text(190,n),
            sprite=actor.model,storyTrainer=true,x=station.x-left,y=station.y-top,
            defeated=coaster.trainerDefeated(p,slot)}
        end
      end
    end
    local leader=zone.actors[5]
    if not leader or leader.script~=1 or leader.model~=88 then return end
    local won=(p.badges or {})[4]==true
    if not known[23] then
      rows[#rows+1]={kind="trainer",id=id.."_obj_5",trainerId=23,name=ds:text(190,23),
        sprite=leader.model,facing=leader.dir,x=leader.x-left,y=leader.y-top,defeated=won,absent=won}
    end
    if won and ((p.vars or {})[16531] or 0)>0 then
      rows[#rows+1]={kind="reward",id=id..":story:1",item="TM72",count=1,
        x=leader.x-left,y=leader.y-top,taken=true,available=false}
    end
  end

  -- The native overview sees one deck. Keep the whole mine on the
  -- checklist while leaving off-deck trainers off the local map.
  local function driftveilGym(ds,id,left,top,rows)
    local field,p=ds.game.field,ds.game.player
    local zone=field and field.zone and field:zone("zone:97")
    if not p or not zone or not zone.actors then return end
    local known={}
    for _,m in ipairs(rows) do if m.trainerId then known[m.trainerId]=true end end
    for _,i in ipairs({13,14,15,17,22,0}) do
      local a=zone.actors[i]
      local leader=i==0
      local n
      if leader and a and a.script==1 and a.model==89 then n=24
      elseif not leader and a and a.script and a.script>3000 and a.script<=3615 then n=a.script-3000 end
      if n and not known[n] then
        local done=leader and (p.badges or {})[5] or not leader and (p.defeatedTrainers or {})[n]
        local visible=leader and p.map=="zone:97" and p.liftHeight==-944
        rows[#rows+1]={kind="trainer",id=id.."_obj_"..i,trainerId=n,name=ds:text(190,n),
          sprite=a.model,facing=a.dir,x=a.x-left,y=a.y-top,defeated=done==true,
          absent=not visible,offDeck=not visible}
      end
    end
  end

  -- Only Mickey records a trainer win. The other dancers move from
  -- their original maps to the fountain in either order.
  local dancers={
    ZONE_30={zone="zone:30",actor=0,script=1,trainer=600,flag=0},
    ZONE_35={zone="zone:35",actor=3,script=6,trainer=602,flag=700},
    ZONE_37={zone="zone:37",actor=1,script=2,trainer=601,flag=701},
  }
  local function danceRows(ds,id,left,top,rows)
    local spec=dancers[id]
    local field=ds.game.field
    local zone=field and field.zone and field:zone(spec.zone)
    local a=zone and zone.actors and zone.actors[spec.actor]
    if not a or a.model~=55 or a.flag~=spec.flag or a.script~=spec.script or not ds.game.player then return end
    local p=ds:unovaProbe(spec.zone)
    local stage=(p.vars or {})[16580] or 0
    local lead=spec.actor==0
    local moved=not lead and (p.flags or {})[spec.flag]==true
    if lead and stage>=4 then
      rows[#rows+1]={kind="reward",id=id..":reward:0",item="AMULET_COIN",count=1,
        actorId=id.."_obj_0",script=1,sprite=a.model,x=a.x-left,y=a.y-top,
        taken=stage>=5,available=stage==4}
    end
    for _,m in ipairs(rows) do if m.trainerId==spec.trainer then return end end
    rows[#rows+1]={kind="trainer",id=id.."_obj_"..spec.actor,trainerId=spec.trainer,
      name=ds:text(190,spec.trainer),sprite=a.model,facing=a.dir,x=a.x-left,y=a.y-top,
      defeated=moved or (p.defeatedTrainers or {})[spec.trainer]==true,
      later=not lead and not moved and stage<2,absent=moved}
  end

  -- Mark the middle of the walkable trigger, not the NPC's position
  -- after the cutscene. Bianca and Cheren use starter-specific teams.
  local rivals={
    ZONE_51={zone="zone:51",script=4,var=16556,stage=1,width=7,height=1,first=507,sprite=134},
    -- Both battles are part of one uninterrupted scene on Route 5.
    ZONE_329={zone="zone:329",script=1,var=16531,stage=1,width=1,height=5,first=90,sprite=7,
      followup={{trainer=401,sprite=154},{trainer=402,sprite=153}}},
    ZONE_326={zone="zone:326",script=6,var=16540,stage=1,width=7,height=1,first=403,sprite=7},
    ZONE_195={zone="zone:195",script=4,var=16539,stage=4,width=1,height=3,trainer=218,sprite=103},
    -- Giallo's four Grunts share one trigger and one story checkpoint.
    ZONE_212={zone="zone:212",script=1,var=16551,stage=7,width=1,height=5,trainer=305,sprite=98,
      followup={{trainer=306,sprite=98},{trainer=313,sprite=99},{trainer=307,sprite=98}}},
    ZONE_64={zone="zone:64",script=5,var=16526,stage=0,width=1,height=5,trainer=89,sprite=103},
  }
  local function storyTrainer(spec,vars)
    if not spec.first then return spec.trainer end
    local starter=vars[0x4030]
    if starter==0 or starter==1 or starter==2 then return spec.first+starter end
  end
  local function rivalEvent(ds,id,left,top,rows,spec)
    local field,p=ds.game.field,ds.game.player
    if not p then return end
    local vars=p.vars or {}
    local stage=vars[spec.var] or 0
    if stage<spec.stage then return end
    local trainer=storyTrainer(spec,vars)
    if not trainer then return end
    local zone=field and field.zone and field:zone(spec.zone)
    for _,m in ipairs(rows) do if m.trainerId==trainer then return end end
    for _,t in ipairs(zone and zone.triggers or {}) do
      if t.script==spec.script and t.var==spec.var and t.value==spec.stage
          and t.width==spec.width and t.height==spec.height and not t.rail then
        local key=id..":story:"..t.script
        local function add(n,sprite,followup)
          rows[#rows+1]={kind="trainer",id=followup and key..":"..n or key,trainerId=n,
            name=ds:text(190,n),sprite=sprite,storyTrainer=true,absent=followup,
            triggerId=followup and key or nil,
            x=t.x+math.floor(t.width/2)-left,y=t.y+math.floor(t.height/2)-top,
            defeated=stage>spec.stage}
        end
        add(trainer,spec.sprite)
        -- All cards lead to the same trigger. Only draw the rival there.
        for _,ally in ipairs(spec.followup or {}) do add(ally.trainer,ally.sprite,true) end
        return
      end
    end
  end

  -- The throne room has two consecutive story battles. Losing to
  -- Ghetsis leaves N beaten, with a different trigger for the rematch.
  local function throneBattles(ds,id,left,top,rows)
    local game=ds.game
    local p=game.player
    local zone=game.field and game.field:zone("zone:278")
    if not p or not zone or zone.script~=556 then return end
    local stage=(p.vars or {})[0x40b6] or 0
    local cleared=p.postgame or (p.flags or {})[0x960]
    local beaten=cleared or stage>=4
    local key=id..":story:N"
    local function add(n,sprite,x,y,done,followup)
      for _,m in ipairs(rows) do if m.trainerId==n then return end end
      rows[#rows+1]={kind="trainer",id=n==232 and id..":story:Ghetsis" or key,
        trainerId=n,name=ds:text(190,n),sprite=sprite,storyTrainer=true,
        -- During the catch the real dragon owns this tap target.
        x=x-left,y=y-top,defeated=not not done,absent=followup or stage==2,
        triggerId=followup and key or nil}
    end
    local x,y
    if stage==2 and not cleared then
      local dragon=zone.actors and zone.actors[4]
      if not dragon or dragon.script~=8 or dragon.model~=163 then return end
      x,y=dragon.x,dragon.y
    else
      local step=beaten and 5 or stage
      for _,t in ipairs(zone.triggers or {}) do
        if t.var==0x40b6 and t.value==step and t.width==5 and t.height==1 then
          x,y=t.x+2,t.y
          break
        end
      end
    end
    if not x then return end
    add(game.version=="white" and 586 or 587,103,x,y,beaten,false)
    add(232,100,x,y,cleared,not beaten)
  end

  local function unovaRewards(ds,id,left,top,rows)
    if ds.generation~=5 then return end
    -- The theater owner hands over the Prop Case during the compulsory
    -- lesson. There is no permanent actor to visit for this key item.
    local player=ds.game.player
    -- Juniper leaves after the gate scene. The receipt persists even
    -- after the player throws the Master Ball.
    if id=="ZONE_120" and player and (player.badges or {})[8]
        and ((player.vars or {})[16568] or 0)>=2 then
      rows[#rows+1]={kind="reward",id=id..":story:juniper",item="MASTER_BALL",count=1,
        x=430-left,y=139-top,taken=true,available=false}
    end
    -- Looker leaves the house immediately after the Super Rod scene.
    if id=="ZONE_390" and player and player.postgame and ((player.inventory or {})[447] or 0)>0 then
      rows[#rows+1]={kind="reward",id=id..":story:looker",item="SUPER_ROD",count=1,
        x=4-left,y=5-top,taken=true,available=false}
    end
    if id=="ZONE_77" and player and ((player.inventory or {})[578] or 0)>0 then
      rows[#rows+1]={kind="reward",id=id..":story:prop_case",item="PROP_CASE",count=1,
        x=14-left,y=16-top,taken=true,available=false}
    end
    rangerRows(ds,id,rows)
    if id=="ZONE_97" then driftveilGym(ds,id,left,top,rows) end
    if id=="ZONE_63" then nimbasaGym(ds,id,left,top,rows) end
    if id=="ZONE_29" then casteliaGym(ds,id,left,top,rows) end
    if id=="ZONE_56" then hideoutRows(ds,id,left,top,rows) end
    if id=="ZONE_31" then casteliaStreet(ds,id,left,top,rows) end
    if id=="ZONE_155" then forestRows(ds,id,left,top,rows) end
    if scriptedBattles[id] then scriptedRows(ds,id,left,top,rows) end
    if dancers[id] then danceRows(ds,id,left,top,rows) end
    if rivals[id] then rivalEvent(ds,id,left,top,rows,rivals[id]) end
    if id=="ZONE_278" then throneBattles(ds,id,left,top,rows) end
    if id==cheren.map then museumEvents(ds,id,left,top,rows) end
    local spec=steps[id]
    if spec then
      local x,y,done=stepEvent(ds,spec)
      local trainer=storyTrainer(spec,player and player.vars or {})
      if x and (not spec.first or trainer) then
        rows[#rows+1]={kind="reward",id=spec.id,item=spec.item,count=spec.count,
          stepGift=true,script=spec.script,x=x-left,y=y-top,available=not done,taken=done,
          battleId=trainer and spec.id..":battle"}
        if trainer then
          rows[#rows+1]={kind="trainer",id=spec.id..":battle",trainerId=trainer,
            name=ds:text(190,trainer),sprite=spec.sprite,storyTrainer=true,
            x=x-left,y=y-top,defeated=done}
        end
      end
    end
    routeThreeGift(ds,id,left,top,rows)
    pokemonGift(ds,id,left,top,rows)
    local world=ds.unovaWorld and ds.unovaWorld.world
    local map=world and world.map and world.map(ds.game,id)
    -- The pitcher throws TM56 during the Route 9 entrance scene.
    -- Talking to him afterwards only repeats the explanation.
    if id=="ZONE_348" and map and player and ((player.inventory or {})[383] or 0)>0 then
      local field=ds.game.field
      local zone=field and field.zone and field:zone(map)
      local a=zone and zone.actors and zone.actors[8]
      if a and a.script==5 then
        rows[#rows+1]={kind="reward",id=id..":story:5",item="TM56",count=1,
          actorId=id.."_obj_8",script=a.script,sprite=a.model,
          x=a.x-left,y=a.y-top,taken=true,available=false}
      end
    end
    local specs=map and gifts(ds,id,map)
    if not specs then return end
    local p=ds:unovaProbe(map)
    for _,spec in ipairs(specs) do
      local done=received(p,spec)
      local actor=not done and giftActor(ds.game.field,p,spec)
      local x,y=(actor and actor.x or spec.x)-left,(actor and actor.y or spec.y)-top
      local battleId
      -- Bronius calls two Grunts in one conversation. Both disappear
      -- after the same scene, without individual trainer defeat flags.
      if id=="ZONE_197" and spec.postgame and p.postgame then
        -- Use the live sage's object key so its tap replaces the alert.
        battleId=id.."_obj_"..spec.actor
        for i,n in ipairs({599,597}) do
          rows[#rows+1]={kind="trainer",id=i==1 and battleId or battleId..":2",trainerId=n,
            name=ds:text(190,n),sprite=i==1 and 98 or 99,storyTrainer=true,
            talk={mapId=id,objectId=spec.actor,script=spec.script},
            triggerId=i==2 and battleId or nil,absent=i==2 or not actor,
            x=x,y=y,defeated=not not done}
        end
      end
      rows[#rows+1]={kind="reward",id=spec.id,item=spec.item,count=spec.count,
        actorId=id.."_obj_"..spec.actor,script=spec.script,sprite=spec.sprite,
        x=x,y=y,battleId=battleId,
        available=not not actor,taken=done}
    end
  end

  function DS:unovaGiftActor(row)
    if row.kind=="pokemon" then
      if (row.mapId~="ZONE_152" and row.mapId~="ZONE_388") or row.id~=row.mapId..":offer:0" or row.actorId~=row.mapId.."_obj_0"
          or row.script~=1 or #self.game.player.party>=6 then return end
      local actor,n=pokemonGift(self,row.mapId,0,0,{})
      if actor and row.species==self.records.name(self.game,"species",n) then return actor end
      return
    end
    if row.id=="ZONE_30:reward:0" then
      if row.mapId~="ZONE_30" or row.actorId~="ZONE_30_obj_0" or row.script~=1
          or row.itemId~="AMULET_COIN" or row.kind~="item" then return end
      local p=self:unovaProbe("zone:30")
      local a=giftActor(self.game.field,p,{actor=0,script=1,flag=0,variable=16580,ready=4})
      if a and a.model==55 then return a end
      return
    end
    if row.id~=bianca.id then
      local world=self.unovaWorld and self.unovaWorld.world
      local map=world and world.map and world.map(self.game,row.mapId)
      if not map then return end
      for _,spec in ipairs(gifts(self,row.mapId,map) or {}) do
        if row.id==spec.id and row.itemId==spec.item and row.script==spec.script
            and row.actorId==row.mapId.."_obj_"..spec.actor then
          local p=self:unovaProbe(map)
          if not received(p,spec) then return giftActor(self.game.field,p,spec) end
        end
      end
      return
    end
    local spec=bianca
    if row.mapId~=spec.map or row.id~=spec.id or row.itemId~=spec.item
        or row.actorId~=spec.map.."_obj_"..spec.actor or row.script~=spec.script then return end
    return giftActor(self.game.field,self:unovaProbe("zone:321"),spec)
  end

  -- A stamp scan needs only objects. Game5 builds the terrain rows
  -- lazily, so skip sampling every tile on every map in the region.
  local function unovaMarkers(world,ds,id)
    local game=ds.game
    local map=world.map(game,id)
    if not map then return end
    local view,source=world.overview(game,map,true)
    if not view or not source then return end
    local markers={}
    copyMarkers(source,view.left,view.top,markers)
    cityMarkers(ds,id,view.left,view.top,markers)
    indoorChallenges(ds,id,view.left,view.top,markers)
    routeThreeTwins(ds,id,view.left,view.top,markers)
    unovaRewards(ds,id,view.left,view.top,markers)
    return markers
  end

  function DS:readMap(id, detailRequested)
    local ok, view = pcall(self.mod.world.mapOverview, self.mod.world, id, { taken = true, detail = not id or detailRequested == true })
    if not ok or type(view) ~= "table" or not view.rows then return nil end
    local x0, y0 = view.x0 or 0, view.y0 or 0
    local left, top = x0 - (view.originX or 0), y0 - (view.originY or 0)
    local right,bottom=view.width,view.height
    local field=self.generation==5 and self.game.field
    if field and field.room and self.lifecycle and self.lifecycle.mapNumber and left==0 and top==0 and x0==0 and y0==0 then
      local map=self.lifecycle.mapNumber(self.game,view.mapId)
      local probe=map and self:unovaProbe(map)
      -- Gate block 514 treats unused space past the walls as floor.
      -- P2 Laboratory has a second, disconnected block below its room.
      -- Clip only the trailing padding so actor coordinates stay intact.
      if probe and right==32 and bottom==32 and field:room(probe)==514 then
        right,bottom=17,10
      elseif probe and right==32 and bottom==64 and view.mapId=="ZONE_239" then
        right,bottom=12,11
      end
    end
    local bounds=right<view.width and {width=right,height=bottom} or nil
    local rows, markers, present = {}, {}, {}
    local detail = view.detailRows and {}
    if detail then for y = top + 1, bottom do detail[#detail + 1] = view.detailRows[y]:sub(left + 1,right) end end
    for y = top + 1, bottom do rows[#rows + 1] = view.rows[y]:sub(left + 1,right) end
    copyMarkers(view.markers,x0,y0,markers,present)
    cityDoors(self,view,rows,detail,x0,y0,markers,present)
    cityMarkers(self,view.mapId,x0,y0,markers,present)
    indoorChallenges(self,view.mapId,x0,y0,markers,present)
    routeThreeTwins(self,view.mapId,x0,y0,markers,present)
    unovaRewards(self,view.mapId,x0,y0,markers)
    return { mapId = view.mapId, width = right - left, height = bottom - top, rows = rows, detailRows = detail,
      markers = present, roomBounds = bounds }, markers, x0, y0
  end

  local function markerReading(markers)
    local done, later = 0, 0
    for _, marker in ipairs(markers) do
      if marker.defeated or marker.taken then done = done + 1 end
      if marker.later then later = later + 1 end
    end
    return { rows = markers, done = done, later = later, at = love.timer.getTime() }
  end

  function DS:noteMarkers(id, markers)
    local current = markerReading(markers)
    local before = self.readings[id]
    -- Route 2 and the Dreamyard share Ultra Ball script 8003. A pickup
    -- at either end also changes the other area's cached checklist.
    local other=id=="ZONE_321" and "ZONE_152" or id=="ZONE_152" and "ZONE_321"
    local changed=false
    if other and self.readings[other] then
      local flags=self.game.player and self.game.player.flags
      local sign=other=="ZONE_152" and "ZONE_152_hidden_1" or "ZONE_321_hidden_3"
      for _,row in ipairs(self.readings[other].rows) do
        if flags and row.id==sign and row.item=="ULTRA_BALL" and row.taken~=(flags[903]==true) then
          self.readings[other]=nil
          changed=true
          break
        end
      end
    end
    if changed or not before or before.done ~= current.done or before.later ~= current.later or #before.rows ~= #markers then
      self.progressKey = (self.progressKey or 0) + 1
    end
    self.readings[id] = current
  end

  function DS:reading(id)
    local kept = self.readings[id]
    if kept and (id == self.world.map.id or love.timer.getTime() - kept.at < LASTS) then return kept.rows end
    local world=self.unovaWorld and self.unovaWorld.world
    local markers
    if world and world.map and world.overview then
      local ok,result=pcall(unovaMarkers,world,self,id)
      if ok then markers=result end
    end
    if not markers then
      local _,rows=self:readMap(id)
      markers=rows
    end
    self.readings[id] = markerReading(markers or {})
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

  -- Unova pairs share a defeat flag. Keep both actors on the map,
  -- but list the battle only once, just as the stamp checklist does.
  function DS:trainerEntries(rows)
    local entries,seen={},{}
    for _,row in ipairs(rows) do
      local group=row.choiceGroup
      if not group or not seen[group] then
        entries[#entries+1]=row
        if group then seen[group]=row end
      else
        row.key=seen[group].key
      end
    end
    return entries
  end

  -- Keep these visible to the normal discovery rules. Only the snow
  -- opens an approach tile, even if the player already scanned the sign.
  local snowItems={
    ZONE_113_obj_15=true, ZONE_113_hidden_4=true, ZONE_113_hidden_5=true,
    ZONE_113_hidden_6=true, ZONE_113_hidden_7=true,
    ZONE_199_hidden_1=true, ZONE_205_obj_5=true,
  }
  function DS:needsSnow(id)
    local p=self.game.player
    return not self.four and snowItems[id] and p and p.season and p.season~=4
  end

  function DS:areaRows(maps, checkpoint)
    self:refreshMarkers()
    local out, seen = { {}, {}, {}, {} }, {}
    for _, id in ipairs(maps) do
      for _, marker in ipairs(self:reading(id)) do
        local section = marker.kind == "trainer" and 1 or marker.kind == "item" and 2 or marker.kind == "hidden" and 3
        if marker.kind=="pokemon" and marker.number then
          local species=self.records.name(self.game,"species",marker.number)
          local def=self.data.pokemon[species]
          if def then
            local full=#self.game.player.party>=6
            local available=marker.visible and not full
            out[4][#out[4]+1]={id=marker.id,mapId=id,kind="pokemon",gift=true,actorId=marker.actorId,dsGift=true,script=1,
              x=marker.x,y=marker.y,sprite=marker.sprite,mapVisible=marker.visible,
              species=species,order=marker.isEgg and 0 or marker.number,isEgg=marker.isEgg,
              label=marker.isEgg and self.translate("EGG") or def.name,level=marker.level,
              done=marker.taken,noRoom=full,available=available,
              status=marker.taken and "RECORDED" or available and "READY" or "LATER"}
          end
        elseif marker.kind=="reward" then
          local item=marker.item=="FOSSIL_CHOICE" and {name="Fossil"} or self.data.items[marker.item]
          if item then
            out[2][#out[2]+1]={id=marker.id,mapId=id,kind="item",itemId=marker.item,
              gift=true,dsGift=true,stepGift=marker.stepGift,actorId=marker.actorId,script=marker.script,
              x=marker.x,y=marker.y,sprite=marker.sprite,mapVisible=marker.available,battleId=marker.battleId,
              label=item.name..(marker.count>1 and " x"..marker.count or ""),done=marker.taken,available=marker.available,
              status=marker.taken and "RECORDED" or marker.available and "READY" or "LATER"}
          end
        elseif section then
          local item = marker.item and self.data.items[marker.item]
          local label = section == 1 and (marker.name or "TRAINER") or item and item.name
            or section == 2 and "ITEM" or "HIDDEN ITEM"
          if (marker.count or 1) > 1 then label = label .. " x" .. marker.count end
          out[section][#out[section] + 1] = { id = marker.id or marker.kind .. ":" .. marker.x .. ":" .. marker.y,
            mapId = id, facing = marker.facing, sprite = marker.sprite, label = label, kind = marker.kind,
            itemId = marker.item, x = marker.x, y = marker.y, available = not marker.later,
            absent=marker.absent,status=marker.later and "LATER"
              or not marker.taken and self:needsSnow(marker.id) and "WINTER ONLY" or nil,
            storyTrainer=marker.storyTrainer,triggerId=marker.triggerId,offDeck=marker.offDeck,talk=marker.talk,
            location=marker.offDeck and "OTHER FLOOR" or marker.storyTrainer and "STORY EVENT" or nil,
            choiceGroup = marker.trainerId and "trainer:" .. marker.trainerId
              or section==3 and marker.item=="RARE_CANDY"
                and (marker.id=="ZONE_321_hidden_4" or marker.id=="ZONE_321_hidden_5")
                and "ZONE_321:hidden:904" or nil,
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
