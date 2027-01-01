return function(
  HEADER, THEME, assist, displayRuntime, mod, session
)
  function displayRuntime.activateStoreEntry(entry)
    if not entry or entry.state == "soon" then return end
    if entry.state == "get" then
      if displayRuntime.setPackageInstalled(entry.id, true) then
        displayRuntime.haptic("confirm")
      end
    elseif displayRuntime.openHomeApp(entry.id) then
      displayRuntime.haptic("open")
    end
  end

  function displayRuntime.tapStore(x, y)
    local home = displayRuntime.home
    if y < 30 and x < 22 then
      if home.storeConfirm then home.storeConfirm = nil
      elseif home.storeReceived then home.storeReceived = nil
      else session.page, home.activeApp = "HOME", nil end
      session.dirty = true
      return
    end
    local view = home.storeReceived and "received" or home.storeView
    local selected, _, _, pages = nil, nil, nil, 1
    if view == "apps" or view == "library" then
      selected, _, _, pages = displayRuntime.storeSelection(view)
    end
    local action, index = THEME.hgss:storeHit(x, y, view,
      { pages = pages, confirm = home.storeConfirm,
        openEnabled = view ~= "received" or displayRuntime.storeEntry(displayRuntime.storeById[home.storeReceived]).state == "open" })
    if not action then return end
    if view == "received" then
      local id = home.storeReceived
      home.storeReceived = nil
      if action == "open" and displayRuntime.openHomeApp(id) then
        displayRuntime.haptic("open")
      end
      session.dirty = true
      return
    end
    if home.storeConfirm then
      local id, kind = home.storeConfirm, home.storeConfirmKind
      home.storeConfirm, home.storeConfirmKind = nil, nil
      if action == "yes" then
        if kind == "remove" then
          if displayRuntime.setPackageInstalled(id, false) then displayRuntime.haptic("confirm") end
        elseif displayRuntime.setPackageInstalled(id, true) then
          home.storeReceived = id
          displayRuntime.haptic("confirm")
        end
      end
      session.dirty = true
      return
    end
    if action == "prev" or action == "next" then
      local direction = action == "next" and 1 or -1
      displayRuntime.requestPageMotion(direction)
      displayRuntime.cycleStoreView(direction)
    elseif action == "tab" then
      local target = ({ "apps", "library", "today" })[index]
      if target ~= view then
        local order = { apps = 1, library = 2, today = 3 }
        displayRuntime.requestPageMotion(order[target] > (order[view] or 1) and 1 or -1)
        home.storeView = target
      end
    elseif action == "scroll" then
      displayRuntime.setStorePage(view, index)
    elseif action == "page_prev" or action == "page_next" then
      displayRuntime.cycleStorePage(view, action == "page_next" and 1 or -1)
      home[view == "library" and "storeGearSel" or "storeSel"] = nil
    elseif action == "row" or action == "slot" then
      local _, shown = displayRuntime.storeSelection(view)
      local entry = shown[index]
      if not entry then return end
      home[view == "library" and "storeGearSel" or "storeSel"] = entry.id
      displayRuntime.haptic()
    elseif view == "apps" and action == "action" and selected then
      if selected.state == "get" then
        home.storeConfirm, home.storeConfirmKind = selected.id, "install"
      elseif selected.state == "open" and displayRuntime.openHomeApp(selected.id) then
        displayRuntime.haptic("open")
      end
    elseif view == "library" and selected then
      if action == "open" then
        if displayRuntime.openHomeApp(selected.id) then displayRuntime.haptic("open") end
      elseif action == "home" and not displayRuntime.storeOnHome(selected.id) then
        local surface, homePage, column, row = displayRuntime.storeHomeSpot(selected.id)
        if surface and displayRuntime.Home.place(displayRuntime.home.layout,
            displayRuntime.homeCatalog, surface, homePage, column, row) then
          displayRuntime.saveHome()
          displayRuntime.haptic("confirm")
        end
      elseif action == "remove" and selected.removable then
        home.storeConfirm, home.storeConfirmKind = selected.id, "remove"
      end
    elseif view == "today" and action == "note" then
      local featured, pick, second = displayRuntime.storeNewsEntries()
      local entry = ({ featured, pick, second })[index]
      if entry then
        displayRuntime.requestPageMotion(-1)
        displayRuntime.storeShow(entry.id)
      end
    end
    session.dirty = true
  end

  function displayRuntime.tapPokedex(x, y)
    local state, model = displayRuntime.pokedex, displayRuntime.pokedexModel()
    local action, index = displayRuntime.PokedexPage.hit(model, x * THEME.hgssScale, y * THEME.hgssScale)
    if action=="action" and model.actions then action=model.actions[index].key end
    if action=="search" then
      local ds=displayRuntime.ds
      local ok,panel=pcall(ds.dexSearch,ds,state.query)
      if not ok then mod.log:warn("Dex search: %s",tostring(panel));return end
      if panel then state.research,state.view,session.dirty=panel,"search",true end
    elseif action=="edit" then
      local panel=state.research
      local ok,result=pcall(panel.input,panel,index.x,index.y)
      if not ok then mod.log:warn("Dex filter: %s",tostring(result));result="cancel" end
      if result=="apply" then
        if not state.query then state.previousPage=state.page end
        state.query,state.queryOwner,state.queryRegion=panel.want,state.owner,state.regional
        state.page,state.selected,state.results=1,nil,nil
      end
      if result then displayRuntime.closeDexResearch();state.view="index" end
      session.dirty=true
    elseif action=="clear" or action=="back" and model.filtered then
      state.query,state.results,state.selected=nil,nil,nil
      state.page,session.dirty=state.previousPage or 1,true
    elseif action=="cry" or action=="size" or action=="area" then
      local ds=displayRuntime.ds
      local reader=action=="area" and ds.dexArea or action=="cry" and ds.dexCry or ds.dexSize
      local option=action=="area" and displayRuntime.knownMap or action=="size" and model.pokemon.look
      local ok,panel=pcall(reader,ds,model.number,option)
      if not ok then mod.log:warn("Dex research: %s",tostring(panel));return end
      if not panel then return end
      state.view,state.research,session.dirty=action,panel,true
      if action=="cry" then panel:play() end
      if action=="area" then panel.mode,panel.map=model.mode,session.mapId end
    elseif model.dsArea and action and action~="back" then
      state.research:select(action,index)
      session.dirty=true
    elseif action=="play" then
      state.research:play()
      session.dirty=true
    elseif action=="team_prev" or action=="team_next" then
      local panel=state.research
      panel.at=(panel.at-1+(action=="team_next" and 1 or -1))%#panel.team+1
      session.dirty=true
    elseif action=="height" or action=="weight" then
      state.research:start(action=="weight")
      session.dirty=true
    elseif action == "back" then
      displayRuntime.closeDexResearch()
      if state.view == "index" then session.page, displayRuntime.home.activeApp = "HOME", nil
      elseif state.view=="search" then state.view="index"
      elseif state.view == "area" then state.view = "habitat"
      elseif state.view == "profile" then state.view = "index"
      else state.view = "profile" end
      session.dirty = true
    elseif action == "description_prev" or action == "description_next" then
      if displayRuntime.PokedexPage.cycleDescription(state, model, action == "description_next" and 1 or -1) then session.dirty = true end
    elseif action == "prev" or action == "next" then
      displayRuntime.cyclePokedex(action == "next" and 1 or -1)
    elseif action=="forms" then
      state.view,state.lookSpecies="forms",model.pokemon.species
      state.compare,state.flip,session.dirty=false,{false,true},true
    elseif action=="flip" then
      state.flip[index]=not state.flip[index]
      session.dirty=true
    elseif action=="compare" then
      state.compare=not state.compare
      state.otherIndex=model.left%#model.looks+1
      state.flip,session.dirty={false,not state.compare},true
    elseif action=="other_prev" or action=="other_next" then
      state.otherIndex=displayRuntime.PokedexPage.nextLook(model,true,action=="other_prev" and -1 or 1)
      session.dirty=true
    elseif action=="tool" and state.switchDex and model.tools[index] then
      local national=model.tools[index].national
      if national~=state.national then
        state.national,state.selected,state.page=national,nil,1
        state.habitatPlan,session.dirty=nil,true
      end
    elseif action == "species" then
      displayRuntime.selectPokedexSpecies(model.entries[index].index)
    elseif action == "stats" or action == "habitat" or action == "moves" or action == "evolutions" then
      local permission = ({ stats = "dex_stats", habitat = "habitats", moves = "dex_moves", evolutions = "dex_evolutions" })[action]
      if assist(permission) then state.view, state.habitatPage, state.movePage, state.evolutionPage, session.dirty = action, 1, 1, 1, true end
    end
  end

  -- A registered tool can change Last Used while a finger is down.
  -- Compare the displayed choice with the live one, including its item.
  local function bagTarget(model,x,y)
    if y<HEADER and x<22 then return "back" end
    local action,index=THEME.hgss:bagHit(x*THEME.hgssScale,y*THEME.hgssScale,model)
    if action=="recent" then return action,index,model.recent.id end
    if action=="item" then return action,index,model.entries[index].id end
    if action=="action" then return action,index,model.detail.id,model.actions[index].id end
    return action,index
  end

  function displayRuntime.tapBag(x, y, down)
    local state = displayRuntime.bag
    local model = displayRuntime.bagModel()
    local action,value,id,command=bagTarget(model,x,y)
    if down and down.bagView then
      local a,v,item,choice=bagTarget(down.bagView,down.x,down.y)
      if a~=action or v~=value or item~=id or choice~=command then return end
    end
    if action=="back" then
      if state.detail then
        state.detail, state.message = nil, nil
      else
        session.page, displayRuntime.home.activeApp = "HOME", nil
      end
      session.dirty = true
      return
    end
    if action == "pocket" then
      displayRuntime.cycleBagPocket(value)
    elseif action == "page" then
      displayRuntime.cycleBagPage(value)
    elseif action == "item" and model.entries[value] then
      state.detail, state.message = model.entries[value].id, nil
      session.dirty = true
    elseif action == "recent" and model.recent then
      local canUse = false
      for _, row in ipairs(displayRuntime.bagActions(model.recent.id)) do
        if row.id == "use" and row.enabled ~= false then canUse = true break end
      end
      if canUse then displayRuntime.useBagItem(model.recent.id)
      else state.detail, state.message, session.dirty = model.recent.id, nil, true end
    elseif action == "action" and model.detail and model.actions[value] then
      displayRuntime.performBagAction(model.detail.id, model.actions[value].id)
    end
  end

  function displayRuntime.tapSettings(x, y)
    local state = displayRuntime.settings
    local model = displayRuntime.settingsModel()
    local action, index, extra = THEME.hgss:settingsHit(x, y, model)
    local function open(row)
      state.option, state.choicePage = row.action or row.key, 1
      if not row.action then
        for i, choice in ipairs(displayRuntime.optionChoices(row.source)) do
          if choice[2] == mod.options:get(row.key) then
            state.choicePage = math.ceil(i / (row.key == "theme_v3" and 3 or 4))
          end
        end
      end
    end
    local row = model.rows and index and model.rows[index]
    if action == "tab" then
      if state.category ~= index then displayRuntime.requestPageMotion(index > (state.category or 1) and 1 or -1) end
      state.category, state.page, state.confirm, state.selected = index, 1, nil, nil
    elseif action == "select" and row then
      state.selected, state.confirm = row.key or row.action, nil
    elseif action == "set" and row and row.choices and row.choices[extra] and mod.options.set then
      mod.options:set(row.key, row.choices[extra][2])
      displayRuntime.haptic("confirm")
    elseif action == "cycle" and row then
      displayRuntime.cycleSetting(row, extra)
      displayRuntime.haptic("confirm")
    elseif action == "more" and row then
      open(row)
    elseif action == "action" and row and row.action then
      displayRuntime.runSettingsAction(row.action)
    elseif action == "back" then
      if state.option then
        state.option, state.confirm = nil, nil
        if state.direct then state.category, state.direct, state.page = nil, nil, 1 end
      elseif state.category and model.tabs then
        state.category, state.page, state.confirm, state.selected = nil, 1, nil, nil
        session.page, displayRuntime.home.activeApp = "HOME", nil
      elseif state.category then
        state.category, state.page, state.confirm = nil, 1, nil
      else session.page, displayRuntime.home.activeApp = "HOME", nil end
    elseif action == "category" then
      state.category, state.page, state.confirm = index, 1, nil
      local rows = displayRuntime.settingsModel().rows
      if #rows == 1 and not rows[1].action then open(rows[1]); state.direct = true end
    elseif action == "prev" or action == "next" then
      state.selected = nil
      displayRuntime.cycleSettingsPage(action == "next" and 1 or -1)
    elseif action == "choice" then
      local choice = model.choices[index]
      if model.source.type == "action" then displayRuntime.runSettingsAction(model.option)
      elseif choice and mod.options.set then mod.options:set(model.option, choice[2]) end
    elseif action == "row" then
      open(model.rows[index])
    end
    session.dirty = true
  end

end
