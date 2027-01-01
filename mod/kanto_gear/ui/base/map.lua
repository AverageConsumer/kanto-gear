return function(H, ui, draw)
  local border, box, clipped, color =
    draw.border, draw.box, draw.clipped, draw.color
  local fontWidth = draw.fontWidth
  local partyInfoFont, partyTypeFont, translate =
    draw.partyInfoFont, draw.partyTypeFont, draw.translate
  local crystalEdge,crystalFace,crystalGlow={.03,.12,.35,1},{.12,.47,1,1},{.48,1,1,1}
  local stoneEdge,stoneFace,stoneLight={.30,.24,.21,1},{.59,.48,.39,1},{.76,.66,.54,1}
  local mapRamps = {
    light = {
      [" "] = {
        { 0.72, 0.82, 0.75, 1 }, { 0.45, 0.66, 0.50, 1 },
        { 0.22, 0.45, 0.29, 1 }, { 0.10, 0.27, 0.18, 1 },
      },
      ["."] = {
        { 0.96, 0.86, 0.55, 1 }, { 0.88, 0.68, 0.29, 1 },
        { 0.68, 0.46, 0.17, 1 }, { 0.42, 0.29, 0.13, 1 },
      },
      ["~"] = {
        { 0.78, 0.92, 0.94, 1 }, { 0.45, 0.75, 0.84, 1 },
        { 0.22, 0.51, 0.70, 1 }, { 0.10, 0.29, 0.49, 1 },
      },
      ["+"] = {
        { 0.99, 0.94, 0.72, 1 }, { 0.98, 0.76, 0.30, 1 },
        { 0.79, 0.48, 0.10, 1 }, { 0.47, 0.27, 0.08, 1 },
      },
    },
    dark = {
      [" "] = {
        { 0.20, 0.33, 0.27, 1 }, { 0.12, 0.25, 0.19, 1 },
        { 0.065, 0.16, 0.12, 1 }, { 0.025, 0.08, 0.065, 1 },
      },
      ["."] = {
        { 0.55, 0.43, 0.20, 1 }, { 0.40, 0.30, 0.13, 1 },
        { 0.27, 0.19, 0.08, 1 }, { 0.15, 0.105, 0.05, 1 },
      },
      ["~"] = {
        { 0.25, 0.53, 0.64, 1 }, { 0.14, 0.39, 0.53, 1 },
        { 0.075, 0.27, 0.42, 1 }, { 0.035, 0.15, 0.27, 1 },
      },
      ["+"] = {
        { 0.66, 0.49, 0.18, 1 }, { 0.49, 0.34, 0.10, 1 },
        { 0.33, 0.21, 0.055, 1 }, { 0.19, 0.12, 0.035, 1 },
      },
    },
  }

  function H:mapColor(overview, x, y, density, shade)
    density = math.max(1, tonumber(density) or 1)
    local cellX = math.floor((x - 1) / density) + 1
    local cellY = math.floor((y - 1) / density) + 1
    local row = overview and overview.rows and overview.rows[cellY] or ""
    local ramps = mapRamps[self.dark and "dark" or "light"]
    local ramp = ramps[row:sub(cellX, cellX)] or ramps[" "]
    return ramp[math.max(1, math.min(4, (tonumber(shade) or 1) + 1))]
  end

  local function mapGrid(overview)
    if overview.tileDetailRows then
      return overview.tileDetailRows, overview.tileDetailWidth,
        overview.tileDetailHeight, 4
    end
    if overview.tileRows then
      return overview.tileRows, overview.tileWidth, overview.tileHeight, 2
    end
    return overview.rows or {}, overview.width or 0, overview.height or 0, 1
  end

  local function mapMarkerVisible(marker, visible)
    return not visible or visible[marker.kind] ~= false
  end

  local function mapTileSize(baseWidth, baseHeight, innerW, innerH, opts)
    if opts.cellSize then return opts.cellSize end
    if not opts.full then return 8 end
    local zoom = math.max(1, math.min(3, tonumber(opts.zoom) or 1))
    local fit = math.min(innerW / baseWidth, innerH / baseHeight)
    if zoom == 1 then return fit end
    local detail = math.max(12, fit * 1.5)
    -- Split the useful range evenly, while keeping overview markers readable.
    return zoom == 2 and math.max(6, math.sqrt(fit * detail)) or detail
  end

  local function explorerMapFocus(model)
    if model.walk and model.walk.focus then return model.walk.focus end
    if model.walk and model.walk.node then return model.player end
    local marker = model.selectedMarker
    return marker and (marker.kind == "trainer" or marker.kind == "fruit" or marker.gift)
      and marker or model.player
  end
  do
    local player, trainer = { x = 1, y = 2 },
      { kind = "trainer", x = 9, y = 8 }
    assert(explorerMapFocus({ player = player, selectedMarker = trainer })
        == trainer
      and explorerMapFocus({ player = player,
        selectedMarker = { kind = "item", x = 7, y = 6 } }) == player
      and explorerMapFocus({ player = player }) == player,
      "Explorer camera follows only a selected NPC")
  end

  local function mapLayout(overview, x, y, w, h, opts)
    if not overview or not overview.rows then return nil end
    local rows, width, height, density = mapGrid(overview)
    width, height = tonumber(width) or 0, tonumber(height) or 0
    if width < 1 or height < 1 then return nil end
    local innerX, innerY, innerW, innerH = x + 2, y + 2, w - 4, h - 4
    local baseWidth = math.max(1, tonumber(overview.width) or width / density)
    local baseHeight = math.max(1,
      tonumber(overview.height) or height / density)
    local tileSize = mapTileSize(baseWidth, baseHeight, innerW, innerH, opts)
    local room = overview.indoorLand and overview.drawLand and not opts.full
    if room and not opts.cellSize then tileSize = 10 end
    local scale = tileSize / density
    local focus = (overview.cave and opts.player) or opts.focus or opts.player or {}
    local focusX = (tonumber(focus.x) or (overview.width or 1) / 2) * density
      + density / 2
    local focusY = (tonumber(focus.y) or (overview.height or 1) / 2) * density
      + density / 2
    local neighbors = opts.cellSize and not overview.cave and overview.neighbors
    if neighbors then
      -- Project a pan into the nearest real map. Decorative border tiles
      -- never become a focus or a destination. Follow subcell motion across
      -- the seam without clamping the player to the old map's edge.
      local fx,fy = focusX/density,focusY/density
      local nearest,dx,dy
      local function consider(x,y,w,h)
        local cx = math.max(x, math.min(x+w,fx))
        local cy = math.max(y, math.min(y+h,fy))
        local d = (cx-fx)^2+(cy-fy)^2
        if not nearest or d<nearest then nearest,dx,dy = d,cx,cy end
      end
      consider(0,0,baseWidth,baseHeight)
      for _,n in ipairs(neighbors) do consider(n.x,n.y,n.w,n.h) end
      focusX,focusY = dx*density,dy*density
    end
    local bounds = room and opts.cellSize and overview.roomBounds
    if bounds and opts.player and ((opts.player.x or 0)>=bounds.width or (opts.player.y or 0)>=bounds.height) then
      bounds=nil
    end
    local function origin(start,span,extent,center,limit)
      if limit then
        local pixels = limit*tileSize
        if pixels <= span then return math.floor(start+(span-pixels)/2+.5) end
        return math.max(start+span-pixels,math.min(start,math.floor(start+span/2-center*scale+.5)))
      end
      local offset = math.floor(start+span/2-center*scale+.5)
      if neighbors or room then return offset end
      if extent*scale <= span then return math.floor(start+(span-extent*scale)/2+.5) end
      return math.max(start+span-extent*scale,math.min(start,offset))
    end
    local left = origin(innerX,innerW,width,focusX,bounds and bounds.width)
    local top = origin(innerY,innerH,height,focusY,bounds and bounds.height)
    if opts.walk and overview.extendLand then
      local lx,ly=overview.extendLand(left-innerX,top-innerY,innerW,innerH,tileSize,focusX/density,focusY/density)
      left,top=innerX+lx,innerY+ly
    end
    return { rows = rows, width = width, height = height, density = density,
      innerX = innerX, innerY = innerY, innerW = innerW, innerH = innerH,
      neighbors = neighbors, scale = scale, left = left, top = top, tileSize = density * scale }
  end

  local function mapMotionKey(layout, player)
    if not layout or not player or player.x == nil or player.y == nil then return nil end
    return table.concat({ tostring(player.mapId), layout.left, layout.top,
      math.floor(layout.left + player.x * layout.tileSize + 0.5),
      math.floor(layout.top + player.y * layout.tileSize + 0.5),
      player.facing or "down" }, ":")
  end

  -- Shared with skins so map drawing, marker hits and motion use one geometry.
  H.mapLayout, H.mapMotionKey = mapLayout, mapMotionKey

  function H:explorerMotionKey(model, player)
    local layout = mapLayout(model.overview, 7, model.mapFull and 72 or 53,
      226, model.mapFull and 138
        or model.view == "wild" and model.selected and 42 or 84, {
        player = player, focus = model.walk and model.walk.focus or model.selectedMarker
          and model.selectedMarker.kind == "trainer" and model.selectedMarker or player,
        full = model.mapFull, zoom = model.mapZoom,
      })
    return mapMotionKey(layout, player)
  end

  function H:homeMotionKey(model, player)
    local keys = {}
    for _, tile in ipairs(model.tiles or {}) do
      if tile.widget == "explorer" then
        local x, y, w, h = self:homeExplorerRect(model, tile)
        local key = mapMotionKey(mapLayout(model.overview,
          x, y, w, h, { player = player }), player)
        if key then keys[#keys + 1] = key end
      end
    end
    return #keys > 0 and "HOME:" .. table.concat(keys, "/") or nil
  end

  -- The camera can move without rebaking the terrain. Draw the remaining
  -- steps over that cached layer, below the player and inside its clip.
  local function trail(layout, walk, colors)
    local route = walk and (walk.aim or walk.preview or walk.trip or walk)
    if not route or not route.node then return end
    local step = route.node.next
    local size = layout.tileSize
    while step do
      local w = step.next and (size >= 9 and 4 or 3) or 8
      local x = math.floor(layout.left + (step.x + 0.5) * size - w/2 + 0.5)
      local y = math.floor(layout.top + (step.y + 0.5) * size - w/2 + 0.5)
      if step.next then
        box("fill", x, y, w, w, colors.outline)
        box("fill", x+1, y+1, w-2, w-2, colors.white)
      else
        box("fill", x+1, y, 6, 8, colors.outline)
        box("fill", x, y+1, 8, 6, colors.outline)
        box("fill", x+1, y+1, 6, 6, colors.greenLight)
        box("fill", x+3, y+3, 2, 2, colors.outline)
      end
      step = step.next
    end
  end

  local ledges = { ["^"] = { 0, 0 }, ["v"] = { 0, 1 }, ["<"] = { 0, 0, true }, [">"] = { 1, 0, true } }
  function H:mapDetail(rows, left, top, size, x, y, w, h)
    local dark = self.dark
    local grass = dark and { 0.16, 0.36, 0.17, 1 } or { 0.47, 0.72, 0.36, 1 }
    local tall = dark and { 0.11, 0.28, 0.13, 1 } or { 0.31, 0.58, 0.27, 1 }
    local counter = dark and { 0.33, 0.21, 0.10, 1 } or { 0.70, 0.47, 0.24, 1 }
    local edge = dark and { 0.13, 0.08, 0.04, 1 } or { 0.50, 0.33, 0.16, 1 }
    local thick = math.max(1, math.floor(size / 4))
    for row = math.max(1, math.floor((y - top) / size) + 1), math.min(#rows, math.ceil((y + h - top) / size)) do
      local line = rows[row]
      for column = math.max(1, math.floor((x - left) / size) + 1), math.min(#line, math.ceil((x + w - left) / size)) do
        local letter = line:sub(column, column)
        local tint = letter == "g" and grass or letter == "G" and tall or letter == "C" and counter
        local ledge = ledges[letter]
        if tint or ledge then
          local x1, y1 = math.floor(left + (column - 1) * size + 0.5), math.floor(top + (row - 1) * size + 0.5)
          local x2, y2 = math.floor(left + column * size + 0.5), math.floor(top + row * size + 0.5)
          if tint then
            box("fill", x1, y1, x2 - x1, y2 - y1, tint)
            if tint == grass and size >= 6 then
              box("fill", x1 + math.floor(size / 4), y1 + math.floor(size / 2), 1, 2, tall)
              box("fill", x1 + math.floor(size * 3 / 4), y1 + math.floor(size / 4), 1, 2, tall)
            end
          elseif ledge[3] then box("fill", ledge[1] == 1 and x2 - thick or x1, y1, thick, y2 - y1, edge)
          else box("fill", x1, ledge[2] == 1 and y2 - thick or y1, x2 - x1, thick, edge) end
        end
      end
    end
  end

  function H:mapOverview(overview, x, y, w, h, opts)
    opts = opts or {}
    local G, colors = ui.graphics, self.colors
    if overview and overview.disabled then
      self:panel(x, y, w, h, false)
      self:partyInfoCentered(self:fitPartyInfo(translate("LIVE MAP DISABLED"), w - 8), x + 4, y, w - 8, h, colors.mutedInk)
      return nil
    end
    local snapshot = opts.snapshot
    if snapshot then
      local layout = mapLayout(overview, x, y, w, h, opts)
      if not layout then return nil end
      local key = table.concat({ tostring(opts.cacheKey), overview.landRevision or 0, tostring(opts.mapInk), x, y, w, h,
        layout.left, layout.top, layout.tileSize, tostring(layout.neighbors) }, ":")
      -- A newly attached DS renderer starts at revision zero, just like
      -- a previous renderer that only had fallback tiles available.
      if not snapshot.canvas or snapshot.canvasKey ~= key or snapshot.landSource ~= overview.drawLand then
        if not snapshot.canvas or snapshot.canvas:getWidth() ~= w + 1
            or snapshot.canvas:getHeight() ~= h + 1 then
          if snapshot.canvas then snapshot.canvas:release() end
          if snapshot.terrain then snapshot.terrain:release(); snapshot.terrain = nil end
          -- Keep the panel's one-pixel shadow inside the cached viewport.
          -- The DS terrain pass uses a 1x depth canvas. Restoring a scissor
          -- across different canvas DPIs clips the first frame on Android.
          if overview.drawLand then
            snapshot.canvas = G.newCanvas(w + 1, h + 1, {dpiscale=1})
          else
            snapshot.canvas = G.newCanvas(w + 1, h + 1)
          end
          snapshot.canvas:setFilter("nearest", "nearest")
        end
        local previous = G.getCanvas()
        G.push("all")
        G.setCanvas(snapshot.canvas)
        G.origin(); G.setScissor(); G.setShader()
        G.setBlendMode("alpha"); G.clear(0, 0, 0, 0)
        local live = {}
        for k, v in pairs(opts) do if k ~= "snapshot" then live[k] = v end end
        -- Native maps can apply their own palette shader. Grade the resolved
        -- terrain once, before the actors and items enter the cached view.
        if opts.mapInk then
          -- At eight pixels per tile, nearest sampling drops three of
          -- every four source pixels. Resolve the visible terrain at 2x
          -- and average each 2x2 block before adding crisp live markers.
          local factor = layout.tileSize < 16 and 2 or 1
          if not snapshot.terrain or snapshot.terrain:getWidth() ~= w*factor then
            if snapshot.terrain then snapshot.terrain:release() end
            snapshot.terrain = G.newCanvas(w*factor, h*factor)
            snapshot.terrain:setFilter(factor==2 and "linear" or "nearest", "nearest")
          end
          live.terrain, live.terrainScale = snapshot.terrain, factor
        end
        -- Player motion must not rebake a stationary camera's terrain/NPC layer.
        live.drawPlayer = nil
        live.baking = true
        live.retainFrame = nil
        local ok, err = pcall(self.mapOverview, self, overview, 0, 0, w, h, live)
        G.setCanvas(previous)
        G.pop()
        if not ok then error(err) end
        snapshot.canvasKey, snapshot.landSource = key, overview.drawLand
      end
      G.push("all")
      if opts.retainFrame then
        G.setScissor(layout.innerX, layout.innerY, layout.innerW, layout.innerH)
      end
      G.setBlendMode("alpha", "premultiplied")
      color({ 1, 1, 1, 1 })
      G.draw(snapshot.canvas, x, y)
      local player = opts.player
      if opts.drawPlayer and player and player.x ~= nil and player.y ~= nil then
        G.setBlendMode("alpha")
        G.setScissor(layout.innerX, layout.innerY, layout.innerW, layout.innerH)
        trail(layout, opts.walk, colors)
        opts.drawPlayer(player,
          math.floor(layout.left + (player.x + 0.5) * layout.tileSize + 0.5),
          math.floor(layout.top + player.y * layout.tileSize + 0.5) + layout.tileSize,
          layout.tileSize)
      end
      if overview.cave then
        G.setScissor(layout.innerX, layout.innerY, layout.innerW, layout.innerH)
        overview.cave.shade(box, player, layout.left, layout.top, layout.tileSize,
          layout.innerX, layout.innerY, layout.innerW, layout.innerH)
      end
      G.pop()
      return layout
    end
    if not opts.retainFrame and not opts.borderless then self:panel(x, y, w, h, false) end
    local layout = mapLayout(overview, x, y, w, h, opts)
    if not layout then return nil end
    local rows, width, height, density = layout.rows, layout.width,
      layout.height, layout.density
    local innerX, innerY, innerW, innerH = layout.innerX, layout.innerY,
      layout.innerW, layout.innerH
    local scale, left, top = layout.scale, layout.left, layout.top
    local focus = opts.player or {}

    G.setScissor(innerX, innerY, innerW, innerH)
    if opts.terrain then
      G.push("all")
      G.setCanvas(opts.terrain)
      local factor = opts.terrainScale
      G.setScissor(innerX*factor,innerY*factor,innerW*factor,innerH*factor)
      G.scale(factor,factor)
      G.clear(0, 0, 0, 0)
    end
    box("fill", innerX, innerY, innerW, innerH,
      overview.indoorLand and overview.drawLand and { .095, .14, .18, 1 }
        or self:mapColor(overview, 1, 1, density, 1))
    if overview.drawTerrain then
      color({ 1, 1, 1, 1 })
      overview.drawTerrain(left, top, layout.tileSize, layout.neighbors and layout)
      if layout.neighbors then
        local size = layout.tileSize
        for i=#layout.neighbors,1,-1 do
          local n = layout.neighbors[i]
          local nx,ny = left+n.x*size,top+n.y*size
          if nx<innerX+innerW and ny<innerY+innerH and nx+n.w*size>innerX and ny+n.h*size>innerY then
            n.painted = false
            color({1,1,1,1})
            n:draw(nx,ny,size)
          end
        end
      end
    elseif opts.image then
      color({ 1, 1, 1, 1 })
      G.draw(opts.image, left, top, 0, scale, scale)
    else
      for rowIndex, row in ipairs(rows) do
        for column = 1, #row do
          box("fill", left + (column - 1) * scale,
            top + (rowIndex - 1) * scale, scale, scale,
            self:mapColor(overview, column, rowIndex, density,
              row:sub(column, column)))
        end
      end
    end

    if overview.detailRows and not overview.drawTerrain then
      self:mapDetail(overview.detailRows, left, top, layout.tileSize, innerX, innerY, innerW, innerH)
    end
    -- Native grass, counters and ledges cover the schematic fallback.
    if overview.drawLand then
      color({ 1, 1, 1, 1 })
      overview.drawLand(left, top, layout.tileSize, innerX, innerY, innerW, innerH)
    end

    if opts.terrain then
      G.pop()
      G.push("all")
      G.setShader(opts.mapInk)
      G.setBlendMode("alpha", "premultiplied")
      G.setColor(1, 1, 1, 1)
      local ratio = 1/opts.terrainScale
      G.draw(opts.terrain,0,0,0,ratio,ratio)
      G.pop()
    end

    local tileSize = layout.tileSize
    local function tile(marker)
      return math.floor(left + marker.x * tileSize + 0.5),
        math.floor(top + marker.y * tileSize + 0.5),
        math.floor(left + (marker.x + 0.5) * tileSize + 0.5),
        math.floor(top + (marker.y + 0.5) * tileSize + 0.5)
    end
    local function tileFrame(tx, ty, tint)
      box("fill", tx - 1, ty - 1, tileSize + 2, 1, tint)
      box("fill", tx - 1, ty + tileSize, tileSize + 2, 1, tint)
      box("fill", tx - 1, ty, 1, tileSize, tint)
      box("fill", tx + tileSize, ty, 1, tileSize, tint)
    end
    local markers = opts.markers or overview.markers or {}
    for index, marker in ipairs(markers) do
      local n = marker.neighbor
      if mapMarkerVisible(marker, opts.visible) and (not n or layout.neighbors and n.painted
          and left+(marker.x+0.5)*tileSize >= innerX-10 and left+(marker.x+0.5)*tileSize < innerX+innerW+10
          and top+(marker.y+0.5)*tileSize >= innerY-10 and top+(marker.y+0.5)*tileSize < innerY+innerH+10) then
        local mx, my, anchorX, anchorY = tile(marker)
        if opts.selected == marker or opts.selected == index then
          tileFrame(mx, my, marker.kind == "trainer" and colors.blueLight
            or colors.amberLight)
        end
        if marker.entrance or marker.kind=="warp" and opts.borderless and not marker.exit and not marker.escalator then
          -- Small door frame, distinct from a pickup even at eight pixels.
          local x,y=anchorX-4,anchorY-4
          box("fill",x,y,8,8,colors.outline)
          box("fill",x+1,y+1,6,6,colors.white)
          box("fill",x+2,y+2,4,5,colors.outline)
          box("fill",x+4,y+4,1,1,colors.white)
        elseif marker.kind=="filled" then
          local w,h=marker.width*tileSize,marker.depth*tileSize
          local top=my+tileSize-h
          box("fill",mx,top,w,h,stoneEdge)
          if w>=6 and h>=6 then
            box("fill",mx+1,top+1,w-2,h-2,stoneFace)
            box("fill",mx+2,top+1,w-4,1,stoneLight)
            box("fill",mx+1,top+2,1,h-5,stoneLight)
            box("fill",mx+2,top+h-3,2,1,stoneEdge)
            box("fill",mx+w-5,top+3,2,1,stoneLight)
          end
        elseif marker.iceRock then
          local u=math.max(1,math.floor(tileSize/4))
          local x,y=anchorX-5*u,anchorY-5*u
          box("fill",x,y+3*u,10*u,5*u,crystalEdge)
          box("fill",x+u,y+u,8*u,8*u,crystalEdge)
          box("fill",x+3*u,y,4*u,10*u,crystalEdge)
          box("fill",x+u,y+3*u,8*u,5*u,crystalFace)
          box("fill",x+2*u,y+2*u,6*u,5*u,crystalGlow)
          box("fill",x+3*u,y+u,4*u,8*u,crystalGlow)
          box("fill",x+2*u,y+4*u,2*u,2*u,colors.white)
          box("fill",x+4*u,y+2*u,u,2*u,colors.white)
        elseif marker.crystal then
          -- A floating crystal occupies one cell even on the upper ledge.
          local u=math.max(1,math.floor(tileSize/8))
          local x,y=anchorX-3*u,anchorY-4*u
          box("fill",x+2*u,y,2*u,8*u,crystalEdge)
          box("fill",x+u,y+u,4*u,6*u,crystalEdge)
          box("fill",x,y+2*u,6*u,4*u,crystalEdge)
          box("fill",x+u,y+2*u,4*u,4*u,crystalFace)
          box("fill",x+2*u,y+u,2*u,6*u,crystalFace)
          box("fill",x+2*u,y+u,u,3*u,crystalGlow)
          box("fill",x+u,y+3*u,u,2*u,crystalGlow)
        elseif marker.boulder then
          -- Solid actors are anchored at the lower left of their footprint.
          G.push()
          G.translate(mx,my+tileSize-marker.boulder.depth*tileSize)
          G.scale(marker.boulder.width*tileSize/24,marker.boulder.depth*tileSize/24)
          self:v4Icon("strength",0,0)
          G.pop()
        elseif marker.kind == "trainer" or marker.kind == "person" or marker.gift then
          if opts.drawTrainer then
            opts.drawTrainer(marker, anchorX, my + tileSize, tileSize)
          end
        elseif marker.kind=="fruit" and marker.source and marker.source.apricorn and opts.drawTrainer then
          opts.drawTrainer(marker,anchorX,my+tileSize,tileSize)
        elseif marker.kind == "fruit" then
          local unit = math.max(1, math.floor(tileSize / 9))
          self:fruitIcon(anchorX - math.floor(7 * unit / 2),
            anchorY - math.floor(9 * unit / 2), unit, marker.picked)
        elseif marker.kind == "hidden" then
          local tint = marker.found and colors.silverDark or colors.blueLight
          local shine = marker.found and colors.silver or colors.white
          if tileSize < 9 then
            box("fill", anchorX - 1, anchorY - 3, 3, 7, colors.outline)
            box("fill", anchorX - 3, anchorY - 1, 7, 3, colors.outline)
            box("fill", anchorX, anchorY - 2, 1, 5, tint)
            box("fill", anchorX - 2, anchorY, 5, 1, tint)
            box("fill", anchorX, anchorY, 1, 1, shine)
          else
            local unit = math.floor(tileSize / 9)
            box("fill", anchorX - unit - 1, anchorY - 3 * unit - 1,
              3 * unit + 2, 7 * unit + 2, colors.outline)
            box("fill", anchorX - 4 * unit - 1, anchorY - unit - 1,
              9 * unit + 2, 3 * unit + 2, colors.outline)
            box("fill", anchorX - unit, anchorY - 3 * unit,
              3 * unit, 7 * unit, tint)
            box("fill", anchorX - 4 * unit, anchorY - unit,
              9 * unit, 3 * unit, tint)
            box("fill", anchorX - unit, anchorY - unit,
              3 * unit, 3 * unit, shine)
          end
        elseif marker.kind == "item" then
          local tint = marker.found and colors.silverDark or colors.redLight
          local shine = marker.found and colors.silver or colors.white
          if tileSize < 7 then
            local ballX, ballY = anchorX - 2, my + tileSize - 5
            box("fill", ballX + 1, ballY, 3, 1, colors.outline)
            box("fill", ballX, ballY + 1, 5, 3, colors.outline)
            box("fill", ballX + 1, ballY + 4, 3, 1, colors.outline)
            box("fill", ballX + 1, ballY + 1, 3, 1, tint)
            box("fill", ballX + 1, ballY + 3, 3, 1, shine)
            box("fill", ballX + 2, ballY + 2, 1, 1, shine)
          else
            local unit = math.floor(tileSize / 7)
            local ballX = anchorX - math.floor(7 * unit / 2)
            local ballY = my + tileSize - 7 * unit
            box("fill", ballX + 2 * unit, ballY, 3 * unit, unit,
              colors.outline)
            box("fill", ballX + unit, ballY + unit, 5 * unit, unit,
              colors.outline)
            box("fill", ballX, ballY + 2 * unit, 7 * unit, 3 * unit,
              colors.outline)
            box("fill", ballX + unit, ballY + 5 * unit, 5 * unit, unit,
              colors.outline)
            box("fill", ballX + 2 * unit, ballY + 6 * unit, 3 * unit, unit,
              colors.outline)
            box("fill", ballX + 2 * unit, ballY + unit, 3 * unit, unit, tint)
            box("fill", ballX + unit, ballY + 2 * unit, 5 * unit, unit, tint)
            box("fill", ballX + unit, ballY + 4 * unit, 5 * unit, unit,
              shine)
            box("fill", ballX + 2 * unit, ballY + 5 * unit, 3 * unit, unit,
              shine)
            box("fill", ballX + 3 * unit, ballY + 3 * unit, unit, unit,
              shine)
          end
        elseif marker.kind=="cannon" then
          local dx=marker.dir=="right" and 1 or marker.dir=="left" and -1 or 0
          local dy=marker.dir=="down" and 1 or marker.dir=="up" and -1 or 0
          box("fill",anchorX-4,anchorY-4,9,9,colors.outline)
          for i=-2,2 do
            local width=i<0 and 1 or 2-i
            for j=-width,width do
              box("fill",anchorX+i*dx-j*dy,anchorY+i*dy+j*dx,1,1,colors.amberLight)
            end
          end
        elseif marker.kind=="sign" then
          box("fill",anchorX-1,anchorY,3,5,colors.outline)
          box("fill",anchorX-5,anchorY-4,11,7,colors.outline)
          box("fill",anchorX-4,anchorY-3,9,5,colors.amberLight)
          box("fill",anchorX-2,anchorY-1,5,1,colors.outline)
        elseif marker.escalator then
          box("fill", anchorX-4, anchorY-4, 8, 8, colors.outline)
          for j=0,2 do
            box("fill", anchorX-3+j*2, anchorY+1-j*2, 2, 2+j*2, colors.white)
          end
        elseif marker.kind == "warp" and not marker.exit then
          box("fill", mx, my, tileSize, tileSize, colors.outline)
          local inset = math.max(1, math.floor(tileSize / 4))
          local inner = math.max(1, tileSize - inset * 2)
          box("fill", mx + inset, my + inset, inner, inner, colors.blueLight)
        end
      end
    end

    if not opts.baking then trail(layout, opts.walk, colors) end
    if focus.x ~= nil and focus.y ~= nil then
      local _, py, anchorX = tile(focus)
      if opts.drawPlayer then
        opts.drawPlayer(focus, anchorX, py + tileSize, tileSize)
      end
    end
    if overview.cave and not opts.baking then
      overview.cave.shade(box, opts.player, left, top, tileSize, innerX, innerY, innerW, innerH)
    end
    G.setScissor()
    return layout
  end

  function H:mapMarkerAt(x, y, overview, frame, opts)
    local layout = opts and opts.paintedLayout or mapLayout(overview, frame.x, frame.y, frame.w, frame.h,
      opts or {})
    if not layout or x < layout.innerX or x >= layout.innerX + layout.innerW
        or y < layout.innerY or y >= layout.innerY + layout.innerH then
      return nil
    end
    local cave = overview.cave
    if cave and not cave.visible(layout, opts and opts.player, x, y) then return nil end
    local playerDistance
    if opts.walking and opts.player and opts.player.x and opts.player.y then
      local px=layout.left+(opts.player.x+.5)*layout.tileSize
      local py=layout.top+(opts.player.y+.5)*layout.tileSize
      playerDistance=(x-px)^2+(y-py)^2
    end
    -- A thumb may land just ahead of a walker or on the sprite's last
    -- displayed cell. Only use those cells if no visible marker was hit.
    local fallback, fallbackDistance
    local function stepHit(index, marker, cx, cy)
      if not cx or not cy or math.abs(cx-marker.x)+math.abs(cy-marker.y)~=1 then return end
      local px=layout.left+(cx+.5)*layout.tileSize
      local py=layout.top+(cy+.5)*layout.tileSize
      local d=(x-px)^2+(y-py)^2
      if d<=math.max(7,layout.tileSize*.55)^2 and (not fallbackDistance or d<fallbackDistance)
          and (not playerDistance or playerDistance>math.max(10,layout.tileSize*.65)^2 and d<playerDistance)
          and (not cave or cave.visible(layout,opts.player,px,py)) then
        fallback, fallbackDistance = index, d
      end
    end
    local best, distance
    for index, marker in ipairs((opts and opts.markers)
        or overview.markers or {}) do
      -- A neighboring sprite is a travel target. Only live local IDs
      -- may claim a conversation or an entry in the local item guide.
      if marker.kind~="filled" and not marker.neighbor and mapMarkerVisible(marker, opts and opts.visible) then
        local mx = layout.left + (marker.x + 0.5) * layout.tileSize
        local my = layout.top + (marker.y + 0.5) * layout.tileSize
        local d = (x - mx) ^ 2 + (y - my) ^ 2
        local radius = opts and opts.full and math.max(5, layout.tileSize * 0.6) or math.max(12, layout.tileSize)
        local person = opts and opts.walking and marker.kind=="person"
        if person and marker.crystal then
          radius=math.max(4,layout.tileSize*.55)
        elseif person and marker.boulder then
          local dx,dy=(x-layout.left)/layout.tileSize-marker.x,(y-layout.top)/layout.tileSize-marker.y
          if dx>=0 and dx<marker.boulder.width and dy>=(1-marker.boulder.depth) and dy<1 then return index end
          radius=nil
        elseif person and not marker.partner then radius = math.max(11, layout.tileSize*.8) end
        if mx>=layout.innerX and mx<layout.innerX+layout.innerW
            and my>=layout.innerY and my<layout.innerY+layout.innerH
            and (not cave or cave.visible(layout, opts and opts.player, mx, my)) then
          if radius and d <= radius ^ 2 and (not distance or d < distance or d==distance and marker.entrance)
              and (not person or not playerDistance or d < playerDistance) then
            best, distance = index, d
          elseif person and not best then
            local npc, previous = marker.npc, marker.previous
            if npc and npc.moving then stepHit(index,marker,npc.targetX,npc.targetY) end
            if previous and self:clock()<previous.expires then stepHit(index,marker,previous.x,previous.y) end
          end
        end
      end
    end
    return best or fallback
  end

  local fruitShape = { { 3, 1 }, { 3, 3 }, { 2, 3 }, { 1, 5 },
    { 0, 7 }, { 0, 7 }, { 0, 7 }, { 1, 5 }, { 2, 3 } }
  function H:fruitIcon(x, y, unit, picked)
    local colors = self.colors
    local tint = picked and (self.dark and colors.silver or colors.silverDark)
      or colors.redLight
    for row, span in ipairs(fruitShape) do
      box("fill", x + span[1] * unit, y + (row - 1) * unit,
        span[2] * unit, unit, row <= 3 and colors.green or tint)
    end
    local inset = picked and 3 * unit or unit
    box("fill", x + 2 * unit, y + 4 * unit, inset, inset,
      picked and colors.surface or colors.white)
  end

  -- Movement repaints only the opaque map panel on the retained page canvas.
  function H:explorerMap(model, retained)
    local colors, mapFocus = self.colors, explorerMapFocus(model)
    local mapX, mapW = 7, 226
    local mapY = model.mapFull and 72 or 53
    local mapH = model.mapFull and 138
      or model.view == "wild" and model.selected and 42 or 84
    model.walkLayout = self:mapOverview(model.overview, mapX, mapY, mapW, mapH, {
      walk = model.walk,
      retainFrame = retained,
      snapshot = model.mapSnapshot, cacheKey = model.mapCacheKey,
      image = model.image, player = model.player, markers = model.markers,
      focus = mapFocus,
      selected = model.selectedMarker, drawPlayer = model.drawPlayer,
      drawTrainer = model.drawTrainer, full = model.mapFull,
      zoom = model.mapZoom,
    })
    if model.canScan and model.player and mapFocus == model.player then
      local layout = mapLayout(model.overview, mapX, mapY, mapW, mapH, {
        full = model.mapFull, player = model.player, focus = mapFocus,
        zoom = model.mapZoom,
      })
      if layout then
        local G = ui.graphics
        local px = layout.left + (model.player.x + 0.5) * layout.tileSize
        local py = layout.top + (model.player.y + 0.5) * layout.tileSize
        local cue = math.max(6, math.floor(layout.tileSize * 0.75))
        G.setScissor(layout.innerX, layout.innerY, layout.innerW, layout.innerH)
        color(colors.greenLight)
        G.circle("line", px, py, cue)
        if model.scanProgress and model.scanProgress < 1 then
          G.circle("line", px, py,
            math.max(cue + 2, layout.tileSize * math.sqrt(41)
              * model.scanProgress))
        elseif model.scanHint then
          local label = translate("SCAN")
          local width = math.max(24, fontWidth(partyTypeFont, label) + 8)
          local left = math.max(layout.innerX + 2,
            math.min(layout.innerX + layout.innerW - width - 2,
              math.floor(px - width / 2)))
          local top = math.max(layout.innerY + 2, math.floor(py - cue - 13))
          clipped(left, top, width, 10, colors.surface)
          border(left, top, width, 10, colors.outline)
          self:partyType(label, left, top - 1, colors.ink, width)
          box("fill", math.floor(px) - 1, top + 10, 3, 2, colors.outline)
        end
        G.setScissor()
      end
    end
  end

  function H:explorer(model)
    local colors, view, selected = self.colors, model.view, model.selected
    local function mapToggle(x, y, collapse)
      local pressed = self:beginPress(x, y, 19, 14, not (model.overview and model.overview.disabled))
      self:panel(x, y, 19, 14, false)
      if collapse then
        box("fill", x + 5, y + 3, 4, 1, colors.ink)
        box("fill", x + 8, y + 3, 1, 3, colors.ink)
        box("fill", x + 10, y + 3, 4, 1, colors.ink)
        box("fill", x + 10, y + 3, 1, 3, colors.ink)
        box("fill", x + 5, y + 10, 4, 1, colors.ink)
        box("fill", x + 8, y + 8, 1, 3, colors.ink)
        box("fill", x + 10, y + 10, 4, 1, colors.ink)
        box("fill", x + 10, y + 8, 1, 3, colors.ink)
      else
        local left, right, top, bottom = x + 4, x + 14, y + 3, y + 10
        box("fill", left, top, 3, 1, colors.ink)
        box("fill", left, top, 1, 3, colors.ink)
        box("fill", right - 2, top, 3, 1, colors.ink)
        box("fill", right, top, 1, 3, colors.ink)
        box("fill", left, bottom, 3, 1, colors.ink)
        box("fill", left, bottom - 2, 1, 3, colors.ink)
        box("fill", right - 2, bottom, 3, 1, colors.ink)
        box("fill", right, bottom - 2, 1, 3, colors.ink)
      end
      self:endPress(pressed)
    end
    local function zoomControls(y, zoom)
      box("fill", 29, y + 2, 1, 12, colors.band)
      box("fill", 63, y + 2, 1, 12, colors.band)
      box("fill", 83, y + 2, 1, 12, colors.band)
      local minusPressed = self:beginPress(11, y, 18, 16, zoom > 1)
      box("fill", 17, y + 7, 6, 2, zoom > 1 and colors.green or colors.mutedInk)
      self:endPress(minusPressed)
      self:partyType(zoom .. "/3", 31, y + 2, colors.green, 31)
      local plusPressed = self:beginPress(64, y, 18, 16, zoom < 3)
      box("fill", 70, y + 7, 6, 2, zoom < 3 and colors.green or colors.mutedInk)
      box("fill", 72, y + 5, 2, 6, zoom < 3 and colors.green or colors.mutedInk)
      self:endPress(plusPressed)
    end
    local function mapProgress(y)
      if not model.showMapStats then return end
      local width = 144
      local half = math.floor(width / 2)
      local function itemGlyph(x)
        box("fill", x + 2, y + 3, 5, 1, colors.outline)
        box("fill", x + 1, y + 4, 7, 1, colors.outline)
        box("fill", x, y + 5, 9, 7, colors.outline)
        box("fill", x + 1, y + 6, 7, 5, colors.white)
        box("fill", x + 1, y + 6, 7, 2, colors.amberLight)
        box("fill", x + 4, y + 8, 1, 1, colors.outline)
      end
      box("fill", 85 + half, y + 2, 1, 12, colors.band)
      local itemWidth = fontWidth(partyInfoFont, model.itemsText)
      local itemLeft = 85 + math.floor((half - 9 - 3 - itemWidth) / 2)
      itemGlyph(itemLeft)
      self:partyInfo(model.itemsText, itemLeft + 12, y + 2, colors.ink)
      local trainerWidth = fontWidth(partyInfoFont, model.trainersText)
      local hasTrainer = model.drawActor and model.trainerIcon
      local iconWidth, gap = hasTrainer and 8 or 0, hasTrainer and 3 or 0
      local trainerLeft = 86 + half
        + math.floor((width - half - 1 - iconWidth - gap - trainerWidth) / 2)
      if hasTrainer then
        model.drawActor(model.trainerIcon, trainerLeft + 4, y + 8,
          0.5, false)
      end
      self:partyInfo(model.trainersText,
        trainerLeft + iconWidth + gap, y + 2, colors.ink)
    end
    self:panel(7, 32, 226, 18, false, nil, colors.greenLight)
    self:partyInfo(self:fitPartyInfo(model.route or translate("UNKNOWN AREA"),
      56), 12, 35, colors.ink, 56, "center")
    self:partyType(self:fitPartyType(model.subarea or translate("OUTDOORS"),
      82), 72, 36, colors.green, 82)
    self:partyInfo(self:fitPartyInfo(model.region or "KANTO", 36),
      160, 35, colors.green, 36, "center")
    mapToggle(207, 34, model.mapFull)

    if model.mapFull then
      self:panel(7, 53, 226, 16, false, nil, colors.greenLight)
      zoomControls(53, model.mapZoom or 1)
      mapProgress(53)
    end
    self:explorerMap(model)
    if model.mapFull then return end

    local function chip(x, y, width, label, active, arrow, translated)
      if not translated then label = translate(label) end
      self:tab(x, y, width, 16, label, active, arrow,
        not active or (model.page or 1) > 1)
    end
    local function pager(x, y, width, page, pages)
      local pressed = self:beginPress(x, y, width, 16, pages > 1)
      self:panel(x, y, width, 16, false)
      local label = page .. "/" .. pages
      if pages > 1 then label = "< " .. label .. " >" end
      self:partyType(label, x, y + 2, colors.green, width)
      self:endPress(pressed)
    end
    if selected and view == "wild" then
      local wildAccent = self:typeColor(selected.type)
      self:panel(7, 99, 226, 111, false, nil, wildAccent)
      local status = selected.gift and (selected.excluded and "ALTERNATIVE CHOICE"
        or selected.done and (selected.catchGoal and "CAUGHT" or "RECORDED")
        or selected.noRoom and "NEED SPACE" or selected.status or "OPEN")
        or selected.caught and "CAUGHT" or "NOT CAUGHT"
      local name = self:fitPartyInfo(selected.name, selected.gift and 140 or 100)
      status = self:fitPartyInfo(translate(status), selected.gift and 140 or 100)
      local portraitX, textX, textWidth, badgeX = 16, 58, 100, 58
      if selected.gift then
        local dual = selected.type2 and selected.type2 ~= selected.type
        textWidth = math.max(self:partyInfoWidth(name), self:partyInfoWidth(status), dual and 43 or 23)
        portraitX = 7 + math.floor((226 - 42 - textWidth) / 2)
        textX = portraitX + 42
        badgeX = textX + math.floor((textWidth - (dual and 43 or 23)) / 2) - (dual and 0 or 10)
      end
      self:partyPortrait(portraitX, 106, false, false)
      if model.drawPokemon then model.drawPokemon(selected, portraitX, 109, 34) end
      self:partyInfo(name, textX, 107, colors.ink,
        selected.gift and textWidth or nil, selected.gift and "center" or nil)
      self:partyInfo(status, textX, 122, colors.green,
        selected.gift and textWidth or nil, selected.gift and "center" or nil)
      if not selected.isEgg then self:typeBadges(selected, badgeX, 136, false) end
      if selected.gift then
        self:panel(12, 150, 216, 53, false, nil, wildAccent)
        self:partyType(self:fitPartyType(translate(selected.method), 202), 19, 155, colors.green, 202)
        local requirement = selected.needsSpeciesName and string.format(translate("BRING %s"), selected.needsSpeciesName)
          or selected.coinCost and string.format(translate("%d COINS"), selected.coinCost)
          or selected.cost and "$" .. tostring(selected.cost) or translate("TALK TO NPC")
        local gender = selected.needsGender == "TRADE_GENDER_FEMALE" and "female"
          or selected.needsGender == "TRADE_GENDER_MALE" and "male"
        requirement = self:fitPartyInfo(requirement, gender and 188 or 202)
        local width = gender and self:partyInfoWidth(requirement) or 202
        local left = gender and 19 + math.floor((202 - width - 14) / 2) or 19
        self:partyInfo(requirement, left, 169, colors.ink, width, "center")
        if gender then self:genderIcon(gender, left + width + 4, 169) end
        self:partyType(selected.isEgg and translate("EGG")
          or selected.level and self:levelText(selected.level) or translate("TALK TO NPC"),
          19, 190, colors.green, 202)
        return
      end
      if model.encounterDetails == false then return end
      if model.detailPages > 1 then
        pager(166, 106, 58, model.detailPage, model.detailPages)
      else
        self:partyType(translate("HABITAT"), 166, 111,
          colors.green, 58)
      end
      local detailRows = model.detailRows or {}
      if #detailRows == 1 then
        local appearance = detailRows[1]
        local status = appearance.blocked and "NEEDS TOOL" or appearance.current and "HERE NOW"
        self:panel(12, 150, 216, 53, false, nil,
          appearance.current and colors.greenLight or wildAccent)
        if appearance.current then
          box("fill", 14, 152, 212, 49, colors.bandLight)
        end
        self:partyInfo(self:fitPartyInfo(appearance.section or model.route,
          status and 132 or 202), 19, 156, colors.ink)
        if status then
          self:partyType(self:fitPartyType(translate(status), 66), 154, 157,
            colors.green, 66)
        end
        local stats = {
          { translate("TIME"), translate(appearance.time or "ANY TIME") },
          { translate("METHOD"), translate(appearance.method or "--") },
          { translate("CHANCE"), tostring(appearance.chance or "--") .. "%" },
          { translate("LEVEL"), self:levelText(appearance.minLevel, appearance.maxLevel) },
        }
        for index, stat in ipairs(stats) do
          local x = 15 + (index - 1) * 53
          self:partyType(self:fitPartyType(stat[1], 47), x + 2, 174,
            colors.green, 47)
          self:partyInfo(self:fitPartyInfo(stat[2], 47), x + 2, 188,
            colors.ink, 47, "center")
        end
      else
        for index, appearance in ipairs(detailRows) do
          local y = 149 + (index - 1) * 27
          local status = appearance.blocked and "NEEDS TOOL" or appearance.current and "HERE NOW"
          self:panel(12, y, 216, 24, false, nil,
            appearance.current and colors.greenLight or wildAccent)
          if appearance.current then
            box("fill", 14, y + 2, 212, 20, colors.bandLight)
          end
          self:partyInfo(self:fitPartyInfo(appearance.section or model.route,
            status and 105 or 140), 17, y + 3, colors.ink)
          if status then
            self:partyType(self:fitPartyType(translate(status), 96), 125, y + 3,
              colors.green, 96)
          end
          local detail = translate(appearance.time or "ANY TIME") .. " "
            .. "· " .. translate(tostring(appearance.method or "--")) .. " · "
            .. tostring(appearance.chance or "--") .. "%"
          self:partyType(self:fitPartyType(detail, 116), 17, y + 13,
            colors.green, 116)
          self:partyInfo(self:levelText(appearance.minLevel, appearance.maxLevel), 166, y + 13,
            colors.ink, 55, "center")
        end
      end
      return
    elseif selected and view == "fruit" then
      local tint = selected.picked and colors.mutedInk or colors.green
      self:panel(7, 140, 226, 70, false, nil, tint)
      local name = self:fitPartyInfo(selected.label, 190)
      local width = self:partyInfoWidth(name)
      local left = 7 + math.floor((226 - 14 - 6 - width) / 2)
      self:fruitIcon(left, 149, 2, selected.picked)
      self:partyInfo(name, left + 20, 152, colors.ink)
      self:partyInfo(self:fitPartyInfo(translate(selected.status or (selected.picked
        and "PICKED TODAY" or "READY TO PICK")), 210),
        15, 176, tint, 210, "center")
      self:partyType(self:fitPartyType(translate("REGROWS DAILY"), 210),
        15, 194, colors.green, 210)
      return
    elseif selected and view == "items" then
      self:panel(7, 140, 226, 70, false, nil, colors.amberLight)
      self:battleItemIcon({ icon = selected.kind == "hidden" and "item"
        or selected.icon or "item" }, 15, 166, colors.amberLight)
      self:partyInfo(self:fitPartyInfo(selected.displayLabel or selected.label,
        75), 38, 157, colors.ink)
      self:partyType(self:fitPartyType(translate(selected.done and "FOUND"
        or selected.status == "NOT TRACKED" and "UNKNOWN"
        or selected.status or "OPEN"), 72), 38, 181, colors.green, 72)
      box("fill", 120, 147, 1, 56, colors.band)
      self:partyType(self:fitPartyType(translate(selected.gift and "NPC GIFT"
        or selected.kind == "hidden" and "HIDDEN" or "VISIBLE"), 100), 126, 158, colors.green, 100)
      self:partyInfo(self:fitPartyInfo(translate(selected.location
        or "ON THIS MAP"), 100), 126, 180, colors.ink, 100, "center")
      return
    elseif selected and view == "trainers" then
      self:panel(7, 140, 226, 70, false, nil, colors.blueLight)
      if model.drawActor then model.drawActor(selected, 23, 180, 1, false) end
      local trainerLine1, trainerLine2 = self:splitPartyInfo(
        selected.label, 75)
      local trainerNameY = trainerLine2 and 151 or 157
      self:partyInfo(trainerLine1,
        39 + math.floor((75 - self:partyInfoWidth(trainerLine1)) / 2),
        trainerNameY, colors.ink)
      if trainerLine2 then
        self:partyInfo(trainerLine2,
          39 + math.floor((75 - self:partyInfoWidth(trainerLine2)) / 2),
          trainerNameY + 12, colors.ink)
      end
      local trainerState = selected.missed and "MISSED"
        or selected.done and "BEATEN" or selected.status or "OPEN"
      self:partyType(self:fitPartyType(translate(trainerState), 75),
        39, 181, colors.green, 75)
      box("fill", 120, 147, 1, 56, colors.band)
      self:partyType(self:fitPartyType(translate("TRAINER"), 100),
        126, 158, colors.green, 100)
      local trainerDetail = selected.offDeck and "OTHER FLOOR" or selected.missed and "UNAVAILABLE"
        or selected.status == "LATER" and "STORY EVENT"
        or selected.status or "ON THIS MAP"
      self:partyInfo(self:fitPartyInfo(translate(trainerDetail), 100),
        126, 180, colors.ink, 100, "center")
      return
    end

    if view == "wild" then
      self:panel(7, 140, 226, 20, false)
      chip(12, 142, 74, "HERE NOW", model.wildScope ~= "ROUTE")
      chip(89, 142, 76, "WHOLE ROUTE", model.wildScope == "ROUTE")
      if model.pages > 1 then
        pager(168, 142, 58, model.page, model.pages)
      else
        chip(168, 142, 58, tostring(model.total) .. " " .. translate("PKMN"),
          false, false, true)
      end
      local baseY = 166
      for index, row in ipairs(model.rows) do
        local lineCount = #model.rows
        local groupWidth = lineCount * 56 - 22
        local x = math.floor((240 - groupWidth) / 2) + (index - 1) * 56
        local uncaught = not row.caught
        local pressed = self:beginPress(x - 11, baseY, 56, 44)
        self:partyPortrait(x, baseY, false, uncaught)
        if model.drawPokemon then
          model.drawPokemon(row, x + 1, baseY + 4, 32, uncaught)
        end
        if row.gift then
          self:partyType(translate(row.trade and "TRADE" or row.loan and "LOAN" or (row.cost or row.coinCost) and "OFFER" or "GIFT"),
            x - 9, baseY + 36, row.available and colors.ink or colors.mutedInk, 52)
        elseif row.best and model.encounterDetails ~= false then
          local odds = tostring(row.best.chance or 0) .. "%"
          local method = self:fitPartyType(translate(row.best.method),
            52 - fontWidth(partyTypeFont, odds) - 4)
          self:partyType(method .. " " .. odds, x - 9, baseY + 36,
            row.best.current and colors.ink or colors.mutedInk, 52)
        end
        self:endPress(pressed)
      end
      if #model.rows == 0 then
        self:partyInfo(translate(model.emptyHint or (model.wildScope == "ROUTE"
          and "NO WILD ENCOUNTERS" or "NOTHING HERE NOW")), 7, 180,
          colors.green, 226, "center")
      end
      return
    end
  end

  function H:explorerHit(x, y, model)
    x, y = x * 1.5, y * 1.5
    local view, selected = model.view, model.selected
    local mapFocus = explorerMapFocus(model)
    local mapX, mapW = 7, 226
    local mapY = model.mapFull and 72 or 53
    local mapH = model.mapFull and 138
      or view == "wild" and (selected and 42 or 84)
      or 84
    if not (model.overview and model.overview.disabled) and x >= 202 and x < 232 and y >= 32 and y < 50 then
      return "map_toggle"
    end
    if model.mapFull and y >= 53 and y < 69 then
      if x >= 11 and x < 29 and (model.mapZoom or 1) > 1 then return "zoom_out" end
      if x >= 64 and x < 82 and (model.mapZoom or 1) < 3 then return "zoom_in" end
      return nil
    end
    if model.canScan and model.player and mapFocus == model.player then
      local layout = mapLayout(model.overview, mapX, mapY, mapW, mapH, {
        full = model.mapFull, player = model.player, focus = mapFocus,
        zoom = model.mapZoom,
      })
      if layout then
        local px = layout.left + (model.player.x + 0.5) * layout.tileSize
        local py = layout.top + (model.player.y + 0.5) * layout.tileSize
        local radius = model.mapFull and math.max(5, layout.tileSize * 0.6) or math.max(12, layout.tileSize)
        if (x - px) ^ 2 + (y - py) ^ 2 <= radius ^ 2 then
          return "player_scan"
        end
      end
    end
    local marker = self:mapMarkerAt(x, y, model.overview,
      { x = mapX, y = mapY, w = mapW, h = mapH }, {
        player = model.player, focus = mapFocus, markers = model.markers,
        full = model.mapFull, zoom = model.mapZoom,
      })
    if marker then return "marker", marker end
    if model.mapFull then return nil end
    if model.selected then
      if model.view == "wild" and x >= 166 and x < 224
          and y >= 106 and y < 122 and model.detailPages > 1 then
        return x < 195 and "detail_prev" or "detail_next"
      end
      return nil
    end
    if model.view == "wild" then
      if y >= 142 and y < 158 then
        if x >= 12 and x < 86 then return "wild_here" end
        if x >= 89 and x < 165 then return "wild_route" end
        if x >= 168 and x < 226 and model.pages > 1 then
          return x < 197 and "prev" or "next"
        end
      end
      if y < 166 or y >= 210 then return nil end
      local lineCount = #model.rows
      local groupWidth = lineCount * 56 - 22
      local left = math.floor((240 - groupWidth) / 2)
      for column = 0, lineCount - 1 do
        local portraitX = left + column * 56
        if x >= portraitX - 11 and x < portraitX + 45 then
          return "row", column + 1
        end
      end
      return nil
    end
  end

end
