return function(
  HEADER, THEME, displayRuntime, hgssRuntime, mod, refreshBattle,
  refreshTools, session
)
  local function submit(kind, fields)
    if not (session.battle and mod.battle) then return end
    if displayRuntime.touchDispatch then displayRuntime.touchGuard.pending = true end
    session.intentId = session.intentId + 1
    fields = fields or {}
    -- Game path [Gen 3]: Safari actions use the native command menu intent/order instead of the legacy safari submission kind.
    if displayRuntime.gen3 and kind == "safari" then
      local actions = displayRuntime.SafariPage.model(session.battle)
      for index = 1, #actions.actions do
        if displayRuntime.SafariPage.action(actions, index) == fields.action then
          fields.choice = ({ "fight", "item", "party", "run" })[index]
          break
        end
      end
      if not fields.choice then return end
      kind = "menu"
      fields.action = nil
    end
    fields.id, fields.revision, fields.kind = session.intentId, session.battle.revision, kind
    local ok, err
    if displayRuntime.ds then ok, err = displayRuntime.ds:submitBattle(fields)
    else ok, err = mod.battle:submit(fields) end
    if not ok then mod.log:warn("battle intent %s rejected: %s", kind, err) end
    if ok and kind ~= "back" then displayRuntime.haptic("confirm") end
    displayRuntime.perf:call("battle_snapshot", refreshBattle)
    return ok == true, err
  end

  local function back()
    if displayRuntime.guideDetail then
      displayRuntime.guideDetail = nil
    elseif session.battleInfoDetail then
      session.battleInfoDetail = nil
    elseif displayRuntime.enemyInfoSelection ~= nil then
      displayRuntime.enemyInfoSelection = nil
    elseif session.moveInfo then
      if session.battle and session.battle.prompt == "moves" then
        hgssRuntime.beginAnimation("battle_move_info_close")
      end
      session.moveInfo = nil
    elseif session.battle and session.battle.prompt == "moves" then
      submit("back")
    end
    session.dirty = true
  end

  local function press(key)
    if displayRuntime.touchDispatch then displayRuntime.touchGuard.pending = true end
    if displayRuntime.ds then
      local kind, fields = displayRuntime.ds:press(key)
      if type(kind) == "string" then
        local ok, reason = submit(kind, fields)
        if not ok then displayRuntime.ds:refusePanel(reason) end
      end
      session.dirty = true
      return
    end
    mod.input:tap(displayRuntime.sourceGame or session.game, key)
  end

  function displayRuntime.dsPanelKey(key)
    local ds = displayRuntime.ds
    if not session.active or not session.displayReady or not session.battle
        or session.game.stack:top() ~= ds.panel or displayRuntime.noticeShadeActive()
        or displayRuntime.gearModules.anyShown() then return false end
    local panel = ds.panel
    if key == "z" and panel.kind == "bag" then
      local row = panel.items[panel.index]
      if row and row.value then displayRuntime.recentItem:watch(session.game.save, row.value) end
    end
    if key == "z" or key == "x" then
      press(key == "z" and "a" or "b")
    elseif not ds:movePanelCursor(key, displayRuntime.PartyPage.direction) then
      return false
    end
    session.dirty = true
    return true
  end

  function displayRuntime.ppItemAt(menu, x, y)
    local action
    if THEME.style == "hgss" then
      action = displayRuntime.MovePage.hit(displayRuntime.moveSelectionModel(menu), x * THEME.hgssScale, y * THEME.hgssScale)
    elseif y < HEADER and x < 24 then action = "back"
    else
      local row = math.floor((y - 25) / 28) + 1
      if x >= 8 and x < 152 and row >= 1 and row <= #menu.items then action = row end
    end
    return action
  end

  function displayRuntime.tapPpItemMoves(menu, x, y)
    if menu.enabled == false or menu.valid and not menu.valid() then return end
    local action = displayRuntime.ppItemAt(menu, x, y)
    if action == "back" then press("b")
    elseif type(action) == "number" then
      (menu.native or menu)[menu.cursor or "index"] = action
      press("a")
    end
    if action then session.dirty = true end
  end


  function displayRuntime.summaryInput(summary, key)
    if THEME.style == "hgss" then
      local state = displayRuntime.summaryContext(summary)
      if not state then return end
      if key == "left" or key == "right" then
        displayRuntime.SummaryPage.turn(state, key == "left" and -1 or 1)
        session.moveInfo, hgssRuntime.animation, session.dirty = nil, nil, true
        return
      elseif key == "b" and state == displayRuntime.localSummary then
        displayRuntime.localSummary, session.moveInfo, session.dirty = nil, nil, true
        return
      end
    end
    -- Gen 1's original Back advances first; explicitly closing its native menu
    -- uses the existing second-page close path.
    local native = summary.owner or summary
    if native.screenId == "SummaryMenu" and key == "b" then native.page = 2 end
    press(key)
  end

  local function holdTextSpeed(held)
    if held == (session.textSpeedToken ~= nil) then return end
    if held then session.textSpeedToken = mod.input:press(displayRuntime.sourceGame or session.game, "a")
    else mod.input:release(session.textSpeedToken); session.textSpeedToken = nil end
  end

  local function useTool(action, opts)
    -- A release can arrive between two Field Kit polls.
    if displayRuntime.toolTargetChanged(action) then session.dirty = true return end
    local world = displayRuntime.gen3Field or mod.world
    local ok, err
    if action.partyMove then
      ok, err = displayRuntime.ds:useUnovaFieldMove(action.id)
    else
      ok, err = world:useFieldAction(action.id, opts)
    end
    -- DS Field Kit actions bypass the native item.use hook. Record only
    -- deliberate tool use here, leaving automatic journey changes alone.
    if ok and displayRuntime.ds then
      local item=action.id=="bicycle" and "BICYCLE" or action.id=="fish" and opts and opts.rod
      if item then displayRuntime.recentItem:remember(session.game.save,item) end
    end
    if not ok then mod.log:warn("field action %s rejected: %s",
      tostring(action.id), tostring(err)) end
    displayRuntime.perf:call("tools", refreshTools)
    session.dirty = true
  end

  -- `confirmed` skips the Dig/Teleport prompt once the Field Kit card has
  -- already taken its second tap.
  function displayRuntime.activateTool(action, rodId, confirmed)
    if not action then return false end
    if rodId then
      useTool(action, { rod = rodId })
    elseif action.id == "fly" and THEME.style == "hgss" then
      session.page, displayRuntime.regionCursor.fly, displayRuntime.regionCursor.selected = "MAP", true, false
    elseif (action.id == "dig" or action.id == "teleport") and not confirmed then
      session.pendingAction = displayRuntime.toolConfirmation(action)
    elseif action.id == "fish" and #(action.rods or {}) > 1 then
      session.fieldChoice = { kind = "fish", action = action }
    elseif action.id == "fish" then
      useTool(action, { rod = action.rods[1].id })
    elseif action.id == "softboiled" or action.id == "milk_drink" then
      if displayRuntime.ds and displayRuntime.ds.healingAction then
        action = displayRuntime.ds:healingAction(action.id)
        if not action then return false end
      end
      if #(action.sources or {}) == 1 then
        session.fieldChoice = { kind = "soft_target", action = action,
          source = action.sources[1] }
      else
        session.fieldChoice = { kind = "soft_source", action = action }
      end
    else
      useTool(action)
    end
    session.dirty = true
    return true
  end

  return back, holdTextSpeed, press, submit, useTool
end
