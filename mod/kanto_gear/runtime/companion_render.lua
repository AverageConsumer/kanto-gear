return function(
  HEIGHT, THEME, WIDTH, assist, battleState, box,
  button, centered, compat, currentBattleUIMode, customBattleLayout, dialogueChoice,
  displayRuntime, drawActionPrompt, drawArea, drawBattle, drawBattleLocked, drawBattleSummary,
  drawDialogueChoice, drawDim, drawFieldChoice, drawFlyPrompt, drawGuide, drawLevelUpStats,
  drawLocalMap, drawMap, drawMoveInfo, drawNaming, drawNormalParty, drawParty,
  drawPartyAction, drawPc, drawPpItemMoves, drawRadar, drawSprite, drawStepsDetail,
  drawTitle, drawTools, drawTrainer, drawUnavailableMenu, fit, header,
  hgssRuntime, mod, outline, pcSession, render, screenById,
  screenContract, screenState, session, text, textPrompt
)
  local function moveDef(id)
    return session.game and session.game.data and session.game.data.moves and session.game.data.moves[id]
  end

  displayRuntime.learningMoveInfo = function()
    local learn = displayRuntime.moveLearnScreen()
    if learn then
      local moves = learn.mon.moves or {}
      if learn.selecting and learn.index <= #moves then
        return compat.moveInfoEntry(moves[learn.index])
      end
      return compat.moveInfoEntry(learn.newMoveId)
    end

    local raw = battleState()
    local pending = raw and raw.pendingLearn
    if not pending then return nil end
    if raw.phase == "choose-forget" then
      local party = raw.battle and raw.battle.party
      local mon = party and party[pending.index]
      local moves = mon and mon.moves or {}
      return compat.moveInfoEntry(moves[raw.forgetIndex or 1])
    end
    return compat.moveInfoEntry(pending.move)
  end

  local function drawLearnMove(learn, top, choice, choiceField)
    local newDef = moveDef(learn.newMoveId) or {}
    local newName = newDef.name or learn.newMoveId or "MOVE"
    if session.battle and top and top.isTextBox and customBattleLayout() then
      drawBattleLocked("NEW MOVE")
      return
    end
    if THEME.style == "hgss" then
      local newMove = hgssRuntime.moveView(learn.newMoveId)
      if learn.selecting and top == (learn.native or learn) then
        header(THEME:translate("FORGET MOVE"), true)
        render.G.push()
        render.G.scale(1 / THEME.hgssScale, 1 / THEME.hgssScale)
        displayRuntime.MovePage.draw(THEME.hgss, displayRuntime.learningMoveModel(learn))
        render.G.pop()
        return
      end

      header(THEME:translate("NEW MOVE"))
      render.G.push()
      render.G.scale(1 / THEME.hgssScale, 1 / THEME.hgssScale)
      displayRuntime.MovePage.drawPrompt(THEME.hgss,
        displayRuntime.learningPromptModel(learn, choice, { "YES", "NO" }, nil, choiceField))
      render.G.pop()
      return
    end
    if learn.selecting and top == (learn.native or learn) then
      header(THEME:translate("FORGET MOVE"))
      text(fit(newName, 13), 5, 25, render.INK)
      text(fit(THEME:typeName(newDef.type, mod.content), 7), 95, 25, render.DARK)
      if assist("move_details") then
        displayRuntime.moveInfoBadge(139, 24, false)
      end
      for i = 1, 4 do
        local mv = learn.mon.moves[i]
        local def = mv and moveDef(mv.id) or {}
        local selected = learn.index == i
        local y = 38 + (i - 1) * 25
        button(8, y, 144, 22, "", selected)
        text(fit(def.name or (mv and mv.id) or "-", 17), 14, y + 8,
             selected and (THEME.style ~= "classic" and THEME.white or render.PAPER)
               or render.INK)
        if mv and assist("move_details") then
          displayRuntime.moveInfoBadge(139, y + 2, selected)
        end
      end
      return
    end

    header(THEME:translate("NEW MOVE"))
    drawSprite(learn.mon.species, "front", 5, 25, 42, 42,
               nil, learn.mon.source or learn.mon)
    local monDef = session.game.data.pokemon[learn.mon.species] or {}
    text(fit(learn.mon.nickname or monDef.name or learn.mon.species, 16),
         51, 27, render.DARK)
    text(fit(newName, 14), 51, 42, render.INK)
    if assist("move_details") then
      text(fit(THEME:typeName(newDef.type, mod.content), 9), 51, 56, render.DARK)
      text(THEME:format("PP %d", newDef.pp or 0), 112, 56, render.DARK)
      displayRuntime.moveInfoBadge(145, 41, false)
    end
    box("fill", 7, 75, 146, 1, render.DARK)
    if top and top.onChoose and (top.index == 1 or top.index == 2) then
      button(18, 106, 58, 27, THEME:translate("YES"), top.index == 1)
      button(84, 106, 58, 27, THEME:translate("NO"), top.index == 2)
    else
      drawDim(0.48, top and top.isTextBox and textPrompt(top))
    end
  end

  function displayRuntime.pressTouch(mode, choice, touch, owned, blocked)
    if blocked or type(touch) == "table" and touch.notice or mode == "loading"
        or (mode == "textbox" and not choice and not owned)
        or (mode == "locked" and not owned) then
      return nil
    end
    return touch
  end
  assert(displayRuntime.pressTouch("textbox", nil, true) == nil
      and displayRuntime.pressTouch("loading", nil, true) == nil
      and displayRuntime.pressTouch("textbox", {}, true) == true
      and displayRuntime.pressTouch("locked", nil, true) == nil
      and displayRuntime.pressTouch("locked", nil, true, true) == true
      and displayRuntime.pressTouch("active", nil, true) == true,
    "modal text and loading overlays capture HGSS press animation")

  function displayRuntime.drawCompanionPage()
    THEME.hgss.v4Page = (not session.fieldChoice and not session.radarOpen) and session.page or nil
    if session.fieldChoice then
      drawFieldChoice()
      return
    end
    if session.radarOpen then
      drawRadar()
    elseif THEME.style == "hgss" and (session.page == "POKEGEAR" or session.page == "POKENAV") then
      displayRuntime.drawDeviceApp()
    elseif THEME.style == "hgss" and session.page == "HOME" then
      displayRuntime.drawHome()
    elseif THEME.style == "hgss" and session.page == "STORE" then
      displayRuntime.drawStore()
    elseif THEME.style == "hgss" and session.page == "POKEDEX" then
      displayRuntime.drawPokedex()
    elseif THEME.style == "hgss" and session.page == "ACHIEVEMENTS" then
      displayRuntime.drawAchievements()
    elseif THEME.style == "hgss" and session.page == "NOTES" then
      displayRuntime.drawNotes()
    elseif THEME.style == "hgss" and session.page == "DAYCARE" then
      displayRuntime.drawDaycare()
    elseif THEME.style == "hgss" and session.page == "CALENDAR" and displayRuntime.drawCalendar then
      displayRuntime.drawCalendar()
    elseif THEME.style == "hgss" and session.page == "SHINY" then
      displayRuntime.drawShinyHunt()
    elseif THEME.style == "hgss" and session.page == "PSS" then
      displayRuntime.drawPss()
    elseif THEME.style == "hgss" and session.page == "BAG" then
      displayRuntime.drawBag()
    elseif THEME.style == "hgss" and session.page == "SETTINGS" then
      displayRuntime.drawSettings()
    elseif session.page == "MAP" then
      drawMap()
    elseif session.page == "LOCAL" then
      drawLocalMap()
    elseif session.page == "GUIDE" then
      if displayRuntime.guideDetail then
        displayRuntime.drawGuideDetail()
      else
        drawGuide()
      end
    elseif session.page == "AREA" then
      drawArea()
    elseif session.page == "TRAINER" then
      if session.trainerStepsOpen then drawStepsDetail() else drawTrainer() end
    elseif THEME.style == "hgss" and session.page == "STEPS" then
      drawStepsDetail()
    elseif session.page == "PARTY" then
      if session.partyActionSlot then drawPartyAction() else drawNormalParty() end
    else
      drawTools()
    end
  end

  displayRuntime.drawContents = function()
    displayRuntime.mapRefresh.paintedPage = nil
    displayRuntime.mapRefresh.only = false
    if session.page ~= "LOCAL" then
      displayRuntime.closeExplorerControls()
      displayRuntime.clearExplorerSnapshot()
    end
    displayRuntime.backgroundDim = 0
    displayRuntime.nativeHandoff = false
    -- True while this page holds the answers to a question (runtime/screens.lua).
    displayRuntime.answersDrawn = false
    render.G.setCanvas(session.canvas)
    render.G.origin()
    render.G.setScissor()
    render.G.setShader()
    render.G.setBlendMode("alpha")
    render.G.clear(render.PAPER[1], render.PAPER[2], render.PAPER[3], render.PAPER[4])
    render.G.setLineWidth(1)
    local ds=displayRuntime.ds
    local menu=ds and ds:fieldMenu(true)
    local levelStats,levelGain
    if menu and ds.four then
      local window=ds:fieldLevelWindow(menu)
      if window then levelStats,levelGain=ds:levelResult(window) end
    end
    if ds and (ds.four or ds.generation==5) then
      ds.titleModel=ds.four and ds:titleChoices(menu) or nil
      ds.promptModel=ds:fieldPrompt(menu)
      ds.listModel=ds.four and THEME.style=="hgss" and ds:fieldList(menu,THEME.hgss) or nil
      local model=ds.titleModel or ds.promptModel or ds.listModel
      if model and model.stats then
        levelStats,levelGain=model.stats,model.gain
        model=nil
      end
      if model then
        displayRuntime.answersDrawn = #model.entries > 1
        render.G.push()
        if THEME.style=="hgss" then
          render.G.scale(session.canvas:getWidth()/240,session.canvas:getHeight()/216)
          THEME.hgss.v4Page=nil
          THEME.hgss:setTouch(nil,nil,false)
          THEME.hgss:v4Backdrop(1)
          THEME.hgss:headerBar(THEME:translate(model.header or model.mode and #model.entries==1 and "CONTINUE" or "CHOOSE"))
          local focus=THEME.hgss.nativeFocus
          THEME.hgss.nativeFocus=true
          THEME.hgss:choiceScreen(model)
          THEME.hgss.nativeFocus=focus
        else
          header(THEME:translate("CHOOSE"))
          for _,entry in ipairs(model.entries) do
            button(entry.x*WIDTH/240,entry.y*HEIGHT/216,entry.w*WIDTH/240,entry.h*HEIGHT/216,
              entry.label,entry.selected,true)
          end
        end
        render.G.pop()
        render.G.setCanvas()
        return
      end
    end
    if menu then displayRuntime.nativeHandoff=true end
    if menu and not levelStats then
      local game=ds.game
      displayRuntime.answersDrawn=ds.four and (menu==game.prompt or menu==game.list or menu==game.choice
        or menu==game.battle and menu.menu=="options") or false
      local ride=ds:transportRoute(menu)
      local destination=ds:blackoutDestination(menu)
      local slab=ds:inscription(menu)
      local entry=ds:dexRegistration(menu)
      if ds.generation==5 and menu==ds.game.fishing then
        local bite=menu.bite~=nil
        local message=ds.game.mode=="dialogue"
        if THEME.style=="hgss" then
          render.G.push()
          render.G.scale(session.canvas:getWidth()/240,session.canvas:getHeight()/216)
          THEME.hgss:fishingPrompt(bite,message)
          render.G.pop()
        else
          header(THEME:translate("FISH"))
          centered(bite and "!" or "...",54,render.INK)
          button(4,82,152,34,THEME:translate((message or bite) and "TAP ANYWHERE / A" or "WAIT"),bite,true)
        end
      elseif (ride or destination or slab or entry) and THEME.style=="hgss" then
        render.G.push()
        render.G.scale(session.canvas:getWidth()/240,session.canvas:getHeight()/216)
        if entry then THEME.hgss:dexRegistration(entry,render.G)
        elseif slab then THEME.hgss:inscription(slab)
        elseif destination then THEME.hgss:blackout(destination)
        else THEME.hgss:transportJourney(ride,render.G) end
        render.G.pop()
      elseif entry then
        header(THEME:translate("POKEDEX"))
        local w,h=entry.picture:getDimensions()
        local scale=math.min(64/w,64/h)
        render.G.setColor(1,1,1,1)
        render.G.draw(entry.picture,(WIDTH-w*scale)/2,56-h*scale/2,0,scale,scale)
        centered(fit(entry.label,18),92,render.INK)
        button(28,114,104,22,THEME:translate("CONTINUE"),false,entry.enabled)
      elseif ride then
        centered(fit(ride.from,16),42,render.INK)
        centered(ride.ship or ride.stage.." / 3",64,render.DARK)
        centered(fit(ride.to,16),86,render.INK)
      else
        ds:drawFieldMenu(render.G,session.canvas:getWidth(),session.canvas:getHeight())
        if ds.four and ds:albumBack(menu) then
          local label=THEME:translate("BACK")
          if THEME.style=="hgss" then
            render.G.push()
            render.G.scale(session.canvas:getWidth()/240,session.canvas:getHeight()/216)
            THEME.hgss:button(42,198,156,18,label)
            render.G.pop()
          else
            button(42*WIDTH/240,198*HEIGHT/216,156*WIDTH/240,18*HEIGHT/216,label,false,true)
          end
        end
      end
      render.G.setCanvas()
      return
    end
    local highResolution = THEME.style == "hgss"
    if highResolution then
      render.G.push(); render.G.scale(THEME.hgssScale, THEME.hgssScale)
    end
    local mode, top, fade = screenState()
    local ds = displayRuntime.ds
    local pickerFocus = ds and ds.splitAvailable and ds.panel ~= nil
    THEME.nativeFocus = not session.battle or customBattleLayout() or pickerFocus == true
    local summary = displayRuntime.summaryContext(compat.isScreen(top, "summary") and top or nil)
    local hgssSummary = THEME.style == "hgss" and summary
      and compat.summary.supports(summary, session.game)
    local learnScreen = screenById("MoveLearnMenu")
      or screenById("Gen2MoveDeleter")
    local learn = displayRuntime.moveLearnScreen()
    local fieldParty, fieldPartyData, fieldPartyTitle =
      displayRuntime.fieldBagParty()
    local fieldPp = displayRuntime.fieldPpMoveScreen()
    local pcKind, pcRoot = pcSession()
    local choice, labels, choiceField = dialogueChoice()
    local startMenu = displayRuntime.startMenu()
    local namingKeys = screenContract(top, "naming")
    local naming = namingKeys and top or nil
    local unsupportedSpecial = (learnScreen and not learn and not fieldPp)
      or (compat.isScreen(top, "naming") and not naming)
    levelStats = levelStats or compat.levelUpMon(top)
      or displayRuntime.levelUp:fieldMon(top)
    if session.battle and displayRuntime.ds and displayRuntime.ds.four then
      levelStats,levelGain=displayRuntime.ds:levelResult()
    end
    local pressTouch
    if THEME.style == "hgss" then
      THEME.hgss.nativeFocus = session.battle ~= nil
        and (customBattleLayout() or pickerFocus or ds and ds.four and ds.splitAvailable)
        and not session.battle.nativeUnsupported
      local owned = learn or naming or levelStats or session.battle or fieldPp
        or fieldParty or hgssSummary or pcKind or startMenu
      local battlePanel = screenContract(top, "party") or compat.battleBagMenu(top)
        or screenContract(top, "pp") or hgssSummary
      local battleLocked = session.battle and not startMenu and not session.moveInfo and not learn
        and not choice and not battlePanel
        and session.battle.prompt ~= "menu" and session.battle.prompt ~= "moves"
        and session.battle.prompt ~= "safari" and session.battle.prompt ~= "mimic"
        and session.battle.prompt ~= "forget" and session.battle.prompt ~= "target"
      local blocked = displayRuntime.noticeShadeActive() or unsupportedSpecial or battleLocked or session.battle and (session.battle.nativeUnsupported or session.battle.nativeInputLocked)
        or session.battle and top and top.isTextBox and not choice
        or session.battle and top and top ~= battleState() and not top.isTextBox
          and not startMenu and not battlePanel and not learn and not choice and not levelStats
        or startMenu and (startMenu.notice or not displayRuntime.StartMenu.cursor(startMenu))
        or learn and top and top.isTextBox and not choice
        or session.partyActionSlot and THEME.hgss.partyActionClosing
        or session.touchDown and not displayRuntime.touchGuard:allow(love.timer.getTime(), session.touchDown.epoch)
      if session.battle and currentBattleUIMode() == "info" then
        blocked = session.touchDown and not displayRuntime.touchGuard:allow(love.timer.getTime(), session.touchDown.epoch)
      end
      if session.battle and session.battle.inputHold and session.battle.prompt == "moves"
          and not session.moveInfo then blocked = true end
      pressTouch = displayRuntime.pressTouch(mode, choice, session.touchDown, owned, blocked)
      local drag = pressTouch and pressTouch.homeHeld and pressTouch
      THEME.hgss:setTouch(drag and drag.currentX or pressTouch and pressTouch.x,
        drag and drag.currentY or pressTouch and pressTouch.y, not session.pendingFly and not session.pendingAction)
      THEME.hgss.v4Page = nil
      THEME.hgss:backdrop()
    end
    if session.battle and currentBattleUIMode() == "info" then
      drawBattle()
    elseif session.moveInfo then
      drawMoveInfo(session.moveInfo)
    elseif startMenu then
      displayRuntime.answersDrawn = (startMenu.choiceState or startMenu.learningPrompt) ~= nil
      displayRuntime.drawStartMenu(startMenu)
    elseif learn and (not choice or learn.field) then
      displayRuntime.answersDrawn = choice ~= nil
      drawLearnMove(learn, top, choice, choiceField)
    elseif naming then
      drawNaming(naming, namingKeys)
    elseif unsupportedSpecial then
      drawUnavailableMenu()
    elseif levelStats then
      drawLevelUpStats(levelStats,levelGain)
    elseif fieldPp then
      drawPpItemMoves(fieldPp)
    elseif choice then
      displayRuntime.answersDrawn = true
      drawDialogueChoice(choice, labels, session.battle and session.battle.message, choiceField)
    elseif session.battle then
      -- An offered switch is answered in the party picker.
      displayRuntime.answersDrawn = ds and ds.panel and ds.panel.keepLabel ~= nil or false
      drawBattle()
    elseif hgssSummary then
      drawBattleSummary(summary)
    elseif fieldParty then
      drawParty(fieldPartyData, fieldPartyTitle, true, nil,
        (THEME.style ~= "hgss" or THEME.hgss.nativeFocus) and fieldParty.index or nil, false)
    -- Game path [Gen 3]: unknown native modal layers keep the companion visible but inactive so their controls remain native.
    elseif displayRuntime.gen3 and mode == "locked"
        and top and top.nativeModal then
      -- Unknown native menus leave the companion visible but inactive.
      drawUnavailableMenu()
    elseif pcKind then
      drawPc(pcKind, pcRoot, top)
    elseif mode == "title" or (displayRuntime.displaySetupModal and displayRuntime.ds
        and displayRuntime.ds.four and displayRuntime.sourceGame.title) then
      -- The setup modal pauses the title before any save has been chosen.
      drawTitle()
    else
      displayRuntime.drawCompanionPage()
    end
    if not displayRuntime.nativeHandoff and not startMenu and not learn and not naming and not session.battle and not choice and not levelStats
        and not fieldPp and not fieldParty and not hgssSummary
        and not (pcKind and mode == "locked")
        and mode ~= "title" and mode ~= "active" then
      if THEME.style == "hgss" and mode == "loading" then
        render.G.push()
        render.G.scale(1 / THEME.hgssScale, 1 / THEME.hgssScale)
        THEME.hgss:loadingOverlay("LOADING AREA", love.timer.getTime())
        render.G.pop()
      else
        local travel=displayRuntime.journeyDialogue(mode,top)
        drawDim(fade, not travel and mode == "textbox" and textPrompt(top))
        if travel then
          local t,h=displayRuntime.walk.trip or displayRuntime.walk.options,THEME.hgss
          local touch=session.touchDown
          local pressed=touch and touch.journey==t and not displayRuntime.noticeShadeActive()
            and displayRuntime.touchGuard:allow(love.timer.getTime(),touch.epoch)
          render.G.push()
          render.G.scale(1/THEME.hgssScale,1/THEME.hgssScale)
          h:setTouch(pressed and touch.x,pressed and touch.y,pressed)
          h:journeyTray(t)
          h:setTouch(nil,nil,false)
          if textPrompt(top) and not t.menu then h:v4AdvanceArrow(116,153) end
          render.G.pop()
        end
        if mode == "loading" then
          box("fill", 27, 57, 106, 30, render.DARK)
          outline(27, 57, 106, 30, render.PAPER)
          centered(fit(THEME:translate("LOADING AREA"), 16), 69, render.PAPER)
        end
      end
    end
    if not learn and not session.battle and mode == "active" then
      if THEME.style == "hgss" then
        THEME.hgss:setTouch(pressTouch and pressTouch.x, pressTouch and pressTouch.y)
      end
      if session.pendingFly then drawFlyPrompt()
      elseif session.pendingAction then drawActionPrompt() end
    end
    if THEME.style ~= "hgss" and THEME.style ~= "classic" then
      outline(1, 1, WIDTH - 2, HEIGHT - 2, THEME.blue)
      box("fill", 3, 1, 16, 1, THEME.red)
      box("fill", WIDTH - 19, HEIGHT - 2, 16, 1, THEME.red)
    elseif THEME.style == "classic" then
      outline(1, 1, WIDTH - 2, HEIGHT - 2, render.INK)
    end
    if THEME.style == "hgss" then THEME.hgss.nativeFocus = false end
    THEME.nativeFocus = nil
    -- Gear notices sit above every page, below nothing.
    if highResolution and displayRuntime.drawNoticeLayer then
      render.G.push(); render.G.scale(1 / THEME.hgssScale, 1 / THEME.hgssScale)
      displayRuntime.drawNoticeLayer()
      displayRuntime.drawNoticeShade()
      render.G.pop()
    end
    if highResolution then render.G.pop() end
    render.G.setCanvas()
  end

end
