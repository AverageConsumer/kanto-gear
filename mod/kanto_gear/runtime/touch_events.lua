return function(
  HEIGHT, THEME, WIDTH, battleState, compat, currentBattleUIMode,
  dialogueChoice, displayRuntime, hgssRuntime, holdTextSpeed, mod, pageSwipeAllowed,
  pcSession, refreshBattle, screenContract, screenState, session, swipe,
  swipeVertical, tap, textTouch
)
  function displayRuntime.updateHomeLongPress(now)
    local down = session.touchDown
    if not down or down.blockedUntilRelease or not down.homeTile
        or THEME.style ~= "hgss" or session.page ~= "HOME"
        or displayRuntime.home.editing
        or displayRuntime.homeHelpActive() then return false end
    local dx = ((down.currentX or down.x) - down.x) * THEME.hgssScale
    local dy = ((down.currentY or down.y) - down.y) * THEME.hgssScale
    if not displayRuntime.Home.longPress(now - down.at, dx, dy) then
      return false
    end
    displayRuntime.home.editing = true
    displayRuntime.home.swapSource = nil
    down.blockedUntilRelease = true
    displayRuntime.haptic("hold")
    session.dirty = true
    return true
  end

  function displayRuntime.syncTouchGuard()
    local mode, top = screenState()
    local raw = battleState()
    local text = textTouch(top) ~= nil or raw and top == raw
      and raw.phase ~= "menu" and raw.phase ~= "moves" and raw.phase ~= "moveSelect"
      and raw.phase ~= "choose-forget" and raw.phase ~= "stats-box"
      and raw.phase ~= "mimicSelect"
      and (raw.phase == "messages" or raw.message ~= nil) or false
    local nativeMenu = displayRuntime.startMenu()
    local key = table.concat({ tostring(top), text and "text" or tostring(top and top.phase),
      tostring(top and top.submenu), tostring(top and top.page),
      tostring(top and top.lower),
      tostring(mod.options:get("keyboard_layout")),
      tostring(top and top.kind), tostring(top and top.mode),
      tostring(top and top.activeBattler), tostring(nativeMenu and nativeMenu.nativeKey),
      tostring(top and top.picking), tostring(top and top.qtyState),
      tostring(top and top.confirm), tostring(top and top.selecting),
      tostring(not text and top and top.message ~= nil),
      tostring(session.moveInfo), tostring(session.fieldChoice), tostring(session.pendingFly), tostring(session.battleInfoDetail), tostring(displayRuntime.enemyInfoSelection),
      tostring(session.partyActionSlot), tostring(displayRuntime.localSummary),
      tostring(displayRuntime.localSummary and displayRuntime.localSummary.page),
      tostring(displayRuntime.nativeSummary and displayRuntime.nativeSummary.page), tostring(session.page), tostring(mode),
      tostring(session.page == "MAP" and displayRuntime.regionCursor.fly),tostring(displayRuntime.travelPreview),
      -- A stick gesture belongs to the field until lift, even across a
      -- continuous connection. Every other screen change still invalidates it.
      tostring(displayRuntime.walk.stick and displayRuntime.walk.stick.localMap.overview.mapId
        or (session.page == "MAP" or session.page == "LOCAL") and session.mapId),
      tostring(session.page == "LOCAL" and displayRuntime.explorer.mapFull),
      tostring(displayRuntime.touchChoice and displayRuntime.touchChoice.page),
      tostring(session.page == "PSS" and (displayRuntime.pss.state .. ":"
        .. tostring(displayRuntime.pss.inUse) .. ":" .. tostring(displayRuntime.pss.selected)
        .. ":" .. displayRuntime.pss.page)),
      tostring(displayRuntime.StartMenu.window(nativeMenu or top)),
      tostring(displayRuntime.noticeShadeActive()),
      tostring(displayRuntime.noticeShadeActive() and displayRuntime.notices.historyPage),
      tostring(displayRuntime.autoBattle.shown) }, ":")
    if session.battle and currentBattleUIMode() == "info" then
      key = "battle-info:" .. tostring(raw) .. ":" .. tostring(displayRuntime.enemyInfoSelection)
        .. ":" .. tostring(session.battleInfoDetail)
      text = false
    end
    displayRuntime.touchGuard:sync(key, text, love.timer.getTime())
    local animation = hgssRuntime.animation
    if not text and animation then
      displayRuntime.touchGuard.readyAt = math.max(displayRuntime.touchGuard.readyAt,
        (animation.started or animation.queued or love.timer.getTime()) + animation.duration)
    end
    if not text and session.textSpeedToken then
      session.textSpeedReleasePending = false
      holdTextSpeed(false)
    end
    return displayRuntime.touchGuard
  end

  function displayRuntime.dispatchTouchTap(fn, x, y, down)
    -- Pointer hooks can run between the regular 50ms snapshots. Never send
    -- an old "advance" action to a battle that has already reached its menu.
    if battleState() then displayRuntime.perf:call("battle_snapshot", refreshBattle) end
    displayRuntime.motion.started, displayRuntime.motion.cached = nil, nil
    displayRuntime.touchDispatch = true
    fn(x, y, down)
    displayRuntime.touchDispatch = false
    displayRuntime.syncCompanionDetails()
    displayRuntime.syncTouchGuard()
  end

  -- Save the tile under the finger before the camera follows the next step.
  -- The avatar and current goal stop travel. Let guide tabs open immediately.
  local function redirect(x, y, guard)
    local down = { epoch = guard.epoch, at = love.timer.getTime(),
      x=x/THEME.hgssScale, y=y/THEME.hgssScale }
    displayRuntime.beginMapDrag(down, x, y)
    local drag, model = down.localMap, displayRuntime.explorer.renderModel
    if drag then
      local action, slot = THEME.hgss:explorerHit(x / THEME.hgssScale, y / THEME.hgssScale, model)
      if drag.onPlayer and (not action or action=="player_scan") then
        displayRuntime.stopWalk()
        down.stopOnly = true
        return down
      end
      if drag.panOnly and not action then
        displayRuntime.stopWalk()
        down.stopOnly = true
        return down
      end
      if action == "person" or not drag.onPlayer and
          (not action or action == "marker" and model.markers[slot].kind == "warp") then
        down.redirect = drag.target
        if action == "person" then
          down.person, drag.noAim = model.markers[slot], true
        end
        return down
      end
    end
    displayRuntime.stopWalk()
    if model and y >= 170 and THEME.hgss:explorerHit(x / THEME.hgssScale, y / THEME.hgssScale, model) then
      return
    end
    down.blockedUntilRelease = true
    return down
  end

  -- Own the complete gesture, even if a map change or battle intervenes.
  local function journeyPointer(action,x,y,guard)
    local walk=displayRuntime.walk
    local down,t=session.touchDown,walk.trip or walk.options
    local owned=down and down.journey
    if not owned and (down or not t or action~="down" and action~="tap") then return end
    local now=love.timer.getTime()
    local mode,top=screenState()
    local visible=t and THEME.style=="hgss" and session.page=="LOCAL" and displayRuntime.explorer.mapFull
      and not session.battle and not session.pendingFly and not session.pendingAction
      and not session.fieldChoice and not session.moveInfo and not session.radarOpen
      and not displayRuntime.nativeHandoff and (mode=="active" or displayRuntime.journeyDialogue(mode,top))
    local column,index
    if visible and x and y then
      local model=displayRuntime.explorer.renderModel
      if t.explorer and mode=="active" and model and model.optionsRight
          and x>=5 and x<model.optionsRight and y>=29 and y<47 then
        column=-1
      elseif not t.explorer or t.open or mode=="textbox" then
        column,index=THEME.hgss:journeyHit(t,x,y)
        -- A map gesture should work on its first try, even with a picker open.
        if t.explorer and mode=="active" and y<170 and (not column or column==0) then
          if not owned and guard:allow(now) then
            displayRuntime.closeExplorerControls()
            session.dirty=true
          end
          column=nil
        end
      end
    end
    if owned then
      if action=="up" or action=="cancel" then
        session.touchDown=nil
        session.dirty=true
        if action=="up" and t==owned and index~=0 and column==down.column and index==down.index
            and t.menu==down.menu and guard:allow(now,down.epoch) then
          displayRuntime.chooseJourney(t,column,index)
        end
      end
      return true
    end
    if not column then return end
    if index==0 then
      if action=="down" then session.touchDown={blockedUntilRelease=true} end
      return true
    end
    if not guard:allow(now) then
      if action=="down" then session.touchDown={blockedUntilRelease=true} end
    elseif action=="tap" then
      displayRuntime.chooseJourney(t,column,index)
    else
      session.touchDown={journey=t,column=column,index=index,menu=t.menu,epoch=guard.epoch,
        x=x/THEME.hgssScale,y=y/THEME.hgssScale,at=now}
      session.dirty=true
    end
    return true
  end

  local function takeOverRoute(mode)
    if mode~="active" or session.battle then return end
    local walk=displayRuntime.walk
    if walk.trip then displayRuntime.endJourney() end
    if walk.paused and walk.paused.phase=="return" then displayRuntime.stopWalk() end
  end

  local function touchEvent(value, sourceWidth, sourceHeight)
    if displayRuntime.gearModules.anyShown()
        and not displayRuntime.noticeShadeOwnsTouch()
        and not (displayRuntime.noticeOwnsTouch and displayRuntime.noticeOwnsTouch("canvas")) then return end
    local action, sx, sy = value:match("^(%a+),(%d+),(%d+)$")
    local x, y = tonumber(sx), tonumber(sy)
    if not action then
      sx, sy = value:match("^(%d+),(%d+)$")
      x, y, action = tonumber(sx), tonumber(sy), "tap"
    end
    if session.battle and (action=="down" or action=="tap") then displayRuntime.cancelEscape() end
    -- The topmost card owns its whole gesture before page controls, Notes,
    -- long-press detection or legacy coordinate quantization can see it.
    local noticeX = x and x * 240 / (sourceWidth or WIDTH)
    local noticeY = y and y * 216 / (sourceHeight or HEIGHT)
    if displayRuntime.noticeShadeTouch(action, noticeX, noticeY) then return end
    if displayRuntime.noticeCanvasTouch and displayRuntime.noticeCanvasTouch(action, noticeX, noticeY) then
      return
    end
    -- Notes consumes continuous input before the legacy 160x144 quantization
    -- and before swipe recognition. All other Gear pages keep their contract.
    if displayRuntime.notesShown() then
      if x then
        x = x * 240 / (sourceWidth or WIDTH)
        y = y * 216 / (sourceHeight or HEIGHT)
      end
      displayRuntime.notesPointer(action, x, y)
      session.touchDown = nil
      return
    end
    local mapX, mapY = x and x * 240 / (sourceWidth or WIDTH), y and y * 216 / (sourceHeight or HEIGHT)
    if x and sourceWidth and sourceHeight then
      x = math.max(0, math.min(WIDTH - 1,
        math.floor(x * WIDTH / sourceWidth)))
      y = math.max(0, math.min(HEIGHT - 1,
        math.floor(y * HEIGHT / sourceHeight)))
    end
    local guard = displayRuntime.syncTouchGuard()
    if session.touchDown and session.touchDown.blockedUntilRelease then
      if action == "up" or action == "cancel" then
        session.touchDown = nil
        session.dirty = true
      end
      return
    end
    if journeyPointer(action,mapX,mapY,guard) then return end
    if displayRuntime.travelPreview and session.page=="MAP" and screenState()=="active"
        and not session.battle and not session.pendingFly and not session.pendingAction
        and not session.fieldChoice and not displayRuntime.displaySetupModal then
      return displayRuntime.travelPointer(action,mapX,mapY,guard)
    end
    if action == "down" and x then
      session.textSpeedReleasePending = false
      holdTextSpeed(false)
      if not guard:allow(love.timer.getTime()) then
        session.touchDown = { blockedUntilRelease = true }
        return
      end
      local mode, top = screenState()
      takeOverRoute(mode)
      if displayRuntime.walk.node and mode == "active" then
        session.touchDown = redirect(mapX, mapY, guard)
        if session.touchDown then return end
      end
      local speed = not (session.battle and currentBattleUIMode() == "info") and textTouch(top) == "speed"
      session.touchDown = { x = x, y = y,
        epoch = guard.epoch,
        at = love.timer.getTime(),
        pageSwipe = displayRuntime.pageChoice() or pageSwipeAllowed(mode, session.battle)
          or THEME.style == "hgss" and not session.moveInfo
            and compat.isScreen(top, "summary"),
        textSpeed = speed,
        input = mode == "title" or mode == "active" or mode == "textbox" or session.battle
          or screenContract(top, "naming")
          or dialogueChoice() or displayRuntime.startMenu() or compat.isScreen(top, "summary")
          or displayRuntime.moveLearnScreen()
          or displayRuntime.fieldPpMoveScreen()
          or displayRuntime.fieldBagParty()
          or compat.levelUpMon(top) or displayRuntime.levelUp:fieldMon(top)
          or pcSession() }
      if mode == "active" and THEME.style == "hgss" and session.page == "HOME"
          and not displayRuntime.home.library
          and not displayRuntime.homeHelpActive() then
        local hx, hy = x * THEME.hgssScale, y * THEME.hgssScale
        local tile = displayRuntime.homeTileAt(hx, hy)
        local emptyHome = #(displayRuntime.home.layout.tiles or {}) == 0
        session.touchDown.homeTile = tile and tile.id
          or (emptyHome and hy >= 30 and "__empty" or nil)
      end
      session.touchDown.homeHelp = displayRuntime.homeHelpActive()
      if mode == "active" and session.page == "LOCAL" then
        displayRuntime.beginMapDrag(session.touchDown, mapX, mapY)
        local drag = session.touchDown.localMap
        if drag then
          local hit, slot = THEME.hgss:explorerHit(mapX / THEME.hgssScale, mapY / THEME.hgssScale,
            displayRuntime.explorer.renderModel)
          if hit == "label" then session.touchDown.blockedUntilRelease = true
          elseif hit == "person" then
            drag.person, drag.noAim, drag.onPlayer = displayRuntime.explorer.renderModel.markers[slot], true, false
          elseif hit == "recenter" then session.touchDown.localMap = nil
          else drag.noAim = hit ~= nil end
        end
      end
      if mode == "active" and not session.battle and session.page == "STORE" and THEME.style == "hgss"
          and displayRuntime.home.storeView == "apps" and not displayRuntime.home.storeConfirm
          and not displayRuntime.home.storeReceived then
        local _, _, current, pages = displayRuntime.storeSelection("apps")
        if pages > 1 then
          local _, _, _, _, thumbY, thumbH = THEME.hgss:storeScrollGeometry(current, pages)
          if THEME.hgss:storeScrollHit(mapX, mapY, pages) then
            session.touchDown.storeView, session.touchDown.storePages = "apps", pages
            session.touchDown.storeGrab = mapY >= thumbY and mapY < thumbY + thumbH and mapY - thumbY or thumbH / 2
            displayRuntime.dragStoreScroll(session.touchDown, mapY)
          end
        end
      end
      if mode == "active" and not session.battle and session.page == "MAP" and THEME.style == "hgss"
          and not session.pendingFly and not session.pendingAction and not session.fieldChoice then
        local model = displayRuntime.regionMapModel()
        -- Native menus can cover MAP. Only an atlas gesture may reserve
        -- the confirmation strip on release, including a drag into it.
        session.touchDown.regionMap = true
        if model.pick and displayRuntime.RegionPage.inside(model, mapX, mapY) then
          session.touchDown.mapModel, session.touchDown.mapX, session.touchDown.mapY = model, mapX, mapY
          displayRuntime.RegionPage.select(displayRuntime.regionCursor, model, mapX, mapY)
        elseif model.pick and displayRuntime.RegionPage.confirmHit(mapX, mapY) then
          session.touchDown.mapConfirm = true
        end
      end
      if speed then holdTextSpeed(true) end
      session.dirty = true
    elseif (action == "move" or action == "moved") and x and session.touchDown then
      if session.touchDown.localMap and displayRuntime.updateWalkAim(love.timer.getTime(), mapX, mapY) then return end
      if session.touchDown.redirect then
        local drag = session.touchDown.localMap
        if (mapX - drag.x)^2 + (mapY - drag.y)^2 >= (session.touchDown.person and 100 or 36) then
          session.touchDown.redirect = nil
          displayRuntime.stopWalk()
          displayRuntime.dragLocalMap(session.touchDown, mapX, mapY)
        end
        return
      end
      session.touchDown.currentX, session.touchDown.currentY = x, y
      if session.touchDown.localMap and guard:allow(love.timer.getTime(), session.touchDown.epoch) then
        displayRuntime.dragLocalMap(session.touchDown, mapX, mapY)
      end
      if session.touchDown.storeView and guard:allow(love.timer.getTime(), session.touchDown.epoch) then
        displayRuntime.dragStoreScroll(session.touchDown, mapY)
      end
      if session.touchDown.mapModel then
        session.touchDown.mapPointerX, session.touchDown.mapPointerY = mapX, mapY
        displayRuntime.RegionPage.select(displayRuntime.regionCursor, session.touchDown.mapModel, mapX, mapY)
        session.dirty = true
      end
    elseif action == "cancel" then
      if displayRuntime.walk.stick or displayRuntime.walk.aim or session.touchDown and session.touchDown.redirect then
        displayRuntime.stopWalk()
      end
      session.textSpeedReleasePending = false
      holdTextSpeed(false)
      session.touchDown = nil
      displayRuntime.regionCursor.selected = false
      session.dirty = true
    elseif action == "tap" and x then
      -- Some hosts report down/tap/up for one gesture. Only its up may commit.
      if session.touchDown or not guard:allow(love.timer.getTime()) then return end
      local mode, top = screenState()
      takeOverRoute(mode)
      if displayRuntime.walk.node and mode == "active" then
        local down = redirect(mapX, mapY, guard)
        if down and down.redirect then displayRuntime.walkTo(down.redirect, mapX, mapY, false, false, down.person) end
        if down then return end
      end
      if not (session.battle and currentBattleUIMode() == "info") and textTouch(top) == "speed" then
        holdTextSpeed(true)
        session.textSpeedReleasePending = true
      else
        displayRuntime.dispatchTouchTap(tap, x, y)
      end
    elseif action == "up" and x and session.touchDown then
      local down = session.touchDown
      if displayRuntime.walk.aim then return displayRuntime.finishWalkAim(love.timer.getTime(), mapX, mapY) end
      if down.redirect then
        session.touchDown = nil
        local drag = down.localMap
        if guard:allow(love.timer.getTime(), down.epoch)
            and (mapX - drag.x)^2 + (mapY - drag.y)^2 < (down.person and 100 or 36) then
          displayRuntime.walkTo(down.redirect, drag.x, drag.y,
            displayRuntime.Home.longPress(love.timer.getTime() - down.at, 0, 0), false, down.person)
        else
          displayRuntime.stopWalk()
        end
        return
      end
      if displayRuntime.walk.stick then
        displayRuntime.stopWalk()
        session.touchDown, session.dirty = nil, true
        return
      end
      local dx, dy = x - down.x, y - down.y
      session.touchDown = nil
      session.dirty = true
      if not guard:allow(love.timer.getTime(), down.epoch) then
        session.textSpeedReleasePending = false
        holdTextSpeed(false)
        return
      end
      if down.localMap and displayRuntime.dragLocalMap(down, mapX, mapY) then return end
      if down.stopOnly then return end
      if down.localMap and displayRuntime.releasePlayer(down) then return end
      if down.storeView then
        displayRuntime.dragStoreScroll(down, mapY)
        return
      end
      if down.mapModel then
        local state, Page = displayRuntime.regionCursor, displayRuntime.RegionPage
        Page.select(state, down.mapModel, mapX, mapY)
        return
      end
      if down.regionMap and (down.mapConfirm or displayRuntime.RegionPage.confirmHit(mapX, mapY)) then
        if session.page == "MAP" and down.mapConfirm and displayRuntime.RegionPage.confirmHit(mapX, mapY)
            and math.abs(dx) < 12 and math.abs(dy) < 12 then
          displayRuntime.dispatchTouchTap(tap, x, y)
        end
        return
      end
      if down.homeHelp then
        if displayRuntime.homeHelpActive()
            and math.abs(dx) < 12 and math.abs(dy) < 12
            and THEME.hgss:homeHelpHit(down.x * THEME.hgssScale,
              down.y * THEME.hgssScale, displayRuntime.homePageElements()) then
          displayRuntime.tapHomeHelp(x * THEME.hgssScale, y * THEME.hgssScale)
        end
        return
      end
      if down.textSpeed then
        session.textSpeedReleasePending = true
        return
      end
      if math.abs(dx) >= 24 and math.abs(dx) > math.abs(dy) * 1.25 then
        if down.pageSwipe then
          displayRuntime.touchDispatch = true
          swipe(dx, down)
          displayRuntime.touchDispatch = false
          displayRuntime.syncTouchGuard()
        end
      elseif math.abs(dy) >= 24 and math.abs(dy) > math.abs(dx) * 1.25 then
        displayRuntime.touchDispatch = true
        swipeVertical(dy, down)
        displayRuntime.touchDispatch = false
        displayRuntime.syncTouchGuard()
      elseif (dialogueChoice() or displayRuntime.startMenu())
          and (math.abs(dx) >= 12 or math.abs(dy) >= 12) then
        return
      elseif down.input then
        displayRuntime.dispatchTouchTap(tap, x, y, down)
      end
      mod.log:info("touch up x=%d y=%d", x, y)
    end
  end

  return touchEvent
end
