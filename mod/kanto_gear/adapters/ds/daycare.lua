return function(DS, optional)
  local GENDER = { [0] = "male", [1] = "female" }

  local function moveIds(self, moves)
    local out = {}
    for _, move in ipairs(moves or {}) do
      local id = self.records.name(self.game, "move", type(move) == "table" and move.id or move)
      if id then out[#out + 1] = id end
    end
    return out
  end

  local function names(self, ids)
    local out = {}
    for index, id in ipairs(ids) do out[index] = (self.data.moves[id] or {}).name or id end
    return out
  end

  local function shown(self, native, player)
    local number = native.species or native.id
    local species = self.records.name(self.game, "species", number)
    local def = self.data.pokemon[species] or {}
    local shiny = native.shiny == true
    if self.four and self.shinyRules then shiny = self.shinyRules.native(player, native) end
    return { species = species, speciesId = number, form = native.form, shiny = shiny, native = native,
      isEgg = native.egg == true, egg = native.egg == true or nil,
      gender = native.gender == 0 and "M" or native.gender == 1 and "F" or nil }, def
  end

  -- A preview must not create an Egg, roll a personality or emit a gift event.
  local twins = { [29]=32, [314]=313 }
  local incense = { [360]={255,202}, [298]={254,183}, [439]={314,122},
    [438]={315,185}, [446]={316,143}, [458]={317,226}, [406]={318,315},
    [440]={319,113}, [433]={320,358} }

  local function offspring(self, care)
    local cart, a, b = self.game.cart, care.mons[1], care.mons[2]
    local runtime = optional("src.mods.Runtime")
    if not cart.baby or runtime and runtime.wants("pokemon.before_give") then return end
    local mother, father = a, b
    if a.species == 132 or b.species ~= 132 and b.gender == 1 then mother, father = b, a end
    local baby = cart:baby(mother.species)
    local other = twins[baby]
    if other and care.egg and math.floor(care.egg / 32768) % 2 == 1 then baby = other end
    if baby == 490 then baby = 489 end
    local need = incense[baby]
    if need and a.item ~= need[1] and b.item ~= need[1] then baby = need[2] end
    local function species(id)
      local key = self.records.name(self.game, "species", id)
      return self.data.pokemon[key]
    end
    local def = species(baby)
    if not def then return end
    if other and not care.egg then
      local alt = species(other)
      if alt then return { speciesName = def.name .. " / " .. alt.name } end
      return
    end
    local preview = { species = def.id, speciesName = def.name }
    if care.egg then return preview end
    if father.species == 132 and mother.gender ~= 1 then mother, father = father, mother end
    local Data = optional("src.core.game4.battle.Data")
    local Machines = optional("src.core.game4.Machines")
    if not (Data and Data.learn and Machines and cart.eggMoves) then return preview end
    local moves = Data.learnset(cart, baby, 1)
    local function inherit(list)
      local allowed = {}
      for _, id in ipairs(list) do allowed[id] = true end
      for _, id in ipairs(father.moves) do if allowed[id] then Data.learn(moves, id) end end
    end
    inherit(cart:eggMoves(baby))
    local child = { species=baby, form=mother.form, moves=moves }
    for _, id in ipairs(father.moves) do
      for slot, move in ipairs(Machines) do
        if id == move and self.inventory.canTeach(cart, 327 + slot, child) then Data.learn(moves, id) end
      end
    end
    local shared = {}
    for _, row in ipairs(self:formData(def.id, mother.form).learnset) do
      for _, id in ipairs(mother.moves) do if row.number == id then shared[#shared + 1] = id end end
    end
    inherit(shared)
    if baby == 172 and (a.item == 236 or b.item == 236) then Data.learn(moves, 344) end
    preview.moves = names(self, moveIds(self, moves))
    return preview
  end

  -- Unova rolls the species at collection. Read the parents and ROM
  -- tables only, leaving both the gift hooks and the RNG untouched.
  local keepsForm = { [412]=true, [413]=true, [422]=true, [423]=true, [550]=true }
  local function unovaOffspring(self, a, b)
    local data = self.game.battle.data
    local runtime = optional("src.mods.Runtime")
    if not data.cart.member or runtime and runtime.wants("pokemon.before_give") then return end
    if a.gender == 1 then a, b = b, a end
    if b.gender == 0 then a, b = b, a end
    if a.id == 132 and b.gender == nil then a, b = b, a end
    local lead = b.id == 132 and a or b
    local first = lead.id
    if first > 649 then return end
    local function species(id)
      return self.data.pokemon[self.records.name(self.game, "species", id)]
    end
    local pair = (first == 29 or first >= 32 and first <= 34) and 29
      or (first == 313 or first == 314) and 314
    if pair then return { speciesName = species(pair).name .. " / " .. species(twins[pair]).name } end
    local function word(bytes, offset)
      local lo, hi = bytes:byte(offset, offset + 1)
      if hi then return lo + 256 * hi end
    end
    local id = first == 490 and 489 or word(data.cart:member("a/0/2/0", first), 1)
    if not id then return end
    local need = incense[id]
    if need and a.item ~= need[1] and b.item ~= need[1] then id = need[2] end
    local def = species(id)
    if not def then return end
    local learn = data:personal(id, keepsForm[first] and lead.form or nil).learn
    local moves, paternal, maternal, allowed = {}, {}, {}, {}
    local function add(move)
      if move == 0 then return end
      for _, known in ipairs(moves) do if known == move then return end end
      if #moves == 4 then table.remove(moves, 1) end
      moves[#moves + 1] = move
    end
    for _, row in ipairs(learn) do
      if row.level > 1 then break end
      add(row.id)
    end
    local list = data.cart:member("a/1/2/3", id)
    for i = 1, math.min(word(list, 1) or 0, math.floor(#list / 2) - 1) do
      allowed[word(list, 2*i + 1)] = true
    end
    for _, move in ipairs(a.moves) do
      paternal[move.id] = true
      if allowed[move.id] then add(move.id) end
    end
    for _, move in ipairs(b.moves) do maternal[move.id] = true end
    for _, row in ipairs(learn) do
      if paternal[row.id] and maternal[row.id] then add(row.id) end
    end
    if not self.eggMachines then
      local machines = {}
      for item = 328, 626 do
        local move = self.inventory.info(data.cart, item).machine
        if move and not machines[move] then machines[move] = item end
      end
      self.eggMachines = machines
    end
    for _, move in ipairs(a.moves) do
      local item = self.eggMachines[move.id]
      if item and self.inventory.learns(data.cart, id, item) then add(move.id) end
    end
    if id == 172 and (a.item == 236 or b.item == 236) then add(344) end
    return { species = def.id, speciesName = def.name, moves = names(self, moveIds(self, moves)) }
  end

  local function boarder(self, Daycare, player, key, native, from, now)
    local mon, def = shown(self, native, player)
    local learned, forgotten, after = {}, {}, moveIds(self, native.moves)
    if self.four then learned, forgotten, after = Daycare.learnedMoves(after, self:formData(mon.species, native.form).learnset, from, now) end
    local nickname = native.nickname
    return { key = key, mon = mon, name = nickname and nickname ~= "" and nickname or def.name, gender = GENDER[native.gender],
      levelFrom = from, levelNow = now, after = names(self, after), learned = names(self, learned),
      forgotten = names(self, forgotten) }
  end

  -- Game4 stops at the first ready Egg, then hatches the first zero
  -- counter in party order. Jump between cycle boundaries on a copy so
  -- later slots also account for interrupted cycles and newly warm allies.
  local function forecast(Egg, cart, player, steps)
    local count, limit = 0, 0
    for _, mon in ipairs(player.party) do
      if mon.egg then
        if not mon.eggCycles or mon.eggCycles < 0 or mon.eggCycles > 255 then return end
        count, limit = count + 1, math.max(limit, mon.eggCycles)
      end
    end
    if count < 2 then return end
    local shadow = { party = {}, eggSteps = 0 }
    for i, mon in ipairs(player.party) do
      shadow.party[i] = { species = mon.species, ability = mon.ability,
        egg = mon.egg, eggCycles = mon.eggCycles }
    end
    local ready = { eggCycles = 0 }
    local cycle = Egg.left(cart, shadow, ready)
    local elapsed = Egg.left(cart, player, ready)
    for _ = 1, limit + count do
      shadow.eggSteps = cycle - 1
      if Egg.step(cart, shadow) then
        local hatched, slot = Egg.due(shadow)
        if not hatched then return end
        steps[player.party[slot]] = elapsed
        hatched.egg, hatched.eggCycles = nil, nil
        count = count - 1
        if count == 0 then return end
      end
      elapsed = elapsed + cycle
    end
  end

  function DS:eggProgress(player, native, steps)
    if not self.four then
      local breeding = optional("src.core.game5.Breeding")
      local cycles = native.friendship
      if cycles and breeding and breeding.left then return cycles, breeding.left(self.game, native) end
      return cycles
    end
    local cycles = native.eggCycles
    if not cycles then return end
    local Egg = optional("src.core.game4.field.Egg")
    if Egg and Egg.left then
      if steps and Egg.step and Egg.due then
        if not next(steps) then forecast(Egg, self.game.cart, player, steps) end
        if steps[native] then return cycles, steps[native] end
      end
      return cycles, Egg.left(self.game.cart, player, native)
    end
    local ticks = cycles
    for _, mon in ipairs(player.party or {}) do
      if not mon.egg and (mon.ability == 40 or mon.ability == 49) then
        ticks = math.ceil(cycles / 2)
        break
      end
    end
    return cycles, math.max(0, (ticks + 1) * 255 - (player.eggSteps or 0))
  end

  -- DayCare.give decides the number of rolls at collection. The
  -- boarders can change or leave before the egg hatches.
  function DS:internationalPair()
    local player=self:player()
    if not self.four then
      local pair = player and player.services and player.services.care
      return pair and pair[1] and pair[2] and (pair[1].mon.language or 2) ~= (pair[2].mon.language or 2)
    end
    local pair=player and player.daycare and player.daycare.mons
    return pair and pair[1] and pair[2] and (pair[1].language or 2)~=(pair[2].language or 2)
  end

  function DS:internationalBreeding()
    if not self:internationalPair() then return false end
    if not self.four then
      local breeding = optional("src.core.game5.Breeding")
      local player = self:player()
      local pair = player.services.care
      return breeding and breeding.compatibility(self.game.battle.data, player, pair[1].mon, pair[2].mon) > 0
    end
    local care=optional("src.core.game4.field.DayCare")
    return care and care.chance and care.chance(self.game.cart,self:player())>0
  end

  -- Stable across party sorting, storage and reload. Never annotate
  -- the native record or expose the egg's contents through the UI.
  function DS:eggHuntKey(slot)
    local player=self:player()
    local party=player and player.party
    local mon=party and party[slot or #party]
    if not mon or not slot and not mon.egg or not mon.pid then return end
    local species = mon.species or mon.id
    if not species then return end
    return species..":"..mon.pid..":"..table.concat(mon.ivs or {},":")
  end

  -- Unova changes moves on level-up. Save at most two original lists in
  -- Gear's save data so they roll back with the corresponding game slot.
  local function boarderKey(entry)
    local mon = entry.mon
    if mon.pid and mon.id and entry.level then
      return table.concat({mon.pid, mon.id, entry.level}, "_")
    end
  end

  local function savedMoves(saved, key)
    local ids = key and type(saved) == "table" and saved[key]
    if type(ids) ~= "table" or #ids < 1 or #ids > 4 then return end
    for i = 1, #ids do if type(ids[i]) ~= "string" then return end end
    return ids
  end

  function DS:rememberCareMoves(player)
    local care = player.services and player.services.care
    if not care or not care[1] then return end
    local previous = self.careEntries
    if previous and previous[1] == care[1] and previous[2] == care[2] then return end
    self.careEntries = {care[1], care[2]}
    local save = self.mod.save
    local stored = save and save.get and save:get("unova_care_moves")
    local nextMoves, records, changed = {}, {}, false
    for _, entry in ipairs(care) do
      local key = boarderKey(entry)
      local moves = self.careMoves and self.careMoves[entry]
      if not moves then
        moves = savedMoves(stored, key)
        if entry.mon.level == entry.level then
          moves = moveIds(self, entry.mon.moves)
          changed = true
        end
      end
      nextMoves[entry] = moves
      if key and moves then records[key] = moves end
    end
    self.careMoves = nextMoves
    if changed and save and save.set then save:set("unova_care_moves", records) end
  end

  local function difference(a, b)
    local out = {}
    for _, id in ipairs(a) do
      local found = false
      for _, other in ipairs(b) do
        if id == other then found = true; break end
      end
      if not found then out[#out + 1] = id end
    end
    return out
  end

  function DS:dayCare(Daycare, revealEgg)
    local player = self:player()
    local input = { generation = self.generation, parents = {}, eggs = {}, partyMax = 6, partyCount = 0,
      place = self:mapName(self.four and "ROUTE_34" or "ZONE_321") }
    if not player then return input end
    input.partyCount = #(player.party or {})
    if self.four then
      self.shinyRules = self.shinyRules or optional("src.core.game4.battle.Shiny")
      local Care = optional("src.core.game4.field.DayCare")
      local care = type(player.daycare) == "table" and type(player.daycare.mons) == "table" and player.daycare
      if Care and care then
        for index, record in ipairs(care.mons) do
          local level = record.level
          input.parents[index] = boarder(self, Daycare, player, index, record, level,
            level + Care.growth(self.game.cart, player, index))
        end
        input.eggWaiting = care.egg ~= nil
        if #care.mons == 2 then
          input.compatibilityValue = Care.compatibility(self.game.cart, player)
          if revealEgg and input.compatibilityValue > 0 then input.egg = offspring(self, care) end
          input.stepsToCheck = Daycare.gen3StepsToCheck(care.mons[2].boarded)
        end
      end
    else
      local Breeding = optional("src.core.game5.Breeding")
      local state = type(player.services) == "table" and player.services or {}
      local care = type(state.care) == "table" and state.care or {}
      -- The Route 3 counter script (856) checks flag 153 before it
      -- accepts a second boarder. Preserve existing pairs on imported saves.
      input.singleSlot = #care < 2 and not (player.flags and player.flags[153])
      self:rememberCareMoves(player)
      for index, row in ipairs(care) do
        local parent = boarder(self, Daycare, player, index, row.mon, row.level or row.mon.level, row.mon.level)
        local before = self.careMoves[row]
        if before and row.mon.level > row.level then
          local current = moveIds(self, row.mon.moves)
          parent.learned = names(self, difference(current, before))
          parent.forgotten = names(self, difference(before, current))
        end
        parent.unknownMoves = not before
        input.parents[index] = parent
      end
      input.eggWaiting = state.eggWaiting == true
      if #care == 2 and Breeding then
        input.compatibilityValue = Breeding.compatibility(self.game.battle.data, player, care[1].mon, care[2].mon)
        if revealEgg and input.compatibilityValue > 0 then
          input.egg = unovaOffspring(self, care[1].mon, care[2].mon)
        end
        input.stepsToCheck = 17 - (state.eggSteps or 0) % 17
        input.interval = 17
      end
    end
    local rules = not self.four and optional("src.core.game5.battle.Gear")
    for _, mon in ipairs(self.save.party) do
      if not mon.isEgg then
        local ability = rules and rules.ability(self.game.battle, mon.native) or mon.abilityId
        if ability == 40 or ability == 49 or ability == "MAGMA_ARMOR" or ability == "FLAME_BODY" then
          input.hatchBoost = true
          break
        end
      end
    end
    local estimates = {}
    for slot, native in ipairs(player.party or {}) do
      if native.egg then
        local mon, def = shown(self, native, player)
        local cycles, steps = self:eggProgress(player, native, estimates)
        input.eggs[#input.eggs + 1] = { slot = slot, mon = mon, cycles = cycles, steps = steps, speciesName = def.name }
      end
    end
    return input
  end
end
