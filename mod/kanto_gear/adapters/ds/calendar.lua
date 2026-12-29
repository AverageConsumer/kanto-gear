return function(DS)
  local TAGS = { sibling = "GIFT", gift = "GIFT", contest = "EVENT", haircut = "SERVICE", shop = "SHOP", pokemon = "WILD",
    scene = "WILD", outbreak = "WILD", cruise = "BATTLE", battle = "BATTLE", trade = "TRADE" }
  local TITLES = { BUG_CONTEST_1 = "BUG-CATCHING CONTEST", BUG_CONTEST_2 = "BUG-CATCHING CONTEST",
    HAIRCUT_OLDER = "HAIRCUT BROTHERS", HAIRCUT_YOUNGER = "HAIRCUT BROTHERS", HERB_SHOP = "MERCHANT",
    BARGAIN_SHOP = "MERCHANT", RETURN_FRUSTRATION = "A GIFT", ANVILLE_TRADERS = "TRADE" }
  local ORDER = { rematch = 1, phone_gift = 2, sibling = 3, gift = 4, pokemon = 5, outbreak = 6, scene = 7, contest = 8,
    cruise = 9, battle = 10, haircut = 11, shop = 12, trade = 13 }

  local function has(list, value)
    for _, entry in ipairs(list or {}) do if entry == value then return true end end
    return false
  end
  local function proper(id)
    return (id:lower():gsub("_", " "):gsub("(%a)(%a*)", function(a, b) return a:upper() .. b end))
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
    model.period = clock.period == "MORNING" and "MORN" or (clock.period == "DAY" or clock.hour < 18 and clock.hour > 10) and "DAY" or "NITE"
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

    for _, event in ipairs(events) do
      local over = event.kind == "sibling" and event.item and event.state == "done"
      if event.state ~= "locked" and not over and event.id ~= "BUG_CONTEST_2" and (policy.schedule or known(event.mapId))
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
        local base = { kind = event.kind, key = event.id, tag = TAGS[event.kind] or "EVENT", title = title(event),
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
              elseif row.state == "later" then row.right = span end
              model.today[#model.today + 1] = row
              if row.state == "open" then model.now[#model.now + 1] = row end
            else row.right = span end
            model.days[day][#model.days[day] + 1] = row
          end
        end
      end
    end

    local gear = self:gear()
    for _, contact in ipairs(gear and gear.contacts or {}) do
      local place = contact.mapId and self:mapName(contact.mapId) or nil
      if contact.wantsRematch then
        model.now[#model.now + 1] = { kind = "rematch", key = "rematch:" .. contact.id, tag = "BATTLE", state = "open",
          title = contact.name, trainerClass = contact.trainerClass, mapId = contact.mapId, place = place }
      end
      if contact.hasGift then
        model.now[#model.now + 1] = { kind = "phone_gift", key = "gift:" .. contact.id, tag = "GIFT", state = "open",
          title = tr("A GIFT"), trainer = contact.name, trainerClass = contact.trainerClass, mapId = contact.mapId,
          place = place }
      end
    end
    local function sort(list)
      table.sort(list, function(a, b)
        local da, db = a.state == "done" and 1 or 0, b.state == "done" and 1 or 0
        if da ~= db then return da < db end
        local oa, ob = ORDER[a.kind] or 99, ORDER[b.kind] or 99
        if oa ~= ob then return oa < ob end
        return a.key < b.key
      end)
    end
    sort(model.now); sort(model.today)
    for day = 0, 6 do sort(model.days[day]) end
    return model
  end
end
