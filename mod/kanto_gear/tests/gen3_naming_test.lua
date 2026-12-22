-- Exercise touch targets through the native naming handler, including the
-- extracted Emerald layout and the older FRLG keyboard fallback.
local path = assert(os.getenv("KANTO_GEAR_MOD_PATH"))
local T = require("tests.modkit")
_G.KANTO_GEAR_RENDER_CAPTURE = function(run, display, game)
  local Stack = require("src.ui.game3.stack")
  local Naming = require("src.ui.game3.naming")
  local load = love.filesystem.load
  love.filesystem.load = function(file)
    if file == "data/generated/gba/naming/manifest.lua" then
      return loadfile(os.getenv("POKEPORT_GBA_CACHE") .. "/naming/manifest.lua")
    end
    return load(file)
  end
  Stack.clear()
  local function press(key)
    Naming.handleInput({ wasPressed = function(_, k) return k == key end })
  end
  local function settle()
    for _ = 1, 32 do Naming.update(1 / 60) end
  end
  local Pokemon = require("src.core.game3.pokemon")
  local walrein = Pokemon.speciesFromNational(365)
  local skin = display.gen3Ui.layout
  local headerBar = skin.headerBar
  local function checkGender(template, species, pid, gender, expected, title)
    title = title or "WALREIN's nickname?"
    local state = Naming.open({ template = template, title = title, species = species,
      personality = pid, gender = gender, session = game.session, maxLen = 10 })
    state.name = "Leoncio"
    local menu = assert(display.startMenu())
    T.eq(menu.namingModel.gender, expected, template .. " gender for " .. tostring(gender))
    local drawn = false
    skin.headerBar = function(self, text, back, paged, offset, marker)
      drawn = true
      T.eq(marker, expected, "only the Pokémon nickname header carries a gender")
      return headerBar(self, text, back, paged, offset, marker)
    end
    display.drawStartMenu(menu)
    skin.headerBar = headerBar
    T.check(drawn, "the native naming view draws the Gear header")
    T.eq(menu.title, title, "the native prompt stays intact")
    T.eq(menu.namingModel.name, "Leoncio", "no marker in the editable name")
    T.eq(state.name, "Leoncio", "no marker in the game data")
    Naming.dismiss(); Stack.clear()
  end
  checkGender("CAUGHT_MON", walrein, 255, "M", "male")
  checkGender("CAUGHT_MON", walrein, 0, "F", "female")
  checkGender("CAUGHT_MON", walrein, 0, 0, "female")
  checkGender("CAUGHT_MON", walrein, 255, 0, "male")
  checkGender("CAUGHT_MON", Pokemon.speciesFromNational(81), 255, 0, nil)
  checkGender("CAUGHT_MON", walrein, 0, "U", nil)
  checkGender("CAUGHT_MON", nil, nil, nil, nil)
  checkGender("CAUGHT_MON", nil, nil, 0, nil)
  checkGender("NICKNAME", walrein, 0, nil, "female")
  checkGender("NICKNAME", walrein, nil, 1, "female")
  checkGender("NICKNAME", walrein, nil, "male", "male")
  checkGender("NICKNAME", 29, 0, "F", nil, "NIDORAN♀'s nickname?")
  checkGender("PLAYER", nil, nil, 1, nil, "PLAYER")
  checkGender("BOX", nil, nil, 0, nil, "BOX")
  for _, layout in ipairs({ "qwerty", "qwertz" }) do
  run.loader.modOptions.kanto_gear.keyboard_layout = layout
  for page = 1, 3 do
    local result
    local state = Naming.open({ title = "NAME", maxLen = 7, session = game.session,
      onDone = function(value) result = value end })
    for _ = 2, page do press("select"); settle() end
    local menu = assert(display.startMenu())
    if page < 3 then
      local row, firstY = {}, math.huge
      for _, entry in ipairs(menu.namingModel.entries) do
        if not entry.action then firstY = math.min(firstY, entry.y) end
      end
      for _, entry in ipairs(menu.namingModel.entries) do
        if not entry.action and entry.y == firstY then row[#row + 1] = entry end
      end
      table.sort(row, function(a, b) return a.x < b.x end)
      local text = ""; for _, entry in ipairs(row) do text = text .. entry.label end
      T.eq(text:lower(), layout == "qwertz" and "qwertzuiop" or "qwertyuiop", "layout applies to each native letter page")
    end
    if display.gen3.hoenn then
      T.check(state.pages ~= nil, "Emerald native keyboard loaded")
      local count = 3
      for row, chars in ipairs(state.pages[page].rows) do
        count = count + #chars
        for col, char in ipairs(chars) do
          local found
          for _, entry in ipairs(menu.items) do
            if entry.row == row and entry.col == col then found = entry.label end
          end
          T.eq(found, char == " " and "_" or char, "every native keyboard cell is mirrored")
        end
      end
      T.eq(#menu.items, count, "native keyboard cell count")
    end
    for i, entry in ipairs(menu.items) do
      local r = entry.rect
      T.eq(display.StartMenu.hit(menu, r[1] + r[3] / 2, r[2] + r[4] / 2), i,
        "touch hits the displayed key")
      state.name = "TEST"
      T.check(display.StartMenu.select(menu, i), "key selectable")
      T.eq(menu.index, i, "native focus matches selected key")
      if entry.row then
        state.name = ""
        press("a")
        T.eq(state.name, entry.label == "_" and " " or entry.label, "native character matches label")
      elseif entry.btn == 1 then
        press("a")
        T.eq(state.swapTo, page % 3 + 1, "page button selects next alphabet")
        T.eq(state.name, "TEST", "page button does not type a character")
        T.check(not display.StartMenu.select(menu, i), "touch locked during native page animation")
        settle()
        T.check(not display.StartMenu.select(menu, i), "old page rejects stale touch")
        -- Return through native page cycling to exercise BACK and OK on this page.
        press("select"); settle(); press("select"); settle()
        menu = assert(display.startMenu())
      elseif entry.btn == 2 then
        press("a")
        T.eq(state.name, "TES", "BACK deletes exactly one character")
      elseif entry.btn == 3 then
        press("a")
        T.eq(result, "TEST", "OK confirms the name")
        T.check(not display.StartMenu.select(menu, i), "closed naming rejects stale touch")
      end
    end
    Naming.dismiss(); Stack.clear()
  end
  end
  local state = Naming.open({ title = "NAME", maxLen = 7, session = game.session })
  local old = assert(display.startMenu())
  run.loader.modOptions.kanto_gear.keyboard_layout = "qwerty"
  T.check(not display.StartMenu.select(old, 1), "changed layout rejects stale touch geometry")
  T.check(display.startMenu() ~= old, "changed layout builds a fresh naming view")
  Naming.dismiss(); Stack.clear()
  love.filesystem.load = load
end
dofile(path .. "/tests/gen3_fixture.lua")
