-- Native alphabets supply the keys and input indices; only touch geometry changes.
local Page = {}
local letterRows = {
  qwerty = { "qwertyuiop", "asdfghjkl", "zxcvbnm" },
  qwertz = { "qwertzuiop", "asdfghjkl", "yxcvbnm" },
}

-- HeartGold draws and reads the same grid. Reorder only the original
-- Latin keys, leaving digits, symbols and custom alphabets to the host.
function Page.heartGoldGrid(grid, page, layout)
  local rows = letterRows[layout]
  if not rows or (page ~= 1 and page ~= 2) or type(grid) ~= "table" then return grid end
  for i, original in ipairs({ "ABCDEFGHIJ", "KLMNOPQRST", "UVWXYZ " }) do
    local line = grid[i]
    if type(line) ~= "table" then return grid end
    if page == 2 then original = original:lower() end
    for j = 1, #original do
      if line[j] ~= original:sub(j,j) then return grid end
    end
  end
  for i, letters in ipairs(rows) do
    if page == 1 then letters = letters:upper() end
    for j = 1, #letters do grid[i][j] = letters:sub(j,j) end
  end
  grid[2][10] = " "
  return grid
end

-- Unova also has dedicated lower and upper QWERTY pages. Keep the
-- game's spacing, punctuation and nonstandard keyboards intact.
function Page.unovaGrid(grid, page, layout)
  if page == 1 or page == 2 then return Page.heartGoldGrid(grid, page, layout) end
  if layout ~= "qwertz" or (page ~= 4 and page ~= 5) or type(grid) ~= "table" then return grid end
  for i, letters in ipairs(letterRows.qwerty) do
    if type(grid[i]) ~= "table" then return grid end
    if page == 5 then letters = letters:upper() end
    for j = 1, #letters do
      if grid[i][j] ~= letters:sub(j,j) then return grid end
    end
  end
  grid[1][6], grid[3][1] = grid[3][1], grid[1][6]
  return grid
end

local function touchRows(items, layout)
  local letters, extras, rows = {}, {}, {}
  for index, item in ipairs(items) do
    if not item.action then
      if item.label:match("^[A-Za-z]$") then
        local letter = item.label:lower()
        -- A mixed or custom alphabet must retain its own ordering.
        if letters[letter] then return nil end
        letters[letter] = index
      else extras[#extras + 1] = index end
    end
  end
  for letter in ("abcdefghijklmnopqrstuvwxyz"):gmatch(".") do
    if not letters[letter] then return nil end
  end
  for row, text in ipairs(letterRows[layout] or letterRows.qwerty) do
    rows[row] = {}
    for letter in text:gmatch(".") do rows[row][#rows[row] + 1] = letters[letter] end
  end
  for i, index in ipairs(extras) do
    local row = 4 + math.floor((i - 1) / 10)
    rows[row] = rows[row] or {}
    rows[row][#rows[row] + 1] = index
  end
  return rows
end

function Page.availability(model, count, limit)
  for _, entry in ipairs(model.entries) do
    entry.disabled = entry.action == "delete" and count == 0
      or not entry.action and limit ~= nil and count >= limit
  end
end

function Page.model(name, items, limit, count, layout)
  local rows, columns, lastRow = touchRows(items, layout), 1, 0
  if not rows then
    rows = {}
    for index, item in ipairs(items) do
      if not item.action then
        rows[item.row] = rows[item.row] or {}
        rows[item.row][#rows[item.row] + 1] = index
      end
    end
  end
  for row, indices in pairs(rows) do
    columns = math.max(columns, #indices)
    lastRow = math.max(lastRow, row)
  end
  local model = { name = name == "" and "-" or name, entries = {} }
  local keyWidth = math.max(1, math.floor((226 - (columns - 1) * 2) / columns))
  local step = math.floor(108 / math.max(1, lastRow))
  local top = 70 + math.floor((108 - (lastRow * step - 2)) / 2)
  for row, indices in pairs(rows) do
    local left = math.floor((240 - (#indices * (keyWidth + 2) - 2)) / 2)
    for col, index in ipairs(indices) do
      model.entries[index] = { index = index, label = items[index].label,
        x = left + (col - 1) * (keyWidth + 2), y = top + (row - 1) * step,
        w = keyWidth, h = step - 2 }
    end
  end
  local action = 0
  for index, item in ipairs(items) do
    if item.action then
      action = action + 1
      model.entries[index] = { index = index, label = item.label, action = item.action,
        x = 7 + (action - 1) * 77, y = 184, w = 72, h = 29 }
    end
  end
  Page.availability(model, count or #tostring(name or ""), limit)
  return model
end

function Page.hit(model, x, y)
  for _, entry in ipairs(model.entries) do
    if not entry.disabled and x >= entry.x and x < entry.x + entry.w
        and y >= entry.y and y < entry.y + entry.h then return entry.index end
  end
end

return Page
