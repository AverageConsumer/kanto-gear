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

  local function boarder(self, Daycare, player, key, native, from, now)
    local mon, def = shown(self, native, player)
    local learned, forgotten, after = {}, {}, moveIds(self, native.moves)
    if self.four then learned, forgotten, after = Daycare.learnedMoves(after, def.learnset, from, now) end
    local nickname = native.nickname
    return { key = key, mon = mon, name = nickname and nickname ~= "" and nickname or def.name, gender = GENDER[native.gender],
      levelFrom = from, levelNow = now, after = names(self, after), learned = names(self, learned),
      forgotten = names(self, forgotten) }
  end

  function DS:dayCare(Daycare)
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
          input.stepsToCheck = Daycare.gen3StepsToCheck(care.mons[2].boarded)
        end
      end
    else
      local Breeding = optional("src.core.game5.Breeding")
      local state = type(player.services) == "table" and player.services or {}
      local care = type(state.care) == "table" and state.care or {}
      for index, row in ipairs(care) do
        input.parents[index] = boarder(self, Daycare, player, index, row.mon, row.level or row.mon.level, row.mon.level)
      end
      input.eggWaiting = state.eggWaiting == true
      if #care == 2 and Breeding then
        input.compatibilityValue = Breeding.compatibility(self.game.battle.data, player, care[1].mon, care[2].mon)
        input.stepsToCheck = 17 - (state.eggSteps or 0) % 17
        input.interval = 17
      end
      self.hatchSteps = state.hatchSteps or 0
    end
    local warm = false
    for _, mon in ipairs(self.save.party) do
      warm = warm or not mon.isEgg and (mon.abilityId == "MAGMA_ARMOR" or mon.abilityId == "FLAME_BODY")
    end
    input.hatchBoost = warm or nil
    for slot, native in ipairs(player.party or {}) do
      if native.egg then
        local mon, def = shown(self, native, player)
        local cycles = self.four and native.eggCycles or not self.four and native.friendship or 0
        local ticks = warm and math.ceil(cycles / 2) or cycles
        local steps
        if self.four then steps = (ticks + 1) * 255 - (player.eggSteps or 0)
        else steps = math.max(0, ticks * 257 - self.hatchSteps) end
        input.eggs[#input.eggs + 1] = { slot = slot, mon = mon, cycles = cycles, steps = math.max(0, steps), speciesName = def.name }
      end
    end
    return input
  end
end
