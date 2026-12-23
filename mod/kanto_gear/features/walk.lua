-- Local walking only. The host still owns every turn, step and encounter.
local Walk = {}
local directions = { {1,0,"right"}, {-1,0,"left"}, {0,1,"down"}, {0,-1,"up"} }

-- Breadth first, bounded even on very large imported maps. No movement or
-- collision hooks run speculatively: canEnter must be a read-only query.
function Walk.plan(sx, sy, tx, ty, width, height, canEnter)
  if sx == tx and sy == ty or tx < 0 or ty < 0 or tx >= width or ty >= height then return end
  local root = { x = sx, y = sy }
  local queue, seen = { root }, { [sy * width + sx] = true }
  local head = 1
  while head <= #queue and head <= 2048 do
    local prev = queue[head]
    head = head + 1
    for _, d in ipairs(directions) do
      local x, y = prev.x + d[1], prev.y + d[2]
      local key = y * width + x
      if x >= 0 and y >= 0 and x < width and y < height and not seen[key]
          and canEnter(prev.x, prev.y, x, y, d[3]) then
        local node = { x = x, y = y, dir = d[3], prev = prev }
        if x == tx and y == ty then
          -- Link only the winning path, in walking order.
          while node.prev do
            local parent = node.prev
            node.prev, parent.next = nil, node
            node = parent
          end
          return node
        end
        seen[key] = true
        queue[#queue + 1] = node
      end
    end
  end
end

function Walk.cell(layout, x, y, overview)
  if not layout or overview.disabled
      or x < layout.innerX or y < layout.innerY
      or x >= layout.innerX + layout.innerW or y >= layout.innerY + layout.innerH then return end
  local cx = math.floor((x - layout.left) / layout.tileSize)
  local cy = math.floor((y - layout.top) / layout.tileSize)
  if cx >= 0 and cy >= 0 and cx < overview.width and cy < overview.height then return cx, cy end
end

return Walk
