return function(DS)
  -- Each EXP recipient gets a pair of freshly calculated stat blocks.
  -- The active battler may be different, or have temporary modifiers.
  function DS:levelResult(fieldWindow)
    local battle=self.four and self.game.battle
    local window=fieldWindow or battle and battle.levelWindow
    if not window then return end
    local before,after=window.old,window.new
    -- The second Rare Candy page only carries the totals.
    if not after or not before and not fieldWindow then return end
    local species=self.records.name(self.game,"species",after.species)
    if not species then return end
    local mon={species=species,name=after.name,level=after.level,form=after.form,stats={},
      gender=after.gender==1 and "F" or after.gender==0 and "M" or nil}
    for _,member in ipairs(self.save.party or {}) do
      if after.pid and member.native and member.native.pid==after.pid and member.species==species then
        mon.source=member
        break
      end
    end
    local gain=before and not window.totals and {from=before.level,deltas={}} or nil
    for _,key in ipairs({"maxHp","attack","defense","specialAttack","specialDefense","speed"}) do
      local field=key=="maxHp" and "hp" or key
      mon.stats[field]=after[key]
      if gain then gain.deltas[field]=after[key]-before[key] end
    end
    return mon,gain
  end

  local function rows(snapshot, translate)
    local items = {}
    for index, item in ipairs(snapshot.items or {}) do
      items[index] = { value = item.id, label = item.name or item.id, right = "x" .. tostring(item.count or 0),
        item = item }
    end
    items[#items + 1] = { label = translate("CANCEL"), cancel = true }
    return items
  end

  -- Only look up a refusal for the move being inspected. Battle:_text also
  -- teaches the opponent's AI about held items, so use a read-only formatter.
  function DS:moveRefusal(slot, move)
    if not self.four or not move.disabled or (move.pp or 0) <= 0 then return end
    local battle = self:battleNative()
    local source = battle and battle.menu == "moves" and battle.moves[slot]
    local def = self.data.moves[move.id]
    local rules = self.rules
    if not source or not def or source.id ~= def.index or not battle.ally
        or not rules or not rules.moveBlocked or not rules.message then return end
    local reason = rules.moveBlocked(battle.ally, source)
    if not reason then return end
    local ok, report = pcall(require, "src.core.game4.battle.Report")
    if not ok or not report.refusal then return end
    local view = { cart = battle.cart, side = function() return 0 end }
    function view:_text(id, values)
      return rules.message(self.cart, 197, id, values, true)
    end
    local success, text = pcall(report.refusal, view, battle.ally, "", reason, source.name)
    if success and type(text) == "string" and text ~= "" then return text end
  end

  function DS:bagPanel(snapshot, native)
    return { screenId = "BagMenu", kind = "bag", native = native, index = 1,
      items = rows(snapshot, self.translate), title = self.translate("BAG") }
  end

  -- Only battle items get a recent shortcut. Touch and paging use the
  -- same window without building any of the item sprites.
  function DS:bagWindowModel(panel, recent)
    local view={items=panel.items,index=panel.index}
    if recent then
      for _,row in ipairs(panel.items) do
        if row.value==recent then view.recent=recent;break end
      end
    end
    return view
  end

  function DS:partyPanel(item, back)
    return { isPartyMenu = true, kind = "party", index = 1, battle = true,
      itemUse = item ~= nil, item = item, back = back }
  end

  function DS:movePanel(item, slot, back)
    local mon=self.four and self.battleParty and self.battleParty[slot] or self.save.party[slot]
    local items={}
    local id=self.four and self.inventory and self.inventory.medicine and self:number("item",item.id)
    local amount=id and self.inventory.medicine(id).pp
    for index, move in ipairs(mon and mon.moves or {}) do
      local def = self.data.moves[move.id] or {}
      local limit=move.maxPp or def.pp or 0
      items[index] = { label = def.name or move.id, move = move,
        gain = amount and move.pp and limit>0 and math.min(amount,math.max(0,limit-move.pp)) or nil,
        enabled = not self.four or not move.pp or limit==0 or move.pp<limit,
        right = ("%d/%d"):format(move.pp or 0,limit) }
    end
    return #items > 0 and { screenId = "DS:pp", kind = "pp_item_move", index = 1, items = items, mon = mon,
      item = item, itemName = item.name or item.id, slot = slot, back = back } or nil
  end

  function DS:showPanel(panel)
    self.panel = panel
    self.syncScreens()
    return panel ~= nil
  end

  -- Game4 applies medicine before prompting the second ally. Native
  -- Back clears the order without restoring the item or its effects.
  function DS:doubleItemUsed()
    local b=self.four and self:battleNative()
    local first=b and b.double and b.commandSlot==2 and b.pendingCommands and b.pendingCommands[1]
    return first and first.kind=="item" and first.used and self:battlePrompt()=="menu" or false
  end

  function DS:canUndoDouble()
    local b = self.four and self:battleNative()
    local first = b and b.double and b.allies and b.allies[1]
    return first and first.hp > 0 and b.commandSlot == 2 and self:battlePrompt() == "menu" and not self:doubleItemUsed() or false
  end

  -- Game4's menu API refuses Run here and its Back intent only handles
  -- moves and targets. Native B edits the first ally's queued command.
  function DS:undoDouble(snapshot)
    if not snapshot.backToFirst or self.panel or not self:canUndoDouble() then return false end
    local current = self:battle()
    if not current or current.prompt ~= "menu" or current.active ~= 2
        or current.revision ~= snapshot.revision then return false end
    self.mod.input:tap(self.game, "b")
    return true
  end

  function DS:openPanel(choice, snapshot)
    if not snapshot or snapshot.prompt ~= "menu" then return false end
    local panel
    if choice == "party" then panel=self:partyPanel()
    elseif choice == "item" and snapshot.canUseItem then panel=self:bagPanel(snapshot)
    else return false end
    if self.four and snapshot.double then panel.battler=snapshot.active end
    return self:showPanel(panel)
  end

  -- Game4 Targets.open links these seats under one cursor. Use the
  -- actual aiming kind after native targeting overrides, not move names.
  local linkedTargets = {
    [1]="BOTH FOES", [2]="ALL OTHERS", [3]="WHOLE FIELD",
    [5]="YOUR SIDE", [7]="ALL OTHERS",
  }

  -- Keep the API's zero-based battler ids even when a slot is empty.
  function DS:targetRows(snapshot, hints)
    local allowed, entries = {}, {}
    local native = self:battleNative()
    local linked = self.four and native and native.menu=="target" and linkedTargets[native.aiming]
    for _, id in ipairs(snapshot.targets or {}) do allowed[id] = true end
    for _, id in ipairs({3,1,0,2}) do
      for _, mon in ipairs(snapshot.battlers or {}) do
        if id == mon.id and allowed[id] and not mon.absent then
          entries[#entries+1] = { id=id, label=mon.name or mon.species, value="pokemon",
            effectiveness=hints and mon.targetEffect or nil, targetPower=mon.targetPower, targetAccuracy=mon.targetAccuracy,
            targetSide=mon.side, right=mon.side=="player" and "YOUR SIDE" or "FOE",
            selected=native and native.cursor~=5 and (not not linked or native.cursor==id+1),
            x=6, y=28+#entries*46, w=228,h=43 }
        end
      end
    end
    local title = native and native.cursor==5 and "BACK"
      or #entries==1 and "CONFIRM" or linked or "CHOOSE TARGET"
    return entries, title
  end

  function DS:lowerBattleMenu(b)
    if b.panel then return b.panel end
    -- The catching demonstration owns its cursor and inputs. Game4
    -- deliberately skips visibility hooks here, so mirror its lower LCD
    -- just as we do for the scripted Bag, leaving the field above.
    if b.tutorialMode and b.phase=="choose" then return b end
    if b.menu=="options" or b.menu=="moves" and (b.emptyPP or b.blockedNotice) then return b end
  end

  -- Game4 0.4.23 ignores bottom_ui_visible for native panels. Ask its
  -- renderer for both surfaces just for that draw, keeping the controller
  -- cursor, item prompts and transition state in the original panel.
  function DS:splitBattle(available, panelKey, custom)
    self.gearCommands=available and custom
    self.splitAvailable=available
    self.panelKey=available and panelKey or nil
    local b=self:battleNative()
    if not self.four or not b or not b.draw or b.gearSplit then return end
    local draw=b.draw
    b.gearSplit=true
    b.draw=function(battle,...)
      local g=battle.game
      if not g or g.dualScreen or battle.transition or not self.splitAvailable
          or not self:lowerBattleMenu(battle) then return draw(battle,...) end
      self:ensureLowerCanvas()
      local old,dual=g.bottom,g.dualScreen
      g.bottom,g.dualScreen=self.panelCanvas,true
      local ok,why=pcall(draw,battle,...)
      g.bottom,g.dualScreen=old,dual
      if not ok then error(why,0) end
    end
  end

  local function changedMoves(panel,mon)
    if not mon.moves or #mon.moves~=#panel.items then return true end
    for i,move in ipairs(mon.moves) do
      local old=panel.items[i].move
      if move.id~=old.id or move.pp~=old.pp or move.maxPp~=old.maxPp then return true end
    end
  end

  function DS:syncPanel(snapshot)
    self.battleParty = snapshot.party
    local panel, native = self.panel, nil
    if snapshot.prompt ~= "menu" and snapshot.prompt ~= "moves" and snapshot.prompt ~= "target" then
      native = snapshot.canSwitch and not snapshot.canUseItem and "party"
        or snapshot.canUseItem and (self:nativeParty() and "party" or "bag") or nil
    end
    local root = panel
    while root and root.back do root = root.back end
    -- Double commands can advance directly from menu to menu. Close the
    -- previous battler's picker, including any nested item/move choice.
    if root and root.battler~=nil and root.battler~=snapshot.active then
      self:showPanel(nil)
      panel,root=nil,nil
    end
    if native then
      if not root or not root.native or root.kind ~= native then
        panel = native == "party" and self:partyPanel() or self:bagPanel(snapshot, true)
        panel.native = true
        self:showPanel(panel)
      end
    elseif panel and (snapshot.prompt ~= "menu" or panel.native or panel.back and panel.back.native) then
      self:showPanel(nil)
    end
    panel = self.panel
    if self.four and panel and panel.kind=="pp_item_move" then
      local mon=snapshot.party and snapshot.party[panel.slot]
      if not mon or mon.native~=panel.mon.native or mon.egg or mon.isEgg then
        self:showPanel(panel.back)
      elseif changedMoves(panel,mon) then
        -- A fresh panel also invalidates a touch on an obsolete row.
        local fresh=self:movePanel(panel.item,panel.slot,panel.back)
        if fresh then fresh.index=math.min(panel.index,#fresh.items) end
        self:showPanel(fresh or panel.back)
      end
      panel=self.panel
      if panel and panel.kind=="pp_item_move" then snapshot.ppRows=panel.items end
    end
    if self.four and panel and panel.native and panel.kind=="party" then
      -- Game4 puts the active battlers first. The public snapshot and
      -- switch intents still use save slots, including after a free switch.
      local battle=self:battleNative()
      local picker=battle and battle.panel
      panel.partySource,panel.battleOrder=nil,nil
      if picker and (picker.forced or battle.between) and picker.page=="party" and picker.order
          and not (picker.theirs and next(picker.theirs)) then
        panel.partySource,panel.battleOrder=picker,picker.order
        panel.index=picker.cursor or 1
      end
    end
    if panel and panel.kind == "bag" then
      if panel.blockedItem and (not snapshot.itemBlocks or snapshot.itemBlocks[panel.blockedItem]~=panel.notice) then
        self:clearPanelNotice()
      end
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

  local refusals = {
    ["Embargo keeps it from being used"] = "EMBARGO",
    ["it won't have any effect"] = "NO EFFECT",
    ["the wild Pokemon is out of sight"] = "OUT OF SIGHT",
    ["the wild Pokemon is behind a substitute"] = "SUBSTITUTE",
    ["there is no room for another Pokemon"] = "NO SPACE",
    ["a trainer's Pokemon can't be caught"] = "TRAINER BATTLE",
    ["it is an Egg"] = "EGG",
    ["it has fainted"] = "FAINTED",
    ["it was already chosen"] = "ALREADY CHOSEN",
    ["it is already in battle"] = "IN BATTLE",
    ["the Pokemon in battle can't leave"] = "TRAPPED",
    ["can't switch in this battle"] = "NO SWITCHING",
  }

  function DS:movePanelCursor(key, direction)
    local panel = self.panel
    if key~="up" and key~="down" and key~="left" and key~="right" then return false end
    local previous = panel.index
    if panel.kind=="party" then
      panel.index = direction(previous, #(self.battleParty or self.save.party), key)
    elseif key=="up" or key=="down" then
      panel.index = (previous - 1 + (key=="up" and -1 or 1)) % #panel.items + 1
    end
    if panel.index~=previous then self:clearPanelNotice() end
    return true
  end

  function DS:clearPanelNotice()
    local panel = self.panel
    if not panel or not panel.notice then return end
    panel.notice, panel.message, panel.blockedItem = nil, nil, nil
    if panel.kind=="bag" then panel.title=self.translate("BAG") end
  end

  function DS:refusePanel(reason)
    local panel = self.panel
    if not panel then return end
    panel.notice = self.four and refusals[reason] or "NOT NOW"
    if panel.kind == "bag" then panel.title = self.translate(panel.notice) end
    if panel.kind == "pp_item_move" then panel.message = self.translate(panel.notice) end
  end

  function DS:pressPanel(key)
    local panel = self.panel
    if key == "b" then
      if panel.partySource then
        local battle=self:battleNative()
        local picker=battle and battle.panel
        if picker~=panel.partySource or picker.forced or not battle.between
            or picker.page~="party" or picker.notice then return end
      end
      if panel.back then self:showPanel(panel.back)
      elseif panel.native then self.mod.input:tap(self.game, "b")
      else self:showPanel(nil) end
      return
    end
    if key ~= "a" then return end
    self:clearPanelNotice()
    if panel.kind == "bag" then
      local row = panel.items[panel.index]
      if not row then return end
      if row.cancel then return self:pressPanel("b") end
      if self.four and not row.item.needsTarget then
        local native=self:battleNative()
        local block=row.item.ball and self:ballBlock(native) or self:boostBlock(native,row.item)
        if block then
          panel.notice,panel.blockedItem,panel.title=block,row.item.id,self.translate(block)
          return
        end
      end
      if row.item.needsTarget then self:showPanel(self:partyPanel(row.item, panel)); return end
      return "item", { item = row.item.id }
    end
    if panel.kind == "pp_item_move" then
      local row=panel.items[panel.index]
      if not row or row.enabled==false then return self:refusePanel("it won't have any effect") end
      -- Controller input can arrive between two snapshots.
      if self.four and panel.mon.native then
        local player=self.game.player
        local record=player and player.party and player.party[panel.slot]
        local number=record and record.moves and record.moves[panel.index]
        if record~=panel.mon.native or record.egg or not number
            or number~=self:number("move",row.move.id)
            or record.pp and record.pp[tostring(number)]~=row.move.pp
            or (record.ppUps and record.ppUps[tostring(number)] or 0)~=(row.move.ppUps or 0) then
          self:showPanel(panel.back)
          return
        end
      end
      return "item", { item = panel.item.id, slot = panel.slot, move = panel.index }
    end
    if panel.item then
      local mon=self.save.party[panel.index]
      if self.four and (not mon or mon.isEgg or mon.egg) then return self:refusePanel(mon and "it is an Egg") end
      if panel.item.needsMove then
        local moves = self:movePanel(panel.item, panel.index, panel)
        for _,row in ipairs(moves and moves.items or {}) do
          if row.enabled~=false then return self:showPanel(moves) end
        end
        return self:refusePanel("it won't have any effect")
      end
      return "item", { item = panel.item.id, slot = panel.index }
    end
    local slot=panel.index
    if panel.battleOrder then
      local battle=self:battleNative()
      local picker=battle and battle.panel
      if picker~=panel.partySource or picker.page~="party" or picker.notice
          or picker.order~=panel.battleOrder or not picker.order[slot] then return end
      if not picker.forced then
        -- A voluntary change still offers Summary and Check Moves before
        -- confirmation. The native picker expects a displayed position.
        if not battle.between then return end
        picker.cursor=slot
        picker:keypressed("z")
        return
      end
      slot=panel.battleOrder[slot]
    end
    local row = self.battleParty and self.battleParty[slot]
    if not row or not row.canSwitch then self:refusePanel(row and row.switchReason); return end
    return "switch", { slot = slot }
  end
end
