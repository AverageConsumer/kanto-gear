return function(
  Discovery, THEME, areaName, assist, compat, displayRuntime,
  drawSprite, guideData, mod, session
)
  function compat.typeEffectiveness(moveType, defenderTypes, chart)
    if not (moveType and defenderTypes and defenderTypes[1] and chart) then
      return nil
    end
    local multiplier = 10
    for _, row in ipairs(chart.matchups or {}) do
      if row.attacker == moveType then
        for _, defenderType in ipairs(defenderTypes) do
          if row.defender == defenderType then
            multiplier = math.floor(multiplier * row.multiplier / 10)
            break
          end
        end
      end
    end
    return multiplier
  end

  function compat.enemyDvs(mon)
    local source = type(mon) == "table" and mon.dvs
    if type(source) ~= "table" then return nil end
    local out = {}
    for _, key in ipairs({ "attack", "defense", "speed", "special" }) do
      local value = tonumber(source[key])
      if not value or value % 1 ~= 0 or value < 0 or value > 15 then return nil end
      out[key] = value
    end
    local hp = tonumber(source.hp)
    if hp == nil then
      hp = (out.attack % 2) * 8 + (out.defense % 2) * 4
        + (out.speed % 2) * 2 + (out.special % 2)
    end
    if hp % 1 ~= 0 or hp < 0 or hp > 15 then return nil end
    out.hp = hp
    return out
  end

  -- Game path [Gen 1/2/3]: Dex entries use Gen 1 text keys, Gen 2 two-part text/encoded imperial units, or projected Gen 3 metric fields.
  function compat.enemyInfo(enemy, data, save, mon)
    enemy, data = enemy or {}, data or {}
    local species = enemy.species
    local def = enemy.dexForm or species and data.pokemon and data.pokemon[species] or {}
    local entry = compat.isGen2()
      and data.gen2Pokedex and data.gen2Pokedex.entries
      and data.gen2Pokedex.entries[species] or def.dexEntry
    local dex = save and save.pokedex or {}
    local seen, caught = dex.seen or {}, compat.caughtDex(save)
    local info = {
      species = species,
      name = enemy.name or def.name or species or "-",
      level = enemy.level,
      dex = entry and entry.dex or def.dex,
      types = {},
      seen = species and not not seen[species] or false,
      caught = species and not not caught[species] or false,
      dvs = compat.enemyDvs(mon or enemy),
      weak = {}, resist = {},
      kind = entry and entry.kind,
      description = {},
    }
    local live = displayRuntime.ds and displayRuntime.ds.four and enemy.battleTypes
    for _, typeId in ipairs(live or def.types or {}) do
      if typeId ~= info.types[#info.types] then
        info.types[#info.types + 1] = typeId
      end
    end
    if entry then
      local heightM, height = tonumber(entry.heightM), tonumber(entry.height)
      if displayRuntime.ds then
        info.heightValue, info.weightValue = entry.heightText or "--", entry.weightText or "--"
        local ds=displayRuntime.ds
        if ds.four and def.index==487 and info.caught then
          local p=ds:player()
          local first=p and (p.seenForms or {})["487"]
          if (enemy.look and enemy.look.form or first and first[1])==1 then
            info.heightValue,info.weightValue=ds:text(814,487) or info.heightValue,ds:text(812,487) or info.weightValue
          end
        end
        info.height, info.weight = "HEIGHT " .. info.heightValue, "WEIGHT " .. info.weightValue
      elseif heightM then
        info.heightValue = ("%.1f M"):format(heightM)
        info.weightValue = ("%.1f KG"):format(tonumber(entry.weightKg) or 0)
        info.height = THEME:format("HEIGHT %.1f M", heightM)
        info.weight = THEME:format("WEIGHT %.1f KG",
          tonumber(entry.weightKg) or 0)
      elseif compat.isGen2() and height then
        info.heightValue = ("%d FT %d IN"):format(math.floor(height / 100), height % 100)
        info.weightValue = ("%.1f LB"):format((tonumber(entry.weight) or 0) / 10)
        info.height = THEME:format("HEIGHT %d FT %d IN",
          math.floor(height / 100), height % 100)
        info.weight = THEME:format("WEIGHT %.1f LB",
          (tonumber(entry.weight) or 0) / 10)
      elseif entry.heightFt then
        info.heightValue = ("%d FT %d IN"):format(tonumber(entry.heightFt) or 0,
          tonumber(entry.heightIn) or 0)
        info.weightValue = ("%.1f LB"):format((tonumber(entry.weight) or 0) / 10)
        info.height = THEME:format("HEIGHT %d FT %d IN",
          tonumber(entry.heightFt) or 0, tonumber(entry.heightIn) or 0)
        info.weight = THEME:format("WEIGHT %.1f LB",
          (tonumber(entry.weight) or 0) / 10)
      end
      local source = compat.isGen2()
        and table.concat({ entry.text or "", entry.text2 or "" }, " ")
        or (data.text and data.text[entry.text]) or entry.text or ""
      info.descriptionText = source
      info.description = THEME:descriptionLines(source, 24, nil, 206)
    end
    local attackers = {}
    for _, row in ipairs((data.type_chart or {}).matchups or {}) do
      attackers[row.attacker] = true
    end
    for typeId in pairs(attackers) do
      local multiplier = compat.typeEffectiveness(
        typeId, info.types, data.type_chart)
      local list = multiplier and multiplier > 10 and info.weak
        or multiplier and multiplier < 10 and info.resist
      if list then
        list[#list + 1] = { type = typeId, multiplier = multiplier }
      end
    end
    table.sort(info.weak, function(a, b)
      if a.multiplier ~= b.multiplier then return a.multiplier > b.multiplier end
      return tostring(a.type) < tostring(b.type)
    end)
    table.sort(info.resist, function(a, b)
      if a.multiplier ~= b.multiplier then return a.multiplier < b.multiplier end
      return tostring(a.type) < tostring(b.type)
    end)
    return info
  end

  -- Game path [Gen 2 vs Gen 1]: grass/water/tree/rock tables and fish groups are separate in Gen 2; Gen 1 uses encounters and superRod maps.
  function displayRuntime.pokedexMapIds()
    local data, found = session.game.data or {}, {}
    local function add(source)
      for id in pairs(source or {}) do found[id] = true end
    end
    if displayRuntime.ds then
      add(session.game.save.visited)
      add(mod.save:get("achievement_visits", {}))
    elseif compat.isGen2() then
      local encounters = data.gen2Encounters or {}
      add(encounters.grass)
      add(encounters.water)
      add(encounters.trees)
      add(encounters.rocks)
      for id, def in pairs(data.gen2Maps or {}) do
        if def.fishGroup then found[id] = true end
      end
    else
      add(data.encounters)
      add(data.field and data.field.superRod)
    end
    local ids = {}
    for id in pairs(found) do ids[#ids + 1] = id end
    table.sort(ids, function(a, b) return tostring(a) < tostring(b) end)
    return ids
  end

  -- Game path [Gen 3]: native Dex revision and regional/national numbering control invalidation and which species are listed.
  function displayRuntime.pokedexData()
    local state = displayRuntime.pokedex
    if displayRuntime.gen3 and state.nativeRevision ~= displayRuntime.gen3.dexRevision then
      state.data, state.nativeRevision = nil, displayRuntime.gen3.dexRevision
    end
    local ds=displayRuntime.ds
    local regional
    if ds and (ds.four or ds.generation==5) then
      local player=ds:player()
      local unlocked=player and player.nationalDex==true or false
      if state.owner~=player or state.unlocked~=unlocked then
        displayRuntime.closeDexResearch()
        state.query,state.results,state.queryOwner,state.queryRegion=nil,nil,nil,nil
        state.lookRows,state.lookQuery,state.lookSpecies=nil,nil,nil
        state.owner,state.unlocked=player,unlocked
        state.national,state.data,state.page,state.selected=unlocked,nil,1,nil
        state.view="index"
      end
      local numbers
      if player then
        if ds.four then numbers=ds:johtoNumbers() else numbers=ds:unovaNumbers() end
      end
      state.switchDex=numbers and (unlocked or assist("unknown_species"))
      if not state.switchDex then state.national=false end
      if not state.national then regional=numbers end
      -- A live regional broadcast replaces four grass slots on this
      -- map. Do not retain that mix after tuning out or leaving.
      local sound=ds.four and ds:regionalSound()
      local broadcast=sound and (session.mapId or "")..":"..sound
      local swarm=ds.four and ds:swarmIndex()
      local season=ds.generation==5 and ds:season()
      if state.season~=season or state.swarm~=swarm or state.regional~=regional or state.dsRevision~=ds.dexRevision or state.broadcast~=broadcast then
        state.season=season
        state.swarm, state.broadcast=swarm, broadcast
        state.regional,state.dsRevision,state.data=regional,ds.dexRevision,nil
        state.habitatPlan=nil
      end
    end
    if state.data then return state.data end
    if displayRuntime.ds then displayRuntime.ds:loadSpecies() end
    local save, data = session.game.save or {}, session.game.data or {}
    local seen = save.pokedex and save.pokedex.seen or {}
    local caught = compat.caughtDex(save)
    local habitats = {}
    for _, row in ipairs(guideData(displayRuntime.pokedexMapIds()).rows) do
      habitats[row.species] = row
    end
    local entries, caughtCount = {}, 0
    for species, def in pairs(data.pokemon or {}) do
      local number=tonumber(def.dex)
      if regional then number=regional[number] end
      if number and (not displayRuntime.gen3
          or displayRuntime.gen3:dexNumber(species) ~= nil) then
        local owned = caught[species] == true
        entries[#entries + 1] = {
          species = species, dex = displayRuntime.gen3 and displayRuntime.gen3:dexNumber(species) or number,
          name = displayRuntime.knownSpecies(species)
            and (def.name or tostring(species):gsub("_", " ")) or "???",
          seen = owned or seen[species] == true, caught = owned,
          revealed = displayRuntime.knownSpecies(species),
          habitat = habitats[species],
        }
        if owned then caughtCount = caughtCount + 1 end
      end
    end
    table.sort(entries, function(a, b)
      if a.dex ~= b.dex then return a.dex < b.dex end
      return tostring(a.species) < tostring(b.species)
    end)
    local bySpecies = {}
    for index, entry in ipairs(entries) do
      entry.index, bySpecies[entry.species] = index, entry
    end
    state.data = { entries = entries, bySpecies = bySpecies,
      caught = caughtCount, total = #entries }
    return state.data
  end

  function displayRuntime.pokedexMoveRows(def)
    local rows = {}
    local function add(moveId, method)
      local move = session.game.data.moves and session.game.data.moves[moveId] or {}
      local typeId = move.type or "NORMAL"
      rows[#rows + 1] = {
        id = moveId, name = move.name or tostring(moveId):gsub("_", " "),
        method = method, type = typeId, type2 = typeId,
        typeLabel = THEME:typeName(typeId, mod.content),
        type2Label = THEME:typeName(typeId, mod.content),
      }
    end
    for _, moveId in ipairs(def.level1Moves or {}) do
      add(moveId, THEME:translate("START"))
    end
    for _, row in ipairs(def.learnset or def.levelMoves or {}) do
      add(row.move or row.id, THEME:format("L%d", row.level or 1))
    end
    for _, moveId in ipairs(def.tmhm or {}) do add(moveId, THEME:translate("TM/HM")) end
    return rows
  end

  function displayRuntime.habitatMethods()
    if displayRuntime.ds and displayRuntime.ds.generation==5 then
      local available=displayRuntime.explorerMethods()
      local reasons={}
      if not available.SURF then reasons.SURF="NEED SURF" end
      if not available.FISH then reasons.FISH="NEED SUPER ROD" end
      if not available.PHENOMENON then reasons.PHENOMENON="NEED BADGE" end
      reasons["SURF RIPPLE"]=reasons.SURF or reasons.PHENOMENON
      reasons["FISH RIPPLE"]=reasons.FISH or reasons.PHENOMENON
      return reasons
    end
    local save = session.game.save or {}
    if displayRuntime.ds and displayRuntime.ds.four then
      local badges = displayRuntime.ds.game.player.badgeSet or {}
      local reasons = displayRuntime.Habitats.methods(save, session.game.data.items or {}, badges["3"])
      if not badges["0"] and not reasons["ROCK SMASH"] then reasons["ROCK SMASH"] = "NEED BADGE" end
      return reasons
    end
    -- Game path [Gen 1/2/3]: Surf uses each generation's badge and field-move requirements.
    local surfBadge = compat.isGen2() and THEME.fieldTools.gen2Badge(save, "FOG")
      or not compat.isGen2() and (tonumber((save.inventory or {}).SOULBADGE) or 0) > 0
    return displayRuntime.gen3 and displayRuntime.gen3:habitatMethods()
      or displayRuntime.Habitats.methods(save, session.game.data.items or {}, surfBadge)
  end

  function displayRuntime.pokedexHabitatPlan(selected)
    Discovery.current()
    local state, now = displayRuntime.pokedex, love.timer.getTime()
    local mode = Discovery.current().signature
    local period = compat.timePeriod(session.game.world) or "DAY"
    local ds = displayRuntime.ds
    local swarm = ds and ds.four and ds:swarmIndex() or nil
    local contestDay = ds and ds.four and ds:contestDay() or nil
    local safariArea = ds and ds.four and ds:safariArea() or nil
    local cached = state.habitatPlan
    if cached and cached.safariArea == safariArea and cached.contestDay == contestDay and cached.swarm == swarm
        and cached.source == selected and cached.map == session.mapId and cached.mode == mode
        and cached.period == period and now < cached.refreshAt then return cached end
    local visited = mod.save:get("achievement_visits", {})
    if type(visited) ~= "table" then visited = {} end
    local methods = displayRuntime.habitatMethods()
    local plan = displayRuntime.Habitats.plan(
      Discovery.filter(selected.habitat and selected.habitat.appearances, function(row)
        return displayRuntime.knownMap(row.mapId)
      end), session.mapId, period, visited, methods, swarm, contestDay, safariArea)
    plan.swarm, plan.contestDay, plan.safariArea = swarm, contestDay, safariArea
    plan.source, plan.map, plan.period, plan.refreshAt, plan.mode = selected, session.mapId, period, now + 0.5, mode
    state.habitatPlan = plan
    if not cached or cached.signature ~= plan.signature then session.dirty = true end
    return plan
  end

  function displayRuntime.drawAchievementPokemon(mon, x, y, size)
    return drawSprite(mon.species, "front", x, y, size, size, nil, nil, true)
  end

  function displayRuntime.pokedexPokemon(species, name, look, def)
    local info = Discovery.dex(compat.enemyInfo({ species = species, name = name, look = look, dexForm = def }, session.game.data, session.game.save), session.discoveryPolicy)
    info.type = info.types[1]
    info.type2 = info.types[2] or info.type
    info.typeLabel = info.type and THEME:typeName(info.type, mod.content)
    info.type2Label = info.type2 and THEME:typeName(info.type2, mod.content)
    info.kind = info.kind or THEME:translate("UNKNOWN")
    info.height, info.weight = info.heightValue or "--", info.weightValue or "--"
    if info.descriptionText then info.description = THEME:pokedexDescriptionLines(info.descriptionText) end
    if #info.description == 0 then info.description = { THEME:translate("NO RESEARCH DATA AVAILABLE.") } end
    return info
  end

  function displayRuntime.closeDexResearch()
    local state=displayRuntime.pokedex
    if state.research and state.research.image then state.research.image:release() end
    state.research=nil
  end

  -- Keep the full Dex available to Home and the Store. Only navigation
  -- inside the app follows the filtered order.
  function displayRuntime.dexResults()
    local state,ds=displayRuntime.pokedex,displayRuntime.ds
    local dex=displayRuntime.pokedexData()
    if not state.query then return dex end
    if state.queryOwner~=state.owner or state.queryRegion~=state.regional or not ds
        or not ds.four and not ds:unovaSearch() then
      state.query,state.results=nil,nil
      return dex
    end
    if state.results and state.results.source==dex then return state.results end
    local rows={entries={},bySpecies={},caught=0,source=dex}
    local data=session.game.data.pokemon
    local numbered={}
    for _,entry in ipairs(dex.entries) do
      if entry.revealed and entry.seen then numbered[data[entry.species].index]=entry end
    end
    local matches, choices = ds:dexMatches(state.national, state.query, numbered)
    for _,id in ipairs(matches) do
      local entry=numbered[id]
      if entry then
        local row=setmetatable(choices and choices[id] or {},{__index=entry})
        row.index=#rows.entries+1
        rows.entries[row.index],rows.bySpecies[row.species]=row,row
        if entry.caught then rows.caught=rows.caught+1 end
      end
    end
    rows.total=#rows.entries
    state.results=rows
    return rows
  end

  function displayRuntime.pokedexModel()
    local state, dex = displayRuntime.pokedex, displayRuntime.dexResults()
    if state.view=="search" then
      if state.research and state.research.player==state.owner then
        return {view="search",image=state.research.image}
      end
      state.view="index"
    end
    if not state.selected and dex.entries[1] then
      state.selected = dex.entries[1].species
    end
    local selected = dex.bySpecies[state.selected] or dex.entries[1]
    if selected then state.selected = selected.species end
    local function drawPokemon(row, x, y, size)
      if row.revealed == false then return false end
      local tint
      if not row.caught then
        tint = row.seen and THEME.hgss.colors.silver
          or THEME.hgss.colors.shadow
      end
      local ds=displayRuntime.ds
      local looks=ds and row.seen and ds:dexForms(row.species)
      return drawSprite(row.species, "front", x, y, size, size,
        tint, row.look or looks and looks[1] or nil, true)
    end
    if state.view == "index" then
      local region = displayRuntime.gen3 and
          ((session.game.save.pokedex.national and "NATIONAL" or compat.currentRegion():upper()) .. " DEX")
          or ((displayRuntime.ds or compat.isGen2()) and "NATIONAL DEX" or "KANTO DEX")
      local ds=displayRuntime.ds
      local regional=ds and ds.generation==5 and "UNOVA" or "JOHTO"
      local model=displayRuntime.PokedexPage.index(state,dex,state.regional and regional or region,drawPokemon)
      model.searchable=ds and (ds.four and ds:dexReader()~=nil or ds.generation==5 and not not ds:unovaSearch())
      if state.query then
        model.tools={{label="SEARCH",search=true},{label="BACK",clear=true}}
        model.filtered=true
      elseif state.switchDex then
        model.tools={{label=regional,national=false,active=not state.national},
          {label="NATIONAL DEX",national=true,active=state.national}}
      end
      return model
    end
    if not selected or selected.revealed == false then
      state.view = "index"
      return displayRuntime.pokedexModel()
    end
    local permitted = { stats = assist("dex_stats"), habitat = assist("habitats"),
      moves = assist("dex_moves"), evolutions = assist("dex_evolutions") }
    if permitted[state.view] == false then state.view = "profile" end
    local ds=displayRuntime.ds
    local looks=ds and selected.seen and ds:dexForms(selected.species)
    if state.lookRows ~= looks or state.lookQuery ~= state.query then
      state.lookRows, state.lookQuery = looks, state.query
      state.lookIndex, state.compare = selected.matchIndex or 1, false
    end
    local look = looks and (looks[state.lookIndex] or looks[1])
    local def = look and ds:formData(selected.species, look.form) or session.game.data.pokemon[selected.species] or {}
    local info = displayRuntime.pokedexPokemon(selected.species, selected.name, look, def)
    info.index, info.look = selected.index, look
    if state.regional then info.dex=selected.dex end
    local atlas=ds and selected.seen and assist("habitats") and assist("encounter_details")
      and (ds.four or ds.generation==5 and ds:unovaArea()~=nil)
    if state.view=="area" then
      local panel=state.research
      if atlas and panel and panel.species==def.index and panel.player==ds:player()
          and panel.mode==Discovery.current().signature and panel.map==session.mapId
          and (panel.season or panel.area.region==0 or panel.player.nationalDex) then
        if panel.season then
          local row=panel.rows[panel.at]
          local actions={{label="BACK",key="back"}}
          if panel.seasonal then actions[2]={label=ds:text(234,189+panel.season),key="r"} end
          return {view="area",pokemon=info,dsArea=panel.image,seasonal=panel.seasonal,areaWidth=200,
            compactActions=true,actions=actions,previous=panel.at>1,following=panel.at<#panel.rows,
            caption=row and row.name or THEME:format("%d AREAS",0)}
        end
        local a=panel.area
        local row=a.list[a.rows.at]
        local actions={{label="BACK",key="back"},{label=({"MORN","DAY","NITE"})[a.time+1],key="z"}}
        if panel.player.nationalDex then actions[3]={label=a.region==0 and "JOHTO" or "KANTO",key="select"} end
        return {view="area",pokemon=info,dsArea=panel.image,compactActions=true,actions=actions,
          previous=a.rows.at>0,following=a.rows.at<#a.list,
          caption=row and areaName(ds.ids.map(row.map)) or THEME:format("%d AREAS",#a.list)}
      end
      displayRuntime.closeDexResearch()
      state.view="profile"
    end
    if state.view=="cry" or state.view=="size" then
      local cry=state.view=="cry"
      local panel=state.research
      if not looks or not panel or (cry and panel.id or panel.species)~=def.index
          or (cry and panel.audio~=ds.game.audio or not cry and panel.player~=ds:player())
          or not cry and (not info.caught or panel.team and not panel:current(look)) then
        displayRuntime.closeDexResearch()
        state.view="profile"
      else
        local actions={{label="BACK",key="back"}}
        local model={view=state.view,pokemon=info,drawPokemon=drawPokemon,compactActions=true,actions=actions}
        if cry then
          model.playing,model.wave,model.failed=panel:playing(),panel:wave(),panel.failed
          actions[2]={label="PLAY",key="play",inert=model.playing}
        else
          if panel.team then
            model.subject,model.reference=panel.subject,panel.team[panel.at]
            model.teamCount,model.teamIndex=#panel.team,panel.at
            model.dimension=panel.weigh and "weight" or "height"
          end
          model.dsSize=panel.image
          actions[2]={label="HEIGHT",key="height"}
          actions[3]={label="WEIGHT",key="weight"}
        end
        return model
      end
    end
    if state.view=="forms" then
      if not looks or state.lookSpecies~=selected.species then state.view="profile"
      else
        local left=math.min(state.lookIndex or 1,#looks)
        local right=state.compare and math.min(state.otherIndex or 1,#looks) or left
        return {view="forms",pokemon=info,looks=looks,left=left,right=right,
          comparing=state.compare,canCycle=#looks>(state.compare and 2 or 1),caption=ds.four and ds:text(802,170) or ds:text(234,181),
          action=ds.four and ds:text(802,state.compare and 172 or 168) or ds:text(234,state.compare and 181 or 182),
          drawLook=function(i,back,x,y)
            return drawSprite(selected.species,back and "back" or "front",x,y,80,80,nil,looks[i],true)
          end,flip=state.flip}
      end
    end
    -- Game path [Gen 1 vs Gen 2/3]: base-stat totals use one Special stat in Gen 1 and split Special Attack/Defense thereafter.
    local stats, bst = displayRuntime.PokedexPage.stats(def.baseStats or {}, compat.isGen2() or displayRuntime.gen3 ~= nil or displayRuntime.ds ~= nil)
    local moves = displayRuntime.pokedexMoveRows(def)
    local habitat = Discovery.filter(selected.habitat and selected.habitat.appearances, function(row)
      return displayRuntime.knownMap(row.mapId)
    end)
    local areas = {}
    for _, appearance in ipairs(habitat) do areas[appearance.mapId] = true end
    local areaCount = 0
    for _ in pairs(areas) do areaCount = areaCount + 1 end
    local visitedOnly=ds~=nil
    local countText=visitedOnly and THEME:format("%d VISITED",areaCount) or THEME:format("%d AREAS",areaCount)
    local common = {
      pokemon = info, drawPokemon = drawPokemon,
      statsText = assist("dex_stats") and THEME:format("BST %d", bst) or nil,
      habitatText = assist("habitats") and countText or nil,
      movesText = assist("dex_moves") and THEME:format("%d MOVES", #moves) or nil, cards = {},
    }
    for _, card in ipairs(displayRuntime.PokedexPage.cards) do
      if permitted[card] then common.cards[#common.cards + 1] = card end
    end
    if state.view == "profile" then
      common.view = "profile"
      if looks then
        common.lookLabel=ds.four and ds:text(802,170) or ds:text(234,181)
        common.voice=ds:canPlayCry(def.index)
        common.measure=info.caught and (ds.four or ds.generation==5 and ds:canCompareSize(look))
        common.number=def.index
      end
      displayRuntime.PokedexPage.description(state, common)
      return displayRuntime.PokedexPage.controls(common, dex)
    elseif state.view == "stats" then
      common.view, common.stats = "stats", stats
      common.summary = THEME:format("BST %d", bst)
      common.catchText = THEME:format("CATCH %d",
        tonumber(def.catchRate) or 0)
      common.expText = THEME:format("XP %d", tonumber(def.baseExp) or 0)
      return displayRuntime.PokedexPage.controls(common, dex)
    elseif state.view == "moves" then
      common.view = "moves"
      common.rows, common.page, common.pages = displayRuntime.PokedexPage.window(moves, state.movePage, 4)
      state.movePage = common.page
      return displayRuntime.PokedexPage.controls(common, dex)
    elseif state.view == "evolutions" then
      local native = displayRuntime.gen3
      local evolution = native and require("src.core.game3.evolution")
      local rows, available = displayRuntime.Evolutions.rows(def, ds and ds.generation or native and 3 or compat.isGen2() and 2 or 1, {
        format = function(key, ...) return THEME:format(key, ...) end,
        itemName = function(id)
          local item = id and session.game.data.items[id]
          return item and item.name or THEME:translate("UNKNOWN ITEM")
        end,
        knownSpecies = displayRuntime.knownSpecies,
        moveName = function(id) return (session.game.data.moves[id] or {}).name or "???" end,
        speciesName = function(id)
          return displayRuntime.knownSpecies(id) and (session.game.data.pokemon[id] or {}).name or "???"
        end,
        -- Game path [FireRed/LeafGreen]: absent RTC and native national-Dex evolution gates must be shown as restrictions, not guessed availability.
        noClock = native and not (native.profile.clock and native.profile.clock.rtc),
        nationalAllows = native and function(id) return evolution.nationalAllows(id, native.session) end,
      })
      common.rows, common.page, common.pages = displayRuntime.PokedexPage.window(rows, state.evolutionPage, 1)
      state.evolutionPage, common.view = common.page, "evolutions"
      common.emptyText = THEME:translate(available and "NO FURTHER EVOLUTION" or "NO EVOLUTION DATA AVAILABLE")
      for _, row in ipairs(common.rows) do
        local entry = dex.bySpecies[row.species] or {}
        row.seen, row.caught = entry.seen, entry.caught
        row.name = row.revealed and (session.game.data.pokemon[row.species] or {}).name or "???"
        row.lines = {}
        for _, condition in ipairs(row.conditions) do
          for _, line in ipairs(THEME:descriptionLines(condition, 34, nil, 210)) do
            row.lines[#row.lines + 1] = line
          end
        end
      end
      return displayRuntime.PokedexPage.controls(common, dex)
    end
    local plan = displayRuntime.pokedexHabitatPlan(selected)
    local plannedRows
    plannedRows, common.page, common.pages = displayRuntime.PokedexPage.window(plan.rows, state.habitatPage, 3)
    state.habitatPage, common.view = common.page, "habitat"
    common.summary = (visitedOnly or areaCount > 0) and countText or THEME:translate("NO WILD AREA")
    common.visitedOnly=visitedOnly
    common.matchText = plan.count == 1 and THEME:translate("1 MATCHING AREA")
      or plan.count > 1 and THEME:format("%d MATCHING AREAS", plan.count)
      or THEME:translate("NO MATCHING AREA KNOWN")
    if visitedOnly and areaCount==0 then common.matchText="" end
    common.hasArea,common.number,common.mode=atlas,def.index,Discovery.current().signature
    common.rows = displayRuntime.habitatRows(plannedRows)
    return displayRuntime.PokedexPage.controls(common, dex)
  end

  function displayRuntime.habitatRows(plannedRows)
    local rows = {}
    for _, planned in ipairs(plannedRows) do
      local appearance = planned.appearance
      local area = areaName(appearance.mapId)
      local section = appearance.section
      if section and section ~= "" and section ~= "OTHER AREA"
          and not area:upper():find(section:upper(), 1, true) then
        area = area .. " - " .. section
      end
      rows[#rows + 1] = {
        details = assist("encounter_details"),
        area = area, current = planned.current, matches = planned.matches,
        status = planned.status == "ONLY %s"
          and THEME:format("ONLY %s", THEME:translate(planned.period))
          or planned.status and THEME:translate(planned.status),
        time = appearance.time or "ANY TIME", method = appearance.method,
        chance = math.floor((tonumber(appearance.chance) or 0) + 0.5),
        levels = not appearance.minLevel and "--" or appearance.minLevel == appearance.maxLevel
          and THEME:format("L%d", appearance.minLevel or 0)
          or THEME:format("L%d-%d", appearance.minLevel or 0,
            appearance.maxLevel or 0),
      }
    end
    return rows
  end

  function displayRuntime.selectPokedexSpecies(index)
    local state = displayRuntime.pokedex
    local changed = displayRuntime.PokedexPage.select(state, displayRuntime.dexResults(), index)
    if changed then
      -- Reopening a result restores its matching form after manual comparisons.
      state.lookRows, session.dirty = nil, true
    end
    return changed
  end

  function displayRuntime.cyclePokedex(direction)
    local state=displayRuntime.pokedex
    if state.view=="forms" then
      local model=displayRuntime.pokedexModel()
      if not model.canCycle or not model.looks then return false end
      state.lookIndex=displayRuntime.PokedexPage.nextLook(model,false,direction)
      session.dirty=true
      return true
    end
    local changed = displayRuntime.PokedexPage.cycle(displayRuntime.pokedex, displayRuntime.dexResults(),
      displayRuntime.pokedexModel(), direction)
    if changed then displayRuntime.requestPageMotion(direction); session.dirty = true end
    return changed
  end

  displayRuntime.bagPockets = {
    { id = "ITEM", label = "ITEMS" },
    { id = "BALL", label = "POKE BALLS" },
    { id = "KEY_ITEM", label = "KEY ITEMS" },
    { id = "TM_HM", label = "TM/HM" },
  }
  displayRuntime.dsPockets = {
    [4] = { { id = "ITEM", label = "ITEMS" }, { id = "MEDICINE", label = "MEDICINE" },
      { id = "BALL", label = "POKE BALLS" }, { id = "TM_HM", label = "TM/HM" }, { id = "BERRY", label = "BERRIES" },
      { id = "MAIL", label = "MAIL" }, { id = "BATTLE", label = "BATTLE ITEMS" }, { id = "KEY_ITEM", label = "KEY ITEMS" } },
    [5] = { { id = "ITEM", label = "ITEMS" }, { id = "BALL", label = "POKE BALLS" }, { id = "MEDICINE", label = "MEDICINE" },
      { id = "TM_HM", label = "TM/HM" }, { id = "BERRY", label = "BERRIES" }, { id = "KEY_ITEM", label = "KEY ITEMS" } },
  }

end
