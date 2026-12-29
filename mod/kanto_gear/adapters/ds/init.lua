local DS = {}
DS.__index = DS

local SHORT = { hp = "hp", attack = "atk", defense = "def", speed = "spe", specialAttack = "spa", specialDefense = "spd" }
local BADGES = {
  [4] = { "ZEPHYR", "HIVE", "PLAIN", "FOG", "STORM", "MINERAL", "GLACIER", "RISING",
    "BOULDER", "CASCADE", "THUNDER", "RAINBOW", "SOUL", "MARSH", "VOLCANO", "EARTH" },
  [5] = { "TRIO", "BASIC", "INSECT", "BOLT", "QUAKE", "JET", "FREEZE", "LEGEND" },
}
local POCKETS = {
  [4] = { "ITEM", "MEDICINE", "BALL", "TM_HM", "BERRY", "MAIL", "BATTLE", "KEY_ITEM" },
  [5] = { [0] = "ITEM", "MEDICINE", "TM_HM", "BERRY", "KEY_ITEM", "ITEM" },
}

local function optional(name)
  local ok, value = pcall(require, name)
  return ok and value or nil
end

local function clear(value) for key in pairs(value) do value[key] = nil end end

local function replace(target, source)
  clear(target)
  for key, value in pairs(source) do target[key] = value end
  return target
end

local function lazy(build)
  return setmetatable({}, { __index = function(self, id)
    if type(id) ~= "string" then return nil end
    local ok, row = pcall(build, id)
    row = ok and row or false
    rawset(self, id, row or nil)
    return row or nil
  end })
end

function DS.new(game, mod, version)
  if not DS.dayCare then
    assert(load(mod:read("adapters/ds/daycare.lua"), "@kanto_gear/adapters/ds/daycare.lua"))()(DS, optional)
    assert(load(mod:read("adapters/ds/battle.lua"), "@kanto_gear/adapters/ds/battle.lua"))()(DS)
    assert(load(mod:read("adapters/ds/stamps.lua"), "@kanto_gear/adapters/ds/stamps.lua"))()(DS)
    assert(load(mod:read("adapters/ds/gear.lua"), "@kanto_gear/adapters/ds/gear.lua"))()(DS)
    assert(load(mod:read("adapters/ds/calendar.lua"), "@kanto_gear/adapters/ds/calendar.lua"))()(DS)
  end
  local self = setmetatable({ game = game, mod = mod, generation = mod.generation,
    version = version, translate = function(label) return label end, mons = setmetatable({}, { __mode = "k" }), art = {}, visited = {}, readings = {} }, DS)
  local four = self.generation == 4
  self.four = four
  self.records = optional(four and "src.mods.gen4.Records" or "src.world.game5.Records")
  self.inventory = optional(four and "src.core.game4.Inventory" or "src.core.game5.Inventory")
  if four then
    self.maps = optional("src.core.game4.Maps")
    self.ids = optional("src.mods.gen4.Ids")
    self.rules = optional("src.core.game4.battle.Rules")
    local Dialogue = optional("src.core.game4.Dialogue")
    if Dialogue then
      local ok, words = pcall(Dialogue.new, game.cart)
      self.words = ok and words or nil
    end
  else
    self.lifecycle = optional("src.core.game5.Lifecycle")
  end
  self.save = { generation = self.generation, version = version, party = {}, inventory = {}, bagOrder = {},
    player = {}, pokedex = { seen = {}, owned = {} }, visited = self.visited, flags = {} }
  self.save.pokedex.caught = self.save.pokedex.owned
  self.world = { player = {}, map = {} }
  function self.world:hour() return os.date("*t").hour end
  function self.world:minute() return os.date("*t").min end
  self:buildData()
  self:refresh(true)
  return self
end

function DS:player()
  if self.four then return self.game.adopted and self.game.player or nil end
  local Lifecycle = self.lifecycle
  return Lifecycle and Lifecycle.adventure(self.game) or nil
end

function DS:number(kind, id)
  if not self.records or type(id) ~= "string" then return nil end
  local ok, number = pcall(self.records.number, self.game, kind, id)
  return ok and number or nil
end

function DS:text(bank, index)
  local ok, value
  if self.four then
    if not self.words then return nil end
    ok, value = pcall(self.words.message, self.words, bank, index)
  else ok, value = pcall(self.game.text.get, self.game.text, bank, index) end
  return ok and type(value) == "string" and value ~= "" and value or nil
end

function DS:mapName(id)
  if self.four then
    local number = self.ids and self.ids.mapNumber(id)
    local row = number and self.maps and self.maps.all[number]
    return row and self:text(279, row.section) or nil
  end
  local Lifecycle = self.lifecycle
  local map = Lifecycle and Lifecycle.mapNumber(self.game, id)
  local zone = map and self.game.field:zone(map)
  return zone and self:text(89, zone.place) or nil
end

function DS:buildData()
  local function record(kind, build)
    return lazy(function(id)
      local number = self:number(kind, id)
      return number and build(id, number)
    end)
  end
  self.locations = {}
  local data = { maps = {}, items = nil, constants = { badges = {} },
    field = { townMap = { locations = self.locations } } }
  data.pokemon = record("species", function(id, number)
    local row = self.records.species(self.game, number)
    local base = row.baseStats
    return self:research(number, { id = id, index = number, dex = number, name = row.name, types = row.types,
      type1 = row.types[1], type2 = row.types[2] or row.types[1], catchRate = row.catchRate, baseExp = row.baseExp,
      baseStats = { hp = base.hp, attack = base.attack, defense = base.defense, speed = base.speed,
        special = base.specialAttack, specialAttack = base.specialAttack, specialDefense = base.specialDefense } })
  end)
  data.moves = record("move", function(id, number)
    local move
    if self.four then move = self.rules.move(self.game.cart, number, {}, {})
    else move = self.game.battle.data:move(number) end
    local power, accuracy = tonumber(move.power) or 0, tonumber(move.accuracy) or 0
    return { id = id, index = number, name = move.name, type = self.records.types[move.type or move.kind],
      category = self.records.categories[move.category], power = power > 1 and power or 0,
      accuracy = accuracy > 0 and accuracy <= 100 and accuracy or nil, pp = move.maxPP or move.pp }
  end)
  data.items = record("item", function(id, number)
    local name, pocket, info
    if self.four then
      name, pocket = self.inventory.name(self.game.cart, number), self.inventory.pocket(number)
    else
      name, info = self:text(54, number), self.inventory.info(self.game.cart, number)
      pocket = info and info.pocket
    end
    local kind = POCKETS[self.generation][pocket] or "ITEM"
    if not self.four and id:match("_BALL$") and kind == "ITEM" then kind = "BALL" end
    local text = self:text(self.four and 221 or 53, number)
    return { id = id, index = number, name = name, pocket = kind, keyItem = kind == "KEY_ITEM",
      description = text and text:gsub("%s+", " ") or nil }
  end)
  for index, name in ipairs(BADGES[self.generation]) do
    data.constants.badges[index] = { id = name .. "BADGE", name = name .. " BADGE", index = index }
  end
  data.type_chart = { matchups = self:matchups() }
  self.data = data
end

function DS:research(number, row)
  local banks = self.four and { kind = 816, height = 814, weight = 812, text = 803 }
    or { kind = 260, height = 245, weight = 268, text = 235 }
  local function clean(bank)
    local value = self:text(bank, number)
    return value and value:gsub("%s+", " "):gsub("^ ", "") or nil
  end
  local build = {
    dexEntry = function()
      local kind = clean(banks.kind)
      return { dex = number, kind = kind and kind:gsub(" Pok.+mon$", ""), heightText = clean(banks.height),
        weightText = clean(banks.weight), text = clean(banks.text) }
    end,
    learnset = function()
      local out = {}
      local function add(level, move)
        local name = self.records.name(self.game, "move", move)
        if name then out[#out + 1] = { level = level, move = name } end
      end
      if self.four then
        local bytes = self.game.cart:member("a/0/3/3", number)
        for at = 1, #bytes - 1, 2 do
          local entry = bytes:byte(at) + bytes:byte(at + 1) * 256
          if entry == 65535 then break end
          add(math.floor(entry / 512), entry % 512)
        end
      else
        for _, entry in ipairs(self.game.battle.data:personal(number).learn) do add(entry.level, entry.id) end
      end
      return out
    end,
  }
  return setmetatable(row, { __index = function(owner, key)
    if not build[key] then return nil end
    local ok, value = pcall(build[key])
    build[key] = nil
    rawset(owner, key, ok and value or nil)
    return rawget(owner, key)
  end })
end

function DS:loadSpecies()
  if self.allSpecies then return end
  self.allSpecies = true
  for number = 1, self.four and 493 or 649 do
    local id = self.records.name(self.game, "species", number)
    local _ = id and self.data.pokemon[id]
  end
end

function DS:matchups()
  local rows, types = {}, self.records and self.records.types or {}
  local multiplier
  if self.four then
    local Types = optional("src.core.game4.battle.Types")
    multiplier = Types and function(attack, defend)
      return Types.multiplier(attack, { primary = defend, secondary = defend, volatile = {}, ability = 0 })
    end
  else
    local Rules = optional("src.core.game5.battle.Rules")
    multiplier = Rules and function(attack, defend)
      local target = { id = 1, ability = 1 }
      return Rules.multiplier({ stages = { [target] = {} },
        data = { personal = function() return { kind = defend, secondary = defend } end } }, { kind = attack }, target)
    end
  end
  if not multiplier then return rows end
  for attack, attacker in pairs(types) do
    for defend, defender in pairs(types) do
      if attacker ~= "MYSTERY" and defender ~= "MYSTERY" then
        local ok, value = pcall(multiplier, attack, defend)
        if ok and value ~= 1 then
          rows[#rows + 1] = { attacker = attacker, defender = defender, multiplier = math.floor(value * 10) }
        end
      end
    end
  end
  return rows
end

local GENDERS = { male = "M", female = "F" }

local function spread(values)
  if type(values) ~= "table" then return nil end
  local out = {}
  for key, short in pairs(SHORT) do out[short] = values[key] end
  return out.hp and out or nil
end

function DS:describe(kind, id)
  local key = kind .. ":" .. tostring(id)
  self.described = self.described or {}
  if self.described[key] == nil then
    self.described[key] = id and self.mod.world:describe(kind, id) or false
  end
  return self.described[key] or {}
end

function DS:mon(native, row)
  local mon = self.mons[native]
  if not mon then mon = {}; self.mons[native] = mon end
  local def = self.data.pokemon[row.species] or {}
  local egg = row.isEgg == true
  replace(mon, { species = row.species, speciesId = native.species or native.id, name = row.nickname or row.name or def.name,
    nickname = row.nickname, level = row.level, hp = row.hp, maxHp = row.maxHp, stats = row.stats, status = row.status,
    moves = row.moves, item = row.item, abilityId = row.ability, isEgg = egg, egg = egg or nil, native = native,
    shiny = row.shiny == true or native.shiny == true, types = def.types, gender = GENDERS[row.gender], form = row.form or native.form,
    ivs = spread(row.ivs), evs = spread(row.evs), friendship = row.friendship or native.friendship,
    ot = native.ot or self.save.player.name, otId = (native.otId or self.save.player.id or 0) % 65536 })
  local growth = row.experience
  mon.experience, mon.expProgress = growth and growth.now or 0, growth and growth.progress or 0
  if growth and growth.next then mon.expLow, mon.expHigh = growth.level, growth.next end
  if not egg then
    local ability = self:describe("ability", row.ability)
    mon.nature, mon.ability, mon.abilityDescription = self:describe("nature", row.nature).name, ability.name, ability.description
  end
  return mon
end

local function sameParty(a, b)
  if #a ~= #b then return false end
  for index, mon in ipairs(b) do if a[index] ~= mon then return false end end
  return true
end

function DS:refreshParty(player)
  local rows = self.mod.world and self.mod.world:party()
  if type(rows) ~= "table" then return end
  local party = {}
  for slot, native in ipairs(player.party or {}) do
    if rows[slot] then party[#party + 1] = self:mon(native, rows[slot]) end
  end
  if not sameParty(self.save.party, party) then replace(self.save.party, party) end
end

function DS:refreshBag(player)
  local order, inventory, usable = {}, {}, {}
  for _, pocket in ipairs(self.mod.world:bag() or {}) do
    for _, item in ipairs(pocket.items) do
      if item.id then order[#order + 1], inventory[item.id], usable[item.id] = item.id, item.count, item.usable == true end
    end
  end
  self.usable = usable
  for index, badge in ipairs(self.data.constants.badges) do
    local owned = self.four and player.badgeSet and player.badgeSet[tostring(index - 1)]
      or not self.four and player.badges and player.badges[index]
    if owned then inventory[badge.id] = 1 end
  end
  replace(self.save.inventory, inventory)
  replace(self.save.bagOrder, order)
end

function DS:refreshDex(player)
  for _, name in ipairs({ "seen", "caught" }) do
    local out = self.save.pokedex[name]
    for key, known in pairs(player[name] or {}) do
      local number = known and tonumber(key)
      local id = number and self.records.name(self.game, "species", number)
      if id then out[id] = true; self.save.pokedex.seen[id] = true end
    end
  end
end

function DS:location(id)
  if not id or self.locations[id] then return end
  self.locations[id] = { name = self:mapName(id) or tostring(id):gsub("_", " ") }
  self.data.maps[id] = { id = id, name = self.locations[id].name, objects = {}, warps = {} }
end

function DS:current()
  local ok, position = pcall(self.mod.world.current, self.mod.world)
  if not ok or type(position) ~= "table" or not position.mapId then return nil end
  local origin = self.origin
  if origin and origin.mapId == position.mapId and position.x and position.y then
    position.x, position.y = position.x - origin.x, position.y - origin.y
  end
  return position
end

function DS:refreshPosition()
  local position = self:current()
  if not position then return end
  if not self.origin or self.origin.mapId ~= position.mapId then
    self:overview()
    position = self:current() or position
  end
  self:location(position.mapId)
  self.visited[position.mapId] = true
  self.world.map.id, self.save.player.map = position.mapId, position.mapId
  local walker = self.world.player
  walker.cellX, walker.cellY, walker.facing = position.x, position.y, position.facing
end

function DS:refresh(all)
  local player = self:player()
  if not player then return false end
  local now = love.timer.getTime()
  local save = self.save
  if self.bound ~= player then
    self.bound, self.origin, self.markers, all = player, nil, nil, true
    clear(self.readings)
    clear(self.visited); clear(save.pokedex.seen); clear(save.pokedex.owned)
  end
  save.player.name, save.player.id = player.name, player.trainerId
  save.player.trainerId, save.player.gender = player.trainerId, player.gender
  save.money, save.playTime = player.money, player.playtime
  self:refreshPosition()
  if all or not self.nextParty or now >= self.nextParty then
    self.nextParty = now + 0.25
    self:refreshParty(player)
  end
  if all or not self.nextBag or now >= self.nextBag then
    self.nextBag = now + 1
    self:refreshBag(player)
    self:refreshDex(player)
  end
  return true
end

function DS:overview()
  local view, markers, x0, y0 = self:readMap()
  if not view then return nil end
  self.origin = { mapId = view.mapId, x = x0, y = y0 }
  self.markers = { mapId = view.mapId, rows = view.markers }
  self:noteMarkers(view.mapId, markers)
  return view
end

function DS:busy()
  local busy, why = self.mod.world:isBusy()
  if why == "moving" then return false end
  return busy == true, why
end

function DS:battle()
  if not self:player() then return nil end
  local ok, snapshot = pcall(self.mod.battle.snapshot, self.mod.battle)
  if not ok or type(snapshot) ~= "table" then return nil end
  return snapshot
end

function DS:enemy()
  local snapshot, native = self:battle(), self:battleNative()
  local enemy = snapshot and snapshot.enemy
  if enemy and enemy.shiny == nil and native and native.foe then enemy.shiny = native.foe.shiny == true end
  return enemy
end

function DS:battleNative()
  if not self:player() then return nil end
  local game = self.game
  if self.four then return game.battle and not game.battle.evolution and game.battle or nil end
  return game.adopted and game.adopted.battle or nil
end

function DS:prepareBattle(snapshot)
  local function battler(row)
    if not row then return end
    local def = self.data.pokemon[row.species] or {}
    row.types, row.name = def.types, row.nickname or row.name or def.name
    row.stats = row.stats or { hp = row.maxHp }
    if row.native and row.shiny == nil then row.shiny = row.native.shiny == true end
    if row.native then row.gender = row.native.gender == 0 and "M" or row.native.gender == 1 and "F" or nil end
  end
  for _, row in ipairs(snapshot.battlers or {}) do battler(row) end
  battler(snapshot.player); battler(snapshot.enemy)
  for _, move in ipairs(snapshot.moves or {}) do
    local def = self.data.moves[move.id]
    if def then
      move.type, move.power, move.accuracy = move.type or def.type, move.power or def.power, move.accuracy or def.accuracy
      if move.power == 1 then move.power = def.power end
      if type(move.accuracy) == "number" and (move.accuracy < 1 or move.accuracy > 100) then move.accuracy = nil end
      move.category = def.category
    end
    local enemy = snapshot.enemy and snapshot.enemy.types
    if move.type and enemy and (move.power or 0) > 0 then move.effectiveness = self:effectiveness(move.type, enemy) end
  end
  local shown = snapshot.party or {}
  snapshot.party = {}
  for slot, mon in ipairs(self.save.party) do
    local row, now = {}, shown[slot] or {}
    for key, value in pairs(mon) do row[key] = value end
    row.slot, row.active = slot, now.active == true
    row.hp, row.maxHp, row.status = now.hp or mon.hp, now.maxHp or mon.maxHp, now.status
    row.canSwitch, row.switchReason = now.canSwitch, now.switchReason
    snapshot.party[slot] = row
  end
  snapshot.items, snapshot.targets = snapshot.items or {}, snapshot.targets or {}
  self:syncPanel(snapshot)
  return snapshot
end

function DS:battlePrompt()
  local native = self:battleNative()
  if not native then return nil end
  if self.four then
    if native.phase ~= "choose" or native.panel then return nil end
    return native.menu == "moves" and "moves" or (native.menu == "field" or native.menu == "command") and "menu" or nil
  end
  if native.picks then return nil end
  return native.mode == "commands" and "menu" or native.mode == "moves" and "moves" or nil
end

function DS:press(key)
  if self.panel then return self:pressPanel(key) end
  self.mod.input:tap(self.game, key)
  return true
end

function DS:submitBattle(intent)
  return self.mod.battle:submit(intent)
end

function DS:effectiveness(attack, types)
  local value = 10
  for _, defend in ipairs(types or {}) do
    for _, row in ipairs(self.data.type_chart.matchups) do
      if row.attacker == attack and row.defender == defend then value = value * row.multiplier / 10 end
    end
  end
  return value
end

function DS:gameView()
  if self.view then return self.view end
  local stack = { states = {} }
  local locked = { screenId = "DS:busy" }
  local text = { screenId = "DS:message", isTextBox = true, waiting = true }
  local fight = { screenId = "DS:battle", isBattleState = true, nativeDS = true }
  self.fight = fight
  function stack:top() return self.states[#self.states] end
  function self.syncScreens()
    local states = stack.states
    clear(states)
    if not self:player() then return end
    states[1] = self.world
    local native = self:battleNative()
    if native then
      fight.native, self.wasBusy = native, true
      states[2] = fight
      states[3] = self.panel
      return
    end
    self.panel = nil
    local busy, why = self:busy()
    if self.wasBusy and not busy then
      self.stale = true
      self:refresh(true)
    end
    self.wasBusy = busy
    if why == "dialog" then states[2] = text
    elseif busy then states[2] = locked end
  end
  self.view = setmetatable({}, { __index = function(_, key)
    if key == "save" then return self.save end
    if key == "data" then return self.data end
    if key == "stack" then return stack end
    if key == "world" or key == "overworld" then return self:player() and self.world or nil end
    if key == "generation" then return self.generation end
    return self.game[key]
  end })
  self.syncScreens()
  return self.view
end

function DS:region(id)
  if not self.four then return "unova" end
  local number = self.ids and self.ids.mapNumber(id)
  local row = number and self.maps and self.maps.all[number]
  return row and row.kanto and "kanto" or "johto"
end

local function canvas(width, height, draw)
  local G = love.graphics
  local target = G.newCanvas(width, height, { dpiscale = 1 })
  target:setFilter("nearest", "nearest")
  G.push("all")
  G.reset()
  G.setCanvas(target)
  G.clear(0, 0, 0, 0)
  local ok = pcall(draw, G)
  G.pop()
  return ok and target or nil
end

local AREAS = { johto = { 0, 208 }, kanto = { 168, 360 } }
local REACH = 20

function DS:townMap()
  local now, player = love.timer.getTime(), self:player()
  local kept = self.atlas
  if kept and kept.owner == player and kept.mapId == self.world.map.id and now < kept.expires then return kept end
  local map = player and self.mod.world:townMap()
  if not map then return nil end
  local key = { map.width, map.height }
  for _, place in ipairs(map.places) do key[#key + 1] = place.visited and "1" or "0" end
  key = table.concat(key, ":")
  if kept and kept.owner == player and kept.key == key then map.image = kept.image
  else map.image = canvas(map.width, map.height, function() map.draw(0, 0, 1) end) end
  map.owner, map.mapId, map.expires, map.key = player, self.world.map.id, now + 1, key
  self.atlas = map
  return map
end

function DS:regionModel(area, marker)
  local region = self:region(self.world.map.id)
  local text = { region = region:upper(), area = area }
  local ok, map = pcall(self.townMap, self)
  if not ok or not map or not map.image then return text end
  local left, right, height = 0, map.width, self.four and map.height or math.min(map.height, 168)
  if self.four then
    left, right = AREAS[region][1], math.min(map.width, AREAS[region][2])
    if right <= left then left, right = 0, map.width end
  end
  local model = { width = right - left, height = height, key = "ds:" .. region, region = text.region, area = area,
    playerX = map.x and map.x - left, playerY = map.y, flyPoints = {} }
  local points = {}
  for _, place in ipairs(map.places) do
    local x = place.x - left
    if x >= 0 and x < model.width then
      local point = { id = place.mapId, region = region, name = place.name, x = x, y = place.y,
        width = place.width or 8, height = place.height or 8,
        flyPoint = place.fly == true or place.visited == false, flyable = place.fly == true }
      points[#points + 1] = point
      if point.flyable or self.four and point.flyPoint then model.flyPoints[#model.flyPoints + 1] = point end
    end
  end
  function model.pick(x, y)
    local best, distance
    for _, point in ipairs(points) do
      if x >= point.x - point.width / 2 and x < point.x + point.width / 2
          and y >= point.y - point.height / 2 and y < point.y + point.height / 2 then return point end
    end
    for _, point in ipairs(points) do
      local d = (x - point.x) ^ 2 + (y - point.y) ^ 2
      if d <= REACH ^ 2 and (not distance or d < distance or d == distance and point.flyPoint and not best.flyPoint) then
        best, distance = point, d
      end
    end
    return best
  end
  function model.drawMap(x, y, w, h)
    local G = love.graphics
    local scale = math.min(w / model.width, h / model.height)
    local px, py = math.floor(x + (w - model.width * scale) / 2 + 0.5), math.floor(y + (h - model.height * scale) / 2 + 0.5)
    map.quads = map.quads or {}
    map.quads[left] = map.quads[left] or G.newQuad(left, 0, model.width, model.height, map.image:getDimensions())
    G.setColor(1, 1, 1, 1)
    G.draw(map.image, map.quads[left], px, py, 0, scale, scale)
    if model.playerX and model.playerX >= 0 and model.playerX < model.width then
      marker(px + model.playerX * scale, py + model.playerY * scale, 1)
    end
  end
  return model
end

function DS:cached(key, build)
  if self.art[key] == nil then
    local ok, image = pcall(build)
    self.art[key] = ok and image or false
  end
  return self.art[key] or nil
end

function DS:slot(mon)
  for slot, member in ipairs(self.save.party) do if member == mon then return slot end end
end

function DS:picture(kind, id, options)
  local art = self.mod.world:picture(kind, id, options)
  if not art then return nil end
  local _, _, width, height = art.quad:getViewport()
  return { image = art.image, quad = art.quad, width = width, height = height, mirror = art.mirror == true }
end

local function flat(art)
  if not art then return nil end
  local width, height = art.image:getDimensions()
  if art.width == width and art.height == height then return art.image end
  return canvas(art.width, art.height, function(G) G.draw(art.image, art.quad, 0, 0) end)
end

function DS:sprite(species, side, mon)
  mon = mon and (mon.source or mon) or {}
  species = mon.species or species
  if not species then return nil end
  local slot = self:slot(mon)
  side = side == "back" and "back" or "front"
  local key = table.concat({ "pic", species, side, mon.form or 0, tostring(mon.gender), tostring(mon.shiny == true),
    slot and mon.native.pid or "" }, ":")
  return self:cached(key, function()
    if slot then return flat(self:picture("pokemon", nil, { slot = slot, side = side })) end
    return flat(self:picture("pokemon", species, { side = side, form = mon.form, shiny = mon.shiny == true,
      gender = mon.gender == "M" and "male" or mon.gender == "F" and "female" or nil }))
  end)
end

function DS:icon(mon)
  mon = mon and (mon.source or mon)
  if not mon or not mon.species then return nil end
  return self:cached(table.concat({ "icon", mon.species, mon.form or 0, tostring(mon.isEgg == true) }, ":"), function()
    return flat(self:picture("icon", mon.species, { form = mon.form, egg = mon.isEgg == true or nil }))
  end)
end

function DS:itemIcon(id)
  return self:cached("item:" .. tostring(id), function() return self:picture("item", id) end)
end

function DS:drawSprite(G, number, x, y, scale, feetAnchored, facing, tint)
  facing = facing or "down"
  self.people = self.people or {}
  local key = tostring(number) .. ":" .. facing
  local now, art = love.timer.getTime(), self.people[key]
  if not art or now >= art.expires then
    local ok, fresh = pcall(self.picture, self, "person", number, { facing = facing })
    if not ok or not fresh then return false end
    art, self.people[key], fresh.expires = fresh, fresh, now + 0.5
  end
  scale = (scale or 0.75) * 16 / math.max(16, art.width, art.height) * 1.5
  local left = x - art.width * scale / 2
  if art.mirror then left = left + art.width * scale end
  G.setColor(tint or { 1, 1, 1, 1 })
  G.draw(art.image, art.quad, left, y - art.height * scale * (feetAnchored and 1 or 0.5), 0, art.mirror and -scale or scale, scale)
  return true
end

function DS:drawPlayer(G, x, y, scale, feetAnchored, facing)
  return self:drawSprite(G, nil, x, y, scale, feetAnchored, facing)
end

function DS:drawPerson(skin, x, feet, size, beaten, row)
  if row and row.sprite and self:drawSprite(love.graphics, row.sprite, x, feet, size / 16, true, row.facing,
      beaten and { 0.45, 0.45, 0.45, 1 } or nil) then return true end
  if not skin.v4Person then return false end
  local G, scale = love.graphics, size / 12
  G.push()
  G.translate(x, feet - 11 * scale)
  G.scale(scale, scale)
  skin:v4Person(0, 1, beaten and skin.colors.silverDark or skin.colors.redLight)
  G.pop()
  return true
end

local PERIODS = { "MORN", "DAY", "NITE" }
local SEASONS = { "SPRING", "SUMMER", "AUTUMN", "WINTER" }

function DS:encounters(id)
  local world, out = self.mod.world, {}
  local function add(terrain, method, key, value)
    local ok, result = pcall(world.effectiveEncounters, world, id, terrain, key and { [key] = value } or nil)
    if not ok or type(result) ~= "table" or type(result.dist) ~= "table" then return end
    local slots, weights, total = {}, {}, 0
    local names = {}
    for species in pairs(result.dist) do names[#names + 1] = species end
    table.sort(names)
    for _, species in ipairs(names) do
      total = total + result.dist[species]
      slots[#slots + 1], weights[#weights + 1] = { species = species }, total
    end
    if total > 0 and (result.chance or 0) > 0 then
      out[#out + 1] = { method = method, slots = slots, weights = weights, time = value and self.four and value or nil }
    end
  end
  if self.four then
    for _, period in ipairs(PERIODS) do add("grass", "WALK", "daytime", period) end
  else add("grass", "WALK") end
  add("water", "SURF")
  return out
end

function DS:season()
  local player = self:player()
  return player and SEASONS[player.season or 1] or nil
end

function DS:refreshMarkers()
  if not self.stale then return end
  self.stale = nil
  self:overview()
end

function DS:useItem(id, slot)
  if not self.usable or not self.usable[id] then return nil, "that item does nothing in the field" end
  return self.mod.world:useItem(id, slot and { slot = slot } or nil)
end

function DS:hasItemfinder()
  local items = self.save.inventory
  return (items.DOWSING_MACHINE or items.DOWSING_MCHN or items.ITEMFINDER or 0) > 0
end

function DS:radarSignals(near)
  local out, walker, markers = {}, self.world.player, self.markers
  if not (markers and walker.cellX and markers.mapId == self.world.map.id) then return out end
  for _, marker in ipairs(markers.rows) do
    if marker.kind == "hidden" and near(walker.cellX, walker.cellY, marker.x, marker.y) then
      out[#out + 1] = { dx = marker.x - walker.cellX, dy = marker.y - walker.cellY }
    end
  end
  return out
end

function DS:toolUnlocked(def)
  if def.item then return (self.save.inventory[def.item] or 0) > 0 end
  if not def.move then return false end
  for _, mon in ipairs(self.save.party) do
    for _, move in ipairs(mon.moves or {}) do if move.id == def.move then return true end end
  end
  return false
end

return DS
