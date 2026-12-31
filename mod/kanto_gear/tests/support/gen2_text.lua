-- Game2 exposes engine strings and script text separately. Older imports
-- lack the newer UI labels, so use the matching SDK fixtures for those.
return function(data, world)
  local version = os.getenv("POKEPORT_VERSION")
  local native = os.getenv("KANTO_GEAR_NATIVE_GEN2")
  if native then
    data.text = dofile(native .. "/rom_text.lua")
    data.gen2Text = dofile(native .. "/text.lua")
  end
  local ok, naming = pcall(require, "tests.fixture_data.gen2_rom_text_s7_c")
  if ok then
    require("tests.fixtures.gen2_naming").fill(data)
    local common = require("tests.fixtures.gen2_common_text").text()
    data.gen2Text = data.gen2Text or { labels = {} }
    for label, key in pairs(common.labels) do
      if not data.gen2Text.labels[label] then
        data.gen2Text.labels[label] = label
        data.gen2Text[label] = common[key]
      end
    end
    -- PackMenu reads the common ROM labels as well as the S7 menu text.
    -- Preserve the edition's own labels when a local import is available.
    data.text = require("tests.fixtures.gen2_rom_text").text(naming.text(data.text, version))
    data.text = require("tests.fixture_data.gen2_rom_text_s7_b").text(data.text, version)
    local menu = require("tests.fixture_data.gen2_rom_text_s7_e")
    for key, value in pairs(menu) do
      if type(value) == "string" and not data.text[key] then data.text[key] = value end
    end
  end
  if world then world.text = data.gen2Text end
end
