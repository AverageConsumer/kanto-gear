return function(
  Discovery, THEME, battleState, compat, currentBattleUIMode, customBattleLayout,
  dialogueChoice, displayRuntime, fullBottomBattleUI, hasDisplay, hgssRuntime, holdTextSpeed,
  mod, refreshBattle, refreshTheme, reloadSteps, render, screenContract,
  session, touchEvent
)
  function displayRuntime.cancelDsTouch()
    local ds=displayRuntime.ds
    if not ds then return end
    ds:menuTouch("cancel")
    if displayRuntime.noticeShadeOwnsTouch() then displayRuntime.noticeShadeTouch("cancel") end
    if displayRuntime.noticeOwnsTouch("canvas") then displayRuntime.noticeCanvasTouch("cancel") end
    if displayRuntime.noticeOwnsTouch("game") then displayRuntime.noticePointer({phase="cancelled"}) end
    if displayRuntime.walk.stick or displayRuntime.walk.aim or session.touchDown and session.touchDown.redirect then
      displayRuntime.stopWalk()
    end
    displayRuntime.regionCursor.selected = false
    displayRuntime.phoneStatusTouches = nil
  end

  local function releaseTouch()
    displayRuntime.cancelDsTouch()
    displayRuntime.notes:suspend()
    session.touchDown = nil
    session.textSpeedReleasePending = false
    holdTextSpeed(false)
    session.dirty = true
  end

  local function resetSwapState(swapViews)
    releaseTouch()
    displayRuntime.perf:call("notes_flush", displayRuntime.notes.flush, displayRuntime.notes, true)
    -- In a combined DS layout both views stay connected when the
    -- rectangles trade places. Keep ownership through the next draw,
    -- but never reuse the previous touch coordinates.
    if not (swapViews and displayRuntime.ds
        and not displayRuntime.overlayHidden and THEME:displayMode(mod.options) == "combined") then
      session.displayReady = false
    end
    session.primaryBottomRect = nil
    session.nextGameCapture = 0
    session.nextPresentAttempt = 0
  end

  local function phonePairingShown()
    if displayRuntime.displaySetupModal then return false end
    if not session.active or THEME:displayMode(mod.options) ~= "phone"
        or not displayRuntime.phoneStatus or displayRuntime.gearModules.anyShown() then return false end
    if displayRuntime.phone and displayRuntime.phone:ready() then return false end
    local game = displayRuntime.sourceGame
    -- Keep the DS field menu and its Options pages touchable. Game5
    -- retains the menu object even after returning to the field.
    local ds=displayRuntime.ds
    if ds and game and game.menu and (ds.four or game.menu.recomp or game.mode=="menu") then return false end
    local top = game and game.stack and game.stack:top()
    -- Host path [all games]: recovery menus must remain visible above the pairing HUD.
    return not (top and (top.screenId == "ManagerState" or top.isModOptions == true))
  end

  local function useOneScreen()
    if THEME:displayMode(mod.options) ~= "phone" then return end
    mod.options:set("combined_layout", "auto")
    mod.options:set("display_mode", "combined")
    displayRuntime.updatePhone()
  end

  -- Keep a direct controller route out of Phone mode in both DS hosts.
  if mod.generation == 4 or mod.generation == 5 then
    mod.hooks:wrap("ui.options.rows", function(next, game, rows)
      local result = next(game, rows)
      if game == displayRuntime.sourceGame and type(result) == "table"
          and THEME:displayMode(mod.options) == "phone" then
        result[#result + 1] = {
          id = "kanto_gear.one_screen", label = "KANTO GEAR",
          value = function()
            return THEME:displayMode(mod.options) == "phone" and "USE ONE SCREEN" or "COMBINED"
          end,
          activate = useOneScreen,
        }
      end
      return result
    end)
  end

  function displayRuntime.phoneStatusPointer(event)
    if not phonePairingShown() or not displayRuntime.phoneStatusLayout then
      displayRuntime.phoneStatusTouches = nil
      return false
    end
    local layout = displayRuntime.phoneStatusLayout
    local x, y = event.x or -math.huge, event.y or -math.huge
    local function inside(rect)
      return x >= rect.x and x < rect.x + rect.w and y >= rect.y and y < rect.y + rect.h
    end
    local id = event.id or "mouse"
    local touches = displayRuntime.phoneStatusTouches or {}
    displayRuntime.phoneStatusTouches = touches
    if event.phase == "pressed" then
      if not inside(layout.card) then return false end
      touches[id] = { exit = inside(layout.exit) and (event.button == nil or event.button == 1),
        rect = layout.exit }
      return true
    end
    local held = touches[id]
    if not held then return false end
    local rect = held.rect
    held.exit = held.exit and inside(layout.exit) and rect.x == layout.exit.x
      and rect.y == layout.exit.y and rect.w == layout.exit.w and rect.h == layout.exit.h
    if event.phase == "released" or event.phase == "cancelled" then
      touches[id] = nil
      if event.phase == "released" and held.exit then
        useOneScreen()
      end
    end
    return true
  end

  function displayRuntime.updatePhone()
    if session.active and THEME:displayMode(mod.options) == "phone" then
      displayRuntime.Phone = displayRuntime.Phone or assert(load(mod:read("phone/display.lua"),
        "@kanto_gear/phone/display.lua"))()
      if not displayRuntime.phone and not displayRuntime.phoneStatus then
        local ok, phone, err = pcall(displayRuntime.Phone.new, mod, love, nil, nil, nil, displayRuntime.perf)
        displayRuntime.phone = ok and phone or nil
        displayRuntime.phoneStatus = displayRuntime.phone
          or { error = tostring(ok and err or phone):sub(1, 100) }
        if not displayRuntime.phone then mod.log:warn("phone display: %s", displayRuntime.phoneStatus.error) end
      end
      if displayRuntime.phone then
        displayRuntime.phone:setGame(displayRuntime.sourceGame)
        displayRuntime.phone:poll()
        session.displayReady = not displayRuntime.gearModules.anyShown() and displayRuntime.phone:ready()
        if displayRuntime.phoneConnected ~= displayRuntime.phone:detected() then
          touchEvent("cancel,0,0", session.canvas:getWidth(), session.canvas:getHeight())
          resetSwapState()
          displayRuntime.phoneConnected = displayRuntime.phone:detected()
          displayRuntime.displayBridge.checkedAt = nil
        end
      end
    elseif displayRuntime.phoneStatus then
      if displayRuntime.phone then displayRuntime.phone:stop() end
      displayRuntime.phone, displayRuntime.phoneStatus, displayRuntime.phoneConnected = nil, nil, nil
      displayRuntime.nativePhoneOwner = nil
      displayRuntime.phoneStatusLayout, displayRuntime.phoneStatusTouches = nil, nil
      resetSwapState()
    end
  end

  mod.hooks:wrap("core.update", function(next, updateGame, dt)
    displayRuntime.updatePhone()
    displayRuntime.battleExtensions.syncOmni()
    if displayRuntime.updateDisplaySetup and displayRuntime.updateDisplaySetup(updateGame, dt) then return end
    return next(updateGame, dt)
  end, 1000)

  mod.hooks:wrap("core.quit_to_launcher", function(next)
    if displayRuntime.clearDisplaySetup then displayRuntime.clearDisplaySetup() end
    if displayRuntime.phone then displayRuntime.phone:stop() end
    displayRuntime.phone, displayRuntime.phoneStatus, displayRuntime.phoneConnected = nil, nil, nil
    displayRuntime.nativePhoneOwner = nil
    displayRuntime.phoneStatusLayout, displayRuntime.phoneStatusTouches = nil, nil
    resetSwapState()
    return next()
  end, 1000)

  mod.hooks:wrap("render.hud", function(next, hudGame, viewport)
    local ds=displayRuntime.ds
    if ds and ds.generation==5 and ds.game==hudGame and viewport and session.active then
      local upper=ds:unovaItemTop()
      if upper then
        local G=render.G
        G.push("all")
        G.translate(viewport.gameX,viewport.gameY)
        G.scale(viewport.scale,viewport.scale)
        G.setColor(1,1,1,1)
        upper(hudGame,1)
        G.pop()
      end
    end
    local result = next(hudGame, viewport)
    displayRuntime.phoneStatusLayout = nil
    if phonePairingShown() then
      local look = displayRuntime.phoneLook or {}
      displayRuntime.phoneLook = look
      -- The pairing card follows the Gear skin; non-Gear themes use the dark Pokégear look.
      look.skin = THEME.style == "hgss" and THEME.hgss.skinName or "pokegear"
      if THEME.style == "hgss" then look.dark = THEME.hgss.dark == true else look.dark = THEME.style ~= "modern_light" end
      look.font, look.small, look.large = THEME.hgssFont, THEME.hgssSmallFont, THEME.hgssLargeFont
      look.fontMetrics = THEME.hgssFontMetrics
      displayRuntime.phoneStatusLayout = displayRuntime.Phone.drawStatus(displayRuntime.phoneStatus, render.G, viewport, look)
    else
      displayRuntime.phoneStatusTouches = nil
    end
    if displayRuntime.drawDisplaySetup then displayRuntime.drawDisplaySetup(hudGame, viewport) end
    return result
  end, -1000)

  function displayRuntime.autoBattleSelection(raw, top)
    local ds = displayRuntime.ds
    if raw.nativeDS and ds and ds.four then
      -- Game4 keeps its choice on the native battle. The projected
      -- stack has no phase, and Gear can be hidden when a picker opens.
      local native = ds:battleNative()
      if not native or native ~= raw.native or native.transition then return false end
      return ds:battlePrompt() ~= nil or ds:lowerBattleMenu(native) ~= nil
    end
    if top == raw then
      local phase = raw.phase
      return phase == "menu" or phase == "moves" or phase == "moveSelect"
        or phase == "mimicSelect" or phase == "choose-forget"
        or dialogueChoice() ~= nil
    end
    -- Only switch to screens Gear can actually operate. Unknown mod screens,
    -- battle messages and animations stay on the game view.
    if dialogueChoice() then return true end
    if top and (top.isTextBox or top.message and not top.qtyState) then return false end
    return not not (screenContract(top, "party")
      or screenContract(top, "bag")
      or (compat.isScreen(top, "summary") and compat.summary.supports(top, session.game))
      or screenContract(top, "naming")
      or displayRuntime.moveLearnScreen()
      or displayRuntime.fieldPpMoveScreen())
  end

  function displayRuntime.updateAutoBattleScreen()
    local auto, raw, wanted = displayRuntime.autoBattle
    local mode = THEME:displayMode(mod.options)
    if session.active and mod.options:get("auto_battle_screen") == true
        and (mode == "fullscreen" or mode == "combined")
        and currentBattleUIMode() ~= "info" then
      raw = battleState()
      local native = raw and raw.nativeDS and raw.native
      if raw and THEME.supportedBattleUI(raw) and not raw.tutorial and not raw.demo
          and not (native and (native.tutorialMode or native.demo or native.kind == "link")) then
        wanted = displayRuntime.autoBattleSelection(raw, session.game.stack:top()) == true
      else raw = nil end
    end
    if auto.raw == raw and auto.wanted == wanted then return end
    local previous = displayRuntime.gearPrimary()
    auto.raw, auto.wanted, auto.shown = raw, wanted, wanted
    if displayRuntime.gearPrimary() ~= previous then
      resetSwapState(true)
      -- Fetch the destination snapshot before showing its first frame.
      -- This runs only at view changes, not on every input tick.
      session.nextPoll = 0
      if displayRuntime.gearPrimary() then
        displayRuntime.perf:call("battle_snapshot", refreshBattle)
        session.nextPoll = love.timer.getTime() + 0.05
        hgssRuntime.animation = nil
        displayRuntime.motion.started, displayRuntime.motion.cached = nil, nil
      end
      displayRuntime.syncTouchGuard()
      displayRuntime.touchGuard.readyAt = love.timer.getTime() + displayRuntime.touchGuard.quiet
    end
  end

  function displayRuntime.bindFrontArt(generation)
    -- WoobleSpritePack replaces the original pack on Gen 1/2 only.
    -- Native Gen 3 uses its own source-aware sprite readers.
    local provider = generation ~= 3
      and (mod.find("g9-battle-sprites") or mod.find("g9-battle-sprites-gen3"))
    local frontArt = provider and provider.exports and provider.exports.frontArt
    displayRuntime.frontArt = type(frontArt) == "function" and frontArt or nil
    local icon = provider and provider.exports and provider.exports.iconArtHD
    displayRuntime.iconArt = type(icon) == "function" and icon or nil
    displayRuntime.frontArtRetryAt = nil
  end

  displayRuntime.dsHidden = { "pokenav" }
  local function setHidden(id, hidden)
    if displayRuntime.storeById[id] then displayRuntime.storeById[id].hidden = hidden end
    if displayRuntime.homeCatalog.packages[id] then displayRuntime.homeCatalog.packages[id].available = not hidden end
    for _, surface in pairs(displayRuntime.homeCatalog.surfaces) do
      if surface.package == id then surface.hidden, surface.unsupported = hidden, hidden or nil end
    end
  end

  function displayRuntime.applyDsSupport()
    local hidden = displayRuntime.ds ~= nil
    if not hidden and not displayRuntime.dsApplied then return end
    displayRuntime.dsApplied = hidden
    for _, id in ipairs(displayRuntime.dsHidden) do
      setHidden(id, hidden)
    end
  end

  mod.events:on("game.ready", function(payload)
    displayRuntime.closeDeviceApp()
    session.toolArmed = nil
    displayRuntime.clearExplorerSnapshot()
    displayRuntime.pss:close()
    displayRuntime.localSummary, displayRuntime.nativeSummary = nil, nil
    displayRuntime.touchChoice = nil
    if displayRuntime.gen3Presentation then
      displayRuntime.gen3Presentation:release(); displayRuntime.gen3Presentation = nil
    end
    if displayRuntime.nativeMap then displayRuntime.nativeMap:release(); displayRuntime.nativeMap = nil end
    if displayRuntime.gen3Map then displayRuntime.gen3Map:release(); displayRuntime.gen3Map = nil end
    if displayRuntime.gen3Region then displayRuntime.gen3Region:release(); displayRuntime.gen3Region = nil end
    displayRuntime.legacyRegion, displayRuntime.regionCursor = nil, {}
    session.game = payload.game
    if mod.options.bindGame then mod.options:bindGame(session.game, THEME.optionSchema) end
    session.discoveryPolicy = Discovery.resolve(function(key) return mod.options:get(key) end)
    displayRuntime.sourceGame = session.game
    if displayRuntime.phone then displayRuntime.phone:setGame(session.game) end
    displayRuntime.bindFrontArt(session.game.generation)
    displayRuntime.gen3, displayRuntime.ds, displayRuntime.dsPollAt = nil, nil, nil
    displayRuntime.bindBattleInput(session.game)
    displayRuntime.gen3Field = nil
    displayRuntime.gen3Progress = nil
    displayRuntime.gen3Ui = nil
    displayRuntime.gen3PollAt = nil
    displayRuntime.gen3BoundSession = nil
    if mod.generation == 4 or mod.generation == 5 then
      displayRuntime.ds = assert(load(mod:read("adapters/ds/init.lua"), "@kanto_gear/adapters/ds/init.lua"))()
        .new(session.game, mod, require("src.core.GameVersion").get(),
          function(label) return THEME:translate(label) end)
      local ds = displayRuntime.ds
      ds:bindTouchReset(function()
        if displayRuntime.ds == ds then releaseTouch() end
      end)
      session.game = ds:gameView()
    end
    -- Game path [Gen 3]: adapt the native session/global layers to shared views while retaining the real host game for commands and storage.
    if session.game.generation == 3 then
      local function loadAdapter(name)
        local path = "adapters/gen3/" .. name .. ".lua"
        return assert(load(mod:read(path), "@kanto_gear/" .. path))()(function(name) return mod:read(name) end)
      end
      displayRuntime.gen3 = loadAdapter("init").new(session.game, mod.content, mod.world)
      displayRuntime.gen3Field = assert(load(mod:read("adapters/gen3/field.lua"), "@kanto_gear/adapters/gen3/field.lua"))().new(displayRuntime.gen3, mod.world)
      displayRuntime.gen3Progress = loadAdapter("progress").new(displayRuntime.gen3)
      displayRuntime.gen3Ui = loadAdapter("ui").new(displayRuntime.gen3, THEME.hgss, displayRuntime.ChoicePage, displayRuntime.NamingPage, displayRuntime.StoragePage, displayRuntime.ItemPage, displayRuntime.MovePage,
        function() return mod.options:get("keyboard_layout") end, function(view, key)
          if view.party then
            return displayRuntime.PartyPage.direction(view.index, #view.items - 1, key, #view.items)
          end
          return displayRuntime.StartMenu.direction(view, key)
        end)
      session.game = displayRuntime.gen3:gameView()
      displayRuntime.gen3Presentation = assert(load(mod:read("adapters/gen3/presentation.lua"),
        "@kanto_gear/adapters/gen3/presentation.lua"))().new(function(kind)
        local adapter = displayRuntime.gen3
        local raw = adapter and adapter:battleState()
        if not (customBattleLayout() and session.active and session.displayReady and hasDisplay()
            and raw and session.battle and not session.battle.nativeUnsupported) then return false end
        adapter.syncScreens()
        -- Unsupported windows retain every original control. Only take the
        -- doubles HUD when the snapshot contains every battlefield slot.
        local top = session.game.stack:top()
        local menu = displayRuntime.gen3Ui:list(session.battle)
        local summary = compat.isScreen(top, "summary") and compat.summary.supports(top, session.game)
        if top ~= raw and not (top and top.isTextBox) and not menu and not summary then return false end
        if displayRuntime.gen3Ui.Stats.isOpen() and not (menu and menu.nativeStats) then return false end
        if kind:sub(1, 7) == "screen:" then
          local layer = displayRuntime.gen3Ui.Stack.top()
          return layer and layer.id == kind:sub(8) and (menu ~= nil or summary ~= nil) or false
        end
        if kind == "partyNavigation" or kind == "menuNavigation" then
          return not session.battle.nativeInputLocked and THEME.style == "hgss" and menu and menu.valid() or false
        end
        if kind == "navigation" or kind == "heroNavigation" then
          return (fullBottomBattleUI() or THEME.style == "hgss")
            and (kind ~= "heroNavigation" or currentBattleUIMode() == "gear")
            and top == raw and session.battle.prompt == "menu"
            and not raw.battle.safari and not adapter.Message.isOpen()
        end
        if kind == "hud" then
          return fullBottomBattleUI() and (not raw.battle.double
              or session.battle.battlers and #session.battle.battlers == 4)
        end
        return true
      end, hgssRuntime.rootDirection, displayRuntime.PartyPage.direction, function(native, input)
        return displayRuntime.gen3Ui:navigate(native, session.battle, input)
      end, mod)
    end
    displayRuntime.homeCatalog.packages.achievements.available = true
    displayRuntime.storeById.achievements.available = true
    displayRuntime.applyDsSupport()
    -- Game path [Gen 1]: the Route 5 Day-Care boards one Pokemon and makes no eggs.
    local gen1 = not displayRuntime.ds and not displayRuntime.gen3 and not (session.game.save and session.game.save.generation == 2)
    displayRuntime.homeCatalog.surfaces.daycare_small_widget.hidden = gen1
    if displayRuntime.applyCalendarSupport then displayRuntime.applyCalendarSupport() end
    displayRuntime.applyShinyHuntSupport()
    displayRuntime.applyDeviceSupport()
    -- third-party store modules decide their availability for this game
    displayRuntime.gearModules.applyAvailability({
      edition = require("src.core.GameVersion").get(),
      generation = displayRuntime.gameGeneration(),
      gen3 = displayRuntime.gen3 ~= nil,
    })
    displayRuntime.battleExtensions.reset()
    displayRuntime.autoBattle = {}
    displayRuntime.touchGuard.key, displayRuntime.touchGuard.pending = nil, false
    displayRuntime.touchGuard.readyAt = 0
    displayRuntime.levelUp = displayRuntime.LevelUp.new()
    displayRuntime.levelUp:scan(session.game.save)
    displayRuntime.notes:bind(displayRuntime.sourceGame or session.game, mod.storage)
    if displayRuntime.gen3 then
      displayRuntime.gen3:syncStorageIdentity()
      displayRuntime.gen3BoundSession = displayRuntime.gen3.session
    end
    if displayRuntime.resetNotices then displayRuntime.resetNotices() end
    if displayRuntime.bindNoticeHistory then displayRuntime.bindNoticeHistory() end
    displayRuntime.bindShinyHunt()
    if displayRuntime.bindMoments then displayRuntime.bindMoments() end
    displayRuntime.recentItem:bind(session.game.save)
    displayRuntime.resetAchievements()
    THEME.storedTheme = mod.options:get("theme_v3")
    session.spriteCache.__badges = nil
    session.spriteCache.__gen2Badges = nil
    session.spriteCache.__caughtBall = nil
    displayRuntime.pokedex.data = nil
    displayRuntime.loadHome()
    refreshTheme(true)
    reloadSteps()
    local player = session.game.save and session.game.save.player
    session.mapId = player and player.map
    if not session.mapId and mod.world and mod.world.current then
      local position = displayRuntime.worldPosition()
      session.mapId = position and position.mapId
    end
    local voxel = mod.find("DRAMATIC_SHAPE")
    if voxel and voxel.exports.isLoading then
      session.externalLoading = voxel.exports.isLoading() == true
    end
    session.active, session.dirty, displayRuntime.lastStepAt = true, true, nil
    mod.log:info("ready")
  end)

  return resetSwapState
end
