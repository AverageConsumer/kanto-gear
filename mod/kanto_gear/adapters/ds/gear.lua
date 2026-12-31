return function(DS)
  local CARDS = { { "clock", "CLOCK", "pg_clock" }, { "map", "MAP", "map" },
    { "phone", "PHONE", "pg_phone" }, { "radio", "RADIO", "pg_radio" } }
  local DAYS = { "SUNDAY", "MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY" }
  local PHONE_PAGE = 4

  -- Identity matters: a later ring from the same person is a new call.
  function DS:incomingCall()
    local phone = self.four and self.game.phone
    if phone and phone.ring and phone.player == self:player() then return phone.ring end
  end

  function DS:answerCall(ring)
    if not ring or ring ~= self:incomingCall() then return false end
    -- FieldMenu answers the live ring before considering any outgoing id.
    self.gearRead = nil
    return self.mod.world:openGear("phone")
  end

  function DS:gear()
    local player = self:player()
    if not self.four or not self.mod.world.gear or not player then return nil end
    local now, kept = love.timer.getTime(), self.gearRead
    local ring = self:incomingCall()
    if kept and kept.owner == player and kept.ring == ring and now < kept.expires then return kept.gear end
    local ok, gear = pcall(self.mod.world.gear, self.mod.world)
    self.gearRead = { owner = player, ring = ring, expires = now + 0.25, gear = ok and type(gear) == "table" and gear or nil }
    return self.gearRead.gear
  end

  -- GetPhoneContactGiftItem clears the reservation before checking the
  -- bag. Read the stored roll without consuming it or rolling another.
  function DS:phoneGift(contact)
    local p=self:player()
    if not self.four or not p or not p.phone or not p.phone.gifts then return end
    local item=require("src.core.game4.Calls").gift(p,contact)
    if item>0 then return item,self.inventory.space(p,item)==0 end
  end

  function DS:trainerGift(actor)
    local p=self:player()
    if not self.four or not actor.trainer or not p or not p.phone or not p.phone.gifts
        or not next(p.phone.gifts) then return end
    local entry=require("src.core.game4.Calls").trainer(self.game.cart,actor.trainer)
    if entry and entry.map==p.map then
      local item,full=self:phoneGift(entry.id)
      if item then return item,full,entry.id end
    end
  end

  -- Mart script 10202 always serves the oldest parcel. The adjacent
  -- Mystery Gift courier (10201) has an independent queue.
  function DS:momParcel()
    local p=self:player()
    if not self.four or not p or not p.phone or not p.phone.mom then return end
    local calls=require("src.core.game4.Calls")
    local queue=calls.parcels(p)
    if not queue[1] then return end
    local item,count=queue[1][1],queue[1][2]
    return item,self.inventory.space(p,item)<count,count,queue,self:text(calls.entry(self.game.cart,0).bank,0)
  end

  function DS:parcelLabel(item,count)
    local name=self.inventory.name(self.game.cart,item)
    return count>1 and count.." x "..name or name
  end

  -- Only read presents already held by this save. Profile.get otherwise
  -- initializes a new store. The host skips unsupported cards itself.
  function DS:waitingGift()
    local p=self:player()
    if not self.four or not p or not p.mysteryGift or not p.mysteryGift.gifts
        or not next(p.mysteryGift.gifts) then return end
    local gifts=require("src.core.game4.MysteryGift")
    local gift,slot=gifts.next(p)
    if gift then return gift,not gifts.fits(p,gift),slot end
  end

  function DS:giftSpaceReason(gift)
    return gift.kind==3 and "NEED SPACE" or "PARTY FULL"
  end

  function DS:waitingLabel(gift,policy)
    if not policy or not policy.gifts then return self.translate("A GIFT") end
    if gift.kind==3 then return self.inventory.name(self.game.cart,gift.item) end
    if gift.kind==7 then return self.translate("EGG") end
    local species=self.records.name(self.game,"species",gift.species)
    local def=species and self.data.pokemon[species]
    local dex=self.save.pokedex
    if def and (policy.species or dex and dex.seen and dex.seen[species]) then return def.name end
    return self.translate("POKEMON")
  end

  function DS:phoneGiftRows(id,rows,policy)
    local p,origin=self:player(),self.origin
    if not p or not origin or origin.mapId~=id or self.ids.map(p.map)~=id then return end
    local parcel,blocked,count,_,mom=self:momParcel()
    local gift,tight,slot=self:waitingGift()
    if not gift and not parcel and (not p.phone or not p.phone.gifts or not next(p.phone.gifts)) then return end
    local seen={}
    local function add(actor,key,label,giver,item,full,fields)
      local row={id=id..":"..key,mapId=id,kind="item",label=label,giver=giver,
        itemId=item and self.records.name(self.game,"item",item),
        actorId=id.."_obj_"..actor.id,npc=actor,script=actor.script,sprite=actor.sprite,
        x=actor.x-origin.x,y=actor.z-origin.y,dsGift=true,gift=true,repeatable=true,
        mapVisible=true,available=true,noRoom=full,
        status=full and (fields.wonderGift and self:giftSpaceReason(fields.wonderGift) or "NEED SPACE") or "READY"}
      for k,v in pairs(fields) do row[k]=v end
      rows[#rows+1]=row
    end
    for _,actor in ipairs(self.game.world:objects(p.map)) do
      local item,full,contact=self:trainerGift(actor)
      if parcel and actor.script==10202 and self.game.world:level(p.map,actor,p.y) then
        add(actor,"parcel:"..parcel..":"..count,self:parcelLabel(parcel,count),mom,parcel,blocked,
          {parcel=parcel,parcelCount=count})
      elseif gift and actor.script==10201 and self.game.world:level(p.map,actor,p.y) then
        add(actor,"card:"..slot..":"..gift.id,self:waitingLabel(gift,policy),self.translate("MYSTERY GIFT"),
          gift.kind==3 and gift.item or nil,tight,{wonderGift=gift,wonderSlot=slot})
      elseif item and not seen[contact] and self.game.world:level(p.map,actor,p.y) then
        seen[contact]=true
        local entry=require("src.core.game4.Calls").entry(self.game.cart,contact)
        add(actor,"phone:"..contact..":"..item,self.inventory.name(self.game.cart,item),
          self:text(entry.bank,0),item,full,{phoneItem=item,contact=contact})
      end
    end
  end

  -- Saffron Dojo people use ordinary event scripts, not trainer objects.
  -- Each script clears its own phone contact after a victory.
  local dojo = { [5]=17,[6]=26,[7]=27,[8]=28,[9]=29,[10]=30,[11]=31,[12]=32,
    [13]=33,[14]=34,[15]=35,[16]=18,[17]=36,[18]=37,[19]=38,[20]=39 }

  function DS:explorerRematches(id, rows)
    for _, row in ipairs(rows) do row.rematch=nil end
    local p, origin = self:player(), self.origin
    if not p or not origin or origin.mapId~=id or self.ids.map(p.map)~=id then return end
    local seeking=type(p.phone)=='table' and p.phone.seeking
    if not seeking or not next(seeking) then return end
    local Calls=require("src.core.game4.Calls")
    local waiting={}
    for key, active in pairs(seeking) do
      local contact=tonumber(key)
      local entry=active and contact and Calls.entry(self.game.cart,contact)
      if entry and entry.map==p.map and (contact~=16 or Calls.time(os.date("*t").hour)==1) then
        waiting[entry.trainer]=contact
      end
    end
    if not next(waiting) then return end
    local byId={}
    for _, row in ipairs(rows) do byId[row.id]=row end
    for _, o in ipairs(self.game.world:objects(p.map)) do
      local key=id.."_obj_"..o.id
      local leader=p.map==398 and dojo[o.script]
      if leader and Calls.seeking(p,leader) then
        local entry=Calls.entry(self.game.cart,leader)
        rows[#rows+1]={id=key,mapId=id,kind="trainer",label=self:text(entry.bank,0),
          x=o.x-origin.x,y=o.z-origin.y,facing=o.dir,sprite=o.sprite,rematch=true,available=true}
      elseif o.trainer and waiting[o.trainer] and byId[key] then
        -- Keep the first victory for stamps and route totals.
        byId[key].rematch=true
      end
    end
    -- Bring invitations to the first page without reordering other rows.
    local at=1
    for i,row in ipairs(rows) do
      if row.rematch then
        if at~=i then table.insert(rows,at,table.remove(rows,i)) end
        at=at+1
      end
    end
  end

  function DS:gearUnlocked(target)
    local gear = self:gear()
    if not gear or not target or target == "clock" then return gear ~= nil end
    for _, card in ipairs(gear.cards or {}) do if card == target then return true end end
    return false
  end

  function DS:openGearMap()
    -- The host answers any live call before opening a requested card.
    if self:incomingCall() or not self:gearUnlocked("map") then return false end
    return self.mod.world:openGear("map")
  end

  function DS:gearDevice(target)
    return { ds = self, card = target, index = 1, page = 1, stopRadio = function() end }
  end

  -- WorldAPI.tuneRadio starts the sound and immediately closes its
  -- device. Run the native broadcast while this card is visible so the
  -- player gets the dialogue and the game records hearing Buena. Leave
  -- audio to WorldAPI and don't attach the host's controller input.
  function DS:stepRadio(device, dt)
    local gear = device.card == "radio" and self:gear()
    local current
    for _, row in ipairs(gear and gear.stations or {}) do
      if row.playing then current = row; break end
    end
    local p, radio = self:player(), device.broadcast
    if not current or not p then device.broadcast = nil; return end
    if not radio or radio.player ~= p or radio.preset ~= current.id or radio.location ~= p.map
        or radio.programme ~= current.show then
      radio = require("src.core.game4.Gear").new(self.game.cart, p).radio
      device.broadcast = radio
      if not radio then return end
      radio.preset, radio.location, radio.programme = current.id, p.map, current.show
      radio:enter()
      radio:start()
    end
    radio:update(dt or 1/60)
  end

  function DS:gearView(device, view, active, allowTravel)
    local gear, tr = self:gear(), self.translate
    if not gear then return nil end
    local m = { mode = device.card and "card" or "strip", card = device.card, cards = {}, cardIndex = device.index }
    for index, card in ipairs(CARDS) do
      if card[1] == "clock" or self:hasCard(gear, card[1]) then
        if card[1] == "map" and allowTravel and not self:incomingCall() then m.travel = true end
        m.cards[#m.cards + 1] = { id = card[1], index = index, label = tr(card[2]), icon = card[3] }
      end
    end
    if m.mode == "strip" or m.card == "clock" then
      local date = os.date("*t")
      m.clock = { hour = date.hour, minute = date.min, h12 = (date.hour + 11) % 12 + 1, pm = date.hour >= 12,
        day = tr(DAYS[date.wday]) }
    elseif m.card == "phone" then
      local rows, signal = {}, #gear.contacts == 0
      local ring = self:incomingCall()
      local changed = device.ring ~= ring
      if changed then device.contact, device.ring = nil, ring end
      for slot, row in ipairs(gear.contacts) do
        if changed and ring and ring.contact == row.id then device.page = math.ceil(slot / PHONE_PAGE) end
        signal = signal or row.canCall == true
        local mark = gear.ringing == row.id and "CALL" or row.wantsRematch and "REMATCH" or row.hasGift and "GIFT"
        rows[slot] = { slot = slot, id = row.id, name = tostring(row.name), selected = gear.ringing == row.id or device.contact == row.id,
          class = mark and tr(mark) or row.trainerClass }
      end
      m.phonePages = math.max(1, math.ceil(#rows / PHONE_PAGE))
      device.page = math.min(device.page, m.phonePages)
      m.phonePage, m.phone = device.page, { rows = rows, signal = signal }
      if device.contact then
        m.phone.submenu, m.busy = { cursor = 1, entries = { tr(ring and "ANSWER" or "CALL"), tr("CANCEL") } }, true
      end
    elseif m.card == "radio" then
      local stations, playing = {}, nil
      for index, row in ipairs(gear.stations) do
        stations[index] = { id = row.id, name = tostring(row.name), frequency = "", current = row.playing == true }
        if row.playing then playing = index end
      end
      -- HeartGold has dial positions, not Gen 2 frequencies. Show the
      -- selected preset number and keep the host's programme title.
      m.radio = { stations = stations, frequency = playing and ("%02d"):format(playing) or "",
        name = playing and stations[playing].name or (#stations == 0 and tr("NO SIGNAL") or tr("OFF")),
        canTuneDown = #stations > 0, canTuneUp = #stations > 0 }
      local radio = device.broadcast
      if playing and radio and radio.preset == stations[playing].id then
        m.radio.lines = radio.lines
      end
      device.playing = playing
    end
    view = view or { screenId = "CompanionMenu", nativeKey = "DS:pokegear", title = "POKéGEAR", fixedLayout = true, index = 1,
      items = {}, update = function() end }
    view.valid, view.pokegearModel = active, m
    return view
  end

  function DS:hasCard(gear, id)
    for _, card in ipairs(gear.cards or {}) do if card == id then return true end end
    return false
  end

  function DS:applyGear(device, model, action, arg)
    local world = self.mod.world
    self.gearRead = nil
    if action == "back" then
      if device.contact then device.contact = nil
      elseif device.card then device.card = nil
      else return "close" end
    elseif action == "open" or action == "switch" then
      if arg.id == "map" then self:openGearMap(); return end
      device.card, device.index, device.contact = arg.id, arg.index, nil
    elseif action == "contact" then
      if self.world and self:busy() then return end
      local ring = self:incomingCall()
      if ring ~= device.ring or ring and ring.contact ~= arg.id then return end
      device.contact = arg.id
    elseif action == "submenu" then
      local id = device.contact
      device.contact = nil
      if arg == 1 and id ~= nil and device.ring == self:incomingCall() then
        if device.ring then
          if device.ring.contact == id then self:answerCall(device.ring) end
          return
        end
        local ok, why = world:openGear("phone", id)
        if not ok then self.mod.log:warn("call refused: %s", tostring(why)) end
      end
    elseif action == "station" then
      world:tuneRadio(not arg.current and arg.id or nil)
    elseif action == "tune" then
      local stations = model.radio.stations
      if #stations==0 then return end
      local next = ((device.playing or (arg == "up" and 0 or 1)) - 1 + (arg == "up" and 1 or -1)) % #stations + 1
      if stations[next] then world:tuneRadio(stations[next].id) end
    elseif action == "phone_prev" or action == "phone_next" then
      device.page = (device.page - 1 + (action == "phone_next" and 1 or -1)) % model.phonePages + 1
    end
  end
end
