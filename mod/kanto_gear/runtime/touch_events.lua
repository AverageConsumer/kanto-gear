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
        or down.homeHeld or displayRuntime.home.library
        or session.battle or session.fieldChoice or session.pendingAction
        or displayRuntime.homeHelpActive() then return false end
    local dx = ((down.currentX or down.x) - down.x) * THEME.hgssScale
    local dy = ((down.currentY or down.y) - down.y) * THEME.hgssScale
    if not displayRuntime.Home.longPress(now - down.at, dx, dy) then
      return false
    end
    displayRuntime.home.editing = true
    displayRuntime.home.swapSource = nil
    if down.homeTile == "__empty" then down.blockedUntilRelease = true
    else down.homeHeld = down.homeTile end
    displayRuntime.haptic("hold")
    session.dirty = true
    return true
  end

  -- Only a released walk to a warp can arm one follow-up field press.
  -- Keep the normal epoch changes through the DS busy/active transition.
  local function dsExplorer()
    local ds=displayRuntime.ds
    return ds and (ds.four or ds.generation==5)
  end
  local crossing
  function displayRuntime.syncTouchGuard()
    local mode, top = screenState()
    local raw = battleState()
    local text = textTouch(top) ~= nil or raw and top == raw
      and raw.phase ~= "menu" and raw.phase ~= "moves" and raw.phase ~= "moveSelect"
      and raw.phase ~= "choose-forget" and raw.phase ~= "stats-box"
      and raw.phase ~= "mimicSelect"
      and (raw.phase == "messages" or raw.message ~= nil) or false
    local ds, revision = displayRuntime.ds
    if crossing then
      if session.page ~= "LOCAL" or not displayRuntime.explorer.mapFull or raw or text
          or displayRuntime.travelPreview or displayRuntime.explorer.locationPreview
          or displayRuntime.noticeShadeActive() or displayRuntime.sourceGame ~= crossing.game
          or mode ~= "active" and not (top and top.screenId == "DS:busy") then
        crossing = nil
      elseif crossing.to and crossing.to ~= session.mapId then
        crossing = nil
      elseif session.mapId == crossing.from then
        if not displayRuntime.walk.node and mode == "active" and not mod.world:isBusy() then crossing = nil end
      elseif session.mapId then
        crossing.to = session.mapId
        if crossing.untilTime and love.timer.getTime() >= crossing.untilTime then
          crossing = nil
        elseif not crossing.untilTime and mode == "active" and not mod.world:isBusy() then
          crossing.untilTime = love.timer.getTime() + displayRuntime.touchGuard.quiet
        end
      end
    end
    local summary = displayRuntime.localSummary
    local home = displayRuntime.home
    local team = ds and session.page == "HOME" and home.layout
      and displayRuntime.Home.find(home.layout, "party_team_widget")
    if ds and not session.battle
        and (session.page == "PARTY" or summary or team and team.page == home.page) then
      revision = ds:partyRevision()
      if revision ~= displayRuntime.partyRevision then
        displayRuntime.partyRevision = revision
        home.widgetCache = nil
        session.partyActionSlot, session.partyMoveFrom, session.dirty = nil, nil, true
      end
      -- The detail overlay holds a copy. Follow PP changes, but never
      -- switch the open description to a different move in the same slot.
      local info = session.moveInfo
      if summary and info and info.summarySlot then
        local moves = summary.mon.moves
        local move = moves and moves[info.summarySlot]
        if not move or move.id ~= info.id then
          session.moveInfo, session.dirty = nil, true
        elseif move.pp ~= info.pp or move.maxPp ~= info.maxPp then
          session.moveInfo, session.dirty = hgssRuntime.summaryMove(summary, info.summarySlot), true
        end
      end
    end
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
      tostring(session.pendingAction), tostring(session.partyActionSlot), tostring(revision),
      tostring(revision and session.partyMoveFrom), tostring(displayRuntime.localSummary),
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
    -- A turn away from water can put Bicycle under a held rod button.
    -- Track the action layout, not the table rebuilt on each field poll.
    if session.page == "TOOLS" and not session.battle then
      key = key .. ":" .. tostring(session.toolsKey) .. ":" .. tostring(session.tools.page or 1)
    end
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

  local function sameCommand(down,x,y)
    -- Eight input pixels match the 12-pixel slop in Gear's 240-wide view.
    if down.dsCommand~=nil and (x-down.x)^2+(y-down.y)^2>=64 then return false end
    local target,move,user,itemState=displayRuntime.dsCommandAt(x,y)
    return target==down.dsCommand and move==down.dsMove
      and user==down.dsUser and itemState==down.dsItemState
  end

  function displayRuntime.dispatchTouchTap(fn, x, y, down)
    -- Pointer hooks can run between the regular 50ms snapshots. Never send
    -- an old "advance" action to a battle that has already reached its menu.
    if battleState() then displayRuntime.perf:call("battle_snapshot", refreshBattle) end
    -- A small drift between adjacent DS rows can turn a foe into an
    -- ally. Check after the live snapshot, including the acting partner.
    if down and (down.dsCommand~=nil or displayRuntime.checkBattleTouch()) then
      if down.dsSlid or not sameCommand(down,x,y) then return end
    end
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
    if session.page == "LOCAL" and THEME.style ~= "hgss" and displayRuntime.explorer.compact then return end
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
      local top=model and model.placeY or 29
      if t.explorer and mode=="active" and model and model.optionsRight
          and (not t.menu or top==29) and x>=(model.placeX or 5) and x<model.optionsRight and y>=top and y<top+18 then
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
      -- Keep consuming a cancelled swipe so it cannot turn into a map tap
      -- or change the saved travel mode when it returns to the first row.
      if not x or not y or t~=owned or column~=down.column or index~=down.index or t.menu~=down.menu then
        down.journeyCancelled=true
      else
        local dx,dy=x-down.x*THEME.hgssScale,y-down.y*THEME.hgssScale
        if dx*dx+dy*dy>=144 then down.journeyCancelled=true end
      end
      if action=="up" or action=="cancel" then
        session.touchDown=nil
        session.dirty=true
        if action=="up" and not down.journeyCancelled and index~=0 and guard:allow(now,down.epoch) then
          displayRuntime.chooseJourney(t,column,index)
        end
      end
      return true
    end
    if not column then
      -- A stop never issues input. Honor it even during the short
      -- post-crossing guard, but leave all new destinations guarded.
      if visible and mode=="active" and walk.trip and displayRuntime.atExplorerGoal
          and displayRuntime.atExplorerGoal(displayRuntime.explorer.renderModel,x,y,t) then
        displayRuntime.endJourney()
        if action=="down" then session.touchDown={blockedUntilRelease=true} end
        return true
      end
      return
    end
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

  -- Keep the selected handle on its original track, even when the finger
  -- crosses the other handle or ends over the confirmation strip.
  local function dexSlider(down,x,y)
    local panel=down.dexPanel
    if panel~=displayRuntime.pokedex.research or session.page~="POKEDEX" then return end
    local vertical=down.dexVertical
    local pos=vertical and math.max(0,math.min(167,math.floor((y-30)*256/240)))
      or math.max(52,math.min(204,math.floor(x*256/240)))
    if pos==down.dexPos then return end
    down.dexPos=pos
    local ok,err=pcall(panel.input,panel,vertical and 252 or pos,vertical and pos or down.dexTrack)
    if not ok then
      mod.log:warn("Dex slider: %s",tostring(err))
      displayRuntime.closeDexResearch()
      displayRuntime.pokedex.view="index"
    end
    session.dirty=true
  end

  local function resumeFieldPress(previous, guard, x, y, now)
    if not previous.to or previous.to ~= session.mapId or previous.game ~= displayRuntime.sourceGame
        or not dsExplorer() or displayRuntime.travelPreview
        or previous.untilTime and now >= previous.untilTime
        or now >= guard.readyAt or now < previous.at + guard.quiet or guard.pending
        or session.touchDown or session.battle or hgssRuntime.animation
        or THEME.style ~= "hgss" or screenState() ~= "active"
        or mod.world:isBusy() then return end
    local model = displayRuntime.explorer.renderModel
    if not model or not model.overview or model.overview ~= session.localMap
        or model.overview.mapId ~= previous.to then return end
    local probe = {}
    displayRuntime.beginMapDrag(probe,x,y)
    if not probe.localMap or probe.localMap.panOnly or probe.localMap.onPlayer
        or displayRuntime.readTile(model,x,y)
        or THEME.hgss:explorerHit(x/THEME.hgssScale, y/THEME.hgssScale, model) then return end
    -- Count the quiet interval from lift-off for this terrain press only.
    -- Stale releases still fail the epoch check.
    guard.readyAt = now
  end

  -- A visible pin can be dismissed during the page guard. Own the whole
  -- gesture so sliding off the crosshair can never select a walk target.
  local function itemCrosshair(x,y,guard)
    local walk,e = displayRuntime.walk,displayRuntime.explorer
    if not x or session.page ~= "LOCAL" or guard.pending or guard.text
        or not displayRuntime.ds or THEME.style ~= "hgss" or walk.node or walk.trip
        or walk.options and walk.options.menu or session.radarOpen or session.moveInfo or session.pendingFly
        or session.battle or session.fieldChoice or session.pendingAction or displayRuntime.travelPreview
        or displayRuntime.displaySetupModal or e.locationPreview then return end
    local model = e.renderModel
    if not model or model.mapFull~=e.mapFull or not model.overview
        or model.overview.mapId~=session.mapId then return end
    -- The compact card owns a selection key. The expanded guide owns a
    -- pin instead. Neither may dismiss a different item on release.
    local pin
    if e.mapFull then
      if walk.focus and walk.focus.kind=="item" then pin=walk.focus end
    elseif e.view=="items" and model.selected and model.selected.kind=="item"
        and model.selected.key==e.selected and model.selectedMarker then
      pin=e.selected
    end
    if pin and screenState()=="active"
        and THEME.hgss:explorerHit(x/THEME.hgssScale,y/THEME.hgssScale,model)=="recenter" then
      return pin
    end
  end

  local function touchEvent(value, sourceWidth, sourceHeight)
    local previous = crossing
    crossing = nil
    if displayRuntime.gearModules.anyShown()
        and not displayRuntime.noticeShadeOwnsTouch()
        and not (displayRuntime.noticeOwnsTouch and displayRuntime.noticeOwnsTouch("canvas")) then return end
    local action, sx, sy = value:match("^(%a+),(%d+),(%d+)$")
    local x, y = tonumber(sx), tonumber(sy)
    if not action then
      sx, sy = value:match("^(%d+),(%d+)$")
      x, y, action = tonumber(sx), tonumber(sy), "tap"
    end
    -- Under a mod's own screen every touch only lets go of what is held.
    if displayRuntime.gearModules.resting()
        or displayRuntime.ds and displayRuntime.ds:modScreen() then action = "cancel" end
    if session.battle and (action=="down" or action=="tap") then displayRuntime.cancelEscape() end
    -- The topmost card owns its whole gesture before page controls, Notes,
    -- long-press detection or legacy coordinate quantization can see it.
    local noticeX = x and x * 240 / (sourceWidth or WIDTH)
    local noticeY = y and y * 216 / (sourceHeight or HEIGHT)
    if displayRuntime.ds and displayRuntime.ds:menuTouch(action,noticeX,noticeY) then
      session.touchDown=nil
      session.dirty=true
      return
    end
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
    -- A held Home tile owns the gesture until release, even over a
    -- remove badge. A swipe before the hold threshold still changes pages.
    local held = session.touchDown
    if held and held.itemCrosshair then
      if action == "cancel" or action == "up" then session.touchDown = nil end
      if guard.epoch ~= held.epoch or itemCrosshair(mapX,mapY,guard) ~= held.itemCrosshair then
        held.cancelled = true
      elseif action == "up" and not held.cancelled then
        displayRuntime.recenterExplorer()
      end
      return
    end
    if held and held.homeHeld then
      if action == "cancel" or action == "up" then
        local home = displayRuntime.home
        if action == "up" and x and session.page == "HOME" and home.editing
            and not home.library and not session.battle and not session.fieldChoice
            and not session.pendingAction and guard:allow(love.timer.getTime(), held.epoch)
            and (x - held.x)^2 + (y - held.y)^2 > (displayRuntime.Home.dragSlop / THEME.hgssScale)^2 then
          displayRuntime.dropHomeTile(held.homeHeld, mapX, mapY)
        end
        session.touchDown = nil
      elseif action == "move" or action == "moved" then
        held.currentX, held.currentY = x, y
      end
      session.dirty = true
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
      local now = love.timer.getTime()
      local pin = itemCrosshair(mapX,mapY,guard)
      if pin then
        session.touchDown = {itemCrosshair=pin,epoch=guard.epoch,x=x,y=y,at=now}
        return
      end
      if previous then resumeFieldPress(previous, guard, mapX, mapY, now) end
      if not guard:allow(now) then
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
      if displayRuntime.checkBattleTouch() then
        local down=session.touchDown
        down.dsCommand,down.dsMove,down.dsUser,down.dsItemState=displayRuntime.dsCommandAt(x,y)
      elseif mode=="active" and session.page=="SHINY" and THEME.style=="hgss" then
        displayRuntime.beginShinyTouch(session.touchDown,x*THEME.hgssScale,y*THEME.hgssScale)
      elseif mode=="active" and session.page=="POKEGEAR" and displayRuntime.ds then
        local down=session.touchDown
        down.gearApp=displayRuntime.deviceApp
        down.gearAction,down.gearId,down.gearContact,down.gearRing,down.gearPlaying=
          displayRuntime.gearTouch(x*THEME.hgssScale,y*THEME.hgssScale)
      elseif mode=="active" and session.page=="PSS" and THEME.style=="hgss" then
        local down=session.touchDown
        down.pssAction,down.pssValue=displayRuntime.pss:target(x*THEME.hgssScale,y*THEME.hgssScale)
      elseif mode=="active" and session.page=="BAG" and THEME.style=="hgss" then
        session.touchDown.bagView=displayRuntime.drawnBag
      end
      if mode == "active" and THEME.style == "hgss" and session.page == "HOME"
          and not session.fieldChoice and not session.pendingAction
          and not displayRuntime.home.library
          and not displayRuntime.homeHelpActive() then
        local hx, hy = x * THEME.hgssScale, y * THEME.hgssScale
        local tile = displayRuntime.homeTileAt(hx, hy)
        local emptyHome = #(displayRuntime.home.layout.tiles or {}) == 0
        session.touchDown.homeTile = tile and tile.id
          or (emptyHome and hy >= 30 and "__empty" or nil)
      end
      session.touchDown.homeHelp = displayRuntime.homeHelpActive()
      if mode == "active" and session.page == "LOCAL" and THEME.style ~= "hgss" then
        session.touchDown.compact = displayRuntime.explorer.compact
      elseif mode == "active" and session.page == "LOCAL" then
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
      if mode=="active" and not session.battle and session.page=="POKEDEX"
          and displayRuntime.pokedex.view=="search" and not session.fieldChoice then
        local panel=displayRuntime.pokedex.research
        if panel and panel.scrollable and panel:scrollable() and mapX*256/240>=248
            and mapY>=30 and (mapY-30)*256/240<168 then
          session.touchDown.dexPanel,session.touchDown.dexVertical=panel,true
          return dexSlider(session.touchDown,mapX,mapY)
        end
        if panel and (panel.notice==5 or panel.notice==6) then
          local sx,sy=mapX*256/240,(mapY-30)*256/240
          local track=sy>=46 and sy<74 and 60 or sy>=118 and sy<146 and 132
          if track and sx>=26 and sx<230 then
            session.touchDown.dexPanel,session.touchDown.dexTrack=panel,track
            return dexSlider(session.touchDown,mapX,mapY)
          end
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
      local contact = session.touchDown
      -- A return swipe can otherwise spend an item or commit a move.
      -- Reject only the tap, leaving vertical Bag paging available.
      if contact.dsCommand~=nil and not contact.dsSlid and not sameCommand(contact,x,y) then
        contact.dsSlid=true
      end
      if contact.compact and (x-contact.x)^2+(y-contact.y)^2 >= 16 then contact.compactMoved = true end
      if session.touchDown.dexPanel then
        if guard:allow(love.timer.getTime(),session.touchDown.epoch) then dexSlider(session.touchDown,mapX,mapY) end
        return
      end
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
      if down.dexPanel then return dexSlider(down,mapX,mapY) end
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
        local walk = displayRuntime.walk
        if down.localMap and dsExplorer() and walk.node and walk.warp then
          crossing = { from=walk.mapId, game=walk.game, at=love.timer.getTime() }
        end
      end
      mod.log:info("touch up x=%d y=%d", x, y)
    end
  end

  return touchEvent
end
