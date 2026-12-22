local root = os.getenv("KANTO_GEAR_MOD_PATH") or "mod/kanto_gear"
local setup = assert(loadfile(root .. "/runtime/display_control.lua"))()
local display, packs, lookups = {}, {}, {}
local mod = {
  hooks = { wrap = function() end }, events = { on = function() end },
  find = function(id)
    lookups[#lookups + 1] = id
    return packs[id]
  end,
}
setup(nil, nil, nil, nil, nil, nil, nil, display, nil, nil, nil, nil, mod, nil, nil, nil, nil, nil, {})
local original, replacement = "g9-battle-sprites", "g9-battle-sprites-gen3"
local function check(gen, expected, queries)
  lookups = {}
  display.frontArtRetryAt = 42
  display.bindFrontArt(gen)
  assert(display.frontArt == expected and display.frontArtRetryAt == nil)
  assert(table.concat(lookups, ",") == queries)
end
for gen = 1, 2 do
  packs = {}
  check(gen, nil, original .. "," .. replacement)
  packs[replacement] = { exports = { frontArt = true } }
  check(gen, nil, original .. "," .. replacement)
  packs[replacement].exports.frontArt = function() end
  packs[replacement].exports.iconArtHD = function() end
  check(gen, packs[replacement].exports.frontArt, original .. "," .. replacement)
  assert(display.iconArt == packs[replacement].exports.iconArtHD)
  packs[original] = { exports = { frontArt = function() end } }
  check(gen, packs[original].exports.frontArt, original)
  assert(display.iconArt == nil, "do not mix packs")
  packs[original].exports.iconArtHD = function() end
  check(gen, packs[original].exports.frontArt, original)
  assert(display.iconArt == packs[original].exports.iconArtHD)
  check(3, nil, "")
  assert(display.iconArt == nil, "clear atlas callbacks on a generation switch")
end

local compat, image, quad, drew, received = {}, {}, {}
local session = { game = { data = {} }, spriteCache = {} }
local render = { G = { draw = function(...) drew = { ... } end } }
local sprites = assert(loadfile(root .. "/runtime/sprites.lua"))()
sprites(nil, nil, { iconPath = function() return nil end }, nil, nil, function() end,
  compat, display, {}, render, session)
local mon = { species = "EXPANDED", gender = "F" }
display.iconArt = function(source, frame)
  received = source
  if frame == 0 then return { full = quad }, image, 32, { x = 4, y = 8, w = 12, h = 16 } end
end
assert(compat.drawPokemonIcon({ source = mon }, 10, 20, 32))
assert(received == mon and drew[1] == image and drew[2] == quad)
assert(drew[3] == 6 and drew[4] == 4 and drew[6] == 2, "center the opaque pixels")
received = nil
assert(not compat.drawPokemonIcon({ species = "EXPANDED", egg = true }, 0, 0, 16))
assert(not received, "eggs never request the hatchling's icon")
display.iconArt = function() error("unavailable pack") end
assert(not compat.drawPokemonIcon(mon, 0, 0, 16), "missing art falls through to native icons")
print("Front art provider lookup and reset passed")
