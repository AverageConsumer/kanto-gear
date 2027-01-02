-- HeartGold owns item effects, party restrictions and all confirmation
-- dialogs. Present a touch copy of its live field menu when Gear has no
-- projection. Never forward a release to a different menu.
return function(DS,optional)
  -- Game4 clears its own pointers on both focus and visibility changes.
  -- Companion events bypass the native touch controls, so cancel them too.
  function DS:bindTouchReset(cancel)
    local game=self.game
    if not self.four or type(game.releaseTouches)~="function" then return end
    if not game.gearReleaseTouches then
      local release=game.releaseTouches
      game.gearReleaseTouches=function(owner,...)
        if owner.gearCancelTouch then owner.gearCancelTouch() end
        return release(owner,...)
      end
      game.releaseTouches=game.gearReleaseTouches
    end
    game.gearCancelTouch=cancel
  end

  local function ready(self)
    local g=self.game
    return self.four and g.player and not g.battle and not g.title and not g.menu
      and not g.route and not self.mod.world:isBusy()
  end

  -- Keep the host viewport and options in single-screen mode. Request its
  -- dual layout only while drawing or acting on a live menu. Bag pagination
  -- and hit testing both depend on this flag.
  local introModes={tutorial=true,guide=true,understood=true,oak=true,
    trainer=true,confirm=true,confirmName=true}

  local function introMenu(g)
    local title=g.title
    if type(title)=="table" and title.intro and introModes[title.mode] then return title end
  end

  local function fieldTarget(g)
    if g.title then return g.namingScreen or introMenu(g) end
    return g.pc or g.namingScreen or g.list or g.menu or g.choice or g.prompt or g.fishing or g.dowsing
  end

  local function splitMenu(self)
    local g=self.game
    if not self.fieldAvailable or g.dualScreen or g.saving then return false end
    if g.title then
      local panel=fieldTarget(g)
      return panel and panel.gearLower==self
    end
    return (not g.battle or g.pc and self:replaying())
      and (not g.namingScreen or g.namingScreen.gearLower==self)
      and (g.pc and g.pc.gearLower==self or not g.pc and fieldTarget(g))
  end

  local function withLower(self,fn,owner,...)
    local g=self.game
    local old,dual=g.bottom,g.dualScreen
    local configured=g.options and g.options.dualScreen
    -- With a real second field screen Game4 keeps registered items and
    -- running shoes there. Gear occupies that screen, so let the open
    -- field menu draw and hit-test those buttons during the split call.
    local menu=g.menu
    local field=type(menu)=="table" and menu.drawItems and menu.lower==nil
      and not menu.panel and not menu.recomp and not menu.saving and not menu.contest
      and not g.battle and getmetatable(menu) and getmetatable(menu)==optional("src.core.game4.FieldMenu")
    if field then menu.lower=g.player end
    g.bottom,g.dualScreen=self.panelCanvas,true
    local ok,result=pcall(fn,owner,...)
    if field then menu.lower=nil end
    g.bottom,g.dualScreen=old,dual
    if g.options and g.options.dualScreen~=configured then g.dualScreen=g.options.dualScreen==true end
    if not ok then error(result,0) end
    return result
  end

  -- Newer Game4 builds share a depth buffer between both DS screens.
  -- Keep the logical touch area fixed but match its physical sample size,
  -- including fractional scales after a viewport or graphics change.
  function DS:ensureLowerCanvas()
    local dpi=self.game.modelDpi or 1
    if self.panelCanvas and (self.panelDpi or 1)==dpi then return self.panelCanvas end
    if self.panelCanvas then self.panelCanvas:release() end
    self.panelCanvas=love.graphics.newCanvas(512,384,{dpiscale=dpi})
    self.panelCanvas:setFilter(dpi>1 and "linear" or "nearest","nearest")
    self.panelDpi=dpi
    return self.panelCanvas
  end

  local function bindPen(self,panel)
    if panel.gearPen then return end
    -- Screen:update reads the initial press and held position on different
    -- ticks. A companion poll can deliver several complete strokes at once.
    local touching,update=panel.touching,panel.update
    local strokes={}
    panel.gearPen=strokes
    panel.update=function(owner,...)
      while strokes[1] and strokes[1].cancelled and not strokes[1].started do table.remove(strokes,1) end
      local stroke=strokes[1]
      if stroke and not stroke.started and not owner.nextTouch then
        owner:pointer(stroke.startX,stroke.startY)
        stroke.started=true
      end
      local result=update(owner,...)
      -- The Apriblender animates the pickup before polling the drag.
      local holding=owner.gearCarry and (owner.carried or owner.carry)
      if stroke and stroke.started and not owner.nextTouch and not owner.item and not owner.from
          and not holding and not stroke.sliding then
        table.remove(strokes,1)
      end
      return result
    end
    panel.touching=function(owner)
      local stroke=strokes[1]
      if not stroke or not stroke.started then return touching(owner) end
      if owner.gearSlider then stroke.sliding=nil end
      if stroke.cancelled then
        -- A mark is committed where it was last held, including over the bin.
        if (owner.item or owner.gearCarry) and not stroke.returned then
          stroke.returned=true
          return stroke.startX,stroke.startY
        end
        return
      end
      local sample=table.remove(stroke.samples,1)
      if not sample and self.stylus==stroke then sample=stroke end
      if sample then
        -- EasyChat leaves its drag loop immediately outside the track.
        if owner.gearSlider then stroke.sliding=math.abs(sample.y-64)<=24 end
        return sample.x,sample.y
      end
    end
  end

  -- Select draws only a backdrop above the team picker. Show the actual
  -- entry order there, using the same icons, names and language as the game.
  local function drawFrontierOrder(panel)
    local g,ui,labels=love.graphics,panel.ui,panel.gearFrontier
    local dark={color={0.07,0.22,0.31},shadow={0.85,1,1}}
    local right={color=dark.color,shadow=dark.shadow,align="right"}
    local light={color={1,1,1},shadow={0.02,0.22,0.28}}
    if labels.heading==nil then
      local text=ui.text:message(300,35)
      labels.heading=ui.normal:width(text)<=174 and text or false
    end
    if labels.heading then ui.normal:draw(labels.heading,24,21,dark) end
    ui.bold:draw(#panel.order.." / "..panel.count,231,21,right)
    for i=1,panel.count do
      local slot=panel.order[i]
      local mon=panel.mons[slot]
      local y=45+(4-panel.count)*17+(i-1)*34
      g.setColor(0.06,0.39,0.46,0.85)
      g.rectangle("fill",21,y,214,31,4)
      g.setColor(0.95,1,1,mon and 1 or 0.63)
      g.rectangle("fill",45,y+1,189,29,3)
      g.setColor(1,1,1)
      ui.bold:draw(tostring(i),30,y+7,light)
      if mon then
        ui:icon(mon,46,y-4,panel.time)
        local label=labels[slot]
        if not label then
          local id=panel.player.party[slot].item
          local name=ui:species(mon)
          local item=id and id>0 and ui.text:message(222,id)
          label={name=name,item=item,wrap=item and ui.normal:width(name)+ui.normal:width(item)>142}
          labels[slot]=label
        end
        ui.normal:draw(label.name,82,y+(label.wrap and 0 or 7),dark)
        if label.item then ui.normal:draw(label.item,228,y+(label.wrap and 14 or 7),right) end
      end
    end
  end

  -- Rankings has a single page per statistic. Keep an overview on the
  -- otherwise empty upper screen without changing the native page cursor.
  local function drawRecords(panel)
    local board,rows=panel.board,panel.gearRecords
    local game,g=panel.game,love.graphics
    local font=panel.art.font
    if not rows.title then
      rows.title=game.dialogue:message(421,board.first)
      for i,row in ipairs(board) do
        local value=panel.value({game=game,board=board,index=i-1})
        local label=game.dialogue:message(421,board.first+2*i-1)
        local score=game.dialogue:message(421,row[1],tostring(value))
        local width=font:width(label)
        rows[i]={label=label,score=score,scale=math.min(1,(#board==4 and 224 or 218-font:width(score))/math.max(1,width))}
      end
    end
    local light={color={1,1,1},shadow={0,0.22,0.44},align="center"}
    local dark={color={0.05,0.17,0.31},shadow=false}
    local right={color=dark.color,shadow=false,align="right"}
    local tall=#board==4
    local height=tall and 34 or 23
    font:draw(rows.title,128,11,light)
    for i,row in ipairs(rows) do
      local y=32+(i-1)*height
      if i==panel.index+1 then g.setColor(1,0.88,0.46)
      else g.setColor(0.9,0.97,1) end
      g.rectangle("fill",10,y,236,height-2,3)
      g.setColor(1,1,1)
      g.push()
      g.translate(16,y+(tall and 0 or 2))
      g.scale(row.scale,1)
      font:draw(row.label,0,0,dark)
      g.pop()
      font:draw(row.score,240,y+(tall and 15 or 2),right)
    end
  end

  -- These objects process taps on the next update (Flow.poll). Their
  -- single-screen fallback treats taps on the upper view as a page flip.
  local function bindPanel(self,panel,pc)
    if not panel or panel.gearLower==self or not panel.update then return end
    if pc then
      local card=optional("src.core.game4.TrainerCard")
      local signature=optional("src.core.game4.Signature")
      local chat=optional("src.core.game4.mail.EasyChat")
      local box=optional("src.core.game4.aprijuice.Box")
      local dress=optional("src.core.game4.DressUp")
      local recorder=optional("src.core.game4.recorder.App")
      local trade=optional("src.core.game4.field.TradeFilm")
      local link=panel.upperScreen and panel.lowerScreen and optional("src.core.game4.gts.App")
      local rankings=panel.board and optional("src.core.game4.hall.Rankings")
      local showcase=panel.teams and optional("src.core.game4.hall.Showcase")
      local selection=panel.order and panel.mons and optional("src.core.game4.frontier.Select")
      local capsule=panel.slots and optional("src.core.game4.BallCapsuleEditor")
      local page=panel.pair and optional("src.core.game4.frontier.Page")
      local hatch=optional("src.core.game4.field.Hatch")
      -- Club inherits the GTS draw method. Plaza has its own top-screen input.
      if link and panel.draw and panel.draw==link.draw then
        panel.gearLink=true
      elseif link and getmetatable(panel) and getmetatable(panel)==optional("src.core.game4.plaza.App") then
        panel.gearPlaza=true
      elseif selection and getmetatable(panel)==selection then
        panel.gearFrontier={}
      elseif rankings and getmetatable(panel)==rankings then
        panel.gearRecords={}
      elseif hatch and getmetatable(panel)==hatch then
        panel.gearHatch=true
      elseif (box and getmetatable(panel)==box and panel.mode=="blender")
          or (dress and getmetatable(panel)==dress) then
        panel.gearCarry=box and getmetatable(panel)==box and "box" or "dress"
        bindPen(self,panel)
      elseif chat and getmetatable(panel)==chat then
        panel.gearSlider=true
        bindPen(self,panel)
      elseif signature and getmetatable(panel)==signature then
        bindPen(self,panel)
      elseif not panel.draw or not ((panel.upper and panel.lower and panel.dual)
          or (type(panel.drawUpper)=="function" and type(panel.drawLower)=="function")
          or (showcase and getmetatable(panel)==showcase)
          or (capsule and getmetatable(panel)==capsule)
          or (page and page.methods and panel.draw==page.methods.draw)
          or (trade and getmetatable(panel)==trade)
          or (recorder and getmetatable(panel)==recorder)
          or (card and getmetatable(panel)==card)) then return end
    end
    -- The native text printer polls the host mouse. Speed up only the
    -- message being held on Gear, without injecting repeated button presses.
    if not pc and panel.words and panel.words.update and panel.board and getmetatable(panel)
        and getmetatable(panel)==optional("src.core.game4.VoltorbFlip") then
      local printStep=panel.words.update
      panel.words.update=function(words,...)
        if self.menuDown==panel and self.nativeSubject==words.chars and not self.nativeSlid
            and not words.done and not words.pause then words.delay=0 end
        return printStep(words,...)
      end
    end
    panel.gearLower=self
    local update=panel.update
    panel.update=function(owner,...)
      if not splitMenu(self) then return update(owner,...) end
      -- Plaza's beat discards touch when dual is set. Consume the pending
      -- tap in its native single-view mode and keep rendering both screens.
      if owner.gearPlaza and owner.tap then
        owner.view=1
        return update(owner,...)
      end
      return withLower(self,update,owner,...)
    end
    if not pc then return end
    local draw=panel.draw
    local function drawLower(owner,...)
      self.game:screen(2)
      love.graphics.clear(0,0,0,1,0,1)
      local result=draw(owner,...)
      if owner.gearPlaza and owner.dark==0 and (owner.list or owner.words) then
        owner.game:screen(2)
        owner:speech()
        owner:lists()
      end
      if (owner.gearFrontier and not owner.details) or (owner.gearRecords and not owner.fade) then
        local g=love.graphics
        g.push("all")
        owner.game:screen(1)
        g.origin()
        g.scale(2)
        if owner.gearFrontier then drawFrontierOrder(owner) else drawRecords(owner) end
        g.pop()
      end
      return result
    end
    panel.draw=function(owner,...)
      if not splitMenu(self) then return draw(owner,...) end
      self:ensureLowerCanvas()
      self.drawnMenu=owner
      return withLower(self,drawLower,owner,...)
    end
  end

  -- Naming and Oak's introduction switch canvases inside draw.
  -- Keep the host update loop and its save state untouched.
  local function bindLowerDraw(self,panel)
    if panel.gearLower==self or not panel.draw then return end
    panel.gearLower=self
    local draw=panel.draw
    panel.draw=function(owner,...)
      if not splitMenu(self) then return draw(owner,...) end
      self:ensureLowerCanvas()
      self.drawnMenu=owner
      return withLower(self,draw,owner,...)
    end
  end

  local function cancelDrag(drag)
    if not drag then return end
    drag.cancelled=true
    if drag.globe then
      local menu=drag.menu
      menu.touch,menu.drag,menu.stylus=nil,nil,nil
    end
    if drag.tile and drag.menu.held==drag.tile then drag.menu.held=nil end
  end

  -- Storage runs the same native keyboard inside the PC panel.
  local function namingPanel(g)
    local detail=type(g.pc)=="table" and g.pc.detail
    return g.namingScreen or type(detail)=="table" and detail.kind=="box" and detail or nil
  end

  function DS:splitField(available)
    local g=self.game
    local wasAvailable=self.fieldAvailable
    self.fieldAvailable=available and self.four and g.field and g.screen and g.action and true or false
    local naming=namingPanel(g)
    self.namingPanel=naming
    if naming and self.four then
      local layout=self.fieldAvailable and self.mod and self.mod.options:get("keyboard_layout") or nil
      if naming.gearKeyboard~=layout then
        -- Game4 caches the pages for the life of the naming screen.
        naming.gearKeyboard,naming.grids=layout,nil
        self.menuDown,self.menuPage=nil,nil
      end
    end
    if not self.fieldAvailable then
      -- A passive detector started on the temporary lower canvas has no
      -- close button once that canvas disappears.
      if wasAvailable and g.dowsing and not g.dualScreen and not g.dowsing.pad then
        g.dowsing:close(true)
      end
      -- A release after another display owner returns cannot confirm
      -- the native choice that was under the original press.
      self.menuDown,self.menuPage=nil,nil
      self.nativeButton,self.nativeSubject,self.nativeSlid=nil,nil,nil
      cancelDrag(self.stylus)
      self.stylus=nil
      return
    end
    if self.stylus and self.stylus.menu~=fieldTarget(g) then
      cancelDrag(self.stylus)
      self.stylus=nil
    end
    -- EvolutionScene temporarily replaces the battle. Its messages,
    -- choices and learn panel still accept native lower-screen touches.
    local scene=g.battle
    if scene and scene.evolution and scene.draw and not scene.gearLower then
      local draw=scene.draw
      scene.gearLower=self
      scene.draw=function(owner,...)
        if not self.fieldAvailable or g.dualScreen or g.battle~=owner then return draw(owner,...) end
        self:ensureLowerCanvas()
        return withLower(self,draw,owner,...)
      end
    end
    -- The League sequence saves and restarts the game inside update. Only split its drawing.
    if g.pc and g.pc.realtime and getmetatable(g.pc) and getmetatable(g.pc)==optional("src.core.game4.HallOfFame") then
      bindLowerDraw(self,g.pc)
    elseif g.pc then bindPanel(self,g.pc,true)
    elseif g.namingScreen then bindLowerDraw(self,g.namingScreen)
    elseif introMenu(g) then bindLowerDraw(self,g.title)
    elseif g.menu then bindPanel(self,g.menu,false) end
    if self.fieldWrapped then return end
    self.fieldWrapped=true
    local field,action=g.field,g.action
    g.field=function(game,...)
      self.drawnMenu=nil
      if not splitMenu(self) then return field(game,...) end
      self:ensureLowerCanvas()
      self.drawnMenu=fieldTarget(game)
      return withLower(self,field,game,...)
    end
    g.action=function(game,...)
      if self.gearCommands and not self.panel and game.battle and not game.pc and not game.menu
          and not game.title and not game.namingScreen and not game.list and self:doubleItemUsed() then
        local key=...
        if key=="x" or key=="backspace" or game.battle.menu=="command" and game.battle.cursor==3
            and (key=="z" or key=="return" or key=="space") then return end
      end
      -- Only the Gear-created picker owns these keys. Native panels,
      -- including mandatory switches, retain the game's cursor.
      if self.panelKey and self.panel and not self.submitting and game.battle
          and not game.pc and not game.menu and not game.title and not game.namingScreen
          and not game.list and not game.motion and self:battlePrompt()=="menu" then
        local root=self.panel
        while root.back do root=root.back end
        if not root.native and self.panelKey(...) then return end
      end
      if self.stylus and self.stylus.tile and self.stylus.menu==game.menu then return end
      if not splitMenu(self) then return action(game,...) end
      return withLower(self,action,game,...)
    end
  end

  -- Title:layout uses the save's Dex and the availability of another
  -- slot. Keep the same indices so the host still handles every choice.
  local function titlePage(g)
    local t=g.title
    return table.concat({t.mode,tostring(t.save),tostring(t.save and t.save.dex),
      tostring(g.nextSlot),tostring(t.notice),tostring(g.refused)},":")
  end

  function DS:titleChoices(menu)
    local g=self.game
    if not menu or menu~=g.title or menu.notice or (menu.mode~="menu" and menu.mode~="refused") then return end
    local ids={2}
    if menu.mode=="menu" then
      table.insert(ids,1,1)
      if menu.save.dex then ids[#ids+1]=5 end
    end
    ids[#ids+1]=3
    if g.nextSlot then ids[#ids+1]=4 end
    local model={entries={},page=titlePage(g)}
    local step=math.floor(180/#ids)
    for i,id in ipairs(ids) do
      model.entries[i]={index=i,label=self.translate(menu.labels[id]:upper()),selected=menu.index==i,
        x=7,y=32+(i-1)*step,w=226,h=step-4}
    end
    return model
  end

  function DS:albumBack(menu)
    return self.game.title and menu and menu==self.game.pc and menu.card
      and not menu.list and menu.card.stretch==1 and menu.dark==0
  end

  local function albumButton(x,y)
    return x and y and x>=42 and x<198 and y>=198 and y<216
  end

  local function giftTarget(menu,x,y)
    if not x or not y then return end
    local list=menu.list
    if not list then return menu.card and menu.card.page end
    local px,py=x*256/240,(y-18)*192/180
    if px>=list.x and px<list.x+list.w and py>=list.y and py<list.y+list.h then
      return list.items[(list.top or 1)+math.floor((py-list.y)/16)]
    end
  end

  local function choiceHit(model,x,y)
    if not model or not x or not y then return end
    for _,row in ipairs(model.entries) do
      if x>=row.x and x<row.x+row.w and y>=row.y and y<row.y+row.h then return row.index end
    end
  end

  local function promptText(g,menu)
    return menu and menu==g.prompt and g.dialog and
      (g.pages and g.pages[1] or g.isPrinting and g:isPrinting())
  end

  -- Game4 puts script questions on two large lower-screen buttons.
  -- Keep the old touch centers and let the host handle the final answer.
  -- Script lists (Day Care, gifts, etc.) occupy the upper field view.
  -- Keep the question and money window there, with tappable rows below.
  local function giftScreen(g,s)
    return g.background=="mysterygift" and s and s.screen and s.screen==optional("src.core.game5.menu.MysteryGift")
  end

  local function scriptList(g,s)
    if g.mode=="services" and s==g.service and giftScreen(g,s) then
      local rows=s.rows or s.buttons
      return s.job~=nil or rows and rows[s.index]~=nil
    end
    if g.background=="competition" and g.mode=="services" and s and s==g.service and not s.screen then
      return s.rows and s.rows[s.index]~=nil
    end
    return g.mode=="services" and s and s==g.service and s.box and not s.screen
      and s.index and s.rows and s.rows[s.index] and g.background=="field" and not g.saveWindow
  end

  -- Unova uses custom font slots for the two gender symbols.
  local function fieldText(text)
    return (text:gsub("⑭","♂"):gsub("⑮","♀"))
  end

  local function promptLines(g,printing)
    if not g.page then return end
    -- Game5 counts UTF-8 glyphs across the two lines of each page.
    local remaining=printing and math.max(0,math.floor((g.printTime or 0)*(g.printRate or 0)))
    local lines={}
    for i,line in ipairs(g.page) do
      if remaining then
        local last=0
        for char in line:gmatch("[^\128-\191][\128-\191]*") do
          if remaining==0 then break end
          remaining,last=remaining-1,last+#char
        end
        line=line:sub(1,last)
      end
      lines[i]=fieldText(line)
    end
    return lines
  end

  local function cancelLabel(ds,label)
    return label:upper()=="CANCEL" or label:upper()==ds.translate("CANCEL"):upper()
  end

  local function serviceChoices(ds,s)
    local g,rows=ds.game,s.rows or s.buttons
    local model={page=s,script=g.script,mode=g.mode,fixedButtons=true,entries={},rows=rows,index=s.index}
    local entries=model.entries
    if s.job and giftScreen(g,s) then
      model.entries[1]={index=-3,label=ds.translate("CANCEL"),x=7,y=88,w=226,h=112}
      model.header="MYSTERY GIFT"
      return model
    end
    if s.box and s.box.prompt and g:printing() then
      model.prompt=promptLines(g,true)
      entries[1]={index=0,label=ds.translate("CONTINUE"),x=7,y=88,w=226,h=112}
      return model
    end
    -- Keep an otherwise solitary Cancel on the preceding page. Select
    -- its real row, even when the script disables the B shortcut.
    local fold=s.box and #rows>5 and #rows%5==1 and cancelLabel(ds,rows[#rows])
    local count=fold and #rows-1 or #rows
    local first=1+math.floor((math.min(s.index,count)-1)/5)*5
    model.first=first
    local last=math.min(first+4,count)
    local nativeCancel=fold and last==count
    local cancel=not giftScreen(g,s) and (not s.box or s.box.cancel~=false) and not cancelLabel(ds,rows[last])
    local footer=first>1 or last<count or cancel or nativeCancel
    local step=math.floor((footer and 144 or 180)/(last-first+1))
    for i=first,last do
      entries[#entries+1]={index=i,label=fieldText(rows[i]),selected=s.index==i,
        x=7,y=27+(i-first)*step,w=226,h=step-4}
    end
    if first>1 then entries[#entries+1]={index=-1,label="<",x=7,y=172,w=54,h=36} end
    if last<count then entries[#entries+1]={index=-2,label=">",x=179,y=172,w=54,h=36} end
    if nativeCancel then
      entries[#entries+1]={index=#rows,label=rows[#rows],selected=s.index==#rows,x=64,y=172,w=112,h=36}
    elseif cancel then
      entries[#entries+1]={index=-3,label=ds.translate("CANCEL"),x=64,y=172,w=112,h=36}
    end
    return model
  end

  local function serviceAnswer(g,s,row,model)
    local rows=s.rows or s.buttons
    if s.box and s.box.prompt and g:printing() then
      if row==0 then g:press("a") end
      return
    end
    if row==0 then return end
    if row==-3 then
      if not s.box or s.box.cancel~=false then g:press("b") end
      return
    end
    local first=1+math.floor((s.index-1)/5)*5
    local target=row==-1 and (model and model.first or first)-1 or row==-2 and first+5 or row
    if not rows or not rows[target] then return end
    for _=1,math.abs(target-s.index) do
      if g.service~=s or g.mode~="services" then return end
      g:press(target<s.index and "up" or "down")
    end
    if row>0 and g.service==s and g.mode=="services" and s.index==row then g:press("a") end
  end

  local function shopMenu(g,s)
    return g.mode=="services" and s and s==g.service and s.screen and s.stage and s.items
      and s.screen==optional("src.core.game5.menu.Shop")
  end

  -- Keep the host shop on the primary display. Its item descriptions,
  -- prices, stock limits and actual transactions stay under game control.
  local function shopChoices(ds,s)
    local g=ds.game
    if s.stage=="list" then
      local model=serviceChoices(ds,s)
      model.header="BUY"
      for _,entry in ipairs(model.entries) do
        local id=s.items[entry.index]
        if id then
          local price=s.prices[id] or ds.inventory.info(g.cart,id).price
          entry.label=entry.label.."   "..price
        end
      end
      return model
    end
    local model={page=s,script=g.script,mode=g.mode,fixedButtons=true,entries={},header="SHOP"}
    local function button(index,label,x,y,w)
      table.insert(model.entries,{index=index,label=label,x=x,y=y,w=w,h=48})
    end
    if s.stage=="amount" then
      local id=s.items[s.index]
      local price=s.prices[id] or ds.inventory.info(g.cart,id).price
      model.prompt={fieldText(s.rows[s.index]),s.count.." x "..price.." = "..s.count*price}
      button("left","-10",7,90,53)
      button("down","-1",65,90,53)
      button("up","+1",123,90,53)
      button("right","+10",181,90,52)
      button("a",ds.translate("OK"),7,150,110)
      button("b",ds.translate("CANCEL"),123,150,110)
    elseif s.asked then
      model.prompt=s.lines
      button("a",ds.translate("YES"),7,90,226)
      button("b",ds.translate("NO"),7,150,226)
    else
      model.prompt=s.lines
      button("a",ds.translate("CONTINUE"),7,115,226)
    end
    return model
  end

  local function sameShop(model,s)
    return model and model.stage==s.stage and model.asked==s.asked
      and model.count==s.count and model.lines==s.lines
  end

  local function shopAnswer(g,s,key)
    if s.stage=="list" then return serviceAnswer(g,s,key) end
    if s.asked and key=="a" then g:press("up") end
    if g.service==s then g:press(key) end
  end

  local introScenes={mysterygift=true,competition=true,titlesave=true,field=true,intro=true,selector=true,name=true,starter=true}
  local introChoices={gender={},starter={},letter={}}
  -- These full-screen scripts wait for A after their native reveal.
  -- Use the live page as the touch identity and keep timed fades inert.
  local panels={railMap="Trains",diploma="Diploma",testResult="Institute"}
  local function picture(g)
    if g.mode=="portrait" then return g.portrait end
    if g.mode=="board" then return g.field and g.field.gateCamera end
    if g.mode=="letter" and g.letter and g.giftTime then return introChoices.letter end
    local name=panels[g.mode]
    if not name or not g[g.mode] or g.mode=="railMap" and not g.railMapAt then return end
    local scene=optional("src.core.game5.script."..name)
    if scene and scene.ready and scene.ready(g) then return g[g.mode] end
  end
  local function introChoice(g)
    -- Consecutive pictures in one event must not share a pending tap.
    return picture(g) or introChoices[g.mode]
  end
  local starterIds={495,498,501}

  local titleLabels={continue="CONTINUE",new="NEW GAME",gift="MYSTERY GIFT",
    competition="BATTLE COMPETITION",exit="EXIT GAME"}
  local startRows={start=true}
  local function unovaTitle(ds,g)
    if g.leaving or g.done or g.titleStart or g.mode~=g.background then return end
    local rows
    if g.mode=="titlesave" then
      local title=optional("src.core.game5.menu.Title")
      if not title or not title.rows then return end
      rows=title.rows(g)
      if not rows or not rows[g.cursor] or #rows>6 then return end
      for _,id in ipairs(rows) do if not titleLabels[id] then return end end
    elseif g.mode=="opening" or g.mode=="title" then
      rows=startRows
    else return end
    -- Discard a held press if the title or the active save changes,
    -- even if another button now occupies exactly the same position.
    local menu=ds.unovaTitleMenu
    if not menu or menu.mode~=g.mode or menu.since~=g.since or menu.rows~=rows
        or menu.save~=g.continue or menu.refused~=g.refused then
      menu={mode=g.mode,since=g.since,rows=rows,save=g.continue,refused=g.refused}
      ds.unovaTitleMenu=menu
    end
    return menu
  end

  local function titlePrompt(ds,g,menu)
    local entries={}
    if menu.rows==startRows then
      entries[1]={index=1,label=ds.translate("TAP TO START"),x=7,y=34,w=226,h=166}
    else
      local step=math.floor(174/#menu.rows)
      for i,id in ipairs(menu.rows) do
        entries[i]={index=i,label=ds.translate(titleLabels[id]),selected=g.cursor==i,
          x=7,y=34+(i-1)*step,w=226,h=step-4}
      end
    end
    return {page=menu,mode=g.mode,header="CHOOSE",fixedButtons=true,entries=entries}
  end

  -- The Y list is an upper-screen overlay. Use the same select-then-open
  -- interaction as the host and move its insertion cursor for reordering.
  local function readyList(g,s)
    if g.mode=="services" and s and s==g.service and s.screen and s.index
        and g.player.ready and g.player.ready[s.index]
        and s.screen==optional("src.core.game5.menu.Ready") then return g.player.ready end
  end

  local function readyState(s,list)
    return table.concat(list,",")..":"..s.index..":"..tostring(s.line)
  end

  local function readyPrompt(ds,s,list)
    local entries={}
    local position=s.line and (s.line<s.index and s.line+1 or s.line) or s.index
    local first=1+math.floor((position-1)/5)*5
    for i=first,math.min(first+4,#list) do
      local label=ds.game.text:get(173,list[i]):gsub("{ff00:%d+}","")
      entries[#entries+1]={index=i,label=label,selected=s.index==i,
        x=7,y=28+(i-first)*28,w=226,h=26}
    end
    if first>1 then entries[#entries+1]={index=-1,label="<",x=7,y=172,w=32,h=36} end
    if first+4<#list then entries[#entries+1]={index=-2,label=">",x=201,y=172,w=32,h=36} end
    local move=ds.translate("MOVE|ACTION")
    if move=="MOVE|ACTION" then move="MOVE" end
    if not s.line then entries[#entries+1]={index=-4,label=move,x=41,y=172,w=80,h=36} end
    entries[#entries+1]={index=-3,label=ds.translate("CANCEL"),x=s.line and 41 or 123,y=172,w=s.line and 158 or 76,h=36}
    return {page=s,script=ds.game.script,mode="services",header=s.line and move or "READY",
      entries=entries,fixedButtons=true,ready=readyState(s,list),first=first}
  end

  local function readyAnswer(g,s,row,model)
    if row==-3 then return g:press("b") end
    if row==-4 then return g:press("select") end
    local target=row==-1 and model.first-1 or row==-2 and model.first+5 or row
    if not g.player.ready[target] then return end
    if row>0 and not s.line and row==s.index then return g:press("a") end
    -- Insertion lines count gaps before removing the source.
    if s.line and target<s.index then target=target-1 end
    local start=s.line or s.index
    for _=1,math.abs(target-start) do
      if g.service~=s or g.mode~="services" then return end
      g:press(target<start and "up" or "down")
    end
    if row>0 and g.service==s and s.line==target then g:press("a") end
  end

  function DS:fieldPrompt(menu)
    local g=self.game
    if self.generation==5 then
      if not menu or menu~=self:unovaPanel() then return end
      local ready=readyList(g,menu)
      if ready then return readyPrompt(self,menu,ready) end
      if menu==self.unovaTitleMenu then return titlePrompt(self,g,menu) end
      if menu==introChoice(g) then
        local entries={}
        if picture(g) then
          entries[1]={index=0,label=self.translate("CONTINUE"),x=7,y=88,w=226,h=112}
          return {page=menu,script=g.script,mode=g.mode,fixedButtons=true,entries=entries}
        end
        local gender=g.mode=="gender"
        local labels=gender and {self.translate("BOY"),self.translate("GIRL")}
        local height=gender and 76 or 49
        for i=1,gender and 2 or 3 do
          entries[i]={index=i,label=gender and labels[i] or g.battle:name(starterIds[i]),
            selected=(gender and g.cursor or g.choice)==i,x=7,y=34+(i-1)*(height+7),w=226,h=height}
        end
        return {page=menu,script=g.script,mode=g.mode,fixedButtons=true,entries=entries}
      end
      if menu==g.evolution then
        return {page=menu,mode=g.mode,script=g.script,fixedButtons=true,header="EVOLUTION",
          prompt={fieldText(g.battle:label(menu.view.old))},
          entries={{index=0,label=self.translate("CANCEL"),x=42,y=124,w=156,h=48}}}
      end
      if g.mode=="battle" and menu==g.battle and menu.mode=="ask" and menu.question
          and menu.picks and menu.picks[1] and menu.picks[2] then
        local model={page=menu,mode=g.mode,script=g.script,fixedButtons=true,
          answers=menu.picks,prompt={},entries={}}
        for line in menu.question:gmatch("[^\n]+") do model.prompt[#model.prompt+1]=fieldText(line) end
        for i=1,2 do
          model.entries[i]={index=i,label=self.translate(fieldText(menu.picks[i].label)),
            selected=menu.cursor==i,x=7,y=88+(i-1)*59,w=226,h=53}
        end
        return model
      end
      if g.mode=="battle" and menu==g.battle.effect then
        local b=g.battle
        local model={page=menu,mode=g.mode,script=g.script,fixedButtons=true}
        if menu.kind=="stats" then model.stats,model.gain=self:unovaLevel(b,menu) end
        if not model.stats then
          model.prompt={}
          for line in (b.message or ""):gmatch("[^\n]+") do
            model.prompt[#model.prompt+1]=fieldText(line)
          end
        end
        model.entries={{index=0,label=self.translate("CONTINUE"),x=42,y=170,w=156,h=34}}
        return model
      end
      if shopMenu(g,menu) then
        local model=shopChoices(self,menu)
        model.stage,model.asked,model.count,model.lines=menu.stage,menu.asked,menu.count,menu.lines
        model.index,model.rows=menu.index,menu.rows
        return model
      end
      if scriptList(g,menu) then return serviceChoices(self,menu) end
      if menu~=g.page then return end
      local printing=g:printing()
      local ask=g.mode=="confirm" and not printing
      local lines=promptLines(g,printing)
      if ask and g.background=="starter" and starterIds[g.choice] then
        lines={g.battle:name(starterIds[g.choice]),lines[1]}
      end
      local model={page=menu,script=g.script,mode=g.mode,fixedButtons=true,prompt=lines,entries={}}
      if ask then
        model.entries[1]={index=1,label=self.translate("YES"),selected=g.cursor==1,x=7,y=88,w=226,h=53}
        model.entries[2]={index=2,label=self.translate("NO"),selected=g.cursor==2,x=7,y=147,w=226,h=53}
      else
        model.entries[1]={index=0,label=self.translate("CONTINUE"),x=7,y=88,w=226,h=112}
      end
      return model
    end
    if not menu or menu~=g.prompt or not g.dialog or not g.pages or promptText(g,menu)
        or not (g.events and g.events.thread) or not (g.dualScreen or splitMenu(self)) then return end
    return {page=g.after,dialog=g.dialog,fixedButtons=true,entries={
      {index=1,label=self.translate("YES"),selected=not g.no,x=7,y=32,w=226,h=73},
      {index=2,label=self.translate("NO"),selected=g.no,x=7,y=111,w=226,h=73},
    }}
  end

  local commands={BUY=true,SELL=true,["SEE YA!"]=true,CANCEL=true,YES=true,NO=true,
    GREET=true,DRAW=true,BATTLE=true,TRADE=true,RECORDS=true,SPIN=true}
  local function listText(item,plain)
    if plain then
      if not item.hint and not item.column then return item.text end
    elseif item.button then return item.button.text end
  end

  function DS:fieldList(menu,skin)
    local g=self.game
    if not menu or menu~=g.list or not (g.dualScreen or splitMenu(self)) then return end
    local items=menu.items
    if not items or #items<2 or #items>8 then return end
    -- Plain script lists share the lower screen with hints and account
    -- balances. Only replace a standalone list, keeping its vertical order.
    local plain=not items.buttons
    if plain and (not menu.left or not menu.top or not menu.cursor or menu.question
        or g.showMoney or g.showSavings or g.floorBox
        or g.boxes and g.events and g.boxes.thread==g.events.thread) then return end
    local columns=not plain and #items>4 and 2 or 1
    local rows=math.ceil(#items/columns)
    local width=columns==2 and 110 or 226
    local step=math.floor(180/rows)
    local entries={}
    for i,item in ipairs(items) do
      local text=listText(item,plain)
      if type(text)~="string" or text=="" then return end
      -- Game4 inserts a byte offset before the second column (level, price).
      -- Keep both fields together, without passing control bytes to the font.
      local label=commands[text] and self.translate(text) or text:gsub("\1.","  ")
      if label:find("%c") then return end
      if skin:partyInfoWidth(label)>width-44 then return end
      local row=math.floor((i-1)/columns)
      -- An odd final option belongs to the right-hand column in Game4.
      local right=columns==2 and (i%2==0 or i==#items)
      entries[i]={index=i,label=label,selected=menu.cursor==i,item=item,value=item.value,text=text,
        x=right and 123 or 7,y=32+row*step,w=width,h=step-4,
        touchX=plain and (menu.left+248)*0.5*240/256 or columns==1 and 120 or right and 180 or 60,
        touchY=plain and 18+(menu.top+16*row+8)*180/192 or 108+(row-(rows-1)/2)*45}
    end
    return {entries=entries,list=menu,done=menu.done,fixedButtons=true,plain=plain}
  end

  -- Only replace the screen on this particular service. The host still
  -- owns the coroutine, selection, confirmations and inventory changes.
  local function unovaService(s)
    local native=s.screen
    if not native or native.gearLower then return end
    local member=optional("src.core.game5.menu.Member")
    local summary=(s.learn~=nil or s.mon and s.list) and native==optional("src.core.game5.menu.Summary")
    local boxes=s.mode and optional("src.core.game5.menu.Boxes")
    local storage=boxes and native==boxes.screen
    local help=s.topics and native==optional("src.core.game5.menu.Help")
    local mailbox=s.index and native==optional("src.core.game5.menu.Mail")
    local fame=s.entries and native==optional("src.core.game5.menu.Fame")
    local badges=s.shine and native==optional("src.core.game5.menu.BadgeCase")
    local card=s.ink and native==optional("src.core.game5.menu.TrainerCard")
    local dex=s.at and native==optional("src.core.game5.Dex")
    local detail=s.list and native==optional("src.core.game5.menu.DexDetail")
    local reminder=s.ids and s.mon and native==optional("src.core.game5.menu.Reminder")
    local entry=s.order and s.count and native==optional("src.core.game5.menu.Entry")
    local region=s.places and native==optional("src.core.game5.menu.TownMap")
    local pad=s.digits and native==optional("src.core.game5.global.Pad")
    local dressing=s.outfit and native==optional("src.core.game5.activities.Dressing")
    local photo=s.cast and native==optional("src.core.game5.activities.MusicalPhoto")
    local lab=s.play and s.art and optional("src.core.game5.offline.TransferLab")
    local transfer=lab and native==lab.Play
    local split=dressing or transfer or entry or region or reminder or storage or summary or help or mailbox or fame or native==member or badges or card or dex or detail
    if not split and not pad and not photo and native~=optional("src.core.game5.menu.Trash")
        and native~=optional("src.core.game5.menu.Letter") then return end
    local panel=setmetatable({gearLower=native.draw,
      gearBoxes=storage,gearSummary=summary,gearReminder=reminder,gearRegion=region,gearPad=pad,gearTransfer=transfer,gearDressing=dressing,gearPhoto=photo,
      gearParty=native==member or entry,gearHelp=help,gearMailbox=mailbox,gearCard=card,gearBadges=badges,gearDex=dex,gearDetail=detail,
      gearUpper=(split or s.behind) and native.upper or nil},{__index=native})
    if transfer then
      -- Gear always displays the full lower deck. The compact layout
      -- uses a different bow position and drag scale.
      function panel.gearLower(game)
        s.art:render(s.play,2)
        if not s.play.finished then game.options.buttons:draw("Quit",0,0,64,false,true) end
      end
      function panel.tap(game,x,y)
        if x<64 and y<24 and not s.play.finished then return native.press(game,"b") end
      end
    end
    if badges then
      function panel.gearLower(game)
        native.draw(game.dualScreen and game or setmetatable({dualScreen=true},{__index=game}))
      end
    end
    if mailbox then
      -- Reading a letter normally replaces the single-screen mailbox.
      -- Keep the paper above and the native back button below.
      function panel.gearLower(game)
        if s.step=="read" and not game.dualScreen then
          game=setmetatable({dualScreen=true},{__index=game})
        end
        native.draw(game)
      end
    end
    -- Inventory.hold would discard the written letter on replacement.
    -- Reject that recipient before the native picker resumes.
    if native==member and s.prompt==12 then
      local mail=optional("src.core.game5.Mail")
      local function unavailable(game,slot)
        local m=game.player.party[slot]
        return not s.line and m and (m.egg or m.mail or mail and mail.is(m.item))
      end
      function panel.press(game,key)
        if key=="a" and unavailable(game,s.index) then return game.audio:effect(0x551) end
        return native.press(game,key)
      end
      function panel.tap(game,x,y)
        if y<168 and unavailable(game,game.battle:partyTap(x,y)) then return game.audio:effect(0x551) end
        return native.tap(game,x,y)
      end
    end
    s.screen=panel
  end

  local function optionsPage(g)
    local menu=g.mode=="options" and g.menu and g.menu.recomp
    if menu and menu==g.optionsPage and menu.top and menu.draw and menu.pointer and not menu.leaving then
      return menu:top()
    end
  end

  local function fieldBag(g)
    return g.mode=="bag" and g.items and (g.bagPick==true or g.bagPick=="sell"
      or not g.bagPick and g.bagPocket~=nil and g.background=="field")
  end

  -- The native dual-screen bag exposes six rows but tapping a row
  -- selects it immediately. Move the window and cursor together on drag.
  local function bagDrag(ds,g,h,x,y)
    if not fieldBag(g) or h.owner~=g.items or h.script~=g.script or h.detail or g.bagDetail
        or not g.items[g.cursor] or h.pick~=g.bagPick
        or g.bagCarry or g.bagSorted or h.bagCursor~=g.cursor or h.dual~=g.dualScreen
        or not x or not y or math.abs(x-h.x)>36 or h.y<29 or h.y>=165
        or g.dualScreen and h.x<109 then return false end
    local delta=h.y-y
    if not h.scrolled and math.abs(delta)<=8 then return false end
    h.scrolled=true
    local rows=math.floor(math.abs(delta)/22.5+.5)*(delta<0 and -1 or 1)
    if not h.first then
      h.startCursor=g.cursor
      h.first,h.last=1,#g.items
      if g.dualScreen then
        local info=ds.inventory and ds.inventory.info
        if not info then h.cancelled=true;return true end
        local function pocket(i)
          local item=g.items[i]
          local record=item and info(g.cart,item)
          return record and record.pocket
        end
        h.pocket=pocket(g.cursor)
        if not h.pocket then h.cancelled=true;return true end
        h.first,h.last=g.cursor,g.cursor
        while pocket(h.first-1)==h.pocket do h.first=h.first-1 end
        while pocket(h.last+1)==h.pocket do h.last=h.last+1 end
        h.top=(g.bagTops or {})[h.pocket] or 0
      end
    end
    if h.pocket then
      local top=math.max(0,math.min(h.last-h.first-5,h.top+rows))
      g.bagTops=g.bagTops or {}
      g.bagTops[h.pocket]=top
      rows=top-h.top
    end
    g.cursor=math.max(h.first,math.min(h.last,h.startCursor+rows))
    h.bagCursor=g.cursor
    return true
  end

  -- Keep the native 3D stage before the single-screen renderer overlays
  -- hand buttons. Only this performance owns the wrapper. An unplugged
  -- companion or dual-LCD host continues to use the original draw path.
  local function musicalPanel(ds,g)
    local stage=g.mode=="musical" and g.musical
    local scene=stage and not stage.error and stage.scene
    local view=scene and optional("src.core.game5.activities.MusicalView")
    if not view or not view.draw or not view.shade or not view.hit or not scene.draw then return end
    if not scene.gearStage then
      local draw=scene.draw
      scene.gearStage=true
      function scene:draw(game,current)
        if game~=g or game.dualScreen or not ds.fieldAvailable or current~=stage or game.musical~=stage then
          self.gearFrame=nil
          return draw(self,game,current)
        end
        local G=love.graphics
        local canvas=ds:ensureLowerCanvas()
        G.push("all")
        G.setCanvas({canvas,depth=true})
        G.clear(0,0,0,1,0,1)
        local ok,err=pcall(draw,self,game,current)
        G.pop()
        if not ok then error(err,0) end
        -- Keep the host canvas usable if the HUD is suppressed this frame.
        G.draw(canvas,0,0,0,.5,.5)
        self.gearFrame=canvas
      end
    end
    return stage,view
  end

  local function globalPanel(g)
    local app=g.mode=="global" and g.global
    if not app or app.detail or app.closed or app.game~=g then return end
    local native=optional("src.core.game5.gts.App")
    if native and app.paint and app.paint==native.paint and app.pointer and app.pointer==native.pointer then
      return app
    end
  end

  -- Lists, photos and field party pickers have no upper artwork.
  -- Reuse the field render until the picker closes or its owner changes.
  local function backdropOwner(g)
    if g.mode=="party" and g.usingPotion then return g.script end
    if g.mode=="services" then return g.service end
  end

  local function fieldBackdrop(g)
    return g.background=="field" and not g.cover and not g.stage and not g.global
      and g.player and g.field and g.field.scene and g.field.scene.draw and g.field.scene.map==g.player.map
  end

  local function serviceBackdrop(ds,g)
    local owner=backdropOwner(g)
    local G=love.graphics
    local canvas=ds:ensureLowerCanvas()
    if ds.listOwner~=owner or ds.listSurface~=canvas then
      G.push("all")
      G.origin()
      G.setScissor()
      G.setCanvas({canvas,depth=true})
      G.clear(0,0,0,1,0,1)
      G.scale(2,2)
      g.field.scene:draw(g.player,g.time,0,0)
      G.pop()
      ds.listOwner,ds.listSurface=owner,canvas
    end
    G.draw(canvas,0,0,0,.5,.5)
  end

  -- The game has already drawn the single-screen picker into g.canvas.
  -- Keep that texture for the companion and paint the matching information
  -- page over just the primary viewport, without changing screen settings.
  function DS:unovaItemTop()
    local g=self.game
    if self.generation~=5 or g.dualScreen or not self.fieldAvailable or not g.script
        or g.motion then return end
    if g.menu and g.menu.recomp then
      local skin=optionsPage(g) and optional("src.core.game5.Recomp")
      if skin and skin.drawTop then return function(game) skin.drawTop(game.optionsPage) end end
      return
    end
    if g.mode=="name" and g.naming then
      local view=optional("src.core.game5.View")
      if view and view.system and g.naming.drawBackdrop then
        return function(game)
          local n=game.naming
          n:drawBackdrop()
          view.system(game,game.font:wrap(n.error or n.prompt,228))
        end
      end
    elseif g.mode=="words" and g.words and g.words.draw then
      return function(game) game.words:draw(1) end
    elseif g.mode=="musical" then
      local stage,view=musicalPanel(self,g)
      if stage and stage.scene.gearFrame then
        return function()
          local G=love.graphics
          G.draw(stage.scene.gearFrame,0,0,0,.5,.5)
          local shade=view.shade(stage)
          if shade>0 then G.setColor(0,0,0,shade);G.rectangle("fill",0,0,256,192) end
        end
      end
    elseif globalPanel(g) then return function(game) game.global:paint(1) end
    elseif fieldBag(g) then
      local bag=optional("src.core.game5.Bag")
      return bag and bag.draw
    elseif g.mode=="party" and g.usingPotion then
      if fieldBackdrop(g) then return function(game) serviceBackdrop(self,game) end end
      return function() g.battle:drawPartyTop() end
    elseif g.mode=="services" and g.service then
      local screen=g.service.screen
      if not g.service.box and fieldBackdrop(g) and
          (screen and (screen.gearPhoto or screen.gearParty) or not screen and g.service.rows) then
        return function(game) serviceBackdrop(self,game) end
      end
      if screen and not screen.gearPhoto then return screen.gearLower and screen.gearUpper end
    end
  end

  -- The host accepts B during the spinning pieces, after the opening
  -- music cue. Item and trade evolutions ignore B throughout the scene.
  local function canStopEvolution(ds,scene)
    local v=scene and scene.view
    if not v or v.cancelled or v.state~=4 or not v.old or not v.new
        or (v.part~=2 and v.part~=3) then return false end
    local name=ds.records.name
    local source=ds.data.pokemon[name(ds.game,"species",v.old.id)]
    local target=name(ds.game,"species",v.new.id)
    for _,row in ipairs(source and source.evolutions or {}) do
      if row.species==target and row.method then
        return not row.method:match("^TRADE") and not row.method:match("^ITEM")
      end
    end
    return false
  end

  -- In single-screen mode View draws the field and the upper menu
  -- backdrop first. Keep both and send just the button layer to Gear.
  local function pauseMenu(ds,g)
    local menu=g.menu
    if not (menu and menu.layout and menu.draw and menu.tap and menu.scroll)
        or g.background~="field" or g.cover or g.script or menu.recomp then return end
    if not menu.gearDraw then
      local draw=menu.draw
      menu.gearDraw=draw
      menu.draw=function(owner,...)
        if ds.fieldAvailable and not g.dualScreen and owner==g.menu and not owner.recomp
            and g.background=="field" and not g.cover and not g.script
            and (g.mode=="menu" or g.mode=="field" and owner.closeAt) then return end
        return draw(owner,...)
      end
    end
    return menu
  end

  function DS:hasCGear()
    if self.generation~=5 then return false end
    local p=self.game.player
    local gear=p and p.cgear and optional("src.core.game5.menu.Gear")
    return gear and gear.tap and self.game.menu and self.game.menu.idle and true or false
  end

  local function gearField(ds,g)
    return ds.fieldAvailable and g.mode=="field" and not g.script and not g.motion
      and not g.cover and not g.saving and not g.route and ds:hasCGear()
      and not g.menu.recomp and not g.menu.closeAt
  end

  function DS:openCGear()
    local g=self.game
    if not gearField(self,g) then return false end
    self.cgearPanel={owner=g.player}
    return true
  end

  function DS:unovaPanel()
    local g=self.game
    if self.cgearPanel then
      if self.cgearPanel.owner==g.player and gearField(self,g) then return self.cgearPanel end
      self.cgearPanel=nil
    end
    if self.listOwner and self.listOwner~=backdropOwner(g) then self.listOwner,self.listSurface=nil,nil end
    if g.mode~="battle" then
      -- Game5 0.4.35 draws Trash before Back initializes the button
      -- renderer when the first item has no Use action (e.g. a Poké Ball).
      if self.generation==5 and not g.dualScreen and not g.buttons and g.cart and g.font then
        local buttons=optional("src.core.game5.menu.Buttons")
        if buttons and buttons.new then g.buttons=buttons.new(g.cart,g.font) end
      end
      if self.generation~=5 or not self.fieldAvailable or g.motion then return end
      if g.menu and g.menu.recomp then return optionsPage(g) end
      if not g.script and (g.mode=="opening" or g.mode=="title" or g.mode=="titlesave") then return unovaTitle(self,g) end
      self.unovaTitleMenu=nil
      if g.mode=="menu" then return pauseMenu(self,g) end
      if not g.script then return end
      if g.mode=="global" then return globalPanel(g) end
      if g.mode=="musical" then return (musicalPanel(self,g)) end
      local page=picture(g)
      if type(page)=="table" then return page end
      if g.mode=="confirm" and g.background=="starter" and g.zoomAt and g.time-g.zoomAt<18/60 then return end
      if introChoices[g.mode] and g.background==g.mode then return introChoices[g.mode] end
      if g.mode=="name" and g.naming and g.naming.rows then return g.naming end
      if g.mode=="evolution" and canStopEvolution(self,g.evolution) then return g.evolution end
      if g.fishing and (g.mode=="fishing" or g.mode=="dialogue") then return g.fishing end
      if (g.mode=="confirm" or g.mode=="dialogue") and introScenes[g.background]
          and (not g.saveWindow or g.saveWindow==true and g.background=="field")
          and (not g.service or giftScreen(g,g.service)) and not g.global and g.printing
          and type(g.page)=="table" and type(g.page[1])=="string" then return g.page end
      if readyList(g,g.service) or shopMenu(g,g.service) or scriptList(g,g.service) then return g.service end
      if g.mode=="services" and g.service and g.service.screen then
        unovaService(g.service)
        if g.service.screen.gearLower then return g.service end
      elseif g.mode=="services" and g.service and g.service.rows and not g.service.box then
        return g.service
      elseif fieldBag(g) then return g.items
      elseif g.mode=="party" and g.usingPotion then return g.player.party
      elseif g.mode=="words" and g.words then return g.words end
      return
    end
    if not self.splitAvailable or self.panel then return end
    if self.generation==5 and self:replaying() then
      local video=g.battle
      if video.gearSplit and video.tap and not video.result then return video end
      return
    end
    local b=self:battleNative()
    if not b or not b.gearSplit or b.tape and b.tape.playing then return end
    -- These messages wait indefinitely for A. Timed battle animations,
    -- tutorials and link battles continue on their own.
    if b.mode=="message" and b.duration==0 and b.effect and not b.duel and b.kind~="tutorial"
        and (b.effect.kind=="stats" or b.effect.kind=="learn" or b.effect.kind=="caught") then
      return b.effect
    end
    -- Offered switches already have a Gear party picker. Other battle
    -- questions use the Gear prompt with the live choice labels.
    if b.mode=="ask" and not b.offered and b.picks then return b end
    if b.mode=="bag" or b.mode=="party" or b.mode=="learn" or b.mode=="restore" then return b end
  end

  function DS:fieldMenu(drawing)
    local g=self.game
    -- A mod's screen pauses the menu below it.
    if g.stack and g.stack:top() then return end
    if not self.four then return self:unovaPanel() end
    if self.transportPanel and self.transportPanel.owner~=g.pc then self.transportPanel=nil end
    if not self.four or not g.canvas or g.saving then return end
    -- Oak asks for the player's name before a save has been adopted.
    if g.title or not g.player then
      local t=g.title
      if self.fieldAvailable and type(t)=="table" and not t.delete then
        if g.pc then
          local gift=optional("src.core.game4.mystery.App")
          if gift and getmetatable(g.pc)==gift then return g.pc end
          return
        end
        if not g.namingScreen and (t.mode=="menu" or t.mode=="replace" or t.mode=="refused") then return t end
      end
      local panel=g.namingScreen or introMenu(g)
      if self.fieldAvailable and panel and panel.gearLower==self then return panel end
      return
    end
    if g.battle and g.pc and self:replaying() then
      if self.fieldAvailable and g.pc.gearLower==self then return g.pc end
      return
    end
    if g.battle then
      local b=g.battle
      if b.evolution then
        if self.fieldAvailable and b.gearLower==self and (g.dualScreen and g.bottom or self.panelCanvas) then
          return b.panel or b
        end
        return
      end
      if not self.splitAvailable or not b.gearSplit or b.transition or not (g.dualScreen and g.bottom or self.panelCanvas) then return end
      -- Gear owns the replacement list. Native subpages still need
      -- their own cursor and contextual messages.
      local panel=b.panel
      if panel and panel.page=="party" and not panel.notice
          and self.panel and self.panel.partySource==panel then
        self.panel.index=panel.cursor or self.panel.index
        return
      end
      return self:lowerBattleMenu(b)
    end
    if g.dualScreen and not g.bottom then return end
    local target=fieldTarget(g)
    -- Game4 sets prompt on the very first page. Keep showing Gear until
    -- Yes/No is visible, but keep the native gesture guard for the entire text.
    if drawing and promptText(g,target) then return end
    if target==g.dowsing and not self.fieldAvailable then return end
    return target
  end

  -- Frontier scripts put their choices on the upper screen. The lower
  -- screen only advances text, even when a menu is waiting for a row.
  local function roomChoice(app)
    if not app or app.state~="run" or app.child or not app.menu then return end
    local room=optional("src.core.game4.frontier.App")
    if not room or getmetatable(app)~=room then return end
    local m=app.menu
    if not m.result and (m.shown and m.rows or m.text and not m.items) then return m end
  end

  local function roomLayout(m)
    local n=m.rows or 2
    local paged=m.list and #m.items>n
    local step=math.min(40,math.floor(176/n))
    return n,96-step*n/2,step,paged and 35 or 12
  end

  local function roomButton(choice,x,y)
    local n,top,step,left=roomLayout(choice)
    if left>12 and y>=68 and y<124 then
      if x<left and choice.top>0 then return "left",choice end
      if x>=256-left and choice.top+n<#choice.items then return "right",choice end
    end
    local row=math.floor((y-top)/step)
    if x>=left and x<256-left and row>=0 and row<n then
      if not choice.items then return row,choice end
      local item=choice.items[choice.top+row+1]
      if item and item.value then return row,item end
    end
    return nil,choice
  end

  local function drawRoomChoice(G,m,w,h)
    local font=m.screen.regular
    local n,top,step,left=roomLayout(m)
    local scale=math.min(w/256,h/192)
    G.push("all")
    G.translate((w-256*scale)/2,(h-192*scale)/2)
    G.scale(scale,scale)
    if left>12 then
      G.setColor(.96,.98,.93,1)
      if m.top>0 then G.polygon("fill",7,96,24,84,24,108) end
      if m.top+n<#m.items then G.polygon("fill",249,96,232,84,232,108) end
    end
    for i=0,n-1 do
      local index=(m.top or 0)+i
      local item=m.items and m.items[index+1]
      local text=item and item.text or m.text[index+1]
      local y=top+i*step
      local active=index==m.cursor
      G.setColor(.06,.22,.21,1)
      G.rectangle("fill",left,y+1,256-left*2,step-1,4,4)
      if active then G.setColor(1,.79,.38,1)
      elseif item and not item.value then G.setColor(.64,.79,.76,1)
      else G.setColor(.96,.98,.93,1) end
      G.rectangle("fill",left+1,y+2,254-left*2,step-4,3,3)
      G.setColor(1,1,1,1)
      local width=font:width(text)
      local zoom=math.min(1.5,(step-6)/16,(244-2*left)/math.max(width,1))
      G.push()
      G.translate(128,y+step/2)
      G.scale(zoom,zoom)
      font:draw(text,-math.floor(width/2),-8)
      G.pop()
    end
    G.pop()
  end

  -- Neither movie has controls. The ship film only shows departure,
  -- so its timeline must not imply the player has reached the far port.
  function DS:transportRoute(menu)
    if not self.four or not menu or menu~=self.game.pc then return end
    local port=self.game.player and self.game.player.map
    local ship=(port==330 or port==387) and menu.film and menu.clips
      and type(menu.tick)=="number" and type(menu.length)=="number" and menu.length>0
    if not ship then
      local train=menu.shots and optional("src.core.game4.TrainRide")
      if not train or getmetatable(menu)~=train then return end
    end
    local route=self.transportPanel
    if not route or route.owner~=menu then
      local east=ship and port==330 or not ship and menu.way==0
      local westCity,eastCity=ship and 77 or 76,ship and 54 or 59
      local from,to=self.ids.map(east and westCity or eastCity),self.ids.map(east and eastCity or westCity)
      route={owner=menu,from=self:mapName(from),to=self:mapName(to),east=east,
        ship=ship and self:mapName(self.ids.map(307)) or nil}
      local ok,map=pcall(self.townMap,self)
      if ok and map and map.image then
        route.image=map.image
        for _,point in ipairs(map.places) do
          if point.mapId==from then route.start=point end
          if point.mapId==to then route.finish=point end
        end
      end
      self.transportPanel=route
    end
    if ship then route.progress=math.min(1,menu.tick/menu.length)
    else route.stage=menu.shot end
    return route
  end

  -- The Alph inscription draws the field again behind the slab. Its
  -- native lower menu looks interactive, but any tap dismisses the text.
  function DS:inscription(menu)
    local g=self.game
    if not self.four or not menu or menu~=g.menu or not g.fieldPanel
        or not menu.slab or not menu.text or menu.game~=g then return end
    local map=g.player.map
    if map~=312 and map~=314 and map~=316 and map~=318 then return end
    if not menu.gearInscription then
      local function marker(x,y)
        local G=love.graphics
        G.setColor(.18,.15,.13,1)
        G.circle("fill",x,y,5)
        G.setColor(1,1,1,1)
        G.circle("fill",x,y,4)
        G.setColor(.93,.22,.11,1)
        G.circle("fill",x,y,3)
        G.setColor(1,1,1,1)
      end
      menu.gearInscription=self:regionModel(self:mapName(self.ids.map(map)),marker)
    end
    return menu.gearInscription
  end

  -- The host draws the first-entry page above and only battle scenery
  -- (sometimes solid black) below. Reuse the registered specimen's art.
  function DS:dexRegistration(menu)
    if not self.four or type(menu)~="table" or menu~=self.game.menu or not self.game.fieldPanel
        or not menu.registering or menu.game~=self.game or not menu.mon then return end
    local dex=optional("src.core.game4.Dex")
    if not dex or getmetatable(menu)~=dex then return end
    local card=menu.gearRegistration
    if not card then
      local mon=menu.mon
      local shiny=require("src.core.game4.battle.Shiny").of(menu.player,mon)
      local picture=menu:kit():picture(menu.species,mon.form,false,mon.gender==1,shiny,nil,mon.pid)
      local label=menu:name(menu.species)..(mon.level and "  L"..mon.level or "")
      card={label=label,picture=picture}
      menu.gearRegistration=card
    end
    card.enabled=not menu.away and menu.dark==0
        and not (menu.audio and menu.audio.cryPlaying and menu.audio:cryPlaying())
    return card
  end

  function DS:blackoutDestination(menu)
    if not self.four or not menu or menu~=self.game.pc or not menu.words then return end
    local class=optional("src.core.game4.field.Blackout")
    if not class or getmetatable(menu)~=class then return end
    local events=optional("src.core.game4.field.Events")
    if not events or not events.blackoutSpawn then return end
    local map=events.blackoutSpawn(self.game.player.spawn)
    return self:mapName(self.ids.map(map))
  end

  function DS:drawFieldMenu(G,w,h)
    local g=self.game
    if not self.four then
      local scale=math.min(w/256,h/192)
      G.push("all")
      G.clear(.05,.08,.11,1)
      G.translate((w-256*scale)/2,(h-192*scale)/2)
      G.scale(scale,scale)
      G.setColor(1,1,1,1)
      if self.cgearPanel then
        g.menu:idle(g.player,g.time)
        G.setColor(.10,.24,.31,1)
        G.rectangle("fill",0,192,256,19)
        G.setColor(1,1,1,1)
        g.font:draw(self.translate("BACK"),128,193,{align="center",color={1,1,1},shadow=false})
      elseif g.mode=="options" then g.optionsPage:draw()
      elseif g.mode=="menu" then g.menu:gearDraw(g.player,g.time)
      elseif g.mode=="services" then
        if g.service.screen and g.service.screen.gearDressing then
          G.intersectScissor((w-256*scale)/2,(h-192*scale)/2,256*scale,192*scale)
        end
        if g.service.screen then g.service.screen.gearLower(g)
        else require("src.core.game5.menu.Services").draw(g) end
      elseif g.mode=="name" then g.naming:draw(g.time,true)
      elseif g.mode=="musical" then
        local view=require("src.core.game5.activities.MusicalView")
        view.draw(g,2)
        if view.shade(g.musical)==0 then
          g.options.buttons:draw(g.text:get(25,3),88,168,80,false,true)
        end
      elseif g.mode=="global" then g.global:paint(2)
      elseif g.mode=="words" then g.words:draw(2)
      elseif g.mode=="party" then
        g.battle:drawParty(g.player,g.cursor,g.time,g.partyPrompt or g.text:get(157,13))
      elseif g.mode=="bag" then
        if g.dualScreen then require("src.core.game5.Bag").draw(g,2)
        else G.draw(g.canvas,0,0,0,256/g.canvas:getWidth(),192/g.canvas:getHeight()) end
      else g.battle:draw(g.time,2) end
      G.pop()
      return
    end
    local source=g.battle and (g.dualScreen and g.bottom or self.panelCanvas) or g.dualScreen and g.bottom or g.canvas
    if g.title and g.pc then source=g.canvas
    elseif splitMenu(self) and self.drawnMenu==fieldTarget(g) then source=self.panelCanvas end
    local scale=math.min(w/source:getWidth(),h/source:getHeight())
    G.clear(.05,.08,.11,1)
    G.setColor(1,1,1,1)
    G.draw(source,(w-source:getWidth()*scale)/2,(h-source:getHeight()*scale)/2,0,scale,scale)
    local choice=not g.battle and roomChoice(g.pc)
    if choice then drawRoomChoice(G,choice,w,h) end
    local scene=g.battle
    if scene and scene.evolution and scene.arrow and not scene.menu and not scene.panel then
      local x,y=w/2,h/2
      G.setColor(.1,.14,.21,1)
      G.polygon("fill",x-14,y-6,x+14,y-6,x,y+11)
      G.setColor(1,1,1,1)
      G.polygon("fill",x-10,y-4,x+10,y-4,x,y+7)
    end
  end

  -- Gear opens Bag directly, the native start menu nests it as a panel.
  -- Direct Bag.panel is a background image, not a nested menu.
  local function fieldPanel(menu)
    if type(menu)=="table" then return type(menu.panel)=="table" and menu.panel or menu end
  end

  -- The Mailbox and Apricorn Box open Party as a child of the PC
  -- application. The same picker can also be inside a field Bag.
  local function childParty(g,menu)
    if type(menu)~="table" or (menu~=g.menu and menu~=g.pc) then return end
    local panel=menu==g.menu and fieldPanel(menu) or menu
    local party=panel.party
    if type(party)~="table" then return end
    if menu==g.menu or (getmetatable(party) and getmetatable(party)==optional("src.core.game4.Party")) then
      return party
    end
  end

  -- A held letter or an item swap can ask a second question at the
  -- exact same coordinates while Party stays open.
  local function treatment(g,menu)
    local party=childParty(g,menu)
    if not party and menu and menu==g.menu then party=fieldPanel(menu) end
    if party and type(party.errand)=="table" then return party.errand end
  end

  function DS:fieldLevelWindow(menu)
    local task=treatment(self.game,menu)
    if task and task.stats and task.stats.new then return task.stats end
  end

  -- Berry Pots and Party keep the outer panel alive while delegating
  -- item touches to a separate Bag. Giving an item can act immediately.
  local function nestedBag(g,menu)
    if type(menu)~="table" or (menu~=g.menu and menu~=g.pc) then return end
    local panel=menu==g.menu and fieldPanel(menu) or menu
    local bag=panel.bag
    if type(bag)=="table" and getmetatable(bag) and getmetatable(bag)==optional("src.core.game4.Bag") then
      return bag
    end
  end

  local function menuPage(g,menu)
    -- Do not turn a press to advance text into a confirmation when the
    -- native Yes/No buttons appear before the player lifts their finger.
    if menu and menu==g.prompt then
      if promptText(g,menu) then return g.dialog end
      return g.after or menu
    end
    if menu and menu==g.choice and g.starterView then return g.starterView.phase end
    if type(menu)~="table" then return end
    if menu==g.list then return menu.done or menu end
    if menu==g.title and not introMenu(g) then return titlePage(g) end
    if g.title and menu==g.pc then return menu.list or menu.message or menu.card or menu end
    if menu==g.title and menu.intro then
      local intro=menu.intro
      -- The Yes/No buttons only appear after the prompt finishes.
      if (menu.mode=="confirm" or menu.mode=="confirmName") and intro:isPrinting() then return intro end
      return table.concat({menu.mode,intro.id or 0,intro.page or 0,intro.step or 0},":")
    end
    local naming=namingPanel(g)
    if naming and (menu==naming or menu==g.pc) then
      return naming.grids and naming.grids[naming.page] or naming
    end
    local bag=nestedBag(g,menu)
    if bag then return bag.actions or bag end
    if menu==g.pc and menu.store and menu.detail then return menu.detail end
    if menu==g.pc and menu.gearRecords then return menu.board[menu.index+1] end
    -- A finger held during the animation must not choose a nickname.
    if menu==g.pc and menu.gearHatch then return menu.choice or menu end
    if menu==g.pc and menu.engines and menu.higher then
      return menu.child or menu.subject or menu.menu or menu
    end
    if menu==g.pc and menu.state and menu.upper and menu.drawLower then
      local child=menu.child
      return roomChoice(menu) or child and (child.ask or child.summary or child) or menu
    end
    -- The tutorial timer can move from Fight to moves during a press.
    if menu==g.battle and menu.tutorialMode then return menu.menu end
    if menu==g.battle and menu.evolution then return menu.menu or menu.arrow or menu.text end
    if menu==g.menu and menu.recomp and menu.recomp.top then return menu.recomp:top() end
    local task=treatment(g,menu)
    if task then
      local cover=task.cover
      if type(cover)=="table" then return cover.confirm and cover.slot or cover end
      return task.stats or task.prompt or task.message or task
    end
    if menu==g.pc then
      local party=childParty(g,menu)
      if party then return party end
    end
    local panel=fieldPanel(menu)
    if type(panel)~="table" then return panel end
    if panel.toss and not panel.toss.over then return panel.toss end
    return panel.prompt or panel.question or panel.actions or panel.summary or panel.recomp
      or panel.saving or panel.page or panel.party or panel
  end

  local function cancelPick(drag)
    local box=drag and drag.selector
    if box and box.held and box.held.touch then box:back() end
  end

  -- Pokéathlon samples Ui.finger once per game tick. Preserve the start
  -- and final position even when a short flick arrives in a single poll.
  local function eventFinger(self,menu,drag)
    local scene=menu.scene
    drag.event=scene
    local queue=menu.gearFlicks
    if queue then
      queue[math.min(#queue+1,4)]=drag
      return
    end
    queue={drag}
    menu.gearFlicks,menu.touching=queue,true
    menu.finger=function()
      local pen=queue[1]
      if pen.cancelled or not self.fieldAvailable or self.game.menu~=menu or menu.scene~=scene or scene.done then
        cancelPick(pen)
        menu.finger,menu.touching,menu.gearFlicks=nil,false,nil
        return
      end
      local x,y=pen.x,pen.y
      if not pen.sampled then
        pen.sampled=true
        x,y=pen.startX,pen.startY
      end
      if self.stylus==pen or x~=pen.lastX or y~=pen.lastY then
        pen.lastX,pen.lastY=x,y
        return x,y
      end
      -- A released tick separates two gestures that arrived together.
      table.remove(queue,1)
      if not queue[1] then menu.finger,menu.touching,menu.gearFlicks=nil,false,nil end
    end
  end

  -- AlphPuzzle polls the primary mouse for touch holds. Keep the piece
  -- on the companion until release and let Game4 settle or rotate it.
  local function puzzleMove(self,drag,x,y,release)
    local menu,h=drag.menu,drag.tile
    if menu.held~=h then return end
    h.x=math.max(48,math.min(208,math.floor(x)))
    h.y=math.max(16,math.min(176,math.floor(y)))
    local col,row=math.floor(h.x/32)-1,math.floor(h.y/32)
    if col~=h.tile.x or row~=h.tile.y then h.moved=true end
    if h.moved then
      local blocked=(col==0 or col==5) and (row==0 or row==5)
      for _,t in ipairs(menu.tiles) do
        if t~=h.tile and t.x==col and t.y==row then blocked=true end
      end
      h.toX,h.toY=blocked and 0 or col,blocked and 0 or row
    end
    if release then
      -- A stationary long press puts the piece back without rotating it.
      if not h.moved and love.timer.getTime()-drag.since>=0.1 then
        h.moved,h.toX,h.toY=true,h.tile.x,h.tile.y
      end
      h.by,menu.cursor="keys",{x=h.tile.x,y=h.tile.y}
      withLower(self,menu.keypressed,menu,"z")
      menu.cursor=nil
    end
  end

  -- Game4 polls the primary mouse for the detector. Feed the companion
  -- pen through its pad path only for the detector's own update. Movement
  -- and field actions keep the real input state.
  local function bindDetector(self,machine)
    if machine.gearDetector then return end
    local input=optional("src.core.Input")
    if not input or not input.state then return end
    local update=machine.update
    machine.gearDetector=true
    machine.update=function(owner,dt)
      local pen=self.stylus
      if not pen or pen.detector~=owner or owner.shade or self.game.dowsing~=owner
          or (pen.x-84)^2+(pen.y-100)^2>72^2 then return update(owner,dt) end
      local pad,free,a=owner.pad,owner.free,input.state.a
      owner.px,owner.py=math.floor(pen.x),math.floor(pen.y)
      owner.pad,owner.free,input.state.a=true,true,true
      local ok,result=pcall(update,owner,dt)
      input.state.a=a
      if self.game.dowsing==owner then owner.pad,owner.free=pad,free end
      if not ok then error(result,0) end
      return result
    end
  end

  -- Storage reads the starting slot from Flow:poll, then samples Stylus:held
  -- each tick until release. Only intercept occupied slots on the active grid.
  local function storageDrag(self,menu,drag,x,y)
    if menu~=self.game.pc or menu.detail or menu.prompt or not menu.store or not menu.places
        or not menu.dragged or not menu.pointer or not getmetatable(menu)
        or getmetatable(menu)~=optional("src.core.game4.field.PC") then return false end
    local grid=optional("src.core.game4.boxes.Grid")
    local flow=optional("src.core.game4.Flow")
    if not grid or not flow or not flow.hit then return false end
    local layout,places=menu.layout,menu.places
    local slot
    if layout==grid.tray then slot=flow.hit(places.trayParty,x,y)
    elseif layout==grid.deposit or layout==grid.party or layout==grid.partyItems then
      slot=flow.hit(places.party,x,y)
    end
    if slot then slot=slot+29
    elseif layout==grid.tray or layout==grid.move or layout==grid.withdraw or layout==grid.items then
      local hit=flow.hit(places.slots,x,y)
      if hit then slot=hit-1 end
    end
    local record=slot and menu.store:at(slot)
    if not record or menu.mode==3 and not menu:heldBy(slot) then return false end
    local box=menu.store.active
    menu:pointer(x,y)
    local pen=menu.stylus
    local function restore()
      pen.held,pen.press,pen.down=nil,nil,false
    end
    -- A new native press supersedes a tap ignored during a box animation.
    pen.press=function(owner,...)
      restore()
      return owner:press(...)
    end
    pen.held=function()
      if drag.finished then restore();return end
      if drag.cancelled or not self.fieldAvailable or self.game.pc~=menu or menu.detail or menu.prompt
          or menu.layout~=layout or menu.store.active~=box or menu.store:at(slot)~=record then
        -- Give follow() one invalid destination so a prior hover cannot drop.
        drag.finished=true
        return -1,-1
      end
      if self.stylus~=drag then drag.finished=true end
      return drag.x,drag.y
    end
    return true
  end

  -- The editor consumes one queued press, then polls the pen until lift.
  -- Leave placement, inventory and the capsule boundary to the native editor.
  local function capsuleDrag(self,menu,drag,x,y)
    if menu~=self.game.pc or not menu.editing or not menu.active or menu.question
        or not getmetatable(menu) or getmetatable(menu)~=optional("src.core.game4.BallCapsuleEditor") then return false end
    x,y=math.floor(x),math.floor(y)
    for _,area in ipairs(menu:targets()) do
      if x>=area.x and x<area.x+area.w and y>=area.y and y<area.y+area.h then
        if area.button then return false end
        if menu.held or #menu.queue>0 then return true end
        -- Both taking and lifting a seal change the stacking order.
        local ranks={}
        for _,item in pairs(menu.slots) do
          if item then ranks[item]=item.rank end
        end
        local seal=menu.slots[area.slot]
        local ox,oy=seal and seal.x or x,seal and seal.y or y
        menu:pointer(x,y)
        local function restore()
          menu.pointer,menu.stylus=nil,nil
        end
        -- A full capsule or empty case may reject the pickup without polling.
        menu.pointer=function(owner,...)
          restore()
          return owner:pointer(...)
        end
        menu.stylus=function()
          if drag.finished then restore();return end
          if drag.cancelled or not self.fieldAvailable or self.game.pc~=menu or not menu.active then
            drag.finished=true
            for item,rank in pairs(ranks) do item.rank=rank end
            return ox,oy
          end
          if self.stylus~=drag then drag.finished=true end
          return math.floor(drag.x),math.floor(drag.y)
        end
        return true
      end
    end
    return false
  end

  -- Geonet treats a short stationary press as zoom. Preserve the final
  -- displacement on a quick swipe, without turning its release into a tap.
  local function globeDrag(self,menu,drag,x,y)
    if menu~=self.game.menu or not menu.globe or not getmetatable(menu)
        or getmetatable(menu)~=optional("src.core.game4.field.Geonet")
        or y>=160 and y<=184 and (x<=64 or x>=192) then return false end
    if menu.touch or menu.drag then return true end
    drag.globe=true
    x,y=math.floor(x),math.floor(y)
    menu:mousepressed(x*2,y*2,1)
    menu.stylus=function()
      local pen=menu.drag
      local u,v=math.floor(drag.x),math.floor(drag.y)
      if math.abs(u-x)>=4 or math.abs(v-y)>=4 then pen.left=0 end
      if self.stylus~=drag then
        menu.stylus=nil
        if pen.x==u and pen.y==v then return end
      end
      return u,v
    end
    return true
  end

  -- ScratchCard polls at 30 Hz and interpolates between samples. Preserve
  -- corners between polls and insert a pen lift between separate strokes.
  local function scratchPen(self,menu,drag,x,y)
    local queue=menu.gearScratches
    if not queue then
      queue={}
      menu.gearScratches=queue
      local native=menu.stylus
      menu.stylus=function(owner)
        local stroke=queue[1]
        if not stroke then return native(owner) end
        if not self.fieldAvailable or self.game.pc~=owner or owner.state~="scratch"
            or stroke.mask~=owner.mask or owner.other then
          for i=#queue,1,-1 do queue[i]=nil end
          return
        end
        if not stroke.cancelled then
          if not stroke.started then
            stroke.started=true
            return stroke.startX,stroke.startY
          end
          local sample=table.remove(stroke.samples,1)
          if sample then return sample.x,sample.y end
          if self.stylus==stroke then return stroke.x,stroke.y end
        end
        table.remove(queue,1)
      end
    end
    if queue[1] and queue[1].mask~=menu.mask then
      for i=#queue,1,-1 do queue[i]=nil end
    end
    drag.startX,drag.startY,drag.mask,drag.samples=x,y,menu.mask,{}
    queue[math.min(#queue+1,4)]=drag
  end

  local function dexBar(dex,name)
    local bar=dex.bars[name]
    return bar and bar.row==bar.to and bar.row<24
  end

  -- A slide off Cancel must not apply a filter or clear all search criteria.
  local function dexButton(dex,x,y)
    if dexBar(dex,"menu") or dexBar(dex,"page") then
      if y>=164 and y<=187 then
        if x>=4 and x<=75 then return "left",dex.show end
        if x>=180 and x<=251 then return "cancel",dex.show end
        if x>=92 and x<=163 and dexBar(dex,"menu") then return "search",dex.show end
      end
    elseif dexBar(dex,"tabs") then
      if y>=168 and y<=183 and x%64>=7 and x%64<=57 then return math.floor(x/64),dex.show end
    elseif y>=152 and y<=187 and (dexBar(dex,"cover") or dexBar(dex,"list") or dexBar(dex,"results")) then
      local slot=math.floor(x/64)
      if dexBar(dex,"cover") and slot==2 then slot=1 end
      return slot,dex.show
    end
    return nil,dex.show
  end

  -- Only pass presses through early where the native Pokédex polls Stylus.
  -- All ordinary choices, including the buttons below the sliders, stay taps.
  local function dexDrag(self,menu,drag,x,y)
    local dex=menu.panel
    if not dex.bars or not dex.mousepressed
        or not getmetatable(dex) or getmetatable(dex)~=optional("src.core.game4.Dex") then return false end
    local rail=x>=231 and x<=252
    local cover=dexBar(dex,"cover") and y<=151
    local pull=dexBar(dex,"list") and x<=23 and y<=124
    local slider=dexBar(dex,"page") and (dex.notice==5 or dex.notice==6)
        and x>=10 and x<=245 and (y>=46 and y<=73 or y>=118 and y<=145)
    local rows=dexBar(dex,"tabs") and (dex.tab==1 and dex.area and dex.area.rows or dex.tab==3 and dex.rows)
    if not (cover or pull or slider or rail and (
        (dexBar(dex,"list") or dexBar(dex,"results")) and y>=21 and y<=130
        or rows and y>=rows.centre-43 and y<=rows.centre+42)) then return false end
    local page=dex.show
    local resetX
    if cover or pull then resetX=x
    elseif slider and x>=26 and x<=229 then
      local field=(dex.notice==5 and "height" or "weight")..(y<100 and "Max" or "Min")
      resetX=52+dex.want[field]
    end
    dex:mousepressed(x*2,y*2,1)
    local pen=dex.stylus
    local function restore()
      pen.held,pen.press,pen.down=nil,nil,false
    end
    pen.press=function(owner,...)
      restore()
      return owner:press(...)
    end
    pen.held=function()
      if self.game.menu~=menu or menu.panel~=dex or dex.show~=page
          or drag.lastTick and drag.lastTick~=dex.tick then restore();return end
      -- A scrollbar reads the same sample twice per tick. Retain the final
      -- point through that tick even when the entire swipe arrived together.
      if self.stylus~=drag then drag.lastTick=dex.tick end
      if drag.cancelled or not self.fieldAvailable then
        if resetX then return resetX,y end
        restore()
        return
      end
      return drag.x,drag.y
    end
    return true
  end

  -- Native drag handlers poll the primary mouse. Feed companion positions
  -- to the active card instead, leaving ordinary buttons release-driven.
  local function stylus(self,menu,action,x,y)
    local down=action=="down"
    if down and self.stylus then
      cancelDrag(self.stylus)
      self.stylus=nil
    end
    local drag=self.stylus
    if not drag and not down then return false end
    if drag and (drag.menu~=menu or not drag.fly and drag.panel~=menu.panel or action=="cancel") then
      cancelDrag(drag)
      self.stylus=nil
      return true
    end
    local inside=x and y and x>=0 and x<240 and y>=18 and y<198
    if not inside then
      if drag and (action~="move" or drag.detector) then
        cancelDrag(drag)
        self.stylus=nil
      end
      return drag~=nil
    end
    x,y=x*256/240,(y-18)*192/180
    if down then
      if type(menu)~="table" or self.game.battle then return false end
      local panel=menu.panel
      drag={menu=menu,panel=panel}
      local scene=menu.scene
      if menu==self.game.dowsing and (x-84)^2+(y-100)^2<=72^2 then
        bindDetector(self,menu)
        drag.detector=menu
      elseif type(scene)=="table" and scene.ui==menu and scene.picked and not scene.question
          and not scene.held and not scene.leaving and not menu.finger
          and (x>=8 and x<152 and y>=28 and y<148 or x>=200 and x<224 and y>=32 and y<136)
          and getmetatable(scene)==optional("src.core.game4.pokeathlon.Box")
          and menu.fades and not next(menu.fades) then
        -- The selector picks up on touch and drops at the last held position.
        -- Page arrows, Cancel and confirmation remain release-driven.
        scene:touch(math.floor(x),math.floor(y))
        if not scene.held or not scene.held.touch then return true end
        drag.selector=scene
        drag.startX,drag.startY=math.floor(x),math.floor(y)
        eventFinger(self,menu,drag)
      elseif type(scene)=="table" and scene.stylus and scene.ui==menu and menu.pointer
          and (not menu.finger or menu.gearFlicks)
          and getmetatable(menu)==optional("src.core.game4.pokeathlon.Ui") then
        drag.startX,drag.startY=math.floor(x),math.floor(y)
        eventFinger(self,menu,drag)
      elseif menu==self.game.menu and menu.tiles and menu.mousepressed and not menu.quit
          and getmetatable(menu) and getmetatable(menu)==optional("src.core.game4.AlphPuzzle")
          and x>=32 and x<224 and not (x>=209 and y>=169) then
        if menu.held then return true end
        withLower(self,menu.mousepressed,menu,x*2,y*2,1)
        if not menu.held then return true end
        drag.tile,drag.since=menu.held,love.timer.getTime()
        drag.tile.by="gear"
      elseif menu==self.game.menu and menu.right and not menu.menu and not menu.fade and not menu.move
          and getmetatable(menu) and getmetatable(menu)==optional("src.core.game4.FlyMap")
          and x>=40 and x<224 and y>=16 and y<144 then
        -- FlyMap.panel is regenerated artwork, not a change of input owner.
        -- An eligible destination opens a question and has no pan anchor.
        menu:mousepressed(x*2,y*2,1)
        if menu.anchor then
          drag.fly=menu.anchor[1]
          menu.anchor=nil
        end
      elseif menu==self.game.pc and menu.state=="scratch" and not menu.coin and not menu.other
          and y<160 and getmetatable(menu) and getmetatable(menu)==optional("src.core.game4.frontier.ScratchCard")
          and menu.mask and menu.stylus then
        scratchPen(self,menu,drag,x,y)
      elseif menu.gearCarry then
        if menu.prompt or (menu.gearCarry=="box" and (menu.message or menu.faint or x>=100))
            or (menu.gearCarry=="dress" and (menu.framed~=0 or y>=144)) then return false end
        drag.pen=menu
      elseif menu.gearSlider then
        if not menu.sentence or not menu.thumb or menu.listing or menu.asking or menu.raised~=0
            or math.abs(x-menu.thumb)>10 or math.abs(y-64)>12 then return false end
        drag.pen=menu
      elseif menu.gearPen and x>=32 and x<224 and y>=72 and y<136 then
        drag.pen=menu
      elseif menu==self.game.menu and type(panel)=="table" and not panel.change and not panel.submenu and not panel.lines then
        local map,radio=panel.map,panel.radio
        if type(map)=="table" and type(map.marks)=="table" and map.marks.touching and y<160 then
          bindPen(self,map.marks)
          drag.pen=map.marks
        elseif type(map)=="table" and map.pull and not map.marks and x>=8 and x<200 and y>=8 and y<144 then
          if not map:mousepressed(x,y) then return true end
          panel.tuning=true
          drag.map,drag.anchor=map,map.anchor
          map.anchor=nil
        elseif type(radio)=="table" and radio.active and radio.pointer and (x-radio.x)^2+(y-radio.y)^2<=64 then
          panel.tuning=true
          drag.radio=radio
          radio:pointer(x,y)
        elseif not dexDrag(self,menu,drag,x,y) then return false end
      elseif not storageDrag(self,menu,drag,x,y) and not capsuleDrag(self,menu,drag,x,y)
          and not globeDrag(self,menu,drag,x,y) then return false end
      if drag.pen then
        local strokes=drag.pen.gearPen
        drag.startX,drag.startY,drag.samples=x,y,{}
        strokes[#strokes+1]=drag
      end
      self.stylus=drag
      self.menuDown,self.menuPage=nil,nil
    elseif drag.fly and not menu.move and not menu.menu and not menu.fade then
      -- The 24-column window scrolls in five-pixel steps. Keep the
      -- selected square visible with one column on either side.
      local delta=x-drag.fly
      local cells=delta<0 and math.ceil(delta/5) or math.floor(delta/5)
      local left=math.max(1,menu.x-22,math.min(menu.right-23,menu.x-1,menu.left-cells))
      if cells~=0 and left~=menu.left then drag.fly,menu.left=x,left end
    elseif drag.tile then
      puzzleMove(self,drag,x,y,action=="up")
    elseif drag.samples and (x~=drag.x or y~=drag.y) then
      -- A marker needs only its most recent drop position. Ink also needs
      -- intermediate corners, but must not trail a high-rate stylus forever.
      local points=drag.samples
      local ink=drag.pen==menu or drag.mask
      if ink and #points>=4 then
        local best,remove=math.huge,1
        for i=2,#points do
          local a,b,c=points[i-1],points[i],points[i+1] or {x=x,y=y}
          local area=math.abs((b.x-a.x)*(c.y-a.y)-(b.y-a.y)*(c.x-a.x))
          if area<best then best,remove=area,i end
        end
        table.remove(points,remove)
      end
      points[ink and #points+1 or 1]={x=x,y=y}
    elseif drag.map and drag.panel.map==drag.map and not drag.map.marks and drag.anchor then
      drag.map.anchor=drag.anchor
      drag.map:pull(x,y)
      drag.map.anchor=nil
    elseif drag.radio and drag.radio.active then
      -- Radio:pointer only accepts points close to the knob. Interpolate
      -- sparse samples without touching the four station presets.
      local r=drag.radio
      local ox,oy=r.x,r.y
      local steps=math.ceil(math.max(math.abs(x-ox),math.abs(y-oy))/4)
      for i=1,steps do
        local px,py=ox+(x-ox)*i/steps,oy+(y-oy)*i/steps
        if (px-128)^2+(py-92)^2>52^2 then break end
        r:pointer(px,py)
      end
    end
    if drag.event then x,y=math.floor(x),math.floor(y) end
    drag.x,drag.y=x,y
    if action~="move" and not down then self.stylus=nil end
    return true
  end

  local function shortcut(g,menu,x,y)
    if not x or not y or type(menu)~="table" or menu~=g.menu or not menu.drawItems
        or menu.panel or menu.saving or menu.recomp or menu.contest then return end
    local reg=optional("src.core.game4.field.Registered")
    local slot=reg and reg.hit and reg.hit(g.player,x*256/240,(y-18)*192/180)
    if slot then return reg.list(g.player)[slot] end
  end

  -- Ask Game4 to hit-test its own one- or two-column choice layout.
  -- The probe has no live cursor, callback or sound output.
  local function fieldChoice(g,menu,x,y)
    local list=menu==g.list and g.list
    if g.pressing then return "busy",g.pressing end
    if not list and (not g.pages or g.pages[1] or g.isPrinting and g:isPrinting()) then return end
    if list and not list.items then return end
    if list and not (list.items.buttons and #list.items>=2 and #list.items<=8) then
      if not list.top or not list.left or not list.cursor then return end
      local count=math.min(8,#list.items)
      local row=math.floor((y-list.top)/16)+1
      if x>=list.left and row>=1 and row<=count then
        local index=row+math.max(0,math.min(list.cursor-math.ceil(count/2),#list.items-count))
        return index,list.items[index]
      end
      return
    end
    if not list and not (g.events and g.events.thread) then
      if x>=208 and y>=80 and y<144 then return y<112 and 1 or 2,g.after end
      return
    end
    local choices=optional("src.core.game4.field.Choices")
    if not choices or not choices.pointer then return end
    local probe={dualScreen=true,events={thread=true},prompt=true,pages={},
      list=list and {items=list.items},effect=function() end,isPrinting=function() return false end}
    choices.pointer(probe,x,y)
    local index=probe.pressing and probe.pressing.at
    if index then return index,list and list.items[index] or g.after end
  end

  local function partyButton(panel,x,y)
    if panel.bag or panel.summary or panel.errand then return end
    if panel.notice or panel.pour or panel.slide then return "busy",panel.notice or panel.pour or panel.slide end
    local widgets=optional("src.core.game4.battle.Widgets")
    if not widgets or not widgets.hit then return end
    if panel.buttons then return widgets.hit(panel.buttons,x,y),panel.buttons end
    if x>=200 and x<256 and y>=160 and y<192 then return "cancel" end
    -- The field party shares the battle grid but has a wider Cancel.
    local regions=panel.details and panel.details.buttons
    local slot=regions and regions.party and widgets.hit(regions.party,x,y)
    if slot and panel.mons[slot] then
      local party=panel.player and panel.player.party
      return slot,party and party[slot] or panel.mons[slot]
    end
  end

  -- Counter uses inclusive DS rectangles, unlike the Bag grid. Preserve
  -- the displayed item when a controller changes pages during a press.
  local function counterButton(shop,x,y)
    if shop.words and not shop.words.done then return "printing",shop.words end
    if shop.blink or shop.lit then return "busy",shop.blink or shop.lit end
    if shop.prompt then
      if x>=208 and x<256 and y>=48 and y<112 then
        return y<80 and "yes" or "no",shop.prompt
      end
    elseif shop.page=="quantity" then
      if y>=168 and y<=191 then
        if x>=96 and x<=173 then return "buy",shop.quantity end
        if x>=178 and x<=255 then return "cancel",shop.item end
      end
      local digit=x>=120 and x<=151 and 10 or x>=152 and x<=183 and 1
      if digit then
        if y>=88 and y<=111 then return digit,shop.item end
        if y>=136 and y<=159 then return -digit,shop.item end
      end
    elseif shop.page=="list" then
      if y>=168 and y<=191 then
        if x>=0 and x<=39 then return "previous",shop.first end
        if x>=40 and x<=79 then return "next",shop.first end
        if x>=192 and x<=255 then return "cancel",shop.first end
      end
      local row=y>=32 and y<=73 and 0 or y>=74 and y<=117 and 2 or y>=118 and y<=153 and 4
      local col=x>=0 and x<=127 and 1 or x>=128 and x<=255 and 2
      if row and col then
        local index=shop.first+row+col
        return index,shop.items[index]
      end
    end
  end

  -- Game4 uses two digits for selling and three for discarding. Only
  -- the digits needed for the current stack have active arrows.
  local function bagButton(bag,x,y,dual)
    local qty=bag.toss
    if bag.flash then return "busy",bag.flash end
    local message=bag.running and bag.words and bag.words.message
    if message and message.shown and message.shown<#message.text then return "printing",message end
    if qty and not qty.over then
      if y>=168 and y<192 then
        if x>=96 and x<=173 then return "amount",qty.count end
        if x>=178 and x<256 then return "cancel",qty end
      end
      local digit=math.floor((x-120)/32)
      if digit>=qty.places-qty.digits and digit<qty.places then
        if y>=88 and y<=111 then return digit,qty end
        if y>=136 and y<=159 then return digit+qty.places,qty end
      end
    elseif bag.notice then return "notice",bag.notice
    elseif bag.question then
      if x>=200 and x<248 and y>=48 and y<112 then return y<80 and "yes" or "no",bag.resolve end
    elseif bag.actions then
      if x>=192 and y>=168 then return "cancel",bag.actions end
      local col=x>=0 and x<94 and 1 or x>=96 and x<192 and 2
      if col and y>=128 and y<192 then
        local slot=col+(y>=160 and 2 or 0)
        return slot,bag.actions[slot]
      end
    elseif y>=0 and y<32 then
      return "pocket",math.floor(x/32)
    elseif y>=168 then
      if x>=192 then return "cancel",bag.pocket end
      if x<80 then return x<40 and "previous" or "next",bag.pocket end
    elseif bag.items then
      local size,top=dual and 6 or 4,dual and 36 or 32
      if y>=top and y<top+20*size and x>=0 and x<256 then
        local first=math.floor(((bag.selection or 1)-1)/size)*size
        local index=first+2*math.floor((y-top)/40)+math.floor(x/128)+1
        return index,bag.items[index]
      end
    end
  end

  -- Frontier Confirm and Cancel share a single corner. Keep confirmation
  -- tied to the ordered roster shown at press time, even with pad input.
  local function frontierButton(panel,x,y)
    if panel.details then return nil,panel.details end
    if panel.buttons or panel.notice then return partyButton(panel,x,y) end
    if x>=200 and y>=160 then
      if y>=176 then return "cancel",panel end
      return "confirm",table.concat(panel.order,",")
    end
    local col=x>=128 and 1 or 0
    local row=math.floor((y-8*col)/48)
    if row>=0 and row<3 then
      local slot=row*2+col+1
      if panel.mons[slot] then return slot,panel.player.party[slot] end
    end
    return nil,panel
  end

  local function recordButton(panel,x,y)
    local state=panel.state
    if y>=168 and y<184 then
      if x>=192 then return "back",state end
      if x>=8 and x<136 then return "delete",state end
    elseif state=="delete" and y>=56 and y<72 and x>=40 and x<216 then
      return panel.row,state
    elseif state=="browse" then
      if (x-16)^2+(y-96)^2<256 then return "left",state end
      if (x-240)^2+(y-96)^2<256 then return "right",state end
    end
    return nil,state
  end

  local function hallButton(panel,x,y)
    if panel.state~="input" then return nil,panel.state end
    if y>=88 and y<120 then
      if x<24 then return "previous",panel.team end
      if x>=232 then return "next",panel.team end
    end
    if x>=192 and y>=160 then return "exit",panel.team end
    for i=0,5 do
      if (x-56-i%3*72)^2+(y-64-math.floor(i/3)*64)^2<32*32 then return i,panel.team end
    end
    return nil,panel.team
  end

  local function capsuleButton(menu,x,y)
    if menu.party then return partyButton(menu.party,x,y) end
    if menu.question then
      if x>=200 and x<248 and y>=48 and y<112 then
        return y<80 and "yes" or "no",menu.question
      end
      return nil,menu.question
    end
    if menu.menu then
      local row=y-(24-3*#menu.menu.items)*8
      if x>=184 and x<248 and row>=0 and row%24<16 then
        return math.floor(row/24),menu.menu
      end
      return nil,menu.menu
    end
    if menu.editing then
      if not menu.active then return "busy",menu.show end
      for i,button in ipairs(menu.buttons or {}) do
        if x>=button[1]-button[3] and x<button[1]+button[3]
            and y>=button[2]-button[4] and y<button[2]+button[4] then return i,menu end
      end
      return nil,menu
    end
    -- In Shift mode a destination tap immediately swaps both designs.
    if menu.message then return "message",menu.message end
    local phase=menu.other or menu
    for slot=0,11 do
      if (x-40-slot%4*56)^2+(y-24-math.floor(slot/4)*56)^2<24*24 then
        return slot,phase
      end
    end
    if x>=192 and y>=168 then return "exit",phase end
    return nil,phase
  end

  -- Voltorb Flip reuses the same panel for the board, pencil and quit prompt.
  -- A new deal replaces the memo table even if the cursor stays put.
  local function flipButton(panel,x,y)
    local ask,m=panel.ask,panel.menu
    if ask then
      if x>=ask.x and x<ask.x+48 and y>=ask.y and y<ask.y+64 then
        return y<ask.y+32 and "yes" or "no",ask
      end
      return nil,ask
    end
    if m then
      local dy=y-m.y-8
      if x>=m.x+8 and x<m.x+8+m.width and dy>=0 and dy<#m.items*24 and dy%24<16 then
        return math.floor(dy/24)+1,m
      end
      return nil,m
    end
    local words=panel.words
    if words and not words.done then return words.pause,words.chars end
    local mode=panel.doing
    if mode~="wait" and mode~="memo" and mode~="memoPad" then return nil,mode end
    local marks=panel.board.memo
    if x>=192 and x<256 then
      if y>=8 and y<72 then return mode.."Memo",marks end
      if y>=160 and y<192 then return mode.."Quit",marks end
      if panel.pencil and panel.pads then
        for id,pos in pairs(panel.pads) do
          if x>=pos[1] and x<pos[1]+24 and y>=pos[2] and y<pos[2]+24 then
            return mode.."Mark"..id,marks[panel.at]
          end
        end
      end
    end
    x,y=x-8,y-8
    if x>=0 and x<160 and y>=0 and y<160 and x%32<24 and y%32<24 then
      return mode.."Card"..(math.floor(y/32)*5+math.floor(x/32)),marks
    end
    return nil,marks
  end

  -- Plaza displays choices on the upper screen and ignores stylus events in dual mode.
  -- Mirror the visible rows below and keep the native toy button usable.
  local function plazaButton(panel,x,y)
    local list=panel.list
    if panel.dark>0 then return end
    if not list then
      local words=panel.words
      if words and y>=144 and (words.waits or panel.shown<#words.text) then
        return words.waits and "advance" or "print",words
      end
      if not words and panel.panel and not panel.card and x>=40 and x<216 and y>=32 and y<160 then
        return "toy",panel.own
      end
      return nil,words
    end
    local row=math.floor((y-list.y)/16)
    if x>=list.x and x<list.x+list.w and row>=0 and row<list.most then
      if x>=list.x+list.w-16 then
        if row==0 and list.top>0 then return "up"..list.top,list,-1 end
        if row==list.most-1 and list.top+list.most<#list.rows then return "down"..list.top,list,1 end
      end
      return list.top+row+1,list
    end
    return nil,list
  end

  local function plazaTap(panel,x,y)
    local button,list,step=plazaButton(panel,x,y)
    if not button then return end
    if step then
      list.top=list.top+step
      list.at=step<0 and list.top+1 or list.top+list.most
      return
    end
    panel:pointer(x,y)
  end

  -- GTS and Wi-Fi Club share the same lower-screen prompts. The club
  -- refreshes its visitor list while a finger can still be on a name.
  local function linkButton(panel,x,y)
    local q,m,page=panel.question,panel.menu,panel.scene
    if panel.detail then return nil,panel.detail end
    if q then
      local box=panel.answers
      if x>=box[1] and x<box[2] and y>=box[3] and y<box[4] then
        return 2*y<box[3]+box[4] and "yes" or "no",q
      end
      return nil,q
    end
    if m then
      if x>=152 and y>=m.top and y<m.top+16*#m then return math.floor((y-m.top)/16)+1,m end
      return nil,m
    end
    if page and page.lower and page.lower==panel.menuPage then
      if x>=24 and x<=231 and y>=40 and y<=151 and y%40<=31 then
        return math.floor(y/40),page
      end
    elseif page and page.lower and page.lower==panel.roomPage then
      local slot=math.floor((page.at-1)/8)*8+(x>=128 and 4 or 0)+math.floor(y/48)+1
      return slot,page.rows[slot]
    end
    return nil,panel.words or page
  end

  -- Party, Storage, GTS and Frontier all embed Game4 Summary. It acts
  -- immediately on a press, including the second slot of a move exchange.
  local function nativeSummary(g,menu)
    if type(menu)~="table" then return end
    local child
    if menu==g.menu then
      local panel=fieldPanel(menu)
      child=panel.summary or type(panel.party)=="table" and panel.party.summary
    elseif menu==g.pc then
      child=menu.detail or menu.details
        or menu.state=="child" and type(menu.child)=="table" and menu.child.summary
    end
    if type(child)=="table" and child.records and getmetatable(child)
        and getmetatable(child)==optional("src.core.game4.Summary") then return child end
  end

  -- Summary uses inclusive rectangles in 256 x 192 screen coordinates.
  local function summaryButton(view,x,y)
    local mode=view.info or view.listing or "tabs"
    local key=table.concat({view.slot,view.page,mode,view.move,view.swap or 0,view.row},":")
    local function hit(id) return key..":"..id,view end
    if view.lit or view.pressed or mode=="moving" then return "busy",view end
    if view.page==1 then
      if x>=8 and x<=127 and y>=8 and y<=135 then
        local row=math.floor((y-8)/32)
        if y<=39+row*32 then return hit(row+1) end
      end
      if view.info then
        if x>=8 and x<=87 and y>=136 and y<=151 then return hit("swap") end
        if x>=190 and x<=249 and y>=165 and y<=188 then return hit("cancel") end
        return hit("outside")
      end
    elseif view.page==2 then
      if x>=16 and x<=112 and y>=8 and y<=119 and (y-8)%40<=31 then
        return hit(math.floor((y-8)/40)*3+math.min(2,math.floor((x-16)/32))+1)
      end
      if view.listing then
        if x>=116 and x<=139 then
          if y>=12 and y<=51 then return hit("up") end
          if y>=76 and y<=115 then return hit("down") end
        end
        if x>=208 and y>=176 then return hit("close") end
        return hit("outside")
      end
    end
    if y>=165 and y<=191 then
      if x>=2 and x<=45 then return hit("stats") end
      if x>=48 and x<=96 then return hit("moves") end
      if x>=99 and x<=140 then return hit("ribbons") end
      if x>=189 and x<=250 then return hit("back") end
    elseif view.boxed then
      if x>=192 and x<=239 then
        if y>=40 and y<=63 then return hit("previous") end
        if y>=104 and y<=127 then return hit("next") end
      end
    else
      local col=x>=165 and x<=203 and 1 or x>=205 and x<=243 and 2
      if col then
        local offset=y-(col==1 and 38 or 46)
        if offset>=0 and offset<=92 and offset%32<=28 then
          return hit("party"..(math.floor(offset/32)*2+col))
        end
      end
    end
    return hit("outside")
  end

  -- Treat forwards touches to ForgetMove. The new move becomes the
  -- confirmation button after a slot is chosen, opposite Cancel.
  local function forgetButton(cover,x,y)
    if x>=8 and x<128 then
      if y>=8 and y<136 then return math.floor((y-8)/32)+1,cover end
      if y>=152 and y<184 then return cover.confirm and "confirm"..cover.slot or "new",cover end
    elseif x>=190 and x<250 and y>=165 and y<189 then return "cancel",cover end
    return nil,cover
  end

  local function relearnerButton(panel,x,y)
    if panel.child then return forgetButton(panel.child,x,y) end
    if panel.no~=nil then
      if x>=208 and y>=80 and y<144 then return y<112 and "yes" or "no",panel.text end
      return nil,panel.text
    end
    if panel.text then return "text",panel.text end
    if x<128 and y>=32 and y<160 then
      local row=math.floor(y/32)
      return row,panel.list[panel.scroll+row]
    end
    if y>=168 and x<80 then return x<40 and "down" or "up",panel.scroll end
    if y>=166 then
      if x>=192 then return "return",panel end
      if x>=120 and x<184 and panel.active then return "teach",panel:move() end
    end
  end

  -- Screen:ask creates a fresh prompt for each question. Saving may
  -- replace the first question with Overwrite at exactly the same position.
  local function questionButton(task,x,y)
    local prompt=task.prompt
    if prompt and prompt.x and prompt.y and x>=prompt.x and x<prompt.x+48
        and y>=prompt.y and y<prompt.y+64 then
      return y<prompt.y+32 and "yes" or "no",prompt
    end
    return nil,prompt or task.message or task
  end

  local function fieldMenuButton(g,menu,x,y)
    if menu.saving then return questionButton(menu.saving,x,y) end
    -- Match FieldMenu:pointer, including the narrower Exit icon in
    -- Safari and the Bug-Catching Contest. Confirm follows the cursor.
    for slot,icon in pairs(menu.icons) do
      local narrow=slot==8 and menu.contest
      local left=narrow and (menu.contest.x or 200) or slot<=4 and 16 or 96
      local top=narrow and (menu.contest.y or 30) or 22+(slot-1)%4*40
      if x>=left and x<left+(narrow and 42 or 60) and y>=top and y<top+40 then
        return slot,icon
      end
    end
    if y<16 and x<164 then return "close",menu end
    if x>=168 and y>=144 then return "confirm",menu.icons[menu.cursor] end
    if x>=184 and y>=86 and y<134 then return "shoes",g.player.run end
    local reg=optional("src.core.game4.field.Registered")
    local slot=reg and reg.hit and reg.hit(g.player,x,y)
    if slot then return "registered"..slot,reg.list(g.player)[slot] end
    return nil,menu
  end

  -- Storage uses different action rows for Deposit, Withdraw, Move and
  -- Items. Read Game4's live grid without moving its cursor. Occupied
  -- slots are already handled by storageDrag before release-based taps.
  local function storageButton(pc,x,y)
    if pc.detail and getmetatable(pc.detail) and getmetatable(pc.detail)==optional("src.core.game4.Bag") then
      return bagButton(pc.detail,x,y,true)
    end
    if pc.detail then return nil,pc.detail end
    if pc.prompt then
      if x>=200 and x<248 and y>=96 and y<160 then
        return y<128 and "yes" or "no",pc.prompt
      end
      return nil,pc.prompt
    end
    local places,store=pc.places,pc.store
    local layout=places and places.layouts and places.layouts[pc.layout]
    local flow=layout and optional("src.core.game4.Flow")
    if not store or not flow or not flow.hit then return end
    local at=flow.hit(layout.boxes,x,y)
    if pc:shown("summary") and flow.hit(places.shortcut,x,y) then at="summary" end
    local record=pc.selected and store:at(pc.selected)
    local key=table.concat({pc.layout,store.active,store.trayBox or -1,
      pc.selected or -1,pc:menuOpen() and 1 or 0,pc.carry or "-",at or "-",
      -- Pad input can change what Confirm applies without changing the grid.
      pc.paper or -1,pc.marking and pc.marking.value or -1},":")
    return key,record or layout
  end

  -- Native panels act on mousepressed, which Gear sends on release.
  -- Keep the original button and its subject through the entire gesture.
  local function frontierAnswer(ask,x,y)
    if x>=200 and x<248 and y>=80 and y<144 then
      return y<112 and "yes" or "no",ask
    end
    return nil,ask
  end

  -- The Hall offsets its answer buttons eight pixels to the left.
  -- Both middle cells of the last row open the same team summary.
  local function hallBoardButton(panel,x,y)
    if panel.prompt then return frontierAnswer(panel.prompt,x+8,y) end
    if not panel.ready then return nil,panel end
    x,y=x-1,y-3
    if x<0 or y<0 or x>=256 or y>=180 then return nil,panel end
    local cell=math.floor(x/64)+4*math.floor(y/36)
    if cell==17 or cell==18 then return "summary",panel end
    return cell..":"..tostring(panel.ranks[cell])..":"..tostring(panel.met),panel
  end

  -- The Factory replaces labels when the selected ball or action changes.
  -- On the receiving screen the wide menu covers narrower Back/Exit buttons.
  local function rentalButton(panel,x,y)
    if panel.ask then return frontierAnswer(panel.ask,x,y) end
    local subject=panel.labels
    for i,place in ipairs(panel.grid) do
      local a=place.area
      local covered=panel.kind=="take" and panel.menu and (i==5 or i==6)
      if not covered and y>=a[1] and y<=a[2] and x>=a[3] and x<=a[4] then
        return i,subject
      end
    end
    return nil,subject
  end

  -- Both Battle Castle panels use CastleScreen. The room stays open
  -- across purchases, so compare the actual offer and row on release.
  local function castleButton(panel,x,y)
    local ask,list,shop=panel.ask,panel.list,panel.shop
    if ask then
      if x<=247 and y<=143 then return frontierAnswer(ask,x,y) end
      return nil,ask
    elseif list then
      local dy=y-8*list.y-8
      local row=math.floor(dy/24)+1
      if x>=144 and x<=247 and dy%24<=15 and row>=1 and row<=#list.items then
        return row,list
      end
      return nil,list
    elseif shop and not shop.chosen then
      local button
      if y>=32 and y<152 then button=math.floor((y-32)/40)*2+(x>=128 and 1 or 0)
      elseif y>=160 then
        if x>=200 then button="return"
        elseif x<40 then button="back"
        elseif x<80 then button="next" end
      end
      return button and (shop.page..":"..button),shop
    elseif panel.prompt then
      for i=0,2 do
        if x>=32+64*i and x<=95+64*i and y>=32 and y<=79 then return i,panel end
      end
      if x>=200 and x<=247 and y>=152 and y<=175 then return "exit",panel end
      return nil,panel
    end
    return nil,panel.message
  end

  -- Recorder rows move during transitions. Both deletion questions reuse
  -- the same hit boxes, so a held Yes must also match the original notice.
  local function recorderButton(app,x,y)
    local sub=app.sub
    if app.lower==sub and sub.panel==84 and sub.shown then
      local answer
      if y>=40 and y<=72 then
        if x>=32 and x<=120 then answer="yes"
        elseif x>=144 and x<=232 then answer="no" end
      end
      return answer,app.main.notice
    end
    if app.lower==sub and sub.panel==6 and sub.shown and app.subject then
      local button
      if x>=64 and x<=200 and y>=16 and y<=48 then button="profile"
      elseif x>=88 and x<=168 and y>=64 and y<=112 then button="play"
      elseif y>=152 and y<=184 then
        if app.subject.online then
          if x>=128 and x<=224 then button="save"
          elseif x>=32 and x<128 then button="exit" end
        elseif x>=80 and x<=176 then button="exit" end
      end
      return button,app.subject
    end
    if app.lower==app.main and app.choices then
      for _,row in ipairs(app.choices) do
        local left=math.floor(row.x)
        if x>=left and x<=left+160 and y>=row.y-16 and y<=row.y+16 then
          return row,app.choices
        end
      end
      return nil,app.choices
    end
    return nil,app.lower
  end

  local function nativeButton(self,menu,x,y)
    local g=self.game
    if not menu or not x or not y then return end
    x,y=x*256/240,(y-18)*192/180
    local b=g.battle
    if not b then
      if menu==g.prompt or menu==g.list then return fieldChoice(g,menu,x,y) end
      local bag=nestedBag(g,menu)
      if bag then return bagButton(bag,x,y,g.dualScreen or splitMenu(self)) end
      local summary=nativeSummary(g,menu)
      if summary then return summaryButton(summary,x,y) end
      local task=treatment(g,menu)
      if task then
        if task.cover then return forgetButton(task.cover,x,y) end
        return questionButton(task,x,y)
      end
      if menu==g.pc then
        if menu.engines and getmetatable(menu)
            and getmetatable(menu)==optional("src.core.game4.recorder.App") then
          return recorderButton(menu,x,y)
        end
        local choice=roomChoice(menu)
        if choice then return roomButton(choice,x,y) end
        local panel=menu.state=="child" and menu.child
        if panel and panel.kinds and panel.ranks and getmetatable(panel)
            and getmetatable(panel)==optional("src.core.game4.frontier.HallBoard") then
          return hallBoardButton(panel,x,y)
        end
        if panel and panel.grid and panel.labels and getmetatable(panel)
            and getmetatable(panel)==optional("src.core.game4.frontier.FactoryRental") then
          return rentalButton(panel,x,y)
        end
        if panel and panel.challenge and getmetatable(panel)
            and (getmetatable(panel)==optional("src.core.game4.frontier.CastleParty")
              or getmetatable(panel)==optional("src.core.game4.frontier.CastleFoes")) then
          return castleButton(panel,x,y)
        end
        local party=childParty(g,menu)
        if party then return partyButton(party,x,y) end
        -- The Aprijuice screen lets the D-pad change the recipient
        -- while Drink and Back remain at the same coordinates.
        if menu.juice and menu.slots and getmetatable(menu)
            and getmetatable(menu)==optional("src.core.game4.aprijuice.Drink") then
          if x>=192 and x<256 and y>=144 and y<192 then
            return y<168 and "drink" or "back",menu.mon
          end
          return nil,menu.mon
        end
      end
      if menu==g.menu and type(menu)=="table" and menu.icons and not menu.panel and not menu.recomp
          and getmetatable(menu) and getmetatable(menu)==optional("src.core.game4.FieldMenu") then
        return fieldMenuButton(g,menu,x,y)
      end
      if menu==g.menu and type(menu)=="table" and menu.mon and getmetatable(menu) then
        if menu.slot and getmetatable(menu)==optional("src.core.game4.ForgetMove") then
          return forgetButton(menu,x,y)
        elseif menu.list and getmetatable(menu)==optional("src.core.game4.MoveRelearner") then
          return relearnerButton(menu,x,y)
        end
      end
      if menu==g.menu and menu.menu and getmetatable(menu)
          and getmetatable(menu)==optional("src.core.game4.FlyMap") then
        local q=menu.menu
        local w=math.max(menu.bold:width(menu.text:message(273,7)),menu.bold:width(menu.text:message(273,8)))
        if x>=q.x+8 and x<q.x+8+math.ceil(w/8)*8 then
          if y>=q.y+8 and y<q.y+24 then return "yes",q end
          if y>=q.y+32 and y<q.y+48 then return "no",q end
        end
        return nil,q
      end
      -- Photo Album, Mailbox and Berry Pots share Screen's native prompts
      -- and action lists. A new question can reuse the same touch rectangle.
      if menu==g.pc and (menu.prompt or menu.list) then
        local screen=optional("src.core.game4.mail.Screen")
        if screen and screen.ask and menu.ask==screen.ask and type(menu.prompt)=="table" then
          return questionButton(menu,x,y)
        end
        local list=menu.list
        if screen and screen.menu and menu.menu==screen.menu and type(list)=="table"
            and type(list.items)=="table" and list.width and list.x and list.y then
          local offset=y-list.y-8
          local row=math.floor(offset/24)+1
          if x>=list.x+8 and x<list.x+8+list.width and offset%24<16
              and row>=1 and row<=#list.items then return row,list end
          return nil,list
        end
      end
      if menu==g.pc and menu.gearPlaza then return plazaButton(menu,x,y) end
      if menu==g.pc and menu.gearLink then return linkButton(menu,x,y) end
      if menu==g.pc and menu.asking and getmetatable(menu)
          and getmetatable(menu)==optional("src.core.game4.frontier.ScratchCard") then
        if x>=192 and x<=239 and y>=64 and y<=127 then
          return y<=95 and "yes" or "no",menu.asking
        end
        return nil,menu.asking
      end
      if menu==g.pc and menu.board and getmetatable(menu)
          and getmetatable(menu)==optional("src.core.game4.hall.Rankings") then
        return recordButton(menu,x,y)
      end
      if menu==g.pc and menu.teams and getmetatable(menu)
          and getmetatable(menu)==optional("src.core.game4.hall.Showcase") then
        return hallButton(menu,x,y)
      end
      if menu==g.pc and menu.order and menu.mons and getmetatable(menu)
          and getmetatable(menu)==optional("src.core.game4.frontier.Select") then
        return frontierButton(menu,x,y)
      end
      if menu==g.pc and menu.slots and getmetatable(menu)
          and getmetatable(menu)==optional("src.core.game4.BallCapsuleEditor") then
        return capsuleButton(menu,x,y)
      end
      if menu==g.pc and getmetatable(menu) and getmetatable(menu)==optional("src.core.game4.field.PC") then
        return storageButton(menu,x,y)
      end
      if menu==g.menu and type(menu)=="table" then
        local panel=fieldPanel(menu)
        if panel.board and panel.doing and getmetatable(panel)
            and getmetatable(panel)==optional("src.core.game4.VoltorbFlip") then
          return flipButton(panel,x,y)
        end
        if panel.bars and getmetatable(panel) and getmetatable(panel)==optional("src.core.game4.Dex") then
          return dexButton(panel,x,y)
        end
        -- A field Bag delegates touch to its own team picker.
        if type(panel.party)=="table" then panel=panel.party
        elseif panel.goods and panel.items and getmetatable(panel)
            and getmetatable(panel)==optional("src.core.game4.Counter") then
          return counterButton(panel,x,y)
        elseif (panel.toss or panel.items or panel.question or panel.notice or panel.actions)
            and getmetatable(panel) and getmetatable(panel)==optional("src.core.game4.Bag") then
          return bagButton(panel,x,y,g.dualScreen or splitMenu(self))
        end
        if type(panel)=="table" and panel.mons and panel.details
            and getmetatable(panel)==optional("src.core.game4.Party") then
          return partyButton(panel,x,y)
        end
      end
      return
    end
    local playback=type(g.pc)=="table" and g.pc.child
    if type(playback)=="table" and playback.battle==b and getmetatable(g.pc)
        and getmetatable(g.pc)==optional("src.core.game4.recorder.App") then
      return y>=152 and playback.ready or nil,playback
    end
    if menu==b then
      if b.evolution and b.menu then
        if x>=3 and x<=251 then
          if y>=50 and y<=92 then return 1,b.menu end
          if y>=99 and y<=140 then return 2,b.menu end
        end
      elseif b.menu=="options" then
        local view=optional("src.core.game4.battle.View")
        if view and view.hit then return view.hit("options",x,y),b.options end
      end
    elseif menu==b.panel then
      if menu.notice or menu.rise then return "notice",menu.notice or menu.rise end
      local regions=menu.buttons and menu.buttons[menu.page]
      local widgets=regions and optional("src.core.game4.battle.Widgets")
      if widgets and widgets.hit then
        local button=widgets.hit(regions,x,y)
        local subject=menu.mon
        if menu.page=="forget" then subject=menu.forget
        elseif menu.page=="pocket" then subject=menu.sheet
        elseif menu.page=="item" then subject=menu.item end
        return button,subject
      end
    end
  end

  -- Game4 centers an eight-row script window around cursor slot four.
  -- Move that window by the finger displacement, even on a quick release.
  -- Never send the end of a scroll to pointer(), which confirms immediately.
  local function scrollScript(self,menu,action,x,y)
    local drag=self.scriptDrag
    if action=="down" or action=="tap" then
      self.scriptDrag=nil
      if action=="down" and menu and menu==self.game.list and not self.game.battle
          and menu.items and #menu.items>8 and menu.cursor and x and y
          and not self.game.pressing and fieldChoice(self.game,menu,x*256/240,(y-18)*192/180) then
        self.scriptDrag={menu=menu,items=menu.items,count=#menu.items,done=menu.done,
          cursor=menu.cursor,start=menu.cursor,x=x,y=y}
      end
      return
    end
    if not drag then return end
    if action~="move" then self.scriptDrag=nil end
    if action=="cancel" or drag.invalid or not x or not y or menu~=drag.menu
        or menu~=self.game.list or menu.items~=drag.items or #menu.items~=drag.count
        or menu.done~=drag.done or menu.cursor~=drag.cursor or self.game.pressing then
      drag.invalid=true
      return true
    end
    local dy=drag.y-y
    if not drag.moved and math.abs(x-drag.x)>math.max(9,math.abs(dy)) then
      drag.invalid=true
      return true
    end
    -- Sixteen native pixels are fifteen pixels on the companion.
    if not drag.moved and math.abs(dy)<10 then return end
    drag.moved=true
    local first=math.max(0,math.min(drag.start-4,drag.count-8))
    local offset=math.max(0,math.min(first+math.floor(dy/15+0.5),drag.count-8))
    drag.cursor=offset==first and drag.start or offset+4
    menu.cursor=drag.cursor
    return true
  end

  -- Game5 dual-screen answers occupy native rows 32..79 and 80..127.
  -- Both ends of a gesture must stay on the same answer.
  local function answerAt(x,y,model)
    if model then return choiceHit(model,x,y) end
    if x>=7.5 and x<232.5 and y>=48 and y<138 then return y<93 and 1 or 2 end
  end

  -- The mailbox types 30 glyphs per second. A press on unfinished
  -- text may finish printing, but must never choose a new answer.
  local function mailPrinting(g,s)
    if not (s and s.screen and s.screen.gearMailbox and s.text) then return false end
    local _,length=s.text:gsub("[^\128-\191]","")
    return math.floor((g.time-s.since)*30+1e-6)<length
  end

  local function helpScroll(ds,menu,action,x,y)
    local g,held=ds.game,ds.menuDown
    local s=g.service
    if held and held.helpScroll then
      local active=g.mode=="services" and s==held.owner and g.script==held.script
      if active and menu==s and s.rows==held.rows and y and (action=="move" or action=="up") then
        s.screen.drag(g,244,(y-18)*192/180)
        if action=="move" then return true end
      end
      if active then s.screen.lift(g) end
      ds.menuDown=nil
      return true
    end
    if action~="down" or not menu or menu~=s or not s.screen or not s.screen.gearHelp
        or s.kind=="front" or s.kind=="topic" or s.flash or #s.rows<=6 or not x or not y then return end
    local px,py=x*256/240,(y-18)*192/180
    if px<240 or px>=248 or py<17 or py>150 then return end
    ds.menuDown={helpScroll=true,owner=s,script=g.script,rows=s.rows}
    s.screen.tap(g,px,py)
    return true
  end

  -- Quick Move starts a native drag on press. The game commits the
  -- transfer on lift, or puts the Pokémon back for an off-grid lift.
  local function boxDrag(ds,menu,action,x,y)
    local g,held=ds.game,ds.menuDown
    local s=g.service
    local valid=x and y and x>=0 and x<240 and y>=18 and y<198
    local px,py=valid and x*256/240 or -1,valid and (y-18)*192/180 or -1
    if held and held.boxDrag then
      local active=g.mode=="services" and s==held.owner and g.script==held.script
      if action=="move" and active and menu==s then
        s.screen.drag(g,px,py)
      else
        ds.menuDown=nil
        if active and s.dragging then
          local drop=action=="up" and menu==s and s.current==held.box
          s.screen.drag(g,drop and px or -1,drop and py or -1)
          s.screen.lift(g)
        end
      end
      return true
    end
    if not valid or (action~="down" and action~="tap") or not menu or menu~=s or not s.screen or not s.screen.gearBoxes
        or not s.quick or s.held or s.busy or s.places_ or s.reading then return end
    local cursor=optional("src.core.game5.menu.BoxCursor")
    local slot=cursor and cursor.at(s.places(),px,py)
    if not slot or not s.where(slot) or not s.at(slot) then return end
    ds.menuDown={boxDrag=true,owner=s,box=s.current,script=g.script}
    s.screen.tap(g,px,py)
    if action=="tap" then
      ds.menuDown=nil
      if g.service==s and s.dragging then s.screen.lift(g) end
    end
    return true
  end

  -- Read the actual key rectangles so alternate layouts and character
  -- pages use the same targets as the host. The monitor restores the base.
  local function nameKey(n,x,y)
    if not x or not y or n.change then return end
    x,y=x*256/240,(y-18)*192/180
    if x>=0 and x<56 and y>=4 and y<36 then return n end
    for _,row in ipairs(n.rows) do
      for _,k in ipairs(row) do
        if x>=k.x and x<k.x+k.w and y>=k.y and y<k.y+24 then return k end
      end
    end
  end

  local function nameTouch(ds,menu,action,x,y)
    local g,held=ds.game,ds.menuDown
    local n=g.mode=="name" and menu and menu==g.naming and menu
    if n and (action=="down" or action=="tap") then
      held={naming=n,script=g.script,key=nameKey(n,x,y),rows=n.rows,text=table.concat(n.chars)}
      ds.menuDown=held
    elseif not held or not held.naming then return end
    if n~=held.naming or g.script~=held.script or not held.key or n.rows~=held.rows
        or nameKey(n,x,y)~=held.key or table.concat(n.chars)~=held.text then
      held.cancelled=true
    end
    if action~="down" and action~="move" then
      ds.menuDown=nil
      if not held.cancelled and (action=="up" or action=="tap") then
        g:acceptName(n:tap(x*256/240,(y-18)*192/180))
      end
    end
    return true
  end

  -- Tapping the current destination can confirm Fly. Wait for release
  -- before dispatching a tap, so a pan never chooses a destination.
  local function regionTouch(ds,menu,action,x,y)
    local g,held=ds.game,ds.menuDown
    local s=g.service
    local screen=s and s.screen
    local px,py=x and x*256/240,y and (y-18)*192/180
    if action=="down" or action=="tap" then
      if not screen or not screen.gearRegion or menu~=s then return end
      held={region=screen,owner=s,script=g.script,zoom=s.zoom,mode=s.mode,
        place=s.place,reading=s.reading,x=px,y=py,cancelled=s.change}
      ds.menuDown=held
    end
    if not held or not held.region then return end
    if action~="down" and action~="move" then ds.menuDown=nil end
    if held.cancelled or not px or not py or px<0 or px>=256 or py<0 or py>=192
        or menu~=s or s~=held.owner or screen~=held.region or g.script~=held.script
        or s.zoom~=held.zoom or s.mode~=held.mode or s.change or s.reading~=held.reading
        or not held.drag and s.place~=held.place then
      held.cancelled=true
    elseif action=="move" or action=="up" or action=="tap" then
      if held.drag or math.abs(px-held.x)>5 or math.abs(py-held.y)>5 then
        if s.zoom~=2 or held.y>=168 or py>=168 or s.reading or not screen.drag then
          held.cancelled=true
        else
          if not held.drag then s.touch,s.dragX,s.dragY=true,held.x,held.y end
          held.drag=true
          screen.drag(g,px,py)
        end
      elseif action~="move" then
        screen.tap(g,held.x,held.y)
        if g.service==s and screen.gearUpper then s.reading=nil end
      end
    end
    return true
  end

  -- Forward only gestures with a native drag target on press. Buttons
  -- remain release-driven, including the controls below the signature.
  local function serviceStroke(ds,menu,action,x,y)
    local g,held=ds.game,ds.menuDown
    local s=g.service
    local screen=s and s.screen
    local px,py=x and x*256/240,y and (y-18)*192/180
    -- Dress Up uses the entire touchscreen, including OK at the bottom.
    local dressing=screen and screen.gearDressing
    local inside=px and py and px>=0 and px<256 and py>=0 and py<(dressing and 192 or 168)
    if dressing and menu==s and action=="tap" then
      if inside then screen.tap(g,px,py);screen.lift(g) end
      return true
    end
    if held and held.sling then
      ds.menuDown=nil
      if held.owner~=s or held.sling~=s.play then return true end
      if menu~=s or held.script~=g.script or not px or not py or px<0 or px>=256 or py<0 or py>=192
          or action~="move" and action~="up" then
        s.play.grip,s.pointer=nil,nil
      else
        screen.drag(g,px,py)
        if action=="move" then ds.menuDown=held else screen.lift(g) end
      end
      return true
    end
    if held and held.stroke then
      ds.menuDown=nil
      if s==held.owner and g.mode=="services" and screen==held.stroke and g.script==held.script then
        local valid=menu==s and inside and s.page==held.page and (g.dex and g.dex.page)==held.search
        if valid and (action=="move" or action=="up") then
          screen.drag(g,px,py)
          if action=="move" then ds.menuDown=held return true end
        end
        screen.lift(g)
      end
      return true
    end
    if action~="down" or not inside or not screen or menu~=s or not screen.drag or not screen.lift then return end
    if screen.gearTransfer and not s.pointer and s.play:pull(px,py,false) then
      s.pointer=true
      ds.menuDown={sling=s.play,owner=s,script=g.script}
      return true
    end
    if dressing or screen.gearBadges or screen.gearCard and s.page=="back" or screen.gearDetail and s.page==4
          and s.comparing and px>=144 and px<232 and py>=40 and py<64
        or screen.gearDex and px>=248 and (not g.dex or not g.dex.page or g.dex.page=="list") then
      ds.menuDown={stroke=screen,owner=s,script=g.script,page=s.page,search=g.dex and g.dex.page}
      screen.tap(g,px,py)
      return true
    end
  end

  local function pauseTouch(ds,menu,action,x,y)
    local g,held=ds.game,ds.menuDown
    local current=menu and g.mode=="menu" and menu==g.menu and menu
    if current and (action=="down" or action=="tap") then
      held={pause=current,layout=current.layout,opened=current.openAt,choice=current.choice,
        player=g.player,ready=g.player.ready,x=x,y=y}
      ds.menuDown=held
    elseif not held or not held.pause then return end
    if current~=held.pause or held.layout~=current.layout or held.opened~=current.openAt
        or held.choice~=current.choice or held.player~=g.player or held.ready~=g.player.ready
        or current:scroll(g.time)~=0 or not x or not y or x<0 or x>=240 or y<18 or y>=198
        or math.abs(x-held.x)>8 or math.abs(y-held.y)>8 then held.cancelled=true end
    if action~="down" and action~="move" then
      ds.menuDown=nil
      if not held.cancelled and (action=="up" or action=="tap") then
        g:menuAction(current:tap(held.x*256/240,(held.y-18)*192/180))
      end
    end
    return true
  end

  -- The Pal Pad and terminal use their own pointer instead of View.tap.
  -- A held finger must not confirm a new page or a newly opened question.
  local function globalTouch(ds,menu,action,x,y)
    local app=menu and menu==ds.game.global and menu
    local held=ds.menuDown
    if action=="down" or action=="tap" then
      if not app then return end
      held={app=app,scene=app.scene,words=app.words,question=app.question,choice=app.menu,
        selector=app.selector,waiting=app.words and app.words.waits,x=x,y=y}
      ds.menuDown=held
    end
    if not held or not held.app then return not not app end
    if held.cancelled or app~=held.app or not x or not y or x<0 or x>=240 or y<18 or y>=198
        or app.dark~=0 or app.scene~=held.scene or app.words~=held.words or app.question~=held.question
        or app.menu~=held.choice or app.selector~=held.selector or (app.words and app.words.waits)~=held.waiting
        or math.abs(x-held.x)>8 or math.abs(y-held.y)>8 then held.cancelled=true end
    if action~="down" and action~="move" then
      ds.menuDown=nil
      if not held.cancelled and (action=="tap" or action=="up") then
        -- A single-screen tap on view 1 would only switch LCDs.
        if not ds.game.dualScreen then app.view=2 end
        app:pointer(held.x*256/240,(held.y-18)*192/180,false)
      end
    end
    return true
  end

  function DS:menuTouch(action,x,y)
    local g,menu=self.game,self:fieldMenu()
    if not self.four then
      if menu and menu==self.cgearPanel or self.menuDown and self.menuDown.cgear then
        local held=self.menuDown
        local px,py=x and x*256/240,y and (y-18)*192/180
        local target
        if menu and menu==self.cgearPanel and px and py and px>=0 and px<256 then
          if py>=192 and py<212 then target="back"
          elseif px>=96 and px<160 and py>=14 and py<30 then target="logo"
          elseif px>=214 and px<230 and py>=162 and py<178 then target="power" end
        end
        if action=="down" or action=="tap" then held={cgear=menu,target=target} end
        self.menuDown=nil
        if held and held.cgear then
          if held.cgear~=menu or target~=held.target then held.target=nil end
          if action=="down" or action=="move" then self.menuDown=held
          elseif held.target and (action=="up" or action=="tap") then
            if target~="logo" then self.cgearPanel=nil end
            if target~="back" then optional("src.core.game5.menu.Gear").tap(g,px,py) end
          end
        end
        return true
      end
      -- A timed appeal starts on contact. Back waits for a release on
      -- the same stage, so a drag from a hand can never end the show.
      local stage=menu and menu==g.musical and g.mode=="musical" and menu
      if stage or self.menuDown and self.menuDown.show then
        local held=self.menuDown
        local px,py=x and x*256/240,y and (y-18)*192/180
        local back=stage and px and py and px>=88 and px<168 and py>=168 and py<192
          and optional("src.core.game5.activities.MusicalView").shade(stage)==0
        if action=="down" or action=="tap" then
          held={show=stage,back=back,x=x,y=y}
          if stage and px and py and not back then
            local view=optional("src.core.game5.activities.MusicalView")
            if view.hit(px,py) then g.musicalTap={x=px,y=py} end
          end
        end
        self.menuDown=nil
        if held and held.show then
          if not back or stage~=held.show or not held.back or math.abs(x-held.x)>8 or math.abs(y-held.y)>8 then
            held.back=false
          end
          if action=="down" or action=="move" then self.menuDown=held
          elseif held.back and (action=="up" or action=="tap") then self.mod.input:tap(g,"b") end
        end
        return true
      end
      if globalTouch(self,menu,action,x,y) then return true end
      if pauseTouch(self,menu,action,x,y) then return true end
      if nameTouch(self,menu,action,x,y) then return true end
      if regionTouch(self,menu,action,x,y) then return true end
      if serviceStroke(self,menu,action,x,y) then return true end
      if helpScroll(self,menu,action,x,y) or boxDrag(self,menu,action,x,y) then return true end
      -- The native bite lasts only 31 ticks. Forward the press immediately,
      -- then swallow the release even if the script already changed modes.
      if self.rodDown and action~="down" and action~="tap" then
        if action~="move" then self.rodDown=nil end
        return true
      end
      self.rodDown=nil
      if menu and menu==g.fishing then
        if action=="down" or action=="tap" then
          self.rodDown=action=="down" or nil
          if x and y and x>=0 and x<240 and y>=0 and y<216 then g:press("a") end
        end
        return true
      end
      -- A press that started on text must never select a newly visible
      -- Yes button, even if the last character appeared while held.
      local ready=readyList(g,menu)
      local shop=shopMenu(g,menu)
      local list=shop or scriptList(g,menu)
      local rows=list and (menu.rows or menu.buttons)
      local evolving=menu and menu==g.evolution
      local result=menu and g.mode=="battle" and g.battle and menu==g.battle.effect
      local intro=menu and (menu==introChoice(g) or menu==self.unovaTitleMenu)
      if (self.menuDown and self.menuDown.answer) or ready or intro or evolving or result or list or (menu and menu==g.page) then
        local model=self.promptModel
        local held=self.menuDown
        local row=model and menu and (ready or intro or evolving or result or menu==g.page or list and model.rows==rows and model.index==menu.index)
          and model.page==menu and model.script==g.script
          and model.mode==g.mode and choiceHit(model,x,y)
        if ready and (not model or model.ready~=readyState(menu,ready)) then row=nil end
        if shop and not sameShop(model,menu) then row=nil end
        if action=="down" or action=="tap" then
          held={ready=ready and model and model.ready,shop=shop and model,saveWindow=g.saveWindow,answer=true,page=menu,script=g.script,mode=g.mode,row=row,x=x,y=y,
            index=list and menu.index,rows=rows,label=rows and rows[row]}
          self.menuDown=held
        end
        if not held or not row or row~=held.row or held.page~=menu or held.script~=g.script
            or ready and held.ready~=model.ready
            or held.saveWindow~=g.saveWindow or shop and not sameShop(held.shop,menu)
            or list and (held.rows~=rows or held.index~=menu.index or held.label~=(rows and rows[row]))
            or held.mode~=g.mode or math.abs(x-held.x)>8 or math.abs(y-held.y)>8 then
          if held then held.cancelled=true end
        end
        if action~="down" and action~="move" then self.menuDown=nil end
        if held and not held.cancelled and (action=="up" or action=="tap") then
          if ready then readyAnswer(g,menu,row,model)
          elseif intro then
            -- Let the native controls update gender, choice and animation
            -- timing. The game still asks for confirmation after selection.
            if menu==self.unovaTitleMenu then
              if g.mode=="titlesave" then g.cursor=row end
              g:press("a")
            elseif picture(g) then g:press("a")
            elseif g.mode=="gender" then
              if g.cursor~=row then g:press("right") end
              if g.mode=="gender" and g.cursor==row then g:press("a") end
            else
              if not g.choice then g:press("a") end
              if g.mode=="starter" and g.choice and g.choice~=row then
                g:press((row-g.choice)%3==1 and "right" or "left")
              end
              if g.mode=="starter" and g.choice==row then g:press("a") end
            end
          elseif evolving then g:press("b")
          elseif result then
            g.battle:press("a")
            g:checkBattle()
          elseif shop then shopAnswer(g,menu,row)
          elseif list then serviceAnswer(g,menu,row,model)
          elseif row==0 then
            if g.mode=="dialogue" or g:printing() then g:press("a") end
          elseif not g:printing() then
            g:press(row==1 and "up" or "down")
            if g.page==menu and g.mode=="confirm" and g.cursor==row then g:press("a") end
          end
        end
        return true
      end
      if g.mode~="battle" and (menu or self.menuDown and self.menuDown.field) then
        local held=self.menuDown
        local valid=menu and x and y and x>=0 and x<240 and y>=18 and y<198
        local s=g.service
        -- The word editor reuses the same object for the keyboard, categories and results.
        local words=g.mode=="words" and g.words or nil
        if action=="down" or action=="tap" then
          local options=optionsPage(g)
          held={field=true,owner=menu,wordStage=words and words.stage,wordTop=words and words.top,
            wordList=words and words.list,wordPrefix=words and words.prefix,wordId=words and words.id,
            wordKind=words and words.kind,optionIndex=options and options.index,capture=options and options.capture,
            digits=s and s.screen and s.screen.gearPad and s.digits,
            listAt=s and s.screen and (s.screen.gearReminder or s.screen.gearPad) and s.at,
            printing=mailPrinting(g,s),letter=s and s.letter,
            kind=s and s.kind,top=s and s.top,page=s and s.page,box=s and s.current,cursor=s and s.cursor,
            menu=s and s.menu,message=s and s.message,quick=s and s.quick,quantity=s and s.sell and s.n,
            asking=s and s.asking,picked=s and s.learn and s.select and s.select.picked,
            step=s and s.step,script=g.script,rows=s and s.rows,line=s and s.line,
            bagCursor=g.cursor,dual=g.dualScreen,pick=g.bagPick,
            detail=g.bagDetail,index=s and s.index or g.cursor,x=x,y=y,cancelled=not valid}
          self.menuDown=held
        end
        if action~="move" and action~="down" then self.menuDown=nil end
        if not held or not held.field or held.cancelled then return true end
        if (action=="move" or action=="up") and bagDrag(self,g,held,x,y) then return true end
        if held.scrolled or g.mode=="bag" and (held.pick~=g.bagPick or held.dual~=g.dualScreen
            or held.bagCursor~=g.cursor) then held.cancelled=true;return true end
        local options=optionsPage(g)
        if not valid or held.owner~=menu or held.script~=g.script or held.rows~=(s and s.rows)
            or held.wordStage~=(words and words.stage) or held.wordTop~=(words and words.top)
            or held.wordList~=(words and words.list) or held.wordPrefix~=(words and words.prefix)
            or held.wordId~=(words and words.id) or held.wordKind~=(words and words.kind)
            or held.optionIndex~=(options and options.index) or held.capture~=(options and options.capture)
            or held.digits~=(s and s.screen and s.screen.gearPad and s.digits)
            or held.listAt~=(s and s.screen and (s.screen.gearReminder or s.screen.gearPad) and s.at)
            or held.printing~=mailPrinting(g,s) or held.letter~=(s and s.letter)
            or held.kind~=(s and s.kind) or held.top~=(s and s.top) or held.page~=(s and s.page)
            or held.box~=(s and s.current) or held.cursor~=(s and s.cursor) or held.menu~=(s and s.menu)
            or held.message~=(s and s.message) or held.quick~=(s and s.quick)
            or held.quantity~=(s and s.sell and s.n)
            or held.asking~=(s and s.asking) or held.picked~=(s and s.learn and s.select and s.select.picked)
            or held.step~=(s and s.step) or held.line~=(s and s.line) or held.detail~=g.bagDetail or held.index~=(s and s.index or g.cursor)
            or math.abs(x-held.x)>8 or math.abs(y-held.y)>8 then held.cancelled=true end
        if not held.cancelled and (action=="up" or action=="tap") then
          require("src.core.game5.View").tap(g,held.x*256/240,(held.y-18)*192/180)
          if s and s==g.service and s.screen and (s.screen.gearSummary or s.screen.gearHelp) and s.screen.lift then
            s.screen.lift(g)
          end
        end
        return true
      end
      local held=self.menuDown
      if action=="down" or action=="tap" then
        self.menuDown=nil
        if not menu then return end
        local press=optional("src.core.game5.battle.Press")
        local prompt=menu.mode=="ask" and self.promptModel
        if menu.mode=="ask" and menu.question and not prompt then return true end
        if prompt and (prompt.page~=menu or prompt.answers~=menu.picks) then return true end
        if not x or not y or y<18 or y>=(prompt and 216 or 198) or press and press.busy(menu) then return true end
        local page=menu.mode=="bag" and menu.sack or menu.roster
        held={owner=menu,mode=menu.mode,tape=menu.tape,page=page,view=page and page.page,x=x,y=y,
          picks=menu.picks,candidate=menu.candidate,move=page and page.move,line=page and page.line}
        if menu.mode=="ask" then
          held.prompt=prompt
          held.choice=answerAt(x,y,prompt)
          held.cancelled=not held.choice
        end
        if action=="down" then self.menuDown=held;return true end
      end
      if not held then return menu~=nil end
      if action~="move" then self.menuDown=nil end
      if not x or not y or math.abs(x-held.x)>8 or math.abs(y-held.y)>8
          or held.choice and answerAt(x,y,held.prompt)~=held.choice then held.cancelled=true end
      if (action=="up" or action=="tap") and not held.cancelled and menu==held.owner and menu.tape==held.tape
          and menu.picks==held.picks and menu.candidate==held.candidate
          and menu.mode==held.mode and (menu.mode=="bag" and menu.sack or menu.roster)==held.page
          and (not held.page or held.page.page==held.view and held.page.move==held.move and held.page.line==held.line) then
        if held.prompt then
          -- Forward the chosen row to the host so its press animation,
          -- callbacks and subsequent learning screen remain in sync.
          menu:tap(128,held.choice==1 and 56 or 104,true)
        else
          menu:tap(held.x*256/240,(held.y-18)*192/180,true)
        end
        g:checkBattle()
      end
      return true
    end
    -- Arcade timing is measured at contact. Never turn a held press on
    -- the inactive knob into a stop, or forward its release to the next room.
    if action=="down" or action=="tap" then
      self.arcadePress=nil
      local board=menu and menu==g.pc and menu.state=="child" and menu.child
      if board and board.button and getmetatable(board)
          and getmetatable(board)==optional("src.core.game4.frontier.ArcadeBoard") then
        self.arcadePress=action=="down"
        self.menuDown,self.menuPage=nil,nil
        if x and y and board.running and not board.stopped and board.button==0 then
          local px,py=x*256/240,(y-18)*192/180
          if (px-128)^2+(py-96)^2<32^2 then menu:pointer(px,py,false) end
        end
        return true
      end
    elseif self.arcadePress then
      if action=="cancel" or action=="up" then self.arcadePress=nil end
      return true
    end
    if action=="cancel" and type(menu)=="table" and menu.gearFlicks then
      cancelPick(menu.gearFlicks[1])
      menu.finger,menu.touching,menu.gearFlicks=nil,false,nil
    end
    if self:transportRoute(menu) then
      self.menuDown,self.menuPage=nil,nil
      return true
    end
    if scrollScript(self,menu,action,x,y) then
      if action~="move" then self.menuDown,self.menuPage,self.nativeButton,self.nativeSubject=nil,nil,nil,nil end
      return true
    end
    if stylus(self,menu,action,x,y) then return true end
    if menu and menu==g.list and self.listModel then
      local m=self.listModel
      local index=m.list==menu and m.done==menu.done and menu.items and m.plain==(not menu.items.buttons)
        and #m.entries==#menu.items and choiceHit(m,x,y)
      local entry=index and m.entries[index]
      if entry and menu.items[index]==entry.item and entry.value==entry.item.value
          and entry.text==listText(entry.item,m.plain) then
        x,y=entry.touchX,entry.touchY
      else
        x,y=nil,nil
      end
    elseif menu and menu==g.prompt and self.promptModel then
      local m=self.promptModel
      local row=m.page==g.after and m.dialog==g.dialog and not promptText(g,menu) and choiceHit(m,x,y)
      -- Convert before both the gesture guard and Game4's pointer dispatch.
      if row then x,y=120,row==1 and 84 or 130 else x,y=nil,nil end
    end
    -- The bite window is timed from the initial press, not release.
    if menu and menu==g.fishing and not g.dialog then
      if action=="down" or action=="tap" then menu:tap() end
      self.menuDown,self.menuPage=nil,nil
      return true
    end
    if action=="down" or action=="tap" then
      self.menuDown=menu
      self.menuPage=menuPage(g,menu)
      self.menuItem=shortcut(g,menu,x,y)
      self.nativeButton,self.nativeSubject=nativeButton(self,menu,x,y)
      -- Recomp scrolls the six visible rows with the controller cursor.
      -- A release must not select the new row under a stationary finger.
      if menu and menu==g.menu and menu.recomp then
        self.optionsIndex=self.menuPage and self.menuPage.index
        self.optionsX,self.optionsY=x,y
      end
      if g.title then
        self.titleDown=choiceHit(self.titleModel,x,y)
        self.titleX,self.titleY=x,y
        self.albumDown=self:albumBack(menu) and albumButton(x,y)
        self.giftDown=menu and menu==g.pc and giftTarget(menu,x,y)
      end
      local choice=menu==g.pc and roomChoice(menu)
      self.roomTop=choice and choice.top
    end
    local down,page=self.menuDown,self.menuPage
    if down and (action=="move" or action=="up") then
      local button,subject=nativeButton(self,menu,x,y)
      if self.nativeButton~=button or self.nativeSubject~=subject then self.nativeSlid=true end
    else self.nativeSlid=nil end
    if action~="down" and action~="move" then
      self.menuDown,self.menuPage,self.nativeButton,self.nativeSubject=nil,nil,nil,nil
    end
    if self.nativeSlid then return true end
    -- The boot screen normally advances with A. Never send that
    -- shortcut to an unseen title dialog, save prompt or service.
    if not down and not menu then
      return type(g.title)=="table" and g.title.mode~="title" and self.four or false
    end
    -- Gear choices use the full 240x216 surface. Only native menus are
    -- letterboxed, so the last row must be tested before clipping.
    if menu and menu==g.title and not menu.notice and (menu.mode=="menu" or menu.mode=="refused") then
      if down==menu and (action=="up" or action=="tap") then
        local model=self.titleModel
        local row=choiceHit(model,x,y)
        if row and row==self.titleDown and model.page==page and page==titlePage(g) then
          menu.index=row
          menu:action(g,"z")
        end
      end
      return true
    end
    if g.title and menu and menu==g.pc and down==menu and (action=="up" or action=="tap") then
      if page~=menuPage(g,menu) or self.giftDown~=giftTarget(menu,x,y) then return true end
      if self.albumDown then
        if self:albumBack(menu) and albumButton(x,y) then menu:action("x") end
        return true
      end
      if not x or not y or not self.titleX or not self.titleY
          or math.abs(x-self.titleX)>8 or math.abs(y-self.titleY)>8 then return true end
    end
    -- Gear's Continue button extends below the native 4:3 viewport.
    -- Game4 ignores input until the cry ends and during the fade.
    local entry=self:dexRegistration(menu)
    if entry and not entry.enabled then return true end
    if y and y>=198 and y<204 and x and x>=42 and x<198
        and (self:fieldLevelWindow(menu) or self:blackoutDestination(menu) or self:inscription(menu) or entry) then
      y=190
    end
    if down and down==menu and page==menuPage(g,menu)
        and (action=="up" or action=="tap") and x and y
        and x>=0 and x<240 and y>=18 and y<198 then
      if self.menuItem~=shortcut(g,menu,x,y) then return true end
      if menu==g.menu and menu.recomp and (not page or page.index~=self.optionsIndex
          or not self.optionsX or not self.optionsY or math.abs(x-self.optionsX)>8
          or math.abs(y-self.optionsY)>8
          or math.floor((y-18)*192/180/24)~=math.floor((self.optionsY-18)*192/180/24)) then return true end
      local px,py=x*512/240,(y-18)*384/180
      if g.title and menu==g.title and not introMenu(g) then
        if not self.titleX or math.abs(x-self.titleX)>8 or math.abs(y-self.titleY)>8 then return true end
      elseif g.title and menu==g.pc then
        menu:pointer(px/2,py/2,true)
        return true
      end
      if menu==g.pc and menu.gearPlaza and splitMenu(self) then plazaTap(menu,px/2,py/2);return true end
      local choice=menu==g.pc and roomChoice(menu)
      if choice then
        if choice.top~=self.roomTop then return true end
        local row=roomButton(choice,px/2,py/2)
        -- Native touch accepts the current cursor even outside a row.
        if row=="left" or row=="right" then menu:action(row)
        elseif row and not choice.items then menu:pointer(220,112+16*row,true)
        elseif row then menu:pointer(choice.x*8+8,choice.y*8+row*16+8,true) end
        return true
      end
      -- Game4:pointer checks the field Bag before the evolution that
      -- covers it. The scene expects lower-screen pixels directly.
      local scene=g.battle
      if scene and scene.evolution and g.fieldPanel and g.menu and scene.mousepressed then
        scene:mousepressed(px,py,1)
        return true
      end
      local prefs=optional("src.core.game4.Preferences")
      if prefs then
        local split=splitMenu(self)
        local dual=split or g.dualScreen
        -- Game4 0.4.31 can place the touch screen beside the field,
        -- dock it or move it to a separate display. Invert Preferences.touch
        -- with its actual offsets. Older versions only stacked the screens.
        local left,top,scale,across,down=prefs.viewport(dual)
        if dual then px,py=px+(across or 0),py+(down or 384) end
        local tx,ty=left+px*scale,top+py*scale
        if split then withLower(self,g.pointer,g,tx,ty)
        else g:pointer(tx,ty) end
      end
    end
    return true
  end

  function DS:registeredSlot(id)
    if self.generation==5 and self.game.player then
      local ready=optional("src.core.game5.menu.Ready")
      local key=ready and ready.items[self:number("item",id)]
      for slot,value in ipairs(self.game.player.ready or {}) do
        if key==value then return slot end
      end
      return
    end
    if not self.four or not self.game.player then return end
    local registered=optional("src.core.game4.field.Registered")
    local n=registered and self:number("item",id)
    if n then return registered.slot(self.game.player,n) end
  end

  function DS:itemActions(id)
    local out={}
    if self:contestActive() then return out end
    local function add(name,slot)
      out[#out+1]={id=name,label=name:upper(),slot=slot,enabled=true}
    end
    if self.usable and self.usable[id] then add("use",1) end
    if self.generation==5 then
      local n=self:number("item",id)
      local info=n and self.inventory.info(self.game.cart,n)
      if not info then return out end
      local ready=optional("src.core.game5.menu.Ready")
      local key=ready and ready.items[n]
      if key then add(ready.has(self.game.player,key) and "unregister" or "register",2) end
      local mail=optional("src.core.game5.Mail")
      if mail and mail.is(n) then
        out={}
        add("check",1)
        out[1].label=self.game.text:get(3,16)
      end
      if info.pocket~=4 and not info.machine then add("give",3) end
      local trash=optional("src.core.game5.menu.Trash")
      if trash and trash.allowed(self.game,n) then add("toss",4) end
      return out
    end
    if not self.four then return out end
    local n,cart=self:number("item",id),self.game.cart
    local inv=self.inventory
    if not n or not inv then return out end
    if inv.pocket(n)==6 and out[1] then out[1].label="CHECK" end
    local registered=optional("src.core.game4.field.Registered")
    if registered and registered.can(cart,n) then
      add(registered.slot(self.game.player,n) and "unregister" or "register",2)
    elseif inv.disposable(cart,n) then add("toss",2) end
    if inv.holdable(cart,n) then add("give",3) end
    if inv.movable and inv.movable(n) then add("order",4) end
    return out
  end

  local function attach(g,panel)
    panel.game,panel.audio=g,g.audio
    g.menu,g.fieldPanel=panel,true
    panel.onClose=function()
      if g.menu==panel then g.menu,g.fieldPanel=nil,nil end
    end
  end

  -- Registered.use reports success even when it only displays a refusal.
  -- Compare the affected native state across item.use. False is a valid
  -- initial state, while nil means the item has no reusable effect here.
  function DS:toolState(id)
    local g=self.game
    local p=g.player
    if not self.four or not p then return end
    if id=="BICYCLE" then return p.travel=="bike" end
    if id=="OLD_ROD" or id=="GOOD_ROD" or id=="SUPER_ROD" then
      return g.fishing or false
    end
    if id=="DOWSING_MCHN" or id=="DOWSING_MACHINE" or id=="ITEMFINDER" then
      return g.dowsing or false
    end
    if id=="BLACK_FLUTE" or id=="WHITE_FLUTE" then return p.flute or false end
    if id=="GB_SOUNDS" and g.audio then return not not g.audio.gameBoy end
  end

  -- Gear's inventory snapshot can lag a whole sequence of native bag
  -- actions. Observe the actual stack until this use returns to the list.
  function DS:bagUseCounter(id)
    local g=self.game
    local player,menu=g.player,g.menu
    local bag=fieldPanel(menu)
    local n=self:number("item",id)
    if not (player and bag and bag.player==player and n and self.inventory) then return end
    local count
    return function(initial)
      if player~=g.player then return end
      local current=self.inventory.count(player,n)
      if initial then count=current; return current end
      -- Consumption can close the picker in the very same frame.
      if current<count then
        self:refreshBag(player)
        return current
      end
      if g.menu==menu and fieldPanel(menu)==bag and (bag.party or bag.chosen==n) then
        return current
      end
    end
  end

  local function unovaIdle(self)
    local g=self.game
    return g.mode=="field" and not g.script and g.event and g:quickSaveAllowed()
      and not self.mod.world:isBusy()
  end

  function DS:bagAction(id,action,onOrder)
    if self.generation==5 then
      if not unovaIdle(self) then return false end
      local g,n=self.game,self:number("item",id)
      if not n or self.inventory.count(g.player,n)<1 then return false end
      for _,row in ipairs(self:itemActions(id)) do
        if row.id==action then
          if action=="give" and #g.player.party>0 then
            local mail=require("src.core.game5.Mail").is(n)
            local picker=require(mail and "src.core.game5.menu.Mail" or "src.core.game5.menu.Member")
            g:event(picker.hand,n)
            if not mail and g.service then unovaService(g.service) end
            return true
          elseif action=="check" then
            g:event(require("src.core.game5.menu.Mail").check,n)
            return true
          elseif action=="toss" then
            local trash=require("src.core.game5.menu.Trash")
            -- Draw a detached Bag under the native amount and Yes/No
            -- prompts without changing the player's cursor or pocket.
            local bag=require("src.core.game5.Bag")
            local view=setmetatable({items=self.inventory.list(g.cart,g.player),bagTops={}},{__index=g})
            for index,item in ipairs(view.items) do
              if item==n then view.cursor=index;break end
            end
            if not rawget(view,"cursor") then return false end
            g:event(trash.run,n,function(index) bag.draw(view,index) end)
            return true
          elseif action=="register" or action=="unregister" then
            local ready=require("src.core.game5.menu.Ready")
            ready.toggle(g.player,ready.items[n])
            return true
          end
        end
      end
      return false
    end
    if not ready(self) then return false end
    local g,n=self.game,self:number("item",id)
    local Bag=optional("src.core.game4.Bag")
    if not Bag or not n or self.inventory.count(g.player,n)<1 then return false end
    local slot
    for _,row in ipairs(self:itemActions(id)) do if row.id==action then slot=row.slot end end
    if not slot or (slot==1 and self.inventory.pocket(n)~=6) then return false end
    local bag=Bag.new(g.cart,g.player)
    bag:pick(self.inventory.pocket(n),nil)
    for i,item in ipairs(bag.items) do
      if item==n then
        attach(g,bag)
        bag.selection=i
        bag:keypressed("z")
        if not (bag.actions and bag.actions[slot]) then bag.onClose(); return false end
        bag.choice=slot
        bag:keypressed("z")
        if slot==4 then
          -- Single-item mode closes before the native destination picker.
          -- Let Game4 handle placement, pagination and cancellation first.
          local update=bag.update
          bag.update=function(owner,...)
            update(owner,...)
            if g.menu==owner and not owner.moving and not owner.actions and not owner.flash then
              owner.onClose()
              if owner.player==g.player then
                self:refreshBag(g.player)
                if onOrder and owner.selection~=i then onOrder(owner.selection) end
              end
            end
          end
        elseif bag.toss then
          -- Arm single-item mode only once the quantity is resolved.
          local done=bag.toss.done
          bag.toss.done=function(count)
            done(count)
            bag.single={}
          end
        else
          bag.single={}
        end
        return true
      end
    end
    return false
  end

  function DS:heldMenu(slot,mon)
    if self.generation==5 then
      local g=self.game
      if not unovaIdle(self) or not mon or mon.isEgg or not mon.native
          or mon.native.egg or g.player.party[slot]~=mon.native then return false end
      local member=require("src.core.game5.menu.Member")
      local function switchPage(game)
        local scenes=require("src.core.game5.Scenes")
        require("src.core.game5.menu.Services").fade(game,function() scenes.cover(game,game.mode,6) end)
        scenes.reveal(game,6)
      end
      g:event(member.open,switchPage)
      local s=g.service
      if s and s.screen==member and not s.menu then
        s.index=slot
        member.press(g,"a")
        for i,row in ipairs(s.rows or {}) do
          local key=type(row)=="table" and (row.native or row).action
          if (key=="ITEM" or key=="MAIL") and not row.onSelect then
            s.menu=i
            member.press(g,"a")
            break
          end
        end
      end
      return true
    end
    if not ready(self) or not mon or mon.isEgg or self.game.player.party[slot]~=mon.native then return false end
    local g=self.game
    local Party=optional("src.core.game4.Party")
    if not Party then return false end
    local panel=Party.new(g.cart,g.player,function() end)
    attach(g,panel)
    panel.cursor,panel.first=slot,slot
    panel:keypressed("z")
    for index,button in ipairs(panel.buttons or {}) do
      if button[5]==130 or button[5]==131 then
        panel.choice=index
        panel:keypressed("z")
        return true
      end
    end
    panel.onClose()
    return false
  end
end
