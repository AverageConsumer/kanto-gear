-- What other mods may know about the Gear's screen, exported as mod.exports.screens:
--
--   local gear = mod.find("kanto_gear")
--   local screens = gear and gear.exports and gear.exports.screens
--   if screens and screens.api == 1 then local now = screens.state() end
-- The fields are described in DEVELOPMENT.md.
--
-- Both calls answer with a table that is kept and filled in again, make no
-- garbage and never raise. Every doubt is a no, so that a mod leaving a part
-- to the Gear never leaves the player without it.
return function(
  THEME, battleState, bottomOwnsBattleUI, currentBattleUIMode, customBattleLayout,
  displayRuntime, fullBottomBattleUI, hasDisplay, inlineDisplay, mod, render, session
)
  local look = { revision = 0 }
  local state = { up = false, kind = "display", answers = false }
  local battle = {}
  local PARTS = { "words", "commands", "boxes", "question", "answers", "stats" }
  -- Gen 3's ownership check walks the native menus; its answer is kept this long.
  local OWNS_EVERY = 0.05
  local ownsAt, ownsPanel, ownsHud
  local asking = false

  local function rgb24(color)
    return math.floor(color[1] * 255 + 0.5) * 0x10000
      + math.floor(color[2] * 255 + 0.5) * 0x100
      + math.floor(color[3] * 255 + 0.5)
  end

  local function luma(color)
    return color[1] * 0.2126 + color[2] * 0.7152 + color[3] * 0.0722
  end

  local function set(key, value)
    if look[key] == value then return end
    look[key] = value
    look.revision = look.revision + 1
  end

  -- The fills and accents here are the ones the pages and buttons draw with.
  local function refreshLook()
    set("theme", THEME.resolvedTheme)
    if THEME.style == "hgss" then
      local skin = THEME.hgss
      set("dark", skin.dark == true)
      set("background", rgb24(skin.colors.bg))
      set("paper", rgb24(skin.colors.surface))
      set("accent", rgb24(skin.tok.acc.M))
      set("ink", rgb24(skin.colors.ink))
      set("selected", rgb24(skin.colors.selected))
      return
    end
    local modern = THEME.style ~= "classic"
    set("dark", luma(render.PAPER) < luma(render.INK))
    set("background", rgb24(render.PAPER))
    set("paper", rgb24(render.MID))
    set("accent", rgb24(modern and THEME.blue or render.DARK))
    set("ink", rgb24(render.INK))
    set("selected", rgb24(modern and THEME.red or render.DARK))
  end

  local function owns(kind, enabled)
    local presentation = displayRuntime.gen3Presentation
    if displayRuntime.gen3 then
      if not (enabled and presentation and presentation.owns) then return false end
      local now = love.timer.getTime()
      if not ownsAt or now < ownsAt or now >= ownsAt + OWNS_EVERY then
        ownsAt = now
        ownsPanel, ownsHud = presentation.owns("panel") == true, presentation.owns("hud") == true
      end
      if kind == "hud" then return ownsHud end
      return ownsPanel
    end
    return bottomOwnsBattleUI(enabled, session.active, hasDisplay(),
      session.displayReady, battleState(), session.battle) == true
  end

  local function refreshBattle()
    local ds = displayRuntime.ds
    -- INFO shows the opponent and nothing of the battle's own screen.
    local shows = state.up and currentBattleUIMode() ~= "info"
      and not session.battle.nativeUnsupported
      and (not ds or ds.splitAvailable == true)
    battle.commands, battle.answers, battle.stats = shows, shows, shows
    battle.words = shows and owns("panel", customBattleLayout())
    battle.boxes = shows and owns("hud", fullBottomBattleUI())
    if not ds then
      battle.question = shows
    else
      -- HeartGold and SoulSilver ask on the upper screen. Black and White's
      -- question page has the words, their party picker for an offered switch doesn't.
      local native = shows and not ds.four and THEME.style == "hgss" and ds:battleNative()
      battle.question = native and not (native.mode == "ask" and native.offered) and true or false
    end
  end

  local function refreshState()
    state.kind = THEME:displayMode(mod.options) == "phone" and "phone"
      or inlineDisplay() and "window" or "display"
    state.page = session.page
    state.up = session.active and session.displayReady and hasDisplay() and true or false
    state.answers = state.up and displayRuntime.answersDrawn == true
    state.battle = session.battle and battle or nil
    if state.battle then refreshBattle() end
  end

  local function nothing()
    state.up, state.answers = false, false
    for _, part in ipairs(PARTS) do battle[part] = false end
  end
  nothing()

  local M = { api = 1 }

  function M.look()
    if not THEME.resolvedTheme then return nil end
    pcall(refreshLook)
    return look
  end

  -- hasDisplay asks the store modules' shown(); one of those may ask for the
  -- state itself and then gets the last one.
  function M.state()
    if asking then return state end
    asking = true
    if not pcall(refreshState) then nothing() end
    asking = false
    return state
  end

  return M
end
