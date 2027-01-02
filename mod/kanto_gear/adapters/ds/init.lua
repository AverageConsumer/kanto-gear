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

-- In 0.4.35 the Route 18 ranger sets his introduction flag between the
-- question and the choice. Recover the last displayed page only at this
-- choice. The native handler still asks, branches and awards the egg.
local eggGames=setmetatable({}, {__mode="k"})
local eggChoice
function DS:guardEggChoice(commands)
  local choose=commands and commands[0x47]
  if type(choose)~="function" then return end
  eggGames[self.game]=true
  if choose==eggChoice then return end
  eggChoice=function(s)
    local g=s.g
    if not s.prompt and eggGames[g] and s.zone and s.zone.id==388 and s.member==776
        and s.entry==1 and s.at==0x6a and s.r and s.r.u16(0x66)==0x23
        and s.r.u16(0x68)==314 and g.page and g.page[1] then
      s.prompt=table.concat(g.page," ")
      s.asker={speaker=g.balloon,top=g.balloonTop}
    end
    return choose(s)
  end
  commands[0x47]=eggChoice
end

-- Marvelous Bridge stores the facing in a temporary variable. 0.4.35
-- reads that operand as a literal. Reuse its native placement routine.
local bridgeGames=setmetatable({}, {__mode="k"})
local bridgeCommand
function DS:guardBridgeFacing(commands,stop)
  local original=commands and commands[0x6d]
  if type(original)~="function" or not stop or type(stop.place)~="function" then return end
  bridgeGames[self.game]=true
  if original==bridgeCommand then return end
  bridgeCommand=function(s)
    if bridgeGames[s.g] and s.zone and s.zone.id==263 and s.member==526
        and s.entry==1 and s.r.u16(s.at+10)>=0x8000 then
      return stop.place(s,s:value(),s:value(),s:value(),s:value(),s:value())
    end
    return original(s)
  end
  commands[0x6d]=bridgeCommand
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

function DS.new(game, mod, version, translate)
  if not DS.dayCare then
    assert(load(mod:read("adapters/ds/menus.lua"), "@kanto_gear/adapters/ds/menus.lua"))()(DS, optional)
    assert(load(mod:read("adapters/ds/daycare.lua"), "@kanto_gear/adapters/ds/daycare.lua"))()(DS, optional)
    assert(load(mod:read("adapters/ds/battle.lua"), "@kanto_gear/adapters/ds/battle.lua"))()(DS)
    assert(load(mod:read("adapters/ds/stamps.lua"), "@kanto_gear/adapters/ds/stamps.lua"))()(DS)
    assert(load(mod:read("adapters/ds/gear.lua"), "@kanto_gear/adapters/ds/gear.lua"))()(DS)
    assert(load(mod:read("adapters/ds/calendar.lua"), "@kanto_gear/adapters/ds/calendar.lua"))()(DS)
  end
  local self = setmetatable({ game = game, mod = mod, generation = mod.generation,
    version = version, translate = translate or function(label) return label end, mons = setmetatable({}, { __mode = "k" }), art = {}, visited = {}, readings = {} }, DS)
  local four = self.generation == 4
  self.four = four
  self.records = optional(four and "src.mods.gen4.Records" or "src.world.game5.Records")
  self.inventory = optional(four and "src.core.game4.Inventory" or "src.core.game5.Inventory")
  if four then
    self.titleFlight = optional("src.core.game4.title.Flight")
    self.route = optional("src.core.game4.field.Route")
    self.travel = optional("src.core.game4.field.Travel")
    self.costume = optional("src.core.game4.field.ops.Costume")
    self.wild = optional("src.core.game4.battle.Wild")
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
    self.unovaItems = optional("src.core.game5.battle.Items")
    self.unovaRules = optional("src.core.game5.battle.Rules")
    self.unovaRails = optional("src.core.game5.field.Rails")
    self.unovaRide = optional("src.core.game5.field.Ride")
    self.unovaMoves = optional("src.core.game5.field.Moves")
    self.unovaDive = optional("src.core.game5.field.Dive")
    self.unovaDark = optional("src.core.game5.field.Dark")
    self.unovaServices = optional("src.core.game5.Services")
    self.unovaWorld = optional("src.world.game5.WorldAPI")
    self.unovaStory = optional("src.core.game5.Story")
    self.unovaRewards = optional("src.core.game5.script.Rewards")
    self.unovaCity = optional("src.core.game5.field.BlackCity")
    local commands=optional("src.core.game5.script.Commands")
    self:guardEggChoice(commands)
    self:guardBridgeFacing(commands,optional("src.core.game5.script.SubwayStop"))
    self.unovaCannons = optional("src.core.game5.field.Cannons")
    self.unovaLifts = optional("src.core.game5.field.Lifts")
    self.unovaIce = optional("src.core.game5.field.IceGym")
    self.unovaSand = optional("src.core.game5.field.RelicCastle")
    self.unovaRoute = optional("src.core.game5.field.Route")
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
    -- The Day-Care shares Route 34's section name even inside the building.
    if id == "ROUTE_34_DAYCARE" then return self.translate("DAY-CARE") end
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
  local function definition(id, number, form, index)
    local row = self.records.species(self.game, number, form)
    if number == 351 and self.four and form and form > 0 then
      row.types = { self.records.types[({10,11,15})[form]] }
    end
    local base = row.baseStats
    return self:research(number, { id = id, index = number, dex = number, name = row.name, types = row.types,
      type1 = row.types[1], type2 = row.types[2] or row.types[1], catchRate = row.catchRate, baseExp = row.baseExp,
      baseStats = { hp = base.hp, attack = base.attack, defense = base.defense, speed = base.speed,
        special = base.specialAttack, specialAttack = base.specialAttack, specialDefense = base.specialDefense } }, form, index)
  end
  data.pokemon = record("species", definition)
  self.formRows = {}
  self.buildForm = definition
  data.moves = record("move", function(id, number)
    local move
    if self.four then move = self.rules.move(self.game.cart, number, {}, {})
    else move = self.game.battle.data:move(number) end
    local power, accuracy = tonumber(move.power) or 0, tonumber(move.accuracy) or 0
    return { id = id, index = number, name = move.name, type = self.records.types[move.type or move.kind],
      description = self:text(self.four and 749 or 202, number),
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
    -- Unova keeps capture balls in Items. Held items like Smoke Ball
    -- share the suffix, but only capture balls have item kind 4.
    if info and info.kind == 4 and kind == "ITEM" then kind = "BALL" end
    local text = self:text(self.four and 221 or 53, number)
    local machine = self.four and self.inventory.move and self.inventory.move(number) or info and info.machine
    return { id = id, index = number, name = name, pocket = kind,
      teaches = machine and self.records.name(self.game,"move",machine) or nil, keyItem = kind == "KEY_ITEM",
      description = text and text:gsub("%s+", " ") or nil }
  end)
  for index, name in ipairs(BADGES[self.generation]) do
    data.constants.badges[index] = { id = name .. "BADGE", name = name .. " BADGE", index = index }
  end
  data.type_chart = { matchups = self:matchups() }
  self.data = data
end

function DS:levelMoves(number,form)
  local out = {}
  local function add(level, move)
    local name = self.records.name(self.game, "move", move)
    if name then out[#out + 1] = { level = level, move = name, number = move } end
  end
  if self.four then
    local bytes = self.game.cart:member("a/0/3/3", number)
    for at = 1, #bytes - 1, 2 do
      local entry = bytes:byte(at) + bytes:byte(at + 1) * 256
      if entry == 65535 then break end
      add(math.floor(entry / 512), entry % 512)
    end
  else
    for _, entry in ipairs(self.game.battle.data:personal(number,form).learn) do add(entry.level, entry.id) end
  end
  return out
end

-- Alternate personal records have their own stats, machines and
-- learnsets. Their names, pictures and Dex numbers still use species IDs.
function DS:formData(species, form)
  local base = self.data.pokemon[species]
  if not self.four and self.generation~=5 then return base end
  if not (base and base.index and type(form) == "number" and form > 0 and self.buildForm) then return base end
  local number = base.index
  local cached = self.formRows[number]
  if cached and cached[form] then return cached[form] end
  if self.generation==5 then
    local data=self.game.battle.data
    if form%1~=0 or form>=(data:personal(number).forms or 1) then return base end
    cached=cached or {}
    cached[form]=self.buildForm(species,number,form)
    self.formRows[number]=cached
    return cached[form]
  end
  local Forms = optional("src.core.game4.Forms")
  if not Forms or Forms.valid(number, form) ~= form then return base end
  local index = Forms.index(number, form)
  local def = base
  if number == 172 and form == 1 then
    -- Spiky-eared Pichu shares the base record, but Game4 Evolution.target
    -- excludes this form before reading the species evolution table.
    def = setmetatable({ evolutions = {} }, { __index = base })
  elseif index ~= number or number == 351 then
    def = self.buildForm(species, number, form, index)
    -- Battle.Data.mon uses the original species for capture rate and EXP.
    def.catchRate, def.baseExp = base.catchRate, base.baseExp
  end
  cached = cached or {}
  cached[form], self.formRows[number] = def, cached
  return def
end

function DS:research(number, row, form, index)
  local banks = self.four and { kind = 816, height = 815, weight = 813,
    text = self.game.cart.version=="soulsilver" and 804 or 803 }
    or { kind = 260, height = 245, weight = 268, text = self.game.cart.version=="white" and 235 or 236 }
  local function clean(bank)
    if self.generation==5 and form and form>0 and (bank==banks.height or bank==banks.weight) then
      local info=optional("src.core.game5.menu.DexInfo")
      local at=info and info.metric and info.metric(self.game,number,form)
      local value=at and self:text(bank,at)
      if value and not value:find("?",1,true) then return value end
    end
    local value = self:text(bank, number)
    return value and value:gsub("%s+", " "):gsub("^ ", "") or nil
  end
  local build = {
    dexEntry = function()
      local kind = clean(banks.kind)
      return { dex = number, kind = kind and kind:gsub(" Pok.+mon$", ""), heightText = clean(banks.height),
        weightText = clean(banks.weight), text = clean(banks.text) }
    end,
    tmhm = function()
      if self.generation==5 then
        local out,cart={},self.game.cart
        -- TM93–95 follow the other key items in the bag. Show them
        -- before the six HMs and use the game's own compatibility bits.
        local function machines(first,last)
          for item=first,last do
            if self.inventory.learns(cart,number,item) then
              local move=self.inventory.info(cart,item).machine
              out[#out+1]=self.records.name(self.game,"move",move)
            end
          end
        end
        machines(328,419)
        machines(618,620)
        machines(420,425)
        return out
      end
      local out, record = {}, { species = number, form = form, moves = {} }
      for item = 328, 427 do
        if self.inventory.canTeach(self.game.cart, item, record) then
          local move = self.inventory.move(item)
          out[#out + 1] = self.records.name(self.game, "move", move)
        end
      end
      return out
    end,
    evolutions = function()
      self.readEvolutions = self.readEvolutions or assert(load(self.mod:read("adapters/ds/evolutions.lua"),
        "@kanto_gear/adapters/ds/evolutions.lua"))()
      return self.readEvolutions(self,number)
    end,
    learnset = function() return self:levelMoves(index or number,form) end,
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

-- Game5 Records reports base PP even when PP Ups are present.
local function unovaPP(self,moves,mon)
  local data=self.generation==5 and self.game.battle and self.game.battle.data
  if not (data and data.pp and mon and mon.moves) then return end
  for i,row in ipairs(moves or {}) do
    local move=mon.moves[i]
    if move and ((move.ppUps or 0)>0 or self.ppBattle) and move.id==self:number("move",row.id) then
      row.maxPp,row.ppUps=data:pp(move),move.ppUps
    end
  end
end

function DS:mon(native, row)
  unovaPP(self,row.moves,native)
  local mon = self.mons[native]
  if not mon then mon = {}; self.mons[native] = mon end
  local egg = row.isEgg == true
  local form = row.form or native.form
  local def = self:formData(row.species, form) or {}
  local types = def.types
  if self.four and not egg and native.species == 493 then
    local Forms = optional("src.core.game4.Forms")
    if Forms and Forms.plate then
      form = Forms.plate(self.game.cart, native.item)
      types = { self.records.types[form] }
    end
  end
  replace(mon, { species = row.species, speciesId = native.species or native.id, name = row.nickname or row.name or def.name,
    nickname = row.nickname, level = row.level, hp = row.hp, maxHp = row.maxHp, stats = row.stats, status = row.status,
    moves = row.moves, item = row.item, abilityId = row.ability, isEgg = egg, egg = egg or nil, native = native,
    shiny = row.shiny == true or native.shiny == true, types = types, gender = GENDERS[row.gender], form = form,
    ivs = spread(row.ivs), evs = spread(row.evs), friendship = row.friendship or native.friendship,
    ot = native.ot or self.save.player.name, otId = (native.otId or self.save.player.id or 0) % 65536 })
  local growth = row.experience
  mon.experience, mon.expProgress = growth and growth.now or 0, growth and growth.progress or 0
  if growth and growth.next then mon.expLow, mon.expHigh = growth.level, growth.next end
  if self.four and not egg then mon.pokerus = native.pokerus end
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
  local party, estimates = {}
  for slot, native in ipairs(player.party or {}) do
    if rows[slot] then
      local mon = self:mon(native, rows[slot])
      if mon.isEgg then
        estimates = estimates or {}
        mon.eggCycles, mon.hatchSteps = self:eggProgress(player, native, estimates)
      end
      party[#party + 1] = mon
    end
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

-- The host decides which forms are recorded, including the special
-- three-way encoding for Pichu. Never retain a previous slot's player.
function DS:dexReader()
  if not self.four then return end
  local p=self:player()
  if not p then return end
  local first = p.seenForms and p.seenForms["487"]
  local origin = p.caught and p.caught["487"] and first and first[1] == 1 or false
  if self.dexOwner~=p or self.dexOrigin~=origin then
    self.dexOrigin=origin
    self.dexOwner,self.dexBook,self.dexLooks=p,nil,{}
    local ok,book=pcall(function() return require("src.core.game4.dex.Data").new(self.game.cart,p) end)
    if ok then self.dexBook=book end
  end
  return self.dexBook
end

local SEASONS = { "SPRING", "SUMMER", "AUTUMN", "WINTER" }

-- The English BW form-name table ends before the new Unova variants.
local unovaAlternate = { [550]="Blue-Striped Form", [555]="Zen Mode", [648]="Pirouette Forme" }

local function unovaLooks(ds,species)
  local p=ds:player()
  local id=p and ds:number("species",species)
  local key=tostring(id)
  if not id or not (p.seen and p.seen[key] or p.caught and p.caught[key]) then return end
  local forms=optional("src.core.game5.menu.DexForms")
  local info=optional("src.core.game5.menu.DexInfo")
  if not (forms and forms.entries and info and info.metric) then return end
  if ds.dexOwner~=p then ds.dexOwner,ds.dexLooks=p,{} end
  local shown=p.dexShown and p.dexShown[key]
  local plain=p.seenForms and p.seenForms[key]
  local shiny=p.seenShinyForms and p.seenShinyForms[key]
  local looks=p.seenLooks and p.seenLooks[key]
  local cached=ds.dexLooks[id]
  if cached and cached.plain==plain and cached.shiny==shiny and cached.looks==looks
      and cached.form==(shown and shown.form) and cached.look==(shown and shown.look) then return cached.rows end
  local entries,first=forms.entries(ds.game,id)
  local rows={}
  -- Start with the host's displayed look without changing the saved preference.
  for i=1,#entries do
    local e=entries[(first+i-2)%#entries+1]
    local label
    if e.kind=="form" then
      label=ds:text(244,info.metric(ds.game,id,e.form))
      if id==585 or id==586 then label=SEASONS[e.form+1]
      elseif id==201 then label=e.form==26 and "!" or e.form==27 and "?" or string.char(65+e.form) end
      if not label and e.form==1 then label=unovaAlternate[id] end
      if not label or label=="One form" then label=species.." "..(e.form+1) end
    elseif e.kind=="gender" then label=ds:text(234,114+e.gender) end
    rows[i]={species=species,form=e.form,gender=e.gender==1 and "F" or "M",shiny=e.shiny,
      label=(e.shiny and "* " or "")..(label or ds:text(70,id) or species)}
  end
  if #rows==0 then return end
  ds.dexLooks[id]={rows=rows,plain=plain,shiny=shiny,looks=looks,form=shown and shown.form,look=shown and shown.look}
  return rows
end

function DS:dexForms(species)
  if self.generation==5 then return unovaLooks(self,species) end
  local book=self:dexReader()
  local id=book and self:number("species",species)
  if not id or not book:seen(id) then return end
  local p,key=self.dexOwner,tostring(id)
  local forms=p.seenForms and p.seenForms[key]
  local sexes=p.seenGenders and p.seenGenders[key]
  local n,g=forms and #forms or 0,sexes and #sexes or 0
  local cached=self.dexLooks[id]
  if cached and cached.forms==forms and cached.sexes==sexes and cached.n==n and cached.g==g then return cached.rows end
  local rows={}
  for _,entry in ipairs(book:forms(id)) do
    local label=self:text(802,entry.name)
    if id==201 then
      label=entry.form==26 and "!" or entry.form==27 and "?" or string.char(65+entry.form)
    elseif entry.name==159 then label=self.data.pokemon[species].name end
    rows[#rows+1]={species=species,form=entry.form,gender=entry.female and "F" or "M",
      label=label or species,spinda=id==327 and p.spinda or nil}
  end
  if #rows==0 then return end
  self.dexLooks[id]={n=n,g=g,forms=forms,sexes=sexes,rows=rows}
  return rows
end

-- The native type lists only contain base forms. Keep its exact order
-- and all other filters, substituting a single matching recorded form.
local changingTypes = { [351]=true, [413]=true, [492]=true }
function DS:dexMatches(national, query, numbered)
  if self.generation==5 then
    local search=self:unovaSearch()
    if not search then return {} end
    local regional={}
    for id in pairs(numbered) do regional[#regional+1]=id end
    local ctx={player=self:player(),cart=self.game.cart,battle=self.game.battle,
      regional=regional,national=national,dex={filters=query},dexOrders=self.dexOrders}
    -- Search.find also returns a scan length. Gear's second return value
    -- is a form override table, so return just the ordered species.
    local ids=search.find(ctx)
    self.dexOrders=ctx.dexOrders
    return ids
  end
  local book = self:dexReader()
  local found = book:search(national, query)
  if query.type1 == 17 and query.type2 == 17 then return found end
  local function matches(kind, def)
    if kind == 17 then return true end
    -- The search keypad omits the unused type between Steel and Fire.
    local name = self.records.types[kind >= 9 and kind + 1 or kind]
    return name == def.type1 or name == def.type2
  end
  local retained, choices = {}, {}
  for _, id in ipairs(found) do retained[id] = true end
  local criteria = {}
  for k,v in pairs(query) do criteria[k] = v end
  criteria.type1, criteria.type2 = 17, 17
  local out = {}
  for _, id in ipairs(book:search(national, criteria)) do
    local entry = numbered[id]
    if changingTypes[id] then
      if entry and entry.caught then
        for index, look in ipairs(self:dexForms(entry.species) or {}) do
          local def = self:formData(entry.species, look.form)
          if def and matches(query.type1, def) and matches(query.type2, def) then
            choices[id] = { look = look, matchIndex = index }
            out[#out + 1] = id
            break
          end
        end
      end
    elseif retained[id] then out[#out + 1] = id end
  end
  return out, choices
end

-- Use the host audio mixer so mute, SFX gain and replacement cries
-- apply just as in the game's Pokédex. Never trigger a recorded Chatot.
function DS:canPlayCry(id)
  local audio=self.game.audio
  return audio and audio.archive and audio.cry and audio.cryPlaying
    and id and id>0 and id<=(audio.maxSpecies or 493) or false
end

function DS:dexCry(id)
  if not self:canPlayCry(id) then return end
  local audio=self.game.audio
  local voice={id=id,audio=audio}
  local ok,bytes=pcall(function() return require("src.mods.DSAudio").cry(audio,id) end)
  if ok and type(bytes)=="string" and #bytes>=16 then voice.bytes=bytes end
  function voice:playing()
    if not self.source or self.source~=audio.lastCry then return false end
    -- At fast-forward the host's game-time wait can expire before
    -- the sound device finishes. Do not start a second overlapping cry.
    if audio:cryPlaying() then return true end
    local ok,playing=pcall(self.source.isPlaying,self.source)
    return ok and playing or false
  end
  function voice:play()
    if self:playing() then return end
    local called,started=pcall(audio.cry,audio,id,"plain")
    self.source=called and started and audio.lastCry or nil
    self.failed=not self.source
  end
  function voice:wave()
    local bytes=self.bytes
    if not bytes or not self:playing() then return end
    local out={}
    local at=math.floor(self.source:tell("seconds")/math.max(.001,self.source:getDuration("seconds"))*#bytes)
    for i=0,15 do
      local sample=bytes:byte(at+1+i*3) or 0
      out[i]=math.floor((sample>=128 and sample-256 or sample)*.46)
    end
    return out
  end
  return voice
end

-- Draw a detached DS page only when its selection changes.
local function paintDex(view,draw)
  local G=love.graphics
  G.push("all")
  local ok,err=pcall(function()
    G.reset()
    G.setCanvas(view.image)
    G.clear(0,0,0,0)
    draw(view,view.kit and view:kit())
  end)
  G.pop()
  if not ok then error(err) end
end

function DS:unovaSearch()
  local p=self.generation==5 and self:player()
  if not p or not p.dexUpgrade then return end
  if self.searchModule==nil then
    self.searchModule=optional("src.core.game5.menu.DexSearch") or false
  end
  return self.searchModule
end

local function unovaEditor(ds,criteria)
  local search=ds:unovaSearch()
  if not search then return end
  local g=ds.game
  local view={player=ds:player(),cart=g.cart,font=g.font,text=g.text,time=0,
    audio={effect=function() end},want={order=0}}
  for k,v in pairs(criteria or {}) do view.want[k]=v end
  search.open(view,view.want)
  search.enter(view)
  view.time=0.3
  function view:scrollable()
    local list=self.dex.list
    return list and list.kind.count>list.kind.shown
  end
  view.image=love.graphics.newCanvas(256,192,{dpiscale=1})
  view.image:setFilter("nearest","nearest")
  function view:input(x,y)
    if x then
      if self.dex.page=="main" then
        if y>=168 and x>=208 then return "cancel" end
        if y>=144 and y<168 and x>=113 then return "apply" end
      end
      search.tap(self,x,y)
      search.lift(self)
      -- Finish the native button flash before the next Gear touch.
      self.time=self.time+0.3
      search.update(self)
    end
    paintDex(self,search.draw)
  end
  view:input()
  return view
end

-- Run only the native criteria editor. Gear owns the result grid and profile
-- navigation, so the real Dex, its resume position and the field stay untouched.
function DS:dexSearch(criteria)
  if self.generation==5 then return unovaEditor(self,criteria) end
  local Search=require("src.core.game4.dex.Search")
  local book=self:dexReader()
  if not book then return end
  local function noop() end
  local view=setmetatable({cart=self.game.cart,player=self:player(),data=book,tick=0,
    bars={},effect=noop,light=noop,missed=noop,fade=noop,wait=noop,
    image=love.graphics.newCanvas(256,192,{dpiscale=1})},require("src.core.game4.Dex"))
  view.image:setFilter("nearest","nearest")
  function view:bar(name,to) self.bars[name]={row=to,to=to} end
  function view:poll() return coroutine.yield() end
  -- One stylus sample per Gear tap, including the native slider tracks.
  view.stylus={held=function(t) local x=t.x;t.x=nil;return x,t.y end}
  local editor=coroutine.create(function()
    view.want=require("src.core.game4.dex.Data").criteria()
    for k,v in pairs(criteria or {}) do view.want[k]=v end
    Search.menu(view,0)
  end)
  function view:input(x,y)
    if x and self.notice==0 and y>=164 and y<=187 then
      if x>=92 and x<=163 then return "apply" end
      if x>=180 and x<=251 then return "cancel" end
    end
    -- Only a track needs a held sample. The arrows already step on press.
    self.stylus.x,self.stylus.y=x and x>=26 and x<230 and x or nil,y
    local ok,err=coroutine.resume(editor,nil,x,y)
    if not ok then error(err) end
    paintDex(self,function(panel,kit)
      panel.show.lower(panel,kit)
      panel.show.buttons(panel,kit)
    end)
  end
  view:input()
  return view
end

function DS:unovaArea()
  if self.generation~=5 then return end
  return optional("src.core.game5.menu.DexArea")
end

-- Keep the cartridge encounter masks separate from the filtered copy
-- rendered on the companion. Rebuild only when opening or changing season.
function DS:unovaAreaRows(source,season,known)
  local town=optional("src.core.game5.menu.TownMap")
  local g=self.game
  local places,rows={},{}
  local current=source[season]
  for i,place in ipairs(town.places(g.cart)) do
    places[i]=0
    local mask=current.known and current.places[i]
    if mask and mask~=0 and not town.hidden(g.player,place) then
      local map=self.lifecycle.mapId(g,g.field:mapName(place.zone))
      if map and known(map) then
        places[i]=mask
        rows[#rows+1]={place=place,name=town.name(g,place),map=map}
      end
    end
  end
  return rows,{known=#rows>0,places=places}
end

local function unovaAreaView(ds,id,known)
  local area=ds:unovaArea()
  local detail=optional("src.core.game5.menu.DexDetail")
  if not area or not detail then return end
  local g=ds.game
  local source=area.read(g.cart,id)
  local view={player=ds:player(),species=id,season=g.season or g.player.season or 1,seasonal=source.seasonal}
  local ctx={cart=g.cart,player=view.player,text=g.text,font=g.font,time=0}
  local art=detail.art(ctx)
  local state={since=-32/60,area={seasonal=source.seasonal}}
  function view:select(key,point)
    if not key or key=="l" or key=="r" then
      if key then self.season=(self.season-1+(key=="r" and 1 or -1))%4+1 end
      state.season=self.season
      self.rows,state.area[self.season]=ds:unovaAreaRows(source,self.season,known)
      self.at=1
    elseif key=="place" and point then
      local nearest,dist,places=nil,12^2,{}
      for i,r in ipairs(self.rows) do
        local place=r.place
        places[i]=place
        local d=(place.x-point.x)^2+(place.y-point.y)^2
        if d<dist then nearest,dist=i,d end
      end
      if not nearest then
        local hit=optional("src.core.game5.menu.TownMap").under(
          {places=places,zoom=1,x=0,y=0,cx=point.x,cy=point.y},self.player)
        for i,place in ipairs(places) do if place==hit then nearest=i break end end
      end
      if not nearest then return end
      self.at=nearest
    elseif key=="up" then self.at=math.max(1,self.at-1)
    elseif key=="down" then self.at=math.max(1,math.min(#self.rows,self.at+1)) end
    local row=self.rows[self.at]
    state.map=row and {place=row.place,cx=row.place.x,cy=row.place.y,since=-1} or nil
    paintDex(self,function()
      area.ground(ctx,state,art,false)
      area.draw(ctx,state,art,false)
    end)
  end
  view.image=love.graphics.newCanvas(256,168,{dpiscale=1})
  view.image:setFilter("nearest","nearest")
  view:select()
  return view
end

function DS:dexArea(id,known)
  if self.generation==5 then return unovaAreaView(self,id,known) end
  local Area=require("src.core.game4.dex.Area")
  local book=self:dexReader()
  if not book then return end
  local mapId=self.ids.map
  local data=setmetatable({},{__index=book})
  function data:areas(species,time,region)
    local list={}
    for _,row in ipairs(book:areas(species,time,region)) do
      if known(mapId(row.map)) then list[#list+1]=row end
    end
    return list
  end
  local function noop() end
  local view=setmetatable({cart=self.game.cart,player=self:player(),species=id,tick=0,
    data=data,wait=noop,effect=noop},require("src.core.game4.Dex"))
  Area.setup(view)
  if view.area.home==1 then Area.input(view,"r") end
  for i=1,({MORN=0,DAY=1,NITE=2})[self:encounterPeriod()] do Area.input(view,"z") end
  view.image=love.graphics.newCanvas(256,192,{dpiscale=1})
  view.image:setFilter("nearest","nearest")
  function view:select(key)
    if key then Area.input(self,key) end
    -- Freeze both blinking phases together for a static, readable map.
    local a=self.area
    a.blink,a.phase=15,0
    for _,mark in ipairs(a.marks) do mark.timed=true end
    paintDex(self,function(panel,kit)
      Area.page.upper(panel,kit)
      -- A short route may be completely covered by the player sprite.
      if a.home==a.region and a.inside then
        local G=love.graphics
        G.setLineStyle("rough")
        G.setLineWidth(2)
        G.setColor(1,.82,.16,1)
        G.rectangle("line",a.x-9,a.y-11,18,22)
      end
    end)
  end
  view:select()
  return view
end

-- BW supplies form measurements but no trainer comparison table.
-- Compare the exact displayed Dex values with a non-egg party member.
function DS:unovaMeasure(mon)
  if not mon or mon.isEgg or not mon.species then return end
  local def=self:formData(mon.species,mon.form)
  local entry=def and def.dexEntry
  if not entry or not entry.heightText or not entry.weightText then return end
  local feet,inches=entry.heightText:match("^(%d+)'(%d+)")
  local pounds=tonumber(entry.weightText:match("^([%d.]+)"))
  if not feet or not pounds then return end
  return {species=mon.species,name=mon.name or def.name,look=mon,form=mon.form,seen=true,caught=true,
    height=tonumber(feet)*12+tonumber(inches),weight=pounds,
    heightText=entry.heightText,weightText=entry.weightText}
end

function DS:canCompareSize(look)
  if not self:unovaMeasure(look) then return false end
  for _,mon in ipairs(self.save.party) do
    if self:unovaMeasure(mon) then return true end
  end
  return false
end

local function unovaSize(ds,id,look)
  local p=ds:player()
  if not (p and p.caught and p.caught[tostring(id)]) then return end
  local subject=ds:unovaMeasure(look)
  if not subject then return end
  local view={player=p,species=id,subject=subject,team={},at=1}
  for _,mon in ipairs(ds.save.party) do
    local row=ds:unovaMeasure(mon)
    if row then view.team[#view.team+1]=row end
  end
  if #view.team==0 then return end
  function view:start(weigh) self.weigh=weigh end
  function view:current(selected)
    if selected~=look then return false end
    local i=0
    for _,mon in ipairs(ds.save.party) do
      if not mon.isEgg then
        i=i+1
        if not self.team[i] or self.team[i].look~=mon or self.team[i].form~=mon.form then return false end
      end
    end
    return i==#self.team
  end
  return view
end

-- A detached Dex view uses the original scale and balance tables.
-- Do not open a native menu or touch the player's Dex resume position.
function DS:dexSize(id, look)
  if self.generation==5 then return unovaSize(self,id,look) end
  local Dex=require("src.core.game4.Dex")
  local Size=require("src.core.game4.dex.Size")
  local book=self:dexReader()
  if not book or not book:caught(id) then return end
  local p=self:player()
  local source=p
  if id==487 and look then
    -- Give Size the chosen Giratina measurements without reordering the save.
    source=setmetatable({seenForms={["487"]={look.form}}},{__index=p})
  end
  local view=setmetatable({cart=self.game.cart,player=p,species=id,tick=0,
    data=require("src.core.game4.dex.Data").new(self.game.cart,source)},Dex)
  if look then view.data.first=function() return look.form,look.gender=="F" end end
  local G=love.graphics
  view.image=G.newCanvas(256,192,{dpiscale=1})
  view.image:setFilter("nearest","nearest")
  function view:paint()
    paintDex(self,self.weigh and Size.page.lower or Size.page.upper)
  end
  function view:start(weigh)
    self.weigh,self.tick,self.since=weigh,0,love.timer.getTime()
    Size.setup(self)
    self:paint()
  end
  function view:update(now,motion)
    if not self.weigh or coroutine.status(self.scales.flow)=="dead" then return end
    local endTick=motion and math.floor((now-self.since)*60) or 300
    if endTick<=self.tick then return end
    while self.tick<endTick and coroutine.status(self.scales.flow)=="suspended" do
      Size.input(self)
      self.tick=self.tick+1
    end
    self:paint()
    return true
  end
  view:start(false)
  return view
end

-- Keep species IDs national for sprites, moves and encounters. Only the
-- index and its progress counters follow the ROM's regional ordering.
function DS:unovaNumbers()
  if self.generation~=5 then return end
  if self.unova==nil then
    local ok,numbers=pcall(function()
      local species=assert(optional("src.core.game5.Species"))
      local out={}
      for number=1,649 do
        local dex=species.unova(self.game.cart,number)
        -- Victini is #000. Only 999 means outside the regional Dex.
        if dex~=999 then out[number]=dex end
      end
      return out
    end)
    self.unova=ok and numbers or false
  end
  return self.unova or nil
end

function DS:johtoNumbers()
  if not self.four then return end
  if self.johto==nil then
    local ok, numbers=pcall(function()
      local data=assert(self:dexReader())
      local out={}
      for number=1,493 do
        local dex=data:number(false,number)
        if dex>0 then out[number]=dex end
      end
      return out
    end)
    self.johto=ok and numbers or false
  end
  return self.johto or nil
end

function DS:refreshDex(player)
  if self.generation==5 then
    -- White Forest can change without a season change or a new catch.
    local city=player.services and player.services.city
    local residents={}
    if city and city.forest then
      for i,row in ipairs(city.residents) do residents[i]=row.id end
    end
    local key=table.concat(residents,",")
    if self.forestKey~=key then
      self.forestKey=key
      self.dexRevision=(self.dexRevision or 0)+1
    end
  elseif self.four then
    -- A new cloak or Sky Forme does not change the species count.
    local forms = player.seenForms or {}
    local coats, sky = #(forms["413"] or {}), #(forms["492"] or {})
    if coats ~= self.coatsSeen or sky ~= self.skySeen then
      self.coatsSeen, self.skySeen = coats, sky
      self.dexRevision = (self.dexRevision or 0) + 1
    end
  end
  for _, name in ipairs({ "seen", "caught" }) do
    local out = self.save.pokedex[name]
    for key, known in pairs(player[name] or {}) do
      local number = known and tonumber(key)
      local id = number and self.records.name(self.game, "species", number)
      if id and not out[id] then
        out[id], self.save.pokedex.seen[id] = true, true
        self.dexRevision=(self.dexRevision or 0)+1
      end
    end
  end
end

-- The Day-Care shares the route's ROM section, so its label comes from
-- Gear. Refresh both references in place when the user changes language.
function DS:refreshLocationNames()
  local id = "ROUTE_34_DAYCARE"
  if self.four and self.locations[id] then
    local name = self:mapName(id)
    self.locations[id].name, self.data.maps[id].name = name, name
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

-- Game4 draws its cave light from weather and FLAG_SYS_FLASH. A
-- detached preview must not inherit the light from another cave.
function DS:darkCave(id)
  if self.generation==5 then
    local game,dark=self.game,self.unovaDark
    local player=game.player
    if not (player and game.field and dark and dark.uses and dark.lit) then return false end
    local map=player.map
    if id then map=self.lifecycle and self.lifecycle.mapNumber(game,id) end
    if not map then return false end
    if map==player.map then return not dark.lit(player) and dark.uses(game.field,player) end
    return dark.uses(game.field,{map=map})
  end
  local world = self.four and self.game.world
  local p = world and self.game.player
  if not p or not world.weather then return false end
  local map = p.map
  if id then map = self.ids.mapNumber(id) end
  if not map then return false end
  local kind = world:weather(map)
  return (kind == 11 or kind == 12) and not (map == p.map and p.flags and p.flags["2419"])
end

-- A completed pose can keep a collected White Forest ball visible
-- even after the field has removed it from collision and interaction.
function DS:hideForestFinds(player)
  local pose=self.game.field and self.game.field.animation
  if not pose or pose.map~="zone:424" or not pose.commit or self.game.script then return end
  local city=player.services and player.services.city
  if not city or not city.forest or not city.finds then return end
  for _,actor in ipairs(pose.list or {}) do
    if actor.model==110 and type(actor.id)=="number" and not actor.hidden then
      local slot=actor.id-0x9f
      if city.finds[slot] and player.flags[0xa9f+slot] then actor.hidden=true end
    end
  end
end

function DS:refreshPosition()
  local position = self:current()
  if not position then return end
  if not self.origin or self.origin.mapId ~= position.mapId then
    self:overview(true)
    position = self:current() or position
  end
  self:location(position.mapId)
  if not self.visited[position.mapId] then
    self.visited[position.mapId] = true
    self.dexRevision=(self.dexRevision or 0)+1
  end
  self.world.map.id, self.save.player.map = position.mapId, position.mapId
  self.world.dark = self:darkCave()
  local walker = self.world.player
  walker.cellX, walker.cellY, walker.facing = position.x, position.y, position.facing
end

-- 0.4.23 also passes field.Show to Scene as a doorway transition.
-- Its camera is zoom data, whereas Threshold supplies camera() and rest().
-- Guard only this game's scene and leave real transitions untouched.
local function guardZoom(scene)
  if not scene or not scene.draw or scene.gearZoomGuard then return end
  local draw = scene.draw
  scene.draw = function(owner, ...)
    local m = owner.passage
    if m and m.card and type(m.camera) == "table" and not m.rest then owner.passage = nil end
    return draw(owner, ...)
  end
  scene.gearZoomGuard = true
end

-- Recomp 0.4.35 renders the ownerless cliff north of Route 10 with
-- the route's bank, which lacks house models 5 and 6. Keep the cliff,
-- seasonal textures and valid props. Only retry this particular failure.
function DS:guardRouteTen()
  local field=self.game.field
  if not field or not field.view or field.gearRouteTen then return end
  local view=field.view
  field.view=function(f,...)
    local scene=view(f,...)
    if not scene or not scene.block or scene.gearRouteTen then return scene end
    local block=scene.block
    scene.block=function(owner,index,zone,p)
      if index~=254 or not zone or zone.id~=355 or zone.area~=54 or not owner.banks then
        return block(owner,index,zone,p)
      end
      local ok,result=pcall(block,owner,index,zone,p)
      if ok then return result end
      if not tostring(result):find("Unknown Black building",1,true) then error(result,0) end
      local area=zone.area+owner.season-1
      local prop=owner.banks[area]
      if not prop then error(result,0) end
      -- A private lookup for this build leaves the shared bank intact.
      local banks=setmetatable({}, {__index=owner.banks})
      banks[area]=function(id)
        if id~=5 and id~=6 then return prop(id) end
        local found,entry=pcall(prop,id)
        if found then return entry end
        if not tostring(entry):find("Unknown Black building",1,true) then error(entry,0) end
      end
      return block(setmetatable({banks=banks},{__index=owner}),index,zone,p)
    end
    scene.gearRouteTen=true
    return scene
  end
  field.gearRouteTen=true
end

function DS:refresh(all)
  if self.four then guardZoom(self.game.scene) end
  if self.generation==5 then self:guardRouteTen() end
  local player = self:player()
  if not player then return false end
  local now = love.timer.getTime()
  local save = self.save
  if self.bound ~= player then
    self.bound, self.origin, self.markers, all = player, nil, nil, true
    self.partySelection = nil
    clear(self.readings)
    clear(self.visited); clear(save.pokedex.seen); clear(save.pokedex.owned)
  end
  save.player.name, save.player.id = player.name, player.trainerId
  save.player.trainerId, save.player.gender = player.trainerId, player.gender
  save.money, save.playTime = player.money, player.playtime
  local city=self.generation==5 and player.services and player.services.city
  if city and city.day~=self.cityDay then
    self.cityDay=city.day
    local id=city.forest and "ZONE_424" or "ZONE_0"
    if self.readings[id] or not city.forest and self.readings.ZONE_5 then
      self.readings[id]=nil
      if not city.forest then self.readings.ZONE_5=nil end
      self.progressKey=(self.progressKey or 0)+1
      if self.origin and self.origin.mapId==id then self.origin=nil end
    end
  end
  self:refreshPosition()
  if all or not self.nextParty or now >= self.nextParty then
    self.nextParty = now + 0.25
    self:refreshParty(player)
    if self.four then
      self:updateOfferProgress(player)
      self:refreshSafari(player)
    else
      self:rememberCareMoves(player)
      if player.map=="zone:424" then self:hideForestFinds(player) end
    end
  end
  if all or not self.nextBag or now >= self.nextBag then
    self.nextBag = now + 1
    self:refreshBag(player)
    self:refreshDex(player)
  end
  return true
end

-- The ROM section is shared with the host town. Only the local title
-- identifies the service, so distant destinations keep their town names.
function DS:buildingLabel(id)
  if not self.four or type(id) ~= "string" then return end
  if id:match("_POKECENTER_%dF$") or id:match("_POKECENTER_B%dF$") then
    return self.translate("POKEMON CENTER")
  end
  if id:match("_POKEMART$") then return self.translate("POKE MART") end
  if id:match("_GYM$") or id:match("_GYM_ENTRANCE$") or id:match("_GYM_ROOM_%d+$")
      or id:match("_GYM_LEADER_ROOM$") then return self.translate("GYM") end
  if id:find("_DEPARTMENT_STORE_", 1, true) then return self.translate("DEPARTMENT STORE") end
end

-- Restrict building shortcuts to fixed entrances on an outdoor map.
-- The host reports world coordinates even when the overview is cropped.
function DS:buildingDoors(view, x0, y0, world, number)
  if not self.four then return end
  if not world then world, number = self.game.world, self.game.player and self.game.player.map end
  local map = number and self.maps and self.maps.all[number]
  if not map or (map.kind ~= 1 and map.kind ~= 2) or self.ids.map(number) ~= view.mapId then return end
  local doors = {}
  for _, w in ipairs(world:warps(number)) do
    local x, y = w.x - x0, w.z - y0
    local dest = self.maps.all[w.map]
    if dest and dest.kind == 4 and w.anchor and w.anchor >= 0 and w.anchor < 255
        and x >= 0 and x < view.width and y >= 0 and y < view.height
        and view.rows[y + 1]:sub(x + 1, x + 1) == "+" then
      doors[#doors + 1] = {x=x, y=y, destMap=self.ids.map(w.map), destWarp=w.anchor}
    end
  end
  if #doors > 0 then return { outdoor=true, warps=doors } end
end

-- Only directional exits require another step after reaching the warp.
-- A travel preview supplies its own world and map to avoid touching live state.
function DS:markExits(view, x0, y0, world, number)
  if not self.four then return end
  if not world then world, number = self.game.world, self.game.player and self.game.player.map end
  if not number or not world or not world.leadsOut or self.ids.map(number) ~= view.mapId then return end
  for _, marker in ipairs(view.markers) do
    if marker.kind == "warp" then
      local active, dir = world:leadsOut(number, marker.x+x0, marker.y+y0)
      if active and dir then
        marker.exit = dir
      elseif active and world.tile then
        -- Game4 uses 106 for Center stairs and 107 for escalators with a
        -- side landing. Doors, lifts and panels also activate on arrival.
        local kind = (world:tile(number, marker.x+x0, marker.y+y0) or 0) % 256
        if kind == 106 or kind == 107 then
          marker.escalator = true
          -- The second half of the stair sprite is on the blocked side.
          local row = view.rows[marker.y+1]
          local sides = marker.x > 0 and row:sub(marker.x, marker.x+2)
          if sides == ".+ " then marker.stairSide = 1
          elseif sides == " +." then marker.stairSide = -1 end
        end
      end
    end
  end
end

-- Field:tile treats even rail=false as a rail. Do not inherit the
-- current street's rail or deck when sampling a different zone.
function DS:unovaProbe(map)
  local p=self.game.player
  if not map or map==p.map then return p end
  local probe={}
  for k,v in pairs(p) do probe[k]=v end
  probe.map,probe.rail,probe.upper,probe.liftHeight=map,nil,nil,nil
  return probe
end

-- One Victory Road doorway lies outside the sampled rail. The host
-- puts its pin on the landing, directly under the player. Place it one
-- square toward the doorway and keep the real rail target for movement.
local function outsideRailDoor(ds,p,w)
  local rails,field=ds.unovaRails,ds.game.field
  local landing=rails.landing and rails.landing(field,p,p.map,w)
  if not landing then return end
  local x,y=rails.spot(field,p,landing.x,landing.y,landing.rail)
  if not x then return end
  local dx=w.dir=="right" and -1 or w.dir=="left" and 1 or 0
  local dy=w.dir=="down" and -1 or w.dir=="up" and 1 or 0
  return x+dx,y+dy,x,y
end

function DS:railDoorSpot(p,w,x,y)
  local px,py=self.unovaRails.spot(self.game.field,p,x,y,w.rail)
  if px then return px,py end
  return outsideRailDoor(self,p,w)
end

local function alignRailDoors(ds,view,x0,y0)
  local field,p=ds.game.field,ds.game.player
  if not (p and p.rail and ds.unovaRails and ds.unovaRails.spot) then return end
  local zone=field:zone(p.map)
  for i=0,zone.warpCount-1 do
    local w=zone.warps[i]
    if w.rail then
      local x,y,ox,oy=ds:railDoorSpot(p,w,w.x+math.floor(w.width/2),w.y+math.floor(w.height/2))
      if ox and x>=x0 and y>=y0 and x<x0+view.width and y<y0+view.height then
        for _,m in ipairs(view.markers) do
          if m.kind=="warp" and m.x==ox-x0 and m.y==oy-y0 then m.x,m.y=x-x0,y-y0 end
        end
      end
    end
  end
end

-- A native warp marker describes just one corner. Keep one icon near
-- the middle but let every active tile of the entrance open its room.
-- Query the host for the landing so that closed and moved doors agree
-- with the current story state and the edition's gate destinations.
function DS:unovaDoors(v,p,zone)
  local field,view=self.game.field,v.overview
  local placed=p.services and p.services.warps and p.services.warps[p.map]
  local opening=zone.id==194 and optional("src.core.game5.script.Opening")
  local grid=p
  if p.rail then
    grid={}
    for k,value in pairs(p) do grid[k]=value end
    grid.rail=nil
  end
  for i=0,zone.warpCount-1 do
    local w=opening and opening.warp(p,zone,i) or zone.warps[i]
    local pos=placed and placed[i] or w
    local marker,best
    for dy=0,w.height-1 do
      for dx=0,w.width-1 do
        local x,y=pos.x+dx,pos.y+dy
        local at=grid
        if w.rail then
          at=setmetatable({rail=w.rail,x=x,y=y+1,upper=false},{__index=p})
        end
        local to=field:tile(at,x,y,w.rail)
        if type(to)=="table" and to.map and to.map~=p.map and not to.seamless then
          if w.rail then x,y=self:railDoorSpot(at,w,x,y) end
          if x and x>=v.x0 and y>=v.y0 and x<v.x0+view.width and y<v.y0+view.height then
            x,y=x-v.x0,y-v.y0
            local key=y*view.width+x
            local id=self.lifecycle.mapId(self.game,to.map)
            if id and not v.cells[key] and (not marker or marker.to==id) then
              local distance=(dx-math.floor(w.width/2))^2+(dy-math.floor(w.height/2))^2
              marker=marker or {kind="warp",to=id}
              if not best or distance<best then marker.x,marker.y,best=x,y,distance end
              v.cells[key]=marker
            end
          end
        end
      end
    end
    if marker then
      v.markers[#v.markers+1]=marker
      if not v.focus and marker.to==v.from then v.focus={x=marker.x,y=marker.y} end
    end
  end
end

-- Game5 mapOverview marks only attribute 63 as water. Currents
-- appear as floor, and ponds and dive spots appear as walls. Resolve
-- these once for the live Explorer, leaving rail and underwater tiles alone.
function DS:unovaWater(view, x0, y0, map)
  local field, p = self.game.field, self.game.player
  if map and p and map~=p.map then
    if field:isRailMap(map) then return end
    p=self:unovaProbe(map)
    p.services={city=p.services and p.services.city}
  end
  if not (field and field.surface and p) or p.rail or p.services and p.services.dive then return end
  for y, row in ipairs(view.rows) do
    local changes
    for x = 1, #row do
      local cell = row:byte(x)
      if cell == 32 or cell == 46 then
        local attr, flags = field:surface(p, x0 + x - 1, y0 + y - 1)
        if flags and flags % 4 == 2 and (attr == 61 or attr == 67 or attr >= 148 and attr <= 151) then
          changes = changes or {}
          changes[x] = true
        end
      end
    end
    if changes then
      local function water(x) if changes[x] then return "~" end end
      view.rows[y] = row:gsub("()[ .]", water)
      if view.detailRows then view.detailRows[y] = view.detailRows[y]:gsub("()[ .]", water) end
    end
  end
end

-- Sunken Strength rocks disappear from actors(), but their entire
-- footprint is now walkable. Keep the cached base terrain untouched.
function DS:filledRocks(mapId)
  local p,field,origin=self.game.player,self.game.field,self.origin
  local objects=p.services and p.services.objects and p.services.objects[p.map]
  if not objects or not origin or mapId~=origin.mapId then return end
  local zone=field:zone(p.map)
  local rocks
  for id,change in pairs(objects) do
    local actor=change.sunk and zone and zone.actors and zone.actors[id]
    local size=actor and field.solids and field.solids[actor.model]
    if size and actor.script==10000 then
      rocks=rocks or {}
      rocks[#rocks+1]={kind="filled",x=change.x-origin.x,y=change.y-origin.y,
        width=size.width,depth=size.depth}
    end
  end
  return rocks
end

function DS:overview(markersOnly)
  local view, markers, x0, y0 = self:readMap()
  if not view then return nil end
  if self.generation == 5 and not markersOnly then self:unovaWater(view, x0, y0) end
  self.origin = { mapId = view.mapId, x = x0, y = y0 }
  self.markers = { mapId = view.mapId, rows = view.markers }
  view.buildings = self:buildingDoors(view, x0, y0)
  self:markExits(view, x0, y0)
  if self.generation==5 then alignRailDoors(self,view,x0,y0) end
  self:noteMarkers(view.mapId, markers)
  self:addSigns(view,x0,y0,view.markers)
  if self.generation==5 and (view.mapId=="ZONE_18" or view.mapId=="ZONE_194") then
    -- The overview lists the library stairs and cave entrance even
    -- while locked. The latter masks the interactive web at the door.
    local library=view.mapId=="ZONE_18"
    local x,y=library and 12 or 107,library and 9 or 339
    local variable,stage=library and 0x408a or 0x409a,library and 7 or 2
    local p=self.game.player
    local function opened() return ((p.vars or {})[variable] or 0)>=stage end
    local wasOpen=opened()
    if not wasOpen then
      for i=#view.markers,1,-1 do
        local m=view.markers[i]
        if m.kind=="warp" and m.x+x0==x and m.y+y0==y then table.remove(view.markers,i) end
      end
    end
    view.layoutChanged=function() return opened()~=wasOpen end
  elseif self.generation==5 and (view.mapId=="ZONE_0" or view.mapId=="ZONE_424") then
    local services=self.game.player.services
    local city=services and services.city
    if city then
      local day=city.day
      view.layoutChanged=function() return city.day~=day end
    end
  elseif self.generation==5 and view.mapId=="ZONE_278" then
    -- The next story trigger moves up the aisle before either battle
    -- counts as won. Drop the old pin as soon as the scene changes.
    local p=self.game.player
    local function stage() return p.vars and p.vars[0x40b6] or 0 end
    local current=stage()
    view.layoutChanged=function() return stage()~=current end
  elseif self.generation==5 and view.mapId=="ZONE_144" and self.game.field.room then
    -- Castle Rise replaces the Champion's hall without changing maps.
    -- The new staircase occupies cells that were walls in the old room.
    local field,p=self.game.field,self.game.player
    local room=field:room(p)
    if room~=617 then
      for i=#view.markers,1,-1 do
        local m=view.markers[i]
        if m.kind=="warp" and m.x+x0==14 and m.y+y0==0 then table.remove(view.markers,i) end
      end
    end
    view.layoutChanged=function() return p.map=="zone:144" and field:room(p)~=room end
  elseif self.generation==5 and view.mapId=="ZONE_97" then
    -- Several switches share coordinates but belong to different decks.
    local p=self.game.player
    local level=p.liftHeight
    view.layoutChanged=function() return p.liftHeight~=level end
  end
  -- Zone.arrange replaces every cell's covered table in a single pass.
  -- Re-read collision rows only on the next tap after a layout change.
  local p = self.four and self.game.player
  local zone = p and p.safari and optional("src.core.game4.safari.Zone")
  if zone and zone.map == p.map then
    local cell = self.game.world:cell(p.map,p.x,p.z)
    if cell then
      local covered = cell.covered
      function view.editableBlocks()
        local _, own = zone.places(p)
        return p == self.game.player and zone.active(p) and own
      end
      function view.refreshBlocks()
        if covered == cell.covered then return false end
        local fresh = self:readMap()
        if not fresh or fresh.mapId ~= view.mapId then return end
        view.rows, covered = fresh.rows, cell.covered
        return true
      end
    end
  end
  return view
end

-- Game5 stores hidden pickups in the sign table as well. Only expose
-- ordinary readable panels, and resolve moved panels at their live cell.
function DS:unovaSign(p,sign)
  if not sign or not sign.script or sign.script<=0 or sign.script>=8000
      or (sign.type~=0 and sign.type~=1) then return end
  local field=self.game.field
  local moved=p.services and p.services.signs and p.services.signs[p.map]
  local pos=moved and moved[sign.id] or sign
  local obj=field:objectAt(p,pos.x,pos.y,sign.rail)
  if not obj or obj.kind~="sign" or obj.id~=sign.id or obj.script~=sign.script then return end
  local x,y=pos.x,pos.y
  if sign.rail then
    if not self.unovaRails or not self.unovaRails.spot then return end
    x,y=self.unovaRails.spot(field,p,x,y,sign.rail)
  elseif field:tile(p,x,y)~="sign" then return end
  return x,y,obj
end

-- Each toy in N's room exposes the same interaction on multiple tiles.
-- Prefer a reachable edge for its pin, keeping every tile tappable.
local toyPins={[3]={9,4},[4]={2,9},[5]={7,9},[6]={12,2},[8]={11,16},[9]={16,11}}

function DS:addSigns(view,x0,y0,markers,map)
  if self.generation==5 and self.unovaRoute then
    local field,p=self.game.field,self:unovaProbe(map)
    local zone=field and field.zone and field:zone(p.map)
    local cannons=self.unovaCannons
    if cannons and p.map==cannons.map then
      for _,shot in ipairs(cannons.launches) do
        -- Leave the loading tile free for walking and scanning.
        markers[#markers+1]={kind="cannon",x=shot.stepX-x0,y=shot.stepY-y0,dir=shot.dir}
      end
    end
    -- The right lobby control is an invisible event actor. Expose it
    -- as a sign like the other panels, without a second person sprite.
    if p.map=="zone:98" and field.objectAt then
      local a=field:objectAt(p,9,3)
      if a and a.id==0 and a.model==0 and a.script==1 and not a.hidden then
        markers[#markers+1]={kind="sign",x=9-x0,y=3-y0,mapId=view.mapId,id=-1,script=1,lobbyPanel=true}
      end
    end
    local panels
    if p.map=="zone:97" and self.unovaLifts and self.unovaLifts.platforms then
      panels={}
      for _,deck in ipairs(self.unovaLifts.platforms(field,p)) do
        if deck.level==p.liftHeight then
          local line=panels[deck.y] or {}
          line[deck.x],line[deck.x+deck.width-1]=true,true
          panels[deck.y]=line
        end
      end
    end
    local boards={}
    local toys=p.map=="zone:274" and {} or nil
    local ice=p.map=="zone:203" and {} or nil
    for _,sign in ipairs(zone and zone.signs or {}) do
      local x,y=self:unovaSign(p,sign)
      if x and x>=x0 and y>=y0 and x<x0+view.width and y<y0+view.height
          and (not panels or panels[y] and panels[y][x]) then
        local marker={kind="sign",x=x-x0,y=y-y0,mapId=view.mapId,id=sign.id,script=sign.script}
        markers[#markers+1]=marker
        if toys and toyPins[sign.script] then
          local anchor=toyPins[sign.script]
          local old=toys[sign.script]
          if not old or x==anchor[1] and y==anchor[2] then
            if old then old.hitOnly=true end
            toys[sign.script]=marker
          else
            marker.hitOnly=true
          end
        end
        if ice and x>=12 and x<=14 and y>=11 and y<=13 then
          local cell=(y-11)*3+x-12
          if cell==4 or ice[cell] or sign.script~=1 or sign.rail then ice=nil
          else ice[cell]=marker end
        end
        -- Castelia boards span consecutive distances along the same
        -- rail. Keep all hit cells but draw one pin in the middle.
        if p.map=="zone:28" and sign.rail then
          local key=sign.rail..":"..sign.y..":"..sign.script
          local group=boards[key] or {}
          boards[key]=group
          group[sign.x]=marker
        end
      end
    end
    -- The Ice Rock has eight readable edges. Keep each live sign for
    -- direct taps and route the center through a real edge as well.
    if ice then
      local edge,dist
      for i=0,8 do
        if i~=4 then
          local m=ice[i]
          if not m then edge=nil;break end
          local d=math.abs(m.x+x0-p.x)+math.abs(m.y+y0-p.y)
          if not dist or d<dist then edge,dist=m,d end
        end
      end
      if edge then
        for _,m in pairs(ice) do m.hitOnly=true end
        markers[#markers+1]={kind="sign",iceRock=true,mapId=view.mapId,x=13-x0,y=12-y0,id=edge.id,script=edge.script}
      end
    end
    for _,group in pairs(boards) do
      for start in pairs(group) do
        if not group[start-1] and group[start+1] then
          local last=start+1
          while group[last+1] do last=last+1 end
          local center=math.floor((start+last)/2)
          for i=start,last do group[i].hitOnly=i~=center end
        end
      end
    end
    return
  end
  if self.four and self.game.events and self.game.events.mapData then
    -- Scenery accepts exact taps without a marker. Hidden pickups stay
    -- subject to the radar policy, even when their script IDs overlap.
    view.fieldEvents=nil
    for _,event in ipairs(self.game.events:mapData(map or self.game.player.map).background or {}) do
      local x,y=event.x-x0,event.z-y0
      if event.id>0 and event.id<8800 and x>=0 and y>=0 and x<view.width and y<view.height then
        if event.kind==1 then
          markers[#markers+1]={kind="sign",x=x,y=y,mapId=view.mapId,event=event}
        elseif event.kind==0 then
          view.fieldEvents=view.fieldEvents or {}
          view.fieldEvents[y*view.width+x]={kind="inspect",x=x,y=y,mapId=view.mapId,event=event}
        end
      end
    end
  end
end

-- Game5 WorldAPI reserves scripted world operations until stage 5.
-- Local exploration can still use the game's ordinary movement controls
-- in the playable gaps between Nuvema scenes.
function DS:openingField()
  local g=self.game
  local p=self.generation==5 and g and g.player
  return p and type(p.stage)=="number" and p.stage>=0 and p.stage<5
    and g.mode=="field" and g.background=="field" and not g.script and not g.pending
    and not g.motion and not g.route and not g.pendingTap and not g.cannonFlight
    and g.quickSaveAllowed and g:quickSaveAllowed() and self:player()==p
end

-- The DS hosts put only mods' screens on this stack. One of them pauses the
-- field and every native menu below it.
function DS:modScreen()
  local stack = self.game and self.game.stack
  return stack and stack:top()
end

function DS:busy()
  if self:modScreen() then return true, "mod" end
  local busy, why = self.mod.world:isBusy()
  if why=="script" and self:openingField() then return false end
  if why == "moving" then return false end
  return busy == true, why
end

-- A Frontier room occupies game.pc even while its child battle owns input.
-- Give the native BattleAPI the child as its action destination only while
-- that exact battle is in front. Keep its revision stream apart from field fights.
local frontierBase = 2^40
local function frontierApp(game)
  local app, b = game.pc, game.battle
  if b and b.frontier and app and app.state == "child" and app.child
      and app.child.battle == b and not app.child.over and app.action then return app end
end

function DS:frontierAPI()
  if not self.four or not self.game or not frontierApp(self.game) then return end
  if not self.roomAPI then
    local api = optional("src.battle.game4.BattleAPI")
    if not api or not api.new then return end
    local game = self.game
    local view = setmetatable({pc=false}, {__index=game})
    function view:action(key)
      local app = frontierApp(game)
      if app then return app:action(key) end
    end
    self.roomAPI = api.new(function() if frontierApp(game) then return view end end)
  end
  return self.roomAPI
end

-- The Vs. Recorder also fills game.battle, but the tape supplies the
-- commands. Keep its controls separate from a playable Frontier child.
function DS:replaying()
  if self.generation==5 then
    local b=self.game.mode=="battle" and self.game.battle
    return not not (b and b.tape and b.tape.playing)
  end
  local game = self.four and self.game
  local child = game and game.pc and game.pc.child
  return child and child.deck and game.battle and child.battle == game.battle or false
end

-- Recomp 0.4.35 validates active moves against base PP, even on submit.
-- Retry only the affected battle. Give the API a temporary lookup view,
-- leaving cached move definitions, PP and the game's own Data:pp intact.
local function withPPLimits(b,fn,api,...)
  local limits
  if b and b.move and b.data and b.data.pp then
    local allies=b.allies and #b.allies>0 and b.allies or {b.hero}
    for _,mon in ipairs(allies) do
      for _,move in ipairs(mon.moves or {}) do
        if (move.ppUps or 0)>0 and move.pp>b:move(move.id).pp then
          local max=b.data:pp(move)
          if move.pp>max then return nil,"invalid PP" end
          limits=limits or {}
          limits[move.id]=math.max(max,limits[move.id] or 0)
        end
      end
    end
  end
  if not limits then return fn(api,...) end
  local original,lookup=rawget(b,"move"),b.move
  b.move=function(owner,id)
    local def=lookup(owner,id)
    if limits[id] then return setmetatable({pp=limits[id]},{__index=def}) end
    return def
  end
  local ok,value,reason=pcall(fn,api,...)
  b.move=original
  if not ok then error(value,0) end
  return value,reason
end

function DS:sendBattleIntent(intent)
  local api=self.mod.battle
  if self.ppBattle and self.ppBattle==self:battleNative() then
    return withPPLimits(self.ppBattle,api.submit,api,intent)
  end
  return api:submit(intent)
end

function DS:battle()
  if not self:player() or self:replaying() then return nil end
  local room = self:frontierAPI()
  local api = room or self.mod.battle
  local ok,snapshot,reason
  if self.ppBattle and self.ppBattle==self:battleNative() then
    ok,snapshot=pcall(withPPLimits,self.ppBattle,api.snapshot,api)
  else
    self.ppBattle=nil
    ok,snapshot,reason=pcall(api.snapshot,api)
    if self.generation==5 and ok and not snapshot and reason=="battle snapshot unavailable" then
      local b=self:battleNative()
      ok,snapshot=pcall(withPPLimits,b,api.snapshot,api)
      if ok and snapshot then self.ppBattle=b end
    end
  end
  if ok and room and snapshot then
    snapshot.revision = frontierBase + snapshot.revision
    snapshot.canUseItem, snapshot.items = false, {}
  end
  if not ok or type(snapshot) ~= "table" then return nil end
  return snapshot
end

function DS:enemy(snapshot)
  snapshot = snapshot or self:battle()
  if snapshot and snapshot.double and snapshot.kind=="wild" then
    -- Count slots, even if both wild Pokémon have the same species.
    local first,second
    for _,row in ipairs(snapshot.battlers or {}) do
      if row.side=="enemy" and not row.absent then
        if row.id==1 then first=row elseif row.id==3 then second=row end
      end
    end
    if first and second then return first,second end
  end
  local enemy,native = snapshot and snapshot.enemy,self:battleNative()
  if enemy and enemy.shiny == nil and native and native.foe then enemy.shiny = native.foe.shiny == true end
  return enemy
end

function DS:battleNative()
  if not self:player() or self:replaying() then return nil end
  local game = self.game
  if self.four then return game.battle and not game.battle.evolution and game.battle or nil end
  return game.adopted and game.adopted.battle or nil
end

-- Only these Variable.power readers are deterministic and side-effect
-- free. Never dispatch a generic effect (Present can heal its target).
local userPower = { [99]=true, [169]=true, [190]=true }
local targetPower = { [171]=true, [196]=true, [217]=true, [219]=true,
  [221]=true, [237]=true, [245]=true }
local function variablePower(battle, source, policy, target)
  local effect = source.effect
  if effect == 121 or effect == 123 then
    if not policy.friendship then return end
  elseif targetPower[effect] then
    -- A double battle has no single target at move selection time.
    if not policy.enemy_details or not target and (battle.double or not battle.foe) then return end
    if effect == 219 and not (policy.enemy_genes and policy.genes) then return end
  elseif not userPower[effect] then return end
  local variable = optional("src.core.game4.battle.effects.Variable")
  local reader = variable and variable[effect] and variable[effect].power
  if not reader then return end
  local ok, power = pcall(reader, {battle=battle, user=battle.ally, target=target or battle.foe,
    move=source, opts={cart=battle.cart}}, source.power)
  if ok and type(power)=="number" and power>0 then return power end
end

-- Match the native accuracy roll, not damage or the chance of a
-- secondary effect. Never run accuracy hooks, effects with RNG, or
-- consume the user's one-shot Micle Berry boost while drawing a card.
local function accuracyContext(battle,abilities,policy)
  if not (abilities and abilities.chance and abilities.certain and abilities.weather
      and policy and policy.move_details and policy.enemy_details
      and battle.ally.volatile and battle.ally.stages
      and (not battle.double or battle.menu=="target")) then return end
  local runtime = optional("src.mods.Runtime")
  if not runtime or not runtime.wantsHook or runtime.wantsHook("battle.accuracy")
      or runtime.wantsHook("held_item.trigger") then return end
  local carry = optional("src.core.game4.battle.Carry")
  local items = optional("src.core.game4.battle.HeldItems")
  local effects = optional("src.core.game4.battle.Effects")
  if not (carry and carry.aims and carry.hides and items and items.aim and effects and effects.of) then return end
  -- Cloud Nine and Air Lock on either partner also suppress weather.
  local weather = battle.weather
  if battle.double and weather then
    local field = optional("src.core.game4.battle.Field")
    if not (field and field.weather and battle.mons) then return end
    weather = field.weather(battle)
  end
  return {carry=carry,items=items,effects=effects,weather=weather}
end

local function accuracyPreview(battle,source,abilities,context,target)
  if not (source.key and source.accuracy and context.carry.aims(source)) then return end
  local user = battle.ally
  if not (target and target~=user and target.volatile and target.stages) then return end
  local a = {battle=battle,user=user,target=target,move=source}
  local certain = abilities.certain(a)
  if not certain and context.carry.hides(a) then return 0 end
  local value = source.accuracy
  a.weather = abilities.weather(context.weather,user,target)
  local effect = context.effects.of(source)
  if effect and effect.accuracy then
    -- Thunder, Blizzard and Dream Eater are read-only. In particular
    -- don't call the separate one-hit knockout RNG check.
    if source.effect~=152 and source.effect~=260 and source.effect~=8 then return end
    value = effect.accuracy(a,value)
    if not value then return 0 end
  end
  if value<=0 or certain then return 100 end
  value = abilities.chance(a,value)
  -- Zoom Lens depends on turn order, which isn't known at selection.
  if user.holds and user.holds.effect==104 then return end
  if user.volatile.focused then
    local copy = {}
    for k,v in pairs(user.volatile) do copy[k]=v end
    a.user = setmetatable({volatile=copy},{__index=user})
  end
  return math.max(0,math.min(100,context.items.aim(a,value)))
end

-- Read the native preview only. Executing a move effect here could spend a Berry.
local function movePreview(battle, source, move, names, policy)
  local user = battle.ally
  if not user or not names or not policy or not policy.move_details then return end
  local effect = source.effect
  if effect == 135 then
    if not policy.genes then return end
    -- Transform copies the target's IVs. The original record persists
    -- even if the target switches out, without identifying its side.
    local copied = user.volatile and user.volatile.original
    if copied and not (policy.enemy_details and policy.enemy_genes) then return end
  end
  move.power = variablePower(battle, source, policy) or move.power
  if effect == 135 or effect == 203 or effect == 268 or effect == 222 then
    local estimate = optional("src.core.game4.battle.Estimate")
    if not estimate or not estimate.kind then return end
    if effect == 222 then -- Natural Gift
      local item = estimate.held and estimate.held(battle, user)
      if item and item.gift > 0 then move.type, move.power = names[item.type] or move.type, item.gift end
      return
    end
    local kind = estimate.kind(battle, user, source)
    move.type = names[kind] or move.type
    if effect == 203 and kind ~= 0 then move.power = source.power * 2 -- Weather Ball
    elseif effect == 135 then -- Hidden Power
      local genes, bits = user.ivs or user.iv, 0
      for i=1,6 do
        local iv = type(genes)=="table" and genes[i] or tonumber(genes) or 15
        bits = bits + math.floor(iv / 2) % 2 * 2^(i-1)
      end
      move.power = math.floor(bits * 40 / 63) + 30
    end
  end
end

-- Use the type actually shown on the card. Do not query hidden abilities
-- for a chart-only preview or run Abilities.takes (it changes battle state).
local function liveMatchup(native, source, move, target, names, policy, abilities)
  if not (policy and policy.type_hints and policy.enemy_details and abilities
      and source and source.category ~= 2 and target and target.volatile and names) then return end
  local types = optional("src.core.game4.battle.Types")
  if not types or not types.multiplier then return end
  local kind = source.type
  if names[kind] ~= move.type then
    kind = nil
    for id, name in pairs(names) do if name == move.type then kind = id break end end
  end
  if not kind then return end
  local user = native.ally
  local factor = types.multiplier(kind, target, user)
  if target ~= user then
    local ability = abilities.of(target, user)
    if not ability then return factor * 10 end
    if ability == abilities.WONDER_GUARD and source.key and factor <= 1
        or kind == 13 and (ability == abilities.VOLT_ABSORB or ability == abilities.MOTOR_DRIVE)
        or kind == 11 and (ability == abilities.WATER_ABSORB or ability == abilities.DRY_SKIN)
        or kind == 10 and ability == abilities.FLASH_FIRE and target.status ~= "freeze"
        or abilities.deaf and abilities.deaf(target, source, user) then return 0 end
  end
  return factor * 10
end

-- Safari and Sport Balls bypass the Bag. Use the same estimate and
-- catch-rate hook guard as the host's ordinary battle item list.
local function specialBallChance(battle, safari)
  local runtime = optional("src.mods.Runtime")
  if not runtime or not runtime.wantsHook or runtime.wantsHook("catch.rate") then return end
  local capture = optional("src.core.game4.battle.Capture")
  local event = optional(safari and "src.core.game4.safari.Zone" or "src.core.game4.field.BugContest")
  if not (capture and capture.chance and event and event.ball and battle.foe) then return end
  if safari then
    local roster = optional("src.core.game4.battle.Roster")
    if not roster or not roster.hasSpace(battle.player) then return end
  end
  local ok, chance = pcall(capture.chance, battle, event.ball)
  if ok and type(chance) == "number" and chance >= 0 and chance <= 100 then return chance end
end

local statusCodes={sleep="SLP", poison="PSN", burn="BRN", freeze="FRZ", paralyze="PAR", toxic="TOX"}

-- Game4's party record already includes the whole reward while the
-- active battler fills one level at a time. Never use a foe's growth.
local function battleExperience(row,mon,experience)
  local level=mon.level
  if not level or level<1 or not experience or not mon.growth or not mon.growth.u32 then return end
  if level>=100 then row.expProgress=1; return end
  local base,limit=mon.growth.u32(level*4),mon.growth.u32((level+1)*4)
  if limit>base then row.expProgress=math.max(0,math.min(1,(experience-base)/(limit-base))) end
end

-- Game4 calculates catch odds before checking whether a throw is legal.
-- Mirror its item checks without running a capture roll or submitting input.
function DS:ballBlock(native)
  if not native then return end
  if native.trainer then return "TRAINER BATTLE" end
  if not self.four then
    -- Game5 publishes catch odds even when Items.refused bars the throw.
    -- Use the active list, not the roster which still includes fainted foes.
    if native.enemies and #native.enemies>1 then return "TWO WILD POKEMON" end
    if native.captureRoom and not native:captureRoom() then return "NO SPACE" end
    local stages=native.stages and native.stages[native.foe]
    if stages and stages.hidden then return "OUT OF SIGHT" end
    return
  end
  local foe=native.foe
  if foe and foe.volatile then
    local carry=optional("src.core.game4.battle.Carry")
    if carry and carry.away and carry.away(foe) then return "OUT OF SIGHT" end
    if foe.volatile.substitute then return "SUBSTITUTE" end
  end
  local p=native.player
  if p and p.party and p.box then
    local roster=optional("src.core.game4.battle.Roster")
    if roster and roster.hasSpace and not roster.hasSpace(p) then return "NO SPACE" end
  end
end

-- In doubles Game4 switches ally when it asks for the second command.
-- BagUse:barred writes to the native menu, so preview without calling it.
function DS:boostBlock(native,item)
  if not self.four or not native or not native.ally or item.needsTarget or item.ball then return end
  local number=self:number("item",item.id)
  -- Added items inherit the cartridge boost, but a scripted effect
  -- belongs to the registered item itself, as does the submitted intent.
  local list=number and number>536 and optional("src.core.game4.ItemList")
  local id=list and list.base and list.base(number) or number
  if not id or id<55 or id>62 then return end
  local mechanics=optional("src.mods.DSMechanics")
  if mechanics and mechanics.itemEffect and mechanics.itemEffect(number) then return end
  local mon=native.ally
  local volatile=mon.volatile or {}
  if id~=55 and volatile.embargo then return "EMBARGO" end
  if mon.hp and mon.hp<=0 then return "NO EFFECT" end
  if id==55 then
    local state=mon.side and mon.side.state
    if state and (state.mist or 0)>0 then return "NO EFFECT" end
  elseif id==56 then
    if volatile.focus then return "NO EFFECT" end
  elseif self.inventory and self.inventory.boostStat then
    local stat=self.inventory.boostStat(id)
    if stat and mon.stages and (mon.stages[stat] or 0)>=6 then return "NO EFFECT" end
  end
end

-- The host tests medicine on a copy when the player confirms. Only read
-- inventory metadata here. Previewing a target must not invoke item hooks.
local function medicineTarget(record,active,effect,heals)
  if record.egg or not record.hp or not record.maxHp then return end
  if active and active.embargo then return "EMBARGO" end
  if effect.revive then
    if record.hp~=0 then return "NO EFFECT" end
    return math.max(1,math.floor(record.maxHp*effect.revive))
  end
  if effect.pp then return end -- a fainted member can still restore PP
  if record.hp>0 then
    if effect.hp and record.hp<record.maxHp then
      local n=effect.hp=="quarter" and math.max(1,math.floor(record.maxHp/4)) or effect.hp
      return math.min(record.maxHp-record.hp,n)
    end
    local status=record.status=="toxic" and "poison" or record.status
    if status and (effect.cure=="all" or effect.cure==status) then return "OK" end
    if heals and (heals.sleep and status=="sleep" or active and
        (heals.confusion and (active.confused or 0)>0 or heals.love and active.infatuated)) then
      return "OK"
    end
  end
  if effect.hp or effect.cure or heals and next(heals) then return "NO EFFECT" end
end

-- Elixirs apply the limit separately to every move. Ether and Leppa
-- Berry defer the amount to the move picker, even for fainted members.
local function ppTarget(self,moves,effect)
  if not moves or not moves[1] then return end
  local total=0
  for _,move in ipairs(moves) do
    if not move.pp or not move.maxPp then return end
    total=total+math.min(effect.pp,math.max(0,move.maxPp-move.pp))
  end
  if total==0 then return "NO EFFECT" end
  if effect.all then return "+"..total.." "..self.translate("PP") end
  return "OK"
end

local function unovaTarget(self,b,id,info,mon,slot)
  if mon.egg then return "EGG" end
  if not self.unovaItems.useful(b,id,mon) then return "NO EFFECT" end
  if (info.pp or 0)>0 then
    local row=self.battleParty and self.battleParty[slot]
    return ppTarget(self,row and row.moves,{pp=info.pp,all=not info.singlePP}) or "OK"
  end
  if (info.hp or 0)>0 and (mon.hp==0)==info.revive and mon.hp<mon.maxHp then
    local amount=info.hp
    if amount==255 then amount=mon.maxHp
    elseif amount>=253 then amount=math.max(1,math.floor(mon.maxHp/(amount==254 and 2 or 4))) end
    return math.min(amount,mon.maxHp-mon.hp)
  end
  return "OK"
end

function DS:medicineTargets(native)
  local panel=self.panel
  if not (native and panel and panel.kind=="party" and panel.item and self.inventory) then return end
  local id=self:number("item",panel.item.id)
  if not id then return end
  local mechanics=optional("src.mods.DSMechanics")
  if mechanics and mechanics.itemEffect and mechanics.itemEffect(id) then return end
  if self.generation==5 then
    if not (self.unovaItems and self.unovaItems.useful and self.inventory.info and native.p and native.p.party) then return end
    local info=self.inventory.info(native.cart,id)
    local targets={}
    for i,mon in ipairs(native.p.party) do
      targets[i]=unovaTarget(self,native,id,info,mon,i)
    end
    return targets
  end
  if not (self.four and self.inventory.medicine and native.player and native.player.party) then return end
  local effect=self.inventory.medicine(id)
  local medicine=optional("src.core.game4.battle.Medicine")
  local heals=medicine and medicine.heals and native.cart and medicine.heals(native.cart,id)
  local active,targets={},{}
  if native.places and native.indexAt then
    for _,place in ipairs(native:places(1)) do
      local index=native:indexAt(1,place.slot)
      if index then active[index]=place.mon.volatile end
    end
  end
  for i,record in ipairs(native.player.party) do
    targets[i]=medicineTarget(record,active[i],effect,heals)
    local mon=self.battleParty and self.battleParty[i]
    if effect.pp and not record.egg and not targets[i] and mon then
      targets[i]=ppTarget(self,mon.moves,effect)
    end
  end
  return targets
end

function DS:wideFormation(snapshot)
  return self.generation==5 and snapshot and (snapshot.format=="triple" or snapshot.format=="rotation")
end

function DS:prepareBattle(snapshot, policy)
  local native = self.four and self:battleNative()
  -- Game4 keeps the combined opposing roster on the trainer, outside
  -- the screen stack. Copy only ball states, never hidden party details.
  snapshot.ballBlock=nil
  for _,item in ipairs(snapshot.items or {}) do
    if item.ball then snapshot.ballBlock=self:ballBlock(native or self:battleNative()); break end
  end
  snapshot.itemBlocks=nil
  for _,item in ipairs(snapshot.items or {}) do
    local reason=item.ball and snapshot.ballBlock or self:boostBlock(native,item)
    if reason and item.id then
      snapshot.itemBlocks=snapshot.itemBlocks or {}
      snapshot.itemBlocks[item.id]=reason
    end
  end
  snapshot.trainerBalls=nil
  local opponents=native and type(native.trainer)=="table" and native.trainer.party
  if self.generation==5 and snapshot.kind=="trainer" then
    local battle=self:battleNative()
    opponents=battle and battle.foes
  end
  if opponents and opponents[1] then
    snapshot.trainerBalls={}
    for slot=1,math.min(6,#opponents) do
      local mon=opponents[slot]
      local status
      if self.four then status=mon.status
      elseif self.records and self.records.status then
        -- Game5 stores numeric codes, including zero for a healthy Pokemon.
        status=self.records.status(mon)
      end
      snapshot.trainerBalls[slot]={alive=(mon.hp or 0)>0,status=status}
    end
  end
  local names = native and self.records and self.records.types
  -- BattleAPI publishes the outcome before the hit is drawn. During
  -- playback read the same HP and status as Game4's health boxes.
  local gaining=native and not native.double and (native.pendingExp or native.anim and native.anim.kind=="exp")
  local animation=native and (gaining or native.held or native.anim and native.anim.bars)
    and optional("src.core.game4.battle.Animation")
  local function battler(row, id)
    if not row then return end
    local def = self.data.pokemon[row.species] or {}
    row.types, row.name = def.types, row.nickname or row.name or def.name
    -- Color Change, Conversion and Transform can differ from the Dex.
    -- API ids alternate sides, even if a slot is empty.
    if native and id then
      local mon
      if native.double then
        local side = native.foes
        if id % 2 == 0 then side = native.allies end
        mon = side and side[math.floor(id / 2) + 1]
      elseif id == 0 then mon = native.ally
      elseif id == 1 then mon = native.foe end
      if mon and id%2==0 and (not row.partyIndex or row.partyIndex<=6) then
        local experience=mon.experience
        if gaining and animation and animation.expStatus then
          local shown,amount=animation.expStatus(native)
          if shown then
            mon,experience=shown,amount
            row.level,row.hp,row.maxHp=shown.level,shown.hp,shown.maxHp
          end
        end
        battleExperience(row,mon,experience)
      end
      if animation and mon then
        local held=native.held and native.held[mon]
        local bars=native.anim and native.anim.bars
        if animation.hp and (held or bars and bars[mon]) then
          row.hp=animation.hp(native,mon)
          row.absent=row.hp<=0
        end
        if held and animation.status then
          local status=animation.status(native,mon)
          if not status or statusCodes[status] then row.status=statusCodes[status] end
        end
      end
      local first = mon and names and not row.absent and names[mon.primary]
      if first then
        local second = names[mon.secondary]
        local types = { first }
        if second and second ~= first then types[2] = second end
        row.types, row.battleTypes = types, types
      end
    end
    row.stats = row.stats or { hp = row.maxHp }
    if row.native and row.shiny == nil then row.shiny = row.native.shiny == true end
    if row.native then row.gender = row.native.gender == 0 and "M" or row.native.gender == 1 and "F" or nil end
  end
  for _, row in ipairs(snapshot.battlers or {}) do
    row.targetPower, row.targetEffect, row.targetAccuracy = nil, nil, nil
    battler(row, row.id)
  end
  battler(snapshot.player, snapshot.active or 0)
  battler(snapshot.enemy, 1)
  local unova=self.generation==5 and self:battleNative()
  if unova then
    local allies=unova.allies and #unova.allies>0 and unova.allies or {unova.hero}
    for i,mon in ipairs(allies) do
      local id=2*((unova.lanes and unova.lanes[mon] or i)-1)
      for _,row in ipairs(snapshot.battlers or {}) do
        if row.id==id then unovaPP(self,row.moves,mon) end
      end
    end
    unovaPP(self,snapshot.moves,unova.hero)
  end
  local multiple = self.four and snapshot.double
  snapshot.splitMatchups = self.generation==5 and (snapshot.double or snapshot.format=="triple")
  local abilities = native and native.ally and optional("src.core.game4.battle.Abilities")
  local accuracy = accuracyContext(native,abilities,policy)
  local normalize = abilities and policy and policy.move_details and abilities.of(native.ally) == abilities.NORMALIZE
  for index, move in ipairs(snapshot.moves or {}) do
    local def = self.data.moves[move.id]
    if def then
      move.type, move.power, move.accuracy = move.type or def.type, move.power or def.power, move.accuracy or def.accuracy
      if move.power == 1 then move.power = def.power end
      if type(move.accuracy) == "number" and (move.accuracy < 1 or move.accuracy > 100) then move.accuracy = nil end
      move.category = def.category
    end
    local slot = move.slot or index
    local source = native and native.moves and native.moves[slot]
    if not def or source and source.id ~= def.index then source = nil end
    if source then
      movePreview(native, source, move, names, policy)
      if accuracy and not native.double then
        move.hitChance = accuracyPreview(native,source,abilities,accuracy,native.foe)
      end
      if normalize and source.key then move.type = "NORMAL" end
    end
    local enemy = snapshot.enemy and snapshot.enemy.types
    local effect = source and source.effect
    local variable = userPower[effect] or targetPower[effect] or effect == 121 or effect == 123
    move.variablePower = variable or nil
    local damaging = move.type and ((move.power or 0) > 0 or variable)
    if multiple then
      -- Only the target page knows which battler the player is aiming at.
      move.effectiveness = nil
      if snapshot.prompt == "target" and source and source == native.pendingMove then
        for _, row in ipairs(snapshot.battlers or {}) do
          if row.id and not row.absent then
            local side = row.id % 2 == 0 and native.allies or native.foes
            local target = side and side[math.floor(row.id / 2) + 1]
            if accuracy then
              row.targetAccuracy = accuracyPreview(native,source,abilities,accuracy,target)
            end
            if damaging and row.types then
              row.targetEffect = liveMatchup(native, source, move, target, names, policy, abilities)
                or self:effectiveness(move.type, row.types)
              if target and policy and policy.move_details and targetPower[effect] then
                row.targetPower = variablePower(native, source, policy, target)
              end
            end
          end
        end
      end
    elseif not snapshot.splitMatchups and damaging and enemy then
      move.effectiveness = liveMatchup(native, source, move, native and native.foe, names, policy, abilities)
        or self:effectiveness(move.type, enemy)
    end
  end
  if snapshot.splitMatchups then self:unovaMatchups(snapshot,policy) end
  local shown = snapshot.party or {}
  snapshot.party = {}
  local party = self.save.party
  local player=native and not native.frontier and native.player or unova and unova.p
  if self.panel and self.panel.item and player and player==self.game.player and player.party then
    -- A replacement at the same slot can even have identical moves.
    for i=1,math.max(#party,#player.party) do
      if not party[i] or party[i].native~=player.party[i] then
        self:refreshParty(player)
        break
      end
    end
  end
  if native and native.frontier and native.player then
    party = {}
    for slot, record in ipairs(native.player.party) do
      if shown[slot] then party[slot] = self:mon(record, shown[slot]) end
    end
  end
  for slot, mon in ipairs(party) do
    local row, now = {}, shown[slot] or {}
    for key, value in pairs(mon) do row[key] = value end
    row.slot, row.active = slot, now.active == true
    if now.moves then
      row.moves=now.moves
      unovaPP(self,row.moves,mon.native)
    end
    row.hp, row.maxHp, row.status = now.hp or mon.hp, now.maxHp or mon.maxHp, now.status
    row.canSwitch, row.switchReason = now.canSwitch, now.switchReason
    snapshot.party[slot] = row
  end
  snapshot.items, snapshot.targets = snapshot.items or {}, snapshot.targets or {}
  if self.four and snapshot.double and snapshot.active == 2 and snapshot.prompt == "menu" then
    snapshot.itemUsed = self:doubleItemUsed()
    snapshot.backToFirst = self:canUndoDouble()
  elseif self.generation==5 and snapshot.prompt=="menu" then
    -- Formation.command reuses menu choice 4 to edit the previous order.
    local b=self:battleNative()
    snapshot.backToFirst=b and b.mode=="commands" and b.canBack==true or false
  end
  if self.four and self.game and self.game.battle and self.game.battle.safari then
    snapshot.safariBalls = self.game.player.safari.balls
    snapshot.safariActions = { "ball", "bait", "mud", "run" }
    if snapshot.prompt == "menu" then snapshot.prompt = "safari" end
  end
  if self.four and self.game and self.game.battle and self.game.battle.contest then
    local contest = self.game.player.contest
    snapshot.sportBalls = contest.balls
    if contest.caught then
      snapshot.contestCatch = { name = self:text(237, contest.caught.species), level = contest.caught.level }
    end
  end
  snapshot.ballChance = nil
  if native and policy and policy.catch_odds and (snapshot.prompt == "menu" or snapshot.prompt == "safari")
      and (snapshot.safariBalls or snapshot.sportBalls or 0) > 0 then
    snapshot.ballChance = specialBallChance(native, snapshot.safariBalls ~= nil)
  end
  snapshot.formation=self:formation(snapshot)
  self:syncPanel(snapshot)
  snapshot.itemTargets=self:medicineTargets(native or unova)
  return snapshot
end

function DS:battlePrompt()
  local native = self:battleNative()
  if not native then return nil end
  if self.four then
    if native.phase ~= "choose" or native.panel or native.emptyPP or native.blockedNotice then return nil end
    if native.safari and (native.menu == "field" or native.menu == "command") then return "safari" end
    if native.menu == "target" then return "target" end
    return native.menu == "moves" and "moves" or (native.menu == "field" or native.menu == "command") and "menu" or nil
  end
  if native.picks then
    if (native.mode=="target" or native.mode=="rotate") and #native.picks>0 then return "target" end
    return nil
  end
  return native.mode == "commands" and "menu" or native.mode == "moves" and "moves" or nil
end

function DS:press(key)
  if self.panel then return self:pressPanel(key) end
  self.mod.input:tap(self.game, key)
  return true
end

function DS:submitBattle(intent)
  if self:replaying() then return nil, "Battle Video is playing" end
  if (intent.revision or 0) >= frontierBase then
    local room = self:frontierAPI()
    if not room or intent.kind == "item" then return nil, "Frontier command unavailable" end
    local command = {}
    for k,v in pairs(intent) do command[k]=v end
    command.revision = intent.revision - frontierBase
    return room:submit(command)
  end
  -- BattleAPI exposes the four command positions under ordinary menu
  -- names. Safari replaces their effects, keeping native revision checks.
  if self.four and self.game.battle and self.game.battle.safari then
    local choice = ({ ball="fight", bait="item", mud="party", run="run" })[intent.action]
    if self:battlePrompt() ~= "safari" or intent.kind ~= "safari" or not choice
        or intent.action == "ball" and self.game.player.safari.balls <= 0 then
      return nil, "Safari command unavailable"
    end
    return self.mod.battle:submit({ kind="menu", choice=choice, id=intent.id, revision=intent.revision })
  end
  if self.generation==5 and intent.kind=="move" then return self:submitUnovaMove(intent) end
  -- Game4 can replay a confirm through game:action inside submit.
  if not self.panelKey or not self.panel then return self:sendBattleIntent(intent) end
  self.submitting = true
  local called, ok, reason = pcall(self.sendBattleIntent,self,intent)
  self.submitting = nil
  if not called then error(ok, 0) end
  return ok, reason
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
      if self.four then
        -- Host command order is Fight, Bag, Run, Party.
        local order = native.safari and {1,2,4,3} or {1,3,4,2}
        fight.menuIndex = not native.touch and native.menu=="command" and order[native.cursor] or nil
        fight.moveIndex = not native.touch and native.menu=="moves" and native.cursor or nil
      end
      states[2] = fight
      states[3] = self.panel
      return
    end
    self.panel = nil
    local busy, why = self:busy()
    if self.wasBusy and not busy then
      -- The victory flag can arrive after battle.ended, during the
      -- trainer's closing dialogue. Wake a stationary Explorer once.
      self.fieldRevision = (self.fieldRevision or 0) + 1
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

-- Game4's station script requires restored power and the Pass. Only
-- offer the rail connection once both atlas sheets are unlocked.
function DS:railDirection(target)
  local p=self.four and self:player()
  if not p or not target or p.mapUnlock~=2 or not p.flags["280"] or self.inventory.count(p,480)<1 then return end
  local region=self:region(self.ids.map(p.map))
  if region~=self:region(self.ids.map(target)) then return region=="johto" and "east" or "west" end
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

-- The atlas advertises the Dome and Route 26 as Fly destinations
-- even though the field API has no Fly spawn for either one.
-- Normalize the fresh host rows before both picking and transfer search.
function DS:travelAtlas()
  local map = self.mod.world:townMap()
  if self.four and map then
    for _, place in ipairs(map.places) do
      if place.mapId == "POKEATHLON_DOME" or place.mapId == "ROUTE_26" then
        local spawns = optional("src.core.game4.field.Spawns")
        if not (spawns and spawns.town and spawns.town(self.ids.mapNumber(place.mapId))) then
          if place.mapId == "POKEATHLON_DOME" then place.mapId = "NATIONAL_PARK" end
          place.fly, place.visited = false, nil
        end
      end
    end
  end
  return map
end

function DS:townMap()
  local now, player = love.timer.getTime(), self:player()
  local kept = self.atlas
  if kept and kept.owner == player and kept.mapId == self.world.map.id and now < kept.expires then return kept end
  local map = player and self:travelAtlas()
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

function DS:regionModel(area, marker, requested)
  local region = self:region(self.world.map.id)
  local text = { region = region:upper(), area = area }
  local ok, map = pcall(self.townMap, self)
  if not ok or not map or not map.image then return text end
  local current=region
  local both=self.four and map.width>=AREAS.kanto[2]
  if both and AREAS[requested] then region=requested end
  local left, right, height = 0, map.width, self.four and map.height or math.min(map.height, 168)
  if self.four then
    left, right = AREAS[region][1], math.min(map.width, AREAS[region][2])
    -- The intermediate unlock includes Indigo Plateau on the same
    -- sheet. In Fly mode include every landing allowed from here,
    -- including both regions when departing from the plateau.
    if not both then
      left, right = 0, map.width
    elseif requested == "fly" then
      for _, place in ipairs(map.places) do
        if place.fly then
          if place.x < left then left = 0 end
          if place.x >= right then right = place.x < 232 and 232 or map.width end
        end
      end
    end
  end
  local key = table.concat({"ds", region, left, right}, ":")
  local model = { width = right - left, height = height, key = key, region = region:upper(), area = area,
    bothRegions=both, playerX = region==current and map.x and map.x - left or nil,
    playerY = region==current and map.y or nil, flyPoints = {} }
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
  -- The town atlas folds interiors into their surrounding route or city.
  -- A tap on the player opens the actual room. Fly still uses town points.
  local here = self.four and model.playerX and model.playerY and model.playerX >= 0
    and model.playerX < model.width and {id=self.world.map.id, name=area, region=region,
      x=model.playerX, y=model.playerY}
  function model.pick(x, y, flying)
    if here and not flying and math.abs(x-here.x)<4 and math.abs(y-here.y)<4 then return here end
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
    map.quads[key] = map.quads[key] or G.newQuad(left, 0, model.width, model.height, map.image:getDimensions())
    G.setColor(1, 1, 1, 1)
    G.draw(map.image, map.quads[key], px, py, 0, scale, scale)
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

-- Johto stores numbers, Unova stores mutable move records.
local function partyMoveId(move)
  if type(move) == "table" then return move.id end
  return move
end

-- Team widgets, Party actions and move details use slot numbers.
-- Check the live records even between the slower full party refreshes.
function DS:partyRevision()
  local player = self:player()
  local party = player and player.party
  if not party then return end
  local last = self.partySelection
  local changed = not last or last.player ~= player or #last ~= #party
  if not changed then
    for i, member in ipairs(party) do
      local row = last[i]
      local moves = member.moves
      if row.member ~= member or row.item ~= member.item or row.egg ~= member.egg
          or moves and (row[1] ~= partyMoveId(moves[1])
            or row[2] ~= partyMoveId(moves[2])
            or row[3] ~= partyMoveId(moves[3]) or row[4] ~= partyMoveId(moves[4]))
          or not moves and row[1] then
        changed = true
        break
      end
    end
  end
  if changed then
    self.partyVersion = (self.partyVersion or 0) + 1
    last = {player = player}
    for i, member in ipairs(party) do
      -- Roster.replace mutates the move list in place.
      local moves = member.moves or {}
      last[i] = {member = member, item = member.item, egg = member.egg,
        partyMoveId(moves[1]), partyMoveId(moves[2]), partyMoveId(moves[3]), partyMoveId(moves[4])}
    end
    self.partySelection = last
    self:refreshParty(player)
  end
  return self.partyVersion
end

-- Both DS engines preserve the native party records across a reorder, but
-- field actions take slot numbers. Keep the picker in its original order.
function DS:healingAction(id)
  local player = self:player()
  if not player then return end
  for _, action in ipairs(self.mod.world:availableFieldActions() or {}) do
    if action.id == id and action.sources and action.sources[1] then
      self:refreshParty(player)
      local members = {}
      for i, member in ipairs(player.party) do members[i] = member end
      return {id = id, sources = action.sources, members = members}
    end
  end
end

function DS:healingSlots(action, source, target)
  local player = self:player()
  if not player then return end
  local donor, recipient = action.members[source.slot], action.members[target.slot]
  if not donor or not recipient or donor.hp ~= source.hp or recipient.hp ~= target.hp then return end
  -- The donor may no longer know the move, or the recipient may have
  -- left the team. Only submit a pair the game currently offers.
  for _, live in ipairs(self.mod.world:availableFieldActions() or {}) do
    if live.id == action.id then
      for _, row in ipairs(live.sources or {}) do
        if player.party[row.slot] == donor and row.cost == source.cost then
          for _, other in ipairs(row.targets) do
            if player.party[other.slot] == recipient and other.maxHp == target.maxHp then
              return {sourceSlot = row.slot, targetSlot = other.slot}
            end
          end
        end
      end
    end
  end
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
  if self.four and mon.spinda then
    -- The public picture options have no PID. Use the same spot pattern
    -- as Entry.picture, including the first encounter after a slot change.
    local kit=require("src.core.game4.dex.Kit")
    return kit.picture({cart=self.game.cart},327,0,side=="back",mon.gender=="F",nil,nil,mon.spinda)
  end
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

function DS:mapSprite()
  local p = self.game.player
  if not self.four or not p then return nil end
  local sprite = self.travel and self.travel.sprite and self.travel.sprite(p) or p.sprite
  local pose = self.game.world and self.game.world.pose
  -- Game4 applies outfits after travel. Avoid calling dress on the
  -- animated item handoff, where it also advances the script's pose.
  if sprite == p.sprite and self.game.world and self.costume and self.costume.dress
      and (pose and pose.suit or not pose and self.costume.worn and self.costume.worn(p)) then
    local hero = { sprite = sprite }
    self.costume.dress(self.game, hero)
    return hero.sprite
  end
  return sprite
end

function DS:drawPlayer(G, x, y, scale, feetAnchored, facing)
  local sprite = feetAnchored and self:mapSprite()
  if sprite and self:drawSprite(G, sprite, x, y, scale, feetAnchored, facing) then return true end
  return self:drawSprite(G, nil, x, y, scale, feetAnchored, facing)
end

-- Game4 keeps the walking partner outside World:objects. Only expose
-- the adjacent companion, never a recalled or overlapping spawn.
function DS:mapPartner()
  local game = self.game
  local p, f = game.player, game.follower
  if not self.four or not self.origin or not f or f.hidden or not f.x or not f.z or not p or not p.party
      or not game.followerVisible or not game.talk or math.abs(f.x-p.x)+math.abs(f.z-p.z) ~= 1 then return end
  local roster = optional("src.core.game4.battle.Roster")
  local actors = optional("src.core.game4.Actors")
  if not (roster and roster.first and actors and actors.follower) then return end
  local lead = p.party[roster.first(p) or 1]
  if not lead then return end
  local sprite = actors.follower(lead.species, game.flying or lead.form, lead.gender)
  if not sprite then return end
  local shiny = optional("src.core.game4.battle.Shiny")
  return { kind="person", state="open", partner=f, lead=lead, x=f.x-self.origin.x, y=f.z-self.origin.y,
    source={sprite=sprite, facing=f.facing or f.dir or "down", partner=true,
      shiny=shiny and shiny.of and shiny.of(p,lead) or false} }
end

function DS:talkPartner(marker)
  local game, live = self.game, self:mapPartner()
  if not live or live.partner ~= marker.partner or live.lead ~= marker.lead
      or live.x ~= marker.x or live.y ~= marker.y or game.motion or live.partner.talking or not game:followerVisible() then return end
  -- Same facing and field action as Game4 Route.tap on the partner.
  local p, f = game.player, game.follower
  game.route, game.buffer, game.tapMark = nil, nil, nil
  p.dir = f.x < p.x and "left" or f.x > p.x and "right" or f.z < p.z and "up" or "down"
  game:talk()
  return true
end

function DS:drawPerson(skin, x, feet, size, beaten, row)
  if row and (row.sprite=="RESHIRAM" or row.sprite=="ZEKROM") then
    local icon=self:icon({species=row.sprite})
    if icon then
      local w,h=icon:getDimensions()
      local scale=size*1.6/math.max(w,h)
      love.graphics.setColor(1,1,1,1)
      love.graphics.draw(icon,x-w*scale/2,feet-h*scale,0,scale,scale)
      return true
    end
  end
  if row and row.partner then
    local actors = self.game.scene and self.game.scene.actors
    if actors and actors.image then
      local pose = actors:image(row.sprite, row.facing, 0, nil, row.shiny)
      if pose and pose.image then
        local w,h = pose.image:getDimensions()
        local scale = size / math.max(w,h)
        love.graphics.setColor(1,1,1,1)
        love.graphics.draw(pose.image, x-w*scale/2, feet-h*scale, 0, scale, scale)
        return true
      end
    end
  end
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


-- Share the same swarm-adjusted bank for fishing, walking and surfing.
local function encounterBank(self, id)
  local map = self.ids and self.ids.mapNumber(id)
  local row = map and self.maps and self.maps[map]
  if not row or not row.land then return end
  local wild = optional("src.core.game4.battle.Wild")
  local swarm = optional("src.core.game4.field.Swarm")
  local g = self.game
  if not wild or not wild.pool or not swarm then return end
  local base = wild.table(g.cart, row.land)
  return swarm.table(g.cart, g.player, map, base), wild, base
end

-- Fishing percentages are conditional on a bite. Safari uses its own tables.
local function addRods(self, bank, wild, out)
  if not bank then return end
  local g = self.game
  local hours = { MORN = 6, DAY = 12, NITE = 22 }
  for rod, method in ipairs({ "OLD", "GOOD", "SUPER" }) do
    for _, period in ipairs(PERIODS) do
      local slots, weights, total = {}, {}, 0
      for _, entry in ipairs(wild.pool(bank, hours[period], rod)) do
        local species = self.records.name(g, "species", entry.species)
        if species then
          total = total + entry.chance
          slots[#slots + 1], weights[#weights + 1] = { species = species, min = entry.minLevel, max = entry.maxLevel }, total
        end
      end
      if total > 0 then
        out[#out + 1] = { method = method, slots = slots, weights = weights, time = period }
      end
    end
  end
end

-- Base odds conditional on an encounter. Do not roll the field action or
-- consume RNG while opening the guide. Tree groups depend on trainer ID.
local function addFieldPools(self, id, out)
  local map = self.ids and self.ids.mapNumber(id)
  local row = map and self.maps and self.maps[map]
  if not row then return end
  local g = self.game
  local function pool(method, entries, thresholds)
    local slots, weights, total = {}, {}, 0
    for i, entry in ipairs(entries or {}) do
      local species = entry.species > 0 and self.records.name(g, "species", entry.species)
      if species then
        total = total + thresholds[i] - (thresholds[i - 1] or 0)
        slots[#slots + 1] = { species = species, min = entry.minLevel, max = entry.maxLevel }
        weights[#weights + 1] = total
      end
    end
    if total > 0 then out[#out + 1] = { method = method, slots = slots, weights = weights } end
  end
  local trees = optional("src.core.game4.field.Headbutt")
  local data = trees and trees.table and trees.table(g.cart, map)
  if data and trees.treeType then
    local found, odds = {}, { 50, 65, 80, 90, 95, 100 }
    for _, c in ipairs(data.coords) do
      local kind = trees.treeType(data, g.player.trainerId, c.x, c.z)
      if kind then found[kind] = true end
      if found.common and found.rare and (data.secret == 0 or found.secret) then break end
    end
    if found.common then pool("HEADBUTT", data.common, odds) end
    if found.rare then pool("RARE TREE", data.rare, odds) end
    if found.secret then pool("SECRET TREE", data.secretSlots, odds) end
  end
  local smash = optional("src.core.game4.field.RockSmash")
  local bank = row.land and smash and smash.encounterTable and smash.encounterTable(g.cart, row.land)
  if bank and bank.rate > 0 and g.world and g.world.allObjects then
    for _, obj in ipairs(g.world:allObjects(map)) do
      if obj.sprite == 85 then
        pool("ROCK SMASH", bank.slots, { 80, 100 })
        break
      end
    end
  end
end

-- All six Safari areas share a map id. Use the same slot replacement
-- rules as Wild, without creating a layout, rolling encounters or aging it.
-- Compare the inputs to Zone.encounters on the existing party poll.
-- Strength includes block aging for the player's layout and deliberately
-- ignores it for a friend's. Moving an object alone changes no encounters.
function DS:refreshSafari(p)
  local zone = p.safari and optional("src.core.game4.safari.Zone")
  local key
  if zone and zone.places and zone.strength then
    local places, own = zone.places(p)
    if places then
      local parts = {}
      for i, place in ipairs(places) do
        local levels = zone.strength(self.game.cart, p.safari, place, own)
        parts[i] = place.area .. ":" .. table.concat(levels, ",")
      end
      key = table.concat(parts, "/")
    end
  end
  if self.safariKey ~= key then
    self.safariKey = key
    self.safariRevision = (self.safariRevision or 0) + 1
    self.dexRevision = (self.dexRevision or 0) + 1
    if zone then self.safariMap = self.ids.map(zone.map) end
  end
end

local function safariPools(self, zone, catalogue)
  local g, out = self.game, {}
  local p = g.player
  local places, own = zone.places(p)
  if not places then return out end
  local current = not catalogue and p.map == zone.map and zone.index(p.x, p.z) + 1
  for i, place in ipairs(places) do
    if not current or i == current then
      local section = self:text(429, 16 + place.area)
      -- Zone.encounters substitutes Magikarp on dry land. Hide these
      -- impossible fishing and Surf pools just as the area data does.
      local water = g.cart:member("a/2/3/0", place.area):byte(2) ~= 0
      for method, name in ipairs({ "WALK", "SURF", "OLD", "GOOD", "SUPER" }) do
        if not water and method > 1 then break end
        for period, time in ipairs(PERIODS) do
          local slots, weights = {}, {}
          local entries = zone.encounters(g.cart, p.safari, place, method - 1, period - 1, own)
          for n, entry in ipairs(entries) do
            local species = self.records.name(g, "species", entry.species)
            slots[n] = { species = species, min = entry.level, max = entry.level }
            weights[n] = n * 100 / #entries
          end
          out[#out + 1] = { method = name, slots = slots, weights = weights, time = time, section = section, safariArea = place.area }
        end
      end
    end
  end
  return out
end

function DS:encounterPeriod(hour)
  hour = hour or self.world:hour()
  return (hour < 4 or hour >= 20) and "NITE" or hour < 10 and "MORN" or "DAY"
end

function DS:safariArea()
  local p = self.game.player
  if not self.four or not p or not p.safari then return end
  local zone = optional("src.core.game4.safari.Zone")
  if not zone or p.map ~= zone.map then return end
  local places = zone.places(p)
  local place = places and places[zone.index(p.x, p.z) + 1]
  return place and place.area
end

-- The contest uses descending lower bounds for rolls from 0 to 99.
-- Gear expects cumulative weights, with each species in native order.
local function contestPool(self, id, catalogue)
  local tournament = id == "NATIONAL_PARK_BUG_CATCHING_CONTEST"
  if not tournament and id ~= "NATIONAL_PARK" then return end
  local p = self.game.player
  local contest = optional("src.core.game4.field.BugContest")
  if not contest or not p then return end
  local active = p.contest and contest.active(p)
  if not tournament then
    -- Keep normal habitats in the Dex even during the event.
    if not active or catalogue then return end
    if self.ids.mapNumber(id) ~= p.map then return {} end
  elseif not catalogue and (not active or self.ids.mapNumber(id) ~= p.map) then
    return {}
  end
  local function pool(state)
    local slots, weights = {}, {}
    for i, bug in ipairs(contest.encounters(self.game.cart, state)) do
      slots[i] = { species = self.records.name(self.game, "species", bug.species), min = bug.low, max = bug.high }
      weights[i] = 100 - bug.rate
    end
    return { method = "CONTEST", slots = slots, weights = weights, section = self:mapName(id),
      contestDay = state.national and state.day or 0 }
  end
  if not catalogue then return { pool(p.contest) } end
  if not p.nationalDex then return { pool({ national = false }) } end
  local out = {}
  for _, day in ipairs({ 2, 4, 6 }) do out[#out + 1] = pool({ national = true, day = day }) end
  return out
end

-- The World API merges identical species, losing levels, and omits the
-- four radio slots used by Wild.roll. Read the same bank as fishing,
-- without rolling or modifying the host table. Keep modded distributions.
local grassStart = { MORN=20, DAY=44, NITE=68 }
local soundStart = { hoenn=0x5C, sinnoh=0x60 }
local function fieldLevels(self, bank, result, period, sound)
  local levels, changes = {}, {}
  local start = grassStart[period]
  for i=0,start and 11 or 4 do
    local offset = start and start+i*2 or 102+i*4
    local n = bank.u16(offset)
    if start and sound and i>=2 and i<=5 then
      local replacement = bank.u16(sound + (i<4 and 0 or 2))
      if n~=replacement and n>0 and replacement>0 then
        -- Each of slots 2 through 5 accounts for ten percentage points.
        changes[n]=(changes[n] or 0)-10
        changes[replacement]=(changes[replacement] or 0)+10
        n=replacement
      end
    end
    if n>0 then
      local a = bank.u8(start and 8+i or offset-2)
      local b = start and a or bank.u8(offset-1)
      local range = levels[n]
      if not range then range={min=a,max=a}; levels[n]=range end
      range.min,range.max=math.min(range.min,a,b),math.max(range.max,a,b)
    end
  end
  local named = {}
  for n,range in pairs(levels) do
    local name=self.records.name(self.game,"species",n)
    if name then named[name]=range end
  end
  if next(changes) then
    local dist={}
    for name,value in pairs(result.dist) do dist[name]=value end
    for n,delta in pairs(changes) do
      local name=self.records.name(self.game,"species",n)
      if not name or (dist[name] or 0)+delta<0 then return fieldLevels(self,bank,result,period) end
      local weight=(dist[name] or 0)+delta
      dist[name]=weight>0 and weight or nil
    end
    return named,dist
  end
  return named,result.dist
end

-- Wild.roll chooses roaming opponents before ordinary land/water slots.
-- Keep these transient visitors out of the permanent habitat checklist.
local function roamingPool(out,slots,weights,methods)
  local eligible=false
  for _,pool in ipairs(out) do
    if not methods or methods[pool.method] then
      eligible=true
      pool.slots[#pool.slots+1]={species=0}
      pool.weights[#pool.weights+1]=pool.weights[#pool.weights]*2
    end
  end
  if not eligible then return end
  slots[#slots+1],weights[#weights+1]={species=0},#slots*2
  out[#out+1]={method="ROAMING",slots=slots,weights=weights}
end

local function addRoamers(self,id,out)
  local p=self.game.player
  if not p or not p.roamers or #out==0 then return end
  local roamer=optional("src.core.game4.field.Roamer")
  local here=roamer and roamer.atMap and roamer.atMap(p,self.ids.mapNumber(id))
  if not here or #here==0 then return end
  local slots,weights={},{}
  for i,entry in ipairs(here) do
    local mon=entry.record
    local species=self.records.name(self.game,"species",mon.species)
    if not species then return end
    slots[i],weights[i]={species=species,level=mon.level},i
  end
  -- A blank slot reserves the other half of the roll in both lists.
  roamingPool(out,slots,weights)
end

-- Game5 field.Roamers uses zero-based route slots, with 16 off the map.
-- Never call encounter() to preview a storm, as that advances the RNG.
local stormRoutes={[0]=319,321,326,329,331,337,345,348,355,365,368,370,374,378,383,387}
local stormMethods={WALK=true,["DARK GRASS"]=true,SURF=true}
local function stormMask(g,zoneId)
  local p=g.player
  local list=p and p.services and p.services.roamers
  if not list then return 0 end
  local zone=g.field:zone(p.map)
  if not zone or (zoneId and zone.id~=zoneId) then return 0 end
  local lead,mask=nil,0
  if p.repelSteps then
    for _,mon in ipairs(p.party) do
      if not mon.egg and mon.hp>0 then lead=mon.level break end
    end
  end
  for i,row in ipairs(list) do
    if row.state==1 and row.mon and stormRoutes[row.at]==zone.id
        and (not p.repelSteps or lead and row.mon.level>=lead) then mask=mask+2^(i-1) end
  end
  return mask
end

-- A station can stop or a roamer can leave without the player moving.
function DS:regionalSound()
  local wild=self.four and self.wild
  return wild and wild.radio and soundStart[wild.radio(self.game)] or nil
end

function DS:visitorMask()
  if self.generation==5 then return stormMask(self.game) end
  local p=self.game.player
  local list=p and p.roamers
  if type(list)~="table" then return 0 end
  local mask=0
  for i=0,3 do
    local mon=list[tostring(i)]
    if type(mon)=="table" and mon.active and mon.map==p.map then mask=mask+2^i end
  end
  return mask
end

-- Match Swarm.today without drawing a random seed during a screen refresh.
function DS:swarmIndex()
  local p = self.game.player
  local s = p and p.swarm
  if self.four and type(s)=="table" and s.on==true and type(s.seed)=="number" then
    return s.seed % 20
  end
end

-- Stamp totals include both versions of the affected method. Use private
-- seeded players so even unopened outbreaks leave the story flags alone.
local function outbreakAt(self, id)
  local swarm = optional("src.core.game4.field.Swarm")
  if not swarm or not swarm.today then return end
  if not self.outbreaks or self.outbreakCart ~= self.game.cart then
    self.outbreakCart, self.outbreaks = self.game.cart, {}
    for seed=0,19 do
      local player = { swarm={on=true, seed=seed} }
      local map, kind = swarm.today(self.game.cart, player)
      self.outbreaks[map] = { player=player, kind=kind, map=map, seed=seed }
    end
  end
  return self.outbreaks[self.ids.mapNumber(id)], swarm
end

-- Game5's generic world API exposes only grass and Surf, without levels.
-- Read all seven weighted tables without rolling a wild slot or using RNG.
local unovaMethods={"WALK","DARK GRASS","PHENOMENON","SURF","SURF RIPPLE","FISH","FISH RIPPLE"}
local function unovaPools(self,id,completion,live)
  local g=self.game
  local data=g.battle and g.battle.data
  if not (data and data.wildSlots and data.rate and self.lifecycle and self.records) then return end
  local map=self.lifecycle.mapNumber(g,id)
  local zone=map and g.field:zone(map)
  if not zone then return end
  local pools={}
  local function add(method,entries)
    local slots,weights,total={},{},0
    for _,entry in ipairs(entries) do
      if entry.species>0 and entry.chance>0 then
        local name=self.records.name(g,"species",entry.species)
        if name then
          total=total+entry.chance
          slots[#slots+1]={species=name,min=entry.minLevel,max=entry.maxLevel}
          weights[#weights+1]=total
        end
      end
    end
    if total>0 then pools[#pools+1]={method=unovaMethods[method],slots=slots,weights=weights} end
  end
  if zone.id==424 then
    -- White Forest residents each contribute three independent weights.
    local city=g.player.services and g.player.services.city
    local forest=optional("src.core.game5.field.BlackCity")
    if city and city.forest and forest and forest.person and forest.encounterRate(g.cart,city)>0 then
      local entries={{},{},{}}
      for _,resident in ipairs(city.residents) do
        local row=forest.person(g.cart,resident.id)
        for i,list in ipairs(entries) do
          list[#list+1]={species=row.wild[i],minLevel=row.levels[i],maxLevel=row.levels[i],chance=row.rates[i]}
        end
      end
      for i,method in ipairs({1,2,4}) do add(method,entries[i]) end
    end
  elseif zone.encounter then
    local current=g.season or g.player.season or 1
    -- Only completion needs species that are absent this season.
    local seen={}
    for season=completion and 1 or current,completion and 4 or current do
      for method=1,7 do
        if data:rate(zone.encounter,method,season)>0 then
          local entries=data:wildSlots(zone.encounter,method,season)
          if completion then
            local key={method}
            for _,e in ipairs(entries) do
              key[#key+1]=e.species
              key[#key+1]=e.minLevel
              key[#key+1]=e.maxLevel
              key[#key+1]=e.chance
            end
            key=table.concat(key,":")
            if not seen[key] then add(method,entries);seen[key]=true end
          else add(method,entries) end
        end
      end
    end
  end
  if live and not completion then
    local mask=stormMask(g,zone.id)
    if mask~=0 then
      local slots,weights={},{}
      for i,row in ipairs(g.player.services.roamers) do
        if math.floor(mask/2^(i-1))%2==1 then
          local name=self.records.name(g,"species",row.mon.id)
          if name then
            slots[#slots+1]={species=name,level=row.mon.level}
            weights[#slots]=#slots
          end
        end
      end
      if #slots>0 then roamingPool(pools,slots,weights,stormMethods) end
    end
  end
  return pools
end

function DS:encounters(id, catalogue, localDex, completion)
  if self.generation==5 then
    local pools=unovaPools(self,id,completion,not catalogue)
    if pools then return pools end
  end
  local world, out = self.mod.world, {}
  if self.four and self.ids then
    -- Wild.roll checks the puzzle flags before rolling in the Alph halls.
    -- The habitat catalogue still describes what can eventually appear.
    local player = self.game.player
    if not catalogue and player and player.flags then
      local unown = optional("src.core.game4.Unown")
      if unown and unown.stirs and not unown.stirs({ map = self.ids.mapNumber(id), flags = player.flags }) then
        return out
      end
    end
    local bugs = contestPool(self, id, catalogue)
    if bugs then return bugs end
    local zone = optional("src.core.game4.safari.Zone")
    if zone and zone.map and self.ids.mapNumber(id) == zone.map then
      return safariPools(self, zone, catalogue)
    end
  end
  local bank,wild,sound,base,event,swarm
  if self.four then
    bank,wild,base=encounterBank(self,id)
    if completion and bank and wild.slots then event,swarm=outbreakAt(self,id) end
    if not catalogue or localDex then sound=self:regionalSound() end
  end
  local function add(terrain, method, key, value, variant)
    local result
    if variant then
      local dist, hours = {}, { MORN=6, DAY=12, NITE=22 }
      result = { chance=wild.slots(variant, terrain=="water", hours[value] or 12, dist), dist={} }
      for n, weight in pairs(dist) do
        local name = self.records.name(self.game, "species", n)
        if name then result.dist[name]=weight end
      end
    else
      local ok
      ok, result = pcall(world.effectiveEncounters, world, id, terrain, key and { [key] = value } or nil)
      if not ok or type(result) ~= "table" or type(result.dist) ~= "table" then return end
    end
    local slots, weights, total = {}, {}, 0
    if (result.chance or 0)<=0 then return end
    local levels,dist={},result.dist
    if bank and bank.u16 and bank.u8 then levels,dist=fieldLevels(self,variant or bank,result,value,sound) end
    local names = {}
    for species in pairs(dist) do names[#names + 1] = species end
    table.sort(names)
    for _, species in ipairs(names) do
      total = total + dist[species]
      local range=levels[species] or {}
      slots[#slots + 1], weights[#weights + 1] = { species = species, min=range.min, max=range.max }, total
    end
    if total > 0 then
      out[#out + 1] = { method = method, slots = slots, weights = weights, time = value and self.four and value or nil }
    end
  end
  if self.four then
    for _, period in ipairs(PERIODS) do add("grass", "WALK", "daytime", period) end
  else add("grass", "WALK") end
  add("water", "SURF")
  if self.four then
    if not catalogue then addRoamers(self,id,out) end
    addRods(self, bank, wild, out)
    if event then
      local active = self:swarmIndex()==event.seed
      local other = active and base or swarm.table(self.game.cart, event.player, event.map, base)
      local first = #out
      if event.kind==0 then
        for _, period in ipairs(PERIODS) do add("grass","WALK","daytime",period,other) end
      elseif event.kind==1 then
        add("water","SURF",nil,nil,other)
      else
        addRods(self,other,wild,out)
      end
      local kinds = { WALK=0, SURF=1, OLD=2, GOOD=2, SUPER=2 }
      for i,pool in ipairs(out) do
        if kinds[pool.method]==event.kind then
          pool.swarm, pool.during = event.seed, (i<=first)==active
        end
      end
    end
    addFieldPools(self, id, out)
  end
  return out
end

function DS:season()
  local player = self:player()
  return player and SEASONS[self.game.season or player.season or 1] or nil
end

function DS:refreshMarkers()
  if not self.stale then return end
  self.stale = nil
  self:overview(true)
end

-- The officer holds the rest of the team and the native field menu
-- removes the Bag until the catching phase ends.
-- The host snapshots the day at entry. Outside a live round use the
-- weekly schedule and the same daily completion flag as WorldAPI.weekly.
function DS:contestDay()
  local p = self.four and self.game.player
  if not p then return end
  if self:contestActive() then return p.contest.day end
  if p.contest or (p.flags and p.flags[tostring(0xAA7)]) then return end
  local world = self.mod.world
  local clock = world and world.clock and world:clock()
  local day = clock and clock.weekday
  if day == 2 or day == 4 or day == 6 then return day end
end

function DS:contestActive()
  local p = self.four and self.game and self.game.player
  if not p or not p.contest then return false end
  local contest = optional("src.core.game4.field.BugContest")
  return contest and contest.active(p) or false
end

function DS:useItem(id, slot)
  if self:contestActive() then return nil, "Bag unavailable during the Bug-Catching Contest" end
  if not self.usable or not self.usable[id] then return nil, "that item does nothing in the field" end
  -- Bag.useOne bypasses the native CHECK action and rejects blank paper.
  local n = self.four and self.inventory and self:number("item", id)
  if n and self.inventory.pocket(n) == 6 then
    if not slot and self:bagAction(id,"use") then return true end
    return nil,"cannot preview mail now"
  end
  return self.mod.world:useItem(id, slot and { slot = slot } or nil)
end

function DS:hasItemfinder()
  local items = self.save.inventory
  return (items.DOWSING_MACHINE or items.DOWSING_MCHN or items.ITEMFINDER or 0) > 0
end

-- HGSS searches a 35 by 35 square. In Black and White the directional
-- table has 32 columns but the last one always reports no signal. Its
-- vertical origin is asymmetric, with one extra tile to the south.
function DS:dowsingBounds()
  if self.generation==5 then return 15,11,12 end
  return 17,17,17
end

function DS:dowsingRadius()
  local width,_,south=self:dowsingBounds()
  return math.sqrt(width*width+south*south)
end

function DS:dowsingReached(x,y,tx,ty,progress)
  if self.generation==5 and self.game.player.rail~=nil then return false end
  local dx,dy=tx-x,ty-y
  local width,north,south=self:dowsingBounds()
  return math.abs(dx)<=width and dy>=-north and dy<=south and (not progress or
    dx*dx+dy*dy<=(width*width+south*south)*progress*progress)
end

function DS:radarSignals()
  self:refreshMarkers()
  local out, walker, markers = {}, self.world.player, self.markers
  if not (markers and walker.cellX and markers.mapId == self.world.map.id) then return out end
  for _, marker in ipairs(markers.rows) do
    if marker.kind == "hidden" and not marker.taken and
        self:dowsingReached(walker.cellX,walker.cellY,marker.x,marker.y) then
      out[#out + 1] = { dx = marker.x - walker.cellX, dy = marker.y - walker.cellY }
    end
  end
  return out
end

-- Read the native case once per card without committing polish or dates.
function DS:badgeShine()
  local card=optional("src.core.game5.CardData")
  if card and card.fade and self.game.player then return card.fade(self.game.player) end
end

-- Let the host resolve the badge animation, palette and cell from this cart.
function DS:drawBadge(G, id, x, y, owned, shine)
  if self.generation==5 then
    -- BadgeCase uses centered 32x64 cells and three polish palettes.
    local palette=owned and 4-math.min(2,math.floor((shine or 240)/96)) or 2
    self.badgeArt=self.badgeArt or {}
    -- Game5 exposes a cached cell renderer through DexDetail. Its keys
    -- omit the palette, so keep each polish level separate from the Dex.
    if self.badgeArt[palette]==nil then
      local detail=optional("src.core.game5.menu.DexDetail")
      local ok,art=pcall(function() return detail.art({cart=self.game.cart}) end)
      self.badgeArt[palette]=ok and art and art.cell or false
    end
    local cell=self.badgeArt[palette]
    if not cell or self.badgeArt.failed and self.badgeArt.failed[id] then return false end
    G.push("all")
    G.translate(x,y)
    G.scale(5/16,5/16)
    G.setColor(1,1,1,owned and 1 or .24)
    local ok=pcall(cell,"a/0/4/0",27,45,id,palette,0,0)
    G.pop()
    if not ok then
      self.badgeArt.failed=self.badgeArt.failed or {}
      self.badgeArt.failed[id]=true
    end
    return ok
  end
  if not self.badgeArt then
    self.badgeArt={path="a/0/4/9",tiles=46,cells=58,anims=59,colors=30,stride=4}
  end
  if self.badgeArt.failed then return false end
  G.push("all")
  G.translate(x,y)
  G.scale(0.625,0.625)
  G.setColor(1,1,1,owned and 1 or 0.24)
  local ok=pcall(function()
    require("src.core.game4.mail.Screen").sprite(self.game,self.badgeArt,id,0,0,0,0)
  end)
  G.pop()
  self.badgeArt.failed=not ok
  return ok
end

-- Only estimate reachability here. The field API rechecks script support,
-- party and map conditions at the actual tile before using a move.
function DS:surfRequirement()
  local p=self.game.player
  local flags=p.flags or {}
  if flags["2401"] or flags["2409"] then return "PATH BLOCKED" end
  for _,mon in ipairs(p.party or {}) do
    if not mon.egg then
      for _,id in ipairs(mon.moves or {}) do
        if id==57 then
          if not (p.badgeSet or {})["3"] then return "NEED BADGE" end
          return
        end
      end
    end
  end
  return "NEED SURF"
end

function DS:routeMoves()
  local p=self.game.player
  local badges,flags=p.badgeSet or {},p.flags or {}
  local moves={}
  for _,mon in ipairs(p.party or {}) do
    if not mon.egg then
      for _,id in ipairs(mon.moves or {}) do
        if id==15 and badges["1"] then moves[86]="cut" end
        if id==249 and badges["0"] then moves[85]="rock_smash" end
        if id==431 and badges["15"] and not flags["2401"] and not flags["2409"] then moves.climb=true end
        if id==127 and badges["7"] then moves.fall=true end
        if id==250 and badges["6"] then moves.pool=true end
      end
    end
  end
  if not self:surfRequirement() then moves.surf=true end
  return moves
end

function DS:unovaText(t)
  local g=self.game
  if g.mode~="dialogue" or not g.page or not g.script then return end
  local own=t.repelScript==g.script
  if not own and t.textSpeed~="fast" and t.textSpeed~="read" then return end
  local now=love.timer.getTime()
  if t.dialog~=g.page or not t.readAt then t.dialog,t.readAt=g.page,now end
  if not own and t.textSpeed=="read" then
    if g:printing() then t.readAt=now end
    if now<t.readAt+2 then return true end
  end
  if now>=t.readAt then
    self.mod.input:tap(g,"a")
    t.readAt=now+.2
  end
  return true
end

function DS:unovaRepel(t,x,y,mapId,upper,preview)
  local g,p=self.game,self.game.player
  if (t.encounters~="repel" and t.encounters~="both") or p.repelSteps or p.rail or g.script then return end
  local map=p.map
  if mapId then map=self.lifecycle.mapNumber(g,mapId) end
  if not map then return end
  local zone=g.field:zone(map)
  if not zone or not zone.encounter then return end
  -- WorldAPI encodes ground as false. Field.layer uses nil for ground
  -- and treats an explicit false as an invalid transition.
  if upper==nil then upper=p.upper end
  local nextTile={map=map,x=x,y=y,upper=upper or nil,services=p.services}
  local method=g.field:encounterMethod(nextTile)
  local season=g.season or p.season or (os.date("*t").month-1)%4+1
  if not method or (g.battle:rate(zone.encounter,method,season) or 0)<=0 then return end
  for _,id in ipairs({79,76,77}) do
    if self.inventory.count(p,id)>0 then
      if preview then return true end
      local item=self.records.name(g,"item",id)
      if item and self.mod.world:useItem(item) then
        self:refreshBag(p)
        if p.repelSteps then t.repelScript=g.script end
        return true
      end
    end
  end
end

function DS:advanceTravelText(t,game)
  -- Game4 sets prompt on the first page, but the choice only becomes
  -- interactive after the final page. Never queue a key across that edge.
  local beforeChoice=self.four and game.prompt and game.pages and game.pages[1] and game.advance
  if game.dialog and (not game.prompt or beforeChoice) and not game.choice and not game.list and not game.menu
      and not game.battle and (t.textSpeed=="read" or t.textSpeed=="fast") then
    local now=love.timer.getTime()
    if not t.readAt or t.dialog~=game.dialog then t.dialog,t.readAt=game.dialog,now+(t.textSpeed=="read" and 2 or 0) end
    if now>=t.readAt and (t.textSpeed=="fast" or not game:isPrinting()) then
      if beforeChoice then game:advance("z") else self.mod.input:tap(game,"a") end
      t.readAt=now+0.2
    elseif game:isPrinting() and t.textSpeed=="read" then t.readAt=now+2 end
    return true
  end
  t.dialog=nil
end

-- Game4 Turn:_escape compares raw speeds. A Smoke Ball or Run Away
-- makes the speed check unnecessary, so save Teleport PP in those cases.
function DS:preferTeleport(battle)
  local ally,foe=battle.ally,battle.foe
  if not ally or not foe or not ally.speed or not foe.speed or ally.speed>=foe.speed then return false end
  local holding=optional("src.core.game4.battle.Holding")
  local abilities=optional("src.core.game4.battle.Abilities")
  return holding and abilities and not holding.has(ally,63)
    and abilities.of(ally)~=abilities.RUN_AWAY
end

function DS:repelBefore(options,node)
  local g,p=self.game,self.game.player
  if not self.four or not self.origin or not node or not p or self:contestActive() or (p.repel or 0)>0
      or (options.encounters~="repel" and options.encounters~="both") then return end
  -- Wild.roll dispatches Safari encounters before the normal Repel check.
  local zone=p.safari and optional("src.core.game4.safari.Zone")
  if zone and zone.active(p) then return end
  local tile=(g.world:tile(p.map,node.x+self.origin.x,node.y+self.origin.y) or 0)%256
  if self.wild and self.wild.eligible then
    if not self.wild.eligible(tile,p.travel=="surf") then return end
  elseif tile~=2 and tile~=3 then return end
  -- Wild.step gates the Alph halls. World:encounter then reads the
  -- destination cell's encounter bank, even on a connected route.
  local unown = optional("src.core.game4.Unown")
  if unown and unown.stirs and not unown.stirs(p) then return end
  if self.maps and g.world.cell and self.wild and self.wild.table then
    local cell = g.world:cell(p.map,node.x+self.origin.x,node.y+self.origin.y)
    local row = cell and self.maps[cell.map]
    if not row or not row.land then return end
    local tables = g.world.encounters
    local bank = tables[row.land]
    if not bank then
      bank = self.wild.table(g.cart,row.land)
      tables[row.land] = bank
    end
    if bank.u8(p.travel=="surf" and 1 or 0)==0 then return end
  end
  for _,id in ipairs({79,76,77}) do
    if self.inventory.count(p,id)>0 and self.inventory.use(p,id,nil,g.cart) then
      self:refreshBag(p)
      return
    end
  end
end

-- Match Escape.teleport and Escape.dig without starting either move.
-- Two exits on the same route can share a name but land on different tiles.
function DS:fieldReturn(id)
  local p = self.four and self.game.player
  if not p then return end
  local dest
  if id == "teleport" then
    local spawns = optional("src.core.game4.field.Spawns")
    local spawn = spawns and (spawns[p.spawn] or spawns[1])
    dest = spawn and spawn.land
  elseif id == "dig" then
    local rope = optional("src.core.game4.field.Rope")
    if rope and rope.allowed(p) then dest = rope.target(self.game.world, p) end
  end
  if dest then return table.concat({p.map, dest.map, dest.x, dest.z}, ":"), dest.map end
end

function DS:ownsUnovaBike()
  return self.generation==5 and self.inventory and self.game and self.game.player
    and self.inventory.count(self.game.player,450)>0
end

-- Let the host enforce zone, tile, surf and dive restrictions. Retry a
-- rejected toggle only after moving or changing the requested pace.
function DS:unovaBike(state,mode)
  local p=self.game.player
  local ride=mode=="bike" or mode=="both"
  if ride==(p.cycling==true) then state.bikeAttempt=nil;return end
  if not self:ownsUnovaBike() or not self.mod.world.useFieldAction then return end
  local attempt=table.concat({p.map,p.x,p.y,mode},":")
  if state.bikeAttempt==attempt then return end
  state.bikeAttempt=attempt
  if self.unovaRide and not self.unovaRide.usable(self.game) then return end
  return self.mod.world:useFieldAction("bicycle")
end

-- Game5's world API lists Dive on the surface only, and omits Flash.
-- Use the party menu's move event for these cases, including its final
-- checks on the return tile. Recheck the live state on touch release.
function DS:unovaFieldMove(action)
  local g, services = self.game, self.unovaServices
  local p = g and g.player
  if self.generation ~= 5 or not (services and services.user and self.unovaMoves
      and self.unovaMoves.use and p and p.services and g.field and g.event
      and g.mode == "field" and g.background == "field" and not g.script
      and not g.cannonFlight and g.quickSaveAllowed and g:quickSaveAllowed()) then return end
  local id
  if action == "dive" and p.services.dive and self.unovaDive and self.unovaDive.valid
      and self.unovaDive.valid(p.services) then
    local zone = g.field:zone(p.map)
    if zone and zone.id >= 241 and zone.id <= 244 then id = 291 end
  elseif action == "flash" and self.unovaDark and self.unovaDark.uses and self.unovaDark.lit
      and not self.unovaDark.lit(p) and self.unovaDark.uses(g.field,p) then
    id = 148
  end
  if id then return services.user(p,id), id end
end

function DS:useUnovaFieldMove(action)
  local mon, id = self:unovaFieldMove(action)
  if not mon then return nil, "field move unavailable" end
  self.game:event(self.unovaMoves.use,id,mon)
  return true
end

function DS:toolUnlocked(def)
  if def.item then return not self:contestActive() and (self.save.inventory[def.item] or 0) > 0 end
  if not def.move then return false end
  for _, mon in ipairs(self.save.party) do
    if not mon.egg and not mon.isEgg then
      for _, move in ipairs(mon.moves or {}) do if move.id == def.move then return true end end
    end
  end
  return false
end

return DS
