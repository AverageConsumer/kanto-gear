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
  check(gen, packs[replacement].exports.frontArt, original .. "," .. replacement)
  packs[original] = { exports = { frontArt = function() end } }
  check(gen, packs[original].exports.frontArt, original)
  check(3, nil, "")
end
print("Front art provider lookup and reset passed")
