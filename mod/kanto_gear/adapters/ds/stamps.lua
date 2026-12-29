return function(DS)
  local NOWHERE = { EVERYWHERE = true, NOTHING = true, UNDERGROUND = true }
  local LASTS = 600

  function DS:readMap(id)
    local ok, view = pcall(self.mod.world.mapOverview, self.mod.world, id, { taken = true, detail = not id })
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

  function DS:areaRows(maps, checkpoint)
    self:refreshMarkers()
    local out = { {}, {}, {} }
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
      if checkpoint then checkpoint() end
    end
    return out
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
