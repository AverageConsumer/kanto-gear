-- Limit live terrain only. The game still owns Flash and its duration.
local Cave = {}
local black = { 0, 0, 0, 1 }

function Cave.active(policy, game, gen3)
  -- Vanilla has no live map. Custom with a live map follows Enhanced.
  if not policy.area_map or policy.mode == "spoiler" then return false end
  if gen3 then
    return (tonumber(gen3.session and gen3.session.flashLevel) or 0) > 0
  end
  local world = game and (game.overworld or game.world)
  if not world then return false end
  if game.save and game.save.generation == 2 then
    local def = world.map and world.map.def
    return def and def.palette == "PALETTE_DARK" and not world.flashUsed or false
  end
  return world.dark == true
end

-- A seven-tile pool of light with stepped corners. Use the same half-open
-- pixel ranges for shading and touches, including at fractional player steps.
local bands = { { -3, -2, 1 }, { -2, -1, 2 }, { -1, 2, 3 }, { 2, 3, 2 }, { 3, 4, 1 } }
local function bounds(band, player, left, top, tile)
  local x = math.floor(left + player.x * tile + 0.5)
  local y = math.floor(top + player.y * tile + 0.5)
  return x + math.floor(-band[3] * tile + 0.5), x + math.floor((band[3] + 1) * tile + 0.5),
    y + math.floor(band[1] * tile + 0.5), y + math.floor(band[2] * tile + 0.5)
end

function Cave.visible(layout, player, x, y)
  if not player or not player.x or not player.y then return false end
  for _, band in ipairs(bands) do
    local l, r, t, b = bounds(band, player, layout.left, layout.top, layout.tileSize)
    if y >= t and y < b then return x >= l and x < r end
  end
  return false
end

-- The caller clips to the map frame. Keep the mask out of the cached
-- terrain so moving in a stationary viewport costs no new map bake.
function Cave.shade(box, player, left, top, tile, x, y, w, h)
  if not player or not player.x or not player.y then box("fill", x, y, w, h, black); return end
  local bottom, right = y + h, x + w
  for i, band in ipairs(bands) do
    local l, r, t, b = bounds(band, player, left, top, tile)
    if i == 1 and t > y then box("fill", x, y, w, t - y, black) end
    if l > x then box("fill", x, t, l - x, b - t, black) end
    if r < right then box("fill", r, t, right - r, b - t, black) end
    if i == #bands and b < bottom then box("fill", x, b, w, bottom - b, black) end
  end
end

return Cave
