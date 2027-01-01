return function(
  THEME, assist, battleState, bottomBattleHud, box, button,
  companionMoveGrid, customBattleLayout, displayRuntime, fit, header, hgssRuntime,
  mod, outline, render, session, text
)
  local function chanceLabel(chance)
    if chance == nil then return "--" end
    if chance == math.floor(chance) then return ("%d%%"):format(chance) end
    return ("%.1f%%"):format(chance)
  end

  function displayRuntime.ballChanceLabel()
    local chance = session.battle.ballChance
    return chance and assist("catch_odds") and chanceLabel(chance) or nil
  end

  local function drawBattleRoot()
    if THEME.style == "hgss" then
      local mon = hgssRuntime.battleMon()
      local playerTeam, enemyTeam = hgssRuntime.battleTeams()
      render.G.push()
      render.G.scale(1 / THEME.hgssScale, 1 / THEME.hgssScale)
      local selected = (customBattleLayout() or displayRuntime.ds and displayRuntime.ds.four) and session.battle.menuIndex or nil
      if bottomBattleHud() then
        THEME.hgss:battleFullRoot(mon, hgssRuntime.battleStatus("player"),
          hgssRuntime.battleStatus("enemy"), hgssRuntime.battlePortrait,
          playerTeam, enemyTeam, selected, hgssRuntime.battleStatuses())
      else
        THEME.hgss:battleRoot(mon, hgssRuntime.battlePortrait, playerTeam, enemyTeam, selected,
          session.battle.prompt == "menu" and not session.battle.nativeInputLocked)
      end
      render.G.pop()
      return
    end
    header(THEME:translate(session.battle.kind == "wild" and "Wild battle"
      or session.battle.kind == "trainer" and "Trainer battle" or "BATTLE"))
    button(3, 24, 76, 54, THEME:translate("FIGHT"), session.battle.menuIndex == 1)
    button(81, 24, 76, 54, THEME:translate(displayRuntime.gen3 and "ITEM" or "PKMN"),
      session.battle.menuIndex == (displayRuntime.gen3 and 3 or 2))
    button(3, 81, 76, 56, session.battle.sportBalls and THEME:format("BALL x%d", session.battle.sportBalls) or THEME:translate(displayRuntime.gen3 and "PKMN" or "ITEM"),
      session.battle.menuIndex == (displayRuntime.gen3 and 2 or 3), displayRuntime.ballChanceLabel())
    button(81, 81, 76, 56, THEME:translate(session.battle.itemUsed and "ITEM USED" or session.battle.backToFirst and "BACK" or "RUN"), session.battle.menuIndex == 4)
  end

  local function drawSafari()
    if THEME.style == "hgss" then
      local playerTeam, enemyTeam = hgssRuntime.battleTeams()
      render.G.push()
      render.G.scale(1 / THEME.hgssScale, 1 / THEME.hgssScale)
      local model = displayRuntime.SafariPage.model(session.battle)
      if session.battle.ballChance and assist("catch_odds") then
        local ball = model.actions[1]
        ball.chance = THEME.hgss:battleCatchLabel(session.battle.ballChance)
        if not bottomBattleHud() then ball.detail = ball.detail .. "  " .. ball.chance end
      end
      model.index = customBattleLayout() and session.battle.menuIndex or nil
      if bottomBattleHud() then
        THEME.hgss:battleTeamStrip(playerTeam, enemyTeam)
        THEME.hgss:battleStatusCard(hgssRuntime.battleStatus("enemy"),
          6, 33, 228, false, hgssRuntime.battlePortrait)
        THEME.hgss:battleFullSafari(model)
      else
        THEME.hgss:battleSafari(model, playerTeam, enemyTeam)
      end
      render.G.pop()
      return
    end
    header(THEME:translate("SAFARI"))
    button(3, 24, 76, 54,
           THEME:format("BALL x%d", session.battle.safariBalls or 0),
           session.battle.menuIndex == 1, displayRuntime.ballChanceLabel())
    local actions = displayRuntime.SafariPage.model(session.battle).actions
    button(81, 24, 76, 54, THEME:translate(actions[2].label), session.battle.menuIndex == 2)
    button(3, 81, 76, 56, THEME:translate(actions[3].label),
      session.battle.menuIndex == 3)
    button(81, 81, 76, 56, THEME:translate("RUN"), session.battle.menuIndex == 4)
  end

  local function drawMimic()
    if THEME.style == "hgss" then
      local moves = {}
      for slot, move in ipairs(session.battle.mimicMoves or {}) do
        moves[slot] = hgssRuntime.moveView(move)
      end
      local playerTeam, enemyTeam = hgssRuntime.battleTeams()
      render.G.push()
      render.G.scale(1 / THEME.hgssScale, 1 / THEME.hgssScale)
      THEME.hgss:battleMimic({ moves = moves,
        title = THEME:moveName({ id = "MIMIC" }, session.game and session.game.data),
        index = session.battle.mimicIndex or 1 }, playerTeam, enemyTeam)
      render.G.pop()
      return
    end
    header(THEME:moveName({ id = "MIMIC" }, session.game and session.game.data))
    for i, move in ipairs(session.battle.mimicMoves or {}) do
      button(8, 25 + (i - 1) * 28, 144, 25,
             THEME:moveName(move, session.game and session.game.data), session.battle.mimicIndex == i,
             true)
    end
  end

  local function effectLabel(mult)
    if mult == nil then return "--" end
    if mult == 0 then return "0X" end
    if mult > 10 then return mult >= 40 and "4X" or "2X" end
    if mult < 10 then return mult <= 2 and "1/4" or "1/2" end
    return "1X"
  end


  displayRuntime.moveInfoBadge = function(x, y, dark)
    outline(x, y, 11, 11, dark and render.PAPER or render.INK)
    text("X", x + 3, y + 2, dark and render.PAPER or render.INK)
  end

  local function moveCard(move, x, y, selected)
    selected = selected and customBattleLayout()
    local unavailable = THEME:moveUnavailableReason(move)
    local disabled = unavailable ~= nil
    local dark = selected and not disabled
    box("fill", x, y, 76, 53, disabled and render.PAPER or dark and render.DARK or render.MID)
    outline(x, y, 76, 53, disabled and render.DARK or render.INK)
    text(fit(move.extCard and move.extCard.name or THEME:moveName(move, session.game and session.game.data), 10),
         x + 4, y + 4, dark and render.PAPER or render.INK)
    text(unavailable and fit(THEME:translate(unavailable), 10, false)
         or THEME:format("PP %d/%d", move.pp or 0, move.maxPp or 0),
         x + 4, y + 19, dark and render.PAPER or render.DARK)
    text(fit(THEME:typeName(move.extCard and move.extCard.type or move.type, mod.content), 7), x + 4, y + 34,
         dark and render.PAPER or render.DARK)
    if assist("type_hints") then
      text(effectLabel(move.effectiveness), x + 56, y + 34,
           dark and render.PAPER or render.INK)
    end
    if assist("move_details") then
      displayRuntime.moveInfoBadge(x + 63, y + 2, dark)
    end
  end

  local function moveRow(move, y, selected)
    selected = selected and customBattleLayout()
    local unavailable = THEME:moveUnavailableReason(move)
    local disabled = unavailable ~= nil
    local dark = selected and not disabled
    box("fill", 8, y, 144, 27, disabled and render.PAPER or dark and render.DARK or render.MID)
    outline(8, y, 144, 27, disabled and render.DARK or render.INK)
    text(fit(move.extCard and move.extCard.name or THEME:moveName(move, session.game and session.game.data), 11),
         12, y + 3, dark and render.PAPER or render.INK)
    text(unavailable and fit(THEME:translate(unavailable), 8, false)
         or THEME:format("PP %d/%d", move.pp or 0, move.maxPp or 0),
         88, y + 3, dark and render.PAPER or render.DARK)
    text(fit(THEME:typeName(move.extCard and move.extCard.type or move.type, mod.content), 7), 12, y + 15,
         dark and render.PAPER or render.DARK)
    if assist("type_hints") then
      text(effectLabel(move.effectiveness), 110, y + 15,
           dark and render.PAPER or render.INK)
    end
    if assist("move_details") then
      displayRuntime.moveInfoBadge(139, y + 14, dark)
    end
  end

  -- Mod path [Gen 3]: what a battle extension's move screen is handed
  -- (runtime/battle_extensions.lua registerMoveScreen; one table, refilled per draw):
  --   key        what its active(ctx) answered
  --   H          the skin (THEME.hgss): its colours, fonts, buttons, clock, wantAmbient
  --   full       FULL GEAR (status cards over four keys) or GEAR (team strip over four cards)
  --   mon        the move view (mon.moves[slot], mon.actionButton, mon.moveIndex, mon.types)
  --   playerTeam, enemyTeam  the team strip's balls
  --   cards      the four card rects in the canvas's 240 x 216, where taps land
  --   actionRect the action button's rect (over the strip's VS)
  --   focus      the slot the game's cursor is on, or nil
  --   width, height  the canvas
  -- and the Gear's own pieces: screen:drawStatus() (the strip, and in FULL GEAR the status
  -- cards), screen:drawCard(slot), screen:drawActionButton(), screen:stab(move).
  local moveScreen = { width = 240, height = 216 }
  function moveScreen:drawStatus()
    local H = self.H
    if self.full then
      H:battleFullStatuses(hgssRuntime.battleStatus("player"), hgssRuntime.battleStatus("enemy"),
        hgssRuntime.battlePortrait, self.playerTeam, self.enemyTeam, nil, hgssRuntime.battleStatuses())
    else
      H:battleTeamStrip(self.playerTeam, self.enemyTeam, true)
    end
  end
  function moveScreen:drawCard(slot)
    if self.full then self.H:battleFullMoveCard(self.mon, slot) else self.H:battleMoveSlot(self.mon, slot) end
  end
  function moveScreen:drawActionButton() self.H:battleActionButton(self.mon.actionButton) end
  function moveScreen:stab(move) return self.H:moveHasStab(self.mon, move) end

  local function extensionMoves(mon, playerTeam, enemyTeam)
    local current = session.battle.moveScreen
    local ext = displayRuntime.battleExtensions
    if not (current and ext and ext.drawMoveScreen) then return false end
    local H, full = THEME.hgss, bottomBattleHud()
    local screen = moveScreen
    screen.H, screen.full, screen.mon = H, full, mon
    screen.playerTeam, screen.enemyTeam = playerTeam, enemyTeam
    screen.cards = full and H.fullBattleActions or H.battleMoveRects
    screen.actionRect = enemyTeam.wild and H.battleWildActionRect or H.battleActionRect
    screen.focus = (not full or H.nativeFocus) and mon.moveIndex or nil
    local drawn = ext.drawMoveScreen(current, screen, render.G, H)
    if drawn then return true end
    -- (a screen that failed part-way: the page under the Gear's own again)
    if drawn == false then H:battleBackdrop() end
    return false
  end

  local function drawMoves()
    if THEME.style == "hgss" then
      local mon = hgssRuntime.battleMon()
      local playerTeam, enemyTeam = hgssRuntime.battleTeams()
      render.G.push()
      render.G.scale(1 / THEME.hgssScale, 1 / THEME.hgssScale)
      if not extensionMoves(mon, playerTeam, enemyTeam) then
        if bottomBattleHud() then
          THEME.hgss:battleFullStatuses(hgssRuntime.battleStatus("player"),
            hgssRuntime.battleStatus("enemy"), hgssRuntime.battlePortrait,
            playerTeam, enemyTeam, nil, hgssRuntime.battleStatuses())
          THEME.hgss:battleFullMoves(mon)
        else
          THEME.hgss:battleMoves(mon, playerTeam, enemyTeam)
        end
        if session.battle.formation then THEME.hgss:formationBar(session.battle.formation,mon.name) end
      end
      render.G.pop()
      return
    end
    local form=session.battle.formation
    header(form and "" or THEME:translate("MOVES"), true)
    if form then
      if form.shift then button(92,1,64,17,THEME:translate("SHIFT"))
      else
        if form[2] then button(25,1,44,17,fit("<"..form[2].label,7)) end
        if form[3] then button(112,1,44,17,fit(form[3].label,6)..">") end
      end
    end
    local action = session.battle.actionButtons and session.battle.actionButtons[1]
    if action then button(104, 1, 54, 17, action.label, action.armed) end
    local grid = companionMoveGrid(battleState())
    for i = 1, 4 do
      local move = session.battle.moves[i]
      if move then
        if grid then
          local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
          moveCard(move, 3 + col * 78, 24 + row * 56,
                   session.battle.moveIndex == i)
        else
          moveRow(move, 24 + (i - 1) * 28, session.battle.moveIndex == i)
        end
      end
    end
  end

  return chanceLabel, drawBattleRoot, drawMimic, drawMoves, drawSafari, effectLabel
end
