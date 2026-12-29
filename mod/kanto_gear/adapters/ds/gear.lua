return function(DS)
  local CARDS = { { "clock", "CLOCK", "pg_clock" }, { "phone", "PHONE", "pg_phone" }, { "radio", "RADIO", "pg_radio" } }
  local DAYS = { "SUNDAY", "MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY" }
  local PHONE_PAGE = 4

  function DS:gear()
    local player = self:player()
    if not self.four or not self.mod.world.gear or not player then return nil end
    local now, kept = love.timer.getTime(), self.gearRead
    if kept and kept.owner == player and now < kept.expires then return kept.gear end
    local ok, gear = pcall(self.mod.world.gear, self.mod.world)
    self.gearRead = { owner = player, expires = now + 0.25, gear = ok and type(gear) == "table" and gear or nil }
    return self.gearRead.gear
  end

  function DS:gearUnlocked(target)
    local gear = self:gear()
    if not gear or not target or target == "clock" then return gear ~= nil end
    for _, card in ipairs(gear.cards or {}) do if card == target and target ~= "map" then return true end end
    return false
  end

  function DS:gearDevice(target)
    return { ds = self, card = target, index = 1, page = 1, stopRadio = function() end }
  end

  function DS:gearView(device, view, active)
    local gear, tr = self:gear(), self.translate
    if not gear then return nil end
    local m = { mode = device.card and "card" or "strip", card = device.card, cards = {}, cardIndex = device.index }
    for index, card in ipairs(CARDS) do
      if card[1] ~= "radio" or self:hasCard(gear, "radio") then
        m.cards[#m.cards + 1] = { id = card[1], index = index, label = tr(card[2]), icon = card[3] }
      end
    end
    if m.mode == "strip" or m.card == "clock" then
      local date = os.date("*t")
      m.clock = { hour = date.hour, minute = date.min, h12 = (date.hour + 11) % 12 + 1, pm = date.hour >= 12,
        day = tr(DAYS[date.wday]) }
    elseif m.card == "phone" then
      local rows, signal = {}, #gear.contacts == 0
      for slot, row in ipairs(gear.contacts) do
        signal = signal or row.canCall == true
        local mark = gear.ringing == row.id and "CALL" or row.wantsRematch and "REMATCH" or row.hasGift and "GIFT"
        rows[slot] = { slot = slot, id = row.id, name = tostring(row.name), selected = gear.ringing == row.id or device.contact == row.id,
          class = mark and tr(mark) or row.trainerClass }
      end
      m.phonePages = math.max(1, math.ceil(#rows / PHONE_PAGE))
      device.page = math.min(device.page, m.phonePages)
      m.phonePage, m.phone = device.page, { rows = rows, signal = signal }
      if device.contact then
        m.phone.submenu, m.busy = { cursor = 1, entries = { tr("CALL"), tr("CANCEL") } }, true
      end
    elseif m.card == "radio" then
      local stations, playing = {}, nil
      for index, row in ipairs(gear.stations) do
        stations[index] = { id = row.id, name = tostring(row.name), frequency = "", current = row.playing == true }
        if row.playing then playing = index end
      end
      m.radio = { stations = stations, frequency = "", name = playing and stations[playing].name or nil,
        canTuneDown = #stations > 0, canTuneUp = #stations > 0 }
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
      device.card, device.index, device.contact = arg.id, arg.index, nil
    elseif action == "contact" then
      if self.world and self:busy() then return end
      device.contact = arg.id
    elseif action == "submenu" then
      local id = device.contact
      device.contact = nil
      if arg == 1 then
        local ok, why = world:openGear("phone", id)
        if not ok then self.mod.log:warn("call refused: %s", tostring(why)) end
      end
    elseif action == "station" then
      world:tuneRadio(not arg.current and arg.id or nil)
    elseif action == "tune" then
      local stations = model.radio.stations
      local next = ((device.playing or (arg == "up" and 0 or 1)) - 1 + (arg == "up" and 1 or -1)) % #stations + 1
      if stations[next] then world:tuneRadio(stations[next].id) end
    elseif action == "phone_prev" or action == "phone_next" then
      device.page = (device.page - 1 + (action == "phone_next" and 1 or -1)) % model.phonePages + 1
    end
  end
end
