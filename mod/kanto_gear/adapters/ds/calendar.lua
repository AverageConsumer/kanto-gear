return function(DS)
  local TAGS = { sibling = "GIFT", gift = "GIFT", contest = "EVENT", haircut = "SERVICE", shop = "SHOP", pokemon = "WILD",
    scene = "WILD", outbreak = "WILD", cruise = "BATTLE", battle = "BATTLE", trade = "TRADE" }
  local TITLES = { BUG_CONTEST_1 = "BUG-CATCHING CONTEST", BUG_CONTEST_2 = "BUG-CATCHING CONTEST",
    HAIRCUT_OLDER = "HAIRCUT BROTHERS", HAIRCUT_YOUNGER = "HAIRCUT BROTHERS", HERB_SHOP = "MERCHANT",
    BARGAIN_SHOP = "MERCHANT", RETURN_FRUSTRATION = "A GIFT", ANVILLE_TRADERS = "TRADE" }
  local ORDER = { rematch = 1, phone_gift = 2, call = 3, kurt = 3, buena = 4, sibling = 3, gift = 4, pokemon = 5, outbreak = 6, scene = 7, contest = 8,
    cruise = 9, ferry = 9, battle = 10, haircut = 11, shop = 12, trade = 13, berries = 3, water = 4, ripening = 14 }

  local function has(list, value)
    for _, entry in ipairs(list or {}) do if entry == value then return true end end
    return false
  end
  local function proper(id)
    return (id:lower():gsub("_", " "):gsub("(%a)(%a*)", function(a, b) return a:upper() .. b end))
  end

  -- The game advances Berry Pots lazily on opening the case. Project
  -- that update on a private copy, never on the player's pots or clock.
  local function berryRows(ds,model,clock)
    local g,tr=ds.game,ds.translate
    local saved=g and g.player and g.player.berryPots
    if not saved or not saved.pots or not next(saved.pots) then return end
    local pots=require("src.core.game4.BerryPots")
    local place=ds.inventory.name(g.cart,470)
    local groups={}
    local function add(kind,title,status,line,index,minutes)
      local offset=minutes and math.floor((clock.hour*60+(clock.minute or 0)+minutes)/1440) or 0
      if offset>6 then return end
      local day=(model.weekday+offset)%7
      local group=kind..":"..(minutes or 0)
      local row=groups[group]
      if not row then
        local key="pots:"..kind..(minutes and ":"..index or "")
        row={kind=kind,key=key,tag="BERRIES",day=day,place=place,title=tr(title),
          state=offset==0 and (minutes and "later" or "open") or nil,facts={},detailItems={},inMinutes=minutes}
        if minutes then
          row.right=minutes<60 and tr("IN %d MIN"):format(minutes) or tr("IN %d H"):format(math.ceil(minutes/60))
          row.status=tr("RIPE %s"):format(row.right)
        else
          row.status=tr(status)
          model.now[#model.now+1]=row
        end
        groups[group]=row
        model.days[day][#model.days[day]+1]=row
        if offset==0 then model.today[#model.today+1]=row end
      end
      row.detailItems[#row.detailItems+1]=line
    end
    for i=1,pots.count do
      local key=tostring(i)
      local source=saved.pots[key]
      if source and pots.stage(source)>0 then
        local copy={}
        for k,v in pairs(source) do copy[k]=v end
        local preview={berryPots={time=saved.time,pots={[key]=copy}}}
        pots.pass(g.cart,preview)
        local pot=pots.pot(preview,i)
        if pot then
          local line=i..". "..ds.inventory.name(g.cart,pots.item(pot))
          if pot.stage==pots.ripe then
            add("berries","READY TO PICK","PICK THEM UP",line.." x"..pot.yield,i)
          else
            if pots.soil(pot)<2 then
              add("water","WATER BERRIES","WATER THEM FOR MORE BERRIES",line.."  "..pot.water.."%",i)
            end
            -- Let the native growth rules apply mulch and stage timing.
            local minutes=0
            for stage=pot.stage,pots.ripe-1 do
              local step=math.max(1,pot.minutes)
              minutes=minutes+step
              pots.grow(g.cart,preview,step)
            end
            add("ripening","NEXT HARVEST",nil,line,i,minutes)
          end
        end
      end
    end
  end

  -- The Azalea and Radio Tower scripts use daily flags. Reading them
  -- also respects the host's clock rollback rules.
  local balls = { [0]=493, 498, 494, 497, 496, 492, 495 }
  -- The first Olivine departure checks the ticket instead of the
  -- weekday. The regular timetable starts after leaving the first ship.
  local function ferryRows(ds,model,policy,known,names)
    local p=ds:player()
    if not p or not p.flags or not p.flags["2404"] then return end
    local vars=p.vars or {}
    local first=(vars["16587"] or 0)<7
    if first and ds.inventory.count(p,456)==0 then return end
    local aboard=p.map and (p.map>=307 and p.map<=311 or p.map==328 or p.map==329)
    local function sailing(port,from,to,days)
      local id=ds.ids.map(port)
      if not policy.schedule and not known(id) then return end
      local when={}
      for _,day in ipairs(days) do when[#when+1]=ds.translate(names[day+1]) end
      local facts={{"WHEN",first and ds.translate("ANY TIME") or table.concat(when,", ")}}
      local dest=ds.ids.map(to)
      if policy.schedule or known(dest) then facts[#facts+1]={"DESTINATION",ds:mapName(dest)} end
      for _,day in ipairs(days) do
        local row={kind="ferry",key="ferry:"..port,tag="SERVICE",title=ds:mapName(ds.ids.map(307)),
          mapId=id,place=ds:mapName(ds.ids.map(from)),facts=facts,day=day}
        if day==model.weekday then
          if not aboard then
            row.state="open"
            model.now[#model.now+1]=row
          else row.status=ds.translate("ON BOARD") end
          model.today[#model.today+1]=row
        end
        model.days[day][#model.days[day]+1]=row
      end
    end
    if first then
      if not aboard then sailing(240,77,54,{0,1,2,3,4,5,6}) end
    else
      sailing(240,77,54,{1,5})
      sailing(386,54,77,{0,3})
    end
  end

  local function dailyRows(ds, model, clock)
    local p, tr = ds.game and ds.game.player, ds.translate
    if not p then return end
    local flags = p.flags or {}
    local function add(row)
      row.key, row.day = row.kind, model.weekday
      local day = model.days[row.day]
      day[#day+1] = row
      model.today[#model.today+1] = row
      if row.state == "open" then model.now[#model.now+1] = row end
    end
    local order = p.kurt
    local ball = order and balls[order.apricorn]
    if ball and (order.quantity or 0)>0 then
      local busy = flags["2722"]
      local id = ds.ids.map(164)
      add { kind="kurt", tag="BALLS", mapId=id, place=ds:mapName(id), facts={},
        title=tr(busy and "BALLS READY TOMORROW" or "BALLS ARE READY"),
        state=busy and "later" or "open",
        detailItems={ds.inventory.name(ds.game.cart,ball).." x"..order.quantity} }
    end

    -- Buena needs both cards. Once heard the password can be given
    -- outside broadcast hours. A wrong answer also uses today's attempt.
    local tower = (p.vars or {})["16503"] or 0
    if not p.radioCard or (tower>=2 and tower<=4) or ds.inventory.count(p,472)==0 then return end
    local id = ds.ids.map(186)
    local row = {kind="buena", tag="EVENT", title=tr("BUENA'S PASSWORD"),
      mapId=id, place=ds:mapName(id), facts={}}
    if flags["2723"] then
      row.state="done"
    elseif flags["2742"] then
      row.state, row.right="open", row.place
    else
      local hour=clock.hour
      local from=hour+2-hour%3
      local span=("%02d:00-%02d:00"):format(from,(from+1)%24)
      row.facts={{"ON AIR",span}}
      row.right=span
      if from==hour then
        row.state, row.status="open", tr("ON AIR")
      else
        row.state="later"
        row.inMinutes=(from-hour)*60-(clock.minute or 0)
      end
    end
    add(row)
  end

  -- Match the outgoing phone script without making a trial call (which
  -- would consume randomness and could change the player's phone state).
  local function callWindow(ds, model, clock, names, contact, place)
    local p, cart, tr = ds.game.player, ds.game.cart, ds.translate
    local Calls = require("src.core.game4.Calls")
    local e = Calls.entry(cart, contact.id)
    if not e or e.day>6 or e.time>2 then return end
    local chance
    if e.type==12 then
      if (p.badges or 0)<16 then return end
    elseif e.type==0 then
      if not (p.flags or {})["198"] then return end
      -- Test 3 is the weekday/period check. Earlier rows can take
      -- precedence for a waiting gift or the Radio Tower takeover.
      if ds.callTableCart~=cart then
        ds.callTable=cart:table("phone.generic")
        ds.callTableCart=cart
      end
      for i=0,7 do
        local at=6*(16*e.id+i)
        local test=ds.callTable:byte(at+1)
        if test==0 or test==255 then break end
        if test==5 and Calls.takeover(p) or test==8 and contact.hasGift then return end
        if test==3 then
          -- Calls.chance accepts zero through the threshold inclusively.
          chance=math.min(100,ds.callTable:byte(at+2)+1)
          break
        end
      end
      if not chance then return end
    else return end

    local span=({[0]="04:00-10:00","10:00-20:00","00-04 / 20-24"})[e.time]
    local row={kind="call",tag="CALL",key="call:"..e.id,day=e.day,title=contact.name,
      trainerClass=contact.trainerClass,mapId=contact.mapId,place=place,right=span,
      facts={{"CALL ON",tr(names[e.day+1]).."  "..span}}}
    if chance and chance<100 then row.facts[2]={"CHANCE",chance.."%"} end
    local day=model.days[e.day]
    day[#day+1]=row
    if e.day~=model.weekday then return end
    model.today[#model.today+1]=row
    if Calls.time(clock.hour)==e.time then
      if not contact.canCall or p.map==e.map then
        row.state="later"
        row.status=tr(not contact.canCall and "NO SIGNAL" or "NOT HERE")
        row.right=row.status
      else
        row.state="open"
        model.now[#model.now+1]=row
      end
    else
      local from=({[0]=4,10,20})[e.time]
      if clock.hour<from then
        row.state="later"
        row.inMinutes=(from-clock.hour)*60-(clock.minute or 0)
      else
        row.state="missed"
        row.right=nil
      end
    end
  end

  -- Kenji is on a countdown, not a weekly appointment. He answers
  -- appointment requests before 17:00 but only battles from 10 to 20.
  local function kenji(ds,model,clock,contact,place,policy)
    local p,tr=ds.game.player,ds.translate
    local wait,asked=require("src.core.game4.Calls").kenji(p)
    local battle=contact.wantsRematch
    if not battle and (not policy.schedule or asked or wait>6) then return end
    local offset=battle and 0 or wait
    local day=(model.weekday+offset)%7
    local span=battle and "10:00-20:00" or "00:00-17:00"
    local row={kind=battle and "rematch" or "call",key=battle and "rematch:16" or "call:16",
      tag=battle and "BATTLE" or "CALL",day=day,title=contact.name,trainerClass=contact.trainerClass,
      mapId=contact.mapId,place=place,right=span,facts={{battle and "WHEN" or "CALL ON",span}}}
    if offset==0 then
      if clock.hour>=(battle and 20 or 17) then return end
      if battle and clock.hour<10 then
        row.state,row.status="later",tr("LATER TODAY")
        row.inMinutes=(10-clock.hour)*60-(clock.minute or 0)
      elseif not battle and (not contact.canCall or p.map==47) then
        row.state,row.status="later",tr(not contact.canCall and "NO SIGNAL" or "NOT HERE")
        row.right=row.status
      else
        row.state="open"
        model.now[#model.now+1]=row
      end
      model.today[#model.today+1]=row
    end
    model.days[day][#model.days[day]+1]=row
  end

  function DS:calendarReady()
    return self.mod.world.weeklyEvents ~= nil and self.mod.world.clock ~= nil
  end

  function DS:calendar(policy, known, names)
    local world, tr = self.mod.world, self.translate
    local okClock, clock = pcall(world.clock, world)
    local okRows, events = pcall(world.weeklyEvents, world)
    local model = { now = {}, today = {}, days = {}, weekday = okClock and type(clock) == "table" and clock.weekday or 0,
      period = "DAY" }
    for day = 0, 6 do model.days[day] = {} end
    if not okClock or type(clock) ~= "table" or not okRows or type(events) ~= "table" then return model end
    model.period = self.four and self:encounterPeriod(clock.hour)
      or clock.period == "EVENING" and "EVENING"
      or clock.period == "MORNING" and "MORN"
      or (clock.period == "DAY" or clock.hour < 18 and clock.hour > 10) and "DAY" or "NITE"
    local seen = self.save.pokedex and self.save.pokedex.seen or {}

    local function title(event)
      local item = event.item and self.data.items[event.item]
      if event.species then
        local def = self.data.pokemon[event.species]
        return (policy.species or seen[event.species]) and def and def.name or tr("RARE POKEMON")
      end
      if TITLES[event.id] then return tr(TITLES[event.id]) end
      if item and event.kind ~= "sibling" then return policy.gifts and item.name or tr("A GIFT") end
      return proper(event.id)
    end

    -- One tournament, two entrances. Keep a single notification/detail key
    -- even when the player discovers a different entrance during the day.
    local contest, priority
    local function isContest(event)
      return event.id == "BUG_CONTEST_1" or event.id == "BUG_CONTEST_2"
    end
    for _, event in ipairs(events) do
      if isContest(event) and event.state ~= "locked" then
        local rank = self.save.visited and self.save.visited[event.mapId] and 2 or known(event.mapId) and 1 or 0
        if not contest or rank > priority then contest, priority = event, rank end
      end
    end
    for _, event in ipairs(events) do
      local over = event.kind == "sibling" and event.item and event.state == "done"
      if event.state ~= "locked" and not over
          and (not isContest(event) or event == contest) and (policy.schedule or known(event.mapId))
          and (not event.seasons or has(event.seasons, clock.season)) then
        local hours, when = event.hours, {}
        local daily = #event.days == 7
        if not daily then for _, day in ipairs(event.days) do when[#when + 1] = tr(names[day + 1]) end end
        local span = hours and ("%02d:00-%02d:00"):format(hours.from, hours.to)
        local facts = {}
        if daily and not span then facts[1] = { "WHEN", tr("ANY TIME") }
        else facts[1] = { "WHEN", table.concat(when, ", ") .. (span and (daily and "" or "  ") .. span or "") } end
        local item = event.item and self.data.items[event.item]
        if item and event.kind == "sibling" then facts[2] = { "GIFT", policy.gifts and item.name or tr("A GIFT") } end
        local base = { kind = event.kind, key = event == contest and "BUG_CONTEST_1" or event.id, tag = TAGS[event.kind] or "EVENT", title = title(event),
          mapId = event.mapId, place = event.place, facts = facts }
        local late = hours and hours.to <= hours.from and clock.hour < hours.to
        for day = 0, 6 do
          local today = day == model.weekday
          local carried = late and event.state == "open" and today
          if (has(event.days, day) or carried) and (event.id ~= "OUTBREAK" or today) then
            local row = setmetatable({ day = day }, { __index = base })
            if today then
              row.state = event.state
              if row.state == "later" and hours and hours.to > hours.from and clock.hour >= hours.to then
                row.state = "missed"
              elseif row.state == "later" then
                row.right = span
                if hours then
                  row.inMinutes=((hours.from-clock.hour)*60-(clock.minute or 0))%1440
                end
              end
              model.today[#model.today + 1] = row
              if row.state == "open" then model.now[#model.now + 1] = row end
            else row.right = span end
            model.days[day][#model.days[day] + 1] = row
          end
        end
      end
    end

    if self.four then
      dailyRows(self,model,clock)
      ferryRows(self,model,policy,known,names)
    end
    if self.four and policy.berries then
      berryRows(self,model,clock)
      local trees=self:apricornCalendar()
      if trees then
        model.now[#model.now+1]=trees
        model.today[#model.today+1]=trees
        local today=model.days[model.weekday]
        today[#today+1]=trees
      end
    end
    local pending,tight=self:waitingGift()
    if pending then
      local reason=tight and tr(policy.gifts and self:giftSpaceReason(pending) or "NEED SPACE") or nil
      model.now[#model.now+1]={kind="phone_gift",key="gift:card",tag="GIFT",state="open",
        title=self:waitingLabel(pending,policy),trainer=tr("MYSTERY GIFT"),place=tr("POKE MART"),
        status=reason or tr("PICK THEM UP"),right=reason}
    end
    local parcel,full,count,queue,mom=self:momParcel()
    if parcel then
      local details={}
      if policy.gifts then
        for i=2,#queue do details[#details+1]=self:parcelLabel(queue[i][1],queue[i][2]) end
      end
      model.now[#model.now+1]={kind="phone_gift",key="gift:mom",tag="GIFT",state="open",
        title=policy.gifts and self:parcelLabel(parcel,count) or tr("A GIFT"),
        trainer=mom,place=tr("POKE MART"),detailItems=details,
        status=full and tr("NEED SPACE") or tr("PICK THEM UP"),right=full and tr("NEED SPACE") or nil}
    end
    local gear = self:gear()
    for _, contact in ipairs(gear and gear.contacts or {}) do
      local place = contact.mapId and self:mapName(contact.mapId) or nil
      if self.four and contact.id==16 then
        kenji(self,model,clock,contact,place,policy)
      elseif self.four and policy.schedule and not contact.wantsRematch then
        callWindow(self,model,clock,names,contact,place)
      end
      if contact.wantsRematch and not (self.four and contact.id==16) then
        model.now[#model.now + 1] = { kind = "rematch", key = "rematch:" .. contact.id, tag = "BATTLE", state = "open",
          title = contact.name, trainerClass = contact.trainerClass, mapId = contact.mapId, place = place }
      end
      if contact.hasGift then
        local item,full=self:phoneGift(contact.id)
        model.now[#model.now + 1] = { kind = "phone_gift", key = "gift:" .. contact.id, tag = "GIFT", state = "open",
          title = policy.gifts and item and self.inventory.name(self.game.cart,item) or tr("A GIFT"),
          status = full and tr("NEED SPACE") or nil, right = full and tr("NEED SPACE") or nil,
          trainer = contact.name, trainerClass = contact.trainerClass, mapId = contact.mapId,
          place = place }
      end
    end
    -- The Home widgets take the first upcoming event. An earlier
    -- harvest must precede a later visitor regardless of category.
    local rank={later=1,missed=2,done=3}
    local function sort(list)
      table.sort(list, function(a, b)
        local da, db = rank[a.state] or 0, rank[b.state] or 0
        if da ~= db then return da < db end
        if a.state=="later" and a.inMinutes~=b.inMinutes then
          return (a.inMinutes or math.huge)<(b.inMinutes or math.huge)
        end
        local oa, ob = ORDER[a.kind] or 99, ORDER[b.kind] or 99
        if oa ~= ob then return oa < ob end
        if a.kind=="ripening" and a.inMinutes~=b.inMinutes then return a.inMinutes<b.inMinutes end
        return a.key < b.key
      end)
    end
    sort(model.now); sort(model.today)
    for day = 0, 6 do sort(model.days[day]) end
    return model
  end
end
