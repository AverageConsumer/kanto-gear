return function(DS)
  local function rows(snapshot, translate)
    local items = {}
    for index, item in ipairs(snapshot.items or {}) do
      items[index] = { value = item.id, label = item.name or item.id, right = "x" .. tostring(item.count or 0),
        item = item }
    end
    items[#items + 1] = { label = translate("CANCEL"), cancel = true }
    return items
  end

  function DS:bagPanel(snapshot, native)
    return { screenId = "BagMenu", kind = "bag", native = native, index = 1,
      items = rows(snapshot, self.translate), title = self.translate("BAG") }
  end

  function DS:partyPanel(item, back)
    return { isPartyMenu = true, kind = "party", index = 1, battle = true,
      itemUse = item ~= nil, item = item, back = back }
  end

  function DS:movePanel(item, slot, back)
    local mon, items = self.save.party[slot], {}
    for index, move in ipairs(mon and mon.moves or {}) do
      local def = self.data.moves[move.id] or {}
      items[index] = { label = def.name or move.id, move = move,
        right = ("%d/%d"):format(move.pp or 0, move.maxPp or def.pp or 0) }
    end
    return #items > 0 and { kind = "pp_item_move", index = 1, items = items, mon = mon,
      item = item, slot = slot, back = back } or nil
  end

  function DS:showPanel(panel)
    self.panel = panel
    self.syncScreens()
    return panel ~= nil
  end

  function DS:openPanel(choice, snapshot)
    if not snapshot or snapshot.prompt ~= "menu" then return false end
    if choice == "party" then return self:showPanel(self:partyPanel()) end
    if choice == "item" and snapshot.canUseItem then return self:showPanel(self:bagPanel(snapshot)) end
    return false
  end

  function DS:syncPanel(snapshot)
    self.battleParty = snapshot.party
    local panel, native = self.panel, nil
    if snapshot.prompt ~= "menu" and snapshot.prompt ~= "moves" and snapshot.prompt ~= "target" then
      native = snapshot.canSwitch and not snapshot.canUseItem and "party"
        or snapshot.canUseItem and (self:nativeParty() and "party" or "bag") or nil
    end
    if native then
      local root = panel
      while root and root.back do root = root.back end
      if not root or not root.native or root.kind ~= native then
        panel = native == "party" and self:partyPanel() or self:bagPanel(snapshot, true)
        panel.native = true
        self:showPanel(panel)
      end
    elseif panel and (snapshot.prompt ~= "menu" or panel.native or panel.back and panel.back.native) then
      self:showPanel(nil)
    end
    panel = self.panel
    if panel and panel.kind == "bag" then
      panel.items = rows(snapshot, self.translate)
      panel.index = math.min(panel.index, #panel.items)
    end
  end

  function DS:nativeParty()
    local native = self:battleNative()
    if not native then return false end
    if not self.four then return native.mode == "party" end
    local page = native.panel and native.panel.page
    return page ~= nil and page ~= "bag" and page ~= "pocket" and page ~= "item"
  end

  function DS:refusePanel()
    local panel = self.panel
    if not panel then return end
    panel.notice = "NOT NOW"
    if panel.kind == "bag" then panel.title = self.translate(panel.notice) end
  end

  function DS:pressPanel(key)
    local panel = self.panel
    if key == "b" then
      if panel.back then self:showPanel(panel.back)
      elseif panel.native then self.mod.input:tap(self.game, "b")
      else self:showPanel(nil) end
      return
    end
    if key ~= "a" then return end
    panel.notice = nil
    if panel.kind == "bag" then
      panel.title = self.translate("BAG")
      local row = panel.items[panel.index]
      if not row then return end
      if row.cancel then return self:pressPanel("b") end
      if row.item.needsTarget then self:showPanel(self:partyPanel(row.item, panel)); return end
      return "item", { item = row.item.id }
    end
    if panel.kind == "pp_item_move" then
      return "item", { item = panel.item.id, slot = panel.slot, move = panel.index }
    end
    if panel.item then
      if panel.item.needsMove then
        local moves = self:movePanel(panel.item, panel.index, panel)
        if moves then self:showPanel(moves) end
        return
      end
      return "item", { item = panel.item.id, slot = panel.index }
    end
    local row = self.battleParty and self.battleParty[panel.index]
    if not row or not row.canSwitch then self:refusePanel(); return end
    return "switch", { slot = panel.index }
  end
end
