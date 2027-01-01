return function(
  MAP_EXIT, MAP_HIDDEN, MAP_ITEM, THEME, areaData, areaName,
  assist, box, button, centered, compat, displayRuntime,
  drawDim, fit, header, loadLocalMap, localMapGrid, localMapLayout,
  mod, outline, render, session, text
)
  function displayRuntime.openExplorerLocation(row)
    if not row.remote or not row.mapId or not row.x or not row.y or row.outsideMap then return false end
    displayRuntime.explorer.locationPreview = { location = row, locationPoint = row,
      locationEntrance = row.entrance }
    session.dirty = true
    return true
  end

  function displayRuntime.explorerLocationModel()
    local state = displayRuntime.explorer.locationPreview
    local point = state.locationPoint
    displayRuntime.loadAchievementLocation(point, state)
    return { view = "location", location = state.location, locationPoint = point,
      entrance = state.locationEntrance, inside = point == state.location,
      canPickup = displayRuntime.ds and displayRuntime.travelTargets.pickup(state.location)~=nil,
      locationFloor = displayRuntime.LocationPreview.floor(point.mapId),
      section = displayRuntime.sectionName(point.mapId),
      drawLocation = (state.locationImage or state.locationRenderer)
        and function(x, y, w, h) displayRuntime.drawAchievementLocation(x, y, w, h, state) end }
  end

  function displayRuntime.loadAchievementLocation(row, preview)
    local state = preview or displayRuntime.achievements
    local ds = displayRuntime.ds
    local hidden = ds and (ds.four or ds.generation==5) and session.discoveryPolicy.mode ~= "spoiler" and ds:darkCave(row.mapId)
    local remote=ds and row.mapId~=session.mapId
    local focus=remote and ds.generation==5 and row.x and row.y and row or nil
    if state.locationFocus==focus and state.locationRemote==remote and state.locationMap == row.mapId and state.locationDark == THEME.hgss.dark
      and state.locationHidden == hidden then return end
    state.locationHidden,state.locationRemote,state.locationFocus = hidden,remote,focus
    if state.locationImage and state.locationImage.release then state.locationImage:release() end
    if state.locationRenderer then state.locationRenderer:release(); state.locationRenderer = nil end
    state.locationMap, state.locationImage = row.mapId, nil
    state.locationDark = THEME.hgss.dark
    if hidden then return end
    -- Build a detached, read-only map. Never enter/warp the live world or touch
    -- its MapLoader cache just because the user browses a different area.
    -- Game path [Gen 1/2/3]: remote map previews use each native tileset/map reader; all builds stay detached from the live world.
    local ok, result, density = pcall(function()
      if displayRuntime.gen3 then
        local renderer = assert(load(mod:read("adapters/gen3/map.lua"), "@kanto_gear/adapters/gen3/map.lua"))().new(
          render.G, require("src.core.game3.tileset_native"))
        if renderer:prepare(session.game.data.maps[row.mapId]) then state.locationRenderer = renderer
        else renderer:release() end
        return nil, 1
      end
      if displayRuntime.ds then
        local overview,_,x0,y0 = displayRuntime.ds:readMap(row.mapId)
        if not overview or #overview.rows == 0 then return nil end
        local ds = displayRuntime.ds
        if focus and ds.lifecycle then
          local map=ds.lifecycle.mapNumber and ds.lifecycle.mapNumber(ds.game,row.mapId)
          if map then
            local path="adapters/ds/unova_terrain.lua"
            ds.attachTerrain=ds.attachTerrain or assert(load(mod:read(path),"@kanto_gear/"..path))()
            ds.attachTerrain(ds,overview,{map=map,x=x0,y=y0,focus=row})
          end
        elseif ds.four and row.mapId ~= session.mapId and row.x and row.y then
          local room = ds.ids.mapNumber(row.mapId)
          if room then
            ds.attachTerrain = ds.attachTerrain or assert(load(mod:read("adapters/ds/terrain.lua"), "@kanto_gear/adapters/ds/terrain.lua"))()
            local image = ds.attachTerrain(ds, overview, room)
            if image then return image, 8 end
            local world=require("src.core.game4.World").new(ds.game.cart)
            world:setPlayer(ds.game.player)
            ds.attachTerrain(ds,overview,nil,{world=world,ds=room,x0=x0,y0=y0,focus=row})
          end
        end
        local pixels = love.image.newImageData(overview.width, #overview.rows)
        for y, line in ipairs(overview.rows) do for x = 1, #line do
          pixels:setPixel(x - 1, y - 1, unpack(THEME.hgss:mapColor(overview, x, y, 1, 0)))
        end end
        local image = render.G.newImage(pixels); image:setFilter("nearest", "nearest")
        if overview.releaseLand then
          state.locationRenderer={land=overview,width=overview.width,height=overview.height,
            draw=function(_,left,top,scale) render.G.draw(image,left,top,0,scale,scale) end,
            release=function() overview.releaseLand();image:release() end}
          return nil,1
        end
        return image, 1
      end
      local gen2 = compat.isGen2()
      local def = (gen2 and session.game.data.gen2Maps or session.game.data.maps)[row.mapId]
      local tilesets = gen2 and session.game.data.gen2Tilesets or session.game.data.tilesets
      local tileset = def and tilesets and tilesets[def.tileset]
      if not def or not tileset then return nil end
      local copy = {}
      for key, value in pairs(def) do copy[key] = value end
      copy.id, copy.connections = row.mapId, {}
      local Map = require(gen2 and "src.world.gen2.Map" or "src.world.Map")
      local overview = require("src.world.MapOverview").build(Map.new(copy, tileset), {})
      local rows = overview.tileDetailRows or overview.tileRows
      if not rows or #rows == 0 then return nil end
      local d = overview.tileDetailRows and 4 or 2
      local pixels = love.image.newImageData(#rows[1], #rows)
      for y, line in ipairs(rows) do for x = 1, #line do
        local color = THEME.hgss:mapColor(overview, x, y, d, line:sub(x, x))
        pixels:setPixel(x - 1, y - 1, unpack(color))
      end end
      local image = render.G.newImage(pixels); image:setFilter("nearest", "nearest")
      if pixels.release then pixels:release() end
      return image, d
    end)
    if ok then state.locationImage, state.locationDensity = result, density
    else mod.log:warn("achievement map preview unavailable: %s", tostring(result)) end
  end

  function displayRuntime.drawAchievementLocation(x, y, w, h, preview)
    local state = preview or displayRuntime.achievements
    local image, row, renderer = state.locationImage, state.locationPoint or state.location, state.locationRenderer
    if not (image or renderer) or not row then return end
    local iw, ih
    if renderer then iw, ih = renderer.width, renderer.height else iw, ih = image:getDimensions() end
    -- For a find on the current map, overlay the Explorer's cached terrain
    -- on the schematic and draw the pin last. Keep remote previews detached.
    local localView=renderer and renderer.land and renderer.land.drawLand and renderer.land
    if displayRuntime.ds and row.mapId==session.mapId then
      local view=loadLocalMap()
      if view and view.drawLand and not view.cave and view.width==iw and view.height==ih then
        localView=view
      end
    end
    local scale = math.max(localView and 6 or 1, w / iw, h / ih)
    local px, py = (row.x + .5) * state.locationDensity, (row.y + .5) * state.locationDensity
    local left = math.floor(math.max(x + w - iw * scale, math.min(x, x + w / 2 - px * scale)))
    local top = math.floor(math.max(y + h - ih * scale, math.min(y, y + h / 2 - py * scale)))
    render.G.push("all")
    local sx, sy = render.G.transformPoint(x, y)
    local right, bottom = render.G.transformPoint(x + w, y + h)
    render.G.setScissor(sx, sy, right - sx, bottom - sy)
    render.G.setColor(1, 1, 1, 1)
    if renderer then renderer:draw(left, top, scale) else render.G.draw(image, left, top, 0, scale, scale) end
    if localView then localView.drawLand(left,top,scale,x,y,w,h,displayRuntime.ds.generation==5) end
    for _, point in ipairs(row.points or { row }) do
      local mx = math.floor(left + (point.x + .5) * state.locationDensity * scale)
      local my = math.floor(top + (point.y + .5) * state.locationDensity * scale)
      render.G.setColor(.08, .14, .12, 1); render.G.rectangle("fill", mx - 4, my - 4, 9, 9)
      render.G.setColor(1, .77, .21, 1); render.G.rectangle("fill", mx - 3, my - 3, 7, 7)
      render.G.setColor(.08, .14, .12, 1); render.G.rectangle("fill", mx - 1, my - 1, 3, 3)
    end
    render.G.pop()
  end

  local function drawLocalMap()
    local previous = displayRuntime.explorer.compact
    displayRuntime.explorer.compact = nil
    local enhanced = assist("hidden_items")
    local overview = loadLocalMap()
    if THEME.style == "hgss" then
      header(THEME:translate("EXPLORER"),
        not displayRuntime.explorer.mapFull
          or displayRuntime.home.activeApp ~= nil, false)
      render.G.push()
      render.G.scale(1 / THEME.hgssScale, 1 / THEME.hgssScale)
      if displayRuntime.explorer.locationPreview then
        THEME.hgss:achievements(displayRuntime.explorerLocationModel())
      elseif not overview then
        THEME.hgss:panel(7, 32, 226, 178, false)
        THEME.hgss:partyInfo(THEME:translate(not assist("area_map") and "LIVE MAP DISABLED" or "HOST UPDATE REQUIRED"), 31, 112,
          THEME.hgss.colors.ink, 178, "center")
      else
        local model = displayRuntime.explorerModel(overview)
        THEME.hgss:explorer(model)
        displayRuntime.mapRefresh.paintedPage = session.page
        displayRuntime.mapRefresh.paintedAt = love.timer.getTime()
        displayRuntime.mapRefresh.key = THEME.hgss:explorerMotionKey(model, model.player)
        displayRuntime.mapRefresh.terrainRevision = model.overview.drawTerrain
          and displayRuntime.nativeMap and displayRuntime.nativeMap:revision() or ""
      end
      render.G.pop()
      return
    end
    header(THEME:translate("LOCAL"), false, true)
    if not overview or overview.disabled then
      centered(THEME:translate(not assist("area_map") and "LIVE MAP DISABLED" or "HOST UPDATE REQUIRED"), 62, render.DARK)
    else
      local rows, width, height, density = localMapGrid(overview)
      local pos = displayRuntime.worldPosition()
      local focusX = pos and pos.mapId == overview.mapId and pos.x
        and (pos.x + 0.5) * density
      local focusY = pos and pos.mapId == overview.mapId and pos.y
        and (pos.y + 0.5) * density
      local scale, left, top = localMapLayout(
        width, height, session.localMapZoom, focusX, focusY, density)
      if displayRuntime.ds and displayRuntime.ds.four and pos and pos.mapId == overview.mapId then
        -- Share the Explorer's throttled object scan. Each painted layout
        -- keeps its own marker list while the next scan can replace it.
        local people = previous and previous.overview == overview and previous.people
          or {compact=true,mapFull=true,overview=overview,markers={}}
        displayRuntime.refreshPeople(people,love.timer.getTime())
        displayRuntime.explorer.compact = {
          overview=overview, mapFull=true, zoom=session.localMapZoom, player=pos,
          people=people, markers=people.markers,
          walkLayout={left=left,top=top,tileSize=density*scale,
            innerX=2,innerY=20,innerW=156,innerH=106}
        }
      end
      render.G.setScissor(2, 20, 156, 106)
      box("fill", left - 2, top - 2, width * scale + 4,
          height * scale + 4, THEME.localMap.border)
      local image = density > 1
        and session.loadLocalMapImage(overview, rows, width, height, density)
      if overview.drawTerrain then
        render.G.setColor(1, 1, 1, 1)
        overview.drawTerrain(left, top, density * scale)
      elseif image then
        render.G.setColor(1, 1, 1, 1)
        render.G.draw(image, left, top, 0, scale, scale)
      else
        for y, row in ipairs(rows) do
          for x = 1, #row do
            local cell = row:sub(x, x)
            local shade = density > 1 and cell or cell == " " and 2 or 1
            local c = THEME:localMapColor(
              overview, x, y, density, shade)
            box("fill", left + (x - 1) * scale, top + (y - 1) * scale,
                scale, scale, c)
            if cell == "+" then
              box("fill", left + (x - 0.75) * scale,
                  top + (y - 0.75) * scale,
                  math.max(1, scale / 2), math.max(1, scale / 2),
                  THEME.localMap.playerCore)
            end
          end
        end
      end
      -- DS land streams in after the grid. Keep the compact map's
      -- margins clear of neighboring routes and its markers above roofs.
      if overview.drawLand then
        local x,y = math.max(2,left),math.max(20,top)
        local w,h = math.min(158,left+width*scale)-x,math.min(126,top+height*scale)-y
        if w>0 and h>0 then
          render.G.setScissor(x,y,w,h)
          render.G.setColor(1,1,1,1)
          overview.drawLand(left,top,density*scale,x,y,w,h)
          render.G.setScissor(2,20,156,106)
        end
      end
      if enhanced then
        for _, marker in ipairs(overview.markers or {}) do
          local x = math.floor(left + (marker.x + 0.5) * density * scale + 0.5)
          local y = math.floor(top + (marker.y + 0.5) * density * scale + 0.5)
          local c = marker.kind == "warp" and MAP_EXIT
            or marker.kind == "item" and MAP_ITEM or MAP_HIDDEN
          local size = density * scale
          box("fill", x - size / 2, y - size / 2, size, size, c)
        end
      end
      local walk = displayRuntime.walk
      if displayRuntime.explorer.compact and walk.node and walk.mapId == overview.mapId then
        local step, size = walk.node.next, density * scale
        while step do
          local x = math.floor(left + (step.x + .5) * size)
          local y = math.floor(top + (step.y + .5) * size)
          local radius = size < 4 and 0 or step.next and 1 or 2
          box("fill",x-radius,y-radius,2*radius+1,2*radius+1,THEME.localMap.border)
          box("fill",x,y,1,1,step.next and THEME.localMap.playerCore or THEME.localMap.player)
          step = step.next
        end
      end
      local compact = displayRuntime.explorer.compact
      if compact then
        local size = density * scale
        for _,marker in ipairs(compact.markers) do
          local x = left + (marker.x + .5) * size
          local y = top + (marker.y + .5) * size
          if x>=2 and x<158 and y>=20 and y<126 then
            if size < 4 then
              box("fill",math.floor(x),math.floor(y),1,1,MAP_EXIT)
            else
              local side = math.max(9,size+2)
              displayRuntime.ds:drawPerson(THEME.hgss,x,y+side/2,side,false,marker.source)
            end
          end
        end
      end
      if pos and pos.mapId == overview.mapId and pos.x and pos.y then
        local px = left + (pos.x + 0.5) * density * scale
        local py = top + (pos.y + 0.5) * density * scale
        local direction = ({ up = { 0, -1 }, down = { 0, 1 },
          left = { -1, 0 }, right = { 1, 0 } })[pos.facing] or { 0, 1 }
        box("fill", px - 1, py - 1, 3, 3, THEME.localMap.player)
        box("fill", px, py, 1, 1, THEME.localMap.playerCore)
        box("fill", px + direction[1] * 2,
            py + direction[2] * 2, 1, 1, THEME.localMap.player)
      end
      if overview.cave then
        overview.cave.shade(box, focusX and focusY and pos, left, top, density * scale, 2, 20, 156, 106)
      end
      render.G.setScissor()
      button(134, 22, 22, 16, session.localMapZoom .. "x", false)
    end
    box("fill", 4, 126, 152, 14, render.DARK)
    local message = displayRuntime.explorer.compact and displayRuntime.walk.message
    if message then
      centered(fit(message, 24), 130, render.PAPER, nil, true)
    elseif enhanced then
      local remaining = areaData({ overview and overview.mapId or session.mapId }).remaining
      box("fill", 8, 132, 3, 3, MAP_EXIT)
      text(fit(THEME:translate("EXIT"), 7), 14, 130, render.PAPER)
      box("fill", 60, 132, 3, 3, MAP_ITEM)
      text(THEME:format("ITM%d", remaining[2] or 0), 66, 130, render.PAPER)
      box("fill", 111, 132, 3, 3, MAP_HIDDEN)
      text(THEME:format("HID%d", remaining[3] or 0), 117, 130, render.PAPER)
    else
      centered(areaName(session.mapId), 130, render.PAPER, nil, true)
    end
  end

  local function drawFlyPrompt()
    if THEME.style == "hgss" then
      render.G.push(); render.G.scale(1 / THEME.hgssScale, 1 / THEME.hgssScale)
      THEME.hgss:toolPrompt({ icon = "teleport", label = session.pendingFly.name, prompt = "FLY TO" })
      render.G.pop()
      return
    end
    drawDim(0.54, false)
    box("fill", 10, 38, 140, 91, render.MID)
    outline(10, 38, 140, 91, render.PAPER)
    centered(THEME:translate("FLY TO"), 49, render.DARK)
    centered(fit(session.pendingFly.name, 20), 66, render.INK, nil, true)
    button(18, 91, 58, 27, THEME:translate("YES"), true)
    button(84, 91, 58, 27, THEME:translate("NO"), false)
  end

  return drawFlyPrompt, drawLocalMap
end
