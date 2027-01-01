-- Explorer: live map, walking controls and field guide.
-- The map and its touch targets share the same camera and sheet geometry.
return function(H, ui, K)
  local floor, max, min = math.floor, math.max, math.min
  local R, P, RR, RRrows, CH, CHrows = K.R, K.P, K.RR, K.RRrows, K.CH, K.CHrows
  local CIRC, RING, ART = K.CIRC, K.RING, K.ART
  local mix, hex = K.mix, K.hex
  local cg, WHITE = K.cg, K.WHITE
  local translate = function(value) return ui.translate and ui.translate(value) or value end

  ---------------------------------------------------------------------------
  -- Shared bits: status pill, method glyphs, chance meter
  ---------------------------------------------------------------------------
  -- Small capsule with white text; returns its width.
  function H:v4Pill(label, x, y, color, opts)
    opts = opts or {}
    local text = opts.raw and label or translate(label)
    if opts.maxW then text = self:fitPartyType(text, opts.maxW - 8) end
    local w = opts.w or (self:partyInfoWidth(text) + 9)
    if opts.right then x = x - w end
    local d = mix(color, { 0, 0, 0, 1 }, 0.38)
    if cg(self) then
      CH(x, y, w, 11, 2, d); CH(x + 1, y + 1, w - 2, 9, 1, color)
      R(x + 2, y + 1, w - 4, 1, mix(color, WHITE, 0.35))
    else
      RR(x, y, w, 11, 4, d); RR(x + 1, y + 1, w - 2, 9, 3, color)
      R(x + 3, y + 1, w - 6, 1, mix(color, WHITE, 0.4))
    end
    self:withoutShadow(self.partyType, self, text, x, y, WHITE, w)
    return w
  end

  local GLYPHS = {
    grass = { "...#...", ".#.#.#.", ".#.#.#.", "##.#.##", "#######" },
    water = { ".##...#", "#..###.", ".......", ".##...#", "#..###." },
    rod = { "......#", ".....##", "....#.#", "...#..#", "..#...#", ".#....o", "#.....o" },
    tree = { "..###..", ".#####.", "#######", ".#####.", "...#...", "..###.." },
    rock = { "..###..", ".##.##.", "##.####", "#######", ".#####." },
    gift = { "..#.#..", "#######", "#..#..#", "#######", "#..#..#", "#######" },
    cave = { "..###..", ".#####.", "##...##", "#.....#", "#.....#" },
  }
  local function methodKind(method)
    local m = tostring(method or ""):upper()
    if m:find("ROD") or m:find("OLD") or m:find("GOOD") or m:find("SUPER") or m:find("FISH") then return "rod" end
    if m:find("SURF") or m:find("WATER") then return "water" end
    if m:find("HEAD") or m:find("TREE") then return "tree" end
    if m:find("ROCK") or m:find("SMASH") then return "rock" end
    if m:find("GIFT") or m:find("TRADE") or m:find("OFFER") or m:find("LOAN") then return "gift" end
    if m:find("CAVE") then return "cave" end
    return "grass"
  end
  local METHOD_TINT = { grass = "48a048", water = "3878d0", rod = "3878d0", tree = "6a8a38",
    rock = "8a7058", gift = "d05878", cave = "7a6a58" }
  function H:v4MethodGlyph(method, x, y, color)
    local kind = methodKind(method)
    local c = color or hex(METHOD_TINT[kind])
    ART(GLYPHS[kind], x, y + (#GLYPHS[kind] < 7 and floor((7 - #GLYPHS[kind]) / 2) or 0),
      { ["#"] = c, o = self.colors.outline })
    return kind
  end
  K.methodKind = methodKind

  local function chanceTint(self, chance)
    chance = tonumber(chance) or 0
    if chance >= 25 then return self.colors.hp end
    if chance >= 10 then return hex("e8b020") end
    return hex("e05848")
  end
  -- Thin chance meter (0..100 maps to the full width; ≤ 1% still shows a pip).
  function H:v4ChanceBar(x, y, w, chance)
    local colors = self.colors
    R(x, y, w, 3, colors.outline)
    R(x + 1, y + 1, w - 2, 1, self.dark and hex("2a3340") or hex("d8dcd4"))
    local p = max(0, min(1, (tonumber(chance) or 0) / 60))
    local fill = max((tonumber(chance) or 0) > 0 and 1 or 0, floor((w - 2) * p + 0.5))
    if fill > 0 then R(x + 1, y + 1, fill, 1, chanceTint(self, chance)) end
  end

  local function statusColor(self, key)
    local colors = self.colors
    if key == "CAUGHT" or key == "FOUND" or key == "BEATEN" or key == "RECORDED"
        or key == "HERE NOW" or key == "READY TO PICK" then return colors.hp end
    if key == "REMATCH" or key == "OPEN" then return cg(self) and self.tok.acc.M or hex("3878d0") end
    if key == "PATH BLOCKED" or key == "NEEDS TOOL" or key == "NEED SPACE" or key == "PARTY FULL" or key == "MISSED" then return hex("d05040") end
    return colors.silverDark
  end

  local function heroSeat(self, x, y)
    self:v4Seat(x, y, 36)
  end

  local function wildDetail(self, model, selected)
    local colors = self.colors
    local accent = self:typeColor(selected.type)
    self.v4SummaryWindow(self, 7, 99, 226, 46, accent)
    heroSeat(self, 12, 104)
    if model.drawPokemon then model.drawPokemon(selected, 14, 106, 32, not selected.caught and not selected.gift) end
    local status = selected.gift and (selected.excluded and "ALTERNATIVE CHOICE"
      or selected.done and (selected.catchGoal and "CAUGHT" or "RECORDED")
      or selected.noRoom and "NEED SPACE" or selected.status or "OPEN")
      or selected.caught and "CAUGHT" or "NOT CAUGHT"
    self:partyName(self:fitPartyInfo(selected.name, 104), 52, 102, colors.ink, 104)
    self:v4Pill(status, 52, 117, statusColor(self, status), { maxW = 104 })
    if not selected.isEgg then self:typeBadges(selected, 52, 132, false) end
    if selected.gift then
      self:v4Window(7, 149, 226, 61)
      if model.canPickUp then
        self:partyType(translate(selected.method),123,165,colors.green,104)
        self:partyType(self:levelText(selected.level),123,184,colors.ink,104)
        return
      end
      self:v4MethodGlyph(selected.trade and "TRADE" or "GIFT", 16, 156)
      self:partyInfo(self:fitPartyType(translate(selected.method), 190), 27, 154, colors.green)
      local requirement = selected.needsSpeciesName and string.format(translate("BRING %s"), selected.needsSpeciesName)
        or selected.coinCost and string.format(translate("%d COINS"), selected.coinCost)
        or selected.cost and "$" .. tostring(selected.cost) or translate("TALK TO NPC")
      local gender = selected.needsGender == "TRADE_GENDER_FEMALE" and "female"
        or selected.needsGender == "TRADE_GENDER_MALE" and "male"
      requirement = self:fitPartyInfo(requirement, gender and 188 or 202)
      local width = self:partyInfoWidth(requirement)
      local left = 15 + floor((210 - width - (gender and 14 or 0)) / 2)
      self:partyInfo(requirement, left, 171, colors.ink)
      if gender then self:genderIcon(gender, left + width + 4, 172) end
      R(15, 186, 210, 1, colors.band)
      local lv = selected.isEgg and translate("EGG")
        or selected.level and self:levelText(selected.level) or translate("TALK TO NPC")
      self:partyType(lv, 15, 192, colors.green, 210)
      return
    end
    if model.encounterDetails == false then return end
    -- habitats: a label, and page keys only when there is more than one page
    if model.detailPages > 1 then
      self:v4PageKeys(226, 105, model.detailPage, model.detailPages)
      self:partyType(translate("HABITAT"), 156, 124, colors.mutedInk, 70, "right")
    else
      self:partyType(translate("HABITAT"), 166, 110, colors.mutedInk, 58)
    end
    local rows = model.detailRows or {}
    if #rows == 1 then
      local a = rows[1]
      local st = a.blocked and "NEEDS TOOL" or a.current and "HERE NOW"
      self:v4Window(7, 149, 226, 61, a.current and { fill = mix(colors.surface, colors.hp, self.dark and 0.14 or 0.1) } or nil)
      self:partyInfo(self:fitPartyInfo(a.section or model.route, st and 130 or 206), 14, 152, colors.ink)
      if st then self:v4Pill(st, 225, 153, statusColor(self, st), { right = true, maxW = 84 }) end
      R(14, 167, 212, 1, colors.band)
      local cells = { "TIME", "METHOD", "CHANCE", "LEVEL" }
      for i, key in ipairs(cells) do
        local x = 10 + (i - 1) * 55
        if i > 1 then R(x - 2, 171, 1, 34, colors.band) end
        self:partyType(self:fitPartyType(translate(key), 51), x, 170, colors.mutedInk, 51)
        if key == "TIME" then
          local label = self:fitPartyInfo(translate(a.time or "ANY TIME"), 40)
          local lw = self:partyInfoWidth(label)
          local has = a.time and K.periodIcon
          local lx = x + floor((51 - lw - (has and 10 or 0)) / 2)
          if has then K.periodIcon(a.time, lx, 189, colors.ink) end
          self:partyInfo(label, lx + (has and 10 or 0), 187, colors.ink)
        elseif key == "METHOD" then
          local label = self:fitPartyInfo(translate(a.method or "--"), 40)
          local lw = self:partyInfoWidth(label)
          local lx = x + floor((51 - lw - 10) / 2)
          self:v4MethodGlyph(a.method, lx, 189)
          self:partyInfo(label, lx + 10, 187, colors.ink)
        elseif key == "CHANCE" then
          self:partyInfo(tostring(a.chance or "--") .. "%", x, 184, colors.ink, 51, "center")
          self:v4ChanceBar(x + 6, 199, 39, a.chance)
        else
          self:partyInfo(self:levelText(a.minLevel, a.maxLevel), x, 187, colors.ink, 51, "center")
        end
      end
    else
      for index, a in ipairs(rows) do
        local y = 149 + (index - 1) * 31
        local st = a.blocked and "NEEDS TOOL" or a.current and "HERE NOW"
        self:v4Window(7, y, 226, 29, a.current and { fill = mix(colors.surface, colors.hp, self.dark and 0.14 or 0.1) } or nil)
        self:partyInfo(self:fitPartyInfo(a.section or model.route, st and 120 or 150), 13, y + 2, colors.ink)
        if st then self:v4Pill(st, 226, y + 3, statusColor(self, st), { right = true, maxW = 90 }) end
        local x = 13
        if a.time and K.periodIcon and K.periodIcon(a.time, x, y + 18, colors.mutedInk) then x = x + 10 end
        self:v4MethodGlyph(a.method, x, y + 18)
        local method = self:fitPartyType(translate(tostring(a.method or "--")), 60)
        self:partyInfo(method, x + 10, y + 16, colors.green)
        local cx = 108
        self:partyInfo(tostring(a.chance or "--") .. "%", cx, y + 16, colors.ink, 26, "right")
        self:v4ChanceBar(cx + 30, y + 21, 40, a.chance)
        self:partyInfo(self:levelText(a.minLevel, a.maxLevel), 178, y + 15, colors.ink, 48, "right")
      end
    end
  end

  ---------------------------------------------------------------------------
  -- Geometry. Share the HGSS map helpers explicitly: debug introspection is
  -- unavailable in the mod sandbox. Drawing, marker hits and motion must agree.
  ---------------------------------------------------------------------------
  local TAB_Y, TAB_H, STRIP_Y, STRIP_H = 114, 23, 140, 14
  local MAP_BOTTOM, MAP_X, MAP_W = 170, 7, 226
  local PAGER_W, PAGER_KEY = 70, 17
  local function pagerRects(right, y)
    local x = right - PAGER_W
    return x, x + PAGER_W - PAGER_KEY, y
  end
  local function tabRect(i)
    return 5 + (i - 1) * 78, 74
  end

  local stockLayout, stockMotionKey = K.base.mapLayout, K.base.mapMotionKey

  local function mapFrame(model)
    local bottom = model.mapFull and MAP_BOTTOM or model.selected and 96 or 109
    return -2, 22, 244, bottom - 20
  end
  -- Keep the same world scale when a drawer opens. A small room can
  -- use more pixels per tile, but a long route stays easy to survey.
  local function cellSize(model)
    local o = model.overview
    if o.roomBounds and o.drawLand then
      return max(8,min(16,floor(min(240/o.roomBounds.width,146/o.roomBounds.height))))
    end
    if o.neighbors and not o.cave then return 8 end
    return max(8, min(20, math.ceil(min(240 / max(1,o.width or 1), 146 / max(1,o.height or 1)))))
  end
  local function focusOf(model)
    if model.walk and model.walk.focus then return model.walk.focus end
    if model.walk and model.walk.node then return model.player end
    local marker = model.selectedMarker
    return marker and (marker.kind == "trainer" or marker.kind == "fruit" or marker.gift or marker.entrance) and marker or model.player
  end
  local function layoutOf(model, player)
    if not stockLayout then return nil end
    local x, y, w, h = mapFrame(model)
    local ok, layout = pcall(stockLayout, model.overview, x, y, w, h, {
      player = player or model.player, focus = focusOf(model), cellSize = cellSize(model), walk = model.walk })
    return ok and layout or nil
  end

  H.explorerWalkLayout=layoutOf

  -- Only take over when the stock helpers were found; otherwise the stock
  -- Explorer keeps working unchanged.
  local OWN = stockLayout ~= nil and stockMotionKey ~= nil

  ---------------------------------------------------------------------------
  -- Pieces
  ---------------------------------------------------------------------------
  local CHEV_L = { "..#", ".##", "###", ".##", "..#" }
  local CHEV_R = { "#..", "##.", "###", "##.", "#.." }
  local PERIOD_TINT = { MORN = "f0a050", DAY = "e8b820", NITE = "5878d8" }
  -- Shared with the stamp book's missing-Pokemon hints.
  function H:v4PeriodIcon(period, x, y)
    local c = PERIOD_TINT[period]
    return c and K.periodIcon and K.periodIcon(period, x, y, mix(hex(c), { 0, 0, 0, 1 }, 0.15)) or false
  end

  function H:v4PageKeys(right, y, page, pages)
    local colors = self.colors
    local x, rx = pagerRects(right, y)
    local accent = cg(self) and self.tok.acc.M or colors.green
    for i, kx in ipairs({ x, rx }) do
      local pressed = self:beginPress(kx, y, PAGER_KEY, 15, true)
      self:v4Key(kx, y, PAGER_KEY, 15)
      ART(i == 1 and CHEV_L or CHEV_R, kx + 7, y + 4, { ["#"] = accent })
      self:endPress(pressed)
    end
    if pages > 5 then
      self:partyInfoCentered(page .. "/" .. pages, x + PAGER_KEY, y + 1,
        PAGER_W - 2 * PAGER_KEY, 12, colors.ink)
      return
    end
    local n = pages
    local dw = n * 6 - 2
    local dx = x + PAGER_KEY + floor((PAGER_W - 2 * PAGER_KEY - dw) / 2)
    local current = min(n, page)
    for i = 1, n do
      local on = i == current
      R(dx + (i - 1) * 6, y + 5, 4, 4, on and accent or colors.silver)
      if on then R(dx + (i - 1) * 6 + 1, y + 6, 2, 1, mix(accent, WHITE, 0.5)) end
    end
  end

  -- HERE / ALL for wild encounters: a two-segment switch in the strip.
  local function scopeSwitch(self, model)
    local colors, tok = self.colors, self.tok
    local labels = { { "HERE", "HERE" }, { "ALL", "ROUTE" } }
    local x = MAP_X + 5
    for i, seg in ipairs(labels) do
      local w = 38
      local sx = x + (i - 1) * (w + 2)
      local on = (model.wildScope == "ROUTE") == (seg[2] == "ROUTE")
      local pressed = self:beginPress(sx, STRIP_Y, w, STRIP_H, not on)
      if on then
        if cg(self) then CH(sx, STRIP_Y, w, STRIP_H, 3, tok.acc.D); CH(sx + 1, STRIP_Y + 1, w - 2, STRIP_H - 2, 2, tok.acc.M)
        else RR(sx, STRIP_Y, w, STRIP_H, 4, colors.outline); RR(sx + 1, STRIP_Y + 1, w - 2, STRIP_H - 2, 3, tok.acc.M) end
      else
        if cg(self) then CH(sx, STRIP_Y, w, STRIP_H, 3, tok.border); CH(sx + 1, STRIP_Y + 1, w - 2, STRIP_H - 2, 2, tok.paper)
        else RR(sx, STRIP_Y, w, STRIP_H, 4, mix(colors.outline, tok.paper2, 0.5)); RR(sx + 1, STRIP_Y + 1, w - 2, STRIP_H - 2, 3, tok.paper) end
      end
      local label = self:fitPartyInfo(translate(seg[1]), w - 6)
      self:withoutShadow(self.partyInfoCentered, self, label, sx, STRIP_Y, w, STRIP_H,
        on and WHITE or colors.mutedInk)
      self:endPress(pressed)
    end
  end

  local function statusOf(row, kind)
    if kind == "trainers" then
      return row.rematch and "REMATCH" or row.missed and "MISSED" or row.done and "BEATEN" or row.status or "OPEN"
    end
    if row.bonus then return "BONUS" end
    return row.done and "FOUND" or row.status == "NOT TRACKED" and "UNKNOWN" or row.status or "OPEN"
  end

  function H:explorerPerPage(view)
    return view == "wild" and 4 or 3
  end

  function H:explorerMotionRegion(view, selected, full, page, detailPage)
    if full then return nil end
    if selected then return 97, 210, detailPage end
    return 156, 216, page
  end

  ---------------------------------------------------------------------------
  -- Map
  ---------------------------------------------------------------------------
  local function markerPoint(l,p)
    return floor(l.left+(p.x+.5)*l.tileSize+.5), floor(l.top+(p.y+.5)*l.tileSize+.5)
  end
  local exitArrows = {
    down={"#######","#ooooo#",".#ooo#.","..#o#..","...#..."},
    up={"...#...","..#o#..",".#ooo#.","#ooooo#","#######"},
    left={"....#","...##","..#o#",".#oo#","#ooo#",".#oo#","..#o#","...##","....#"},
    right={"#....","##...","#o#..","#oo#.","#ooo#","#oo#.","#o#..","##...","#...."},
  }

  local function pin(self, x, y, site)
    local c = self.colors
    local tone = site=="center" and hex("dd4143") or hex("2276b6")
    RR(x-7,y-7,14,14,4,c.outline)
    RR(x-6,y-6,12,12,3,WHITE)
    RR(x-5,y-5,10,10,2,tone)
    if site=="center" then
      R(x-4,y-1,8,2,WHITE); R(x-1,y-4,2,8,WHITE)
    else
      R(x-4,y-1,8,1,WHITE); R(x-3,y,6,3,WHITE)
      R(x-2,y,1,2,tone); R(x+1,y,1,2,tone)
      R(x-2,y-3,1,2,WHITE); R(x+1,y-3,1,2,WHITE)
    end
  end

  function H:mapEntrances(layout,model,px,py)
    for _,m in ipairs(model.markers or {}) do
      local arrow = exitArrows[m.exit]
      if arrow then
        local ax,ay=markerPoint(layout,m)
        if not px or math.abs(px-ax)>=7 or math.abs(py-ay)>=7 then
          ART(arrow,ax-floor(#arrow[1]/2),ay-floor(#arrow/2),{["#"]=self.colors.outline,o=WHITE})
        end
      end
    end
    for _,site in ipairs(model.sites or {}) do
      local sx,sy=markerPoint(layout,site)
      if (site.kind=="center" or site.kind=="shop") and (not px or math.abs(px-sx)>16 or math.abs(py-sy+12)>16) then
        pin(self,sx,sy-12,site.kind)
      end
    end
  end

  local paceArt={
    walk={
      "..##...##......",".#rr###rr#.....",".#rrrrrww#.....",".#rrrrrrrw#....",
      "#rr#rrrrwwr###.","#rr##rrrrrrrrr#","#rrrr##rrrrrrr#","#######rrrrrrr#",
      "#wwwwww########","#wwwwwwwwwwwww#",".#############."},
    run={
      ".......##......","......#rr##....","####..#rrrw#...",".....#rrrww#...",
      ".###.#rrrrrw#..","....#rrrrrww##.","###.#rr##rrrrr#","...#www##rrrrr#",
      "....###ww####w#",".......##wwwww#",".........#####."},
    bike={
      ".........###...","..####....#....","....#.....#....","....#######....",
      "...#.#...#.#...","...#..#.#..#...",".###...#...###.","#..##.##..##..#",
      "#.#.###...#.#.#","#...#.....#...#",".###.......###."},
  }
  -- Prefer the usual corner. If a target is under the label, try
  -- the other corners without covering the player or recenter button.
  local function labelPosition(model,px,py,width)
    local l=model.walkLayout
    if not model.mapFull or not l or model.overview.disabled then return 5,29 end
    local north=model.overview.extendLand and l.top>l.innerY
    local west=model.overview.extendLand and l.left>l.innerX
    local low=MAP_BOTTOM-24
    local active=model.walk and model.walk.focus
    local function score(x,y)
      if px and px>=x-10 and px<x+width+10 and py>=y-10 and py<y+31 then return 10000 end
      if x==5 and y==29 and px and px>=0 and py>=20 and (north or west and py<60) then return 10000 end
      if model.overview.cave then return 0 end
      local cost=0
      for _,m in ipairs(model.markers or {}) do
        if m.x and m.y and m.kind~="filled" and (not m.neighbor or m.neighbor.painted) then
          local mx,my=markerPoint(l,m)
          if mx>=x-8 and mx<x+width+8 and my>=y-8 and my<y+30 then
            cost=cost+1
          end
        end
      end
      return cost
    end
    local left,top=5,29
    local best=score(left,top)
    if best==0 then return left,top end
    local function consider(x,y)
      if best==0 then return end
      local cost=score(x,y)
      if cost<best then left,top,best=x,y,cost end
    end
    consider(5,low)
    consider((active and 209 or 235)-width,29)
    consider(235-width,low)
    return left,top
  end

  local function place(self,model,px,py)
    local c,paper = self.colors,self.tok.paper
    local walk=model.walk
    local destination = walk and (walk.trip and walk.trip.name or walk.message or walk.title)
    if walk and walk.aim and walk.aim.fieldMove then
      destination = walk.aim.reason and translate(walk.aim.reason)
    end
    local label = self:fitPartyInfo(destination or model.route or translate("UNKNOWN AREA"),146)
    local opts=model.mapFull and walk and not walk.trip and not model.overview.disabled and walk.options
    local w = (opts and K.infoInkWidth(self,label) or self:partyInfoWidth(label))+29
    local period=model.period and not destination
    local width=w+(period and 21 or 0)
    local x,y=labelPosition(model,px,py,width)
    model.placeX,model.placeY,model.placeRight=x,y,x+width
    model.optionsRight=opts and x+w or nil
    local pressed=opts and self:beginPress(x,y,w,18,true)
    RR(x,y,w,18,4,c.outline); RR(x+1,y+1,w-2,15,3,opts and opts.open and mix(paper,c.ink,.12) or paper)
    local tone = hex("de514b")
    if opts then
      ART(paceArt[opts.mode],x+5,y+3,{["#"]=c.ink,r=tone,w=paper})
      self:withoutShadow(self.partyInfoCentered,self,label,x+24,y,w-29,17,c.ink,0)
      self:endPress(pressed)
    else
      for j=0,3 do R(x+7+j,y+10+j,7-2*j,1,tone) end
      CIRC(x+6,y+3,9,tone); CIRC(x+9,y+6,3,paper)
      self:withoutShadow(self.partyInfoCentered,self,label,x+18,y,w-24,17,c.ink,0)
    end
    if period then
      RR(x+w+3,y,18,18,4,c.outline); RR(x+w+4,y+1,16,15,3,paper)
      self:v4PeriodIcon(model.period,x+w+8,y+5)
    end
    local active=walk and walk.focus~=nil
    if active or not model.mapFull then
      local press=self:beginPress(212,28,23,23,true)
      RR(213,29,21,22,6,c.outline); RR(214,30,19,19,5,paper)
      CIRC(217,33,13,c.ink); CIRC(218,34,11,paper); CIRC(221,37,5,c.ink)
      for i=-1,1,2 do R(223,39+i*7-1,1,3,c.ink); R(223+i*7-1,39,3,1,c.ink) end
      self:endPress(press)
    end
  end

  -- The native bake can have very bright GBC whites and greens. Tone
  -- only the Explorer copy, keeping the player and controls full contrast.
  local inkShaders = {}
  local function mapInk(self,model)
    if not model.mapSnapshot or not model.overview.drawTerrain or model.overview.cave then return end
    local night = not not self.dark
    if inkShaders[night]==nil then
      local ok,shader=pcall(ui.graphics.newShader,(night and "#define NIGHT\n" or "")..[[
        vec4 effect(vec4 tint,Image tex,vec2 uv,vec2 screen) {
          vec4 src=Texel(tex,uv);
          vec3 c=src.rgb;
          float luma=dot(c,vec3(.25,.55,.20));
          // Compress only bright terrain. Smooth ramps keep distant grass
          // and roofs from turning into isolated dots at map scale.
          float green=smoothstep(.025,.43,c.g-max(c.r,c.b));
          float pale=smoothstep(.62,1.,min(c.r,min(c.g,c.b)));
          vec3 v=mix(c,vec3(.25,.69,.43),green*.74);
          v=mix(v,vec3(.98,.92,.79),pale*.84);
          #ifdef NIGHT
          vec3 dusk=vec3(.075,.12,.19);
          v=mix(dusk,vec3(.59,.71,.83),mix(v,vec3(luma),.20));
          v+=vec3(.045,.012,-.015)*smoothstep(.59,.93,luma);
          #else
          v=mix(vec3(.16,.33,.36),v,.82);
          #endif
          return vec4(v*src.a,src.a)*tint;
        }
      ]])
      inkShaders[night]=ok and shader or false
    end
    return inkShaders[night] or nil
  end
  -- Magnify the already painted map. Never request hidden terrain or
  -- redraw the world just to move the reticle.
  local function drawAim(self,model,layout)
    local walk = model.walk
    local aim = walk and walk.aim
    local route = aim or walk and walk.preview
    if not route or model.overview.cave then return end
    local c, paper, G = self.colors, self.tok.paper, ui.graphics
    local x,y = aim and (aim.left and 7 or 155) or 81, 146
    local canvas = model.mapSnapshot and model.mapSnapshot.canvas
    if aim and aim.x and canvas then
      local mx,my = mapFrame(model)
      local scale = 24/layout.tileSize
      local ox = (layout.left-mx+(aim.x+.5)*layout.tileSize)*scale
      local oy = (layout.top-my+(aim.y+.5)*layout.tileSize)*scale
      RR(x,y-76,78,94,5,c.outline)
      RR(x+1,y-75,76,91,4,paper)
      G.push("all")
      G.setScissor(x+3,y-73,72,72)
      G.setBlendMode("alpha","premultiplied")
      G.setColor(1,1,1,1)
      G.draw(canvas,floor(x+39-ox+.5),floor(y-37-oy+.5),0,scale,scale)
      G.pop()
      for _,dx in ipairs({-1,1}) do
        for _,dy in ipairs({-1,1}) do
          local sx,sy = x+39+dx*11, y-37+dy*11
          local tint = route.node and WHITE or hex("e34b42")
          R(sx-(dx>0 and 7 or 2),sy-2,9,4,c.outline)
          R(sx-2,sy-(dy>0 and 7 or 2),4,9,c.outline)
          R(sx-(dx>0 and 6 or 1),sy-1,7,2,tint)
          R(sx-1,sy-(dy>0 and 6 or 1),2,7,tint)
        end
      end
    else
      RR(x,y-1,78,19,4,c.outline)
      RR(x+1,y,76,16,3,paper)
    end
    local text = route.actionLabel or route.count==1 and translate("1 STEP")
      or route.count and (ui.format and ui.format("%d STEPS",route.count)
      or route.count.." "..translate("STEPS")) or "--"
    self:withoutShadow(self.partyInfoCentered,self,self:fitPartyInfo(text,72),x,y,78,16,c.ink,0)
  end

  -- An even-width pixel glyph shares the sprite's center line. Leave one
  -- pixel between the badge and the head, or place it below at the top edge.
  local trainerRed=hex("cf3343")
  local function trainerAlert(layout,m,px,py,outline)
    local x,y=markerPoint(layout,m)
    local half=floor(max(14,layout.tileSize)/2)
    local top=y-half-11
    if top<layout.innerY or px and math.abs(px-x)<12 and py<y and py+8>top then
      top=y+half+1
    end
    if x<layout.innerX+4 or x>layout.innerX+layout.innerW-4 or y<layout.innerY
        or top+10>layout.innerY+layout.innerH or y>=layout.innerY+layout.innerH then return end
    RR(x-4,top,8,10,2,outline)
    RR(x-3,top+1,6,8,1,trainerRed)
    R(x-1,top+2,2,3,WHITE)
    R(x-1,top+6,2,2,WHITE)
  end

  local baseMap = H.explorerMap
  function H:explorerMap(model, retained)
    if not OWN then return baseMap(self, model, retained) end
    local colors,G = self.colors,ui.graphics
    local x,y,w,h = mapFrame(model)
    local focus = focusOf(model)
    -- Keep the locator and scan hint clear of the person immediately
    -- above the player, including a pedestrian who just stopped to talk.
    local behind,nearby
    if model.player then
      for _,m in ipairs(model.markers or {}) do
        if m.kind=="person" and math.abs(m.x-model.player.x)<=1 then
          if m.x==model.player.x and m.y==model.player.y-1 then behind=m end
          if math.abs(m.y-model.player.y)==1 then nearby=true end
        end
      end
    end
    local layout = self:mapOverview(model.overview,x,y,w,h,{
      walk=model.walk, cellSize=cellSize(model), borderless=true, mapInk=mapInk(self,model),
      retainFrame=retained,snapshot=model.mapSnapshot,cacheKey=model.mapCacheKey,
      image=model.image,player=model.player,markers=model.markers,focus=focus,
      selected=model.selectedMarker,
      drawTrainer=model.drawTrainer and function(marker,cx,feet,size)
        local side=max(marker.kind=="person" and 14 or 12,size)
        local lift = marker == behind and max(0,12-size) or 0
        model.drawTrainer(marker,cx,floor(feet+(side-size)/2+.5)-lift,side)
      end,
      drawPlayer=model.drawPlayer and function(player,cx,feet,size)
        local cy=floor(feet-size/2+.5)
        local side=model.playerSize or min(16,max(14,size))
        local top=cy-floor(side/2)
        model.drawPlayer(player,cx,top+side,side)
        -- A small direction-independent locator leaves adjacent tiles visible.
        local gold=hex("ffc54b")
        local base,dir=top-5,1
        if behind then base,dir=top+side+4,-1 end
        for i=0,3 do R(cx-4+i,base+dir*i,8-2*i,1,colors.outline) end
        for i=0,2 do R(cx-3+i,base+dir*i,6-2*i,1,gold) end
      end,
    })
    model.walkLayout=layout
    if not layout then return end
    G.setScissor(layout.innerX,layout.innerY,layout.innerW,layout.innerH)
    local px,py
    if model.player then px,py=markerPoint(layout,model.player) end
    local talk=model.walk and model.walk.finish and model.walk.finish.person
    if model.mapFull and not model.overview.cave then
      for _,m in ipairs(model.markers or {}) do
        if m.battleReady and (not m.neighbor or layout.neighbors and m.neighbor.painted)
            and not (talk and talk.npc and talk.npc==m.npc) then
          trainerAlert(layout,m,px,py,colors.outline)
        end
      end
      self:mapEntrances(layout,model,px,py)
    end
    model.rideButton,model.scanButton=nil,nil
    if px and model.coasterReady and focus==model.player and model.coasterReady() then
      local label=translate("RIDE")
      local w=max(28,self:partyInfoWidth(label)+8)
      local left,top=floor(px-w/2),py-26
      self:v4Pill(label,left,top,colors.green,{w=w,raw=true})
      model.rideButton={x=left,y=top,w=w}
    elseif px and model.canScan and focus==model.player then
      if model.scanProgress and model.scanProgress<1 then
        K.setc(colors.greenLight)
        local sx,sy=px,py
        if model.scanOrigin then sx,sy=markerPoint(layout,model.scanOrigin) end
        local range=model.scanRadius or math.sqrt(41)
        G.circle("line",sx,sy,max(13,layout.tileSize*range*model.scanProgress))
      elseif model.scanHint and not nearby and not (model.walk and model.walk.node) then
        local label=translate("SCAN")
        local lw=max(24,self:partyInfoWidth(label)+8)
        local left=max(2,min(238-lw,floor(px-lw/2)))
        local top=py<72 and py+14 or py-26
        -- At normal zoom the hint covers the next two or three cells.
        -- Keep visible markers clear of the label, including pickups.
        for _,marker in ipairs(model.markers or {}) do
          if marker.x and marker.y and marker.kind~="filled" and not marker.hitOnly then
            local sx,sy=markerPoint(layout,marker)
            if sx>=left-4 and sx<left+lw+4 and sy>=top-4 and sy<top+15 then nearby=true;break end
          end
        end
        if not nearby then
          self:v4Pill(label,left,top,cg(self) and self.tok.acc.M or colors.green,{w=lw,raw=true})
          model.scanButton={x=left,y=top,w=lw}
        end
      end
    end
    if model.walk and model.walk.focus and model.walk.focus.kind and not model.overview.cave then
      local sx,sy=markerPoint(layout,model.walk.focus)
      RING(sx-10,sy-10,21,2,colors.outline)
      RING(sx-9,sy-9,19,1,WHITE)
    end
    if talk and not model.overview.cave then
      local sx,sy=markerPoint(layout,talk)
      local top=sy<layout.innerY+24 and sy+10 or sy-22
      RR(sx-6,top,12,12,4,colors.outline)
      RR(sx-5,top+1,10,10,3,self.tok.paper)
      self:withoutShadow(self.partyInfoCentered,self,"A",sx-6,top,12,12,colors.ink,0)
    end
    G.setScissor()
    place(self,model,px,py)
    drawAim(self,model,layout)
  end

  local baseMotion = H.explorerMotionKey
  function H:explorerMotionKey(model, player)
    if not OWN then return baseMotion(self, model, player) end
    local key=stockMotionKey(layoutOf(model, player), player)
    -- The last movement frame can already have the landing coordinates
    -- while boarding is still locked until the native step finishes.
    if key and model.coasterReady and model.coasterReady() then return key..":ride" end
    return key
  end

  ---------------------------------------------------------------------------
  -- Detail card for items / trainers / fruit (map 24..95, card 97..210)
  ---------------------------------------------------------------------------
  local HIDDEN_G = { "..#..", ".#.#.", "#.#.#", ".#.#.", "..#.." }
  -- Compass chip: which way and how many steps from the player.
  local function compass(self, x, y, player, target, accent, approach)
    if not (player and target and player.x and player.y and target.x and target.y) then return end
    local colors = self.colors
    local dx, dy = target.x - player.x, target.y - player.y
    local steps = floor(math.abs(dx) + math.abs(dy) + 0.5)
    local d = 30
    CIRC(x, y, d, colors.outline)
    CIRC(x + 1, y + 1, d - 2, colors.surface)
    K.RING(x + 3, y + 3, d - 6, 1, mix(colors.surface, colors.outline, 0.2))
    for _, t in ipairs({ { 14, 2 }, { 14, 26 }, { 2, 14 }, { 26, 14 } }) do R(x + t[1], y + t[2], 2, 2, colors.band) end
    local cx, cy = x + 15, y + 15
    if steps == 0 then
      K.CIRC(cx - 3, cy - 3, 7, accent)
    else
      local len = math.sqrt(dx * dx + dy * dy)
      local ux, uy = dx / len, dy / len
      for k = 0, 9 do
        local px, py = floor(cx + ux * k + 0.5), floor(cy + uy * k + 0.5)
        R(px - 1, py - 1, 2, 2, accent)
      end
      local hx, hy = floor(cx + ux * 10 + 0.5), floor(cy + uy * 10 + 0.5)
      R(hx - 2, hy - 2, 4, 4, accent)
      R(cx - 1, cy - 1, 3, 3, colors.outline)
    end
    local text = steps <= 1 and translate("HERE") or (steps .. " " .. translate("STEPS"))
    if approach~=nil then
      text=type(approach)=="string" and translate(approach) or not approach and "--" or approach==0 and translate("HERE")
        or approach==1 and translate("1 STEP") or string.format(translate("%d STEPS"),approach)
    end
    self:partyInfo(self:fitPartyInfo(text, 50), x - 10, y + d + 1, colors.mutedInk, d + 20, "center")
  end

  local function infoCard(self, accent, seatDraw, name, status, statusTint, kind, where, kindGlyph, player, target, destination, approach)
    local colors = self.colors
    self.v4SummaryWindow(self, MAP_X, 97, MAP_W, 113, accent)
    CIRC(13, 103, 46, colors.outline)
    CIRC(14, 104, 44, mix(colors.surface, accent, self.dark and 0.3 or 0.2))
    K.CIRCrows(14, 104, 44, 22, 44, mix(colors.surface, accent, self.dark and 0.42 or 0.32))
    R(21, 108, 5, 1, { 1, 1, 1, 0.6 })
    seatDraw(36, 126)
    local nameW = (player and target and target.x) and 112 or 160
    local a, b = self:splitPartyInfo(name, nameW)
    self:partyName(a, 66, 102, colors.ink, nameW)
    if b and #b > 0 then self:partyName(b, 66, 115, colors.ink, nameW) end
    self:v4Pill(status, 66, b and 131 or 120, statusTint, { maxW = 150 })
    compass(self, 186, 108, player, target, accent, approach)
    -- "marked on the map" note under the name, tied to the map above
    local my = b and 145 or 135
    ART({ ".ooo.", "o###o", "o#w#o", "o###o", ".o#o.", "..o.." }, 66, my + 2,
      { o = colors.outline, ["#"] = accent, w = WHITE })
    self:partyInfo(self:fitPartyInfo(destination or translate("MARKED ON MAP"), destination and target and 107 or 150), 74, my, colors.mutedInk)
    -- two fact tiles: what it is, where it is
    local function tile(x, w, label, value, glyph, tint)
      local fill = mix(colors.surface, tint, self.dark and 0.16 or 0.1)
      if cg(self) then CH(x, 158, w, 46, 3, mix(fill, colors.outline, 0.3)); CH(x + 1, 159, w - 2, 44, 2, fill)
      else RR(x, 158, w, 46, 4, mix(fill, colors.outline, 0.3)); RR(x + 1, 159, w - 2, 44, 3, fill) end
      R(x + 4, 159, w - 8, 2, tint)
      self:partyInfo(self:fitPartyInfo(translate(label), w - 10), x, 162, colors.mutedInk, w, "center")
      local a, b2 = self:splitPartyInfo(translate(value), w - 22)
      local gw = glyph and 10 or 0
      local lines = (b2 and #b2 > 0) and { a, b2 } or { a }
      local top = #lines == 2 and 174 or 180
      for i, line in ipairs(lines) do
        local lw = self:partyInfoWidth(line) + (i == 1 and gw or 0)
        local lx = x + floor((w - lw) / 2)
        if i == 1 and glyph then glyph(lx, top + 3); lx = lx + gw end
        self:partyInfo(line, lx, top + (i - 1) * 11, colors.ink)
      end
    end
    tile(13, 104, "KIND", kind, kindGlyph, accent)
    tile(123, 104, "WHERE", where, function(x, y)
      ART({ ".ooo.", "o###o", "o#w#o", "o###o", ".o#o.", "..o.." }, x, y - 1,
        { o = colors.outline, ["#"] = hex("e05848"), w = WHITE })
    end, hex("4888e0"))
  end

  ---------------------------------------------------------------------------
  -- Explorer page
  ---------------------------------------------------------------------------
  local sections = { "wild", "trainers", "items" }
  local symbols = { "party", "trainer", "bag" }
  local function enabled(model, i)
    if i == 1 then return model.guideEnabled ~= false end
    return model.areaEnabled ~= false
  end
  local function palette(self, i)
    local accent = self.dark and ({ "64dfaa", "80caff", "ffac86" })[i]
      or ({ "20795c", "386cba", "b24830" })[i]
    local soft = self.dark and ({ "224a4c", "223e65", "583c41" })[i]
      or ({ "d5f4dd", "dcefff", "ffe4cc" })[i]
    return hex(accent), hex(soft)
  end
  local function label(self, text, x, y, w, h, color)
    self:withoutShadow(self.partyInfoCentered, self, self:fitPartyInfo(text, w), x,y,w,h,color,0)
  end
  local tripY,tripW,choiceH=MAP_BOTTOM+5,74,28
  local function tripX(i) return 5+(i-1)*78 end
  local function choiceTop(row) return MAP_BOTTOM-4-#row.choices*choiceH end
  local function fleeing(t) return t.encounters=="flee" or t.encounters=="both" end
  local function panelTop(bottom) return bottom-114 end
  local function optionBox(j,top)
    if j==5 then return 12,top+84,216 end
    return j%2==1 and 12 or 123,top+(j<3 and 24 or 54),105
  end
  function H:encounterHit(t,x,y,bottom)
    local top=panelTop(bottom)
    if y<top or y>=bottom or x<6 or x>=234 then return end
    for i=1,fleeing(t) and 5 or 4 do
      local bx,by,w=optionBox(i,top)
      if x>=bx and x<bx+w and y>=by and y<by+24 then return i end
    end
    return 0
  end
  function H:encounterPanel(t,bottom)
    local top=panelTop(bottom)
    local accent,soft=palette(self,3)
    self:v4Window(6,top,228,bottom-top,{shadow=false})
    label(self,translate("ENCOUNTERS"),12,top,216,24,accent)
    for i,option in ipairs(t.controls[3].choices) do
      local x,y,w=optionBox(i,top)
      local current=t.encounters==option[2]
      local pressed=self:beginPress(x,y,w,24,not current)
      if current then
        local color=hex("b24830")
        self:v4Key(x,y,w,24,{cap=color,lip=mix(color,self.colors.outline,.4),hi=mix(color,WHITE,.3)})
      else self:v4Key(x,y,w,24) end
      label(self,translate(option[1]),x+4,y,w-8,21,current and WHITE or self.colors.ink)
      self:endPress(pressed)
    end
    local x,y,w=optionBox(5,top)
    if not fleeing(t) then
      label(self,translate("REPELS COME FROM YOUR BAG"),x,y,w,24,self.colors.mutedInk)
      return
    end
    local pressed=self:beginPress(x,y,w,24,true)
    local caption=self:fitPartyInfo(translate("STOP IF UNCAUGHT"),w-25)
    local tw=K.infoInkWidth(self,caption)
    local left=x+floor((w-tw-17)/2)
    RR(x,y,w,24,4,soft)
    RR(left,y+6,11,11,2,accent)
    RR(left+1,y+7,9,9,1,self.tok.paper)
    if t.stopUncaught then
      for i=0,2 do R(left+2+i,y+10+i,2,2,accent) end
      for i=1,4 do R(left+4+i,y+12-i,2,2,accent) end
    end
    self:withoutShadow(self.partyInfoCentered,self,caption,left+17,y,tw,24,self.colors.ink,0)
    self:endPress(pressed)
  end

  local function pickerX(i) return i==1 and 5 or 64 end
  function H:journeyHit(t,x,y)
    if t.menu==3 then
      local index=self:encounterHit(t,x,y,MAP_BOTTOM-4)
      if index then return 3,index end
    end
    for i,row in ipairs(t.controls) do
      local left=tripX(i)
      if x>=left and x<left+tripW and y>=tripY and y<tripY+36 then return i end
      if i<3 and t.menu==i and x>=pickerX(i) and x<pickerX(i)+112
          and y>=choiceTop(row) and y<MAP_BOTTOM-4 then
        return i,1+floor((y-choiceTop(row))/choiceH)
      end
    end
    if t.menu or y>=MAP_BOTTOM then return 0 end
  end

  local titles={"MODE","TEXT","WILD"}
  function H:transportJourney(route,G)
    self:v4Backdrop(1)
    local c=self.colors
    local accent=hex("e45b36")
    local a,b=route.start,route.finish
    RR(5,7,230,202,7,c.outline)
    RR(6,8,228,200,6,self.tok.paper)
    label(self,translate("JOHTO"),10,14,100,14,c.ink)
    label(self,translate("KANTO"),130,14,100,14,c.ink)
    local arrow=route.east and { "....o..",".....o.","ooooooo",".....o.","....o.." }
      or { "..o....",".o.....","ooooooo",".o.....","..o...." }
    ART(arrow,116,18,{o=c.ink})
    if route.image then
      local w,h=route.image:getDimensions()
      local k=min(220/w,118/h)
      local x,y=floor(120-w*k/2),floor(92-h*k/2)
      G.setColor(1,1,1,1)
      G.draw(route.image,x,y,0,k,k)
      if a and b then
        for i=0,20,route.ship and 20 or 1 do
          local t=i/20
          local px,py=floor(x+(a.x+(b.x-a.x)*t)*k),floor(y+(a.y+(b.y-a.y)*t)*k)
          local size=(i==0 or i==20) and 5 or 2
          CIRC(px-size,py-size,size*2,c.outline)
          CIRC(px-size+1,py-size+1,size*2-2,WHITE)
          if i==(route.ship and 0 or (route.stage-1)*10) then CIRC(px-4,py-4,8,accent) end
        end
      end
    end
    if route.ship then
      label(self,route.ship,12,151,216,15,c.ink)
      R(34,169,172,5,c.outline)
      R(35,170,170,3,WHITE)
      local fill=floor(170*route.progress)
      R(route.east and 35 or 205-fill,170,fill,3,accent)
    else
      R(34,166,172,3,c.outline)
      for i=1,3 do
        local x=34+(route.east and i-1 or 3-i)*86
        CIRC(x-6,161,12,c.outline)
        CIRC(x-5,162,10,i<=route.stage and accent or WHITE)
      end
    end
    label(self,route.east and route.from or route.to,9,180,108,20,c.ink)
    label(self,route.east and route.to or route.from,123,180,108,20,c.ink)
  end

  function H:journeyTray(t)
    local c,paper=self.colors,self.tok.paper
    local frame=cg(self) and CH or RR
    for i,row in ipairs(t.controls) do
      local x,y=tripX(i),tripY
      local open=t.menu==i
      local value=i==1 and t.mode or i==2 and t.textSpeed or t.encounters
      local accent,soft=palette(self,i)
      local top=choiceTop(row)
      local px=pickerX(i)
      if open and i==3 then self:encounterPanel(t,MAP_BOTTOM-4)
      elseif open then
        frame(px,top-2,112,#row.choices*choiceH+4,5,c.outline)
        frame(px+1,top-1,110,#row.choices*choiceH+2,4,paper)
      end
      local selected
      for j,option in ipairs(row.choices) do
        local current=option[2]==value
        if current then selected=option[1] end
        if open and i<3 then
          local ty=top+(j-1)*choiceH
          local pressed=self:beginPress(px,ty,112,choiceH,not current)
          if current then frame(px+3,ty+1,106,choiceH-2,3,soft) end
          label(self,translate(option[1]),px+5,ty,102,choiceH,current and accent or c.ink)
          self:endPress(pressed)
        end
      end
      local pressed=self:beginPress(x,y,tripW,36,true)
      frame(x,y,tripW,36,5,c.outline)
      frame(x+1,y+1,tripW-2,33,4,open and soft or paper)
      local title=self:fitPartyInfo(translate(titles[i]),tripW-20)
      local tw=K.infoInkWidth(self,title)
      local left=x+floor((tripW-tw-14)/2)
      self:withoutShadow(self.partyInfoCentered,self,title,left,y+3,tw,14,accent,0)
      label(self,translate(selected or row.choices[1][1]),x+4,y+17,tripW-8,14,c.ink)
      local cx=left+tw+9
      for k=0,3 do
        local cy=y+(open and 11-k or 8+k)
        R(cx-k,cy,2,2,accent); R(cx+k,cy,2,2,accent)
      end
      self:endPress(pressed)
    end
  end
  local function tray(self, model)
    local full, c, paper = model.mapFull, self.colors, self.tok.paper
    local top = full and MAP_BOTTOM or TAB_Y-5
    local y, h = top+5, full and 36 or TAB_H
    local rail = hex(self.dark and "102638" or cg(self) and "273b50" or "285658")
    R(0,top,240,216-top,rail)
    R(0,top,240,1,c.outline)
    R(0,top+1,240,1,mix(rail,WHITE,.22))
    if full and model.walk then
      local opts=model.walk.options
      local controls=model.walk.trip or opts and opts.open and opts
      if controls then return self:journeyTray(controls) end
    end
    if not full then R(0,y+h,240,216-y-h,paper) end
    local counts = { model.wildText, model.trainersText, model.itemsText }
    for i,view in ipairs(sections) do
      local x,w = tabRect(i)
      local on = not full and view == model.view
      local active = enabled(model,i)
      local pressed = self:beginPress(x,y,w,h,active and not on)
      local accent,soft = palette(self,i)
      local frame = cg(self) and CH or RR
      frame(x,y,w,h+1,4,c.outline)
      frame(x+1,y+1,w-2,h-2,3,(full or on) and paper or self.tok.paper2)
      local name = translate(view:upper())
      local count = active and tostring(counts[i] or "") or ""
      if full then
        frame(x+3,y+3,28,30,3,active and soft or self.tok.paper2)
        self:v4Icon(symbols[i],x+5,y+6,not active)
        local done,total = count:match("(%d+)%s*/%s*(%d+)")
        local meter = total and tonumber(total)>0
        local ty = y + (count=="" and 12 or meter and 3 or 6)
        label(self,name,x+32,ty,40,12,active and c.ink or c.mutedInk)
        if count~="" then label(self,count,x+32,ty+12,40,11,accent) end
        if meter then
          local fill = min(32,floor(32*tonumber(done)/tonumber(total)+.5))
          R(x+36,y+28,32,3,mix(paper,accent,.24))
          if fill>0 then R(x+36,y+28,fill,3,accent) end
        end
      else
        if on then R(x+1,y+17,w-2,8,paper) end
        local value = count~="" and name.." "..count or name
        if self:partyInfoWidth(value)>w-6 then value=name end
        label(self,value,x+3,y,w-6,h,on and accent or active and c.ink or c.mutedInk)
      end
      self:endPress(pressed)
    end
  end

  local function rowRect(model,i)
    local wild = model.view=="wild"
    local w = wild and 60 or model.view=="items" and #model.rows==1 and 152 or 80
    local count = min(#model.rows,wild and 4 or 3)
    local top = (wild or model.pages>1 or model.itemProgress and model.view=="items"
      and (model.itemProgress.optional or 0)>0) and 157 or 144
    return (240-count*w)/2+(i-1)*w, top, w, 216-top
  end
  local function entry(self,model,row,i)
    local x,y,w,h = rowRect(model,i)
    local c, kind = self.colors, model.view
    local wild, trainers = kind=="wild", kind=="trainers"
    local accent, soft = palette(self,wild and 1 or trainers and 2 or 3)
    local cx = x+w/2
    if i>1 then R(x,y+1,1,h-7,self.tok.line) end
    local pressed = self:beginPress(x+1,y,w-2,h-2,true)
    CIRC(cx-15,y,30,soft)
    if wild then
      if model.drawPokemon then model.drawPokemon(row,cx-14,y+1,28,not row.caught and not row.gift) end
      if row.caught then self:v4MiniBall(cx+10,y+1,"ok") end
      label(self,row.isEgg and translate("EGG") or row.name or "???",x+2,y+30,w-4,12,c.ink)
      local best = row.best or {}
      if row.gift or best.blocked then
        local key = not row.gift and "TOOL" or row.trade and "TRADE" or row.loan and "LOAN"
          or (row.cost or row.coinCost) and "OFFER" or "GIFT"
        label(self,translate(key),x+2,y+42,w-4,13,accent)
      elseif model.encounterDetails~=false and best.minLevel then
        local odds = tostring(best.chance or 0).."%"
        local b = self:partyInfoWidth(odds)
        local level = self:fitPartyInfo(self:levelText(best.minLevel,best.maxLevel),max(4,w-b-8))
        local a = self:partyInfoWidth(level)
        local left = floor(cx-(a+b+4)/2+.5)
        label(self,level,left,y+42,a,13,c.mutedInk)
        label(self,odds,left+a+4,y+42,b,13,best.current==false and c.mutedInk or accent)
      end
    else
      if trainers or row.wonderGift and not row.itemId then
        if model.drawActor then model.drawActor(row,cx,y+15,1.5,false,24) end
      else
        self:v4ItemInSeat({icon=row.kind=="hidden" and "item" or row.icon or "item",
          itemSprite=row.itemSprite,label=row.displayLabel or row.label},cx,y+15,24,c.amberLight)
      end
      local name = row.kind=="hidden" and not row.done and translate("HIDDEN") or row.displayLabel or row.label or ""
      label(self,name,x+3,y+30,w-6,13,c.ink)
      if row.done and not row.rematch then accent,soft=palette(self,1) end
      local top = y+(y==144 and 49 or 43)
      RR(cx-33,top,66,13,4,soft)
      label(self,translate(statusOf(row,kind)),cx-31,top,62,13,accent)
    end
    self:endPress(pressed)
  end

  local baseExplorer = H.explorer
  function H:explorer(model)
    if not OWN then return baseExplorer(self, model) end
    local view = model.view
    self:explorerMap(model)
    if not model.mapFull and model.selected and self:v4ExplorerDetail(model, model.selected, view) then
      if model.canPickUp then
        local pressed = self:beginPress(13,158,104,46,true)
        self:v4Key(13,158,104,46)
        self:partyInfoCentered(self:fitPartyInfo(translate(model.selected.stepGift and "WALK" or model.selected.dsGift and "GO TALK" or "GO PICK UP"), 92), 19,159,92,44,self.colors.green)
        self:endPress(pressed)
      end
      if model.selectedMarker and not model.selected.remote and not model.overview.disabled
          and not model.overview.cave and view~="wild" then
        local pressed = self:beginPress(123,158,104,46,true)
        self:v4Key(123,158,104,46)
        self:v4Icon("map",163,162)
        label(self,translate("MAP"),125,187,100,13,self.colors.ink)
        self:endPress(pressed)
      end
      return
    end
    tray(self,model)
    if model.mapFull then return end
    if view == "wild" then scopeSwitch(self, model) end
    if view=="items" and model.itemProgress and (model.itemProgress.optional or 0)>0 then
      local v = model.itemProgress
      local bonus = ui.format and ui.format("%d/%d BONUS",v.bonusDone,v.optional)
        or v.bonusDone.."/"..v.optional.." "..translate("BONUS")
      label(self,bonus,12,STRIP_Y,130,STRIP_H,self.colors.mutedInk)
    end
    if model.pages>1 then self:v4PageKeys(228,139,model.page,model.pages) end
    if not model.rows or #model.rows==0 then
      local text = view=="wild" and (model.emptyHint or (model.wildScope=="ROUTE"
        and "NO WILD ENCOUNTERS" or "NOTHING HERE NOW")) or "NOTHING HERE"
      label(self,translate(text),7,157,226,54,self.colors.mutedInk)
      return
    end
    for i,row in ipairs(model.rows) do entry(self,model,row,i) end
  end

  -- Returns true when a detail view was drawn.
  function H:v4ExplorerDetail(model, selected, view)
    local colors = self.colors
    if view == "wild" then
      wildDetail(self, model, selected)
      return true
    elseif view == "fruit" then
      local status = selected.status or (selected.picked and "PICKED TODAY" or "READY TO PICK")
      infoCard(self, colors.green, function(cx, cy)
        if selected.apricorn and model.drawActor and model.drawActor(selected,cx,cy,1.5,false,36) then return end
        self:fruitIcon(cx - 8, cy - 8, 2, selected.picked)
      end, selected.label or "", status, status=="READY TO PICK" and colors.hp or colors.silverDark,
        selected.apricorn and "APRICORN TREE" or "BERRY TREE", "REGROWS DAILY", nil, model.player, selected,
        selected.apricorn and translate("REGROWS DAILY") or nil)
      return true
    elseif view == "items" then
      local status = model.pickupSteps==false and (model.pickupReason or "PATH BLOCKED") or statusOf(selected, "items")
      local kind = selected.needsItemName and "NPC TRADE" or selected.gift and "NPC GIFT" or selected.kind == "hidden" and "HIDDEN" or "VISIBLE"
      infoCard(self, hex("e8a030"), function(cx, cy)
        if selected.wonderGift and not selected.itemId and model.drawActor then
          model.drawActor(selected,cx,cy,2,false,40)
          return
        end
        self:v4ItemInSeat({ icon = selected.kind == "hidden" and "item" or selected.icon or "item",
          itemSprite = selected.itemSprite, label = selected.displayLabel or selected.label }, cx, cy, 42, colors.amberLight)
      end, selected.displayLabel or selected.label or "", status, statusColor(self, status), kind,
        (selected.location and selected.location ~= "MARKED ON MAP") and selected.location or "ON THIS MAP",
        selected.kind == "hidden" and function(x, y)
          ART(HIDDEN_G, x, y, { ["#"] = colors.green })
        end or function(x, y)
          ART({ ".ooo.", "o.#.o", "o###o", "o.#.o", ".ooo." }, x, y, { o = colors.outline, ["#"] = hex("4888e0") })
        end, model.player, selected.remote and model.selectedMarker or not selected.remote and selected,
        selected.stepGift and translate("STORY EVENT") or selected.giver or selected.remote and selected.location or not selected.done and selected.needsItemName
          and string.format(translate("BRING %s"),selected.needsItemName), model.pickupSteps)
      if selected.remote and not model.overview.disabled and not selected.outsideMap and selected.x ~= nil and selected.y ~= nil then
        local pressed = self:beginPress(123, 158, 104, 46, true)
        self:v4Key(123, 158, 104, 46)
        local label = self:fitPartyInfo(translate(selected.indoor and "SHOW INSIDE" or "MAP"), 92)
        self:partyInfoCentered(label, 129, 159, 92, 44, cg(self) and self.tok.acc.M or colors.green)
        self:endPress(pressed)
      end
      return true
    elseif view == "trainers" then
      local status = statusOf(selected, "trainers")
      local where = selected.missed and "UNAVAILABLE" or selected.status == "LATER" and "STORY EVENT"
        or selected.location or "ON THIS MAP"
      infoCard(self, hex("e05848"), function(cx, cy)
        if model.drawActor then model.drawActor(selected, cx, cy, 2, false, 40) end
      end, selected.label or "", status, statusColor(self, status), "TRAINER", where, function(x, y)
        ART({ ".ooo.", "o###o", ".ooo.", "o###o", "o###o" }, x, y - 1, { o = colors.outline, ["#"] = hex("e05848") })
      end, model.player, not selected.offDeck and selected, selected.offDeck and translate("OTHER FLOOR"))
      return true
    end

    return false
  end

  local baseHit = H.explorerHit
  function H:explorerHit(x, y, model)
    if not OWN then return baseHit(self, x, y, model) end
    x, y = x * 1.5, y * 1.5
    if (model.mapFull or not model.selected) and y >= (model.mapFull and MAP_BOTTOM or TAB_Y) and y < (model.mapFull and 216 or TAB_Y+TAB_H) then
      for i,view in ipairs(sections) do
        local tx,tw=tabRect(i)
        local ty=model.mapFull and MAP_BOTTOM+5 or TAB_Y
        if x>=tx and x<tx+tw and y>=ty and y<ty+(model.mapFull and 36 or TAB_H)
            and enabled(model,i) and (model.mapFull or model.view~=view) then return view end
      end
      return nil
    end
    local mx,my,mw,mh=mapFrame(model)
    if y>=my+2 and y<my+mh-2 then
      if x>=212 and x<235 and y>=28 and y<51 and (not model.mapFull or model.walk and model.walk.focus) then
        return "recenter"
      end
      local top=model.placeY or 29
      if y>=top and y<top+18 and x>=(model.placeX or 5) and x<(model.placeRight or 0) then return "label" end
      if model.overview.disabled then return nil end
      local focus=focusOf(model)
      local layout=model.walkLayout or layoutOf(model)
      local marker=self:mapMarkerAt(x,y,model.overview,{x=mx,y=my,w=mw,h=mh},{
        paintedLayout=layout,player=model.player,focus=focus,markers=model.markers,full=true,walking=model.mapFull,cellSize=cellSize(model)})
      if model.mapFull and marker then
        local m=model.markers[marker]
        if m.kind=="person" or m.border then
          -- The enlarged NPC radius must not swallow a neighboring sign.
          local read=model.readTile and model.readTile(model,x,y)
          if read and (read.x~=m.x or read.y~=m.y) then return nil end
          return "person",marker
        end
        if m.kind=="warp" or m.kind=="cannon" or m.kind=="sign" or m.source and m.source.storyTrainer then return nil end
        -- At eight pixels per tile, the scan radius covers neighboring
        -- items. Keep the player tile for scanning and honor exact pickups.
        if layout and model.player and (m.kind=="item" or m.kind=="hidden" and m.scanned)
            and not m.found and (m.x~=model.player.x or m.y~=model.player.y)
            and floor((x-layout.left)/layout.tileSize)==m.x
            and floor((y-layout.top)/layout.tileSize)==m.y then return "marker",marker end
      end
      if layout and model.player and model.canScan and focus==model.player then
        local scan=model.scanButton
        if scan and x>=scan.x and x<scan.x+scan.w and y>=scan.y and y<scan.y+11 then
          return "player_scan"
        end
        local px,py=markerPoint(layout,model.player)
        -- Use the avatar drag target on compact DS grids. The wider
        -- scanner circle would consume a one-step walk to a switch.
        local radius=model.mapFull and model.scanRadius and math.min(12,math.max(6,layout.tileSize/2)) or 12
        if (x-px)^2+(y-py)^2<=radius^2 and not (model.readTile and model.readTile(model,x,y)) then
          return "player_scan"
        end
      end
      if marker and model.markers[marker].kind~="warp" then return "marker",marker end
      if not model.mapFull then return "map_toggle" end
      return nil
    end
    if model.mapFull then return nil end
    if model.selected then
      if model.canPickUp and x>=13 and x<117 and y>=158 and y<204 then return "pickup" end
      if model.selectedMarker and not model.selected.remote and not model.overview.disabled and not model.overview.cave
          and (model.view=="trainers" or model.view=="items" or model.view=="fruit")
          and x>=123 and x<227 and y>=158 and y<204 then return "show_target" end
      if not model.overview.disabled and model.view == "items" and model.selected.remote and not model.selected.outsideMap
          and model.selected.x ~= nil and model.selected.y ~= nil
          and x >= 123 and x < 227 and y >= 158 and y < 204 then return "locate" end
      if model.view == "wild" and (model.detailPages or 1) > 1 and y >= 103 and y < 123 then
        local px, rx = pagerRects(226, 105)
        if x >= px - 2 and x < px + PAGER_KEY + 2 then return "detail_prev" end
        if x >= rx - 2 and x < rx + PAGER_KEY + 2 then return "detail_next" end
      end
      return nil
    end
    if (model.view=="wild" or model.pages>1) and y >= STRIP_Y - 2 and y < STRIP_Y + STRIP_H + 1 then
      if model.view == "wild" and x >= MAP_X + 5 and x < MAP_X + 83 then
        local route = x >= MAP_X + 45
        if route ~= (model.wildScope == "ROUTE") then return route and "wild_route" or "wild_here" end
        return nil
      end
      if model.pages > 1 then
        local px, rx = pagerRects(MAP_X + MAP_W - 5, STRIP_Y - 1)
        if x >= px - 2 and x < px + PAGER_KEY + 2 then return "prev" end
        if x >= rx - 2 and x < rx + PAGER_KEY + 2 then return "next" end
      end
      return nil
    end
    for index in ipairs(model.rows or {}) do
      local sx,sy,sw,sh=rowRect(model,index)
      if x>=sx+1 and x<sx+sw-1 and y>=sy and y<sy+sh-2 then return "row",index end
    end
  end

  function H:explorerRadar(model)
    local G, colors = ui.graphics, self.colors
    local pressed = self:beginPress(7, 32, 226, 178)
    local tok = self.tok
    local lcdBg = cg(self) and (self.dark and hex("7fa8b8") or hex("a8d0dc")) or (self.dark and hex("8aa878") or hex("b0d098"))
    local lcdOn = cg(self) and hex("16303c") or hex("203820")
    local lcdOff = mix(lcdBg, lcdOn, 0.16)
    -- device body
    if cg(self) then CH(7, 32, 226, 178, 8, colors.outline); CH(8, 33, 224, 176, 7, self.dark and hex("2a3440") or hex("5a6878"))
    else RR(7, 32, 226, 178, 8, colors.outline); RR(8, 33, 224, 176, 7, self.dark and hex("3a4250") or hex("68707c"))
      R(14, 34, 212, 1, { 1, 1, 1, 0.25 }) end
    -- LCD
    local lx, ly, lw, lh = 16, 40, 208, 132
    RR(lx - 1, ly - 1, lw + 2, lh + 2, 3, colors.outline)
    RR(lx, ly, lw, lh, 2, lcdBg)
    for x = lx + 8, lx + lw - 2, 8 do R(x, ly + 2, 1, lh - 4, lcdOff) end
    for y = ly + 6, ly + lh - 2, 8 do R(lx + 2, y, lw - 4, 1, lcdOff) end
    local cx, cy = 120, 106
    local progress = max(0, min(1, model.progress or 0))
    -- Game path [Gen 3 vs Gen 1/2]: scanner radius and grid aspect mirror different native scan reach; keep drawing aligned with hit/proof geometry.
    local step = model.reach and floor(56/model.reach) or model.gen3 and 9 or 11
    local radius = floor((model.reach and math.ceil(step*model.reach*math.sqrt(2)) or model.gen3 and 78 or 70) * progress)
    G.setScissor(lx + 1, ly + 1, lw - 2, lh - 2)
    -- concentric rings
    for r = 20, 80, 20 do
      local d = r * 2
      RING(cx - r, cy - r, d, 1, lcdOff)
    end
    if radius > 0 and not model.ready then RING(cx - radius, cy - radius, radius * 2, 1, lcdOn) end
    -- rotating sweep once ready
    local t = self:clock()
    if model.ready and self.motionEnabled ~= false then
      local a = (t * 1.6) % (2 * math.pi)
      for k = 0, 9 do
        local aa = a - k * 0.035
        for s = 6, 82, 2 do
          local px, py = floor(cx + math.cos(aa) * s + 0.5), floor(cy + math.sin(aa) * s + 0.5)
          if k == 0 then P(px, py, lcdOn) elseif k < 4 then P(px, py, mix(lcdBg, lcdOn, 0.45)) else
            if s % 4 == 0 then P(px, py, mix(lcdBg, lcdOn, 0.25)) end end
        end
      end
      self:wantAmbient(0.4, 1 / 15)
    end
    for i, signal in ipairs(model.signals or {}) do
      local reachX, reachY = model.reach or 7, model.reach or model.gen3 and 5 or 4
      local sx = cx + max(-reachX, min(reachX, signal.dx or 0)) * step
      local sy = cy + max(-reachY, min(reachY, signal.dy or 0)) * step
      -- Keep the first tile outside the nine-pixel player glyph. Use
      -- the same scale on both axes to preserve diagonal directions.
      if model.reach then
        local dx,dy=signal.dx,signal.dy
        local extent=max(math.abs(dx),math.abs(dy))
        if extent>0 then
          local scale=2+10/extent
          sx,sy=cx+floor(dx*scale+.5),cy+floor(dy*scale+.5)
        else
          RING(cx-8,cy-8,16,2,lcdOn)
        end
      end
      local distance = math.sqrt((sx - cx) ^ 2 + (sy - cy) ^ 2)
      if distance <= radius or model.ready then
        local blink = model.ready and floor(t / 0.35 + i) % 2 == 0
        R(sx - 4, sy - 4, 9, 9, lcdOn)
        R(sx - 3, sy - 3, 7, 7, blink and lcdOn or lcdBg)
        R(sx - 1, sy - 1, 3, 3, lcdOn)
      end
    end
    G.setScissor()
    -- you
    R(cx - 4, cy - 4, 9, 9, lcdOn); R(cx - 2, cy - 2, 5, 5, lcdBg); P(cx, cy, lcdOn)
    -- LCD captions
    self:withoutShadow(function()
      self:partyInfo(self:fitPartyType(model.route or translate("UNKNOWN AREA"), 120), lx + 4, ly + 2, lcdOn)
      local state = translate(model.ready and "SCAN COMPLETE" or "SCANNING")
      self:partyInfo(state, lx + lw - 4 - self:partyInfoWidth(state), ly + 2, lcdOn)
    end)
    -- LCD readout: how many signals, as the Pokétch dowsing app shows it
    local count = #(model.signals or {})
    self:withoutShadow(function()
      local bx, by = lx + 5, ly + lh - 14
      R(bx, by + 2, 9, 9, lcdOn); R(bx + 1, by + 3, 7, 7, lcdBg); R(bx + 3, by + 5, 3, 3, lcdOn)
      local status = not model.ready and translate("SEARCHING...")
        or count == 0 and translate("NO SIGNAL") or ("× " .. count)
      self:partyInfo(self:fitPartyInfo(status, 150), bx + 13, by, lcdOn)
    end)
    -- the whole device rescans; the key under the screen says so
    local key = K.rampOf(cg(self) and tok.acc.M or hex("3ea04c"))
    local kx, ky, kw, kh = 50, 178, 140, 26
    local off = self:v4Button(kx, ky, kw, kh, key, { radius = 6, lip = 3, chamfer = 5 })
    local label = self:fitPartyInfo(translate("TAP TO SCAN AGAIN"), kw - 30)
    local tw = self:partyInfoWidth(label)
    local gx = kx + floor((kw - tw - 14) / 2)
    RING(gx, ky + 6 + off, 10, 1, WHITE); P(gx + 4, ky + 10 + off, WHITE); P(gx + 5, ky + 10 + off, WHITE)
    R(gx + 5, ky + 7 + off, 1, 4, WHITE)
    self:partyInfo(label, gx + 14, ky + 6 + off, WHITE)
    if not model.ready then self:wantAmbient(0.3, 1 / 20) end
    self:endPress(pressed)
  end
end
