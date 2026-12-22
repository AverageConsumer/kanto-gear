-- Third-party battle extensions. Another mod adds to the Gear's own battle view
-- (GEAR and FULL GEAR) what it adds to the game's battle menu, with
--
--   local gear = mod.find("kanto_gear")
--   local battleUi = gear and gear.exports and gear.exports.battleUi
--   if battleUi and battleUi.api == 1 then battleUi.registerMoveCardProvider("my_mod", fn) end
--
-- See DEVELOPMENT.md for the contract. Providers own the mechanics.
-- Providers are asked while the battle snapshot is refreshed (runtime/frame.lua),
-- never while drawing, and their answers are copied onto that snapshot. A provider
-- that errors is logged once and asked no more until the next game is bound.
-- Native Gen 3 only for now: the context comes from the Gen 3 adapter.
return function(displayRuntime, mod, session)
  local E = {
    providers = { card = {}, category = {}, effectiveness = {}, types = {}, chips = {}, hold = {} },
    buttons = {}, screens = {}, faulted = {},
  }
  displayRuntime.battleExtensions = E

  local KIND_NAMES = {
    card = "move card", category = "move category", effectiveness = "effectiveness",
    types = "battler types", chips = "battler chips", hold = "input hold", screen = "move screen",
  }

  local function refuse(why)
    mod.log:warn("battle extension refused: %s", why)
    return nil, why
  end

  local function validId(id)
    return type(id) == "string" and id:match("^[a-z][a-z0-9_]*$") ~= nil
  end

  local function add(kind, id, fn)
    if not validId(id) then return refuse("id must be a lowercase [a-z0-9_] string") end
    if type(fn) ~= "function" then return refuse(id .. ": the " .. KIND_NAMES[kind] .. " provider must be a function") end
    local list = E.providers[kind]
    for _, row in ipairs(list) do
      if row.id == id then return refuse(id .. " already registered a " .. KIND_NAMES[kind] .. " provider") end
    end
    list[#list + 1] = { id = id, fn = fn, kind = kind }
    session.dirty = true
    mod.log:info("battle extension registered: %s (%s)", id, KIND_NAMES[kind])
    return true
  end

  -- One protected call. A failing provider is switched off until the next bind,
  -- so a broken mod costs one warning, not one per poll.
  local function call(row, ...)
    if E.faulted[row] then return nil end
    local ok, a, b = pcall(row.fn, ...)
    if ok then return a, b end
    E.faulted[row] = true
    mod.log:warn("battle extension %s (%s) failed and is off until the next game: %s",
      row.id, KIND_NAMES[row.kind] or row.kind, tostring(a))
    return nil
  end

  local function first(kind, ...)
    for _, row in ipairs(E.providers[kind]) do
      local value = call(row, ...)
      if value ~= nil then return value end
    end
  end

  function E.any()
    if #E.buttons > 0 or #E.screens > 0 then return true end
    for _, list in pairs(E.providers) do
      if #list > 0 then return true end
    end
    return false
  end

  -- at game bind: faulted providers get another chance with the new game
  function E.reset()
    E.faulted = {}
    E.omniWant = nil
    if E.omniPaused then E.omniWant = true end
  end

  -- True while the Gear's own battle view stands where the game's command and
  -- move menus were (GEAR and FULL GEAR), so a mod that draws its own control
  -- over that menu can leave it to the Gear. It reads the stand-down state the
  -- last frame recorded rather than asking store modules again, so a module's
  -- shown() may itself ask hosting().
  function E.hosting()
    if not session.active or displayRuntime.gearModules and displayRuntime.gearModules.shown then
      return false
    end
    local presentation = displayRuntime.gen3Presentation
    if not (displayRuntime.gen3 and presentation and type(presentation.owns) == "function") then
      return false
    end
    local ok, owned = pcall(presentation.owns, "panel")
    return ok and owned == true
  end

  -- OmniUI draws its own battle menu and HP cards on the game screen. While the
  -- Gear hosts the battle, OmniUI's battle drawing is paused through its public
  -- setBattleChromePaused, so the game screen is clear as GEAR intends. Called
  -- once per update; OmniUI is told only when hosting changes, and the Gear
  -- resumes only a pause it set itself.
  local function omniPause()
    if type(mod.find) ~= "function" then return nil end
    local ok, omni = pcall(mod.find, "omni_ui")
    local pause = ok and type(omni) == "table" and type(omni.exports) == "table"
      and omni.exports.setBattleChromePaused
    return type(pause) == "function" and pause or nil
  end

  function E.syncOmni()
    local want = E.hosting()
    if want == (E.omniWant == true) then return end
    E.omniWant = want
    local pause = (want or E.omniPaused) and omniPause()
    if not pause then return end
    local ok, err = pcall(pause, want)
    if not ok then
      mod.log:warn("could not %s OmniUI's battle view: %s", want and "pause" or "resume", tostring(err))
    end
    E.omniPaused = want and ok or false
  end

  local function number(value)
    value = tonumber(value)
    if value and value >= 0 and value < math.huge then return value end
  end

  local function text(value, limit)
    if type(value) ~= "string" or value == "" then return nil end
    -- LuaJIT indexes bytes. Validate before handing text to the renderer
    -- and cut only after a complete UTF-8 character.
    local at = 1
    for _ = 1, limit do
      local first = value:byte(at)
      if not first then return value end
      if first < 128 then at = at + 1
      else
        if first < 194 or first > 244 then return nil end
        local n = first < 224 and 2 or first < 240 and 3 or 4
        for offset = 1, n - 1 do
          local b = value:byte(at + offset)
          if not b or b < 128 or b > 191 then return nil end
          if offset == 1 and (first == 224 and b < 160 or first == 237 and b >= 160
              or first == 240 and b < 144 or first == 244 and b >= 144) then return nil end
        end
        at = at + n
      end
    end
    return value:sub(1, at - 1)
  end

  local function typeName(value, ctx)
    if type(value) == "string" and value:match("^[%w_]+$") then return value:upper() end
    if type(value) == "number" and ctx and type(ctx.typeName) == "function" then
      return ctx.typeName(value)
    end
  end

  local CATEGORIES = { PHYSICAL = "PHYSICAL", SPECIAL = "SPECIAL", STATUS = "STATUS",
    PHYS = "PHYSICAL", SPEC = "SPECIAL", P = "PHYSICAL", S = "SPECIAL" }
  local function category(value)
    return type(value) == "string" and CATEGORIES[value:upper()] or nil
  end

  -- a provider's card, reduced to the fields the Gear draws; nothing else is kept
  local function cardCopy(card, ctx)
    if type(card) ~= "table" then return nil end
    local desc = card.description or card.desc
    return {
      name = text(card.name, 24),
      type = typeName(card.type, ctx),
      power = number(card.power),
      accuracy = number(card.accuracy),
      category = category(card.category),
      description = text(desc, 400),
      disabled = card.disabled == true or nil,
      disabledLabel = text(card.disabledLabel, 24),
    }
  end

  local function marks(value, ctx)
    if type(value) ~= "table" then return nil end
    local label = text(value.label, 12)
    if not label then return nil end
    return { label = label, type = typeName(value.type, ctx) }
  end

  local function typeList(value, ctx)
    if type(value) ~= "table" then return nil end
    local out = {}
    for _, item in ipairs(value) do
      local name = typeName(item, ctx)
      if name and #out < 3 then
        local seen = false
        for _, have in ipairs(out) do seen = seen or have == name end
        if not seen then out[#out + 1] = name end
      end
    end
    return #out > 0 and out or nil
  end

  local function chipList(value)
    if type(value) ~= "table" then return nil end
    local out = {}
    for _, chip in ipairs(value) do
      local label = type(chip) == "table" and text(chip.text, 12)
      if label and #out < 8 then out[#out + 1] = { text = label, up = chip.up == true } end
    end
    return #out > 0 and out or nil
  end

  -- every button whose state() offers itself, by order (the view shows the first)
  local function offeredButtons(ctx)
    local out = {}
    for _, spec in ipairs(E.buttons) do
      local value = call(spec.row, ctx)
      local label = type(value) == "table" and text(value.label, 12)
      if label then
        out[#out + 1] = { id = spec.id, label = label, armed = value.armed == true,
          type = typeName(value.type, ctx) }
      end
    end
    return #out > 0 and out or nil
  end

  -- Copy every provider's answer onto a fresh snapshot, with a signature for
  -- the refresh's change test. `ctx` comes from the Gen 3 adapter:
  -- { generation, edition, raw, battler, battlerId, double, target, prompt, typeName }.
  function E.annotate(snapshot, ctx)
    if not snapshot or not E.any() then return end
    local sig = {}
    local function battler(out)
      if not out then return end
      local native = out.nativeBattler
      if native and ctx and #E.providers.types > 0 then
        -- (one mod may name the types and another the mark: a Tera Type, a Dynamax)
        for _, row in ipairs(E.providers.types) do
          local answer = call(row, native, ctx)
          if type(answer) == "table" then
            out.extTypes = out.extTypes or typeList(answer.types, ctx)
            out.extMark = out.extMark or marks(answer.mark, ctx)
          end
          if out.extTypes and out.extMark then break end
        end
      end
      if native and ctx and #E.providers.chips > 0 then
        out.extChips = chipList(first("chips", native, ctx))
      end
      sig[#sig + 1] = table.concat(out.extTypes or out.battleTypes or {}, "/")
      sig[#sig + 1] = out.extMark and (out.extMark.label .. ":" .. tostring(out.extMark.type)) or "-"
      for _, chip in ipairs(out.extChips or {}) do sig[#sig + 1] = chip.text .. (chip.up and "+" or "-") end
      sig[#sig + 1] = "|"
    end
    battler(snapshot.player)
    battler(snapshot.enemy)
    for _, out in ipairs(snapshot.battlers or {}) do battler(out) end
    if ctx and snapshot.prompt == "moves" then
      for index, move in ipairs(snapshot.moves or {}) do
        local slot = move.slot or index
        if #E.providers.card > 0 then
          local card = cardCopy(first("card", slot, ctx), ctx)
          if card then
            move.extCard = card
            if card.disabled then
              move.disabled = true
              move.disabledReason = card.disabledLabel or move.disabledReason
            end
            sig[#sig + 1] = tostring(card.name) .. ":" .. tostring(card.type) .. ":" .. tostring(card.power)
              .. ":" .. tostring(card.accuracy) .. ":" .. tostring(card.category) .. ":" .. tostring(card.disabled)
              .. ":" .. tostring(card.disabledLabel) .. ":" .. tostring(card.description)
          end
        end
        if #E.providers.effectiveness > 0 then
          local factor = number(first("effectiveness", slot, ctx.target, ctx))
          if factor and factor * 10 < math.huge then move.effectiveness = factor * 10 end
        end
        if #E.providers.category > 0 then
          -- (a card's own category wins in the view; this is the base move's)
          move.extCategory = category(first("category", move.id, ctx, slot))
        end
        sig[#sig + 1] = tostring(move.effectiveness) .. ":" .. tostring(move.extCategory)
      end
      if #E.buttons > 0 then
        snapshot.actionButtons = offeredButtons(ctx)
        for _, button in ipairs(snapshot.actionButtons or {}) do
          sig[#sig + 1] = button.id .. ":" .. button.label .. ":" .. tostring(button.armed) .. ":" .. tostring(button.type)
        end
      end
      if #E.screens > 0 then
        -- the first screen that wants the move menu draws it (an armed Mega, Z-Power...)
        for _, spec in ipairs(E.screens) do
          local key = call(spec.row, ctx)
          key = key == true and "on" or text(key, 32)
          if key then
            snapshot.moveScreen = { id = spec.id, key = key }
            break
          end
        end
        local screen = snapshot.moveScreen
        sig[#sig + 1] = screen and ("screen:" .. screen.id .. ":" .. screen.key) or "screen:-"
      end
    end
    if ctx and #E.providers.hold > 0 then
      for _, row in ipairs(E.providers.hold) do
        if call(row, ctx) == true then snapshot.inputHold = true; break end
      end
      sig[#sig + 1] = snapshot.inputHold and "hold" or "free"
    end
    snapshot.extSignature = table.concat(sig, ";")
  end

  -- A tap on an offered button: the provider arms or disarms its change. The
  -- move itself is still chosen through the ordinary move submission.
  function E.press(id, ctx)
    for _, spec in ipairs(E.buttons) do
      if spec.id == id then
        if not spec.press or E.faulted[spec.row] then return false end
        local ok, done = pcall(spec.press, ctx)
        if not ok then
          E.faulted[spec.row] = true
          mod.log:warn("battle extension %s (action button) failed and is off until the next game: %s",
            id, tostring(done))
          return false
        end
        session.dirty, session.nextPoll = true, 0
        return done ~= false
      end
    end
    return false
  end

  local function registerActionButton(spec)
    if type(spec) ~= "table" then return refuse("action button spec is not a table") end
    if not validId(spec.id) then return refuse("id must be a lowercase [a-z0-9_] string") end
    if type(spec.state) ~= "function" or type(spec.press) ~= "function" then
      return refuse(spec.id .. ": action button needs state and press functions")
    end
    if spec.order ~= nil and (type(spec.order) ~= "number" or spec.order ~= spec.order) then return refuse(spec.id .. ": order must be a number") end
    for _, have in ipairs(E.buttons) do
      if have.id == spec.id then return refuse(spec.id .. " already registered an action button") end
    end
    E.buttons[#E.buttons + 1] = { id = spec.id, order = spec.order or 50, press = spec.press,
      row = { id = spec.id, fn = spec.state, kind = "button" } }
    table.sort(E.buttons, function(a, b)
      if a.order ~= b.order then return a.order < b.order end
      return a.id < b.id
    end)
    session.dirty = true
    mod.log:info("battle extension registered: %s (action button)", spec.id)
    return true
  end

  -- A mod's own drawing of the move menu (GEAR and FULL GEAR, the HGSS skins)
  -- while it wants it: active(ctx) is asked with the other move providers and
  -- answers a short key (its theme: "mega", "tera:FIRE"...) or nil; draw(screen)
  -- is then called in place of the Gear's move screen. Taps keep the Gear's own
  -- fixed rects, so the mod draws its cards where screen.cards says.
  local function registerMoveScreen(spec)
    if type(spec) ~= "table" then return refuse("move screen spec is not a table") end
    if not validId(spec.id) then return refuse("id must be a lowercase [a-z0-9_] string") end
    if type(spec.active) ~= "function" or type(spec.draw) ~= "function" then
      return refuse(spec.id .. ": a move screen needs active and draw functions")
    end
    for _, have in ipairs(E.screens) do
      if have.id == spec.id then return refuse(spec.id .. " already registered a move screen") end
    end
    E.screens[#E.screens + 1] = { id = spec.id, draw = spec.draw,
      row = { id = spec.id, fn = spec.active, kind = "screen" } }
    session.dirty = true
    mod.log:info("battle extension registered: %s (move screen)", spec.id)
    return true
  end

  -- Draw the move screen the snapshot names (snapshot.moveScreen) through its
  -- mod, protected: the graphics state and the skin's per-draw flags are put
  -- back whatever happens, and a draw that errors is switched off like any
  -- provider. -> true when the mod drew; false when it failed part-way and nil
  -- when it was not asked, both leaving the move screen to the Gear in the same
  -- frame.
  function E.drawMoveScreen(current, screen, G, H)
    if type(current) ~= "table" then return nil end
    local spec
    for _, have in ipairs(E.screens) do
      if have.id == current.id then spec = have; break end
    end
    if not spec or E.faulted[spec.row] then return nil end
    screen.key = current.key
    local pressActive, textShadow, suspended, frozen, touch
    if H then
      pressActive, textShadow, suspended = H.pressActive, H.textShadow, H.shadowSuspended
      frozen, touch = H.frozenTime, H.touchEnabled
      -- A static theme must not advance when the user taps or a status changes.
      if H.motionEnabled == false or H.ambientEnabled == false then H.frozenTime = 0 end
    end
    local depth = G.getStackDepth and G.getStackDepth()
    G.push("all")
    local ok, err = pcall(spec.draw, screen)
    if depth then
      while G.getStackDepth() > depth do G.pop() end
    else
      G.pop()
    end
    if H then
      H.pressActive, H.textShadow, H.shadowSuspended = pressActive, textShadow, suspended
      H.frozenTime, H.touchEnabled = frozen, touch
    end
    if ok then return true end
    E.faulted[spec.row] = true
    session.dirty, session.nextPoll = true, 0
    mod.log:warn("battle extension %s (move screen) failed and is off until the next game: %s",
      spec.id, tostring(err))
    return false
  end

  -- everything a mod registered, under any kind
  local function unregister(id)
    if not validId(id) then return false end
    local removed = false
    for _, list in pairs(E.providers) do
      for index = #list, 1, -1 do
        if list[index].id == id then table.remove(list, index); removed = true end
      end
    end
    for index = #E.buttons, 1, -1 do
      if E.buttons[index].id == id then table.remove(E.buttons, index); removed = true end
    end
    for index = #E.screens, 1, -1 do
      if E.screens[index].id == id then table.remove(E.screens, index); removed = true end
    end
    if removed then session.dirty, session.nextPoll = true, 0 end
    return removed
  end

  E.exports = {
    api = 1,
    registerMoveCardProvider = function(id, fn) return add("card", id, fn) end,
    registerMoveCategoryProvider = function(id, fn) return add("category", id, fn) end,
    registerEffectivenessProvider = function(id, fn) return add("effectiveness", id, fn) end,
    registerBattlerTypesProvider = function(id, fn) return add("types", id, fn) end,
    registerBattlerChipsProvider = function(id, fn) return add("chips", id, fn) end,
    registerInputHold = function(id, fn) return add("hold", id, fn) end,
    registerActionButton = registerActionButton,
    registerMoveScreen = registerMoveScreen,
    unregister = unregister,
    hosting = function() return E.hosting() end,
  }
  return E
end
