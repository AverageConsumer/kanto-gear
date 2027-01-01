return function(
  THEME, assist, battleState, categorizedBag, caughtWild, clockText,
  compat, customBattleLayout, displayRuntime, drawSprite, hgssRuntime, mod,
  progressRatio, session
)
  function hgssRuntime.numberLabel(value)
    value = tonumber(value)
    if not value then return "--" end
    if value == math.floor(value) then return tostring(value) end
    return ("%.1f"):format(value)
  end

  function hgssRuntime.moveView(move, enemyTypes, skipDescription)
    local source = compat.moveInfoEntry(move)
      or type(move) == "table" and move or {}
    local def = session.game.data.moves[source.id] or {}
    local moveType = source.type or def.type
    local details = assist("move_details")
    local power = details and source.displayPower or nil
    if power == nil then power = source.power or def.power end
    if power == 0 then power = nil end
    local accuracy = details and source.hitChance or nil
    if accuracy == nil then accuracy = source.accuracy or def.accuracy end
    local maxPp = source.maxPp or def.pp or source.pp or 0
    local unavailable = THEME:moveUnavailableReason(source)
    -- Mod path [Gen 3]: a battle extension's card (a Z-Move, a Max Move...)
    -- stands in for the move it is chosen through; PP stay the move's own.
    local card = source.extCard
    local name = card and card.name or THEME:moveName(source, session.game.data)
    if card then
      moveType = card.type or moveType
      if card.power ~= nil then power = card.power > 0 and card.power or nil end
      if card.accuracy ~= nil then accuracy = card.accuracy > 0 and card.accuracy or nil end
    end
    local descriptionLines = {}
    if details and card and card.description then
      descriptionLines = THEME:descriptionLines(card.description, 21, 2, 196)
    elseif details and not skipDescription then
      descriptionLines = compat.moveInfoLines(source, def,
        battleState() and battleState().ruleset)
    end
    if session.battle and session.battle.splitMatchups then enemyTypes=nil end
    local nativeClass = displayRuntime.ds and source.category
    return {
      id = source.id,
      details = details,
      available = source.id ~= nil,
      name = name,
      type = moveType,
      typeLabel = THEME:typeName(moveType, mod.content),
      category = details and (card and card.category or source.extCategory
        or nativeClass and string.upper(nativeClass)) or nil,
      ppLabel = THEME:translate("PP"),
      ppText = THEME:format("%d/%d", source.pp or maxPp, maxPp),
      -- (the card's low-PP tint reads these)
      pp = source.pp or maxPp, maxPp = maxPp,
      powerLabel = THEME:translate("PWR"),
      power = power or 0,
      variablePower = source.variablePower,
      powerText = (details or compat.isGen2() or displayRuntime.gen3 or displayRuntime.ds) and hgssRuntime.numberLabel(power) or "--",
      accuracyLabel = THEME:translate("ACC"),
      accuracyText = (details or compat.isGen2() or displayRuntime.gen3 or displayRuntime.ds) and hgssRuntime.numberLabel(accuracy) or "--",
      stabLabel = "STAB",
      matchupLabel = THEME:translate("MATCHUP"),
      effectiveness = assist("type_hints") and (source.effectiveness or enemyTypes
        and compat.typeEffectiveness(moveType, enemyTypes, session.game.data.type_chart)) or nil,
      disabled = unavailable ~= nil,
      disabledLabel = unavailable and THEME:translate(source.extCard and source.extCard.disabledLabel or unavailable),
      disabledLines = unavailable and THEME:descriptionLines(
        source.disabledReason or THEME:translate(unavailable), 34, 3, 196),
      descriptionLines = descriptionLines or {},
    }
  end

  -- A battle extension may override the live Gen 3 types.
  local function shownTypes(source)
    local types = source and (source.extTypes or source.battleTypes)
    if not types then return nil end
    local labels = {}
    for index, id in ipairs(types) do labels[index] = THEME:typeName(id, mod.content) end
    return types, labels
  end

  function hgssRuntime.battleMon(detailMove)
    local player = session.battle and session.battle.player or {}
    local def = session.game.data.pokemon[player.species] or {}
    local buttons = session.battle and session.battle.actionButtons
    local button = buttons and buttons[1]
    local view = {
      species = player.species, source = player,
      name = player.name or def.name or player.species or "POKEMON",
      types = player.extTypes or player.battleTypes or def.types or {},
      actionButton = button and { id = button.id, label = button.label, type = button.type,
        armed = button.armed, wild = session.battle.kind == "wild" or session.battle.wild } or nil,
      fightLabel = THEME:translate("FIGHT"),
      sportBalls = session.battle.sportBalls,
      ballChance = session.battle.sportBalls and assist("catch_odds") and session.battle.ballChance or nil,
      bagLabel = session.battle.sportBalls and THEME:format("BALL x%d", session.battle.sportBalls) or THEME:translate("BAG"),
      partyLabel = THEME:translate("POKEMON"),
      itemUsed = session.battle.itemUsed,
      backToFirst = session.battle.backToFirst,
      runLabel = THEME:translate(session.battle.itemUsed and "ITEM USED" or session.battle.backToFirst and "BACK" or "RUN"),
      moveIndex = (customBattleLayout() or displayRuntime.ds and displayRuntime.ds.four) and session.battle.moveIndex or nil,
      details = assist("move_details"), typeHints = assist("type_hints"),
      moves = {},
    }
    for slot = 1, 4 do
      local move = (session.battle.moves or {})[slot] or {}
      local selected = detailMove == move or detailMove and detailMove.battleSlot == slot
      local ds = displayRuntime.ds
      view.moves[slot] = hgssRuntime.moveView(move, nil, ds and not selected)
      if selected then
        view.moveIndex = slot
        local reason = ds and view.details and ds:moveRefusal(slot, move)
        if reason then
          view.moves[slot].disabledLines = THEME.hgss:v4Prose(function()
            return THEME:descriptionLines(reason, 34, 3, 196)
          end)
        end
      end
    end
    return view
  end

  local function wideFormation()
    return displayRuntime.ds and displayRuntime.ds:wideFormation(session.battle)
  end

  function hgssRuntime.battleStatus(side, source)
    source = source or session.battle and session.battle[side] or nil
    if not source then return nil end
    local def = session.game.data.pokemon[source.species] or {}
    local hp = math.max(0, source.hp or 0)
    local maxHp = source.maxHp or source.stats and source.stats.hp or hp
    local statusId = hp <= 0 and "FNT" or source.status
    local disclose = side == "player" or assist("enemy_details")
    local types, typeLabels
    if disclose then types, typeLabels = shownTypes(source) end
    local mark = disclose and source.extMark
    return {
      types = types, typeLabels = typeLabels,
      mark = mark and { label = mark.label, type = mark.type } or nil,
      chips = disclose and assist("move_details") and source.extChips or nil,
      expProgress = side == "player" and source.expProgress or nil,
      species = source.species,
      id = source.id, absent = source.absent, side = side,
      shiny = side=="enemy" and session.battle and session.battle.kind=="wild" and source.shiny==true,
      active = session.battle and (session.battle.double or wideFormation()) and (session.battle.prompt == "menu" or session.battle.prompt == "moves")
        and source.id == session.battle.active,
      source = source,
      name = source.name or def.name or source.species or "POKEMON",
      levelText = THEME:format("L%d", source.level or 0),
      hpLabel = THEME:translate("HP"),
      hp = hp,
      maxHp = math.max(1, maxHp or 1),
      hpText = THEME:format("%d/%d", hp, maxHp or 0),
      statusId = statusId,
      statusLabel = THEME:statusName(statusId, mod.content) or "",
      caught = side == "enemy" and mod.options:get("caught_icon") ~= false
        and caughtWild(session.battle.kind,
          compat.caughtDex(session.game.save)[source.species]),
    }
  end

  function hgssRuntime.battleStatuses()
    local wide=wideFormation()
    if not (session.battle and (session.battle.double or wide)) then return nil end
    local rows = {formation=wide and session.battle.format or nil}
    for _, source in ipairs(session.battle.battlers or {}) do
      rows[#rows + 1] = hgssRuntime.battleStatus(source.side, source)
    end
    return rows
  end

  function hgssRuntime.battlePortrait(mon, x, y, size, fainted)
    if not drawSprite(mon.species, "front", x, y, size, size,
        nil, mon.source or mon, true, fainted and 0.48 or nil, nil, "battle") then
      compat.drawPokemonIcon(mon.source or mon, x, y, size,
        fainted and 0.48 or nil)
    end
  end

  function hgssRuntime.battleTeams()
    local playerTeam, enemyTeam = { contestCatch = session.battle.contestCatch }, {}
    local function teamState(source)
      source = source or {}
      local mon = source.mon or source
      local status = source.shownStatus
      if status == nil then status = mon.status end
      return {
        alive = (source.shownHP or mon.hp or 0) > 0,
        status = status,
      }
    end
    for slot, mon in ipairs(session.battle.party or {}) do
      playerTeam[slot] = teamState(mon)
    end
    local raw = battleState()
    local enemies = raw and (raw.enemyParty
      or raw.battle and raw.battle.enemyParty) or nil
    if session.battle.trainerBalls then
      for slot, ball in ipairs(session.battle.trainerBalls) do enemyTeam[slot]=ball end
    elseif enemies then
      for slot, mon in ipairs(enemies) do
        enemyTeam[slot] = teamState(mon)
      end
    elseif session.battle.enemy then
      enemyTeam[1] = teamState(session.battle.enemy)
    end
    -- The engine computes damage before its HP drain. Team balls must follow
    -- the same displayed battler as the HUD, including both doubles partners.
    local function shownTeam(side, team, party)
      local native = raw and (raw[side] or raw.battle and raw.battle[side])
      for _, shown in ipairs(session.battle.double and session.battle.battlers or { session.battle[side] }) do
        if not session.battle.double or shown.side == side then
          local slot = shown.partyIndex
          if not slot and native then
            for index, mon in ipairs(party or {}) do
              if mon == (native.mon or native) then slot = index; break end
            end
          end
          if slot and team[slot] then team[slot] = teamState(shown) end
        end
      end
    end
    shownTeam("player", playerTeam, session.game.save.party)
    shownTeam("enemy", enemyTeam, enemies)
    if session.battle.kind == "wild" or session.battle.wild then
      local enemy = session.battle.enemy or {}
      if displayRuntime.ds and session.battle.double then
        local first
        for _,row in ipairs(session.battle.battlers or {}) do
          if row.side=="enemy" and not row.absent then
            if first then enemyTeam.partner=row else first=row end
          end
        end
        enemy=first or enemy
      end
      enemyTeam.shiny = enemy.shiny == true
      local def = session.game.data.pokemon[enemy.species] or {}
      enemyTeam.wild = true
      enemyTeam.name = enemy.name or def.name or enemy.species or "POKEMON"
      enemyTeam.level = enemy.level
    end
    return playerTeam, enemyTeam
  end

  function hgssRuntime.clock()
    local now = os.time()
    local timestamp, period = compat.clockDisplay(session.game,
      mod.options:get("clock_source"), now)
    return clockText(timestamp, mod.options:get("clock_format"),
      mod.datetime:time(session.game, timestamp)), period
  end

  function hgssRuntime.bagView(menu)
    local odds, kinds = {}, {}
    local function blockedLabel(id)
      local reason=session.battle.itemBlocks and session.battle.itemBlocks[id]
      return reason and THEME:translate(reason)
    end
    local showCatchOdds = assist("catch_odds")
      and (caughtWild(session.battle.kind, true) or session.battle.wild == true)
    for _, item in ipairs(session.battle.items or {}) do
      local id = tostring(item.id or ""):upper()
      local kind = item.ball and "ball"
        or (id:match("^TM%d") or id:match("^HM%d")) and "machine"
        or (id:find("HEAL", 1, true) or id == "ANTIDOTE"
          or id == "AWAKENING") and "status"
        or item.needsTarget and "medicine" or "item"
      odds[item.id], kinds[item.id] = item.catchChance, kind
    end
    local items = {}
    for index, item in ipairs(menu.items or {}) do
      local label = item.cancel and THEME:translate("CANCEL")
        or item.label or tostring(index)
      local icon = kinds[item.value]
      local upper = tostring(label):upper()
      if upper:match("^TM%d") or upper:match("^HM%d") then
        icon = "machine"
      end
      local blocked=blockedLabel(item.value)
      items[index] = {
        value = item.value, label = label,
        right = item.right, cancel = item.cancel,
        disabled = blocked~=nil,
        disabledLabel = blocked,
        catchChance = not blocked and showCatchOdds and odds[item.value] or nil,
        catchLabel = THEME:translate("CATCH"), icon = icon or "item",
        itemSprite = displayRuntime.ds and item.value and displayRuntime.ds:itemIcon(item.value) or nil,
      }
    end
    local recent = displayRuntime.lastBagItem()
    if displayRuntime.ds and recent and not kinds[recent.id] then recent = nil end
    if recent and displayRuntime.ds then
      local blocked=blockedLabel(recent.id)
      recent.disabledLabel=blocked
      recent.catchChance=kinds[recent.id]=="ball" and not blocked and showCatchOdds and odds[recent.id] or nil
    end
    return {
      title = menu.title or THEME:translate("BAG"), items = items,
      index = menu.index or 1, categorized = categorizedBag(menu),
      recent = recent,
    }
  end

  hgssRuntime.summaryView = assert(load(mod:read("models/summary_model.lua"),
    "@kanto_gear/models/summary_model.lua"))()({
      summary = compat.summary, theme = THEME, content = mod.content,
      game = function() return session.game end,
      native = function() return displayRuntime.gen3 end,
      progress = progressRatio, assist = assist,
    })

  function hgssRuntime.summaryPortrait(mon, x, y, size, fainted)
    if mon.isEgg then
      compat.drawPokemonIcon(mon.source or mon, x, y, size)
      return
    end
    if not drawSprite(mon.species, "front", x, y, size, size,
        nil, mon.source or mon, true, fainted and 0.48 or nil) then
      compat.drawPokemonIcon(mon.source or mon, x, y, size,
        fainted and 0.48 or nil)
    end
  end

end
