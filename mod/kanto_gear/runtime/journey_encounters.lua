-- Shared by the navigator and tap-to-walk. Only spend a Repel immediately
-- before a validated encounter tile, never during a search or preview.
return function(display,compat,session,mod,assist)
  local walk,field=display.walk,display.walkField
  local items={"REPEL","SUPER_REPEL","MAX_REPEL"}
  local function options()
    return walk.trip or walk.paused and walk.paused.options or (walk.node or walk.paused) and walk.options
  end

  local function habitat(world,x,y)
    local map=world.map
    if x<0 or y<0 or map.widthCells and x>=map.widthCells or map.heightCells and y>=map.heightCells then return end
    if display.gen3 then
      local C=display.gen3Field.Collision
      if not C.inBounds(x,y) or C.warpAt(x,y) then return end
      local E=require("src.core.game3.encounters")
      local terrain=E.terrainAt(x,y)
      if not terrain then return end
      local areas=E.tableFor(map.id)
      local area=areas and (areas[terrain] or terrain=="land" and areas.grass)
      if not area or (area.rate or 1)<=0 then return end
      return #(area.slots or area.mons or area)>0
    end
    if compat.isGen2() then
      if not world.encounters or not world.wildTables or not map.cellCollision then return end
      local moves=require("src.world.gen2.FieldMoves")
      local coll=map:cellCollision(x,y)
      if not moves.canEncounterWildMon(map.def.environment,coll,world.noWildEncounters) then return end
      local E=require("src.battle.gen2.Encounter")
      local tables=world:wildTables()
      if moves.encounterTable(coll)=="water" then return (E.waterRate(tables,map.id) or 0)>0 end
      return (E.grassRate(tables,map.id,world.tod) or 0)>0
    end
    local data=session.game.data
    local areas=data.encounters and data.encounters[map.id]
    if not areas then return end
    local area
    if map:isGrassCell(x,y) then area=areas.grass
    elseif world.player.surfing and map:isWaterCell(x,y) then area=areas.water
    elseif world.rollsIndoorEncounters and world.rollsIndoorEncounters(map.def,data.field.indoorEncounters) then
      area=areas.grass
    end
    return area and (area.rate or 0)>0
  end

  function field.repel(world,step)
    local t=options()
    if not t or t.encounters~="repel" and t.encounters~="both" or not step or step.action then return end
    local game,a=session.game,display.gen3
    local save=game.save
    if a then
      save=a.session
      if (require("src.core.game3.field_semantics").getVar(save,"repelSteps") or 0)>0
          or require("src.core.game3.safari").isActive(save) then return end
    elseif not save or (save.repelSteps or 0)>0 or save.safari
        or compat.isGen2() and require("src.core.gen2.BugContest").isActive(save) then return end
    if not habitat(world,step.x,step.y) then return end
    for _,id in ipairs(items) do
      if a then
        local f=display.gen3Field
        if f.Bag.has(save.bag,id,1) then return f.ItemUse.useField(save,save.bag,id) end
      elseif save.inventory and (save.inventory[id] or 0)>0 then
        if compat.isGen2() then return world:useRepel(id)=="repel_used" end
        local result=require("src.inventory.ItemEffects").use(game.data,save,id,nil,nil,nil,world)
        if result=="consumed" then
          require("src.inventory.Bag").remove(save,id,1,game.data)
          return true
        end
        return
      end
    end
  end

  -- Inspect the live battle, not names on the HUD or an event's species
  -- alone. Gen 2 announces the engine and then its screen separately.
  local function live()
    if display.gen3 then
      local s=display.gen3:battleState()
      if s then return s.battle,s end
    else
      local s=session.game.stack:top()
      if compat.isBattleScreen(s) then return compat.isGen2() and s.battle or s,s end
    end
  end
  local special={"trainer","link","safari","roamer","roaming","legendary","wildScripted",
    "tutorial","firstBattle","oldManTutorial","pokedude","ghostBattle","ghost","demo","double",
    "contest","battleTower","frontier","facility","pyramid","multi","partner","noCatch"}
  local function ordinary(st,screen,t)
    if not st.enemy or not st.player or st.inBattleTowerBattle then return false end
    for _,key in ipairs(special) do
      if st[key] or screen[key] or st.kinds and st.kinds[key] then return false end
    end
    local mon=st.enemy.mon or st.enemy
    if mon.shiny==true or mon.isShiny==true then return false end
    local species=mon.species
    if display.gen3 then
      if not st.wild or st.wildScripted~=false then return false end
      local P=display.gen3.Pokemon
      species=P.speciesOf(mon)
      if not species or species==0 or P.isShiny(mon)~=false then return false end
      -- Also protect randomized legendary slots when names are localized.
      local def=display.gen3.data.pokemon[species]
      local dex=def and tonumber(def.dex)
      if dex and (dex>=144 and dex<=146 or dex==150 or dex==151 or dex>=243 and dex<=245
          or dex>=249 and dex<=251 or dex>=377 and dex<=386) then return false end
    elseif compat.isGen2() then
      local world=session.game.overworld or session.game.world
      -- Gen 2 leaves the type unset for grass and water encounters.
      if not st.wild or (st.battleType or 0)~=0 or world:scriptRunning()
          or mon.shiny==nil and (not mon.dvs or display.ShinyHunt.gen2Shiny(mon.dvs)) then return false end
    elseif st.kind~="wild" or not st.checkpointOrigin
        or st.checkpointOrigin.kind~="wild_encounter" then return false end
    if not species or display.Moments.legendary(species)
        or display.Moments.legendary(display.shinySpeciesName(species)) then return false end
    local hunt=display.ShinyHunt.active(display.shinyHunt.data)
    if hunt and (hunt.any or hunt.species==species or display.Moments.is(hunt.species,species)) then return false end
    return not t.stopUncaught or compat.caughtDex(session.game.save)[species]==true
  end

  local function guaranteed(st)
    local p,e=st.player,st.enemy
    if display.gen3 then
      local held=require("src.core.game3.battle.held_items")
      local ad=display.gen3.Battle._adapter
      if held.has(p,held.HOLD.CAN_ALWAYS_RUN,"run",st) or ad and ad:abilityOf(p)=="RUN_AWAY" then return true end
      return (p.mon.speed or 0)>=(e.mon.speed or 0)
    end
    if compat.isGen2() then return st:effectiveSpeed(p)>=st:effectiveSpeed(e) end
    local speed=require("src.battle.TurnOrder").effectiveSpeed
    return speed(p)>=speed(e)
  end
  local function teleport(b)
    for _,move in ipairs(b.moves or {}) do
      if (move.id=="TELEPORT" or move.id=="MOVE_TELEPORT" or display.gen3 and move.id==100)
          and not move.disabled and (move.pp or 0)>0 then return move.slot end
    end
  end

  local attempt
  function display.cancelEscape() attempt=nil end
  function field.startEncounter(payload)
    local t=options()
    attempt=nil
    if t and (t.encounters=="flee" or t.encounters=="both") and payload
        and payload.kind=="wild" and not payload.trainerId and not payload.double then
      attempt={options=t,phase="intro"}
    end
  end

  local function submit(b,kind,choice,slot)
    session.intentId=session.intentId+1
    local intent={id=session.intentId,revision=b.revision,kind=kind,choice=choice,slot=slot}
    if display.ds and display.ds.ppBattle then return display.ds:submitBattle(intent) end
    return mod.battle:submit(intent)
  end

  -- One decision per encounter. A rejected command, a different menu, or
  -- player input hands control back permanently, even if Run failed.
  function display.stepEncounter(game)
    local a,b=attempt,session.battle
    if not a or game~=display.sourceGame then return end
    if options()~=a.options or not session.active or session.page~="LOCAL" or not assist("area_map")
        or game.arena or game.linkSession or display.overlayHidden or session.touchDown or session.moveInfo
        or display.noticeShadeActive() or not display.explorer.mapFull then
      return display.cancelEscape()
    end
    if not b then return end
    if b.kind~="wild" or b.double or b.nativeInputLocked
        or b.nativeUnsupported or b.inputHold then return display.cancelEscape() end
    if game.input:isDown("a") or game.input:isDown("b") or field.steering(game) then
      return display.cancelEscape()
    end
    -- The field handoff can still be painted on the first battle frame.
    -- Keep waiting for an actionable, uncovered native prompt.
    if b.prompt=="locked" or display.nativeHandoff then return end
    if display.ds then
      if b.prompt=="advance" then return end
      if a.revision and a.revision==b.revision then return end
      display.cancelEscape()
      local native,enemy=game.battle,b.enemy
      if display.ds.generation==5 then
        if not native or not game.adopted or game.adopted.battle~=native or native.kind~="wild"
            or native.flees or native.facility or native.duel or native.tape or native.turn~=1
            or b.format~="single" or b.prompt~="menu" or not native.foe or native.foe.shiny
            or not enemy or enemy.speciesId~=native.foe.id or not game.field:encounterMethod(game.player) then return end
        local rules=display.ds.unovaRules
        if not rules or rules.trapped(native,native.hero) then return end
      end
      if not native or native.partner or native.trainer or native.roamerRecord or native.opening==1246
          or game.events and game.events.thread or not enemy or enemy.shiny~=false
          or native.tutorialMode or native.safari or native.contest or not b.catchable then return end
      local rules=display.ds.rules
      if rules and rules.trappedBy and rules.trappedBy(native.ally,native.foe,true) then return end
      local species=enemy.species
      if not species or display.Moments.legendary(species)
          or a.options.stopUncaught and not display.ds.save.pokedex.caught[species] then return end
      local hunt=display.ShinyHunt.active(display.shinyHunt.data)
      if hunt and (hunt.any or hunt.species==species or display.Moments.is(hunt.species,species)) then return end
      local fresh
      if display.ds.ppBattle then fresh=display.ds:battle() else fresh=mod.battle:snapshot() end
      if not fresh or fresh.prompt~=b.prompt or fresh.revision~=b.revision then return end
      if display.ds.generation==5 and (not fresh.enemy or fresh.enemy.shiny~=false
          or fresh.enemy.species~=species or not fresh.catchable) then return end
      if a.phase=="intro" and b.prompt=="menu" then
        local slot=teleport(fresh)
        if slot and display.ds.four and display.ds:preferTeleport(native) then
          a.phase,a.state,a.slot,a.revision="move",native,slot,b.revision
          if submit(b,"menu","fight") then attempt=a end
        else
          submit(b,"menu","run")
        end
      elseif a.phase=="move" and a.state==native and b.prompt=="moves" and teleport(fresh)==a.slot then
        submit(b,"move",nil,a.slot)
      end
      return
    end
    local st,screen=live()
    if not st or a.state and a.state~=st then return display.cancelEscape() end
    if not a.state then
      if not ordinary(st,screen,a.options) then return display.cancelEscape() end
      a.state=st
    end
    if b.prompt=="advance" then
      if a.phase=="intro" or a.slot or st.result=="run" or st.result=="teleport" or st.result=="player_teleported"
          or st.outcome=="run" or st.outcome=="fled" then
        local now=love.timer.getTime()
        if not a.nextText or now>=a.nextText then
          -- The bottom screen polls less often than the native battle.
          -- Never turn a stale dialogue tap into a menu confirmation.
          local current=mod.battle:snapshot()
          if display.gen3 then current=display.gen3:battleSnapshot(current) end
          if not current or current.prompt~="advance" then return end
          mod.input:tap(game,"a")
          a.nextText=now+.15
        end
      end
      return
    end
    if a.revision==b.revision then return end
    a.revision=b.revision
    if a.phase=="intro" and b.prompt=="menu" then
      local slot=teleport(b)
      if slot and not guaranteed(st) then
        a.phase,a.slot="move",slot
        if not submit(b,"menu","fight") then display.cancelEscape() end
      else
        a.phase="done"
        if not submit(b,"menu","run") then display.cancelEscape() end
      end
    elseif a.phase=="move" and b.prompt=="moves" and teleport(b)==a.slot then
      a.phase="done"
      if not submit(b,"move",nil,a.slot) then display.cancelEscape() end
    else
      display.cancelEscape()
    end
  end
end
