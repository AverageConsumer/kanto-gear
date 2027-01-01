return function(
  HEADER, THEME, assist, back, battleState, bottomBattleHud,
  categorizedBag, choiceWindow, companionMoveGrid, compat, currentBattleUIMode, displayRuntime,
  hgssRuntime, inside, moveSlotAt, press, screenContract, session,
  submit
)
  local function fullBattleChoice(x, y)
    for i = 1, 4 do
      local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
      if inside(x, y, 3 + col * 78, 94 + row * 24, 76, 22) then
        return i
      end
    end
  end

  function displayRuntime.dsTargetAt(x, y)
    local ds,battle=displayRuntime.ds,session.battle
    if not (ds and battle and battle.prompt=="target")
        or currentBattleUIMode()=="info" then return end
    local native=ds:battleNative()
    if not native or ds:battlePrompt()~="target" then return end
    local move,user=native.pendingMove,native.ally
    if not ds.four then move,user=native.picks,battle.active end
    if y<HEADER and x<24 then return "back",move,user end
    local scale=THEME.style=="hgss" and THEME.hgssScale or 1
    for i,row in ipairs(ds:targetRows(battle)) do
      local bx,by,bw,bh=row.x,row.y,row.w,row.h
      if THEME.style~="hgss" then
        if ds.four then bx,by,bw,bh=4,18+(i-1)*31,152,28
        else bx,by,bw,bh=math.floor(bx/1.5),math.floor(by/1.5),math.floor(bw/1.5),54 end
      end
      if inside(x*scale,y*scale,bx,by,bw,bh) then
        return row.id,move,user
      end
    end
  end

  local function formationAt(form,x,y)
    local scale=THEME.style=="hgss" and THEME.hgssScale or 1.5
    x,y=x*scale,y*scale
    if y<2 or y>=29 then return end
    if form.shift then
      if x>=137 and x<234 then return 2 end
    elseif form[2] and x>=37 and x<103 then return 2
    elseif form[3] and x>=168 and x<234 then return 3 end
  end

  local function moveAt(x,y)
    if THEME.style == "hgss" then
      local hx, hy = x * THEME.hgssScale, y * THEME.hgssScale
      if hy < 30 and hx < 28 then return "back" end
      local slot, info
      if bottomBattleHud() then
        slot, info = THEME.hgss:battleFullMoveHit(hx, hy)
        if not slot then return end
      else
        if hy < 33 or hy >= 198 then return end
        local column = hx >= 120 and 1 or 0
        local row = hy >= 118 and 1 or 0
        slot = row * 2 + column + 1
        local cardX, cardY = 6 + column * 116, 33 + row * 85
        if hx < cardX or hx >= cardX + 112 or hy < cardY or hy >= cardY + 80 then return end
        info = hx >= cardX + 94 and hx < cardX + 112
          and hy >= cardY and hy < cardY + 24
      end
      return slot, info
    end
    local grid = companionMoveGrid(battleState())
    local slot, cardX, cardY = moveSlotAt(
      x, y, #(session.battle.moves or {}), grid)
    if slot then return slot, inside(x, y, cardX + (grid and 62 or 130),
                     cardY + (grid and 0 or 13), 14, 14) end
  end

  local function choiceAt(x,y,safari)
    local choice
    if THEME.style == "hgss" then
      if bottomBattleHud() then
        choice = THEME.hgss:battleFullMoveHit(x * THEME.hgssScale, y * THEME.hgssScale)
      elseif safari then
        choice = THEME.hgss:safariHit(x * THEME.hgssScale, y * THEME.hgssScale)
      else
        choice = THEME.hgss:battleChoice(
          x * THEME.hgssScale, y * THEME.hgssScale)
      end
    elseif bottomBattleHud() then
      choice = fullBattleChoice(x, y)
    elseif y >= 24 then
      local col, row = x >= 81 and 1 or 0, y >= 81 and 1 or 0
      choice = row * 2 + col + 1
      -- Game path [Gen 3]: classic native root order is fight/item/party/run; common touch actions use fight/party/item/run.
      if not safari and displayRuntime.gen3 then choice = ({ 1, 3, 2, 4 })[choice] end
    end
    return choice
  end

  local function partyAt(x,y)
    local slot
    if THEME.style == "hgss" then
      slot = THEME.hgss:partySlot(x, y, #(session.battle.party or {}))
    elseif y >= 23 then
      local col, row = x >= 81 and 1 or 0, math.floor((y - 23) / 39)
      slot = row * 2 + col + 1
    end
    return slot
  end

  -- Only the translated Bag header contains a back key. The strip
  -- showing the two teams above it is not a navigation control.
  local function bagHeaderAt(x,y)
    y=y-(THEME.hgss.battleBagOffsetY or 0)
    if y<33 or y>=63 then return end
    if x>=5 and x<29 then return "back" end
    if x>=62 and x<92 then return "left" end
    if x>=158 and x<187 then return "right" end
  end

  -- The native menu stays open behind Gear panels. Bind touches to the
  -- displayed row and its recipient before checking the underlying menu.
  -- When a free switch is offered, the title beside Back is the
  -- native Keep Battling answer. Stop before the clock and battery.
  local function partyBack(menu,x,y)
    return y<HEADER and (x<24 or menu.keepLabel and not menu.notice and x<92)
  end

  local function panelAt(ds,panel,x,y)
    if panel.kind=="bag" and THEME.style=="hgss" then
      local key=bagHeaderAt(x*THEME.hgssScale,y*THEME.hgssScale)
      if key then return panel,key end
    elseif partyBack(panel,x,y) then return panel,"back",panel.keepLabel end
    if panel.kind=="party" then
      local slot=partyAt(x,y)
      local index=panel.battleOrder and panel.battleOrder[slot] or slot
      local targets=panel.itemUse and session.battle.itemTargets or nil
      return panel,slot,ds.game.player.party[index],targets and targets[index]
    elseif panel.kind=="pp_item_move" then
      local row=displayRuntime.ppItemAt(panel,x,y)
      return panel,row,panel.items[row] and panel.items[row].move.id
    elseif panel.kind=="bag" then
      local index
      local blocks=session.battle.itemBlocks
      if THEME.style=="hgss" then
        local hx,hy=x*THEME.hgssScale,y*THEME.hgssScale
        if hy>=63+(THEME.hgss.battleBagOffsetY or 0) then
          local recent=displayRuntime.recentItem:available(session.game.save)
          local view=ds:bagWindowModel(panel,recent)
          index=THEME.hgss:battleBagHit(hx,hy,view)
          if index=="recent" then return panel,index,recent,blocks and blocks[recent] end
        end
      elseif y>=HEADER then
        local first,count=choiceWindow(panel.items,panel.index)
        local row=math.floor((y-25)/28)+1
        if x>=8 and x<152 and row>=1 and row<=count then index=first+row-1 end
      end
      local id=panel.items[index] and panel.items[index].value
      return panel,index,id,blocks and blocks[id]
    end
    return panel
  end

  local function infoAt(x,y)
    local selected=displayRuntime.enemyInfoSelection
    if y<HEADER and x<24 and (session.battleInfoDetail or selected~=nil) then return "back" end
    local wide=displayRuntime.ds and displayRuntime.ds:wideFormation(session.battle)
    if (session.battle.double or wide) and selected==nil then
      local slot
      if THEME.style=="hgss" then
        slot=THEME.hgss:enemyInfoOpponentHit(x*THEME.hgssScale,y*THEME.hgssScale,wide)
      elseif wide and x>=6 and x<154 and y>=26 and y<136 then
        if (y-26)%38<34 then slot=1+2*math.floor((y-26)/38) end
      elseif x>=6 and x<154 and y>=26 and y<136 then
        slot=y<84 and 1 or 3
      end
      for _,mon in ipairs(session.battle.battlers or {}) do
        if slot and mon.id==slot and mon.side=="enemy" and not mon.absent then return slot end
      end
      return
    end
    if session.battleInfoDetail then return end
    local info=displayRuntime.enemyInfo()
    if THEME.style=="hgss" then
      return THEME.hgss:enemyInfoHit(x*THEME.hgssScale,y*THEME.hgssScale,info.dvs~=nil,info)
    elseif y>=52 and y<72 and x>=118 and info.dvs then return "dvs"
    elseif y>=HEADER and y<79 and info.profileAvailable then return "profile"
    elseif y>=90 and assist("type_hints") then return x<80 and "weak" or "resist" end
  end

  function displayRuntime.checkBattleTouch()
    local ds,battle=displayRuntime.ds,session.battle
    return ds and battle and (ds.four or ds.panel and (ds.panel.kind=="bag" or ds.generation==5 and (ds.panel.item or ds.panel.keepLabel)) or battle.prompt=="target" or battle.formation
      or battle.backToFirst or currentBattleUIMode()=="info")
  end

  -- A detail arrow and the move beneath it are distinct actions, even
  -- when the finger travels only a few pixels.
  function displayRuntime.dsCommandAt(x,y)
    local ds,battle=displayRuntime.ds,session.battle
    if not displayRuntime.checkBattleTouch() or session.moveInfo then return end
    local native=ds:battleNative()
    if not native then return end
    if currentBattleUIMode()=="info" then
      local action=infoAt(x,y)
      local slot=type(action)=="number" and action or displayRuntime.enemyInfoSelection
      local foe=native.foe
      if slot and ds.generation==5 then
        foe=nil
        for i,mon in ipairs(native.enemies or {native.foe}) do
          if 2*(native.lanes and native.lanes[mon] or i)-1==slot then foe=mon; break end
        end
      elseif slot and native.foes then foe=native.foes[(slot+1)/2] end
      return "enemyInfo",action,foe,session.battleInfoDetail
    end
    if ds.panel then return panelAt(ds,ds.panel,x,y) end
    if battle.prompt=="target" then return displayRuntime.dsTargetAt(x,y) end
    if battle.prompt=="menu" or battle.prompt=="safari" then
      local choice=choiceAt(x,y,battle.prompt=="safari")
      return battle.prompt,choice,native.ally or native.hero,battle.backToFirst
    end
    if battle.prompt=="moves" then
      if battle.formation then
        local key=formationAt(battle.formation,x,y)
        if key then return "formation",key,battle.formation.actor,battle.formation.turns end
      end
      local slot,info=moveAt(x,y)
      local move=battle.moves and battle.moves[slot]
      return (info and assist("move_details") and "info:" or "move:")..tostring(slot),
        move and move.id,battle.formation and battle.formation.actor or native.ally
    end
  end

  local function tapBattle(x, y)
    if session.battle.nativeUnsupported then return end
    if currentBattleUIMode() == "info" then
      local action=infoAt(x,y)
      if action=="back" then back()
      elseif type(action)=="number" then displayRuntime.enemyInfoSelection,session.dirty=action,true
      elseif action then session.battleInfoDetail,session.dirty=action,true end
      return
    end
    local top = session.game and session.game.stack and session.game.stack:top()
    local ppMoves = screenContract(top, "pp")
    if ppMoves then
      displayRuntime.tapPpItemMoves(ppMoves, x, y)
      return
    end
    if compat.isScreen(top, "summary") then
      if THEME.style == "hgss" then displayRuntime.tapSummary(top, x, y)
      elseif y < HEADER and x < 24 then displayRuntime.summaryInput(top, "b")
      elseif inside(x, y, 103, 125, 53, 15) then press("a") end
      return
    end
    local party = screenContract(top, "party")
    if party then
      if partyBack(party,x,y) then
        press("b")
      elseif party.submenu then
        if THEME.style == "hgss" then
          local actions, submenu = hgssRuntime.partySubmenuActions(party)
          local row = THEME.hgss:partyActionAt(
            x * THEME.hgssScale, y * THEME.hgssScale, #actions)
          local action = row and actions[row]
          if action then
            if submenu then submenu.index = action.index
            else party.subIndex = action.index end
            press("a")
          end
        else
          local submenu = type(party.submenu) == "table" and party.submenu or nil
          local items = party.subItems or (submenu and submenu.items) or {}
          local index = math.floor((y - 29) / 35) + 1
          if x >= 14 and x < 146 and index >= 1
              and index <= #items then
            if submenu then submenu.index = index else party.subIndex = index end
            press("a")
          end
        end
      else
        local slot=partyAt(x,y)
        if (session.battle.party or {})[slot] then
          party.index = slot
          press("a")
        end
      end
      return
    end
    local menu = compat.battleBagMenu(top)
    if menu then
      if THEME.style == "hgss" then
        local hx, hy = x * THEME.hgssScale, y * THEME.hgssScale
        local bagY = THEME.hgss.battleBagOffsetY or 0
        if hy < 63 + bagY then
          local key=bagHeaderAt(hx,hy)
          if key=="back" then press("b")
          elseif key and categorizedBag(top) then press(key) end
        else
          local view = hgssRuntime.bagView(menu)
          local index = THEME.hgss:battleBagHit(hx, hy, view)
          if index == "recent" then displayRuntime.selectRecentBagItem(top)
          elseif index then
            compat.selectBattleBagItem(top, index)
            displayRuntime.recentItem:watch(session.game.save, menu.items[index].value)
            press("a")
          end
        end
        return
      end
      if y < HEADER then
        if categorizedBag(top) then
          if x < 18 then
            press("b")
          elseif x < 40 then
            press("left")
          elseif x >= 86 and x < 108 then
            press("right")
          end
        elseif x < 24 then
          press("b")
        end
      else
        local first, count = choiceWindow(menu.items or {}, menu.index)
        local row = math.floor((y - 25) / 28) + 1
        if x >= 8 and x < 152 and row >= 1 and row <= count then
          compat.selectBattleBagItem(top, first + row - 1)
          press("a")
        end
      end
      return
    end
    local raw = battleState()
    if top and top ~= raw and not top.isTextBox then
      return
    end
    if session.battle.prompt == "safari" then
      local choice = choiceAt(x,y,true)
      local action = displayRuntime.SafariPage.action(displayRuntime.SafariPage.model(session.battle), choice)
      if not action then return end
      submit("safari", { action = action })
      return
    end
    if session.battle.prompt == "mimic" then
      local index
      if THEME.style == "hgss" then
        index = THEME.hgss:mimicHit(x * THEME.hgssScale,
          y * THEME.hgssScale, #(session.battle.mimicMoves or {}))
      elseif x >= 8 and x < 152 then
        index = math.floor((y - 25) / 28) + 1
      end
      if index and index >= 1 and index <= #(session.battle.mimicMoves or {}) then
        submit("mimic", { index = index })
      end
      return
    end
    if session.battle.prompt == "forget" then
      local mon = raw and screenContract(raw, "forget")
      if THEME.style == "hgss" then
        local hx, hy = x * THEME.hgssScale, y * THEME.hgssScale
        if hy < 30 and hx < 27 then
          press("b")
          return
        end
        local action, slot = displayRuntime.MovePage.hit(displayRuntime.learningMoveModel({
          mon = mon or {}, newMoveId = raw.pendingLearn and raw.pendingLearn.move }), hx, hy)
        if type(action) == "number" then slot, action = action, "move" end
        local details = assist("move_details")
        if action == "new" and details then
          session.moveInfo = compat.moveInfoEntry(
            raw.pendingLearn and raw.pendingLearn.move)
        elseif action and mon and mon.moves[slot] then
          if action == "info" and not details then action = "move" end
          if action == "info" then
            session.moveInfo = compat.moveInfoEntry(mon.moves[slot])
          else
            raw.forgetIndex, session.battle.forgetIndex = slot, slot
            press("a")
          end
        end
        session.dirty = session.moveInfo ~= nil or session.dirty
        return
      end
      if y < HEADER and x < 24 then
        press("b")
      elseif raw and assist("move_details")
          and inside(x, y, 137, 22, 17, 15) then
        session.moveInfo = compat.moveInfoEntry(raw.pendingLearn and raw.pendingLearn.move)
      elseif mon and x >= 8 and x < 152 and y >= 38
          and y < 38 + #mon.moves * 25 then
        raw.forgetIndex = math.floor((y - 38) / 25) + 1
        if assist("move_details") and x >= 137 then
          session.moveInfo = compat.moveInfoEntry(mon.moves[raw.forgetIndex])
        else
          press("a")
        end
      end
      session.dirty = true
      return
    end
    if y < HEADER and x < 24
       and (session.moveInfo or session.battle.prompt == "moves") then
      back()
      return
    end
    if not session.moveInfo and session.battle.nativeCanReveal then press("a"); return end
    if session.moveInfo or session.battle.prompt == "locked" then return end
    if displayRuntime.ds and session.battle.prompt=="target" then
      local target=displayRuntime.dsTargetAt(x,y)
      if target=="back" then return submit("back") end
      if target~=nil then return submit("target",{target=target}) end
      return
    end
    if displayRuntime.ds and session.battle.prompt ~= "menu" and session.battle.prompt ~= "moves" then
      if session.battle.prompt == "advance" then press("a") end
      return
    end
    if session.battle.prompt == "advance" then
      press("a")
      return
    end
    if session.battle.prompt == "moves" then
      -- Mod path [Gen 3]: a battle extension (a Dynamax scene...) holds the move menu.
      if session.battle.inputHold then return end
      local form=session.battle.formation
      local key=form and formationAt(form,x,y)
      if key then
        if displayRuntime.ds:pressFormation(session.battle,key) then
          displayRuntime.haptic("snap")
          session.dirty=true
        end
        return
      end
      local action = session.battle.actionButtons and session.battle.actionButtons[1]
      if action then
        local hit
        if THEME.style == "hgss" then
          hit = THEME.hgss:battleActionHit(x * THEME.hgssScale, y * THEME.hgssScale,
            session.battle.kind == "wild" or session.battle.wild)
        else
          hit = inside(x, y, 104, 1, 54, 17)
        end
        if hit then
          local ctx = displayRuntime.gen3 and displayRuntime.gen3:battleContext(session.battle)
          if displayRuntime.battleExtensions.press(action.id, ctx) then displayRuntime.haptic("snap") end
          return
        end
      end
      local slot,info=moveAt(x,y)
      if slot=="back" then back(); return end
      local move = session.battle.moves[slot]
      if not move then return end
      local disabled = THEME:moveUnavailableReason(move) ~= nil
      if assist("move_details") and info then
        move.battleSlot = slot
        session.moveInfo = move
        hgssRuntime.beginAnimation("battle_move_info")
        session.dirty = true
      elseif not disabled then
        submit("move", { slot = slot })
      end
      return
    end
    if session.battle.prompt ~= "menu" then return end
    local choice=choiceAt(x,y)
    if not choice then return end
    if displayRuntime.gen3 or displayRuntime.ds then
      choice = ({ "fight", "party", "item", "run" })[choice]
      if choice=="run" and session.battle.itemUsed then return end
      if choice == "run" and displayRuntime.ds and displayRuntime.ds.four and session.battle.backToFirst then
        if displayRuntime.ds:undoDouble(session.battle) then
          if displayRuntime.touchDispatch then displayRuntime.touchGuard.pending = true end
          displayRuntime.haptic("snap")
          session.dirty = true
        end
        return
      end
      if displayRuntime.ds and displayRuntime.ds:openPanel(choice, session.battle) then
        displayRuntime.haptic("snap")
        session.dirty = true
        return
      end
      submit("menu", { choice = choice })
      return
    end
    local raw = battleState()
    if raw and session.game.stack:top() == raw then
      raw.menuIndex = choice
      press("a")
    end
    session.dirty = true
  end

  return tapBattle
end
