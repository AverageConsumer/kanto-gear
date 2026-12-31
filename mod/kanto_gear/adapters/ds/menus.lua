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
  function DS:fieldPrompt(menu)
    local g=self.game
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

  function DS:fieldMenu(drawing)
    local g=self.game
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

  function DS:menuTouch(action,x,y)
    local g,menu=self.game,self:fieldMenu()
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

  function DS:bagAction(id,action,onOrder)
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
