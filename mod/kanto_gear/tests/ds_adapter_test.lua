local DS = assert(loadfile("mod/kanto_gear/adapters/ds/init.lua"))()
for _, name in ipairs({ "battle", "stamps", "gear", "calendar" }) do
  assert(loadfile("mod/kanto_gear/adapters/ds/" .. name .. ".lua"))()(DS)
end
local function word(label) return label end
local Home = assert(loadfile("mod/kanto_gear/core/home_layout.lua"))()

do
  local ds = setmetatable({
    four = true, translate = function(key) assert(key == "DAY-CARE") return "PENSION" end,
    ids = { mapNumber = function(id) assert(id == "ROUTE_34") return 38 end },
    maps = { all = { [38] = { section = 34 } } },
    text = function(_, bank, section) assert(bank == 279 and section == 34) return "Route 34" end,
    locations = {}, data = { maps = {} },
  }, { __index = DS })
  ds:location("ROUTE_34_DAYCARE")
  ds:location("ROUTE_34")
  assert(ds.data.maps.ROUTE_34_DAYCARE.name == "PENSION")
  assert(ds.locations.ROUTE_34.name == "Route 34")
  local room=ds.data.maps.ROUTE_34_DAYCARE
  ds.translate=function(key) return key end
  ds:refreshLocationNames()
  assert(room.name=="DAY-CARE" and ds.locations.ROUTE_34_DAYCARE.name==room.name)
  assert(ds.locations.ROUTE_34.name=="Route 34")
end

do
  local Walk = assert(loadfile("mod/kanto_gear/features/walk.lua"))()
  local names = {[67]="CHERRYGROVE",[68]="CHERRYGROVE_POKEMART",[69]="CHERRYGROVE_POKECENTER_1F"}
  local ds = setmetatable({ four=true, translate=word, ids={map=function(n) return names[n] end},
    maps={all={[67]={kind=1},[68]={kind=4},[69]={kind=4}}},
    game={player={map=67},world={warps=function(_, n)
      assert(n==67)
      return {{x=555,z=391,map=68,anchor=0},{x=564,z=391,map=69,anchor=0},
        {x=556,z=391,map=69,anchor=256},{x=557,z=391,map=67,anchor=0},
        {x=552,z=391,map=68,anchor=0},{x=555,z=392,map=68,anchor=0}}
    end}}}, {__index=DS})
  local view={mapId=names[67],width=13,height=4,
    rows={"             ","             ","  +++      + ","............."}}
  local buildings=ds:buildingDoors(view,553,389)
  local sites=Walk.sites(buildings,word)
  assert(#sites==2 and sites[1].kind=="shop" and sites[1].x==2 and sites[1].y==2)
  assert(sites[2].kind=="center" and sites[2].x==11)
  local m={overview=view,sites=sites,walkLayout={left=0,top=0,tileSize=8,
    innerX=0,innerY=0,innerW=104,innerH=32}}
  local x,y,site=Walk.destination(m,92,8)
  assert(x==11 and y==2 and site==sites[2])
  assert(ds:buildingLabel(names[68])=="POKE MART" and ds:buildingLabel(names[69])=="POKEMON CENTER")
  assert(ds:buildingLabel("GOLDENROD_DEPARTMENT_STORE_1F")=="DEPARTMENT STORE")
  assert(ds:buildingLabel("VIOLET_GYM")=="GYM" and not ds:buildingLabel("GOLDENROD"))
  ds.game.player.map=69
  assert(not ds:buildingDoors(view,553,389))
  local preview=ds.game.world
  ds.game.world={}
  assert(#ds:buildingDoors(view,553,389,preview,67).warps==2)
  assert(not ds:buildingDoors(view,553,389,preview,69))
  ds.four=false
  assert(not ds:buildingLabel(names[69]) and not ds:buildingDoors(view,553,389))
end

do
  local checks = 0
  local ds = setmetatable({four=true, ids={map=tostring}, game={player={map=97},
    world={leadsOut=function(_, map, x, z)
      assert(map==97 and z==107)
      checks=checks+1
      if x==51 then return true,"left" end
      if x==60 then return true,"right" end
      if x==56 then return false,"down" end
      return true,nil
    end}}}, {__index=DS})
  local rows={{kind="warp", x=1,y=7},{kind="warp", x=10,y=7},
    {kind="warp", x=6,y=7},{kind="warp", x=5,y=7},{kind="sign", x=1,y=7}}
  ds:markExits({mapId="97", markers=rows},50,100)
  assert(checks==4 and rows[1].exit=="left" and rows[2].exit=="right")
  assert(not rows[3].exit and not rows[4].exit and not rows[5].exit)
  ds:markExits({mapId="98", markers=rows},50,100)
  local detached={{kind="warp",x=1,y=7}}
  ds.game.player.map=98
  ds:markExits({mapId="97", markers=detached},50,100,ds.game.world,97)
  assert(checks==5 and detached[1].exit=="left")
  ds.game.player.map=97
  ds.four=false
  ds:markExits({mapId="97", markers=rows},50,100)
  assert(checks==5)
end

do
  local Walk = assert(loadfile("mod/kanto_gear/features/walk.lua"))()
  local view = {mapId="192",width=32,height=32,
    rows={[8]=string.rep(".",13).."+    +.",[11]=string.rep(".",14).."+ "},markers={
    {kind="warp",x=13,y=7},{kind="warp",x=18,y=7},{kind="warp",x=19,y=2},
    {kind="warp",x=14,y=10},{kind="warp",x=2,y=7},
  }}
  local ds = setmetatable({four=true, ids={map=tostring}, game={player={map=192},
    world={leadsOut=function(_,_,x) return x~=2 end, tile=function(_,_,x,z)
      if z==2 then return 105 end
      if x==14 then return 106 end
      return 0x8000+107
    end}}}, {__index=DS})
  ds:markExits(view,0,0)
  local sites={}
  for _,row in ipairs(view.markers) do
    if row.escalator then sites[#sites+1]={kind="escalator",x=row.x,y=row.y,stairSide=row.stairSide} end
  end
  assert(#sites==3 and sites[3].x==14 and not view.markers[3].escalator)
  local m={overview=view,sites=sites,walkLayout={left=0,top=0,tileSize=9,
    innerX=0,innerY=0,innerW=288,innerH=288}}
  local x,y,site=Walk.destination(m,129,55)
  assert(x==13 and y==7 and site==sites[1])
  x,y,site=Walk.destination(m,159,55)
  assert(x==18 and y==7 and site==sites[2])
  assert(sites[1].stairSide==1 and sites[2].stairSide==-1 and sites[3].stairSide==1)
  -- Thor (849,479), accounting for the 20px left margin and the map origin.
  x,y,site=Walk.destination(m,(849-20)/5-8,479/5-39)
  assert(x==18 and y==7 and site==sites[2])
  x,y,site=Walk.destination(m,132,56)
  assert(x==13 and y==7 and site==sites[1])
  x,y,site=Walk.destination(m,176,56)
  assert(x==19 and y==6 and not site)
  m.sites={{kind="escalator",x=18,y=7}}
  x,y,site=Walk.destination(m,157,56)
  assert(x==17 and y==6 and not site)
  m.sites=sites
  m.precise=true
  x,y,site=Walk.destination(m,129,55)
  assert(x==14 and y==6 and not site)
end

local function adapter(four, native, count)
  local log = {}
  local game = { player = {} }
  if native then native.count = count end
  local self = setmetatable({ game = game, generation = four and 4 or 5, four = four, art = {}, readings = {},
    translate = word, syncScreens = function() end, data = { items = {}, moves = {} },
    save = { inventory = {}, party = { { moves = { { id = "CUT" } } } } },
    mod = { input = { tap = function(_, owner, key)
      assert(owner == game)
      log[#log + 1] = "press:" .. key .. ":" .. tostring(native.cursor)
    end }, battle = {
      snapshot = function() return { revision = 7 } end,
      submit = function(_, intent) log[#log + 1] = "submit:" .. intent.kind; return true end,
    } } }, DS)
  self.battleNative = function() return native end
  self.battle = function() return native and { revision = 7 } or nil end
  return self, log
end

do
  local picker = { forced = true, order = {2,1}, cursor = 2, page = "party", theirs = {} }
  local battle = { panel = picker }
  local ds, inputs = adapter(true, battle)
  local snapshot = { prompt = "party", canSwitch = true, canUseItem = false,
    party = { {canSwitch = true}, {canSwitch = false} } }
  ds:syncPanel(snapshot)
  assert(ds.panel.index == 2 and ds.panel.battleOrder[1] == 2)
  local kind, intent = ds:pressPanel("a")
  assert(kind == "switch" and intent.slot == 1 and snapshot.party[1].canSwitch)
  ds.panel.index = 1
  assert(not ds:pressPanel("a") and ds.panel.notice=="NOT NOW")
  for reason,label in pairs({
    ["it is an Egg"]="EGG",["it has fainted"]="FAINTED",["it was already chosen"]="ALREADY CHOSEN",
    ["it is already in battle"]="IN BATTLE",["the Pokemon in battle can't leave"]="TRAPPED",
    ["can't switch in this battle"]="NO SWITCHING",
  }) do
    snapshot.party[2].switchReason=reason
    assert(not ds:pressPanel("a") and ds.panel.notice==label)
  end
  ds:pressPanel("b")
  assert(#inputs == 0)
  picker.forced, battle.between = false, true
  function picker:keypressed(key) self.chosen = key .. self.cursor end
  ds:syncPanel(snapshot)
  ds.panel.index = 1
  ds:pressPanel("a")
  assert(picker.chosen == "z1")
  ds:pressPanel("b")
  assert(#inputs == 1)
  picker.chosen, battle.panel = nil, {}
  ds:pressPanel("a")
  ds:pressPanel("b")
  assert(not picker.chosen and #inputs == 1)
  battle.panel, picker.theirs[2] = picker, true
  ds:syncPanel(snapshot)
  assert(not ds.panel.battleOrder and not ds.panel.partySource)
end

do
  local ds=adapter(true,{})
  local snap={prompt="menu",double=true,active=0,canUseItem=true,items={}}
  for _,choice in ipairs({"party","item"}) do
    snap.active=0
    assert(ds:openPanel(choice,snap))
    if choice=="item" then ds:showPanel(ds:partyPanel({id="POTION"},ds.panel)) end
    ds:syncPanel(snap)
    assert(ds.panel and ds.panel.kind=="party")
    snap.active=2
    ds:syncPanel(snap)
    assert(not ds.panel)
  end
end

-- The live field appearance is independent of the trainer card sprite.
do
  local ds = adapter(true)
  local p, world = {sprite=97}, {}
  ds.game.player, ds.game.world = p, world
  ds.travel = { sprite=function(player) return player.travel=="bike" and 98 or player.sprite end }
  ds.costume = {
    worn=function(player) return player.rocket end,
    dress=function(game,hero)
      assert(not game.world.pose or game.world.pose.suit)
      hero.sprite=game.world.pose and game.world.pose.sprite or 259
    end
  }
  assert(ds:mapSprite()==97)
  p.rocket=true
  assert(ds:mapSprite()==259)
  world.pose={sprite=408,suit=true}
  assert(ds:mapSprite()==408)
  p.travel="bike"
  assert(ds:mapSprite()==98)
  p.travel=nil
  world.pose={sprite=201}
  assert(ds:mapSprite()==97)
  world.pose=nil
  local attempted={}
  function ds:drawSprite(_,sprite)
    attempted[#attempted+1]=sprite or "default"
    return not sprite
  end
  assert(ds:drawPlayer(nil,0,0,1,true) and attempted[1]==259 and attempted[2]=="default")
  assert(ds:drawPlayer(nil,0,0,1,false) and attempted[3]=="default")
  ds.four=false
  assert(not ds:mapSprite())
end

local black, log = adapter(false, { mode = "commands", cursor = 1 }, 4)
assert(black:battlePrompt() == "menu")
assert(black:submitBattle({ kind = "menu", choice = "fight", revision = 7 }) and log[1] == "submit:menu")

black, log = adapter(false, { mode = "moves", cursor = 1 }, 2)
assert(black:battlePrompt() == "moves")
assert(adapter(false, { mode = "moves", picks = {} }):battlePrompt() == nil)
assert(adapter(false, { mode = "bag" }):battlePrompt() == nil)

local gold = adapter(true, { phase = "choose", menu = "field" })
assert(gold:battlePrompt() == "menu")
assert(adapter(true, { phase = "choose", menu = "command" }):battlePrompt() == "menu")
assert(adapter(true, { phase = "choose", menu = "moves" }):battlePrompt() == "moves")
assert(adapter(true, { phase = "choose", menu = "moves", panel = {} }):battlePrompt() == nil)
assert(adapter(true, { phase = "choose", menu = "moves", emptyPP = 1 }):battlePrompt() == nil)
assert(adapter(true, { phase = "script", menu = "field" }):battlePrompt() == nil)
gold, log = adapter(true, { phase = "choose", menu = "field" })
assert(gold:submitBattle({ kind = "menu", choice = "fight", revision = 7 }) and log[1] == "submit:menu")

assert(gold:toolUnlocked({ move = "CUT" }) and not gold:toolUnlocked({ move = "FLY" }))
do
  local theme={}
  assert(loadfile("mod/kanto_gear/core/field_tools.lua"))()(theme)
  local icons=assert(loadfile("mod/kanto_gear/ui/skins/icon_art.lua"))()
  local moves={milk_drink="MILK_DRINK",rock_climb="ROCK_CLIMB",chatter="CHATTER"}
  local test=adapter(true)
  for _,def in ipairs(theme.fieldTools.widgets) do
    if moves[def.action] then
      assert(def.gen==4 and def.move==moves[def.action] and icons[def.icon])
      local mon={moves={{id=def.move}}}
      test.save.party={mon}
      assert(test:toolUnlocked(def))
      mon.isEgg=true
      assert(not test:toolUnlocked(def))
      moves[def.action]=nil
    end
  end
  assert(not next(moves))
end
assert(not gold:toolUnlocked({ item = "BICYCLE" }))
gold.save.inventory.BICYCLE = 1
assert(gold:toolUnlocked({ item = "BICYCLE" }))

gold.data = { pokemon = {}, moves = {
  WRING_OUT = { type = "NORMAL", power = 0, accuracy = 100 }, COIL = { type = "POISON", power = 0 },
  EMBER = { type = "FIRE", power = 40, accuracy = 100 } } }
local shown = gold:prepareBattle({ moves = { { id = "WRING_OUT", power = 1, accuracy = 100 },
  { id = "COIL", power = 0, accuracy = 0 }, { id = "EMBER" } } }).moves
assert(shown[1].power == 0 and shown[1].accuracy == 100, "a varying power is not shown as 1")
assert(shown[2].accuracy == nil, "a move that cannot miss has no accuracy")
assert(shown[3].power == 40 and shown[3].type == "FIRE")

local catalog = { packages = { map = { installed = true }, bag = { installed = true } },
  surfaces = { map_app = { package = "map" }, bag_app = { package = "bag" } } }
local layout = { tiles = { { id = "map_app", page = 1, column = 1, row = 1 },
  { id = "bag_app", page = 1, column = 4, row = 1 } } }
assert(#Home.tiles(layout, catalog, 1) == 2)
catalog.surfaces.map_app.unsupported = true
assert(#Home.tiles(layout, catalog, 1) == 1 and #layout.tiles == 2,
  "an unsupported app leaves the screen but keeps its saved slot")
catalog.surfaces.map_app.unsupported = nil
assert(#Home.tiles(layout, catalog, 1) == 2)

love = { timer = { getTime = function() return 0 end } }
do
  local ds = adapter(true)
  ds.game.adopted = true
  local phone = { player = ds.game.player }
  ds.game.phone = phone
  local cards, contacts, opened = { "phone" }, {}, {}
  for i = 0, 6 do contacts[i+1] = { id = i, name = tostring(i), canCall = true } end
  ds.mod.world = {
    gear = function() return { contacts = contacts, cards = cards, ringing = phone.ring and phone.ring.contact } end,
    openGear = function(_, card, id) opened[#opened+1] = { card, id }; return true end,
  }
  assert(not ds:openGearMap())
  local page = assert(loadfile("mod/kanto_gear/ui/pages/pokegear.lua"))()
  local function trip(enabled)
    local grid = ds:gearView(ds:gearDevice(), nil, nil, enabled).pokegearModel
    return page.hit(grid, 175, 190)
  end
  assert(not trip(true), "locked map")
  cards[2] = "map"
  assert(not trip(false) and trip(true) == "travel")
  local device = ds:gearDevice("phone")
  local function view() return ds:gearView(device).pokegearModel end
  ds:applyGear(device, view(), "contact", contacts[1])
  assert(device.contact == 0)
  phone.ring = { contact = 6 }
  assert(not trip(true), "incoming call")
  local first = phone.ring
  local model = view()
  assert(model.phonePage == 2 and not device.contact and model.phone.rows[7].selected)
  ds:applyGear(device, model, "contact", contacts[1])
  assert(not device.contact and not ds:openGearMap())
  ds:applyGear(device, model, "contact", contacts[7])
  assert(view().phone.submenu.entries[1] == "ANSWER")
  phone.ring = { contact = 6 }
  ds:applyGear(device, model, "submenu", 1)
  assert(#opened == 0 and not ds:answerCall(first))
  assert(ds:answerCall(phone.ring) and opened[1][1] == "phone" and opened[1][2] == nil)
  phone.ring = nil
  ds:applyGear(device, view(), "contact", contacts[1])
  ds:applyGear(device, view(), "submenu", 1)
  assert(opened[2][2] == 0 and ds:openGearMap() and opened[3][1] == "map")
end
local reason, used
local facade = { four = true, generation = 4, game = {}, art = {}, visited = {}, readings = {}, translate = word, save = { player = { name = "GOLD", id = 7 },
  inventory = {}, bagOrder = {}, party = {} }, data = { pokemon = { PIDGEY = { types = { "NORMAL" } } },
  constants = { badges = { { id = "ZEPHYRBADGE" } } } }, mod = { world = {
    isBusy = function() return reason ~= nil, reason end,
    describe = function(_, kind, id) return { id = id, name = kind .. " " .. id, description = "TEXT" } end,
    bag = function() return { { id = "MEDICINE", items = { { id = "POTION", count = 3, usable = true } } },
      { id = "BALLS", items = { { id = "POKE_BALL", count = 5, usable = false } } } } end,
    useItem = function(_, id, opts) used = id .. ":" .. tostring(opts and opts.slot); return true end,
    mapOverview = function() return { mapId = "ROUTE_30", width = 6, height = 5, x0 = 2, y0 = 1,
      rows = { "      ", "  ....", "  ....", "  ....", "  ...." }, markers = {
        { kind = "trainer", x = 4, y = 2, defeated = true, id = "ROUTE_30_obj_3", name = "Youngster Joey", facing = "left", sprite = 12 }, { kind = "trainer", x = 5, y = 3, defeated = false } } } end,
  } } }
setmetatable(facade, DS)
facade.mons = {}
for _, case in ipairs({ { nil, false }, { "moving", false }, { "dialog", true }, { "menu", true } }) do
  reason = case[1]
  assert(facade:busy() == case[2], tostring(case[1]))
end
local mon = facade:mon({ species = 16 }, { species = "PIDGEY", level = 9, hp = 5, maxHp = 9, gender = "female", nature = "LONELY",
  ability = "KEEN_EYE", form = 0, friendship = 70, ivs = { hp = 1, attack = 2, defense = 3, speed = 4, specialAttack = 5, specialDefense = 6 },
  experience = { now = 750, level = 729, next = 1000, progress = 0.25 } })
assert(mon.experience == 750 and mon.expLow == 729 and mon.expHigh == 1000 and mon.expProgress == 0.25)
assert(mon.gender == "F" and mon.nature == "nature LONELY" and mon.ability == "ability KEEN_EYE" and mon.abilityDescription == "TEXT")
assert(mon.ivs.spa == 5 and mon.ivs.spe == 4 and mon.evs == nil)
local egg = facade:mon({ species = 16 }, { species = "PIDGEY", level = 1, isEgg = true })
assert(egg.nature == nil and egg.expHigh == nil and egg.isEgg)

do
  local Details = dofile("mod/kanto_gear/models/summary_details.lua")
  local player = { eggSteps = 240, party = {
    { species = 16, pokerus = 18, ability = 40 },
    { species = 16, egg = true, eggCycles = 3, pokerus = 18 },
    { species = 16, egg = true, eggCycles = 0 },
  } }
  local rows = { { species = "PIDGEY" }, { species = "PIDGEY", isEgg = true }, { species = "PIDGEY", isEgg = true } }
  facade.mod.world.party = function() return rows end
  local native = { left = function(_, p, record)
    assert(p == player)
    return 256 + 230 - p.eggSteps + math.ceil(record.eggCycles / 2) * 230
  end }
  dofile("mod/kanto_gear/adapters/ds/daycare.lua")(DS, function(path)
    if path == "src.core.game4.field.Egg" then return native end
  end)
  facade:refreshParty(player)
  local lead, second, third = unpack(facade.save.party)
  local info = Details.egg(second, 4)
  assert(info.steps == 706 and info.cycles == 3 and Details.egg(third, 4).steps == 246)
  assert(lead.pokerus == 18 and second.pokerus == nil)
  -- Tied eggs hatch one cycle apart. Advancing the estimate cannot
  -- spend real steps, change live counters or hatch either party member.
  player.party[3].eggCycles = 3
  native.left = function(_, p, record)
    return p.eggSteps == 0 and 230 or 246
  end
  native.step = function(_, p)
    assert(p ~= player and p.eggSteps == 229)
    for _, mon in ipairs(p.party) do
      if mon.egg then
        if mon.eggCycles == 0 then return true end
        mon.eggCycles = math.max(0, mon.eggCycles - 2)
      end
    end
  end
  native.due = function(p)
    for i, mon in ipairs(p.party) do
      if mon.eggCycles == 0 then return mon, i end
    end
  end
  facade:refreshParty(player)
  assert(second.hatchSteps == 706 and third.hatchSteps == 936)
  assert(player.eggSteps == 240 and player.party[2].eggCycles == 3 and player.party[3].eggCycles == 3)
  native = nil
  player.party[1].pokerus = 16
  player.party[3].egg, rows[3].isEgg = nil, false
  facade:refreshParty(player)
  assert(lead.pokerus == 16 and second.hatchSteps == 525)
  assert(not Details.egg(third, 4) and not third.hatchSteps and not third.eggCycles)
  facade.mod.world.party, facade.save.party = nil, {}
end

do
  local handler, count = nil, 0
  local player = { daycare = {} }
  local display = { ds = { four = true, player = function() return player end },
    notify = function(notice) assert(notice.key == "daycare:egg"); count = count + 1 end }
  local session = { active = true, game = { save = {} } }
  local mod = { events = { on = function(_, event, fn)
    assert(event == "breeding.egg_created")
    handler = fn
  end } }
  dofile("mod/kanto_gear/runtime/notice_sources.lua")({ translate = word }, nil, display, mod, session)
  handler() -- gift
  display.pollNoticeSources(1)
  assert(count == 0)
  player.daycare.egg = 77
  display.pollNoticeSources(2)
  handler() -- another gift while a real egg waits
  display.pollNoticeSources(3)
  assert(count == 1)
  player.daycare.egg = nil
  handler() -- collected
  display.pollNoticeSources(4)
  assert(count == 1)
  player.daycare.egg = 77
  display.pollNoticeSources(5)
  assert(count == 2)
  player = { daycare = { egg = 77 } }
  display.pollNoticeSources(6)
  assert(count == 3, "a different slot owns its own notices")
  display.ds = nil
  handler()
  assert(count == 4)
end

facade:refreshBag({ badgeSet = { ["0"] = true } })
assert(facade.save.inventory.POTION == 3 and facade.save.bagOrder[2] == "POKE_BALL" and facade.save.inventory.ZEPHYRBADGE == 1)
assert(facade:useItem("POTION") and used == "POTION:nil")
assert(facade:useItem("POTION", 2) and used == "POTION:2")
assert(not facade:useItem("POKE_BALL") and used == "POTION:2", "an item without a field use never reaches the game")

love = love or { timer = { getTime = function() return 0 end } }
facade.world = facade.world or { map = { id = "ROUTE_30" } }
facade:overview()
do
  local maps = { "ROUTE_30", "HOUSE", "GATE" }
  local reads, original = 0, facade.readMap
  facade.readMap = function(self, id)
    reads = reads + 1
    return original(self, id)
  end
  assert(not facade:prepareStampGroup(maps) and reads == 1 and facade.readings.HOUSE)
  assert(facade:prepareStampGroup(maps) and reads == 2 and facade.readings.GATE)
  assert(facade:prepareStampGroup(maps) and reads == 2)
  facade.readMap = nil
end
-- NPC gifts use their own receipts and the live actor, not bag stock.
do
  local ds=adapter(true)
  local p={map=169,flags={}}
  local rod,balls={id=4,script=2,x=4,z=15},{id=6,script=3,x=1,z=18}
  local actors={[4]=rod,[6]=balls}
  ds.game.player,ds.game.adopted=p,true
  ds.game.world={object=function(_,_,n) return actors[n] end,
    objects=function() return {actors[4],balls} end,level=function() return true end}
  ds.mod.world={isBusy=function() return false end}
  ds.origin={x=0,y=0,mapId="169"}
  ds.ids={mapNumber=tonumber,map=tostring}
  ds.inventory={count=function() return 5 end}
  ds.records={name=function(_,_,n) return n end}
  ds.data.items={[445]={name="Rod"},[494]={name="Ball"}}
  ds.reading=function() return {} end
  ds.route={plan=function(_,_,target) return {face=true,actor=target.actor} end}
  local function rows() return ds:areaRows({"169"})[2] end
  local pair=rows()
  assert(#pair==2 and not pair[2].done and pair[2].label=="Ball x2")
  rod.x=5
  assert(ds:pickupRoute(pair[1]).actor==rod and rows()[1].x==5)
  local allowed={items=true,area_map=true,gifts=true}
  local session={mapId="ROAD",discoveryPolicy={mode="guide"}}
  local display={ds=ds,knownMap=function() return true end,caveMask=function() return false end,walkField={}}
  local targets=dofile("mod/kanto_gear/runtime/travel_targets.lua")(display,{},session,function(k) return allowed[k] end)
  local target=targets.pickup(pair[1])
  assert(target and not target.npc and ds:arrivalInteraction(target).actor==rod)
  allowed.gifts=false
  assert(not targets.pickup(target))
  allowed.gifts=true
  target.actorId="169_obj_6"
  assert(not ds:arrivalInteraction(target))
  target.actorId=pair[1].actorId
  session.mapId="169"
  display.caveMask=function() return true end
  assert(not targets.pickup(target))
  p.flags["117"]=true
  assert(rows()[1].done and not ds:pickupRoute(pair[1]) and not ds:arrivalInteraction(target))
  p.flags["117"]=nil
  actors[4]={id=4,script=2,x=5,z=15}
  assert(not ds:pickupRoute(pair[1]))
  actors[4].script=99
  assert(#rows()==1 and rows()[1].npc==balls)
  ds.game.world.objects=function() return {} end
  assert(not rows()[1].available and not ds:pickupRoute(pair[2]))
end
-- Both mail rewards survive a full bag, including the reverse order.
do
  local ds=adapter(true)
  local p={map=35,flags={},party={},inventory={},vars={}}
  ds.game.player=p
  ds.game.cart={member=function() return string.char(21,0) end}
  ds.data.pokemon={}
  local actor={x=2,z=3}
  ds.game.world={object=function(_,map,n)
    actor.id,actor.script=n,map==35 and 2 or 1
    return actor
  end,objects=function() return {actor} end,bounds=function() return 0,0 end}
  ds.ids={mapNumber=tonumber}
  ds.inventory={count=function(_,id) return p.inventory[tostring(id)] or 0 end}
  ds.records={name=function(_,_,n) return n end}
  ds.data.items={[371]={name="TM44"},[45]={name="HP Up"},[216]={name="Exp. Share"},[478]={name="Red Scale"}}
  ds.reading=function() return {} end
  local function reward(map)
    p.map=map
    return ds:areaRows({tostring(map)})[2][1]
  end
  for stage=2,5 do
    p.vars["16660"]=stage
    local tm,hp=reward(35),reward(101)
    assert(tm.done==(stage==3 or stage==5) and hp.done==(stage>=4))
    assert(tm.available~=tm.done and hp.available~=hp.done)
  end
  p.inventory["216"]=1
  assert(not reward(143).done and not reward(143).available)
  p.flags["201"]=true
  p.inventory["478"]=1
  assert(reward(143).available and reward(143).needsItemName=="Red Scale")
  ds:updateOfferProgress(p)
  local key=ds.progressKey
  ds:updateOfferProgress(p)
  assert(ds.progressKey==key)
  p.inventory["478"]=nil
  ds:updateOfferProgress(p)
  assert(ds.progressKey~=key and not reward(143).available)
  key=ds.progressKey
  p.vars["16535"]=3
  ds:updateOfferProgress(p)
  assert(ds.progressKey~=key)
end

-- A box swap can change Blackthorn's Dragonair eligibility without
-- changing species, item, health, friendship or the number of boxed mons.
do
  local ds=adapter(true)
  local p={party={{species=148,gender=0}},box={{species=148,gender=1}},contacts={}}
  local function revision()
    ds:updateOfferProgress(p)
    return ds.progressKey
  end
  local before=revision()
  p.party[1],p.box[1]=p.box[1],p.party[1]
  assert(revision()==before+1, "female Dragonair makes the trade available")
  assert(revision()==before+1)
  p.party[1],p.box[1]=p.box[1],p.party[1]
  assert(revision()==before+2, "returning the female to storage closes the trade")
  p.contacts["1"]=true
  assert(revision()==before+2, "unrelated phone numbers do not invalidate the album")
  for _,number in ipairs({"33","38"}) do
    local old=revision()
    p.contacts[number]=true
    assert(revision()==old+1)
    p.contacts[number]=nil
    assert(revision()==old+2)
  end
end

-- A visible offer must refresh even if the player never taps again.
do
  local display={explorer={},home={}}
  local session={page="LOCAL"}
  dofile("mod/kanto_gear/runtime/progress.lua")(nil,nil,nil,nil,nil,nil,nil,nil,display,nil,nil,nil,nil,session)
  display.syncOfferProgress("male")
  session.dirty=false
  local snapshot={}
  display.explorer.data=snapshot
  display.syncOfferProgress("male")
  assert(display.explorer.data==snapshot and not session.dirty)
  display.syncOfferProgress("female")
  assert(not display.explorer.data and session.dirty)
  session.page,session.dirty="HOME",false
  display.home.widgetCache={model={}}
  display.syncOfferProgress("male")
  assert(display.home.widgetCache and not session.dirty)
  display.home.widgetCache.model.stamps={}
  display.syncOfferProgress("female")
  assert(not display.home.widgetCache and session.dirty)
  session.page,session.dirty="ACHIEVEMENTS",false
  display.syncOfferProgress("male")
  assert(session.dirty)
end

-- A caught Onix is not evidence that the Violet trade happened.
do
  local ds=adapter(true)
  local p={map=162,flags={},party={{species=69,egg=true}},caught={["95"]=true}}
  local npc={id=1,script=2,x=3,z=7}
  ds.game.player=p
  ds.game.world={object=function() return npc end,objects=function() return {npc} end,
    bounds=function() return 1,2 end}
  ds.game.cart={member=function(_,path,id)
    assert(path=="a/1/1/2" and (id==0 or id==12))
    return string.char(95)..string.rep(string.char(0),75)..string.char(69,0)
  end}
  ds.ids={mapNumber=tonumber}
  ds.records={name=function(_,_,n) return tostring(n) end}
  ds.data.pokemon=setmetatable({}, {__index=function(_,id) return {name=id} end})
  ds.reading=function() return {} end
  local function rows() return ds:areaRows({tostring(p.map)})[4] end
  local trade=rows()[1]
  assert(trade.trade and trade.species=="95" and trade.needsSpecies=="69")
  assert(not trade.available and not trade.done and trade.x==2 and trade.y==5)
  p.party[1].egg=nil
  assert(rows()[1].available)
  p.flags["113"]=true
  assert(rows()[1].done and not rows()[1].available)
  npc.script=3
  assert(#rows()==0)
  local progress=dofile("mod/kanto_gear/features/achievements.lua")
  p.map,npc.script,npc.id=402,5,2
  local section=progress.section(rows(),4,{save={}})
  assert(#section.rows==4 and section.total==2 and section.done==0)
  p.flags["375"]=true
  section=progress.section(rows(),4,{save={}})
  assert(#section.rows==2 and section.done==1 and section.rows[1].receiptOnly and not section.rows[1].species)
  p.map=536
  ds.game.cart.version="heartgold"
  p.caught["23"]=true
  section=progress.section(rows(),4,{save={}})
  assert(section.optional==3 and section.bonusDone==1 and section.total==0)
  assert(rows()[2].species=="23")
  ds.game.cart.version="soulsilver"
  assert(rows()[2].species=="27")
  assert(progress.section(rows(),4,{save={}}).bonusDone==0)
  p.caught["27"]=true
  assert(progress.section(rows(),4,{save={}}).bonusDone==1)
  ds.four=false
  assert(#rows()==0)
end

-- The English Johto entries are in adjacent banks. Check the lazy
-- lookup for each cartridge independently, even with the same species.
do
  for version,bank in pairs({heartgold=803,soulsilver=804}) do
    local ds=adapter(true)
    ds.game.cart={version=version}
    ds.text=function(_,source,number)
      assert(number==249)
      return tostring(source)
    end
    local entry=ds:research(249,{}).dexEntry
    assert(entry.text==tostring(bank) and entry.kind=="816")
  end
end

local trainers = facade:areaRows({ "ROUTE_30" })[1]
assert(#trainers == 2 and trainers[1].done and not trainers[2].done and trainers[1].id ~= trainers[2].id)
assert(trainers[1].x == 2 and trainers[1].y == 1)
assert(trainers[1].id == "ROUTE_30_obj_3" and trainers[1].label == "Youngster Joey" and trainers[1].sprite == 12
  and trainers[1].facing == "left" and trainers[2].label == "TRAINER")

facade.world = { map = { id = "ROUTE_30" } }
facade.region = function() return "johto" end
facade.townMap = function() return { image = {}, width = 360, height = 136, x = 100, y = 50, places = {
  { mapId = "ROUTE_30", name = "Route 30", x = 100, y = 50, width = 8, height = 96, fly = false },
  { mapId = "VIOLET_CITY", name = "Violet City", x = 60, y = 50, fly = true, visited = true },
  { mapId = "AZALEA_TOWN", name = "Azalea Town", x = 60, y = 100, fly = false, visited = false },
  { mapId = "PEWTER_CITY", name = "Pewter City", x = 300, y = 50, fly = true, visited = true } } } end
local model = facade:regionModel("Route 30")
assert(model.width == 208 and #model.flyPoints == 2 and model.playerX == 100)
do
  local page=dofile("mod/kanto_gear/ui/pages/region_map.lua")
  local state={selected=true}
  assert(model.bothRegions and page.tap(state,model,115,199,false)=="mode")
  local other=facade:regionModel("Route 30",nil,state.sheet)
  assert(other.region=="KANTO" and not other.playerX and not other.playerY)
  assert(other.pick(132,50).id=="PEWTER_CITY" and not state.selected)
  assert(page.tap(state,other,112,199,true)==nil)
  assert(page.tap(state,other,191,199,true)=="mode" and state.fly and not state.sheet)
  assert(page.tap(state,model,44,199,true)=="mode" and not state.fly and state.sheet=="johto")
  local read=facade.townMap
  facade.townMap=function()local m=read();m.width=208;return m end
  local limited=facade:regionModel("Route 30",nil,"kanto")
  assert(not limited.bothRegions and limited.region=="JOHTO" and limited.playerX==100)
  facade.townMap=function()
    local m=read()
    m.width=232
    m.places[4]={mapId="INDIGO_PLATEAU",x=220,y=60,fly=true,visited=true}
    return m
  end
  local partial=facade:regionModel("Route 30")
  assert(not partial.bothRegions and partial.width==232 and partial.pick(220,60).flyable)
  local intermediate=facade.townMap
  facade.townMap=function()local m=intermediate();m.width=360;return m end
  local expanded=facade:regionModel("Route 30",nil,"fly")
  assert(expanded.width==232 and expanded.key~=model.key and expanded.pick(220,60,true).flyable)
  facade.townMap=read
  local full=facade:regionModel("Route 30",nil,"fly")
  assert(full.width==360 and full.key~=expanded.key and full.pick(300,50,true).flyable)

  local p={map=76,mapUnlock=2,flags={["280"]=true},pass=1}
  local ds=setmetatable({game={player=p,adopted=true},four=true,ids={map=tostring},
    region=function(_,id)return id=="59" and "kanto" or "johto" end,
    inventory={count=function(player,item)assert(item==480);return player.pass end}},{__index=DS})
  assert(ds:railDirection(59)=="east" and not ds:railDirection(76))
  p.map=59
  assert(ds:railDirection(76)=="west")
  p.pass=0
  assert(not ds:railDirection(76))
  p.pass,p.flags["280"]=1,nil
  assert(not ds:railDirection(76))
  p.flags["280"],p.mapUnlock=true,1
  assert(not ds:railDirection(76))
end
assert(model.pick(63, 52).flyable and not model.pick(60, 98).flyable and model.pick(60, 98).flyPoint)
assert(not model.pick(100, 50).flyPoint and model.pick(150, 120) == nil and model.pick(100, 94).id == "ROUTE_30")
do
  local path="src.core.game4.field.Spawns"
  local old=package.loaded[path]
  local ds=setmetatable({four=true,ids={mapNumber=function(id) return id=="ROUTE_26" and 30 or 280 end},
    region=facade.region,world=facade.world,townMap=DS.travelAtlas,
    mod={world={townMap=function()
      local map=facade.townMap()
      table.insert(map.places,{mapId="ROUTE_26",name="Route 26",x=220,y=72,fly=true,visited=true})
      table.insert(map.places,{mapId="POKEATHLON_DOME",name="Park",x=24,y=24,fly=true,visited=true})
      return map
    end}}},{__index=DS})
  package.loaded[path]={town=function(n) assert(n==280 or n==30) end}
  local route=ds:regionModel("Route 30",nil,"kanto")
  assert(route.pick(52,72,false).id=="ROUTE_26" and not route.pick(52,72,true).flyPoint)
  local park=ds:regionModel("Route 30")
  assert(#park.flyPoints==2)
  for _,x in ipairs({24,31}) do
    local walk=park.pick(x,24,false)
    assert(walk.id=="NATIONAL_PARK" and walk.name=="Park" and not walk.flyPoint)
    assert(not park.pick(x,24,true).flyable)
  end
  package.loaded[path].town=function() return 1 end
  assert(ds:regionModel("Route 30").pick(24,24,true).flyable)
  package.loaded[path]=old
end
facade.world.map.id="ROOM"
model=facade:regionModel("Day Care")
assert(model.pick(101,51,false).id=="ROOM" and model.pick(101,51,true).id=="ROUTE_30")
assert(model.pick(100,58,false).id=="ROUTE_30")
facade.world.map.id="ROUTE_30"
facade.region = function() return "kanto" end
model = facade:regionModel("Route 30")
assert(model.width == 192 and model.playerX == -68 and model.pick(132, 50).id == "PEWTER_CITY")

-- Spiky-eared Pichu has the same personal data as regular Pichu.
do
  local path="src.core.game4.Forms"
  local old=package.loaded[path]
  package.loaded[path]={valid=function(_,form) return form==1 and 1 or 0 end,
    index=function(number) return number end}
  local ds=adapter(true)
  local base={index=172,evolutions={{species="PIKACHU"}},types={"ELECTRIC"}}
  ds.data={pokemon={PICHU=base}}
  ds.formRows={}
  ds.buildForm=function() error("unexpected personal record") end
  local ear=ds:formData("PICHU",1)
  assert(ear.index==172 and ear.types==base.types and #ear.evolutions==0)
  assert(ds:formData("PICHU",0).evolutions[1].species=="PIKACHU")
  assert(ds:formData("PICHU",1)==ear and ds:formData("PICHU",2)==base)
  ds.four=false
  assert(ds:formData("PICHU",1)==base)
  package.loaded[path]=old
end

-- Keep the species ID while reading a different form's personal data.
do
  local path="src.core.game4.Forms"
  local old=package.loaded[path]
  package.loaded[path]={valid=function(_,f) return f==2 and f or 0 end,
    index=function(_,f) assert(f==2) return 500 end}
  local ds=adapter(true)
  ds.game.cart={version="heartgold"}
  ds.number=function() return 413 end
  ds.records={species=function(_,number,form)
    assert(number==413)
    return {types={"BUG",form==2 and "STEEL" or "GRASS"},baseStats={attack=form==2 and 69 or 59},
      catchRate=form==2 and 0 or 45,baseExp=10}
  end,name=function(_,_,id) return tostring(id) end}
  ds.inventory={canTeach=function(_,item,m) return item==328 and m.form==2 end,move=function() return 33 end}
  ds.levelMoves=function(_,id) return {id} end
  ds:buildData()
  local basic=ds.data.pokemon.WORMADAM
  local trash=ds:formData("WORMADAM",2)
  assert(trash.index==413 and trash.type2=="STEEL" and trash.baseStats.attack==69)
  assert(trash.catchRate==45 and trash.learnset[1]==500 and trash.tmhm[1]=="33")
  assert(ds:formData("WORMADAM",2)==trash and ds:formData("WORMADAM",9)==basic)
  assert(basic.type2=="GRASS" and basic.learnset[1]==413 and #basic.tmhm==0)
  ds.four=false
  assert(ds:formData("WORMADAM",2)==basic)
  package.loaded[path]=old
end

do
  local dexModule="src.core.game4.dex.Data"
  local old=package.loaded[dexModule]
  local loads=0
  package.loaded[dexModule]={new=function()
    loads=loads+1
    return {number=function(_,national,id)
      assert(not national)
      return id==155 and 4 or 0
    end}
  end}
  local ds=adapter(true)
  ds.game.adopted=true
  local numbers=ds:johtoNumbers()
  assert(numbers[155]==4 and not numbers[493] and ds:johtoNumbers()==numbers and loads==1)
  assert(not adapter(false):johtoNumbers())
  package.loaded[dexModule]=old
  ds.save.pokedex={seen={},caught={}}
  ds.records={name=function(_,_,id) return tostring(id) end}
  local p={seen={["155"]=true},caught={}}
  ds:refreshDex(p)
  local revision=ds.dexRevision
  ds:refreshDex(p)
  assert(ds.dexRevision==revision and ds.save.pokedex.seen["155"])
  p.caught["155"]=true
  ds:refreshDex(p)
  assert(ds.dexRevision~=revision and ds.save.pokedex.caught["155"])
  revision=ds.dexRevision
  p.seenForms={["413"]={2}}
  ds:refreshDex(p)
  assert(ds.dexRevision~=revision)
  revision=ds.dexRevision
  ds:refreshDex(p)
  assert(ds.dexRevision==revision)
  p.seenForms["413"][2]=1
  ds:refreshDex(p)
  assert(ds.dexRevision~=revision)
end

-- Both type filters must describe one recorded form. Keep the native
-- ordering, disallow seen-only matches and never edit the active query.
do
  local ds=adapter(true)
  local book={search=function(_,national,q)
    assert(national and q.order==1 and q.body==4)
    if q.type1==17 and q.type2==17 then return {25,413,492,81} end
    return {25,81}
  end}
  ds.dexReader=function() return book end
  ds.records={types={[4]="GROUND",[6]="BUG",[8]="STEEL",[12]="GRASS"}}
  ds.dexForms=function(_,species)
    assert(species=="WORMADAM")
    return {{form=1},{form=2}}
  end
  ds.formData=function(_,_,form) return {type1="BUG",type2=form==1 and "GROUND" or "STEEL"} end
  local q={order=1,body=4,type1=6,type2=8}
  local numbered={[413]={caught=true,species="WORMADAM"},[492]={caught=false}}
  local ids,choices=ds:dexMatches(true,q,numbered)
  assert(table.concat(ids,",")=="25,413,81" and choices[413].matchIndex==2)
  assert(q.type1==6 and q.type2==8 and choices[413].look.form==2)
  q.type1=4
  assert(#ds:dexMatches(true,q,numbered)==2)
  q.type1,q.type2=11,17
  assert(#ds:dexMatches(true,q,numbered)==2)
end

do
  local dexModule="src.core.game4.dex.Data"
  local old=package.loaded[dexModule]
  package.loaded[dexModule]={new=function(_,p)
    return {
      seen=function(_,id) return id==201 and p.seen end,
      forms=function()
        local rows={}
        for _,id in ipairs(p.seenForms["201"]) do rows[#rows+1]={form=id,name=121} end
        return rows
      end,
    }
  end}
  local ds=adapter(true)
  ds.game.adopted=true
  ds.number=function() return 201 end
  assert(not ds:dexForms("UNOWN"))
  ds.game.player={seen=true,seenForms={["201"]={25,0,26}}}
  local rows=ds:dexForms("UNOWN")
  assert(rows[1].label=="Z" and rows[2].label=="A" and rows[3].label=="!")
  assert(ds:dexForms("UNOWN")==rows)
  table.insert(ds.game.player.seenForms["201"],27)
  assert(ds:dexForms("UNOWN")[4].label=="?")
  ds.game.player={seen=true,seenForms={["201"]={2}}}
  assert(ds:dexForms("UNOWN")[1].label=="C")
  package.loaded[dexModule]=old
  local page=assert(loadfile("mod/kanto_gear/ui/pages/pokedex.lua"))()
  local m={view="forms",looks=rows,comparing=true,left=1,right=2,canCycle=true}
  assert(page.nextLook(m,false,1)==3 and page.nextLook(m,true,-1)==3)
  assert(page.hit(m,211,167)=="other_next" and page.hit(m,32,167)=="prev")
  assert(page.hit({view="habitat",hasArea=true},190,60)=="area")
  assert(not page.hit({view="habitat"},190,60))
  assert(page.hit({view="index",searchable=true},30,48)=="search")
  local edit,point=page.hit({view="search"},120,120)
  assert(edit=="edit" and point.x==128 and point.y==96)
  assert(page.hit({view="search"},12,12)=="back" and not page.hit({view="search"},120,211))
  local area={view="area",dsArea=true,following=true}
  assert(not page.hit(area,21,172) and page.hit(area,205,172)=="down")
  area.previous,area.following=true,false
  assert(page.hit(area,21,172)=="up" and not page.hit(area,205,172))
  m.comparing=false
  assert(page.nextLook(m,false,-1)==3 and page.hit(m,211,167)=="next")
end

do
  local ds=adapter(true)
  assert(not ds:dexCry(155))
  local live,calls=true,0
  local source={isPlaying=function() return live end,tell=function() return 0 end,
    getDuration=function() return 1 end}
  local audio={archive={},cryPlaying=function() return false end}
  function audio:cry(id,pattern)
    assert(id==155 and pattern=="plain")
    self.lastCry,calls=source,calls+1
    return not self.mute
  end
  ds.game.audio=audio
  local old=package.loaded["src.mods.DSAudio"]
  package.loaded["src.mods.DSAudio"]={cry=function() return string.rep(string.char(128),64) end}
  local voice=ds:dexCry(155)
  package.loaded["src.mods.DSAudio"]=old
  voice:play()
  assert(voice:playing() and voice:wave()[0]<0)
  voice:play()
  assert(calls==1,"game-time expiry must not overlap a live voice")
  audio.lastCry={}
  assert(not voice:playing() and not voice:wave())
  live,audio.mute=false,true
  voice:play()
  assert(voice.failed and calls==2)
  local page=assert(loadfile("mod/kanto_gear/ui/pages/pokedex.lua"))()
  local m={view="profile",lookLabel="Forms",voice=true}
  assert(page.hit(m,98,93)=="cry" and page.hit(m,146,93)==nil and page.hit(m,185,93)=="forms")
  m.measure=true
  assert(page.hit(m,146,93)=="size")
end

do
  local ds=adapter(true)
  ds.ids={mapNumber=tonumber}
  ds.game.world={weather=function(_,id) return id==1 and 11 or id==2 and 12 or 0 end}
  ds.game.player={map=1,flags={}}
  assert(ds:darkCave() and not ds:darkCave("3"))
  ds.game.player.flags["2419"]=true
  assert(not ds:darkCave() and ds:darkCave("2"))
end
-- A tap from the side must follow the ladder direction underfoot.
do
  for z, direction in pairs({[8]="down",[9]="up"}) do
    local game={player={map=329,x=42,z=z},input={isDown=function() return false end},
      world={leadsOut=function(_,map,x,y)
        assert(map==329 and x==42 and y==z)
        return true,direction
      end}}
    local pos={mapId="B1F",x=2,y=2}
    local state={game=game,mapId="B1F",node=pos,warp=true,lastDir="right"}
    local display={sourceGame=game,ds={four=true,current=function() return pos end}}
    local mod={world={isBusy=function() return false end},input={press=function(_,g,dir)
      assert(g==game and dir==direction)
      return true
    end}}
    local hands={release=function() end,available=function() return true end}
    local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")(display,{},mod,state,hands)
    walk.step(game)
    assert(state.held==direction and state.token)
  end
end
-- Preserve a held direction across confirmed connections only. The
-- press layout still refers to the first map for the entire drag.
do
  local game={input={isDown=function() return false end}}
  local down={localMap={overview={mapId="ROAD"},dir="up",crossed="CITY"}}
  local session,state={touchDown=down},{stick=down}
  local pos={mapId="CITY"}
  local display={sourceGame=game,ds={current=function() return pos end},
    touchGuard={allow=function() return true end},stopWalk=function() state.stick=nil end}
  local mod={world={isBusy=function() return false end},input={press=function(_,g,dir)
    assert(g==game)
    return dir
  end}}
  local hands={release=function() end,run=function() end,available=function() return true end}
  local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")(display,session,mod,state,hands)
  walk.step(game)
  assert(state.stick and state.token=="up")
  down.localMap.crossed,down.localMap.dir,pos.mapId="ROAD","down","ROAD"
  walk.step(game)
  assert(state.stick and state.token=="down")
  pos.mapId="ROOM"
  walk.step(game)
  assert(not state.stick)
end

-- An idle tap on the player can leave a directional mat. Revalidate
-- both the painted and live cells before starting the final step.
do
  local p = {map=331,x=3,z=12}
  local game = {player=p,world={leadsOut=function(_,map,x,z)
    assert(map==331 and x==3 and z==12)
    return true,"down"
  end}}
  local pos = {mapId="CARE",x=3,y=12}
  local model = {mapFull=true,overview={mapId="CARE"},player={x=3,y=12}}
  local ds = {four=true,current=function() return pos end}
  local display = {sourceGame=game,ds=ds,stopWalk=function() end}
  local state,session = {},{mapId="CARE"}
  local hands = {available=function() return true end,cell=function(_,x,y) return x,y end}
  local mod = {world={isBusy=function() return false end}}
  dofile("mod/kanto_gear/adapters/ds/walk.lua")(display,session,mod,state,hands)
  assert(not display.tryStandingExit(model,3,11))
  pos.y=11
  assert(not display.tryStandingExit(model,3,12))
  pos.y,game.motion=12,{}
  assert(not display.tryStandingExit(model,3,12))
  game.motion,ds.four=nil,false
  assert(not display.tryStandingExit(model,3,12))
  ds.four=true
  assert(display.tryStandingExit(model,3,12))
  assert(state.warp and state.lastDir=="down" and not state.node.next and session.dirty)
  assert(not display.tryStandingExit(model,3,12))
end
-- A cropped door is still a valid route target when the tapped shop pin
-- is visible. The same coordinates outside the map must remain inert.
do
  local Walk=dofile("mod/kanto_gear/features/walk.lua")
  local ds={four=true,current=function() return {mapId="TOWN",x=0,y=3} end}
  local display={ds=ds,walkDestination=Walk.destination,readTile=function() end}
  local hands={available=function() return true end,cell=Walk.cell}
  local mod={world={isBusy=function() return false end}}
  local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")(display,{mapId="TOWN"},mod,{},hands)
  local model={mapFull=true,sites={{x=2,y=3,kind="shop"}},
    overview={mapId="TOWN",rows={"     ","     ","     ","..+.."},width=5,height=4},
    walkLayout={left=0,top=0,innerX=0,innerY=0,innerW=40,innerH=23,tileSize=8}}
  local plan=walk.walkTo(model,20,16,true,true)
  assert(plan.warp and plan.x==2 and plan.y==3 and plan.count==2)
  assert(not walk.walkTo(model,20,28,true,true))
  model.precise=true
  display.walkDestination=function() error("precise taps must bypass pins") end
  assert(walk.walkTo(model,20,16,true,true))
  model.precise=false
  model.overview.rows[3]="....."
  assert(not walk.walkTo(model,20,20,true,true).warp)
end

local walks = assert(loadfile("mod/kanto_gear/adapters/ds/walk.lua"))()({}, {}, {}, {}, {})
local field = { "....#", ".  ..", "...+.", "~~..." }
for index, row in ipairs(field) do field[index] = row:gsub("#", " ") end
assert(not walks.plan({"..."},3,1,0,0,2,0,{},{},function(x) return x~=1 end), "no detour through darkness")
local first, count, last = walks.plan(field, 5, 4, 0, 0, 3, 1, {}, {})
assert(count == 4 and last.x == 3 and last.y == 1 and first.next.dir == "right", "straight along the wall, then down")
assert(not walks.plan(field, 5, 4, 0, 0, 4, 0, {}, {}), "no route into a wall")
assert(not walks.plan(field, 5, 4, 0, 2, 0, 3, {}, {}), "no route from land into water")
first, count = walks.plan(field, 5, 4, 0, 2, 4, 2, {}, {})
assert(count > 4, "a door on the way is walked around")
first, count = walks.plan(field, 5, 4, 0, 2, 3, 2, {}, {})
assert(count == 3 and first.next.dir == "right", "a door is a goal")
assert(not walks.plan({ "..." }, 3, 1, 0, 0, 2, 0, { [1] = true }, {}), "someone stands in the way")
assert(not walks.plan({ "..." }, 3, 1, 0, 0, 2, 0, {}, { ["0right"] = true }), "a blocked step is remembered")

local shifted = setmetatable({ readings = {}, mod = { world = { mapOverview = function()
  return { mapId = "ZONE_214", width = 4, height = 3, originX = -2, originY = -1, x0 = -1, y0 = 0,
    rows = { "    ", " .+ ", " .. " }, markers = { { kind = "warp", x = 0, y = 0 } } }
end } } }, DS):overview()
assert(shifted.width == 3 and shifted.height == 2 and shifted.rows[1] == ".+ " and shifted.markers[1].x == 1
  and shifted.markers[1].y == 0, "a map that starts below zero lines up with its markers")

local Daycare = assert(loadfile("mod/kanto_gear/features/daycare.lua"))()
assert(Daycare.compatibility(4, 70).chance == 70 and Daycare.compatibility(5, 70).chance == 4)

do
  local baby, hook, reads = 446, false, 0
  local fake = {
    ["src.core.game4.field.DayCare"]={growth=function() return 0 end, compatibility=function() return 20 end},
    ["src.mods.Runtime"]={wants=function() return hook end},
    ["src.core.game4.battle.Data"]={learnset=function() return {33} end,learn=function(m,id) m[#m+1]=id end},
    ["src.core.game4.Machines"]={85},
  }
  dofile("mod/kanto_gear/adapters/ds/daycare.lua")(DS,function(name) return fake[name] end)
  local ds=adapter(true)
  ds.generation,ds.game.adopted=4,true
  local a,b={species=132,gender=2,moves={144}}, {species=143,gender=0,moves={42,85}}
  a.level,b.level=20,20
  local care={mons={a,b}}
  ds.game.player={party={},daycare=care}
  ds.game.cart={baby=function(_,id) assert(id==143) reads=reads+1 return baby end,
    eggMoves=function() return {42} end}
  ds.inventory={canTeach=function(_,id) return id==328 end}
  ds.records={name=function(_,_,id) return tostring(id) end}
  ds.data.pokemon={}
  for _,id in ipairs({29,32,132,143,446,172}) do
    ds.data.pokemon[tostring(id)]={id=tostring(id),name=tostring(id),learnset={}}
  end
  assert(not ds:dayCare(Daycare,false).egg and reads==0)
  assert(ds:dayCare(Daycare,true).egg.species=="143")
  a.item=316
  local e=ds:dayCare(Daycare,true).egg
  assert(e.species=="446" and table.concat(e.moves,",")=="33,42,85")
  baby,a.item=172,236
  assert(ds:dayCare(Daycare,true).egg.moves[4]=="344")
  baby=29
  assert(ds:dayCare(Daycare,true).egg.speciesName=="29 / 32" and not care.egg)
  care.egg=32768
  assert(ds:dayCare(Daycare,true).egg.species=="32" and care.egg==32768)
  hook=true
  assert(not ds:dayCare(Daycare,true).egg)
end

local days = { "SUNDAY", "MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY" }
local clock = { weekday = 2, hour = 12, minute = 0, period = "DAY", season = "WINTER" }
local events = {
  { id = "TUSCANY", kind = "sibling", mapId = "A", place = "A", days = { 2 }, item = "POTION", state = "open" },
  { id = "MONICA", kind = "sibling", mapId = "A", place = "A", days = { 1 }, item = "POTION", state = "done" },
  { id = "EARLY", kind = "shop", mapId = "A", place = "A", days = { 2 }, hours = { from = 4, to = 10 }, state = "later" },
  { id = "EVENING", kind = "scene", mapId = "A", place = "A", days = { 2 }, hours = { from = 20, to = 4 }, state = "later" },
  { id = "CONE", kind = "shop", mapId = "A", place = "A", days = { 2 }, seasons = { "SUMMER" }, state = "later" },
  { id = "SECRET", kind = "battle", mapId = "A", place = "A", days = { 2 }, state = "locked" },
}
local week = setmetatable({ translate = word, save = {}, data = { items = { POTION = { name = "Potion" } }, pokemon = {} },
  mod = { world = { clock = function() return clock end, weeklyEvents = function() return events end } } }, { __index = DS })
do
  local p = { flags = {}, vars = {}, map = 240 }
  local ticket = 0
  local ferry = setmetatable({ game={player=p,adopted=true}, four=true, ids={map=tostring},
    mapName=function(_,id) return id end, translate=word, save={}, data=week.data,
    inventory={count=function(_,id) assert(id==456) return ticket end},
    mod={world={clock=function() return clock end, weeklyEvents=function() return {} end}}
  }, {__index=DS})
  local function timetable(hidden)
    return ferry:calendar({schedule=not hidden},function(id) return id=="240" end,days)
  end
  assert(#timetable().now==0)
  p.flags["2404"]=true
  assert(#timetable().now==0)
  ticket=1
  local first=timetable(true)
  assert(#first.now==1 and #first.now[1].facts==1)
  for day=0,6 do assert(first.days[day][1].key=="ferry:240") end
  p.map=307
  assert(#timetable().today==0)
  p.map,p.vars["16587"]=386,7
  local ports={[0]=386,[1]=240,[3]=386,[5]=240}
  for day=0,6 do
    clock.weekday=day
    local now=timetable().now
    if ports[day] then
      assert(#now==1 and now[1].key=="ferry:"..ports[day])
      assert(now[1].facts[2][2]==(ports[day]==240 and "54" or "77"))
    else assert(#now==0) end
    assert(#timetable(true).now==(ports[day]==240 and 1 or 0))
  end
  p.map,clock.weekday=309,5
  assert(#timetable().now==0 and timetable().today[1].status=="ON BOARD")
  clock.weekday=2
end
local calendar = week:calendar({ schedule = true, gifts = true }, function() return false end, days)
assert(#calendar.now == 1 and calendar.now[1].key == "TUSCANY" and calendar.now[1].facts[2][2] == "Potion")
local states = {}
for _, row in ipairs(calendar.today) do states[row.key] = row.state end
assert(#calendar.today == 3 and states.EARLY == "missed" and states.EVENING == "later" and #calendar.days[1] == 0)
assert(#week:calendar({}, function() return false end, days).today == 0)

do
  week.four, week.game = true, {}
  events = {
    { id = "BUG_CONTEST_1", kind = "contest", mapId = "35", days = { 2, 4, 6 }, state = "open" },
    { id = "BUG_CONTEST_2", kind = "contest", mapId = "36", days = { 2, 4, 6 }, state = "open" },
  }
  local function second(id) return id == "36" end
  local function neither() return false end
  assert(#week:calendar({}, neither, days).today == 0)
  assert(week:calendar({schedule=true}, neither, days).now[1].mapId == "35")
  for _, policy in ipairs({{}, {schedule=true}}) do
    local m = week:calendar(policy, second, days)
    assert(#m.now == 1 and m.now[1].mapId == "36" and m.now[1].key == "BUG_CONTEST_1")
    assert(#m.days[4] == 1 and #m.days[6] == 1 and #m.days[3] == 0)
  end
  for h, period in pairs({ [3]="NITE", [4]="MORN", [10]="DAY", [19]="DAY", [20]="NITE" }) do
    clock.hour = h
    assert(week:calendar({}, second, days).period == period)
  end
  week.save.visited = { ["36"] = true }
  assert(week:calendar({schedule=true}, function() return true end, days).now[1].mapId == "36")
  events[1].state, events[2].state = "done", "done"
  local m = week:calendar({}, function() return true end, days)
  assert(#m.now == 0 and #m.today == 1 and m.today[1].state == "done" and not m.days[4][1].state)
end

do
  local module="src.core.game4.BerryPots"
  local old=package.loaded[module]
  local saved={time=100,pots={
    ["1"]={stage=5,berry=1,yield=4,water=0},["2"]={stage=4,berry=2,minutes=20,water=10},
    ["3"]={stage=3,berry=3,minutes=10,water=100},["4"]={stage=0,berry=1}}}
  package.loaded[module]={count=4,ripe=5,stage=function(p) return p.stage end,
    item=function(p) return p.berry+148 end,soil=function(p) return p.water<=50 and 1 or 2 end,
    pass=function(_,p) assert(p.berryPots~=saved);p.berryPots.time=101 end,
    pot=function(p,i) return p.berryPots.pots[tostring(i)] end,
    grow=function(_,p,dt)
      for _,pot in pairs(p.berryPots.pots) do
        assert(dt==pot.minutes)
        pot.stage,pot.minutes=pot.stage+1,60
      end
    end}
  local function all() return true end
  local prev=events
  events={{id="LATE",kind="scene",mapId="A",days={6},hours={from=23,to=4},state="later"}}
  week.game.player={berryPots=saved}
  week.inventory={name=function(_,id) return "item"..id end}
  clock.weekday,clock.hour,clock.minute=6,22,55
  local m=week:calendar({berries=true},all,days)
  assert(#m.now==2 and #m.today==4 and #m.days[0]==1 and not m.days[0][1].state)
  assert(m.days[0][1].inMinutes==70 and m.today[3].key=="LATE" and m.today[4].inMinutes==20)
  assert(m.now[1].detailItems[1]=="1. item149 x4" and m.now[2].detailItems[1]:find("10%%"))
  clock.minute=35
  m=week:calendar({berries=true},all,days)
  assert(m.today[3].kind=="ripening" and m.today[4].key=="LATE")
  assert(saved.time==100 and saved.pots["2"].stage==4 and saved.pots["3"].minutes==10)
  assert(#week:calendar({},all,days).today==1)
  week.four=false
  assert(#week:calendar({berries=true},all,days).today==1)
  week.game.player,week.inventory,week.four,events=nil,nil,true,prev
  clock.weekday,clock.hour,clock.minute=2,12,0
  package.loaded[module]=old
end

do
  local prev = events
  events = {}
  local p = { flags={}, vars={}, inventory={}, radioCard=true }
  local daily = setmetatable({ game={player=p}, four=true, mod=week.mod, save={}, translate=word,
    ids={map=tostring}, mapName=function(_,id) return id end,
    inventory={name=function(_,id) return "Ball"..id end, count=function(_,id) return p.inventory[id] or 0 end}
  }, {__index=DS})
  local function rows() return daily:calendar({},function() return false end,days) end
  assert(#rows().today==0)
  for color,id in pairs({[0]=493,498,494,497,496,492,495}) do
    p.kurt={apricorn=color,quantity=2}
    p.flags["2722"]=true
    assert(#rows().now==0 and rows().today[1].state=="later")
    p.flags["2722"]=nil
    assert(rows().now[1].detailItems[1]=="Ball"..id.." x2")
  end
  p.kurt=nil
  p.inventory[472]=1
  for h=0,23 do
    clock.hour,clock.minute=h,59
    local r=rows().today[1]
    if h%3==2 then assert(r.state=="open" and #rows().now==1)
    else assert(r.state=="later" and r.inMinutes==(2-h%3)*60-59) end
  end
  assert(rows().now[1].right=="23:00-00:00")
  clock.hour,clock.minute=12,0
  p.flags["2742"]=true
  assert(rows().now[1].place=="186")
  p.flags["2723"]=true
  assert(rows().today[1].state=="done" and #rows().now==0)
  p.vars["16503"]=4
  assert(#rows().today==0)
  p.vars["16503"],p.radioCard=0,false
  assert(#rows().today==0)
  events=prev
end

-- Rematch times use phone-book days, including the early hours of
-- the same day. Reading the schedule must never place a call.
do
  local module = "src.core.game4.Calls"
  local old, prev = package.loaded[module], events
  events = {}
  local e={id=0,type=0,day=2,time=2,map=34}
  package.loaded[module]={
    entry=function() return e end,
    time=function(h) return (h<4 or h>=20) and 2 or h<10 and 0 or 1 end,
  }
  local p={map=38,flags={}}
  local contact={id=0,name="Trainer",canCall=true}
  local cart={table=function() return string.char(8,100,0,0,0,0,3,50,0,0,0,0) end}
  local phone=setmetatable({game={player=p,cart=cart},four=true,mod=week.mod,save={},translate=word,
    gear=function() return {contacts={contact}} end}, {__index=DS})
  local function rows(schedule) return phone:calendar({schedule=schedule},function()return true end,days) end
  assert(#rows(true).today==0)
  p.flags["198"]=true
  assert(#rows(false).today==0)
  clock.hour=3
  assert(rows(true).now[1].facts[2][2]=="51%")
  clock.hour=4
  assert(rows(true).today[1].inMinutes==960 and #rows(true).now==0)
  clock.hour=20
  contact.canCall=false
  assert(rows(true).today[1].status=="NO SIGNAL" and #rows(true).now==0)
  contact.canCall=true
  p.map=34
  assert(rows(true).today[1].status=="NOT HERE")
  p.map=38
  contact.hasGift=true
  assert(#rows(true).today==0 and rows(true).now[1].kind=="phone_gift")
  contact.hasGift=nil
  e.type=12
  p.badges=15
  assert(#rows(true).today==0)
  p.badges=16
  assert(rows(true).now[1].key=="call:0")
  contact.wantsRematch=true
  assert(#rows(true).today==0 and rows(true).now[1].key=="rematch:0")
  local wait,asked=2,false
  package.loaded[module].kenji=function() return wait,asked end
  contact.id,contact.wantsRematch=16,false
  assert(rows(true).days[4][1].key=="call:16")
  wait=0
  clock.hour=16
  assert(rows(true).now[1].key=="call:16" and #rows(false).today==0)
  clock.hour=17
  assert(#rows(true).today==0)
  asked,contact.wantsRematch=true,true
  clock.hour=9
  assert(rows(false).today[1].inMinutes==60 and #rows(true).now==0)
  for _,hour in ipairs({10,19}) do
    clock.hour=hour
    assert(rows(false).now[1].key=="rematch:16")
  end
  clock.hour=20
  assert(#rows(true).today==0)
  clock.hour=12
  contact.wantsRematch=false
  assert(#rows(true).today==0)

  local actor={id=7,script=12,x=6,z=8}
  local adapter=setmetatable({game={player=p,adopted=true,world={objects=function()return {actor} end}},
    four=true,ids={map=tostring},origin={mapId="398",x=0,y=0},text=function()return "Chuck" end},{__index=DS})
  package.loaded[module].seeking=function(_,id) return id==32 end
  e.map,e.trainer=398,34
  p.map,p.phone=398,{seeking={["32"]=true}}
  local list={}
  adapter:explorerRematches("398",list)
  assert(#list==1 and list[1].rematch and list[1].label=="Chuck" and list[1].x==6)
  actor.trainer,e.trainer,e.map,p.map,adapter.origin.mapId=137,137,46,46,"46"
  p.phone.seeking={["44"]=true}
  list={{id="other"},{id="46_obj_7",done=true}}
  adapter:explorerRematches("46",list)
  assert(#list==2 and list[1].rematch and list[1].done and list[2].id=="other")
  p.phone.seeking={}
  adapter:explorerRematches("46",list)
  assert(not list[1].rematch and list[1].done)
  package.loaded[module],events=old,prev
end

-- A phone gift is rolled by the incoming call. A full pocket must stop
-- the approach before the field script can clear the reservation.
do
  local module="src.core.game4.Calls"
  local old=package.loaded[module]
  local entry={id=49,map=38,trainer=65,bank=1}
  local p={map=38,phone={gifts={["49"]=85}},amount=999}
  local o={trainer=65,script=3064,id=1,x=366,z=429}
  local actors={o}
  package.loaded[module]={
    trainer=function(_,id) if id==65 then return entry end end,
    entry=function() return entry end,
    gift=function(player,id) return player.phone.gifts[tostring(id)] or 0 end,
  }
  local adapter=setmetatable({game={player=p,adopted=true,world={
    objects=function()return actors end,level=function()return true end}},
    four=true,ids={map=tostring},origin={mapId="38",x=352,y=416},
    records={name=function()return "LEAF_STONE"end},text=function()return "Gina"end,
    inventory={name=function()return "Leaf Stone"end,space=function(player)return 999-player.amount end},
    mod={world={isBusy=function()return false end}},
    route={plan=function() return {face="up"} end}},{__index=DS})
  local rows={}
  adapter:phoneGiftRows("38",rows)
  local r=rows[1]
  assert(#rows==1 and r.noRoom and r.repeatable and r.x==14 and r.y==13 and r.giver=="Gina")
  local plan,reason=adapter:fieldRoute({actor=o})
  assert(not plan and reason=="NEED SPACE" and not adapter:pickupRoute(r))
  assert(p.phone.gifts["49"]==85)
  p.amount=998
  assert(adapter:pickupRoute(r).face=="up")
  p.phone.gifts["49"]=82
  assert(not adapter:pickupRoute(r))
  p.phone.gifts["49"]=85
  actors={}
  assert(not adapter:pickupRoute(r))

  -- The merchant serves one complete package at a time, in order.
  p.phone={mom={queue={{194,5},{79,1}}}}
  package.loaded[module].parcels=function(player)return player.phone.mom.queue end
  p.amount=995
  local courier={id=4,script=10202,x=355,z=424}
  actors={{id=5,script=10201,x=354,z=424},courier}
  rows={}
  adapter:phoneGiftRows("38",rows)
  r=rows[1]
  assert(#rows==1 and r.npc==courier and r.parcel==194 and r.parcelCount==5 and r.noRoom)
  plan,reason=adapter:fieldRoute({actor=courier})
  assert(not plan and reason=="NEED SPACE" and not adapter:pickupRoute(r))
  p.amount=994
  assert(adapter:pickupRoute(r).face=="up")
  p.phone.mom.queue[1][2]=4
  assert(not adapter:pickupRoute(r))
  table.remove(p.phone.mom.queue,1)
  assert(not adapter:pickupRoute(r))
  rows={}
  adapter:phoneGiftRows("38",rows)
  assert(#rows==1 and rows[1].parcel==79 and not rows[1].noRoom)
  actors={}
  assert(not adapter:pickupRoute(rows[1]))
  p.phone.mom.queue={}
  assert(not adapter:momParcel())

  local name="src.core.game4.MysteryGift"
  local saved=package.loaded[name]
  local gift,slot={id=24,kind=1,species=25},1
  package.loaded[name]={next=function()return gift,slot end,
    fits=function(player)return #player.party<6 end}
  p.phone=nil
  assert(not adapter:waitingGift() and not p.mysteryGift)
  p.mysteryGift={gifts={["1"]={id=24}}}
  p.party={1,2,3,4,5,6}
  adapter.translate=function(key)return key end
  adapter.records.name=function()return "PIKACHU"end
  adapter.data={pokemon={PIKACHU={name="Pikachu"}}}
  adapter.save={pokedex={seen={}}}
  assert(adapter:waitingLabel(gift,{})=="A GIFT")
  assert(adapter:waitingLabel(gift,{gifts=true})=="POKEMON")
  adapter.save.pokedex.seen.PIKACHU=true
  assert(adapter:waitingLabel(gift,{gifts=true})=="Pikachu")
  assert(adapter:waitingLabel({kind=7},{gifts=true,species=true})=="EGG")
  actors={courier,{id=5,script=10201,x=354,z=424}}
  rows={}
  adapter:phoneGiftRows("38",rows,{gifts=true})
  r=rows[1]
  assert(#rows==1 and r.npc==actors[2] and r.noRoom and r.status=="PARTY FULL")
  plan,reason=adapter:pickupRoute(r)
  assert(not plan and reason=="PARTY FULL")
  table.remove(p.party)
  assert(adapter:pickupRoute(r).face=="up")
  slot=2
  assert(not adapter:pickupRoute(r))
  slot,gift=1,{id=24,kind=1,species=25}
  assert(not adapter:pickupRoute(r))
  package.loaded[name]=saved
  package.loaded[module]=old
end

-- Apricorn days come from Game4. Do not initialize a save or allow a
-- stale marker or full colour compartment to trigger the field script.
do
  local module="src.core.game4.field.Trees"
  local old=package.loaded[module]
  package.loaded[module]={bare=262,color=function(o) return o.param0 end,
    picked=function(p,map,o) return p.trees and p.trees[map..":"..o.id]==p.day end,
    sprite=function(p,map,o) return p.trees and p.trees[map..":"..o.id]==p.day and 262 or 263+o.param0 end}
  local ds=adapter(true)
  local p={map=37,day="20261230",box=0}
  local obj={id=1,x=471,z=474,sprite=262,script=2800,param0=0}
  local objects={obj}
  ds.game.player,ds.game.adopted=p,true
  ds.game.world={objects=function()return objects end,level=function()return true end}
  ds.mod.world={isBusy=function()return false end}
  ds.inventory={count=function(p,id)assert(id==468);return p.box end}
  ds.origin={x=448,y=448,mapId="R33"}
  ds.ids={map=function(n)assert(n==37);return "R33" end}
  ds.text=function(_,bank,n)assert(bank==21 and n==7);return "Red Apricorn" end
  ds.route={plan=function(_,player,goal)assert(player==p and goal.actor==obj);return {face="up"} end}
  local rows=ds:apricornRows("R33")
  local r=rows[1]
  assert(#rows==1 and r.x==23 and r.y==26 and r.apricorn==0 and #ds:apricornRows("R34")==0)
  assert(ds:apricornKey(rows)=="NEED APRICORN BOX" and not ds:pickupRoute(r))
  p.box=1
  ds:updateApricorn(r)
  assert(r.sprite==263 and not p.trees and not p.apricorns and ds:pickupRoute(r).face=="up")
  p.apricorns={["0"]=99}
  assert(not ds:pickupRoute(r) and not ds:fieldRoute({actor=obj}))
  p.apricorns["0"]=98
  objects={}
  assert(not ds:pickupRoute(r))
  objects={obj}
  obj.x=472
  assert(not ds:pickupRoute(r))
  obj.x=471
  p.trees={["37:1"]=p.day}
  ds:updateApricorn(r)
  assert(r.sprite==262 and r.picked and not ds:pickupRoute(r))
  p.day="20261231"
  assert(ds:apricornKey(rows)=="READY TO PICK" and ds:pickupRoute(r) and p.trees["37:1"]=="20261230")
  package.loaded[module]=old
end

-- Indoor finds are projected through incoming doors, not the last exit
-- saved by the player. A lift connects only its own served floors.
do
  local preview = dofile("mod/kanto_gear/models/location_preview.lua")
  local host, lift = "src.core.game4.World", "src.core.game4.field.ops.Lift"
  local oldWorld, oldLift = package.loaded[host], package.loaded[lift]
  local names = {"CITY", "SHOP", "LIFT", "CELLAR", "TUNNEL", "OTHER", "HALL"}
  local warps = {
    {{x=112,z=240,map=2,anchor=0},{x=113,z=240,map=2,anchor=0},
      {x=114,z=240,map=4,anchor=256},{x=115,z=240,map=5,anchor=0}},
    {{map=1,anchor=0},{map=3,anchor=0}}, {{map=0,anchor=256}},
    {{map=3,anchor=0}}, {{map=6,anchor=0}}, {{map=7,anchor=0}}, {{map=4,anchor=0}},
  }
  local ids = {map=function(i) return names[i] end, mapNumber=function(id)
    for i, name in ipairs(names) do if name == id then return i end end
  end}
  local maps = {all={}}
  for i=1,7 do
    maps[i] = {kind=i==1 and 1 or 4,section=i==6 and 2 or 1}
    maps.all[i]=maps[i]
  end
  package.loaded[host] = {new=function() return {warps=function(_, n) return warps[n] end} end}
  package.loaded[lift] = {floors={[2]=1,[4]=0}}
  local ds = setmetatable({ids=ids, maps=maps, game={world={
    bounds=function() return 96,224,128,256 end}}},DS)
  local function known(id) return id == "CITY" or id == "CELLAR" end
  assert(table.concat(ds:findMaps("CITY",known),",")=="CITY,CELLAR")
  local function locate(id, visible)
    return ds:findEntrance(preview, {mapId=id}, "CITY", visible or known)
  end
  local door=assert(locate("CELLAR"))
  assert(door.x==16 and door.y==16 and #door.points==2 and door.points[2].x==17)
  assert(not locate("CITY") and not locate("CELLAR",function() return false end))
  package.loaded[host],package.loaded[lift]=oldWorld,oldLift
end

do
  local ds = adapter(true)
  local actor = {id=18, item=223, x=123, z=227}
  ds.game.adopted, ds.game.player.map = true, 200
  ds.origin = {x=96, y=224, mapId="CELLAR"}
  ds.ids = {map=function() return "CELLAR" end}
  ds.mod.world = {isBusy=function() return false end}
  ds.game.world = {objects=function() return {actor} end, level=function() return true end}
  ds.number = function() return 223 end
  ds.route = {plan=function(_, _, goal) assert(goal.actor == actor and goal.use); return {face="right"} end}
  local row = {mapId="CELLAR", kind="item", id="CELLAR_obj_18", itemId="AMULET_COIN", x=27, y=3}
  assert(ds:pickupRoute(row).face == "right")
  actor.item=19
  assert(not ds:pickupRoute(row))
  actor.item,actor.x=223,124
  assert(not ds:pickupRoute(row))
  actor.x,row.done=123,true
  assert(not ds:pickupRoute(row))
  row.done=false
  ds.route.plan=function() return {nodes={}} end
  assert(not ds:pickupRoute(row), "a partial route cannot pick up a blocked item")
end

do
  local ds=adapter(true)
  local actor={x=3,z=5,script=9501}
  local board={kind=1,id=11,x=6,z=10}
  local objects={actor}
  ds.game.adopted,ds.game.player.map=true,331
  ds.ids={map=function() return "ROOM" end}
  ds.mod.world={isBusy=function() return false end}
  ds.game.world={objects=function() return objects end,level=function() return true end}
  local bike={kind=0,id=6,x=8,z=10}
  local bg={board,bike,{kind=2,id=8007,x=7,z=10},{kind=0,id=0,x=9,z=10},
    {kind=0,id=8800,x=10,z=10},{kind=0,id=7,x=-1,z=11}}
  ds.game.events={mapData=function() return {background=bg} end}
  ds.route={plan=function(_,_,goal) assert(goal.use);return {face="up",goal=goal} end}
  local signs={}
  local view={mapId="ROOM",width=32,height=32}
  ds:addSigns(view,0,0,signs)
  local key=10*32+8
  local scene=view.fieldEvents[key]
  assert(scene.kind=="inspect" and ds:interactionRoute(scene).goal.actor==bike)
  for k in pairs(view.fieldEvents) do assert(k==key) end
  local target={kind="inspect",mapId="ROOM",x=8,z=10,id=6}
  assert(ds:arrivalInteraction(target).goal.actor==bike)
  bike.kind=2
  assert(not ds:arrivalInteraction(target) and not ds:interactionRoute(scene))
  ds:addSigns(view,0,0,{})
  assert(not view.fieldEvents)
  assert(#signs==1 and ds:interactionRoute(signs[1]).goal.actor==board)
  board.kind=2
  assert(not ds:interactionRoute(signs[1]))
  local m={kind="person",npc=actor,script=9501,mapId="ROOM"}
  actor.x=4
  assert(ds:interactionRoute(m).goal.x==4)
  actor.trainer=62
  assert(not ds:interactionRoute(m,false) and ds:interactionRoute(m,true))
  actor.script=9
  assert(not ds:interactionRoute(m,true))
  objects[1]={script=9501,x=4,z=5}
  actor.script=9501
  assert(not ds:interactionRoute(m,true))
end

-- The Day-Care Lady's hair extends into the walkable tile above her.
do
  local display={ds=adapter(true),travelTargets={allowed=function() return true end}}
  local session={page="MAP",discoveryPolicy={signature="test"}}
  local attach=dofile("mod/kanto_gear/runtime/travel_preview.lua")
  attach(display,{},session,{hgssScale=1},{},nil,nil,function() return true end)
  local guard={allow=function() return true end}
  local lady={kind="person",x=1,y=1}
  local view={id="ROOM",ds=331,policy="test",cells={[4]=lady},
    overview={width=3,height=2,rows={"...","..."}}}
  display.travelPreview=view
  for _,size in ipairs({6,12}) do
    view.frame={left=24,top=40,tileSize=size}
    local function hit(x,y)
      display.travelPointer("tap",24+x*size,40+y*size,guard)
      return assert(view.point)
    end
    assert(hit(1.5,.83)==lady and hit(1.5,1.5)==lady)
    assert(hit(1.5,.5).kind=="cell" and hit(1.05,.83).kind=="cell")
    view.cells[1]={kind="sign"}
    assert(hit(1.5,.83)==view.cells[1])
    view.cells[1]=nil
    view.overview.fieldEvents={[1]={kind="inspect"}}
    assert(hit(1.5,.83).kind=="inspect")
    view.overview.fieldEvents=nil
  end
  local started=0
  display.travelTargets.interaction=function(target) assert(target==lady);return target end
  display.openDeparture=function() started=started+1 end
  view.point=lady
  local function swipe(x,y,u,w)
    display.travelPointer("down",x,y,guard)
    display.travelPointer("move",u,w,guard)
    display.travelPointer("up",x,y,guard)
    assert(display.travelPreview==view and not session.touchDown and started==0)
  end
  swipe(140,196,32,196)
  swipe(140,196,182,196)
  swipe(79,196,76,196)
  swipe(140,196,nil,nil)
  swipe(32,196,140,196)
  local l=view.frame
  l.innerX,l.innerY,l.innerW,l.innerH=6,29,228,147
  swipe(40,52,68,77)
  assert(view.focus)
  display.travelPointer("down",140,196,guard)
  display.travelPointer("up",143,197,guard)
  assert(started==1)

  -- A local marker can require Surf even when the native route is nil.
  -- Rejected markers must leave the atlas open.
  session.mapId=view.id
  local item={kind="item",mapId=view.id,id="ROOM_obj_2",itemId="NUGGET"}
  display.ds.pickupRoute=function(_,row)
    assert(row==item)
    return nil,nil,{besideItem=true,worldX=364,worldZ=438}
  end
  local allowed,picked=false,nil
  display.travelTargets.pickup=function(row) if allowed then return row end end
  display.travelTargets.startPickup=function(row) picked=row end
  display.endJourney=function() end
  display.stopWalk=function() end
  display.closeExplorerControls=function() end
  display.explorer,display.regionCursor,display.touchGuard={},{},{}
  view.point=item
  display.travelPointer("tap",140,196,guard)
  assert(not picked and display.travelPreview==view and view.hint=="PATH BLOCKED")
  allowed,view.point=true,item
  display.travelPointer("tap",140,196,guard)
  assert(picked==item and not display.travelPreview and session.page=="LOCAL" and started==1)
end

-- An item guide owns only a fresh press on its visible crosshair. Other
-- touches must still wait for the screen change guard.
do
  local function noop() end
  local session={page="LOCAL",mapId="ROUTE_34"}
  local guard=dofile("mod/kanto_gear/core/touch_guard.lua").new()
  guard.readyAt=1
  local model={mapFull=true,overview={mapId=session.mapId}}
  local count=0
  local d={ds={four=true,menuTouch=noop},gearModules={anyShown=noop},
    notesShown=noop,noticeShadeTouch=noop,walk={focus={kind="item"}},
    explorer={mapFull=true,renderModel=model},recenterExplorer=function() count=count+1 end}
  local theme={style="hgss",hgssScale=1,hgss={explorerHit=function(_,x,y)
    if x==223 and y==39 then return "recenter" end
  end}}
  local touch=dofile("mod/kanto_gear/runtime/touch_events.lua")(216,theme,240,noop,
    nil,nil,nil,d,{},noop,nil,nil,nil,nil,nil,function() return "active" end,session)
  d.syncTouchGuard=function() return guard end
  local function press() touch("down,223,39") end
  local function lift() touch("up,223,39") end
  press(); lift()
  assert(count==1 and guard.readyAt==1 and not session.touchDown)
  press(); touch("move,120,110"); lift()
  press(); guard.epoch=guard.epoch+1; lift()
  press(); d.walk.focus={kind="item"}; lift()
  press(); touch("cancel,223,39")
  assert(count==1 and not session.touchDown)
  touch("down,120,110")
  assert(session.touchDown.blockedUntilRelease)
  lift()
  assert(count==1)
end

-- Terrain is optional. Only bake resident chunks, preserve graphics state
-- on failure, and reuse the texture pool even when crossing a large map.
do
  local attach = dofile("mod/kanto_gear/adapters/ds/terrain.lua")
  local count, bakes, depth, warnings = 0,0,0,0
  local function noop() end
  local G = {reset=noop,setCanvas=noop,setDepthMode=noop,setShader=noop,draw=noop,
    push=function() depth=depth+1 end, pop=function() depth=depth-1 end,
    newShader=function() return { send=noop } end,
    clear=function() bakes=bakes+1 end,
    newCanvas=function() count=count+1;return {setFilter=noop,release=noop} end }
  local saved=love.graphics
  love.graphics=G
  local lands={}
  local game={scene={lands=lands},player={map=76},world={cell=function(_,map,x,y)
    if y==320 and x>=288 then return {map=map,model=x,area=1} end
  end}}
  local ds={game=game,four=true,origin={x=288,y=320},mod={log={warn=function() warnings=warnings+1 end}}}
  local view={width=320,height=32}
  attach(ds,view)
  local function paint(i) view.drawLand(-i*256,0,8,0,0,256,256) end
  paint(0)
  assert(count==0 and not view.refreshLand(0))
  for i=0,9 do lands[(288+i*32).."/1"]={parts={},props={}} end
  assert(view.refreshLand(.2) and view.landRevision==1 and not view.refreshLand(.4))
  paint(0);paint(0)
  assert(bakes==1 and depth==0)
  for i=1,9 do paint(i) end
  assert(count==8 and bakes==10)
  do
    local cell=game.world.cell
    game.world.cell=function(_,map,x,y)
      if x>=288 and x<384 and y>=320 and y<416 then return {map=map,model=x,area=1} end
    end
    local park={width=96,height=96}
    attach(ds,park)
    local function wide() park.drawLand(0,0,1,0,0,96,96) end
    local start,allocated=bakes,count
    for i=1,5 do
      wide()
      assert(bakes-start==math.min(i*2,9),"stage 3x3 terrain preparation")
      assert(park.refreshLand(i)==(i<5),"refresh until all nine cached tiles are ready")
    end
    for _=1,20 do wide() end
    assert(bakes==start+9 and count==allocated+9 and depth==0,"retain all nine thumbnails without churn")
    local cold={width=96,height=96}
    local before,oldLoad=bakes,game.scene.land
    game.scene.lands={}
    game.scene.land=function(self,c)
      local land={parts={},props={}}
      self.lands[c.model.."/1"]=land
      return land
    end
    attach(ds,cold)
    for i=1,12 do
      cold.drawLand(0,0,1,0,0,96,96)
      if not cold.refreshLand(i) then break end
    end
    assert(bakes==before+9 and not cold.refreshLand(15),"streamed 3x3 overview bakes each tile once")
    game.scene.lands,game.scene.land=lands,oldLoad
    game.world.cell=cell
  end
  local loads=0
  game.scene.land=function(self,cell)
    loads=loads+1
    local land={parts={},props={}}
    self.lands[cell.model.."/1"]=land
    return land
  end
  local preview={width=320,height=32}
  attach(ds,preview)
  game.scene.lands={}
  preview.drawLand(0,0,8,0,0,512,256)
  assert(preview.refreshLand(1) and loads==1)
  assert(not preview.refreshLand(1.05) and loads==1)
  assert(preview.refreshLand(1.2) and loads==2)
  assert(not preview.refreshLand(1.4) and loads==2)
  preview.drawLand(-768,0,8,0,0,256,256)
  game.player.map=38
  assert(not preview.refreshLand(2) and loads==2)
  game.player.map=76
  game.scene.lands=lands
  -- An unrelated addition must redraw the viewport without rebuilding
  -- a resident thumbnail. Ground to the south and overlapping props matter.
  do
    local oldCell,oldLand=game.world.cell,game.scene.land
    -- Supply the models manually to isolate each invalidation.
    game.scene.land=nil
    local cells={}
    function game.world:cell(_,x,y) return cells[x..","..y] end
    for _,c in ipairs({{288,320,701},{320,320,702},{288,352,703},{320,352,704}}) do
      cells[c[1]..","..c[2]]={map=76,model=c[3],area=1}
    end
    local v={width=64,height=64}
    attach(ds,v)
    local before=bakes
    local function draw() v.drawLand(0,0,8,0,0,256,256) end
    lands["701/1"]={parts={},props={}}
    draw()
    assert(bakes==before+1)
    lands["702/1"]={parts={},props={{x=0,z=0,parts={}}}}
    assert(v.refreshLand(1))
    draw()
    assert(bakes==before+1)
    lands["703/1"]={parts={},props={}}
    assert(v.refreshLand(2))
    draw()
    assert(bakes==before+2)
    lands["704/1"]={parts={},props={{x=-200,y=0,z=-200,parts={}}}}
    assert(v.refreshLand(3))
    draw();draw()
    assert(bakes==before+3)
    -- With streaming enabled, load the visible tile first, then its
    -- southern overhang without panning or exceeding one load per tick.
    game.scene.land=oldLand
    lands["701/1"],lands["703/1"]=nil,nil
    local streamed={width=64,height=64}
    attach(ds,streamed)
    local function frame(h) streamed.drawLand(0,0,8,0,0,256,h) end
    frame(160)
    assert(streamed.refreshLand(1) and loads==3 and lands["701/1"] and not lands["703/1"])
    frame(160)
    assert(not streamed.refreshLand(1.05) and loads==3)
    assert(streamed.refreshLand(1.2) and loads==4 and lands["703/1"])
    frame(160)
    assert(not streamed.refreshLand(1.4) and loads==4)
    -- At an interior crop no neighbor is needed. A pan supersedes the
    -- old edge request, and the corner must be near both axes.
    local corner={width=64,height=64}
    lands["704/1"]={parts={},props={}}
    lands["701/1"],lands["702/1"],lands["703/1"]=nil,nil,nil
    attach(ds,corner)
    local function crop(dx,dy)
      corner.drawLand(0,0,8,256+dx,256+dy,64,64)
    end
    crop(57,41)
    assert(not corner.refreshLand(2))
    crop(56,41)
    crop(57,40)
    assert(corner.refreshLand(3) and lands["702/1"])
    assert(not corner.refreshLand(4))
    crop(56,41)
    assert(corner.refreshLand(5) and lands["703/1"])
    assert(not corner.refreshLand(6))
    crop(56,40)
    assert(corner.refreshLand(7) and lands["701/1"])
    crop(0,0)
    assert(not corner.refreshLand(8) and loads==7)
    game.world.cell=oldCell
  end
  -- A Safari edit can keep the same map, model and area. Its placed
  -- list changes once, so refresh the resident props and bake just once.
  do
    local cell,land=game.world.cell,game.scene.land
    local tile={map=76,model=652,area=1,cx=9,cz=10,placed={}}
    local kept={parts={},props={},placed=tile.placed}
    lands["652/1/9/10"]=kept
    function game.world:cell(_,x,y) if x==288 and y==320 then return tile end end
    local calls=0
    function game.scene:land(c)
      assert(c==tile)
      calls=calls+1
      kept.placed=c.placed
      return kept
    end
    local v={width=32,height=32}
    attach(ds,v)
    v.drawLand(0,0,8,0,0,256,256)
    local before=bakes
    assert(not v.refreshLand(0))
    tile.placed={{id=1}}
    assert(v.refreshLand(.2))
    v.drawLand(0,0,8,0,0,256,256)
    v.drawLand(0,0,8,0,0,256,256)
    assert(not v.refreshLand(.4) and calls==1 and bakes==before+1)
    game.world.cell,game.scene.land=cell,land
  end
  -- Reveal only resident outdoor neighbors and never activate corners,
  -- missing meshes, dark caves or the same coordinates on detached maps.
  do
    local Walk=dofile("mod/kanto_gear/features/walk.lua")
    local cell=game.world.cell
    ds.maps={all={[76]={matrix=0,kind=1}}}
    function game.world:cell(map,x,y)
      if y==288 and x==288 then return {map=38,model=999,area=1} end
      return cell(self,map,x,y)
    end
    local v={width=32,height=32}
    attach(ds,v)
    local l={innerX=0,innerY=0,innerW=240,innerH=146,left=0,top=53,tileSize=8}
    assert(not Walk.cell(l,4,49,v))
    assert(select(2,v.extendLand(0,0,240,146,8,6,2.5))==0)
    lands["999/1"]={parts={},props={}}
    assert(v.refreshLand(.2) and loads==7)
    assert(select(2,v.extendLand(0,0,240,146,8,6,2.5))==61)
    assert(v.connectedLand(0,-1)==38 and not v.connectedLand(-1,-1))
    local x,y=Walk.cell(l,4,49,v)
    assert(x==0 and y==-1)
    v.cave={}
    assert(not Walk.cell(l,4,49,v))
    v.cave=nil
    lands["999/1"]=nil
    assert(not Walk.cell(l,4,49,v))
    game.world.cell=cell
  end
  -- The Route 48 preview needs Route 47's cliff face but must not
  -- extend its hit area, fetch the whole next route or touch live land.
  do
    local name="src.core.game4.Scene"
    local savedScene=package.loaded[name]
    local Scene,loaded={},{}
    Scene.__index=Scene
    package.loaded[name]=Scene
    function Scene:land(cell)
      loaded[#loaded+1]=cell.model
      local land={parts={},props={}}
      self.lands[cell.model.."/1"]=land
      return land
    end
    ds.maps.all[152]={matrix=0,kind=1}
    local world={}
    function world:cell(map,x,y)
      assert(map==152)
      if x==0 and y==0 then return {map=152,model=75,area=1} end
      return {map=151,model=x==0 and y==32 and 77 or 99,area=1}
    end
    local v={width=32,height=32}
    attach(ds,v,nil,{ds=152,world=world,x0=0,y0=0})
    assert(not v.connectedLand and not v.extendLand)
    local function draw(h) v.drawLand(0,0,8,0,0,256,h) end
    draw(80)
    assert(v.refreshLand(1) and loaded[1]==75)
    draw(80)
    assert(not v.refreshLand(2) and #loaded==1)
    draw(144)
    assert(v.refreshLand(3) and loaded[2]==77)
    local before=bakes
    draw(256)
    draw(256)
    assert(bakes==before+1 and not v.refreshLand(4) and #loaded==2)
    assert(not game.scene.lands["77/1"])
    v.releaseLand()
    local sampled
    function world:height(map,x,z,level) sampled={x,z,level};return 208 end
    local function floorAt(fx,fz)
      local f={x=fx,y=fz}
      local test={width=8,height=2,rows={"~~~~~~~~","   .    "}}
      attach(ds,test,nil,{ds=152,world=world,x0=64,y0=320,focus=f})
      assert(f.x==fx and f.y==fz)
      test.releaseLand()
      return sampled[1],sampled[2],sampled[3]
    end
    for _,pos in ipairs({{3,0},{3,1},{7,1}}) do
      local x,z,level=floorAt(pos[1],pos[2])
      assert(x==67 and z==321 and level>208)
    end
    local x,z,level=floorAt(7,0)
    assert(x==71 and z==320 and not level)
    package.loaded[name]=savedScene
  end
  -- Only the local outdoor cliff gets a second, depth-tested pass.
  -- No extra draws on cache hits, props, untextured parts or caves.
  do
    local oldCell,oldDraw,oldDepth=game.world.cell,G.draw,G.setDepthMode
    local draws,test,write={},nil,nil
    G.setDepthMode=function(t,w) test,write=t,w end
    G.setMeshCullMode=noop
    G.draw=function(mesh)
      if mesh.name then draws[#draws+1]={mesh.name,test,write} end
    end
    local function part(name,hidden)
      return {material={name=name},alpha=1,mesh={name=name,getTexture=function() return not hidden end}}
    end
    lands["997/1"]={parts={part("cliff01"),part("river"),part("cliff02",true)},
      props={{x=0,y=0,z=0,parts={part("cliffProp")}}}}
    function game.world:cell(_,x,y) if x==288 and y==320 then return {model=997,area=1,map=76} end end
    local function render(cave)
      local v={width=32,height=32,cave=cave}
      attach(ds,v)
      v.drawLand(0,0,8,0,0,256,256)
      v.drawLand(0,0,8,0,0,256,256)
    end
    render(false)
    assert(#draws==4 and draws[3][1]=="cliffProp" and draws[3][2]=="lequal")
    assert(draws[4][1]=="cliff01" and draws[4][2]=="equal" and draws[4][3]==false)
    draws={}
    render(true)
    assert(#draws==3 and depth==0)
    game.world.cell,G.draw,G.setDepthMode,G.setMeshCullMode=oldCell,oldDraw,oldDepth,nil
  end
  -- A small interior can be centered using the solid border. Never
  -- trim another room, a marker or a player in apparently empty space.
  ds.maps={all={[76]={kind=4}}}
  game.player.x,game.player.z=291,325
  local rows={}
  for y=1,32 do
    local start=y==1 or y==12
    local row=start and string.rep(" ",10) or y<12 and " ........ " or ".........."
    rows[y]=row..string.rep(".",22)
  end
  local function bounds(marker)
    local room={width=32,height=32,rows=rows,markers={marker}}
    attach(ds,room)
    return room.roomBounds
  end
  assert(bounds().width==10 and bounds().height==12)
  assert(not bounds({x=15,y=5}))
  rows[18]="+"..string.rep(".",31)
  assert(not bounds())
  rows[18]=string.rep(".",32)
  game.player.x=306
  assert(not bounds())
  -- A dungeon can be an enclosed chamber with padding on both sides.
  ds.maps.all[76].kind=3
  game.player.x=294
  for i=1,32 do
    local band=i==1 and "     .     " or (i==2 or i==19) and "           "
      or i<19 and " ......... " or "..........."
    rows[i]="."..band..string.rep(".",20)
  end
  assert(bounds().width==13 and bounds().height==19)
  assert(not bounds({x=12,y=8}) and not bounds({x=0,y=10}))
  rows[22]=string.rep(".",22).."  "..string.rep(".",8)
  assert(not bounds())
  rows[22]=string.rep(".",32)
  rows[2]=rows[1]
  assert(not bounds())
  rows[2]=".           "..string.rep(".",20)
  game.player.x=288
  assert(not bounds())
  -- Retry a transient load without another draw. Keep other requests
  -- moving during backoff and drop a retry when its cell leaves view.
  do
    local function scenario(permanent)
      local calls,logs={},0
      local scene={lands={}}
      function scene:land(cell)
        local id=cell.model
        calls[id]=(calls[id] or 0)+1
        if id==288 and calls[id]==1 then error("temporary") end
        if id==288 and permanent then return nil end
        local land={parts={},props={}}
        self.lands[id.."/1"]=land
        return land
      end
      local v={width=320,height=32}
      attach({game={world=game.world,player={map=76},scene=scene},four=true,
        origin=ds.origin,mod={log={warn=function() logs=logs+1 end}}},v)
      local function frame(i) v.drawLand(-i*256,0,8,0,0,256,256) end
      frame(0)
      assert(not v.refreshLand(1) and calls[288]==1 and logs==1)
      assert(not v.refreshLand(1.2) and calls[288]==1)
      return v,frame,calls,scene.lands
    end
    local v,frame,calls,loaded=scenario(false)
    assert(v.refreshLand(1.5) and calls[288]==2 and loaded["288/1"])
    v,frame,calls,loaded=scenario(true)
    assert(v.refreshLand(1.5) and calls[288]==2 and not loaded["288/1"])
    for i=2,6 do frame(0);assert(not v.refreshLand(i) and calls[288]==2) end
    v,frame,calls=scenario(false)
    frame(3)
    assert(v.refreshLand(1.35) and calls[384]==1)
    assert(not v.refreshLand(2) and calls[288]==1)
  end
  -- A failed cold bake must recover while stationary. Never retry
  -- between refreshes or use a released canvas on a later cache hit.
  do
    local v={width=320,height=32}
    local tries,releases,draws=0,0,0
    local newCanvas,draw=G.newCanvas,G.draw
    G.newCanvas=function()
      return {setFilter=noop,release=function(self)
        assert(not self.dead); self.dead=true; releases=releases+1
      end}
    end
    G.draw=function(texture) assert(not texture.dead);draws=draws+1 end
    G.setDepthMode=function()
      tries=tries+1
      if tries==1 then error("temporary depth target failure") end
    end
    attach(ds,v)
    local function frame(i) v.drawLand(-i*256,0,8,0,0,256,256) end
    assert(not v.refreshLand(0))
    for _=1,20 do frame(0) end
    assert(tries==1 and draws==0 and releases==1 and depth==0 and warnings==1)
    assert(not v.refreshLand(.05) and v.refreshLand(.2) and v.landRevision==1)
    frame(0)
    local settled=tries
    for _=1,20 do frame(0) end
    assert(tries==settled and draws==21 and not v.refreshLand(.4))
    for i=1,7 do frame(i) end
    local full=tries
    frame(0)
    assert(tries==full and draws==29 and releases==1 and depth==0)
    G.newCanvas,G.draw=newCanvas,draw
  end
  -- An unsupported renderer stays schematic after the single retry.
  G.setDepthMode=function() error("unsupported") end
  local original=view.drawLand
  paint(0)
  assert(view.drawLand and warnings==2 and depth==0)
  assert(view.refreshLand(100))
  paint(0)
  assert(not view.drawLand and warnings==3 and depth==0)
  original(0,0,8,0,0,256,256)
  assert(warnings==3 and depth==0)
  love.graphics=saved
end

-- A tap across a connection keeps exact world coordinates through
-- the boundary. A warp leading to the same map must not be used.
do
  local ds={origin={x=352,y=384},routeMoves=function() return {} end}
  local game={player={map=38,x=358,z=385},world={tile=function() return 0 end}}
  local _,preview=dofile("mod/kanto_gear/adapters/ds/journey.lua")({ds=ds},{},{})
  local warp=false
  function game.world:step(map,x,z,dir)
    if dir=="up" then return {map=z<=384 and 76 or 38,x=x,z=z-1,warp=warp} end
  end
  local ok,node,goal=coroutine.resume(preview(game,6,-2,76))
  assert(ok and goal.y==-2 and node.next.next.map==76 and node.next.next.next.y==-2)
  warp=true
  local _,_,_,reason=coroutine.resume(preview(game,6,-2,76))
  assert(reason=="PATH BLOCKED")
end

-- Local ground-item previews stop beside the item. Field actions are
-- annotations only. Native path nodes must retain world coordinates.
do
  local p={map=36,x=470,z=439}
  local game={player=p,world={tile=function() return 0 end,canStand=function() return true end}}
  function game.world:step(map,x,z,dir)
    if dir~="right" then return end
    if x==470 then return nil,"object",{sprite=85,x=471,z=439} end
    if x<474 then return {map=map,x=x+1,z=z} end
  end
  local moves,native={},nil
  local ds={four=true,origin={x=448,y=416,mapId="R"},
    current=function() return {mapId="R",x=22,y=23} end,
    routeMoves=function() return moves end,
    pickupRoute=function()
      if native then return native end
      return nil,nil,{besideItem=true,worldX=475,worldZ=439}
    end}
  local display,state={ds=ds,sourceGame=game},{}
  local _,preview=dofile("mod/kanto_gear/adapters/ds/journey.lua")(display,{},{})
  display.previewFieldTrip=preview
  local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")(display,{}, {},state,{})
  local function show()
    walk.preview({mapId="R"},27,23,{kind="item",mapId="R",id="R_obj_4"})
    return state.preview
  end
  local ok,node,goal,reason=coroutine.resume(show().job)
  assert(ok and not node and reason=="NEED ROCK SMASH")
  moves[85]="rock_smash"
  ok,node,goal=coroutine.resume(show().job)
  assert(ok and node.x==22 and node.next.action=="rock_smash" and goal.x==26 and goal.y==23)
  assert(not game.route and not state.node and p.x==470 and p.z==439)
  native={nodes={{x=470,z=439},{x=471,z=439,dir="right"}}}
  local view=show()
  assert(view.node.next.x==23 and view.count==1 and native.nodes[2].x==471 and not game.route)
end

-- Holding a water target must not snap the magnifier to the shore,
-- press inputs, cancel a route or start the Surf animation.
do
  local p={map=38,x=367,z=417}
  local active={}
  local game={player=p,route=active,world={
    tile=function() return 0 end,
    step=function() end,
    canSurf=function(_,map,x,z,dir)
      if dir=="left" then return {map=map,x=x-1,z=z} end
    end}}
  local reason="NEED SURF"
  local ds={four=true,origin={x=365,y=417},route={},
    current=function() return {mapId="ROAD",x=2,y=0} end,
    surfRequirement=function() return reason end,
    routeMoves=function() return {surf=true} end}
  local display={ds=ds,sourceGame=game}
  local mod={world={isBusy=function() return false end}}
  local hands={available=function() return true end,cell=function() return 1,0 end}
  local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")(display,{mapId="ROAD"},mod,{},hands)
  local _,preview=dofile("mod/kanto_gear/adapters/ds/journey.lua")(display,mod,{})
  display.previewFieldTrip=preview
  local model={mapFull=true,walkLayout={},overview={mapId="ROAD",rows={".~."}}}
  local trip={target={point={worldX=366,worldZ=417}}}
  ds.origin.mapId="ROAD"
  assert(not display.atExplorerGoal(model,1,0,trip))
  trip.target.point.explorer=true
  assert(display.atExplorerGoal(model,1,0,trip))
  trip.target.point.worldZ=418
  assert(not display.atExplorerGoal(model,1,0,trip))
  trip.target.point.worldZ=417
  ds.origin.mapId="OTHER"
  assert(not display.atExplorerGoal(model,1,0,trip))
  ds.origin.mapId="ROAD"
  local aim=walk.walkTo(model,1,0,true,true)
  assert(aim.reason=="NEED SURF" and aim.x==1 and not aim.node)
  reason="NEED BADGE"
  assert(walk.walkTo(model,1,0,true,true).reason==reason)
  reason=nil
  aim=walk.walkTo(model,1,0,true,true)
  local ok,node,goal=coroutine.resume(aim.job)
  assert(ok and node.x==2 and node.next.action=="surf" and node.next.x==1 and goal.x==1)
  assert(game.route==active and not p.travel and p.x==367)
  ds.routeMoves=function() return {climb=true} end
  ds.records={name=function(_,kind,n) assert(kind=="move" and n==431) return "ROCK_CLIMB" end}
  ds.data={moves={ROCK_CLIMB={name="Rock Climb"}}}
  game.world.tile=function(_,map,x,z) return x==366 and z==417 and 76 or 0 end
  game.world.height=function() return 0 end
  game.world.cell=function() return {map=38} end
  game.world.canStand=function() return true end
  ok,node,goal=coroutine.resume(preview(game,0,0))
  assert(ok and node.next.action=="rock_climb" and goal.actionLabel=="Rock Climb")
end

-- Detached outdoor targets must obey the discovery policy. Revalidate
-- the destination even if a different exit now occupies the same tile.
do
  local ds=adapter(true)
  local known,items=false,false
  local session={mapId="38",discoveryPolicy={mode="spoiler"}}
  local display={ds=ds,knownMap=function() return known end,walkField={}}
  local t=dofile("mod/kanto_gear/runtime/travel_targets.lua")(display,{},session,
    function(k) return k=="area_map" or k=="items" and items end)
  local door={x=357,z=382,map=81,anchor=0}
  ds.origin={x=352,y=384}
  ds.maps={[81]={}}
  ds.ids={map=tostring}
  ds.records={name=function() return "TM63" end}
  ds.game.player,ds.game.adopted={map=76},true
  ds.game.events={mapData=function() return {background={{kind=2,id=1,x=355,z=383}}} end}
  ds.game.world={warps=function() return {door} end,leadsOut=function() return true end,
    objects=function() return {{id=1,x=356,z=383,script=1,item=390},{id=2,x=354,z=383,script=3},
      {id=3,x=354,z=360,script=4}} end}
  ds.route={plan=function(_,_,goal) assert(goal.warp) return {short=false} end}
  local model={walkLayout={left=0,top=24,innerX=0,innerY=0,innerW=80,innerH=80,tileSize=8},
    overview={width=32,height=32,connectedLand=function(_,z) if z<0 then return 76 end end}}
  local function rows()
    local out={}
    t.borderMarkers(model,out,{})
    return out
  end
  assert(#rows()==0)
  known=true
  local r=rows()
  assert(#r==2 and r[2].kind=="person" and not r[2].npc)
  local warp=t.interaction(r[1])
  assert(warp and ds:arrivalInteraction(warp))
  door.map=82
  assert(not ds:arrivalInteraction(warp))
  items=true
  assert(#rows()==2 and rows()[1].kind=="item")
  model.overview.cave=true
  assert(#rows()==0)
end

-- No walking path to the island. Walk through the doorway only if
-- the destination is unlocked and Fly can become available outdoors.
do
  local makeStep=dofile("mod/kanto_gear/adapters/ds/journey.lua")
  local p={map=331,x=3,z=9,badgeSet={["4"]=true},party={{moves={19}}}}
  local game={player=p,world={tile=function() return 0 end,
    step=function(_,map,x,z,dir)
      if map==331 and dir=="down" then return {map=38,x=368,z=411,warp=true} end
    end}}
  local town={mapId="75",fly=true,x=100,y=100}
  local pressed,ended,flights=nil,nil,0
  local mod={world={isBusy=function() return false end,canFly=function() return p.map==38 end,
    townMap=function() return {places={town},x=0,y=0} end,
    flyTo=function(_,id) assert(p.map==38 and id=="75");flights=flights+1;return true end},
    input={press=function(_,_,dir) pressed=dir;return dir end}}
  local ds={mod=mod,travelAtlas=DS.travelAtlas,ids={map=tostring},origin={mapId="331",x=0,y=0},
    maps={[331]={},[38]={fly=true}},routeMoves=function() return {} end,
    contestActive=function() return false end,advanceTravelText=DS.advanceTravelText}
  local display={ds=ds,caveMask=function() return false end,noticeShadeActive=function() return false end,
    walkField={steering=function() return false end},endJourney=function(reason) ended=reason end}
  local step=makeStep(display,mod,{},function(t) t.node=nil end)
  local function depart()
    local t={destination=75,mode="fly",blocked={},wait=0}
    ended=nil
    step(t,game)
    return t
  end
  for _,pair in ipairs({{town,"fly"},{p.badgeSet,"4"},{p.party[1].moves,1}}) do
    local obj,k=unpack(pair)
    local old=obj[k]
    obj[k]=nil
    depart()
    assert(ended=="PATH BLOCKED" and not pressed and flights==0)
    obj[k]=old
  end
  local t=depart()
  assert(pressed=="down" and t.expected.to=="38" and flights==0)
  t.node,t.expected=nil,nil
  p.map,ds.origin.mapId=38,"38"
  step(t,game)
  assert(t.expected.to=="75" and t.flew and flights==1)

  -- A two-floor destination inherits the city's Fly marker only for
  -- planning. The landing must lead to the requested floor and cell.
  local spawns="src.core.game4.field.Spawns"
  local oldSpawns=package.loaded[spawns]
  package.loaded[spawns]={town=function(n) assert(n==75);return 1 end,[1]={land={map=75,x=5,z=5}}}
  ds.ids.mapNumber=tonumber
  ds.maps[75],ds.maps[91],ds.maps[92]={matrix=0},{kind=4,matrix=1},{kind=4,matrix=2}
  local doors={
    [75]={{map=91,anchor=0,x=5,z=4}},
    [91]={{map=75,anchor=0},{map=92,anchor=0}},
    [92]={{map=91,anchor=1}}}
  game.world.warps=function(_,n) return doors[n] end
  game.world.step=function(_,map,x,z,dir)
    if dir~="up" then return end
    if map==75 then return {map=91,x=2,z=3} end
    if map==91 then return {map=92,x=3,z=4} end
  end
  function mod.world:flyTo(id)
    if id=="75" then flights=flights+1;return true end
  end
  local function upper(z)
    local trip={destination=92,mode="fly",blocked={},wait=0,target={point={worldX=3,worldZ=z}}}
    step(trip,game)
    assert(trip.destination==92)
    return trip.flew
  end
  assert(not upper(5))
  town.fly=false
  assert(not upper(4))
  town.fly=true
  doors[92][1].anchor=256
  assert(not upper(4))
  doors[92][1].anchor=1
  assert(upper(4) and flights==2)
  package.loaded[spawns]=oldSpawns
  display.walkField.steering=function() return true end
  display.endJourney=function() ended="cancelled" end
  step({destination=75,mode="fly",menu=1},game)
  assert(ended=="cancelled" and flights==2)
end

-- The direction pressed at a gate may differ from the exit's facing.
do
  local makeStep=dofile("mod/kanto_gear/adapters/ds/journey.lua")
  local pressed,ended={},nil
  local display={caveMask=function() return false end,ds={routeMoves=function() return {} end,advanceTravelText=DS.advanceTravelText,origin={x=320,y=384,mapId="ROAD"},ids={map=function(n)
    return n==38 and "ROAD" or "CITY" end}},
    noticeShadeActive=function() return false end,walkField={steering=function() return false end},
    endJourney=function(reason) ended=reason end}
  local mod={world={isBusy=function() return false end},
    input={press=function(_,game,key) pressed[#pressed+1]=key;return key end}}
  local game={player={map=38,x=325,z=385},world={tile=function() return 0 end,
    step=function(_,map,x,z,dir)
      if dir=="up" and x==325 then return {map=76,x=1,z=1,dir="down",warp=true} end
    end}}
  local step=makeStep(display,mod,{},function() error("unexpected reset") end)
  local t={destination=76,mode="run",blocked={},wait=0}
  step(t,game)
  assert(pressed[1]=="b" and pressed[2]=="up" and t.expected.to=="CITY")
  assert(t.node.x==5 and t.node.y==1)
  game.player.map=76
  step(t,game)
  assert(ended=="ARRIVED")
  local session={mapId="CITY"}
  local finish=makeStep(display,mod,session,function() end)
  display.travelTargets={interaction=function(target) return target end}
  display.ds.arrivalInteraction=function(_,target) return target.path end
  display.followInteraction=function(path,again,opts)
    assert(again()==path and opts.encounters=="both" and opts.stopUncaught)
    game.route=path
  end
  local dest={destination=76,encounters="both",stopUncaught=true,target={id="CITY",interaction={path={face="up"}}}}
  finish(dest,game)
  assert(not game.route and dest.syncWait==1)
  display.ds.origin.mapId="CITY"
  finish(dest,game)
  assert(game.route==dest.target.interaction.path and not ended)
  game.route=nil
  display.travelTargets.interaction=function() return nil end
  finish(dest,game)
  assert(not game.route and ended=="PATH BLOCKED")
  display.ds.origin.mapId="ROAD"
  game.player.map=38
  game.world.step=function() end
  step({destination=76,blocked={}},game)
  assert(ended=="PATH BLOCKED" and #pressed==2)
  display.caveMask=function() return true end
  local dark={destination=76,blocked={}}
  step(dark,game)
  assert(ended=="NEED FLASH")
  mod.world.useFieldAction=function(_,action) assert(action=="flash"); return true end
  ended=nil
  step=makeStep(display,mod,{},function() end)
  step(dark,game)
  assert(not ended and dark.flashMap==38)
  step(dark,game)
  assert(ended=="NEED FLASH" and #pressed==2)

  -- Only reuse a gate's continuation at the exact predicted landing.
  display.caveMask=function() return false end
  local probes=0
  game.world.step=function(_,map,x,z,dir)
    probes=probes+1
    if map==38 and dir=="up" then return {map=76,x=101,z=201,warp=true} end
    if map==76 and dir=="right" and x==101 then return {map=39,x=20,z=30} end
  end
  local far={destination=39,blocked={},wait=0}
  step(far,game)
  local onward=assert(far.expected.onward)
  assert(not far.node.next.next and onward.x==101)
  display.ds.origin={mapId="CITY",x=100,y=200}
  game.player={map=76,x=101,z=201,y=16}
  probes=0
  step({destination=39,blocked={},wait=0,onward=onward},game)
  assert(probes>0 and onward.x==101)
  game.player.y=0
  probes=0
  local resume={destination=39,blocked={},wait=0,onward=onward}
  step(resume,game)
  assert(probes==0 and pressed[#pressed]=="right" and resume.node.x==1 and resume.node.y==1)

  -- An interior with just the return door is still a valid destination.
  -- Dynamic returns and alternate exits must be explored.
  local saved=package.loaded["src.core.game4.Maps"]
  package.loaded["src.core.game4.Maps"]={[38]={matrix=0},[76]={matrix=1},[39]={matrix=0}}
  game.player={map=38,x=1,z=1}
  display.ds.origin={mapId="ROAD",x=0,y=0}
  local back={map=38,anchor=0}
  game.world.matrices={[0]={width=2,height=1,ids=5,reader={u16=function(i) return i==5 and 38 or 39 end}},[1]={}}
  game.world.warps=function(_,map) return map==76 and {back} or {{x=1,z=0}} end
  game.world.step=function(_,map,x,z,dir)
    if map==38 and dir=="up" then return {map=76,x=1,z=3,warp=true,fromX=1,fromZ=0} end
    if map==76 then probes=probes+1 end
  end
  probes,ended=0,nil
  step({destination=39,blocked={},wait=0},game)
  assert(probes==0 and ended=="PATH BLOCKED")
  local room={destination=76,blocked={},wait=0}
  step(room,game)
  assert(room.expected.to=="CITY")
  for _,anchor in ipairs{256,1} do
    probes,back.anchor=0,anchor
    step({destination=39,blocked={},wait=0},game)
    assert(probes>0)
  end
  package.loaded["src.core.game4.Maps"]=saved
end

-- An upper-screen route takes control during a Gear step. Only the
-- exact goal attached to the live tap marker owns that input.
do
  local goal={map=38,x=370,z=419}
  local game={tapMark={goal=goal},route={goal=goal}}
  local state={}
  local stops=0
  local display={stopWalk=function() stops=stops+1 end}
  local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")(display,{},{},state,{})
  walk.step(game)
  assert(stops==0)
  for _,kind in ipairs({"node","stick","paused","lift","patrol"}) do
    state[kind]={}
    walk.step(game)
    state[kind]=nil
    assert(game.route.goal==goal and game.tapMark.goal==goal)
  end
  assert(stops==5)
  state.lift={}
  game.route.goal={map=38,x=370,z=419}
  walk.step(game)
  assert(stops==5)
end

-- Intercept one crossing step. Never resume after manual input,
-- a map change or an actor replacement.
do
  local p={map=43,x=271,z=202}
  local actor={x=270,z=203,dir="right",script=3043,id=1}
  local current=actor
  local input=false
  local game={player=p,time=1,roaming=function()return true end,
    world={object=function()return current end},input={isDown=function()return input end}}
  local state,session={},{active=true}
  local display={sourceGame=game,ds={fieldRoute=function(_,goal)
    return {goal=goal,face="down"} end}}
  local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")(display,session,{},state,{})
  local function approach()
    game.route={goal={map=43,actor=actor,gearPatrol=3043},tries=5}
    walk.step(game)
    assert(state.patrol and not game.route)
  end
  approach()
  input=true
  walk.step(game)
  assert(not game.route and not state.patrol)
  input=false
  approach()
  current={}
  walk.step(game)
  assert(not game.route and not state.patrol)
  current=actor
  approach()
  p.map=38
  walk.step(game)
  assert(not game.route and not state.patrol)
  p.map=43
  approach()
  actor.x=271
  walk.step(game)
  assert(game.route.face=="down" and game.route.tries==5 and not state.patrol)
  local goal={map=43,actor=actor,gearPatrol=3043}
  game.route={goal=goal}
  p.x=290
  walk.step(game)
  game.route.tries=8
  actor.x=275
  walk.step(game)
  assert(game.route.tries==8) -- only the trainer moved
  for i=1,3 do
    p.x=p.x-3
    walk.step(game)
    assert(game.route.tries==0 and goal.gearWindows==i)
    game.route.tries=8
    walk.step(game)
    assert(game.route.tries==8)
  end
  p.x=p.x-3
  walk.step(game)
  assert(game.route.tries==8)
  current={}
  walk.step(game)
  assert(not game.route)
end

-- Do not hand the game a talk command for the middle of the lift.
do
  local ds=adapter(true)
  local p={map=135,x=15,z=27,towerCleared=true}
  ds.game.player,ds.game.adopted=p,true
  local actor={x=15,z=4,script=2}
  local goal={map=135,x=15,z=4,use=true,actor=actor}
  ds.game.world={onLift=function() return false end,objects=function() return {actor} end}
  ds.game.roaming=function() return true end
  ds.route={plan=function(_,from,to)
    if to.z==20 then return {nodes={{x=15,z=20,lift=true,liftUp=true}}} end
    if from.liftUp then return {face="up",goal=to} end
    return {short=true}
  end}
  local plan=ds:fieldRoute(goal)
  assert(not plan.face and plan.gearLift and not ds:afterLift(plan.gearLift))
  p.z,p.liftUp=20,true
  assert(ds:afterLift(plan.gearLift).goal.actor==actor)
  actor.script=1
  assert(not ds:afterLift(plan.gearLift))
end

-- A visible walking partner is not a world object. Recheck both the
-- actor and its current party member before using the field action.
do
  local roster, actors, shiny = "src.core.game4.battle.Roster", "src.core.game4.Actors", "src.core.game4.battle.Shiny"
  local oldRoster, oldActors, oldShiny = package.loaded[roster], package.loaded[actors], package.loaded[shiny]
  package.loaded[roster] = {first=function() return 2 end}
  package.loaded[actors] = {follower=function(species,form,gender)
    assert(species==155 and form==1 and gender==0)
    return 601
  end}
  package.loaded[shiny] = {of=function(_,mon) return mon.shiny end}
  local ds = adapter(true)
  local g, lead = ds.game, {species=155,form=1,gender=0,shiny=true}
  ds.origin={x=352,y=384}
  g.player={map=38,x=369,z=417,party={{egg=true},lead}}
  local f={x=368,z=417,dir="right"}
  local talks=0
  g.follower,g.followerVisible,g.talk=f,function() return true end,function() talks=talks+1 end
  local marker=ds:mapPartner()
  assert(marker.x==16 and marker.y==33 and marker.source.sprite==601 and marker.source.shiny)
  assert(marker.source.facing=="right" and marker.lead==lead)
  for _,field in ipairs({"hidden","talking"}) do
    f[field]=true
    assert(not ds:talkPartner(marker))
    f[field]=nil
  end
  g.motion={}
  assert(not ds:talkPartner(marker))
  g.motion=nil
  g.player.party[2]={species=155,form=1,gender=0}
  assert(not ds:talkPartner(marker))
  g.player.party[2]=lead
  g.follower={x=f.x,z=f.z}
  assert(not ds:talkPartner(marker))
  g.follower=f
  f.x=369
  assert(not ds:mapPartner())
  f.x=370
  assert(not ds:talkPartner(marker) and talks==0)
  for _,row in ipairs({{1,0,"right"},{-1,0,"left"},{0,-1,"up"},{0,1,"down"}}) do
    f.x,f.z=369+row[1],417+row[2]
    assert(ds:talkPartner(ds:mapPartner()) and g.player.dir==row[3])
  end
  assert(talks==4)
  ds.four=false
  assert(not ds:mapPartner())
  package.loaded[roster],package.loaded[actors],package.loaded[shiny]=oldRoster,oldActors,oldShiny
end

-- A tap on the solid monitor above a Center PC uses the same script
-- as the base. Never displace a separate inspect event at that point.
do
  local row,attr=11,0x8080
  local game={player={map=69,x=8,z=18},events={furniture={[131]=2010}},
    world={tile=function(_,map,x,z)
      assert(map==69 and x==11)
      return z==12 and 0x8083 or attr
    end}}
  local ds={four=true,origin={x=0,y=0},current=function()return {mapId="CENTER",x=8,y=18} end,
    route={plan=function(_,_,goal)
      assert(goal.use and goal.x==11 and goal.z==12)
      return {face="up"}
    end}}
  local display={ds=ds,sourceGame=game,stopWalk=function() end}
  local hands={available=function()return true end,cell=function()return 11,row end}
  local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")(display,{mapId="CENTER"},
    {world={isBusy=function()return false end}},{},hands)
  local view={mapId="CENTER",width=32,height=32,rows={}}
  local model={mapFull=true,walkLayout={},overview=view}
  walk.walkTo(model,0,0)
  assert(game.route.face=="up")
  -- Day Care marks both halves as PC tiles, but the upper tile
  -- cannot be approached from below because the base blocks it.
  attr=0x8083
  walk.walkTo(model,0,0)
  assert(game.route.face=="up")
  row,attr=12,0x8080
  walk.walkTo(model,0,0)
  assert(game.route.face=="up")
  row=11
  view.fieldEvents={[11*32+11]={}}
  function ds:interactionRoute(event)
    assert(event==view.fieldEvents[11*32+11])
    return {face="left"}
  end
  walk.walkTo(model,0,0)
  assert(game.route.face=="left")
end

-- A map tap must resolve the person by identity even when the guide has
-- no entry. Reject a replacement occupying the same cell after touch-down.
do
  local actor={x=3,z=5,script=9501}
  local live=actor
  local game={player={map=331,y=0},world={objects=function() return {live} end,
    level=function(_,map,obj,y) return map==331 and (obj.y or 0)==y end}}
  local ds={four=true,game=game,fieldRoute=DS.fieldRoute,current=function() return {mapId="CARE",x=3,y=12} end,
    route={plan=function(g,p,goal)
      assert(g==game and p==game.player and goal.use and goal.actor==actor)
      return {face="up"}
    end}}
  local display={ds=ds,sourceGame=game,stopWalk=function() end}
  local blocked=false
  local hands={available=function() return true end,cell=function() return 3,5 end,
    blocked=function() blocked=true end}
  local mod={world={isBusy=function() return false end}}
  local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")(display,{mapId="CARE"},mod,{},hands)
  local model={mapFull=true,walkLayout={},overview={mapId="CARE"},
    markers={{kind="person",x=3,y=5,npc=actor,script=actor.script}}}
  walk.walkTo(model,0,0)
  assert(game.route.face=="up" and not blocked)
  for key,value in pairs({script=9502,passable=true,y=1}) do
    local old=actor[key]
    actor[key],blocked=value,false
    walk.walkTo(model,0,0)
    assert(blocked and not game.route,key)
    actor[key]=old
  end
  live,blocked={x=3,z=5,script=9501},false
  walk.walkTo(model,0,0)
  assert(blocked and not game.route)
end

-- Repel checks belong to landings, including the last local node.
-- A trip must match its intended destination and use its own controls.
do
  local p={starter=true,map=38,x=371,z=421}
  local game={player=p}
  local opts={encounters="both"}
  local state={game=game,mapId="ROAD",options=opts}
  local ds={four=true,origin={mapId="ROAD",x=352,y=384}}
  function ds:current() return {mapId="ROAD",x=19,y=p.z-384} end
  local checks={}
  function ds:repelBefore(options,node)
    checks[#checks+1]={options=options,y=node.y}
  end
  local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")(
    {sourceGame=game,ds=ds},{mapId="ROAD"},{input={press=function() return 1 end}},state,
    {release=function() end})
  local dest={map=38,x=19,y=38,dir="down"}
  state.node={x=19,y=37,next=dest}
  walk.stepped()
  assert(#checks==1 and checks[1].options==opts and checks[1].y==37)
  p.z=422
  walk.stepped()
  assert(#checks==2 and checks[2].y==38)
  state.node=nil
  state.trip={destination=38,node={next=dest},encounters="repel"}
  p.z=421
  walk.stepped()
  p.z=422
  dest.action="surf"
  walk.stepped()
  dest.action=nil
  p.map=39
  walk.stepped()
  assert(#checks==2)
  p.map=38
  walk.stepped()
  assert(#checks==3 and checks[3].options==state.trip and checks[3].y==38)
end

-- Resume only after the actual Repel expiry script. Its callbacks
-- can carry different context tables for the same game.
do
  local p={map=38}
  local game={player=p,events={id=2022,thread=true},input={isDown=function() return false end}}
  local state,session={}, {page="LOCAL",mapId="ROAD"}
  local opts={textSpeed="manual"}
  local advanced,plans=0,0
  local display={sourceGame=game,explorer={mapFull=true},
    stopWalk=function() state.paused=nil end,noticeShadeActive=function() return false end,
    ds={current=function() return {mapId="ROAD"} end,advanceTravelText=function(_,o,g)
      assert(o==opts and g==game)
      advanced=advanced+1
    end}}
  local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")(display,session,
    {world={isBusy=function() return false end}},state,{available=function() return true end})
  local function begin()
    display.followInteraction({goal={}},function()
      plans=plans+1
      return {goal={},face="up"}
    end,opts)
    walk.scriptStarted({key=2022,ctx={game=game}})
  end
  begin()
  assert(game.route and not state.paused)
  opts.textSpeed="read"
  walk.scriptStarted({key=2021,ctx={game=game}})
  assert(game.route and not state.paused)
  begin()
  assert(not game.route and state.paused.phase=="expiry")
  walk.step(game)
  assert(advanced==1)
  walk.scriptEnded({key=2022,ctx={game=game},completed=false})
  assert(not state.paused and not game.route)
  begin()
  walk.scriptEnded({key=2022,ctx={game={}},completed=true})
  assert(state.paused.phase=="expiry")
  walk.scriptEnded({key=2022,ctx={game=game},completed=true})
  game.events.thread=nil
  for i=1,12 do walk.step(game) end
  assert(plans==1 and game.route.face=="up" and not state.paused)
end

-- A tap inside solid terrain cannot replace a live Gear interaction.
do
  local p={map=38}
  local game={player=p}
  local state,session={},{page="LOCAL",mapId="ROAD"}
  local display={sourceGame=game,stopWalk=function() end,
    ds={four=true,route={},current=function() return {mapId="ROAD",x=0,y=0} end}}
  local blocked=0
  local hands={available=function() return true end,cell=function(_,x) return x,0 end,
    blocked=function() blocked=blocked+1 end}
  local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")(display,session,
    {world={isBusy=function() return false end}},state,hands)
  local model={mapFull=true,precise=true,walkLayout={left=0,top=0,tileSize=1},
    overview={mapId="ROAD",width=6,height=1,rows={"...   "}}}
  game.route={goal={}}
  walk.walkTo(model,4,0)
  assert(blocked==1 and not game.route)
  local pickup={goal={}}
  display.followInteraction(pickup,function() error("should keep route") end,{})
  walk.walkTo(model,4,0)
  assert(blocked==2 and game.route==pickup and not state.node)
  game.player={map=38}
  walk.walkTo(model,4,0)
  assert(blocked==3 and not game.route)
  game.player=p
  display.followInteraction(pickup,function() end,{})
  walk.walkTo(model,2,0)
  assert(blocked==3 and not game.route and state.node and state.tx==2)
end

-- A trainer can intercept an unrelated pickup before battle.started.
do
  local p,npc={map=38,trainers={}},{trainer=6}
  local game={player=p,events={id=3739,thread=true,eyes={{actor=npc}}},
    input={isDown=function() return false end}}
  local state,session={},{page="LOCAL",mapId="ROAD"}
  local plans=0
  local display={sourceGame=game,explorer={mapFull=true},
    stopWalk=function() state.paused=nil end,ds={current=function() return {mapId="ROAD"} end}}
  local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")(display,session,
    {world={isBusy=function() return false end}},state,{available=function() return true end})
  local event={key=3739,ctx={game=game,npc=npc},completed=true}
  local function begin(actor)
    display.followInteraction({goal={actor=actor}},function()
      plans=plans+1
      return {goal={}}
    end,{textSpeed="manual"})
    walk.scriptStarted(event)
  end
  game.route={goal={}}
  walk.scriptStarted(event)
  assert(game.route and not state.paused)
  begin(npc)
  assert(game.route and not state.paused)
  begin()
  assert(not game.route and state.paused.sighting==npc)
  state.paused.phase="return"
  walk.scriptEnded(event)
  assert(not state.paused and not game.route)
  begin()
  state.paused.phase="return"
  p.trainers["6"]=true
  event.completed=false
  walk.scriptEnded(event)
  assert(not state.paused and not game.route)
  event.completed=true
  begin()
  state.paused.phase="return"
  walk.scriptEnded({key=3739,ctx={game=game,npc={}},completed=true})
  for i=1,20 do walk.step(game) end
  assert(plans==0 and state.paused.sighting==npc)
  walk.scriptEnded(event)
  game.events.thread=nil
  for i=1,12 do walk.step(game) end
  assert(game.route and not state.paused and plans==1)
end

-- Only a Gear-owned interaction can be resumed. Revalidate it after
-- every wild battle, including when Game4 has replaced the route table.
do
  local held,busy,blocked,plans=false,false,0,0
  local p={map=38}
  local game={player=p,input={isDown=function(_,key) return held and key=="left" end}}
  local state,session={},{page="LOCAL",mapId="ROAD"}
  local display={sourceGame=game,explorer={mapFull=true},
    stopWalk=function() state.paused=nil end,ds={current=function() return {mapId="ROAD"} end}}
  local hands={available=function() return true end,blocked=function() blocked=blocked+1 end}
  local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")(display,session,
    {world={isBusy=function() return busy end}},state,hands)
  local opts={encounters="flee"}
  local function again()
    plans=plans+1
    if plans==1 then return {goal={},face="up"} end
  end
  local function interrupt()
    game.battle={}
    walk.pause()
    assert(not game.route and state.paused.options==opts)
    game.battle=nil
    state.paused.phase="return"
  end
  local function settle() for i=1,12 do walk.step(game) end end
  display.followInteraction({goal={}},again,opts)
  local checks=0
  p.starter,p.x,p.z=true,371,424
  display.ds.origin={mapId="ROAD",x=352,y=384}
  display.ds.repelBefore=function(_,actual,node)
    assert(actual==opts and node.x==19 and node.y==40)
    checks=checks+1
  end
  local goal=game.route.goal
  game.route={goal={}}
  walk.stepped()
  game.route={goal=goal}
  game.player={map=38,starter=true}
  walk.stepped()
  game.player=p
  p.map=39
  walk.stepped()
  p.map=38
  display.ds.origin.mapId="OTHER"
  walk.stepped()
  assert(checks==0)
  display.ds.origin.mapId="ROAD"
  walk.stepped()
  assert(checks==1)
  interrupt();settle()
  walk.stepped()
  assert(checks==2)
  assert(game.route.face=="up" and plans==1)
  interrupt();settle()
  assert(not game.route and not state.paused and plans==2 and blocked==1)
  display.followInteraction({goal={}},again,opts)
  interrupt();held,busy=true,true
  walk.step(game)
  held,busy=false,false
  settle()
  assert(not game.route and plans==2)
  display.followInteraction({goal={}},again,opts)
  interrupt();game.player={map=38};settle()
  assert(not game.route and plans==2)
  game.route,game.battle={goal={}},{}
  walk.pause()
  assert(not state.paused)
end

-- Safari decoration taps must never substitute a placement, another
-- script, a guest layout or stale ground for an owned object.
do
  local p={map=357,x=48,z=48}
  local cell={covered={[16+15*32]=0x8023}}
  local own,script,blocked,plans=true,8801,0,0
  local game={player=p,world={cell=function() return cell end},
    events={ahead=function(_,at) assert(at.dir=="up");return "script",script end}}
  local ds={four=true,origin={x=32,y=32},current=function()return {mapId="ZONE",x=16,y=16} end,
    route={plan=function(_,_,goal)
      assert(goal.use and goal.x==48 and goal.z==47)
      plans=plans+1
      return {nodes={p},face="up",goal=goal}
    end}}
  local display={ds=ds,sourceGame=game,stopWalk=function() end}
  local hands={available=function() return true end,cell=function()return 16,15 end,
    blocked=function() blocked=blocked+1 end}
  local mod={world={isBusy=function() return false end}}
  local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")(display,{mapId="ZONE"},mod,{},hands)
  local model={mapFull=true,walkLayout={},overview={mapId="ZONE",
    refreshBlocks=function() return true end,editableBlocks=function() return own end}}
  walk.walkTo(model,0,0)
  assert(game.route and game.route.face=="up")
  own=false
  walk.step(game)
  assert(not game.route)
  walk.walkTo(model,0,0)
  assert(not game.route and plans==1 and blocked==1)
  own,script=true,8800
  walk.walkTo(model,0,0)
  assert(not game.route and blocked==2)
  script=8801
  walk.walkTo(model,0,0)
  assert(game.route)
  cell.covered={}
  walk.step(game)
  assert(not game.route)
end

-- The Gen 4 evolution table has seven six-byte records plus padding.
do
  local read=dofile("mod/kanto_gear/adapters/ds/evolutions.lua")
  local raw=string.char(4,0,14,0,156,0,20,0,50,1,100,1,21,0,100,0,101,0)
  local ds={game={cart={member=function(_,path,n)
    assert(path=="a/0/3/4" and n==155)
    return raw..string.rep("\0",26)
  end}},records={name=function(_,kind,n) return kind..n end}}
  local result=read(ds,155)
  assert(#result==3 and result[1].level==14 and result[1].species=="species156")
  assert(result[2].move=="move306" and result[2].species=="species356")
  assert(result[3].partner=="species100")
end

do
  local compat={}
  local session={game={save={party={{isEgg=true}}}}}
  dofile("mod/kanto_gear/runtime/sprites.lua")(nil,nil,nil,nil,nil,nil,compat,{ds={}},nil,{},session)
  assert(compat.partyEgg({slot=1}))
  assert(compat.partyEgg({source={slot=1,isEgg=true}}))
  assert(not compat.partyEgg({slot=1,isEgg=false}))
end

-- Local GTS and Club prompts share hit boxes. Plaza owns a separate list.
do
  local menus,link,plaza={},{},{}
  local blank=function() end
  link.draw=blank
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.gts.App" then return link end
    if name=="src.core.game4.plaza.App" then return plaza end
    if name=="src.core.game4.Preferences" then
      return {viewport=function(dual) assert(dual);return 0,0,1 end}
    end
  end)
  local panel={upperScreen=blank,lowerScreen=blank,update=blank,draw=blank,
    question={},answers={200,248,80,144}}
  local g={pc=panel,player={},canvas={},field=blank,screen=blank,action=blank}
  local ds=setmetatable({game=g,four=true,panelCanvas={}},{__index=menus})
  ds:splitField(true)
  assert(panel.gearLink)
  local taps=0
  function g:pointer(x,y) assert(self.dualScreen and y>=384);taps=taps+1 end
  local function touch(action,x,y)
    ds:menuTouch(action,x*240/256,18+y*180/192)
  end
  touch("down",224,128)
  touch("up",224,96)
  touch("down",224,96)
  panel.question={}
  touch("up",224,96)
  assert(taps==0)
  touch("tap",224,128)
  panel.question,panel.menu=nil,{1,2,3,top=88}
  touch("down",190,96)
  touch("up",190,128)
  panel.menu,panel.roomPage=nil,blank
  panel.scene={lower=blank,rows={{},{}},at=1}
  touch("down",60,20)
  panel.scene.rows[1]={}
  touch("up",60,20)
  assert(taps==1)
  touch("tap",60,20)
  assert(taps==2)
  local list={rows={1,2,3,4,5,6,7},top=0,x=192,y=40,w=56,most=6,at=1}
  g.pc=setmetatable({upperScreen=blank,lowerScreen=blank,update=function(owner)
    assert(not g.dualScreen and owner.view==1)
  end,draw=function() end,dark=0,list=list,pointer=function(owner,x,y)
    owner.tap={x,y};taps=taps+1
  end},plaza)
  ds:splitField(true)
  assert(g.pc.gearPlaza)
  touch("down",216,48)
  touch("up",216,64)
  touch("tap",240,128)
  assert(list.top==1 and list.at==7 and taps==2)
  touch("down",216,48)
  list.top=0
  touch("up",216,48)
  assert(taps==2)
  touch("tap",216,64)
  assert(taps==3)
  g.pc:update()
end

-- Voltorb Flip uses one field panel for several distinct touch surfaces.
do
  local menus,flip={},{}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.VoltorbFlip" then return flip end
    if name=="src.core.game4.Preferences" then
      return {viewport=function(dual) assert(dual);return 0,0,1 end}
    end
  end)
  local panel=setmetatable({doing="wait",board={memo={[0]={},{}}},at=0,
    pads={[0]={200,80},{224,80}}},flip)
  local blank=function() end
  panel.update=blank
  panel.words={done=true,update=blank}
  local g={menu=panel,fieldPanel=true,player={},canvas={},field=blank,screen=blank,action=blank}
  local ds=setmetatable({game=g,four=true,panelCanvas={}},{__index=menus})
  ds:splitField(true)
  local taps=0
  function g:pointer(x,y) assert(self.dualScreen and y>=384);taps=taps+1 end
  local function touch(action,x,y)
    ds:menuTouch(action,x*240/256,18+y*180/192)
  end
  touch("down",20,20)
  touch("up",52,20)
  touch("down",20,20)
  touch("move",35,20)
  touch("up",20,20)
  touch("down",20,20)
  panel.board.memo={[0]={},{}}
  touch("up",20,20)
  touch("down",20,20)
  panel.doing,panel.pencil="memo",true
  touch("up",20,20)
  touch("down",212,92)
  touch("up",236,92)
  touch("down",212,92)
  panel.at=1
  touch("up",212,92)
  assert(taps==0)
  touch("tap",212,92)
  panel.doing,panel.ask="quit",{x=200,y=80}
  touch("down",224,128)
  touch("up",224,96)
  touch("down",224,96)
  panel.ask={x=200,y=80}
  touch("up",224,96)
  assert(taps==1)
  touch("tap",224,128)
  panel.doing,panel.ask,panel.menu="menu",nil,{x=136,y=64,width=104,items={1,2,3}}
  touch("down",185,126)
  touch("up",185,80)
  assert(taps==2)
  touch("down",180,80)
  touch("up",182,82)
  assert(taps==3)
  panel.menu,panel.doing=nil,"quit"
  local words=panel.words
  words.done,words.delay,words.chars=false,7,{}
  touch("down",224,96)
  words:update()
  assert(words.delay==0)
  words.delay,words.chars=7,{}
  words:update()
  assert(words.delay==7)
  touch("up",224,96)
  touch("down",224,96)
  words.done,panel.ask=true,{x=200,y=80}
  touch("up",224,96)
  assert(taps==3)
end

-- Hall of Fame teams need two full-size screens. A slide across the exit,
-- page arrows or league record controls should not send a native press.
do
  local menus,hall,rank,league={},{},{},{}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.HallOfFame" then return league end
    if name=="src.core.game4.hall.Showcase" then return hall end
    if name=="src.core.game4.hall.Rankings" then return rank end
    if name=="src.core.game4.Preferences" then
      return {viewport=function(dual) assert(dual);return 0,0,1 end}
    end
  end)
  local blank=function() end
  local g={player={},canvas={},field=blank,screen=blank,action=blank}
  local app=setmetatable({teams={},team={},page=1,state="input",draw=blank,update=blank},hall)
  g.pc=app
  local ds=setmetatable({game=g,four=true,panelCanvas={}},{__index=menus})
  ds:splitField(true)
  local taps=0
  function g:pointer(x,y) assert(self.dualScreen and y>=384);taps=taps+1 end
  local function touch(action,x,y)
    ds:menuTouch(action,x*240/256,18+y*180/192)
  end
  touch("down",56,64)
  touch("up",128,64)
  touch("down",244,104)
  touch("up",224,176)
  touch("down",200,128)
  app.team={}
  touch("up",200,128)
  assert(taps==0)
  touch("tap",200,128)
  assert(taps==1)
  g.pc=setmetatable({board={{},{}},index=0,state="browse",draw=blank,update=blank},rank)
  ds:splitField(true)
  touch("down",220,176)
  touch("up",40,176)
  touch("down",16,96)
  touch("up",240,96)
  touch("down",45,176)
  g.pc.index=1
  touch("up",45,176)
  touch("down",45,176)
  g.pc.state="delete"
  touch("up",45,176)
  assert(taps==1)
  touch("tap",220,176)
  assert(taps==2)
  g.pc=setmetatable({realtime=true,draw=blank,update=blank},league)
  ds:splitField(true)
  assert(g.pc.gearLower==ds and g.pc.draw~=blank and g.pc.update==blank)
  local draw=g.pc.draw
  ds:splitField(true)
  assert(g.pc.draw==draw)
end

-- Photo Album and Mailbox use Screen:menu and Screen:ask on the PC.
-- Crossing the No/Yes border must never erase the selected entry.
do
  local menus,screen={},{ask=function() end,menu=function() end}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.mail.Screen" then return screen end
    if name=="src.core.game4.Preferences" then return {viewport=function() return 0,0,1 end} end
  end)
  local app=setmetatable({},{__index=screen})
  local g={pc=app,player={},canvas={}}
  local ds=setmetatable({game=g,four=true,fieldAvailable=true},{__index=menus})
  local taps=0
  function g:pointer() taps=taps+1 end
  local function touch(action,y)
    ds:menuTouch(action,220*240/256,18+y*180/192)
  end
  local function choices() return {x=192,y=88,width=48,items={"View","Erase","Move","Exit"}} end
  app.list=choices()
  touch("down",110);touch("up",121)
  touch("down",115);touch("up",122)
  touch("down",128);app.list=choices();touch("up",128)
  touch("down",128);touch("move",104);touch("up",128)
  assert(taps==0)
  touch("down",128);touch("up",130)
  assert(taps==1)
  app.list,app.prompt=nil,{x=200,y=128}
  touch("down",164);touch("up",157)
  touch("down",150);app.prompt={x=200,y=128};touch("up",150)
  touch("down",154);touch("move",161);touch("up",154)
  assert(taps==1)
  touch("down",164);touch("up",160)
  touch("down",145);touch("up",159)
  assert(taps==3)
end

-- Frontier team selection has separate Confirm and Cancel targets. Do not
-- submit a changed order or enter the Pokémon under the end of a slide.
do
  local menus,selectTeam={},{}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.frontier.Select" then return selectTeam end
    if name=="src.core.game4.Preferences" then
      return {viewport=function() return 0,0,1 end}
    end
  end)
  local blank=function() end
  local g={player={party={{},{},{}}},canvas={},field=blank,screen=blank,action=blank}
  local app=setmetatable({order={2,1,3},mons={{},{},{}},player=g.player,draw=blank,update=blank},selectTeam)
  g.pc=app
  local ds=setmetatable({game=g,four=true,panelCanvas={}},{__index=menus})
  ds:splitField(true)
  assert(app.gearLower==ds and app.gearFrontier)
  local taps=0
  function g:pointer() taps=taps+1 end
  local function touch(action,x,y)
    ds:menuTouch(action,x*240/256,18+y*180/192)
  end
  touch("down",60,24)
  touch("up",180,24)
  touch("down",220,185)
  touch("up",220,168)
  touch("down",220,168)
  touch("move",220,185)
  touch("up",220,168)
  touch("down",220,168)
  app.order[1],app.order[2]=1,2
  touch("up",220,168)
  assert(taps==0)
  touch("down",220,168)
  touch("up",220,168)
  assert(taps==1)
  touch("down",60,24)
  app.details={}
  touch("up",60,24)
  assert(taps==1)
end

-- The Dex polls each scrollbar twice per tick, including after a fast swipe.
-- Ordinary choices stay release-driven and the next native pen press wins.
do
  local menus,class,stylus={},{},{}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.Dex" then return class end
  end)
  function stylus:press(x,y) self.x,self.y,self.down=x,y,true end
  function stylus:held() return "native" end
  local pen=setmetatable({},{__index=stylus})
  local dex=setmetatable({stylus=pen,bars={list={row=19,to=19}},show={},tick=1},class)
  function dex:mousepressed(x,y,b) assert(b==1);pen:press(x/2,y/2) end
  local g={menu={panel=dex},player={},canvas={}}
  local ds=setmetatable({game=g,four=true,fieldAvailable=true},{__index=menus})
  local function touch(action,x,y)
    ds:menuTouch(action,x*240/256,18+y*180/192)
  end
  touch("down",242,32)
  touch("up",242,120)
  assert(pen.y==32 and pen:held()==242 and select(2,pen:held())==120)
  dex.tick=2
  assert(pen:held()==nil and pen:held()=="native" and not pen.down)
  touch("down",8,80)
  touch("move",138,80)
  assert(pen:held()==138)
  ds:menuTouch("cancel")
  assert(pen:held()==8)
  dex.tick=3
  assert(pen:held()==nil)
  dex.bars,dex.notice,dex.want={page={row=20,to=20}},5,{heightMin=30,heightMax=112}
  touch("down",150,60)
  touch("move",110,60)
  assert(pen:held()==110)
  ds:menuTouch("cancel")
  assert(pen:held()==164)
  dex.tick=4
  assert(pen:held()==nil)
  touch("down",52,130)
  dex.show={}
  assert(pen:held()==nil)
  ds:menuTouch("cancel")
  touch("down",40,174)
  assert(not ds.stylus)
  ds:menuTouch("cancel")
  touch("down",216,176)
  touch("up",40,176)
  assert(ds.nativeSlid)
  dex.bars={menu={row=20,to=20}}
  touch("down",216,176)
  touch("move",40,176)
  touch("up",216,176)
  assert(ds.nativeSlid)
  dex.bars={tabs={row=20,to=20}}
  touch("down",155,176)
  touch("up",220,176)
  assert(ds.nativeSlid)
  dex.bars={cover={row=19,to=19}}
  touch("down",160,64)
  touch("up",64,64)
  pen:press(7,8)
  assert(pen.x==7 and pen:held()=="native")
end

-- Frontier pages with paired screens put the prize or player details above
-- the interactive card. A fast rub may finish before the next 30 Hz poll.
do
  local menus,card={},{}
  local blank=function() end
  local page={methods={draw=blank}}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.frontier.Page" then return page end
    if name=="src.core.game4.frontier.ScratchCard" then return card end
  end)
  local app=setmetatable({pair=true,state="scratch",mask={},draw=blank,update=blank,
    stylus=function() return "native" end},card)
  local g={pc=app,player={},canvas={},field=blank,screen=blank,action=blank}
  local ds=setmetatable({game=g,four=true,panelCanvas={}},{__index=menus})
  ds:splitField(true)
  assert(app.gearLower==ds)
  local function touch(action,x,y)
    ds:menuTouch(action,x*240/256,18+y*180/192)
  end
  touch("down",42,28)
  touch("move",68,28)
  touch("up",68,48)
  touch("down",118,28)
  touch("up",118,28)
  assert(app:stylus()==42 and app:stylus()==68)
  local x,y=app:stylus()
  assert(x==68 and y==48 and app:stylus()==nil)
  assert(app:stylus()==118 and app:stylus()==nil and app:stylus()=="native")
  touch("down",42,28)
  for i=1,20 do touch("move",42+i,28) end
  assert(#ds.stylus.samples==4 and ds.stylus.samples[4].x==62)
  ds:menuTouch("cancel")
  assert(app:stylus()==nil and #app.gearScratches==0)
  touch("down",42,28)
  touch("up",60,28)
  app.mask={}
  assert(app:stylus()==nil and app:stylus()=="native")
  app.state,app.asking="ask",{}
  touch("down",210,112)
  touch("up",210,80)
  assert(ds.nativeSlid)
  g.pc={draw=blank,update=blank}
  ds:splitField(true)
  assert(not g.pc.gearLower)
end

-- Fly and the Pokémon Center wall map scroll the window around a fixed cursor.
do
  local menus,fly={},{}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.FlyMap" then return fly end
  end)
  local app=setmetatable({left=1,right=45,x=17,bold={width=function()return 22 end},
    text={message=function()return "" end}},fly)
  function app:mousepressed(x,y) self.anchor={x/2,y/2} end
  local ds=setmetatable({fieldAvailable=true,game={menu=app,fieldPanel=true,player={},canvas={}},four=true},{__index=menus})
  local function touch(action,x,y)
    ds:menuTouch(action,x*240/256,18+y*180/192)
  end
  touch("down",160,80)
  app.panel="new location artwork"
  touch("move",156,80)
  assert(app.left==1 and not app.anchor)
  touch("move",145,80)
  assert(app.left==4)
  touch("up",42,80)
  assert(app.left==16 and app.x==17)
  app.left,app.right=1,26
  touch("down",160,80)
  touch("move",100,80)
  assert(app.left==3)
  touch("up",200,80)
  assert(app.left==1 and not ds.stylus)
  app.menu={x=24,y=32}
  touch("down",38,72)
  touch("up",38,48)
  assert(not app.anchor and ds.nativeSlid)
end

-- Geonet samples the held pen, and otherwise treats a quick release as zoom.
do
  local menus,globe={},{}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.field.Geonet" then return globe end
  end)
  local app=setmetatable({globe=true},globe)
  function app:mousepressed(x,y) self.touch={x=x/2,y=y/2} end
  local ds=setmetatable({fieldAvailable=true,game={menu=app,fieldPanel=true,player={},canvas={}},four=true},{__index=menus})
  local function touch(action,x,y)
    ds:menuTouch(action,x*240/256,18+y*180/192)
  end
  local function begin()
    touch("down",120,72)
    assert(app.touch.x==120 and app.touch.y==72)
    app.drag,app.touch=app.touch,nil
    app.drag.left=4
  end
  begin()
  touch("up",157,80)
  local x,y=app.stylus()
  assert(x==157 and y==80 and app.drag.left==0 and not app.stylus)
  app.drag=nil
  begin()
  touch("up",120,72)
  assert(app.stylus()==nil and app.drag.left==4 and not app.stylus)
  app.drag=nil
  begin()
  touch("move",126,74)
  assert(app.stylus()==126 and app.drag.left==0)
  ds:menuTouch("cancel")
  assert(not app.stylus and not app.drag and not app.touch)
  touch("down",220,172)
  assert(not ds.stylus and not app.touch)
end

-- Ball Capsule seals follow the companion until release, even between ticks.
do
  local menus,editor={},{}
  editor.__index=editor
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.BallCapsuleEditor" then return editor end
  end)
  function editor:targets()
    return {{x=8,y=16,w=16,h=16,case=1},{x=180,y=60,w=20,h=20,slot=1},
      {x=76,y=159,w=56,h=24,button=4}}
  end
  function editor:pointer(x,y) self.px,self.py=x,y end
  function editor:stylus() return "native" end
  local app=setmetatable({editing=true,active=true,queue={},slots={{x=190,y=70,rank=1},{x=198,y=70,rank=0}}},editor)
  local ds=setmetatable({fieldAvailable=true,game={pc=app,player={},canvas={}},four=true},{__index=menus})
  local function touch(action,x,y)
    ds:menuTouch(action,x*240/256,18+y*180/192)
  end
  touch("down",16,24)
  assert(app.px==16 and app.py==24)
  touch("up",190,70)
  local x,y=app:stylus()
  assert(x==190 and y==70 and app:stylus()==nil and app:stylus()=="native")
  touch("down",184,66)
  app.slots[1].rank,app.slots[2].rank=0,1
  touch("move",40,50)
  assert(app:stylus()==40)
  ds:menuTouch("cancel")
  x,y=app:stylus()
  assert(x==190 and y==70 and app:stylus()==nil)
  assert(app.slots[1].rank==1 and app.slots[2].rank==0)
  touch("down",16,24)
  touch("up",160,54)
  app:pointer(3,5) -- rejected pickup, next native press
  assert(app.px==3 and app:stylus()=="native")
  touch("down",104,171)
  assert(not ds.stylus and app.px==3)
  ds:menuTouch("cancel")
  app.question={}
  touch("down",220,96)
  touch("up",220,64)
  assert(app.px==3)
  app.question=nil
  app.buttons={{104,171,28,12},{192,171,28,12}}
  touch("down",192,171)
  touch("up",104,171)
  assert(ds.nativeSlid)
  app.editing=false
  app.menu={items={1,2,3,4}}
  touch("down",204,176)
  touch("up",204,104)
  assert(ds.nativeSlid)
  app.menu,app.other=nil,1
  touch("down",40,24)
  touch("up",96,24)
  assert(ds.nativeSlid)
  local blank=function() end
  app.draw,app.update=blank,blank
  ds.game.field,ds.game.screen,ds.game.action=blank,blank,blank
  ds:splitField(true)
  assert(app.gearLower==ds and app.draw~=blank)
  assert(app.px==3)
end

-- Storage samples held positions after the initial press, including when
-- an entire companion gesture fits between two native ticks.
do
  local menus,pc,pen,bag={},{},{},{}
  local grid={move=3,party=5,tray=4}
  local flow={hit=function(list,x,y) if list and x<40 and y<70 then return 1 end end}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.Bag" then return bag end
    if name=="src.core.game4.field.PC" then return pc end
    if name=="src.core.game4.Flow" then return flow end
    if name=="src.core.game4.boxes.Grid" then return grid end
  end)
  function pen:press(x,y) self.x,self.y,self.down=x,y,true end
  function pen:held() return "native" end
  local record={}
  local app=setmetatable({layout=3,mode=2,places={slots={},party={}},
    store={active=0,at=function(_,i) if i==0 or i==30 then return record end end},
    stylus=setmetatable({},{__index=pen}),dragged=true},pc)
  function app:pointer(x,y) self.stylus:press(x,y) end
  local ds=setmetatable({fieldAvailable=true,game={pc=app,player={},canvas={}},four=true},{__index=menus})
  local function touch(action,x,y)
    ds:menuTouch(action,x*240/256,18+y*180/192)
  end
  local stylus=app.stylus
  touch("down",24,52)
  assert(stylus.x==24 and stylus.y==52)
  touch("up",72,76)
  local x,y=stylus:held()
  assert(x==72 and y==76 and not stylus:held() and stylus:held()=="native")
  app.layout=grid.party
  touch("down",24,52)
  touch("move",72,76)
  assert(stylus:held()==72)
  ds:menuTouch("cancel")
  assert(stylus:held()==-1 and not stylus:held())
  app.layout=grid.move
  touch("down",24,52)
  app.store.active=1
  touch("up",72,76)
  assert(stylus:held()==-1 and not stylus:held())
  touch("down",24,52)
  stylus:press(44,55)
  assert(stylus:held()=="native" and stylus.x==44)
  ds:menuTouch("cancel")
  app.prompt={}
  touch("down",224,145)
  touch("move",224,112)
  touch("up",224,145)
  assert(ds.nativeSlid)
  touch("down",224,112)
  app.prompt={}
  touch("up",224,112)
  assert(ds.nativeSlid)

  app.prompt=nil
  app.selected=0
  app.places.layouts={[3]={boxes={}}}
  function app:shown() return false end
  function app:menuOpen() return true end
  function flow.hit(list,x,y)
    if list==app.places.layouts[3].boxes then return y<100 and 36 or 41 end
  end
  touch("down",212,68)
  touch("move",212,148)
  touch("up",212,68)
  assert(ds.nativeSlid)
  touch("down",212,68)
  record={}
  touch("up",212,68)
  assert(ds.nativeSlid)
  touch("down",212,68)
  app.store.active=2
  touch("up",212,68)
  assert(ds.nativeSlid)
  touch("down",212,68)
  touch("up",214,69)
  assert(not ds.nativeSlid)
  app.paper=0
  touch("down",212,148)
  app.paper=1
  touch("up",212,148)
  assert(ds.nativeSlid)
  app.paper=nil
  app.marking={value=0}
  touch("down",212,148)
  app.marking.value=1
  touch("up",212,148)
  assert(ds.nativeSlid)
  touch("down",212,148)
  touch("up",212,148)
  assert(not ds.nativeSlid)
  app.marking=nil
  app.detail=setmetatable({items={{},{}}},bag)
  touch("down",60,56)
  touch("up",185,56)
  assert(ds.nativeSlid)
  touch("down",185,56)
  app.detail.items[2]={}
  touch("up",185,56)
  assert(ds.nativeSlid)
end

-- A swipe into Delete or either Yes must not remove a battle video.
do
  local menus,class={},{}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.recorder.App" then return class end
    if name=="src.core.game4.Preferences" then
      return {viewport=function() return 0,0,1 end}
    end
  end)
  local app=setmetatable({main={},sub={},engines={},choices={{x=42,y=40},{x=42,y=112}}},class)
  app.lower=app.main
  local hits=0
  local g={pc=app,player={},canvas={},pointer=function() hits=hits+1 end}
  local ds=setmetatable({game=g,four=true},{__index=menus})
  local function touch(action,x,y) ds:menuTouch(action,x*240/256,18+y*180/192) end
  touch("down",128,40);touch("up",128,112)
  touch("down",128,112);app.choices[2]={x=42,y=112};touch("up",128,112)
  assert(hits==0)
  touch("down",128,112);touch("up",140,112)
  assert(hits==1)
  app.choices,app.lower=nil,app.sub
  app.sub.panel,app.sub.shown,app.main.notice=84,true,"Delete?"
  touch("down",188,56);touch("up",76,56)
  touch("down",76,56);app.main.notice="Really?";touch("up",76,56)
  touch("down",76,56);touch("move",188,56);touch("up",76,56)
  assert(hits==1)
  touch("down",188,56);touch("up",200,56)
  assert(hits==2)
  app.sub.panel,app.subject=6,{}
  touch("down",128,32);touch("up",128,88)
  touch("down",128,88);app.subject={};touch("up",128,88)
  assert(hits==2)
  touch("down",128,88);touch("up",132,88)
  assert(hits==3)
  g.battle={}
  app.child={battle=g.battle,ready=true}
  ds.replaying=function() return true end
  ds.fieldAvailable,app.gearLower=true,ds
  touch("down",128,88);touch("up",128,168)
  assert(ds.nativeSlid)
end

-- The Hall uses a four-column type grid with a single wide summary
-- button. A type, prompt or rank change invalidates a held confirmation.
do
  local menus,class={},{}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.frontier.HallBoard" then return class end
    if name=="src.core.game4.Preferences" then
      return {viewport=function() return 0,0,1 end}
    end
  end)
  local panel=setmetatable({kinds={},ranks={[1]=3},ready=true},class)
  local hits=0
  local g={pc={state="child",child=panel},player={},canvas={},pointer=function() hits=hits+1 end}
  local ds=setmetatable({game=g,four=true},{__index=menus})
  local function touch(action,x,y) ds:menuTouch(action,x*240/256,18+y*180/192) end
  touch("down",32,20);touch("up",96,20)
  touch("down",96,20);panel.ranks[1]=4;touch("up",96,20)
  touch("down",96,20);touch("move",96,56);touch("up",96,20)
  assert(hits==0)
  touch("down",96,162);touch("up",144,162)
  assert(hits==1)
  panel.prompt={};panel.ready=false
  touch("down",196,128);touch("up",196,96)
  touch("down",216,96);panel.prompt={};touch("up",216,96)
  assert(hits==1)
  touch("down",196,96);touch("up",216,96)
  assert(hits==2)
end

-- Stop the Arcade board on contact, including when a release arrives
-- after the Frontier room has moved on. A grey button cannot arm a stop.
do
  local menus,class={},{}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.frontier.ArcadeBoard" then return class end
  end)
  local board=setmetatable({button=2},class)
  local app={state="child",child=board}
  local hits=0
  function app:pointer(x,y,above)
    assert(not above and (x-128)^2+(y-96)^2<32^2)
    hits=hits+1
  end
  local ds=setmetatable({game={pc=app,player={},canvas={}},four=true},{__index=menus})
  local function touch(action,x) assert(ds:menuTouch(action,x*240/256,108)) end
  touch("down",128)
  board.running,board.button=true,0
  touch("up",128)
  touch("down",160);touch("move",128);touch("up",128)
  assert(hits==0)
  touch("down",159)
  assert(hits==1)
  app.child=nil
  touch("up",128)
  assert(hits==1)
  app.child=board
  touch("tap",128)
  board.stopped=true
  touch("down",128);touch("cancel",128)
  assert(hits==2 and not ds.arcadePress)
end

-- Factory input uses the host grid. On the receiving screen the wide
-- action spans the hidden Back button. Changing offers invalidates a hold.
do
  local menus,rental={},{}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.frontier.FactoryRental" then return rental end
    if name=="src.core.game4.Preferences" then
      return {viewport=function() return 0,0,1 end}
    end
  end)
  local panel=setmetatable({kind="take",menu=true,labels={},grid={
    {area={44,83,44,83}},{area={44,83,100,139}},{area={44,83,156,195}},
    {area={-1,-1,-1,-1}},{area={116,139,12,75}},{area={116,139,180,243}},
    {area={116,139,12,115}},{area={116,140,140,243}},
  }},rental)
  local hits=0
  local g={pc={state="child",child=panel},player={},canvas={},pointer=function() hits=hits+1 end}
  local ds=setmetatable({game=g,four=true},{__index=menus})
  local function touch(action,x,y) ds:menuTouch(action,x*240/256,18+y*180/192) end
  touch("down",64,64);touch("up",120,64)
  touch("down",64,128);touch("up",192,128)
  touch("down",64,128);panel.labels={};touch("up",64,128)
  assert(hits==0)
  touch("down",64,128);touch("up",90,128)
  assert(hits==1)
  panel.ask={}
  touch("down",224,128);touch("up",224,96)
  touch("down",224,96);touch("move",224,128);touch("up",224,96)
  touch("down",224,96);panel.ask={};touch("up",224,96)
  assert(hits==1)
  touch("down",224,96);touch("up",224,96)
  assert(hits==2)
end

-- Castle purchases and information can spend points. Neither a different
-- button nor a replacement offer at the same coordinates may receive up.
do
  local menus,party,foes={},{},{}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.frontier.CastleParty" then return party end
    if name=="src.core.game4.frontier.CastleFoes" then return foes end
    if name=="src.core.game4.Preferences" then
      return {viewport=function() return 0,0,1 end}
    end
  end)
  for _,class in ipairs({party,foes}) do
    local panel=setmetatable({challenge={},prompt=true},class)
    local hits=0
    local g={pc={state="child",child=panel},player={},canvas={},pointer=function() hits=hits+1 end}
    local ds=setmetatable({game=g,four=true},{__index=menus})
    local function touch(action,x,y) ds:menuTouch(action,x*240/256,18+y*180/192) end
    touch("down",64,56);touch("up",128,56)
    panel.prompt=false
    panel.list={items={"heal","rent"},y=8}
    touch("down",180,80);touch("up",180,104)
    panel.list=nil
    panel.shop={page=0}
    touch("down",64,51);touch("up",190,51)
    touch("down",64,51);panel.shop.page=1;touch("up",64,51)
    panel.ask={}
    touch("down",224,128);touch("up",224,96)
    touch("down",224,96);touch("move",224,128);touch("up",224,96)
    touch("down",224,96);panel.ask={};touch("up",224,96)
    assert(hits==0)
    touch("down",224,96);touch("up",224,96)
    assert(hits==1)
  end
end

-- Frontier room menus accept any tap as confirmation, so stale releases,
-- headings, margins and page turns must never send a confirmation.
do
  local menus,room,hits={},{},{}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.frontier.App" then return room end
  end)
  local app=setmetatable({state="run",upper=true,drawLower=function() end},room)
  function app:pointer(x,y,above) assert(above); hits[#hits+1]=y end
  function app:action(key) hits[#hits+1]=key end
  local ds=setmetatable({game={pc=app,player={},canvas={}},four=true},{__index=menus})
  ds:menuTouch("down",120,126)
  app.menu={text={"YES","NO"}}
  ds:menuTouch("up",120,126)
  ds:menuTouch("down",120,126)
  ds:menuTouch("up",120,88)
  ds:menuTouch("down",120,88)
  ds:menuTouch("move",120,126)
  ds:menuTouch("up",120,88)
  ds:menuTouch("tap",120,24)
  assert(#hits==0)
  ds:menuTouch("tap",120,126)
  assert(hits[1]==128)
  local m={shown=true,x=2,y=3,list=true,rows=8,items={{}},top=0}
  for i=2,10 do m.items[i]={text="row",value=i} end
  app.menu=m
  ds:menuTouch("tap",120,35)
  ds:menuTouch("tap",226,110)
  assert(#hits==2 and hits[2]=="right")
  ds:menuTouch("down",120,60)
  m.top=2
  ds:menuTouch("up",120,60)
  ds:menuTouch("tap",12,110)
  ds:menuTouch("tap",120,60)
  assert(#hits==4 and hits[3]=="left" and hits[4]==48)
end

do
  local calls=0
  local menus={}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function()
    return {viewport=function() return 5,7,2 end}
  end)
  local g={player={},canvas={},menu={},pointer=function(_,x,y)
    assert(x==517 and y==391)
    calls=calls+1
  end}
  local ds=setmetatable({game=g,four=true},{__index=menus})
  local resets, cancelled = 0, 0
  function g:releaseTouches(value)
    resets = resets + 1
    return value
  end
  ds:bindTouchReset(function() error("stale callback") end)
  local installed = g.releaseTouches
  ds:bindTouchReset(function()
    cancelled = cancelled + 1
    ds:menuTouch("cancel")
  end)
  assert(installed == g.releaseTouches)
  ds:menuTouch("down",120,108)
  assert(g:releaseTouches(42) == 42 and resets == 1 and cancelled == 1)
  ds:menuTouch("up",120,108)
  assert(calls == 0 and not ds.menuDown)
  ds:menuTouch("down",120,108)
  g.menu={}
  ds:menuTouch("up",120,108)
  ds:menuTouch("tap",120,17)
  assert(calls==0)
  ds:menuTouch("tap",120,108)
  assert(calls==1)
  ds:menuTouch("down",120,108)
  g.menu.saving={}
  ds:menuTouch("up",120,108)
  assert(calls==1)
  g.menu,g.prompt,g.dialog=nil,true,"Would you like to rest?"
  g.isPrinting=function() return true end
  assert(ds:fieldMenu()==g.prompt and not ds:fieldMenu(true))
  ds:menuTouch("down",120,108)
  g.isPrinting=function() return false end
  g.pages={"Second page"}
  assert(not ds:fieldMenu(true))
  g.pages={}
  assert(ds:fieldMenu(true)==g.prompt)
  ds:menuTouch("up",120,108)
  assert(calls==1)
  ds:menuTouch("tap",120,108)
  assert(calls==2)
  g.battle={}
  assert(not ds:menuTouch("tap",120,108))
  g.battle={tutorialMode=true,phase="choose",menu="command",gearSplit=true}
  ds.panelCanvas,ds.splitAvailable,ds.lowerBattleMenu={},true,DS.lowerBattleMenu
  ds:menuTouch("down",120,108)
  g.battle.menu="moves"
  ds:menuTouch("up",120,108)
  assert(calls==2 and not ds.menuDown)
  ds:menuTouch("tap",120,108)
  assert(calls==3)
end

-- A touch must still refer to the displayed offer after a page change.
do
  local menus,Counter,Bag,calls={},{},{},0
  local items={17,18,19,20,21,22,23,24}
  local shop=setmetatable({page="list",first=0,goods={},items=items},Counter)
  local g={canvas={},player={},menu=shop,pointer=function() calls=calls+1 end}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.Preferences" then return {viewport=function() return 0,0,1 end} end
    if name=="src.core.game4.Counter" then return Counter end
    if name=="src.core.game4.Bag" then return Bag end
  end)
  local ds=setmetatable({game=g,four=true,fieldAvailable=true},{__index=menus})
  ds:menuTouch("down",45,65)
  shop.first=6
  ds:menuTouch("up",45,65)
  ds:menuTouch("down",45,65)
  items[7]=30
  ds:menuTouch("up",45,65)
  ds:menuTouch("down",16,185)
  ds:menuTouch("up",55,185)
  shop.page,shop.item,shop.quantity="quantity",17,1
  ds:menuTouch("down",125,110)
  ds:menuTouch("up",155,110)
  ds:menuTouch("down",125,185)
  shop.quantity=2
  ds:menuTouch("up",125,185)
  shop.words={done=false}
  ds:menuTouch("down",125,185)
  shop.words.done=true
  ds:menuTouch("up",125,185)
  shop.page,shop.prompt="confirm",{}
  ds:menuTouch("down",210,75)
  ds:menuTouch("move",210,110)
  ds:menuTouch("up",210,75)
  assert(calls==0)
  ds:menuTouch("tap",210,75)
  assert(calls==1)
  local bag=setmetatable({items=items,selection=1,pocket=2},Bag)
  g.menu=bag
  ds:menuTouch("down",45,65)
  bag.selection=7
  ds:menuTouch("up",45,65)
  ds:menuTouch("down",45,30)
  ds:menuTouch("up",80,30)
  bag.running,bag.words=true,{message={shown=0,text="?"}}
  ds:menuTouch("down",45,65)
  bag.words.message.shown=1
  ds:menuTouch("up",45,65)
  bag.actions={1,2,3,4,5}
  ds:menuTouch("down",45,150)
  ds:menuTouch("up",140,150)
  assert(calls==1)
  ds:menuTouch("tap",140,150)
  assert(calls==2)

  -- Both the Party Give picker and Berry Pots forward directly into a
  -- child Bag. The parent stays open across item and action changes.
  for _,kind in ipairs({"party","field","pots"}) do
    local owner={}
    local child=setmetatable({items={149,150},selection=1,pocket=5},Bag)
    owner.bag=child
    g.pc,g.menu=nil,nil
    if kind=="pots" then g.pc=owner
    elseif kind=="field" then g.menu={panel=owner}
    else g.menu=owner end
    local before=calls
    ds:menuTouch("down",116,70)
    ds:menuTouch("up",124,70)
    ds:menuTouch("down",116,70)
    ds:menuTouch("move",124,70)
    ds:menuTouch("up",116,70)
    ds:menuTouch("down",45,70)
    child.items[1]=151
    ds:menuTouch("up",45,70)
    ds:menuTouch("down",45,70)
    owner.bag=setmetatable({items=child.items,selection=1,pocket=5},Bag)
    ds:menuTouch("up",45,70)
    assert(calls==before)
    ds:menuTouch("down",45,70)
    ds:menuTouch("up",47,70)
    assert(calls==before+1)
    owner.bag.actions={1,false,false,false,5}
    ds:menuTouch("down",95,152)
    ds:menuTouch("up",85,152)
    assert(calls==before+1)
    ds:menuTouch("tap",45,152)
    assert(calls==before+2)
  end
end

-- Field Bag quantity, sale and confirmation controls share the lower screen.
do
  local menus,Bag,calls={},{},0
  local qty={count=1,places=3,digits=2}
  local bag=setmetatable({panel="image",toss=qty},Bag)
  local g={canvas={},player={},menu=bag,pointer=function() calls=calls+1 end}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.Preferences" then return {viewport=function() return 0,0,1 end} end
    if name=="src.core.game4.Bag" then return Bag end
  end)
  local ds=setmetatable({game=g,four=true},{__index=menus})
  ds:menuTouch("down",158,110)
  ds:menuTouch("up",188,110)
  ds:menuTouch("down",188,110)
  ds:menuTouch("move",188,155)
  ds:menuTouch("up",188,110)
  ds:menuTouch("down",130,185)
  qty.count=2
  ds:menuTouch("up",130,185)
  assert(calls==0)
  ds:menuTouch("tap",130,185)
  assert(calls==1)
  g.menu={panel=bag}
  qty.places=2
  ds:menuTouch("down",130,110)
  ds:menuTouch("up",158,110)
  ds:menuTouch("down",210,185)
  ds:menuTouch("up",130,185)
  qty.over,bag.question,bag.resolve=true,true,function() end
  ds:menuTouch("down",210,110)
  ds:menuTouch("up",210,75)
  ds:menuTouch("down",210,75)
  bag.resolve=function() end
  ds:menuTouch("up",210,75)
  assert(calls==1)
  ds:menuTouch("tap",210,75)
  assert(calls==2)
end

-- Game4 script lists, including odd final rows and a replaced callback.
do
  local menus={}
  local rows={buttons=true}
  local function opt(i)
    local text=i==1 and "BUY" or "Row "..i
    return {button={text=text},value=i}
  end
  local g={canvas={},player={},dualScreen=true,bottom={},list={cursor=1,items=rows,done=function()end}}
  local skin={partyInfoWidth=function(_,s) return #s*6 end}
  local ds=setmetatable({game=g,four=true,translate=function(s) assert(s=="BUY");return "KAUFEN" end},{__index=menus})
  local sent={}
  function g:pointer(x,y) sent[#sent+1]={x=x/2,y=(y-384)/2} end
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.Preferences" then return {viewport=function() return 0,0,1 end} end
    if name=="src.core.game4.field.Choices" then
      return {pointer=function(probe,x,y)
        local n=#probe.list.items
        local row=math.floor((y-96)/48+(math.ceil(n/(n>4 and 2 or 1))+2)/2)
        local at=n<=4 and row or math.min(n,2*row-(x<128 and 1 or 0))
        probe.pressing={at=at}
      end}
    end
  end)
  rows[1]=opt(1)
  assert(not ds:fieldList(g.list,skin))
  for n=2,8 do
    rows[n]=opt(n)
    ds.listModel=assert(ds:fieldList(g.list,skin))
    local entries=ds.listModel.entries
    assert(#entries==n and entries[1].label=="KAUFEN" and entries[1].selected)
    if n==5 or n==7 then
      local count=#sent
      ds:menuTouch("tap",55,entries[n].y+10)
      assert(#sent==count and entries[n].x>120)
    end
    for i,e in ipairs(entries) do
      local count=#sent
      ds:menuTouch("tap",e.x+3,e.y+5)
      assert(#sent==count+1)
      local hit=sent[#sent]
      local row=n<=4 and i or math.ceil(i/2)
      local total=n<=4 and n or math.ceil(n/2)
      assert(math.abs(hit.y-(96+48*(row-(total+1)/2)))<1)
      assert(n<=4 or (hit.x>128)==(i%2==0 or i==n))
    end
  end
  ds:menuTouch("down",60,50)
  ds:menuTouch("up",180,50)
  ds:menuTouch("down",60,50)
  g.list.done=function()end
  ds.listModel=ds:fieldList(g.list,skin)
  ds:menuTouch("up",60,50)
  rows[1]=opt(1)
  ds:menuTouch("tap",60,50)
  assert(#sent==35)
  rows[1].button.text="A\1\128Lv. 18"
  assert(ds:fieldList(g.list,skin).entries[1].label=="A  Lv. 18")
  rows[1].button.text="a\nb"
  assert(not ds:fieldList(g.list,skin))
  rows[1].button.text=string.rep("x",40)
  assert(not ds:fieldList(g.list,skin))
  rows[1],rows[9]=opt(1),opt(9)
  assert(not ds:fieldList(g.list,skin))

  local plain={cursor=1,items={},left=152,top=8}
  for i=1,8 do plain.items[i]={text="Option "..i,value=i} end
  g.list=plain
  ds.listModel=assert(ds:fieldList(plain,skin))
  for i,e in ipairs(ds.listModel.entries) do
    ds:menuTouch("tap",e.x+5,e.y+5)
    assert(#sent==35+i and sent[#sent].x>=plain.left and sent[#sent].y==16*i)
  end
  plain.items[1].hint="Context"
  ds:menuTouch("tap",15,38)
  assert(#sent==43 and not ds:fieldList(plain,skin))
  plain.items[1].hint=nil
  g.showMoney=true
  assert(not ds:fieldList(plain,skin))
  g.showMoney=nil
  plain.question="Choose one"
  assert(not ds:fieldList(plain,skin))
end

-- Mailbox and Aprijuice delegate to Party. A held letter may present
-- Send and Erase in succession without replacing the Party panel.
do
  local menus,party,drink,calls={},{},{},0
  local g={canvas={},player={party={{},{}}},pointer=function() calls=calls+1 end}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.Preferences" then return {viewport=function() return 0,0,1 end} end
    if name=="src.core.game4.Party" then return party end
    if name=="src.core.game4.aprijuice.Drink" then return drink end
    if name=="src.core.game4.battle.Widgets" then return {hit=function(_,x) return x<128 and 1 or 2 end} end
  end)
  local ds=setmetatable({game=g,four=true,fieldAvailable=true},{__index=menus})
  local function roster()
    return setmetatable({mons={{},{}},details={buttons={party={}}},player=g.player},party)
  end
  local function touch(action,x,y) ds:menuTouch(action,x*240/256,18+y*180/192) end
  g.pc={party=roster()}
  touch("down",124,29);touch("up",132,29)
  touch("down",124,29);g.pc.party=roster();touch("up",124,29)
  touch("down",124,29);g.player.party[1]={};touch("up",124,29)
  assert(calls==0)
  touch("tap",55,29)
  assert(calls==1)
  local panel=g.pc.party
  local task={prompt={x=200,y=80}}
  panel.errand=task
  for _,kind in ipairs({"mailbox","direct","field"}) do
    if kind=="direct" then g.pc,g.menu=nil,panel end
    if kind=="field" then g.menu={panel=panel} end
    local before=calls
    touch("down",220,116);touch("up",220,108)
    touch("down",220,96);task.prompt={x=200,y=80};touch("up",220,96)
    assert(calls==before)
    touch("tap",220,96)
    assert(calls==before+1)
  end
  g.menu=nil
  g.pc=setmetatable({juice={},slots={1,2},mon={}},drink)
  touch("down",220,172);touch("up",220,164)
  touch("down",220,156);g.pc.mon={};touch("up",220,156)
  assert(calls==4)
  touch("tap",220,156);touch("tap",220,178)
  assert(calls==6)
end

-- The Day Care script opens a Yes/No question, a party picker and
-- a withdrawal list. Hit testing must not start a live choice animation.
do
  local menus,party,calls={},{},0
  local g={canvas={},player={party={{},{}}},prompt=true,pages={},events={thread=true},
    isPrinting=function() return false end,pointer=function() calls=calls+1 end}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.Preferences" then return {viewport=function() return 0,0,1 end} end
    if name=="src.core.game4.Party" then return party end
    if name=="src.core.game4.battle.Widgets" then return {hit=function(_,x) return x<128 and 1 or 2 end} end
    if name=="src.core.game4.field.Choices" then
      return {pointer=function(probe,x,y)
        assert(probe~=g and probe.dualScreen)
        probe.pressing={at=y<96 and 1 or 2}
        if probe.list then probe.list.cursor=2 end
      end}
    end
  end)
  local ds=setmetatable({game=g,four=true},{__index=menus})
  -- Gear's script answer buttons extend beyond the old DS touch areas.
  -- Neither a stale model nor crossing the gap may choose an answer.
  ds.translate=function(key) return key=="YES" and "JA" or "NEIN" end
  g.dialog,g.after,g.dualScreen,g.bottom="Ready?",function() end,true,{}
  ds.promptModel=assert(ds:fieldPrompt(g.prompt))
  assert(ds.promptModel.entries[1].label=="JA" and ds.promptModel.entries[2].label=="NEIN")
  ds:menuTouch("tap",120,108)
  ds:menuTouch("down",120,167)
  ds:menuTouch("move",120,55)
  ds:menuTouch("up",120,167)
  g.after=function() end
  ds:menuTouch("tap",120,55)
  assert(calls==0)
  ds.promptModel=ds:fieldPrompt(g.prompt)
  ds:menuTouch("tap",120,55)
  ds:menuTouch("tap",120,167)
  assert(calls==2)
  ds.promptModel,g.dialog,g.after,g.dualScreen,g.bottom,calls=nil,nil,nil,nil,nil,0
  ds:menuTouch("down",120,135)
  ds:menuTouch("up",120,80)
  assert(calls==0 and not g.pressing)
  ds:menuTouch("tap",120,80)
  assert(calls==1)
  g.prompt=nil
  g.menu=setmetatable({mons={{},{}},details={buttons={party={}}},player=g.player},party)
  ds:menuTouch("down",45,45)
  ds:menuTouch("up",170,45)
  ds:menuTouch("down",170,45)
  g.player.party[2]={}
  ds:menuTouch("up",170,45)
  assert(calls==1)
  ds:menuTouch("tap",170,45)
  assert(calls==2)
  local bag={party=g.menu,panel="image"}
  for _,menu in ipairs({bag,{panel=bag}}) do
    g.menu=menu
    ds:menuTouch("down",45,45)
    ds:menuTouch("up",170,45)
    assert(calls==2)
  end
  g.menu=nil
  g.list={items={buttons=true,{},{},{}},cursor=1}
  ds:menuTouch("down",120,80)
  ds:menuTouch("up",120,135)
  assert(calls==2 and g.list.cursor==1)
  g.list={items={{},{},{},{},{},{},{},{},{},{}},cursor=1,left=100,top=8}
  ds:menuTouch("down",175,40)
  g.list.cursor=10
  ds:menuTouch("up",175,40)
  assert(calls==2)
  ds:menuTouch("tap",175,40)
  assert(calls==3)

  -- A quick vertical release scrolls, as does a continuous drag. Even a
  -- reversal to the initial row or a fling at the end must not select it.
  g.list.cursor=1
  ds:menuTouch("down",175,100)
  ds:menuTouch("up",175,70)
  assert(g.list.cursor==6 and calls==3)
  ds:menuTouch("down",175,100)
  ds:menuTouch("up",175,70)
  assert(g.list.cursor==6 and calls==3)
  ds:menuTouch("down",175,40)
  ds:menuTouch("move",175,55)
  assert(g.list.cursor==5 and ds.menuDown==g.list)
  ds:menuTouch("move",175,70)
  assert(g.list.cursor==4)
  ds:menuTouch("up",175,40)
  assert(g.list.cursor==6 and calls==3 and not ds.menuDown)
  ds:menuTouch("down",175,40)
  ds:menuTouch("cancel")
  ds:menuTouch("up",175,100)
  assert(g.list.cursor==6 and not ds.scriptDrag and calls==3)
  ds:menuTouch("down",175,40)
  g.list.cursor=7
  ds:menuTouch("up",175,100)
  assert(g.list.cursor==7 and calls==3)
  ds:menuTouch("down",175,40)
  ds:menuTouch("move",110,42)
  ds:menuTouch("up",175,100)
  assert(g.list.cursor==7 and calls==3)
  ds:menuTouch("down",175,50)
  ds:menuTouch("up",175,51)
  assert(calls==4)
end

-- A native confirmation must still be the same button on the same
-- question or move. Leaving and re-entering it also cancels the press.
do
  local menus,calls={},0
  local b={menu="options",phase="choose",options={},gearSplit=true}
  local g={canvas={},player={},battle=b,pointer=function() calls=calls+1 end}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.Preferences" then return {viewport=function() return 0,0,1 end} end
    if name=="src.core.game4.battle.View" then return {hit=function(_,_,y) return y<100 and 1 or 2 end} end
    if name=="src.core.game4.battle.Widgets" then return {hit=function(_,x) return x<216 and 1 or 2 end} end
  end)
  local ds=setmetatable({game=g,four=true,panelCanvas={},splitAvailable=true,lowerBattleMenu=DS.lowerBattleMenu},{__index=menus})
  ds:menuTouch("down",120,150)
  ds:menuTouch("up",120,75)
  ds:menuTouch("down",120,75)
  b.options={}
  ds:menuTouch("up",120,75)
  assert(calls==0)
  ds:menuTouch("down",120,75)
  ds:menuTouch("up",125,77)
  assert(calls==1)
  b.panel={page="forget",forget=2,buttons={forget={}}}
  ds:menuTouch("down",220,180)
  ds:menuTouch("move",120,180)
  ds:menuTouch("up",220,180)
  ds:menuTouch("down",120,180)
  b.panel.forget=3
  ds:menuTouch("up",120,180)
  b.panel.notice=60
  ds:menuTouch("down",120,180)
  b.panel.notice=nil
  ds:menuTouch("up",120,180)
  assert(calls==1)
  ds:menuTouch("tap",120,180)
  assert(calls==2)
  b.panel,b.evolution,b.menu,b.gearLower=nil,true,{},ds
  ds.fieldAvailable=true
  ds:menuTouch("down",120,80)
  ds:menuTouch("up",120,130)
  assert(calls==2)
  ds:menuTouch("tap",120,80)
  assert(calls==3)
end

-- A shortcut can move when the first registration is removed. Do not
-- activate the new item under a finger held over the old one.
do
  local menus,buttons={}, {445,450}
  local g={canvas={},player={},menu={drawItems=function() end}}
  local count=0
  function g:pointer() count=count+1 end
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.field.Registered" then
      return {hit=function(_,x) if x>=203 then return 1 end end,list=function() return buttons end}
    elseif name=="src.core.game4.Preferences" then return {viewport=function() return 0,0,1 end} end
  end)
  local ds=setmetatable({game=g,four=true},{__index=menus})
  ds:menuTouch("down",210,40)
  table.remove(buttons,1)
  ds:menuTouch("up",210,40)
  assert(count==0)
  ds:menuTouch("tap",210,40)
  assert(count==1)
end

-- The native detector runs while walking. Its simulated pad must never
-- leak A to another part of the frame, even on a failed native update.
do
  local menus,input={}, {state={a=false}}
  local g={canvas={},player={},field=function() end,screen=function() end,action=function() end}
  local machine={close=function() g.dowsing=nil end}
  g.dowsing=machine
  function machine:update()
    self.scanning=input.state.a and self.pad and self.free
    if self.abort then error("abort scan") end
  end
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.Input" then return input end
  end)
  local ds=setmetatable({game=g,four=true},{__index=menus})
  ds:splitField(true)
  assert(ds:fieldMenu()==machine)
  ds:menuTouch("down",80,110)
  machine:update()
  assert(machine.scanning and not machine.pad and not machine.free and input.state.a==false)
  ds:menuTouch("move",205,130)
  machine:update()
  assert(not machine.scanning)
  ds:menuTouch("move",90,115)
  machine.abort=true
  assert(not pcall(machine.update,machine) and not machine.pad and not input.state.a)
  ds:splitField(false)
  assert(not ds.stylus and not g.dowsing)
end

-- Rendering, controller actions, pending taps and menu updates must all
-- see the same layout without changing the configured screen mode.
do
  local across,down
  local menus,field={},{}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.FieldMenu" then return field end
    return {viewport=function(dual) assert(dual) return 0,0,1,across,down end}
  end)
  local g={player={},canvas={},menu={},bottom={},dualScreen=false,screen=function() end}
  setmetatable(g.menu,field)
  g.menu.drawItems=function() end
  local old=g.bottom
  local ds=setmetatable({game=g,four=true,panelCanvas={}},{__index=menus})
  local want=true
  function g:field()
    assert(self.dualScreen==want and self.bottom==(want and ds.panelCanvas or old))
    if self.menu and getmetatable(self.menu)==field then
      assert(self.menu.lower==(want and not self.menu.panel and self.player or nil))
    end
    if self.abort then error("abort draw") end
  end
  g.action=g.field
  g.menu.update=function() g:field() end
  function g:pointer(x,y) assert(x==256 and y==576) self:field() end
  ds:splitField(true)
  g:field()
  g:action("z")
  g.menu:update()
  ds:menuTouch("tap",120,108)
  assert(not g.dualScreen and g.bottom==old)
  assert(not g.menu.lower)
  local original,optionsPage,optionTaps=g.pointer,{index=1},0
  for _,offset in ipairs({{512,0},{512,192.5},{0,625},{0,16384}}) do
    across,down=offset[1],offset[2]
    local seen
    function g:pointer(x,y)
      assert(x==256+across and y==192+down)
      seen=true
    end
    ds:menuTouch("tap",120,108)
    assert(seen and not g.dualScreen and g.bottom==old)
  end
  across,down=nil,nil
  g.menu.recomp={top=function() return optionsPage end}
  function g:pointer() optionTaps=optionTaps+1 end
  ds:menuTouch("down",120,108)
  optionsPage={index=1}
  ds:menuTouch("up",120,108)
  ds:menuTouch("down",120,108)
  optionsPage.index=7
  ds:menuTouch("up",120,108)
  ds:menuTouch("down",120,108)
  ds:menuTouch("up",120,132)
  ds:menuTouch("down",120,152)
  ds:menuTouch("up",120,154)
  assert(optionTaps==0)
  ds:menuTouch("tap",120,108)
  assert(optionTaps==1)
  g.menu.recomp,g.pointer=nil,original
  g.menu.panel={}
  g:field()
  g.menu.panel=nil
  g.abort=true
  assert(not pcall(g.field,g))
  assert(not g.dualScreen and g.bottom==old and not g.menu.lower)
  g.abort=nil
  want=false
  ds:splitField(false)
  g:field()
  g.menu:update()
  ds:splitField(true)
  g.menu=nil
  g:field()
  want=true
  g.namingScreen={draw=function()
    assert(g.dualScreen==want and g.bottom==(want and ds.panelCanvas or old))
  end}
  ds:splitField(true)
  g.namingScreen:draw()
  assert(ds.drawnMenu==g.namingScreen)
  ds:menuTouch("tap",120,108)
  assert(g.bottom==old and not g.dualScreen)
  want=false
  ds:splitField(false)
  g.namingScreen:draw()
  g.namingScreen=nil
  want=true
  local player=g.player
  g.player=nil
  local printing=true
  g.title={mode="confirm",intro={isPrinting=function()return printing end},
    draw=function() assert(g.dualScreen==want) end}
  ds:splitField(true)
  assert(ds:fieldMenu()==g.title)
  g.title:draw()
  local pointer=g.pointer
  local taps=0
  function g:pointer() taps=taps+1 end
  ds:menuTouch("down",120,108)
  printing=false
  ds:menuTouch("up",120,108)
  assert(taps==0)
  ds:menuTouch("tap",120,108)
  assert(taps==1)
  ds:menuTouch("down",120,108)
  g.title.mode="trainer"
  ds:menuTouch("up",120,108)
  assert(taps==1)
  g.title.mode="menu"
  want=false
  g.title:draw()
  assert(ds:fieldMenu()==g.title)
  local t=g.title
  t.labels={"CONTINUE","NEW GAME","LAUNCHER","CHANGE SAVE SLOT","MYSTERY GIFT"}
  ds.translate=word
  function t:action(game,key)
    assert(game==g and key=="z")
    taps=taps+1
  end
  for _,mode in ipairs({"menu","refused"}) do
    for _,dex in ipairs({true,false}) do
      for _,another in ipairs({true,false}) do
        t.mode=mode
        t.save=mode=="menu" and {dex=dex} or nil
        g.nextSlot=another and "slot2" or nil
        local ids=mode=="refused" and {2,3} or dex and {1,2,5,3} or {1,2,3}
        if another then ids[#ids+1]=4 end
        local model=ds:titleChoices(t)
        ds.titleModel=model
        assert(#model.entries==#ids)
        for i,row in ipairs(model.entries) do
          assert(row.label==t.labels[ids[i]])
          local count=taps
          ds:menuTouch("tap",120,row.y+row.h-1)
          assert(t.index==i and taps==count+1)
        end
      end
    end
  end
  local count=taps
  ds:menuTouch("down",120,45)
  ds:menuTouch("up",120,130)
  assert(taps==count)
  ds:menuTouch("down",120,45)
  t.mode="menu"
  t.save={}
  ds:menuTouch("up",120,45)
  ds:menuTouch("tap",120,45)
  assert(taps==count)
  local commands,pointers=0,0
  local gift={card={page=0,stretch=1},dark=0}
  function gift:action(key) assert(key=="x");commands=commands+1 end
  function gift:pointer(x,y,above) assert(above);pointers=pointers+1 end
  local field=ds.fieldMenu
  g.pc=gift
  ds.fieldMenu=function()return gift end
  ds:menuTouch("down",120,207)
  gift.card.page=1
  ds:menuTouch("up",120,207)
  assert(commands==0)
  ds:menuTouch("tap",120,207)
  assert(commands==1)
  gift.list={x=192,y=104,w=48,h=32,items={{"Yes",true},{"No",false}}}
  assert(not ds:albumBack(gift))
  ds:menuTouch("down",197,132)
  ds:menuTouch("up",197,129)
  assert(pointers==0)
  ds:menuTouch("tap",197,132)
  assert(pointers==1)
  g.pc=nil
  ds.fieldMenu=field
  t.mode="title"
  assert(not ds:fieldMenu())
  g.nextSlot=nil
  g.pointer,g.title,g.player=pointer,nil,player
  want=true
  ds:splitField(true)
  for _,key in ipairs({"list","prompt","choice","fishing"}) do
    g[key]={}
    g:field()
    assert(ds.drawnMenu==g[key] and g.bottom==old and not g.dualScreen)
    g[key]=nil
  end
end

-- Only the first registration can claim Continue. Respect the cry and
-- the closing animation, including touches at the bottom of the button.
do
  local menus,class={},{}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.Dex" then return class end
    if name=="src.core.game4.Preferences" then return {viewport=function() return 0,0,1 end} end
  end)
  local taps,cry=0,true
  local g={player={},fieldPanel=true,pointer=function() taps=taps+1 end}
  local panel=setmetatable({game=g,mon={},registering=true,dark=0,gearRegistration={},
    audio={cryPlaying=function() return cry end}},class)
  g.menu=panel
  local ds=setmetatable({game=g,four=true,fieldMenu=function() return g.menu end},{__index=menus})
  ds:menuTouch("tap",120,201)
  assert(taps==0 and not ds:dexRegistration(panel).enabled)
  cry=false
  ds:menuTouch("tap",120,201)
  assert(taps==1 and ds:dexRegistration(panel).enabled)
  panel.away=4
  ds:menuTouch("tap",120,184)
  assert(taps==1)
  panel.away=nil
  ds:menuTouch("down",120,201)
  g.menu={}
  ds:menuTouch("up",120,184)
  assert(not ds:dexRegistration(panel) and taps==1)
  g.menu=panel
  panel.registering=false
  ds:menuTouch("tap",120,201)
  assert(not ds:dexRegistration(panel) and taps==1)
end

-- Only the live inscription owns the extra strip of the Continue key.
do
  local menus={}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.Preferences" then return {viewport=function() return 0,0,1 end} end
  end)
  local taps,reads=0,0
  local g={player={map=312},fieldPanel=true,pointer=function() taps=taps+1 end}
  local panel={game=g,slab={},text="ESCAPE"}
  g.menu=panel
  local ds=setmetatable({game=g,four=true,ids={map=tostring},mapName=function(_,id)return id end,
    fieldMenu=function() return g.menu end,
    regionModel=function(_,area) reads=reads+1;return {area=area} end},{__index=menus})
  assert(ds:inscription(panel).area=="312")
  ds:menuTouch("tap",120,201)
  assert(taps==1 and reads==1)
  ds:menuTouch("down",120,201)
  g.menu={}
  ds:menuTouch("up",120,184)
  assert(not ds:inscription(panel) and taps==1)
  g.menu,g.player.map=panel,38
  assert(not ds:inscription(panel))
end

-- A blackout has the same words field as other screens. Only the live
-- blackout owns the extra strip at the bottom of the Continue button.
do
  local menus,class={},{}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.field.Blackout" then return class end
    if name=="src.core.game4.field.Events" then
      return {blackoutSpawn=function(id) return id==6 and 185 or 63,5,7 end}
    end
    if name=="src.core.game4.Preferences" then return {viewport=function() return 0,0,1 end} end
  end)
  local taps=0
  local g={player={spawn=6},pc={words="test"},pointer=function() taps=taps+1 end}
  local ds=setmetatable({game=g,four=true,ids={map=tostring},mapName=function(_,id)return id end,
    fieldMenu=function() return g.pc end},{__index=menus})
  assert(not ds:blackoutDestination(g.pc))
  setmetatable(g.pc,class)
  assert(ds:blackoutDestination(g.pc)=="185")
  g.player.spawn=1
  assert(ds:blackoutDestination(g.pc)=="63")
  ds:menuTouch("tap",120,201)
  assert(taps==1)
  local old=g.pc
  ds:menuTouch("down",120,201)
  g.pc={words="test"}
  ds:menuTouch("up",120,184)
  ds:menuTouch("tap",120,201)
  assert(not ds:blackoutDestination(old) and taps==1)
end

-- The train is a non-interactive film. The lower display must track its
-- actual shot and drop the route as soon as the game releases the movie.
do
  local menus,train={},{}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.TrainRide" then return train end
  end)
  local g={player={},canvas={},pc={shots={},way=0,shot=1}}
  local reads=0
  local ds=setmetatable({game=g,four=true,ids={map=tostring},mapName=function(_,id)return id end,
    townMap=function()
      reads=reads+1
      return {image={},places={{mapId="76",x=5},{mapId="59",x=44}}}
    end},{__index=menus})
  assert(not ds:transportRoute(g.pc))
  setmetatable(g.pc,train)
  local route=ds:transportRoute(g.pc)
  assert(route.east and route.from=="76" and route.to=="59" and route.start.x==5 and route.finish.x==44)
  g.pc.shot=2
  assert(ds:transportRoute(g.pc).stage==2 and ds:menuTouch("tap",88,52) and reads==1)
  g.pc=setmetatable({shots={},way=1,shot=3},train)
  route=ds:transportRoute(g.pc)
  assert(not route.east and route.from=="59" and route.to=="76" and route.stage==3 and reads==2)
  g.pc=nil
  assert(not ds:fieldMenu() and not ds.transportPanel)
  g.pc={film=true,clips={},length=150,tick=75}
  assert(not ds:transportRoute(g.pc))
  g.player.map=330
  route=ds:transportRoute(g.pc)
  assert(route.ship=="307" and route.from=="77" and route.to=="54" and route.progress==0.5)
  g.pc.tick=150
  assert(ds:transportRoute(g.pc).progress==1 and reads==3)
  g.player.map,g.pc=387,{film=true,clips={},length=150,tick=0}
  route=ds:transportRoute(g.pc)
  assert(route.ship and route.from=="54" and route.to=="77" and not route.east)
  g.pc=nil
  assert(not ds:fieldMenu() and not ds.transportPanel)
end

-- The Alph board polls the primary mouse. A lower-screen hold belongs
-- to Gear until release, even when the input events arrive in one poll.
do
  local menus,class={},{}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.AlphPuzzle" then return class end
  end)
  local tile={x=1,y=1}
  local board=setmetatable({tiles={tile,{x=3,y=1}}},class)
  local g={menu=board}
  local ds=setmetatable({game=g,four=true,fieldMenu=function() return board end},{__index=menus})
  local released
  function board:mousepressed(x,y,button)
    assert(g.dualScreen and button==1 and x==160 and y==96)
    self.held={tile=tile,by="touch"}
  end
  function board:keypressed(key)
    assert(g.dualScreen and key=="z" and self.cursor)
    released,self.held=self.held,nil
  end
  local function pick()
    ds:menuTouch("down",75,63)
    assert(board.held.by=="gear" and not g.dualScreen)
  end
  pick()
  ds:menuTouch("up",75,63)
  assert(not released.moved and not board.cursor)
  pick()
  ds:menuTouch("move",105,63)
  assert(board.held.toX==2 and board.held.toY==1)
  ds:menuTouch("up",135,63)
  assert(released.moved and released.toX==0 and released.toY==0)
  pick()
  ds:menuTouch("up",105,63)
  assert(released.moved and released.toX==2 and released.toY==1)
  pick()
  ds:menuTouch("cancel")
  assert(not board.held and not ds.stylus)
  pick()
  ds:splitField(false)
  assert(not board.held and not ds.stylus)
end

-- A touch started during the hatch must not confirm Yes when the
-- nickname question appears. A fresh tap uses lower-screen coordinates.
do
  local menus,hatch={},{}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.field.Hatch" then return hatch end
    if name=="src.core.game4.Preferences" then
      return {viewport=function(dual) assert(dual) return 0,0,1 end}
    end
  end)
  local blank=function() end
  local g={player={},canvas={},field=blank,screen=blank,action=blank}
  local ds=setmetatable({game=g,four=true,panelCanvas={}},{__index=menus})
  local taps=0
  g.pc=setmetatable({draw=blank,update=blank},hatch)
  function g:pointer(x,y) assert(x==256 and y==576) taps=taps+1 end
  ds:splitField(true)
  assert(g.pc.gearLower==ds)
  ds:menuTouch("down",120,108)
  g.pc.choice=1
  ds:menuTouch("up",120,108)
  assert(taps==0)
  ds:menuTouch("tap",120,108)
  assert(taps==1 and not g.dualScreen)
end

-- Evolution replaces the battle without becoming a command screen.
do
  local menus={}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function()
    return {viewport=function(dual) assert(not dual) return 0,0,1 end}
  end)
  local blank=function() end
  local g={player={},canvas={},bottom={},dualScreen=false,field=blank,screen=blank,action=blank}
  local old,taps=g.bottom,0
  local ds=setmetatable({game=g,four=true,panelCanvas={}},{__index=menus})
  local scene={evolution=true,arrow=12}
  g.battle=scene
  function scene:draw() return g.dualScreen and g.bottom or old end
  function g:pointer(x,y) assert(x==256 and y==192) taps=taps+1 end
  ds:splitField(true)
  assert(scene:draw()==ds.panelCanvas and g.bottom==old and not g.dualScreen)
  assert(ds:fieldMenu()==scene)
  ds:menuTouch("down",120,108)
  scene.arrow,scene.menu=nil,{"Forget","Keep"}
  ds:menuTouch("up",120,108)
  assert(taps==0)
  ds:menuTouch("tap",120,108)
  scene.panel={page="learn"}
  assert(ds:fieldMenu()==scene.panel)
  ds:menuTouch("down",120,108)
  scene.panel.page="forget"
  ds:menuTouch("up",120,108)
  assert(taps==1)
  ds:menuTouch("down",120,108)
  ds:splitField(false)
  assert(not ds:fieldMenu() and scene:draw()==old)
  ds:splitField(true)
  ds:menuTouch("up",120,108)
  assert(taps==1)
  ds:menuTouch("tap",120,108)
  assert(taps==2)
  g.fieldPanel,g.menu=true,{}
  local received=0
  function scene:mousepressed(x,y,button)
    assert(x==256 and y==192 and button==1)
    received=received+1
  end
  ds:menuTouch("tap",120,108)
  scene.panel=nil
  scene.menu=nil
  scene.arrow=42
  ds:menuTouch("tap",120,108)
  assert(received==2 and taps==2)
end

-- A bag can be opened from Gear or nested in the start menu. A held
-- press cannot skip totals or confirm a newly opened move prompt.
do
  local menus={}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function()
    return {viewport=function() return 0,0,1 end}
  end)
  local taps=0
  local task={stats={old={},new={}}}
  local bag={party={errand=task}}
  local g={player={},canvas={},menu=bag,pointer=function() taps=taps+1 end}
  local ds=setmetatable({game=g,four=true},{__index=menus})
  assert(ds:fieldLevelWindow(bag)==task.stats)
  ds:menuTouch("down",120,180)
  task.stats={new={}}
  ds:menuTouch("up",120,180)
  assert(taps==0)
  ds:menuTouch("tap",120,202)
  assert(taps==1)
  g.menu={panel=bag}
  assert(ds:fieldLevelWindow(g.menu)==task.stats)
  task.stats,task.message=nil,{}
  ds:menuTouch("down",220,110)
  task.prompt={}
  ds:menuTouch("up",220,110)
  task.cover={slot=2}
  ds:menuTouch("down",64,176)
  task.cover.confirm=true
  ds:menuTouch("up",64,176)
  assert(taps==1)
  ds:menuTouch("tap",64,176)
  assert(taps==2)
  ds:menuTouch("down",206,184)
  ds:menuTouch("up",55,176)
  task.cover.confirm=false
  ds:menuTouch("down",54,73)
  ds:menuTouch("up",54,41)
  task.cover=nil
  task.prompt={x=200,y=80}
  ds:menuTouch("down",210,137)
  ds:menuTouch("up",210,108)
  assert(taps==2)
  ds:menuTouch("tap",210,108)
  assert(taps==3)
end

-- FieldMenu has two columns and a separate cursor-dependent Confirm.
-- Saving asks twice using the same two rectangles.
do
  local menus,class,taps={},{},0
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.Preferences" then return {viewport=function() return 0,0,1 end} end
    if name=="src.core.game4.FieldMenu" then return class end
  end)
  local menu=setmetatable({icons={},cursor=2},class)
  for i=1,8 do menu.icons[i]={slot=i} end
  local g={player={},canvas={},menu=menu,pointer=function() taps=taps+1 end}
  local ds=setmetatable({game=g,four=true},{__index=menus})
  ds:menuTouch("down",47,98)
  ds:menuTouch("up",47,135)
  ds:menuTouch("down",195,175)
  menu.cursor=6
  ds:menuTouch("up",195,175)
  menu.contest={x=158,y=22}
  ds:menuTouch("down",170,56)
  ds:menuTouch("up",111,56)
  menu.contest=nil
  assert(taps==0)
  ds:menuTouch("tap",47,98)
  assert(taps==1)
  menu.saving={message={}}
  ds:menuTouch("down",212,106)
  menu.saving.prompt={x=208,y=80}
  ds:menuTouch("up",212,106)
  ds:menuTouch("down",212,106)
  menu.saving.prompt={x=208,y=80}
  ds:menuTouch("up",212,106)
  ds:menuTouch("down",212,137)
  ds:menuTouch("up",212,106)
  ds:menuTouch("down",212,106)
  ds:menuTouch("move",212,137)
  ds:menuTouch("up",212,106)
  assert(taps==1)
  ds:menuTouch("tap",212,137)
  assert(taps==2)
end

-- Native Summary is shared by the party, PC storage and Frontier.
-- A release on another row, tab, Pokémon or exchange must be inert.
do
  local menus,class,taps={},{},0
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.Preferences" then return {viewport=function() return 0,0,1 end} end
    if name=="src.core.game4.Summary" then return class end
  end)
  local g={player={},canvas={},pointer=function() taps=taps+1 end}
  local ds=setmetatable({game=g,four=true},{__index=menus})
  local function slide(x,y,u,v)
    ds:menuTouch("down",x,y)
    ds:menuTouch("up",u,v)
  end
  for _,kind in ipairs({"party","nested","box","frontier","rental"}) do
    local view=setmetatable({records={},slot=1,page=1,info="shown",move=1,swap=1,row=0},class)
    g.pc,g.menu=nil,nil
    if kind=="box" then g.pc={detail=view};view.boxed=true
    elseif kind=="frontier" then g.pc={details=view}
    elseif kind=="rental" then g.pc={state="child",child={summary=view}}
    elseif kind=="nested" then g.menu={panel={summary=view}}
    else g.menu={summary=view} end
    local before=taps
    slide(208,183,55,72)
    slide(55,40,55,72)
    ds:menuTouch("down",55,72)
    view.swap=3
    ds:menuTouch("up",55,72)
    ds:menuTouch("down",55,72)
    view.slot=2
    ds:menuTouch("up",55,72)
    ds:menuTouch("down",55,72)
    ds:menuTouch("move",208,183)
    ds:menuTouch("up",55,72)
    assert(taps==before)
    slide(55,72,56,73)
    assert(taps==before+1)
    view.info,view.swap=nil,nil
    slide(67,182,208,183)
    ds:menuTouch("down",55,72)
    view.page=2
    ds:menuTouch("up",55,72)
    slide(23,39,55,39)
    view.listing="shown"
    ds:menuTouch("down",23,39)
    view.row=1
    ds:menuTouch("up",23,39)
    assert(taps==before+1)
  end
end

-- The Move Deleter opens the same screen directly. The tutor nests it
-- after a list selection and a Yes/No question.
do
  local menus,forget,tutor,taps={},{},{},0
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.Preferences" then return {viewport=function() return 0,0,1 end} end
    if name=="src.core.game4.ForgetMove" then return forget end
    if name=="src.core.game4.MoveRelearner" then return tutor end
  end)
  local g={player={},canvas={},pointer=function() taps=taps+1 end}
  local ds=setmetatable({game=g,four=true},{__index=menus})
  local f=setmetatable({slot=1,mon={},confirm=true},forget)
  local r=setmetatable({mon={},row=1,list={15,182},scroll=0,active=true,
    move=function(self) return self.list[self.row] end},tutor)
  for _,menu in ipairs({f,r}) do
    g.menu=menu
    r.child=f
    ds:menuTouch("down",55,176)
    f.slot=3-f.slot
    ds:menuTouch("up",55,176)
    ds:menuTouch("down",206,184)
    ds:menuTouch("up",55,176)
    ds:menuTouch("down",55,176)
    ds:menuTouch("move",206,184)
    ds:menuTouch("up",55,176)
  end
  r.child=nil
  ds:menuTouch("down",141,184)
  r.row=2
  ds:menuTouch("up",141,184)
  r.no=false
  ds:menuTouch("down",210,137)
  ds:menuTouch("up",210,108)
  assert(taps==0)
  ds:menuTouch("tap",210,108)
  assert(taps==1)
end

-- A Pokéathlon flick can begin and end between game ticks.
do
  local menus,ui={},{}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.pokeathlon.Ui" then return ui end
  end)
  local panel=setmetatable({pointer=function() end},ui)
  panel.scene={stylus={},ui=panel}
  local g={player={},canvas={},menu=panel}
  local ds=setmetatable({game=g,four=true,fieldAvailable=true},{__index=menus})
  ds:menuTouch("down",120,108)
  ds:menuTouch("up",120,153)
  ds:menuTouch("down",60,108)
  ds:menuTouch("up",60,108)
  local x,y=panel.finger()
  assert(x==128 and y==96)
  x,y=panel.finger()
  assert(x==128 and y==144)
  assert(not panel.finger())
  assert(panel.finger()==64)
  assert(not panel.finger() and not panel.touching and not panel.finger)
  ds:menuTouch("down",120,108)
  assert(panel.finger()==128 and panel.finger()==128)
  ds:menuTouch("cancel")
  assert(not panel.finger and not panel.touching and not ds.stylus)
  ds:menuTouch("down",120,108)
  ds:menuTouch("up",60,153)
  panel.scene={}
  assert(not panel.finger() and not panel.finger)
end

-- Team selection needs the source press as well as a release over the slot.
do
  local menus,box={},{}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.pokeathlon.Box" then return box end
  end)
  local panel={fades={}}
  local scene=setmetatable({ui=panel,picked={}},box)
  function scene:touch(x,y)
    assert(x==16 and y==48)
    self.held={touch=true}
  end
  function scene:back() self.held=nil end
  panel.scene=scene
  local g={player={},canvas={},menu=panel}
  local ds=setmetatable({game=g,four=true,fieldAvailable=true},{__index=menus})
  ds:menuTouch("down",15,63)
  assert(scene.held)
  ds:menuTouch("move",195,63)
  ds:menuTouch("cancel")
  assert(not scene.held and not panel.finger)
  ds:menuTouch("down",15,63)
  ds:menuTouch("up",195,63)
  assert(panel.finger()==16 and panel.finger()==208)
  assert(not panel.finger() and not panel.finger)
  scene.held,scene.question=nil,"confirm"
  ds:menuTouch("down",195,141)
  assert(ds.menuDown==panel and not ds.stylus)
end

-- A drag stays with the card it started on. Moving between cards or
-- cancelling must not forward the release to a button in the next panel.
do
  local menus={}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function() end)
  local map={pulls=0}
  function map:mousepressed(x,y) self.anchor={x,y} return true end
  function map:pull(x,y)
    assert(self.anchor[1]==128 and self.anchor[2]==96)
    self.pulls=self.pulls+1
  end
  local g={player={},canvas={},menu={panel={map=map}}}
  local ds=setmetatable({game=g,four=true},{__index=menus})
  ds:menuTouch("down",120,108)
  ds:menuTouch("move",105,108)
  assert(map.pulls==1 and not map.anchor and ds.stylus)
  ds:menuTouch("cancel")
  assert(not ds.stylus and not ds.menuDown)
  ds:menuTouch("down",120,108)
  g.menu.panel={}
  ds:menuTouch("up",108,108)
  assert(not ds.stylus and map.pulls==1)
  local radio={active=true,x=128,y=96}
  function radio:pointer(x,y)
    assert((self.x-x)^2+(self.y-y)^2<=64)
    self.x,self.y=x,y
  end
  g.menu.panel.radio=radio
  ds:menuTouch("down",120,108)
  ds:menuTouch("up",150,108)
  assert(radio.x==160 and not ds.stylus)
end

-- Batched firmware events must survive until the native 30 Hz script
-- has consumed both the initial press and the drop point.
do
  local menus={}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function() end)
  local drops={}
  local marks={touching=function() end}
  function marks:pointer(x,y) self.nextTouch={x,y} end
  function marks:update()
    if self.nextTouch then
      self.item,self.nextTouch=self.nextTouch,nil
    elseif self.item then
      local x,y=self:touching()
      if x then self.item={x,y}
      else drops[#drops+1],self.item=self.item,nil end
    end
  end
  local g={player={},canvas={},menu={panel={map={marks=marks}}}}
  local ds=setmetatable({game=g,four=true},{__index=menus})
  ds:menuTouch("down",60,138)
  ds:menuTouch("up",30,48)
  ds:menuTouch("down",30,48)
  ds:menuTouch("up",120,48)
  for _=1,6 do marks:update() end
  assert(#drops==2 and drops[1][1]==32 and drops[2][1]==128)
  ds:menuTouch("down",120,48)
  marks:update()
  ds:menuTouch("move",70,95)
  marks:update()
  ds:menuTouch("cancel")
  marks:update()
  marks:update()
  assert(drops[3][1]==128 and #marks.gearPen==0)
end

-- Keep native action slots even if USE or GIVE is unavailable. Game4
-- keeps berries and machines sorted and never offers to move them.
do
  local menus={}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function() end)
  local ds=setmetatable({four=true,game={},usable={POTION=true},
    contestActive=function() return false end,number=function(_,kind,id)
      return ({POTION=17,STONE=84,BERRY=149,TM=328})[id]
    end,inventory={
      pocket=function() return 1 end,
      disposable=function() return true end,
      holdable=function() return true end,
      movable=function(n) return n==17 or n==84 end
    }},{__index=menus})
  local rows=ds:itemActions("POTION")
  assert(#rows==4 and rows[4].id=="order" and rows[4].slot==4)
  rows=ds:itemActions("STONE")
  assert(#rows==3 and rows[3].id=="order" and rows[3].slot==4)
  assert(#ds:itemActions("BERRY")==2 and #ds:itemActions("TM")==2)
  assert(not ds:registeredSlot("POTION"))
  local registered={slot=function(player,n)
    for i,id in ipairs(player.slots) do if id==n then return i end end
  end}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.field.Registered" then return registered end
  end)
  ds.game.player={slots={445,450}}
  ds.number=function(_,_,id) return ({ROD=445,BIKE=450})[id] end
  assert(ds:registeredSlot("ROD")==1 and ds:registeredSlot("BIKE")==2)
  table.remove(ds.game.player.slots,1)
  assert(not ds:registeredSlot("ROD") and ds:registeredSlot("BIKE")==1)
  ds.game.player={slots={}}
  assert(not ds:registeredSlot("BIKE"))
end

-- Blank mail uses Bag's CHECK button. Never apply paper to a party slot.
do
  local called=0
  local mail=setmetatable({four=true,usable={GRASS_MAIL=true},number=function() return 137 end,
    inventory={pocket=function(n) assert(n==137);return 6 end},
    bagAction=function(_,id,action)
      assert(id=="GRASS_MAIL" and action=="use")
      called=called+1
      return true
    end},DS)
  assert(mail:useItem("GRASS_MAIL") and not mail:useItem("GRASS_MAIL",1) and called==1)
end

-- EasyChat polls a held slider from a coroutine. Moving off its track
-- ends the drag even if the companion has already sent more samples.
do
  local menus,chat={},{}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.mail.EasyChat" then return chat end
  end)
  local panel=setmetatable({thumb=128,raised=0,sentence=true,draw=function() end},chat)
  function panel:pointer() self.nextTouch=true end
  function panel:update()
    if self.nextTouch then self.nextTouch=nil;self.dragging=true end
    if self.dragging then
      local x,y=self:touching()
      if x and math.abs(y-64)<=24 then self.thumb=x else self.dragging=nil end
    end
  end
  local g={player={},canvas={},pc=panel,field=function() end,screen=function() end,action=function() end}
  local ds=setmetatable({game=g,four=true},{__index=menus})
  ds:splitField(true)
  ds:menuTouch("down",120,78)
  ds:menuTouch("up",150,78)
  panel:update()
  panel:update()
  assert(panel.thumb==160 and #panel.gearPen==0)
  ds:menuTouch("down",150,78)
  ds:menuTouch("move",120,128)
  ds:menuTouch("up",80,78)
  panel:update()
  assert(panel.thumb==160 and #panel.gearPen==0)
end

-- The blender picks up an Apricorn several ticks before it checks
-- where the stylus moved. Cancellation must return it to the tray.
do
  local menus,box={},{}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name)
    if name=="src.core.game4.aprijuice.Box" then return box end
  end)
  local panel=setmetatable({mode="blender",draw=function() end},box)
  function panel:pointer() self.nextTouch=true end
  function panel:update()
    if self.nextTouch then self.nextTouch,self.carried=nil,0
    elseif self.carried then
      local x=self:touching()
      if x then self.position=x else self.carried=nil end
    end
  end
  local g={player={},canvas={},pc=panel,field=function() end,screen=function() end,action=function() end}
  local ds=setmetatable({game=g,four=true},{__index=menus})
  ds:splitField(true)
  ds:menuTouch("down",30,63)
  ds:menuTouch("up",180,108)
  for _=1,3 do panel:update() end
  assert(panel.position==192 and #panel.gearPen==0)
  ds:menuTouch("down",30,63)
  panel:update()
  ds:menuTouch("move",180,108)
  panel:update()
  ds:menuTouch("cancel")
  panel:update()
  panel:update()
  assert(panel.position==32 and #panel.gearPen==0)
end

-- Walking markers follow the live actor. The trainer list retains its
-- snapshot even if a different NPC takes the old tile or the trainer hides.
do
  local id="ROUTE_11"
  local actor={id=1,x=4,z=3,sprite=8,trainer=316,script=3315}
  local bystander={id=2,x=3,z=3,sprite=5,script=5}
  local objects={actor,bystander}
  local game={player={map=19},world={objects=function() return objects end,level=function() return true end}}
  local display={ds={game=game,four=true,origin={mapId=id,x=0,y=0}}}
  local session={mapId=id,game={world={map={id=id}}}}
  dofile("mod/kanto_gear/runtime/field_targets.lua")({},display,session)
  local trainer={kind="trainer",actor={id=id.."_obj_1"},x=3,y=3,battleReady=true,state="open"}
  local model={mapFull=true,mapSnapshot={},overview={mapId=id,width=8,height=8},markers={trainer}}
  assert(display.refreshPeople(model,0))
  assert(#model.markers==2 and model.markers[1].npc==actor and model.markers[1].battleReady)
  assert(not model.markers[2].battleReady and model.markers[1].x==4)
  actor.x=5
  assert(display.refreshPeople(model,.2))
  assert(model.markers[1].previous.x==4 and model.markers[1].x==5)
  objects={bystander}
  assert(display.refreshPeople(model,.4))
  assert(#model.markers==1 and model.markers[1].npc==bystander)
  assert(model.baseMarkers[1]==trainer and trainer.x==3)
end

local function readModFile(_, path)
  local f = assert(io.open("mod/kanto_gear/" .. path))
  local code = f:read("*a")
  f:close()
  return code
end

-- A new travel mode must retire a suspended walking search or an
-- indoor takeoff leg, but not the warp already accepted by Game4.
do
  local display={walk={},walkField={},ds={four=true},explorer={},regionCursor={},stopWalk=function() end}
  local mod={read=readModFile,events={on=function() end},save={set=function() end}}
  dofile("mod/kanto_gear/runtime/journey.lua")(nil,{},display,mod,nil,{},{})
  display.beginJourney({ds=75,id="ISLAND"},false,{mode="walk"})
  local trip=display.walk.trip
  local function choose(index)
    display.chooseJourney(trip,1)
    display.chooseJourney(trip,1,index)
  end
  trip.job=coroutine.create(function() end)
  choose(2)
  assert(trip.mode=="run" and trip.job)
  choose(4)
  assert(trip.mode=="fly" and not trip.job)
  trip.noFlyHere,trip.node,trip.expected=331,{}, {to="ROAD",onward={},after={to="NEXT"}}
  choose(1)
  assert(trip.mode=="walk" and not trip.node and not trip.noFlyHere)
  assert(trip.expected.to=="ROAD" and trip.expected.after.to=="NEXT" and not trip.expected.onward)
end

-- Medicine targeting follows the active party slot, including partner
-- positions, and leaves save records and volatile conditions untouched.
do
  local team={{hp=20,maxHp=40},{hp=0,maxHp=41},{hp=37,maxHp=40},
    {hp=40,maxHp=40,status="toxic"},{hp=40,maxHp=40},{egg=true,hp=1,maxHp=1}}
  local a,b={embargo=2},{confused=2}
  local native={player={party=team},cart={},places=function()
    return {{slot=1,mon={volatile=a}},{slot=2,mon={volatile=b}}}
  end,indexAt=function(_,_,slot) return slot==1 and 3 or 5 end}
  local ds=adapter(true,native)
  local effect={hp=20}
  ds.inventory={medicine=function() return effect end}
  ds.number=function() return 17 end
  local name="src.core.game4.battle.Medicine"
  local old=package.loaded[name]
  package.loaded[name]={heals=function() return {confusion=effect.cure=="all" or nil} end}
  assert(not ds:medicineTargets(native))
  ds.panel=ds:partyPanel({id="POTION"})
  local t=ds:medicineTargets(native)
  assert(t[1]==20 and t[2]=="NO EFFECT" and t[3]=="EMBARGO" and t[4]=="NO EFFECT" and not t[6])
  a.embargo=nil
  effect={hp="quarter"}
  t=ds:medicineTargets(native)
  assert(t[1]==10 and t[3]==3)
  effect={revive=.5}
  t=ds:medicineTargets(native)
  assert(t[1]=="NO EFFECT" and t[2]==20)
  effect={cure="all"}
  t=ds:medicineTargets(native)
  assert(t[1]=="NO EFFECT" and t[4]=="OK" and t[5]=="OK")
  effect={pp=10}
  assert(not ds:medicineTargets(native)[2])
  assert(team[1].hp==20 and team[2].hp==0 and team[4].status=="toxic" and b.confused==2)
  package.loaded[name]=old
end

-- Boosts belong to the current command, not the lead. Guard Spec.
-- bypasses Embargo, whereas an already active Mist still blocks it.
do
  local ally={volatile={embargo=1},side={state={}},stages={attack=6},hp=12}
  local native={ally=ally}
  local ds=adapter(true,native)
  local ids={GUARD_SPEC=55,DIRE_HIT=56,X_ATTACK=57,POKE_DOLL=63}
  ds.number=function(_,kind,id) return ids[id] end
  ds.inventory={boostStat=function(id) if id==57 then return "attack" end end}
  local snap={prompt="menu",items={{id="X_ATTACK"},{id="GUARD_SPEC"},{id="DIRE_HIT"},{id="POKE_DOLL"}}}
  ds.panel=ds:bagPanel(snap)
  ds:prepareBattle(snap)
  local blocks=snap.itemBlocks
  assert(blocks.X_ATTACK=="EMBARGO" and blocks.DIRE_HIT=="EMBARGO")
  assert(not blocks.GUARD_SPEC and not blocks.POKE_DOLL)
  -- Recomp 0.4.31 can register another item based on a cartridge boost.
  local list,mechanics="src.core.game4.ItemList","src.mods.DSMechanics"
  local oldList,oldMechanics=package.loaded[list],package.loaded[mechanics]
  package.loaded[list]={base=function(n) return n-500 end}
  package.loaded[mechanics]={itemEffect=function(n) return n==558 end}
  ids.COPY_GUARD,ids.COPY_FOCUS,ids.COPY_ATTACK,ids.SCRIPTED=555,556,557,558
  assert(not ds:boostBlock(native,{id="COPY_GUARD"}))
  assert(ds:boostBlock(native,{id="COPY_ATTACK"})=="EMBARGO")
  assert(not ds:boostBlock(native,{id="SCRIPTED"}))
  assert(not ds:pressPanel("a") and ds.panel.notice=="EMBARGO")
  ally.volatile.embargo=nil
  ally.side.state.mist=1
  ally.volatile.focus=true
  assert(ds:boostBlock(native,{id="COPY_GUARD"})=="NO EFFECT")
  assert(ds:boostBlock(native,{id="COPY_FOCUS"})=="NO EFFECT")
  assert(ds:boostBlock(native,{id="COPY_ATTACK"})=="NO EFFECT")
  package.loaded[list],package.loaded[mechanics]=oldList,oldMechanics
  ds:prepareBattle(snap)
  assert(not ds.panel.notice and snap.itemBlocks.X_ATTACK=="NO EFFECT")
  assert(snap.itemBlocks.GUARD_SPEC=="NO EFFECT" and snap.itemBlocks.DIRE_HIT=="NO EFFECT")
  assert(not ds:pressPanel("a") and ds.panel.notice=="NO EFFECT")
  native.ally={volatile={},hp=20,stages={attack=5},side=ally.side}
  ds:prepareBattle(snap)
  assert(not ds.panel.notice and not snap.itemBlocks.X_ATTACK and not snap.itemBlocks.DIRE_HIT)
  assert(snap.itemBlocks.GUARD_SPEC=="NO EFFECT" and ds:pressPanel("a")=="item")
  ally.side.state.mist=0
  ds:prepareBattle(snap)
  assert(not snap.itemBlocks)
end

-- A legal catch rate is not proof the game will accept a throw.
do
  local carry,roster="src.core.game4.battle.Carry","src.core.game4.battle.Roster"
  local oldCarry,oldRoster=package.loaded[carry],package.loaded[roster]
  package.loaded[carry]={away=function(mon) return mon.volatile.away end}
  package.loaded[roster]={hasSpace=function(p) return p.room end}
  local v,p={substitute=3,away=true},{party={},box={},room=false}
  local native={foe={volatile=v},player=p,trainer={}}
  local ds=adapter(true,native)
  local ball={id="POKE_BALL",ball=true,catchChance=40,count=3}
  local snap={prompt="menu",wild=true,items={ball,{id="POTION",count=2,needsTarget=true}}}
  ds.panel=ds:bagPanel(snap)
  local recent="POKE_BALL"
  local display={ds=ds,lastBagItem=function() return {id=recent} end}
  ds.itemIcon=function() end
  local hg={}
  dofile("mod/kanto_gear/runtime/battle_models.lua")(
    {translate=function(_,text) return text end},function() return true end,nil,
    function() return false end,function() return true end,nil,{},nil,display,nil,hg,
    {read=readModFile},nil,{battle=snap})
  local function check(reason)
    ds:prepareBattle(snap)
    local view=hg.bagView(ds.panel)
    assert(snap.ballBlock==reason and view.items[1].disabledLabel==reason)
    assert(view.recent.disabledLabel==reason and not view.items[2].disabled)
    assert(ball.catchChance==40)
    if reason then
      assert(not view.recent.catchChance and not view.items[1].catchChance)
      assert(not ds:pressPanel("a") and ds.panel.notice==reason)
    else
      assert(view.items[1].catchChance==40 and view.recent.catchChance==40)
      assert(not ds.panel.notice and ds.panel.title=="BAG" and ds:pressPanel("a")=="item")
    end
  end
  check("TRAINER BATTLE")
  native.trainer=nil;check("OUT OF SIGHT")
  v.away=nil;check("SUBSTITUTE")
  v.substitute=nil;check("NO SPACE")
  recent="POTION"
  assert(not hg.bagView(ds.panel).recent.disabledLabel)
  recent="POKE_BALL";p.room=true;check(nil)
  package.loaded[carry],package.loaded[roster]=oldCarry,oldRoster
end

-- A paired trainer has a single ordered roster. Never copy reserve
-- identities into the strip or mutate its saved states during HP display.
do
  local party={{hp=20},{hp=9},{hp=0},{hp=10,status="sleep",species=41}}
  local native={trainer={party=party}}
  local ds=adapter(true,native)
  ds.data.pokemon={}
  local snapshot=ds:prepareBattle({double=true})
  local balls=snapshot.trainerBalls
  assert(#balls==4 and not balls[3].alive and balls[4].alive and balls[4].status=="sleep")
  assert(not balls[4].hp and not balls[4].species)
  local runtime={}
  dofile("mod/kanto_gear/runtime/battle_models.lua")(
    {},nil,function() end,nil,nil,nil,{},nil,{},nil,runtime,
    {read=readModFile},nil,
    {battle=snapshot,game={save={party={}}}})
  snapshot.battlers={{side="enemy",partyIndex=3,hp=0,shownHP=1,shownStatus="BRN"}}
  local _,foes=runtime.battleTeams()
  assert(#foes==4 and foes[3].alive and foes[3].status=="BRN" and not balls[3].alive)
  party[4].status=nil
  assert(balls[4].status=="sleep")
  native.trainer=nil
  assert(not ds:prepareBattle(snapshot).trainerBalls)
  native.trainer={party=party}
  assert(not adapter(false,native):prepareBattle({}).trainerBalls)
end

-- Use Game4's visible level and species growth while an EXP reward
-- crosses a boundary. Doubles must not share the command slot's bar.
do
  local path="src.core.game4.battle.Animation"
  local old=package.loaded[path]
  local growth={u32=function(at) assert(at<=400);return at*25 end}
  local first={level=19,hp=46,maxHp=46,growth=growth,experience=1910}
  local second={level=20,hp=40,maxHp=52,growth=growth,experience=2075}
  local native={ally=first,foe=second,anim={kind="exp"}}
  package.loaded[path]={expStatus=function(b)
    assert(b==native)
    return {level=18,hp=44,maxHp=44,growth=growth},1895
  end}
  local ds=adapter(true,native)
  ds.data.pokemon={}
  local snap=ds:prepareBattle({player={},enemy={}})
  assert(snap.player.expProgress==.95 and snap.player.level==18 and snap.player.hp==44 and snap.player.maxHp==44)
  assert(not snap.enemy.expProgress and first.level==19 and first.experience==1910)
  native.double,native.anim,native.allies=true,nil,{first,second}
  local function pair(slot)
    return ds:prepareBattle({active=2,player={partyIndex=slot},double=true,
      battlers={{id=0,partyIndex=1},{id=2,partyIndex=slot}}})
  end
  snap=pair(2)
  assert(snap.battlers[1].expProgress==.1 and snap.battlers[2].expProgress==.75 and snap.player.expProgress==.75)
  assert(not pair(7).player.expProgress)
  second.level=100
  assert(pair(2).player.expProgress==1)
  second.growth=nil
  assert(not pair(2).player.expProgress)
  package.loaded[path]=old
end

-- A hit is already final in the battle records while the field
-- still shows the old status and HP. Read each battler independently.
do
  local path="src.core.game4.battle.Animation"
  local old=package.loaded[path]
  local one,two,ally={hp=0},{hp=20},{hp=35}
  local native={double=true,foes={one,two},allies={nil,ally},
    anim={bars={[one]=12,[ally]=18}},held={[two]={}}}
  package.loaded[path]={
    hp=function(b,m) return b.anim.bars[m] or m.hp end,
    status=function(b,m) return b.held[m].status end,
  }
  local ds=adapter(true,native)
  ds.data.pokemon={}
  local function snapshot()
    return ds:prepareBattle({double=true,active=2,player={hp=35},enemy={hp=0,absent=true},
      battlers={{id=0,absent=true},{id=1,hp=0,absent=true},{id=2,hp=35},{id=3,hp=20,status="PAR"}}})
  end
  local view=snapshot()
  assert(view.player.hp==18 and view.enemy.hp==12 and not view.enemy.absent)
  assert(view.battlers[1].absent and view.battlers[2].hp==12 and view.battlers[3].hp==18)
  assert(view.battlers[4].hp==20 and not view.battlers[4].status)
  assert(one.hp==0 and ally.hp==35)
  native.anim.bars[one]=0
  native.held[two].status="paralyze"
  view=snapshot()
  assert(view.enemy.absent and view.battlers[4].status=="PAR")
  native.anim,native.held=nil,nil
  assert(snapshot().player.hp==35)
  package.loaded[path]=old
end

-- Battle-only type changes must not rewrite species or leak one foe's
-- matchup to every target in a double battle.
do
  local attack={id=52}
  local fire={primary=10,secondary=10}
  local native={ally=fire,foe=fire,moves={attack}}
  local ds=adapter(true,native)
  ds.records={types={[0]="NORMAL",[10]="FIRE",[12]="GRASS"}}
  ds.data.pokemon,ds.data.moves={},{}
  ds.data.pokemon.KECLEON={types={"NORMAL"}}
  ds.data.moves.EMBER={index=52,type="FIRE",power=40}
  ds.data.type_chart={matchups={
    {attacker="FIRE",defender="FIRE",multiplier=5},
    {attacker="FIRE",defender="GRASS",multiplier=20}}}
  local single=ds:prepareBattle({player={},enemy={species="KECLEON"},moves={{id="EMBER"}}})
  assert(single.enemy.battleTypes[1]=="FIRE" and not single.enemy.battleTypes[2])
  assert(single.moves[1].effectiveness==5 and ds.data.pokemon.KECLEON.types[1]=="NORMAL")
  native.double,native.pendingMove=true,attack
  native.allies={fire,{primary=0,secondary=0}}
  native.foes={fire,{primary=12,secondary=12}}
  local duo=ds:prepareBattle({player={},enemy={},active=2,double=true,prompt="target",
    moves={{id="EMBER",slot=1}},targets={1,3},battlers={{id=1},{id=3}}})
  assert(duo.player.types[1]=="NORMAL" and not duo.moves[1].effectiveness)
  local rows=ds:targetRows(duo,true)
  assert(rows[1].id==3 and rows[1].effectiveness==20 and rows[2].effectiveness==5)
  assert(not ds:targetRows(duo,false)[1].effectiveness)
end

-- A recorded battle is displayed by the recorder and accepts no commands.
do
  local b = {frontier=true,phase="choose",menu="field"}
  local ds, inputs = adapter(true, b)
  ds.battle,ds.battleNative=nil,nil
  ds.game.adopted,ds.game.battle={},b
  ds.game.pc={child={deck={},battle=b}}
  assert(ds:replaying() and not ds:battleNative() and not ds:battle())
  assert(not ds:submitBattle({revision=7,kind="menu",choice="fight"}) and #inputs==0)
  ds.game.pc.child.battle={}
  assert(not ds:replaying() and ds:battleNative()==b)
  ds.game.pc.child={battle=b}
  assert(not ds:replaying() and ds:battle().revision==7)
end

-- A Frontier app owns input only for its live child. A room revision
-- cannot select a command in the next field fight or another child.
do
  local record = {species=25}
  local b = {frontier=true, player={party={record}}}
  local ds, inputs = adapter(true, b)
  local app = {state="child", child={battle=b}, action=function() end}
  ds.game.pc, ds.game.battle, ds.game.adopted = app, b, {}
  ds.battle = nil
  local received
  ds.roomAPI = {
    snapshot=function() return {revision=7, canUseItem=true, party={{species="PIKACHU"}}} end,
    submit=function(_, intent) received=intent; return true end,
  }
  ds.mon = function(_, native, row) assert(native==record); return row end
  local view = ds:prepareBattle(ds:battle())
  assert(view.revision~=7 and not view.canUseItem and #view.party==1)
  assert(view.party[1].species=="PIKACHU" and ds.save.party[1].moves[1].id=="CUT")
  local command = {revision=view.revision,kind="menu",choice="fight"}
  assert(ds:submitBattle(command) and received.revision==7 and command.revision==view.revision)
  assert(not ds:submitBattle({revision=view.revision,kind="item"}))
  app.state="run"
  assert(not ds:submitBattle(command) and ds:battle().revision==7)
  app.state, app.child.battle="child",{}
  assert(not ds:submitBattle(command) and #inputs==0)
end

-- Run becomes Back only for the second command with a living first ally.
do
  local first = { hp = 5 }
  local native = { double = true, commandSlot = 2, allies = { first }, phase = "choose", menu = "field" }
  local ds, inputs = adapter(true, native)
  local current = { prompt = "menu", active = 2, double = true, revision = 8 }
  ds.battle = function() return current end
  local view = ds:prepareBattle({ prompt = "menu", active = 2, double = true, revision = 7 })
  assert(view.backToFirst and not ds:undoDouble(view))
  current.revision = 7
  native.pendingCommands={{kind="item",used=true}}
  local spent=ds:prepareBattle({prompt="menu",active=2,double=true,revision=7})
  assert(spent.itemUsed and not spent.backToFirst and not ds:undoDouble(view))
  native.pendingCommands[1].used=false
  assert(ds:canUndoDouble())
  native.pendingCommands=nil
  first.hp = 0
  assert(not ds:canUndoDouble() and not ds:undoDouble(view))
  first.hp, native.commandSlot = 5, 1
  assert(not ds:undoDouble(view))
  native.commandSlot, native.menu = 2, "moves"
  assert(not ds:undoDouble(view))
  native.menu, ds.panel = "command", {}
  assert(not ds:undoDouble(view) and #inputs == 0)
  ds.panel = nil
  assert(ds:undoDouble(view) and #inputs == 1 and inputs[1] == "press:b:nil")
end

-- Move details may explain a refusal without emitting a battle message
-- (the live battle formatter updates the opponent's knowledge).
do
  local module = "src.core.game4.battle.Report"
  local old = package.loaded[module]
  local native = { menu = "moves", ally = { name = "Test" }, cart = {},
    moves = { { id = 43, name = "Leer" } }, _text = function() error("live formatter") end }
  local ds = adapter(true, native)
  ds.data.moves.LEER = { index = 43 }
  ds.rules = {
    moveBlocked = function(mon, move)
      assert(mon == native.ally and move == native.moves[1])
      return 613
    end,
    message = function(cart, bank, id, values, layout)
      assert(cart == native.cart and bank == 197 and id == 613 and layout)
      return values[1] .. " cannot use " .. values[2]
    end,
  }
  package.loaded[module] = { refusal = function(view, mon, _, reason, name)
    return view:_text(reason + view:side(mon), { mon.name, name })
  end }
  local move = { id = "LEER", disabled = true, pp = 10 }
  assert(ds:moveRefusal(1, move) == "Test cannot use Leer")
  move.pp = 0
  assert(not ds:moveRefusal(1, move))
  move.pp, native.moves[1].id = 10, 52
  assert(not ds:moveRefusal(1, move))
  native.moves[1].id, native.menu = 43, "command"
  assert(not ds:moveRefusal(1, move))
  package.loaded[module] = old
end

-- HeartGold uses lower-case category names. Keep the info affordance
-- and category separate from the independent type hint preference.
do
  local options = { move_details = true, type_hints = false }
  local function word(_, value) return value end
  local theme = { moveName = function(_, move) return move.id end, typeName = word,
    translate = word, format = function(_, ...) return string.format(...) end,
    moveUnavailableReason = function() end }
  local ui, display = {}, { ds = { four = true } }
  local compat = { moveInfoEntry = function(move) return move end, isGen2 = function() return false end }
  local session = { game = { data = { moves = {}, pokemon = {} } }, battle = { moves = {
    { id = "EMBER", category = "special", effectiveness = 20 },
    { id = "TACKLE", category = "physical" },
  } } }
  local mod = { read = readModFile }
  dofile("mod/kanto_gear/runtime/battle_models.lua")(theme, function(key) return options[key] end,
    nil, nil, nil, nil, compat, function() return false end, display, nil, ui, mod, nil, session)
  local moves = ui.battleMon().moves
  assert(moves[1].details and moves[1].category == "SPECIAL" and moves[2].category == "PHYSICAL")
  assert(not moves[1].effectiveness)
  options.move_details, options.type_hints = false, true
  moves = ui.battleMon().moves
  assert(not moves[1].details and not moves[1].category and moves[1].effectiveness == 20)
  dofile("mod/kanto_gear/ui/base/moves.lua")(theme,ui,{})
  assert(theme:battleEffectLabel(moves[1])=="--")
  session.battle.moves[1].variablePower=true
  moves=ui.battleMon().moves
  assert(theme:battleEffectLabel(moves[1])=="2X" and moves[1].powerText=="--")
end

-- Native field effects and absorption require opponent disclosure.
do
  local a,t="src.core.game4.battle.Abilities","src.core.game4.battle.Types"
  local oldA,oldT=package.loaded[a],package.loaded[t]
  local called=0
  package.loaded[a]={of=function(mon) return mon.ability end,WATER_ABSORB=11,
    takes=function() error("must not execute abilities") end}
  package.loaded[t]={multiplier=function(kind,target,user)
    assert(kind==11 and user.ability==1)
    called=called+1
    return target.volatile.blocked and 0 or 2
  end}
  local source={id=55,type=11,key="WATER_GUN",category=1}
  local foe={primary=10,ability=11,volatile={}}
  local native={ally={ability=1},foe=foe,moves={source}}
  local ds=adapter(true,native)
  ds.records={types={[10]="FIRE",[11]="WATER"}}
  ds.data.pokemon={}
  ds.data.type_chart={matchups={{attacker="WATER",defender="FIRE",multiplier=20}}}
  ds.data.moves={WATER_GUN={index=55,type="WATER",power=40}}
  local function card(hints,details)
    return ds:prepareBattle({moves={{id="WATER_GUN"}},enemy={}},
      {type_hints=hints,enemy_details=details}).moves[1].effectiveness
  end
  assert(card(true,false)==20 and card(false,true)==20 and called==0)
  assert(card(true,true)==0)
  foe.ability=0
  assert(card(true,true)==20)
  foe.volatile.blocked=true
  assert(card(true,true)==0 and called==3)
  source.id=1
  assert(card(true,true)==20 and called==3)
  package.loaded[a],package.loaded[t]=oldA,oldT
end

-- Only read deterministic power, respecting each disclosure setting.
do
  local module="src.core.game4.battle.effects.Variable"
  local old=package.loaded[module]
  local called=0
  local reader={power=function(ctx) called=called+1 return ctx.target.weight end}
  package.loaded[module]={[196]=reader,[219]=reader,[121]=reader,[99]=reader,[999]=reader}
  local source={id=447,effect=196}
  local native={ally={},foe={weight=80},moves={source}}
  local ds=adapter(true,native)
  ds.records={types={[1]="NORMAL"}}
  ds.data.pokemon={}
  ds.data.type_chart={matchups={}}
  ds.data.moves={TEST={index=447,type="NORMAL",power=0}}
  local policy={move_details=true}
  local function card(effect)
    source.effect=effect
    return ds:prepareBattle({moves={{id="TEST"}}},policy).moves[1].power
  end
  assert(card(196)==0 and card(121)==0 and card(999)==0 and called==0)
  assert(card(99)==80)
  policy.friendship,policy.enemy_details,policy.genes=true,true,true
  assert(card(121)==80 and card(196)==80 and card(219)==0)
  policy.enemy_genes=true
  assert(card(219)==80)
  native.double,native.pendingMove=true,source
  native.foes={{primary=1,weight=20},{primary=1,weight=120}}
  assert(card(196)==0)
  local function pick()
    return ds:prepareBattle({moves={{id="TEST"}},double=true,prompt="target",
      battlers={{id=1},{id=3}}},policy).battlers
  end
  local rows=pick()
  assert(rows[1].targetPower==20 and rows[2].targetPower==120)
  policy.move_details=false
  assert(not pick()[1].targetPower and card(99)==0 and called==6)
  package.loaded[module]=old
end

-- Game4 accuracy hints use read-only native rules. A pending Micle
-- boost is consumed by the host calculator, so it must run on a copy.
do
  local saved={}
  local function stub(name,value)
    saved[#saved+1]={name,package.loaded[name]}
    package.loaded[name]=value
  end
  local path="src.core.game4.battle."
  local hooked
  stub("src.mods.Runtime",{wantsHook=function(name) return name==hooked end})
  stub(path.."Abilities",{of=function() return 0 end,certain=function(a) return a.user.lock end,
    chance=function(_,n) return math.floor(n*.6) end,weather=function(w) return w end})
  stub(path.."Carry",{aims=function(m) return m.target==0 end,hides=function(a) return a.target.away end})
  stub(path.."HeldItems",{aim=function(a,n)
    if a.user.volatile.focused then a.user.volatile.focused=nil;return n+8 end
    return n
  end})
  stub(path.."Effects",{of=function(m)
    if m.effect==152 then return {accuracy=function(a,n) return a.weather=="rain" and 0 or n end} end
    if m.effect==38 then return {accuracy=function() error("must not roll") end} end
  end})
  local move={id=87,key="87",effect=152,target=0,accuracy=70}
  local user={volatile={},stages={}}
  local native={ally=user,foe={volatile={},stages={}},moves={move}}
  local ds=adapter(true,native)
  ds.data.moves={THUNDER={index=87,power=120}}
  local policy={move_details=true,enemy_details=true}
  local function chance()
    return ds:prepareBattle({moves={{id="THUNDER"}}},policy).moves[1].hitChance
  end
  assert(chance()==42)
  user.volatile.focused=true
  assert(chance()==50 and chance()==50 and user.volatile.focused)
  native.weather="rain"
  assert(chance()==100)
  native.foe.away=true
  assert(chance()==0)
  user.lock=true
  assert(chance()==100)
  native.foe.away,user.lock,native.weather=nil,nil,nil
  for _,hook in ipairs({"battle.accuracy","held_item.trigger"}) do hooked=hook;assert(not chance()) end
  hooked=nil
  policy.enemy_details=false;assert(not chance());policy.enemy_details=true
  policy.move_details=false;assert(not chance());policy.move_details=true
  native.double=true;assert(not chance())
  native.menu,native.pendingMove="target",move
  local away={stages={},volatile={},away=true}
  native.foes={native.foe,away}
  native.allies={user,{stages={},volatile={}}}
  ds.data.pokemon={}
  local function targets()
    local snapshot=ds:prepareBattle({double=true,prompt="target",moves={{id="THUNDER"}},
      targets={1,2,3},battlers={{id=0},{id=1},{id=2},{id=3}}},policy)
    assert(not snapshot.moves[1].hitChance and not snapshot.battlers[1].targetAccuracy)
    return ds:targetRows(snapshot,false)
  end
  local rows=targets()
  assert(rows[1].id==3 and rows[1].targetAccuracy==0)
  assert(rows[2].id==1 and rows[2].targetAccuracy==50)
  assert(rows[3].id==2 and rows[3].targetAccuracy==50 and user.volatile.focused)
  native.foes[1]=nil
  assert(not targets()[2].targetAccuracy and targets()[1].targetAccuracy==0)
  policy.enemy_details=false;assert(not targets()[1].targetAccuracy);policy.enemy_details=true
  native.pendingMove=nil;assert(not targets()[1].targetAccuracy)
  native.double=nil
  user.holds={effect=104};assert(not chance());user.holds=nil
  move.target=16;assert(not chance());move.target=0
  move.effect=38;assert(not chance())
  for _,row in ipairs(saved) do package.loaded[row[1]]=row[2] end
end

-- Keep calculated Hidden Power behind Partner Genes and extra move data.
do
  local module="src.core.game4.battle.Estimate"
  local old=package.loaded[module]
  package.loaded[module]={kind=function() return 12 end}
  local native={ally={ivs={0,1,2,3,4,5}},moves={{id=237,effect=135}}}
  local ds=adapter(true,native)
  ds.records={types={[12]="GRASS"}}
  ds.data.moves={HIDDEN_POWER={index=237,type="NORMAL",power=0}}
  local function card(genes,details)
    return ds:prepareBattle({moves={{id="HIDDEN_POWER"}}},{genes=genes,move_details=details}).moves[1]
  end
  assert(card(false,true).power==0 and card(true,false).type=="NORMAL")
  local live=card(true,true)
  assert(live.type=="GRASS" and live.power==37)
  native.ally.volatile={original={ivs={31,31,31,31,31,31}}}
  for _,opts in ipairs({{false,false},{false,true},{true,false},{true,true}}) do
    local copy=ds:prepareBattle({moves={{id="HIDDEN_POWER"}}},
      {genes=true,move_details=true,enemy_details=opts[1],enemy_genes=opts[2]}).moves[1]
    if opts[1] and opts[2] then
      assert(copy.type=="GRASS" and copy.power==37)
    else
      assert(copy.type=="NORMAL" and copy.power==0 and not copy.effectiveness)
    end
  end
  native.ally.volatile.original=nil
  assert(card(true,true).power==37)
  package.loaded[module]=old
end

-- A fainted foe leaves a hole. Never renumber the host's target ids.
do
  local ds=adapter(true,{menu="target",phase="choose",cursor=4})
  assert(ds:battlePrompt()=="target")
  local rows=ds:targetRows({targets={0,3},battlers={
    {id=0,name="Partner",side="player"},{id=1,absent=true},{id=3,name="Foe",side="enemy"}}})
  assert(#rows==2 and rows[1].id==3 and rows[1].selected and rows[2].id==0)
end

-- Game4 groups the lit seats, even when one has fainted. Down highlights
-- Cancel, and ordinary targeted moves must still select just one row.
do
  local b={menu="target",cursor=2}
  local ds=adapter(true,b)
  local v={battlers={},targets={}}
  for id=0,3 do v.battlers[id+1]={id=id,name=tostring(id),side=id%2==0 and "player" or "enemy"} end
  for _,case in ipairs({
    {1,{1,3},"BOTH FOES"}, {2,{1,2,3},"ALL OTHERS"},
    {3,{0,1,2,3},"WHOLE FIELD"}, {5,{0,2},"YOUR SIDE"}, {7,{0,1,3},"ALL OTHERS"},
  }) do
    b.aiming,v.targets=case[1],case[2]
    b.cursor=v.targets[1]+1
    local rows,title=ds:targetRows(v)
    assert(#rows==#v.targets and title==case[3])
    for _,row in ipairs(rows) do assert(row.selected) end
    b.cursor=5
    rows,title=ds:targetRows(v)
    assert(title=="BACK")
    for _,row in ipairs(rows) do assert(not row.selected) end
  end
  b.aiming,b.cursor,v.targets=8,2,{1,2,3}
  local rows,title=ds:targetRows(v)
  assert(title=="CHOOSE TARGET")
  for _,row in ipairs(rows) do assert(row.selected==(row.id==1)) end
  b.aiming,v.targets,v.battlers[4].absent=1,{1,3},true
  rows,title=ds:targetRows(v)
  assert(#rows==1 and title=="CONFIRM" and rows[1].id==1 and rows[1].selected)
end

-- Use the recipient of EXP, including benched party members. Compare
-- maximum HP even when the recipient is injured.
do
  local ds=adapter(true)
  ds.records={name=function(_,kind,id) assert(kind=="species" and id==19) return "RATTATA" end}
  local member={species="RATTATA",native={pid=23}}
  ds.save.party[2]=member
  local w={old={level=18,maxHp=40,hp=3,attack=20,defense=15,speed=27,specialAttack=11,specialDefense=12},
    new={level=19,maxHp=42,hp=7,attack=21,defense=15,speed=29,specialAttack=12,specialDefense=12,
      species=19,pid=23,name="BENCH"}}
  ds.game.battle={levelWindow=w}
  local mon,gain=ds:levelResult()
  assert(mon.source==member and mon.name=="BENCH" and mon.level==19 and gain.from==18)
  assert(mon.stats.hp==42 and gain.deltas.hp==2 and gain.deltas.attack==1 and gain.deltas.defense==0)
  assert(gain.deltas.specialAttack==1 and gain.deltas.specialDefense==0 and gain.deltas.speed==2)
  w.totals=true
  mon,gain=ds:levelResult()
  assert(not gain and mon.stats.speed==29)
  ds.game.battle=nil
  assert(not ds:levelResult())
  mon,gain=ds:levelResult({new=w.new})
  assert(mon.level==19 and mon.stats.hp==42 and not gain)
end

-- Game4 shares depth across screens. Match its fractional pixel scale,
-- reuse the surface across frames, then retire it on a live resize.
do
  local menus={}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function() end)
  local ds=setmetatable({game={}},{__index=menus})
  local saved=love
  love={graphics={newCanvas=function(w,h,opts)
    assert(w==512 and h==384)
    return {dpi=opts.dpiscale,setFilter=function(self,min,mag)
      assert(min==(self.dpi>1 and "linear" or "nearest") and mag=="nearest")
    end,release=function(self) assert(not self.released);self.released=true end}
  end}}
  local low=ds:ensureLowerCanvas()
  assert(low.dpi==1 and ds:ensureLowerCanvas()==low)
  ds.game.modelDpi=2.125
  local high=ds:ensureLowerCanvas()
  assert(low.released and high.dpi==2.125 and ds:ensureLowerCanvas()==high)
  ds.game.modelDpi=1
  assert(ds:ensureLowerCanvas().dpi==1 and high.released)
  love=saved
end

-- Losing the companion must leave the native draw path alone. The field
-- settings are also restored when the host aborts a frame.
do
  local g={dualScreen=false,bottom={}}
  local old=g.bottom
  local b={game=g,panel={}}
  local ds=adapter(true,b)
  local menus={}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function() end)
  ds.ensureLowerCanvas=menus.ensureLowerCanvas
  ds.game=g
  ds.panelCanvas={}
  function b:draw()
    if self.error then error("test") end
    assert(g.dualScreen==self.want and g.bottom==(self.want and ds.panelCanvas or old))
  end
  ds:splitBattle(true)
  b.want=true;b:draw()
  assert(not g.dualScreen and g.bottom==old)
  b.error=true;assert(not pcall(b.draw,b));b.error=nil
  assert(not g.dualScreen and g.bottom==old)
  b.panel,b.menu,b.emptyPP=nil,"moves",1
  b:draw()
  b.emptyPP,b.blockedNotice=nil,{}
  b:draw()
  b.blockedNotice,b.want=nil,false
  b:draw()
  b.tutorialMode,b.phase,b.want=true,"choose",true
  for _,menu in ipairs({"field","command","moves"}) do
    b.menu=menu
    b:draw()
    assert(not g.dualScreen and g.bottom==old)
  end
  b.phase,b.want="action",false
  b:draw()
  b.phase="choose"
  ds:splitBattle(false)
  b:draw()
  b.tutorialMode=nil
  b.emptyPP=1
  b.want=false;b:draw()
end

do
  local ds=adapter(true)
  ds.origin={x=352,y=384}
  ds.game.player.map=38
  ds.game.world={tile=function(_,map,x,z) assert(map==38 and z==417);return x==364 and 2 or 0 end}
  local count=0
  ds.inventory={count=function(_,id) return id==79 and 1 or 0 end,
    use=function(p,id) assert(id==79);count=count+1;p.repel=100;return true end}
  ds.refreshBag=function() end
  local opts={encounters="repel"}
  ds:repelBefore(opts,{x=15,y=33})
  ds:repelBefore({encounters="manual"},{x=12,y=33})
  assert(count==0)
  ds:repelBefore(opts,{x=12,y=33})
  ds:repelBefore(opts,{x=12,y=33})
  assert(count==1)
  ds.game.player.repel=nil
  ds.game.player.travel="surf"
  ds.game.world.tile=function() return 21 end
  ds.wild={eligible=function(tile,surf) return tile==21 and surf end}
  ds:repelBefore(opts,{x=10,y=33})
  assert(count==2)
  local zone="src.core.game4.safari.Zone"
  local old=package.loaded[zone]
  package.loaded[zone]={active=function(p) return p.inside end}
  local p=ds.game.player
  p.safari,p.inside,p.repel={},true,nil
  ds:repelBefore({encounters="both"},{x=10,y=33})
  assert(count==2 and not p.repel)
  p.inside=false
  ds:repelBefore(opts,{x=10,y=33})
  assert(count==3 and p.repel==100)
  package.loaded[zone]=old

  local alph="src.core.game4.Unown"
  local prior=package.loaded[alph]
  package.loaded[alph]={stirs=function(player) return player.solved end}
  p.repel=nil
  ds:repelBefore(opts,{x=10,y=33})
  assert(count==3)
  p.solved=true
  ds.maps={[38]={land=1},[39]={}}
  local world=ds.game.world
  world.cell=function() return {map=39} end
  world.encounters={}
  ds.wild.table=function(_,bank)
    assert(bank==2)
    return {u8=function(i) return i==0 and 20 or 0 end}
  end
  ds:repelBefore(opts,{x=10,y=33})
  ds.maps[39].land=2
  ds:repelBefore(opts,{x=10,y=33})
  assert(count==3 and world.encounters[2])
  p.travel="walk"
  ds.wild.eligible=function() return true end
  ds:repelBefore(opts,{x=10,y=33})
  assert(count==4 and p.repel==100)
  package.loaded[alph]=prior
end

do
  local ds=adapter(true)
  local now,taps,prior=0,0,love
  love={timer={getTime=function() return now end}}
  ds.mod={input={tap=function(_,g,key) assert(key=="a");taps=taps+1 end}}
  local game={dialog="text",isPrinting=function() return false end}
  local opts={textSpeed="read"}
  assert(ds:advanceTravelText(opts,game) and taps==0)
  now=2
  assert(ds:advanceTravelText(opts,game) and taps==1)
  opts.textSpeed="fast"
  now=3
  for _,field in ipairs({"choice","list","menu","prompt","battle"}) do
    game[field]=true
    assert(not ds:advanceTravelText(opts,game) and taps==1)
    game[field]=nil
  end
  assert(ds:advanceTravelText(opts,game) and taps==2)
  now=4
  game.prompt,game.pages=true,{"Add number?"}
  function game:advance(k)
    assert(k=="z" and self.pages[1])
    self.dialog=table.remove(self.pages,1)
  end
  assert(ds:advanceTravelText(opts,game) and game.dialog=="Add number?" and taps==2)
  now=5
  assert(not ds:advanceTravelText(opts,game) and taps==2)
  love=prior
end
-- Route 32 Shell Bell. A blocked live pickup may request a neighbour,
-- but an object which disappears during the walk must never be used.
do
  local ds=adapter(true)
  ds.game.adopted=true
  local p=ds.game.player
  p.map,p.x,p.z,p.party=36,470,439,{}
  ds.origin={x=448,y=288,mapId="R"}
  ds.ids={map=function() return "R" end}
  ds.number=function(_,kind,item) assert(kind=="item" and item=="SHELL_BELL");return 253 end
  local actor={x=475,z=439,item=253,id=9}
  local live=actor
  ds.game.world={objects=function()return {live} end,level=function()return true end}
  ds.route={plan=function(_,player,goal) if player.x==474 then return {face="right",goal=goal} end end}
  ds.mod.world={isBusy=function()return false end}
  local item={id="R_obj_9",kind="item",mapId="R",x=27,y=151,itemId="SHELL_BELL"}
  local path,why,near=ds:arrivalInteraction(item)
  assert(not path and not why and near and near.worldX==475 and near.worldZ==439)
  local ended,opened
  local display={ds=ds,noticeShadeActive=function()return false end,
    walkField={steering=function()return false end},travelTargets={interaction=function(row)return row end},
    endJourney=function(reason)ended=reason end,followInteraction=function(path)opened=path.goal.actor end}
  local step=dofile("mod/kanto_gear/adapters/ds/journey.lua")(display,ds.mod,{mapId="R"},function(t)t.node=nil end)
  local t={destination=36,target={id="R",interaction=item},node={}}
  step(t,ds.game)
  assert(t.approach and not t.node and not opened)
  p.x=474
  live=nil
  step(t,ds.game)
  assert(ended=="PATH BLOCKED" and not opened)
  live=actor
  step(t,ds.game)
  assert(opened==actor and not ended)
end

-- Only name a missing move if it would make the destination reachable.
-- The diagnostic route must never issue an input or a field action.
do
  local ds=adapter(true)
  local p=ds.game.player
  p.map,p.x,p.z,p.dir,p.party,p.flags,p.badgeSet=38,1,1,"left",{}, {}, {}
  ds.origin={x=0,y=0,mapId="ROAD"}
  ds.ids={map=function() return "ROAD" end}
  local sprite,closed,ended=86,false
  ds.game.world={step=function(_,map,x,z,dir)
    if dir~="left" then return end
    if x==1 then return nil,"object",{sprite=sprite,x=0,z=1} end
    if x==0 and not closed then return {map=74,x=9,z=4} end
  end,canStand=function() return true end,tile=function() return 0 end}
  local display={ds=ds,caveMask=function() return false end,noticeShadeActive=function() return false end,
    walkField={steering=function() return false end},endJourney=function(reason) ended=reason end}
  local mod={world={isBusy=function() return false end,useFieldAction=function() error("diagnostic action") end}}
  local step=dofile("mod/kanto_gear/adapters/ds/journey.lua")(display,mod,{},function() end)
  local function check(reason)
    ended=nil
    local trip={destination=74,target={},blocked={},wait=0,mode="walk"}
    step(trip,ds.game)
    assert(ended==reason and not trip.node and p.x==1 and p.map==38,tostring(ended))
  end
  check("NEED CUT")
  p.party={{moves={15}}}
  check("NEED BADGE")
  p.party[1].egg=true
  check("NEED CUT")
  sprite=85
  check("NEED ROCK SMASH")
  p.party={{moves={249}}}
  check("NEED BADGE")
  closed=true
  check("PATH BLOCKED")
  closed,sprite=false,17
  check("PATH BLOCKED")

  -- Route 34 Nugget. The hypothetical route may not ignore a story
  -- restriction or report Surf if the item is still out of reach.
  ds.game.world.step=function() end
  ds.game.world.canSurf=function(_,map,x,z,dir)
    if x==1 and dir=="left" then return {map=map,x=0,z=z} end
  end
  local function shore(reason,x)
    ended=nil
    local trip={destination=38,target={},blocked={},wait=0,mode="walk",
      approach={worldX=x,worldZ=1,besideItem=true}}
    step(trip,ds.game)
    assert(ended==reason and not trip.node and p.x==1,tostring(ended))
  end
  ds.maps={[38]={kind=3}}
  ds.game.world.warps=function() return {{map=74}} end
  -- A cave exit beyond water is a travel target without an item.
  -- Reaching water is insufficient when the farther exit is blocked.
  local detour=false
  ds.game.world.step=function(_,map,x,z,dir,starter,lift,state)
    if x==0 and dir=="left" and state.travel=="surf" and not closed then
      if detour then return {map=75,x=2,z=4,warp=true} end
      return {map=74,x=9,z=4,warp=true}
    elseif map==75 and dir=="left" then
      return {map=74,x=9,z=4,warp=true}
    end
  end
  closed=true
  check("PATH BLOCKED")
  closed=false
  detour=true
  check("PATH BLOCKED")
  detour=false
  check("NEED SURF")
  shore("NEED SURF",-1)
  shore("PATH BLOCKED",-2)
  p.party={{moves={57}}}
  check("NEED BADGE")
  shore("NEED BADGE",-1)
  p.flags["2401"]=true
  check("PATH BLOCKED")
  shore("PATH BLOCKED",-1)
end
-- Field shortcuts require a real party member, the corresponding badge
-- and approval from the live world at the shore.
do
  local ds=adapter(true)
  local p=ds.game.player
  p.party={{moves={57,15,249,431}},{moves={127,250}}}
  p.badgeSet={}
  assert(not next(ds:routeMoves()) and ds:surfRequirement()=="NEED BADGE")
  p.badgeSet={["3"]=true,["1"]=true,["0"]=true}
  local m=ds:routeMoves()
  assert(m.surf and m[86]=="cut" and m[85]=="rock_smash")
  assert(not m.climb and not m.pool and not m.fall)
  p.badgeSet["15"],p.badgeSet["7"],p.badgeSet["6"]=true,true,true
  m=ds:routeMoves()
  assert(m.climb and m.pool and m.fall)
  p.party[1].egg,p.party[2].egg=true,true
  assert(not next(ds:routeMoves()) and ds:surfRequirement()=="NEED SURF")
  p.party[1].egg,p.party[2].egg=nil,nil
  p.flags={["2401"]=true}
  assert(not ds:routeMoves().surf and ds:surfRequirement()=="PATH BLOCKED")
  p.flags={}
  p.map,p.x,p.z,p.dir=38,1,1,"left"
  ds.origin={x=0,y=0,mapId="ROAD"}
  ds.ids={map=function() return "ROAD" end}
  ds.game.world={step=function() end,tile=function() return 21 end,
    canSurf=function(_,map,x,z,dir)
      if dir=="left" then return {map=map,x=x-1,z=z} end
    end}
  local calls,ended=0
  local display={ds=ds,caveMask=function() return false end,noticeShadeActive=function() return false end,
    walkField={steering=function() return false end},endJourney=function(reason) ended=reason end}
  local mod={world={isBusy=function() return false end,useFieldAction=function(_,action)
    assert(action=="surf");calls=calls+1;return nil,"unavailable"
  end}}
  local step=dofile("mod/kanto_gear/adapters/ds/journey.lua")(display,mod,{},function(t) t.job,t.node=nil,nil end)
  local trip={destination=38,target={point={worldX=0,worldZ=1}},blocked={},wait=0,mode="walk"}
  step(trip,ds.game)
  step(trip,ds.game)
  assert(calls==1 and ended=="PATH BLOCKED" and not p.travel and p.x==1)
end
do
  local ds=adapter(true)
  ds.world={map={id="ROUTE_34"},player={cellX=17,cellY=17}}
  ds.markers={mapId="ROUTE_34",rows={
    {kind="hidden",x=0,y=0},{kind="hidden",x=34,y=34},
    {kind="hidden",x=35,y=17},{kind="hidden",x=17,y=16,taken=true},
    {kind="item",x=16,y=17}
  }}
  assert(ds:dowsingReached(17,17,0,0,1))
  assert(not ds:dowsingReached(17,17,0,0,.99))
  local signals=ds:radarSignals()
  assert(#signals==2 and signals[1].dx==-17 and signals[2].dy==17)
  ds.world.map.id="OTHER"
  assert(#ds:radarSignals()==0)
end
-- PP choices must survive a refresh but never follow a different party
-- member or move. Input can arrive before the next snapshot.
do
  local record={moves={33},pp={["33"]=48},ppUps={["33"]=3},hp=0}
  local native={player={party={record}}}
  local ds=adapter(true,native)
  ds.game.player=native.player
  ds.number=function(_,kind) return kind=="item" and 38 or 33 end
  ds.inventory={medicine=function() return {pp=10,all=true} end}
  ds.data.moves={}
  local function snapshot(pp)
    return {prompt="menu",party={{native=record,moves={{id="TACKLE",pp=pp,maxPp=56,ppUps=3}}}}}
  end
  local item={id="ETHER",needsMove=true}
  ds.panel=ds:partyPanel(item)
  local back=ds.panel
  ds:syncPanel(snapshot(48))
  assert(ds:medicineTargets(native)[1]=="+8 PP")
  local panel=ds:movePanel(item,1,back)
  ds.panel=panel
  local same=snapshot(48)
  ds:syncPanel(same)
  assert(ds.panel==panel and same.ppRows==panel.items and panel.items[1].gain==8)
  assert(ds:pressPanel("a")=="item")
  record.pp["33"]=56
  assert(not ds:pressPanel("a") and ds.panel==back)
  ds.panel=panel
  ds:syncPanel(snapshot(56))
  assert(ds.panel~=panel and not ds.panel.items[1].enabled and ds.panel.items[1].gain==0)
  record.pp["33"]=48
  record.moves[1]=59
  ds.panel=panel
  assert(not ds:pressPanel("a") and ds.panel==back)
  record.moves[1]=33
  native.player.party[1]={}
  ds.panel=panel
  assert(not ds:pressPanel("a") and ds.panel==back)
  ds.panel=panel
  local swapped=snapshot(48)
  swapped.party[1].native=native.player.party[1]
  ds:syncPanel(swapped)
  assert(ds.panel==back)
end
-- A PP chooser carries a mon with stats, like a level-up screen. Give
-- it its own screen identity and keep the original move slot numbers.
do
  local ds=adapter(true)
  ds.save.party[1]={stats={},moves={{id="LEER",pp=30,maxPp=30},{id="EMBER",pp=1,maxPp=25}}}
  ds.data.moves={LEER={name="Leer"},EMBER={name="Ember"}}
  local pp=ds:movePanel({id="ETHER",name="Ether"},1,{})
  ds.save.party[2]={isEgg=true,moves={}}
  ds.panel=ds:partyPanel({id="ETHER",needsMove=true})
  ds.panel.index=2
  ds:pressPanel("a")
  assert(ds.panel.kind=="party" and ds.panel.notice=="EGG")
  local party = dofile("mod/kanto_gear/ui/pages/party.lua")
  ds:refusePanel("Embargo keeps it from being used")
  assert(ds.panel.notice=="EMBARGO")
  assert(ds:movePanelCursor("left", party.direction) and ds.panel.index==1 and not ds.panel.notice)
  ds:refusePanel("stale battle context")
  assert(ds.panel.notice=="NOT NOW")
  ds.panel=ds:bagPanel({items={{id="BALL",count=2}}})
  ds:refusePanel("the wild Pokemon is behind a substitute")
  assert(ds.panel.title=="SUBSTITUTE")
  ds:movePanelCursor("up")
  assert(ds.panel.index==2 and ds.panel.title=="BAG" and not ds.panel.notice)
  ds.panel=pp
  assert(pp.screenId and pp.itemName=="Ether" and not pp.items[1].enabled and pp.items[2].enabled)
  assert(not ds:pressPanel("a"))
  assert(pp.message=="NO EFFECT")
  ds:movePanelCursor("down")
  assert(pp.index==2 and not pp.message)
  local kind,intent=ds:pressPanel("a")
  assert(kind=="item" and intent.slot==1 and intent.move==2 and intent.item=="ETHER")
end

-- Swipes in a DS battle belong to its bag regardless of which field
-- app was active. A recent-item card leaves three rows per page.
do
  local ds=adapter(true)
  local items={{id="POTION"}}
  for i=2,9 do items[i]={id="BALL"..i} end
  local panel=ds:bagPanel({items=items})
  ds.panel=panel
  local recent
  local session={battle={},game={save={}},page="LOCAL"}
  local display={ds=ds,recentItem={available=function() return recent end}}
  local theme={style="hgss",hgssScale=1.5,hgss={battleBagOffsetY=8}}
  dofile("mod/kanto_gear/ui/base/bag.lua")(theme.hgss,{},{})
  local _,swipe=dofile("mod/kanto_gear/runtime/gestures.lua")(theme,nil,nil,
    function() return "menu" end,nil,display,nil,nil,nil,nil,session)
  local list={x=80,y=100}
  swipe(-40,{x=80,y=37})
  swipe(-40,{x=1,y=90})
  assert(panel.index==1 and not session.dirty)
  swipe(-40,list)
  assert(panel.index==5 and session.dirty)
  swipe(40,{x=80,y=10})
  assert(panel.index==5)
  swipe(40,list)
  assert(panel.index==1)
  recent="REPEL"
  swipe(-40,list)
  assert(panel.index==5)
  swipe(40,list)
  recent="POTION"
  session.page="STORE"
  swipe(-40,list)
  assert(panel.index==4)
  theme.style="classic"
  swipe(-40,list)
  assert(panel.index==8)
end
do
  local ds = adapter(true, {})
  ds.save.party[1].isEgg = true
  assert(not ds:toolUnlocked({ move = "CUT" }))
  local h, r = "src.core.game4.field.Headbutt", "src.core.game4.field.RockSmash"
  local oldH, oldR = package.loaded[h], package.loaded[r]
  local slots = {}
  for i = 1, 6 do slots[i] = { species = i, minLevel = i, maxLevel = i + 1 } end
  package.loaded[h] = {
    table = function() return { secret = 1, coords = { {x=1}, {x=2} },
      common = slots, rare = slots, secretSlots = slots } end,
    treeType = function(_, id, x)
      if x == 2 then return "secret" end
      return id == 1 and "rare" or "common"
    end,
  }
  package.loaded[r] = { encounterTable = function()
    return { rate = 30, slots = { slots[1], slots[2] } }
  end }
  ds.mod.world = {}
  ds.ids = { mapNumber = tonumber }
  ds.maps = { [38] = { land = 1 } }
  ds.records = { name = function(_, _, species) return tostring(species) end }
  ds.game.world = { allObjects = function() return { { sprite = 85 } } end }
  ds.game.player.trainerId = 1
  local pools = ds:encounters("38")
  assert(#pools == 3 and pools[1].method == "RARE TREE" and pools[2].method == "SECRET TREE")
  assert(pools[1].weights[3] == 80 and pools[1].slots[6].max == 7)
  assert(pools[3].method == "ROCK SMASH" and pools[3].weights[1] == 80)
  ds.game.player.trainerId = 2
  ds.game.world.allObjects = function() return { { sprite = 86 } } end
  pools = ds:encounters("38")
  assert(#pools == 2 and pools[1].method == "HEADBUTT")
  package.loaded[h], package.loaded[r] = oldH, oldR
end
-- Active regional radio replaces four grass slots. Roamers take half
-- the live land and surf rolls, without changing the permanent catalogue.
do
  local W,S,R="src.core.game4.battle.Wild","src.core.game4.field.Swarm","src.core.game4.field.Roamer"
  local oldW,oldS,oldR=package.loaded[W],package.loaded[S],package.loaded[R]
  local bank={
    u8=function(n) return n>=100 and (n%2==0 and 22 or 12) or n end,
    u16=function(n)
      if n>=102 then return 7 end
      if n==92 or n==94 then return 2 end
      if n==96 or n==98 then return 3 end
      return 1
    end}
  local song="hoenn"
  local ds=adapter(true,{})
  ds.wild={pool=function()return {} end,table=function()return bank end,radio=function()return song end}
  package.loaded[W]=ds.wild
  package.loaded[S]={table=function(_,_,_,b)return b end}
  package.loaded[R]={atMap=function(p,map)
    local found={}
    for _,r in pairs(p.roamers) do
      if r.active and r.map==map then found[#found+1]={record=r} end
    end
    return found
  end}
  ds.ids={mapNumber=tonumber}
  ds.maps={[38]={land=1}}
  ds.records={name=function(_,_,n)return tostring(n) end}
  local grass={["1"]=100}
  ds.mod.world={effectiveEncounters=function(_,_,terrain)
    return {chance=1,dist=terrain=="grass" and grass or {["7"]=100}}
  end}
  local p=ds.game.player
  p.map,p.roamers=38,{["0"]={active=true,map=38,species=243,level=40},
    ["1"]={active=true,map=38,species=244,level=40}}
  local live=ds:encounters("38")
  assert(ds:visitorMask()==3 and #live==5)
  assert(live[1].slots[2].species=="2" and live[1].weights[1]==60 and live[1].weights[3]==200)
  assert(live[1].slots[2].min==10 and live[1].slots[2].max==13)
  assert(live[4].slots[1].min==12 and live[4].slots[1].max==22 and live[4].weights[2]==200)
  assert(live[5].method=="ROAMING" and live[5].weights[3]==4 and live[5].slots[1].level==40)
  local base=ds:encounters("38",true)
  assert(#base==4 and #base[1].slots==1 and grass["1"]==100 and not grass["2"])
  song="sinnoh"
  local dex=ds:encounters("38",true,true)
  assert(#dex==4 and dex[1].slots[2].species=="3")
  song=nil
  p.roamers["0"].active=false
  assert(ds:visitorMask()==2 and ds:encounters("38")[5].weights[2]==2)
  p.roamers["1"].map=39
  assert(ds:visitorMask()==0 and #ds:encounters("38")==4)
  package.loaded[S].today=function(_,player) return 38+player.swarm.seed,0 end
  ds.wild.slots=function(_,_,_,dist) dist[8]=100; return 10 end
  p.swarm=nil
  local goals=ds:encounters("38",true,false,true)
  assert(p.swarm==nil and #goals==7 and goals[1].during==false and goals[4].swarm==nil)
  assert(goals[5].swarm==0 and goals[5].during and goals[5].slots[1].species=="8")
  p.swarm={on=true,seed=20}
  goals=ds:encounters("38",true,false,true)
  assert(ds:swarmIndex()==0 and goals[1].during and goals[5].during==false)
  p.swarm.on=false
  assert(ds:swarmIndex()==nil and #ds:encounters("38",true)==4)
  package.loaded[W],package.loaded[S],package.loaded[R]=oldW,oldS,oldR
end

-- A locked Alph hall is still a habitat. Querying the hall while on
-- another map must test that hall without moving the player.
do
  local module="src.core.game4.Unown"
  local old=package.loaded[module]
  local ds=adapter(true,{})
  ds.ids={mapNumber=tonumber}
  local p=ds.game.player
  p.map,p.flags=38,{}
  package.loaded[module]={stirs=function(state) return state.map~=315 or state.flags.solved end}
  ds.mod.world={effectiveEncounters=function(_,_,terrain)
    if terrain=="grass" then return {chance=1,dist={UNOWN=100}} end
  end}
  assert(#ds:encounters("315")==0 and #ds:encounters("315",true)==3)
  assert(#ds:encounters("38")==3 and p.map==38)
  p.flags.solved=true
  assert(#ds:encounters("315")==3 and p.map==38)
  package.loaded[module]=old
end

-- A contest has its own descending thresholds. The ordinary park must
-- stay in the habitat catalogue, without leaking into the live contest.
do
  local module="src.core.game4.field.BugContest"
  local old=package.loaded[module]
  local id="NATIONAL_PARK_BUG_CATCHING_CONTEST"
  local ds=adapter(true,{})
  ds.mod.world={}
  ds.records={name=function(_,_,n) return tostring(n) end}
  ds.ids={mapNumber=function(name) return name==id and 487 or 96 end}
  local p=ds.game.player
  p.map,p.nationalDex,p.contest=487,true,{day=4,national=true,balls=20,caught={species=10,level=13}}
  package.loaded[module]={
    active=function(player) return player.contest~=nil end,
    encounters=function(_,state)
      return {{species=state.day or 10,rate=80,low=7,high=18},{species=13,rate=0,low=8,high=15}}
    end}
  local pools=ds:encounters(id)
  ds.mod.world.clock=function() return {weekday=6} end
  assert(ds:contestDay()==4 and pools[1].contestDay==4)
  assert(#pools==1 and pools[1].method=="CONTEST" and pools[1].slots[1].species=="4")
  assert(pools[1].weights[1]==20 and pools[1].weights[2]==100)
  assert(#ds:encounters("NATIONAL_PARK")==0)
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(ds,function() end)
  ds.usable={POTION=true}
  ds.save.inventory.OLD_ROD=1
  assert(ds:contestActive() and #ds:itemActions("POTION")==0 and not ds:useItem("POTION"))
  assert(not ds:toolUnlocked({item="OLD_ROD"}))
  ds.origin={x=0,y=0}
  ds:repelBefore({encounters="repel"},{x=1,y=1})
  ds.game.battle={contest={}}
  local snap=ds:prepareBattle({prompt="menu"})
  assert(snap.sportBalls==20 and snap.contestCatch.level==13)
  assert(not ds:openPanel("item",snap))
  p.contest=nil
  assert(not ds:contestActive() and ds:toolUnlocked({item="OLD_ROD"}))
  assert(#ds:encounters(id)==0 and #ds:encounters(id,true)==3)
  local days=ds:encounters(id,true)
  assert(days[1].contestDay==2 and days[2].contestDay==4 and days[3].contestDay==6)
  assert(ds:contestDay()==6)
  p.flags={["2727"]=true}
  assert(ds:contestDay()==nil)
  p.flags={}
  ds.mod.world.clock=function() return {weekday=5} end
  assert(ds:contestDay()==nil)
  p.nationalDex=false
  assert(#ds:encounters(id,true)==1 and ds:encounters(id,true)[1].contestDay==0)
  package.loaded[module]=old
end

-- Special Ball commands have no ordinary BattleAPI bag entry.
do
  local saved,hook,room,reads={},false,true,0
  local function mock(name,api)
    saved[name]={package.loaded[name]}
    package.loaded[name]=api
  end
  mock("src.mods.Runtime",{wantsHook=function(key) assert(key=="catch.rate") return hook end})
  mock("src.core.game4.battle.Roster",{hasSpace=function() return room end})
  mock("src.core.game4.safari.Zone",{ball=5})
  mock("src.core.game4.field.BugContest",{ball=499})
  mock("src.core.game4.battle.Capture",{chance=function(b,id)
    reads=reads+1
    assert(id==(b.safari and 5 or 499))
    return b.foe.rate
  end})
  local b={safari={},foe={rate=50.3}}
  local ds=adapter(true,b)
  ds.game.battle,ds.game.player.safari=b,{balls=30}
  local function view(show,prompt)
    return ds:prepareBattle({prompt=prompt or "menu"},{catch_odds=show}).ballChance
  end
  assert(view(true)==50.3 and not view(false) and not view(true,"locked"))
  hook=true
  assert(not view(true))
  hook,room=false,false
  assert(not view(true))
  room=true
  ds.game.player.safari.balls=0
  assert(not view(true) and reads==1)
  b.safari,b.contest,ds.game.player.contest=nil,true,{balls=20}
  b.foe.rate=100
  assert(view(true)==100 and not view(false) and reads==2)
  for name,old in pairs(saved) do package.loaded[name]=old[1] end
end

-- Native Safari uses positions Ball/Bait/Run/Mud. Gear lays them
-- out Ball/Bait/Mud/Run and keeps the original BattleAPI revision.
do
  local b={safari={},phase="choose",menu="field"}
  local ds=adapter(true,b)
  ds.game.battle,ds.game.player.safari=b,{balls=30}
  local snapshot=ds:prepareBattle({prompt="menu",revision=7})
  assert(snapshot.prompt=="safari" and snapshot.safariBalls==30 and ds:battlePrompt()=="safari")
  local choice
  ds.mod.battle.submit=function(_,cmd)
    assert(cmd.kind=="menu" and cmd.id==8 and cmd.revision==7)
    choice=cmd.choice
    return true
  end
  for i,name in ipairs({"fight","item","party","run"}) do
    assert(ds:submitBattle({kind="safari",action=snapshot.safariActions[i],id=8,revision=7}))
    assert(choice==name)
  end
  assert(not ds:submitBattle({kind="menu",choice="fight"}))
  ds.game.player.safari.balls=0
  assert(not ds:submitBattle({kind="safari",action="ball"}))
  b.phase="done"
  assert(not ds:submitBattle({kind="safari",action="run"}))
end

-- Each area shares a map ID. Preview the current one locally and keep
-- all configured areas for habitat lookups, including a friend's layout.
do
  local module="src.core.game4.safari.Zone"
  local old=package.loaded[module]
  local ds=adapter(true,{})
  local places={{area=2},{area=5}}
  package.loaded[module]={map=357,places=function() return places,false end,
    index=function(x) return x end,
    encounters=function(_,state,place,how,period,own)
      assert(state==ds.game.player.safari and not own)
      return {{species=place.area,level=10+period},{species=how+1,level=20}}
    end}
  ds.game.player.map,ds.game.player.x,ds.game.player.safari=357,0,{}
  ds.game.cart={member=function(_,_,area) return string.char(0,area==2 and 0 or 1) end}
  ds.ids={mapNumber=tonumber}
  ds.records={name=function(_,_,n) return tostring(n) end}
  ds.mod.world={}
  local rows=ds:encounters("357")
  assert(ds:safariArea()==2 and #rows==3 and rows[3].slots[1].min==12)
  ds.game.player.x=1
  rows=ds:encounters("357")
  assert(ds:safariArea()==5 and #rows==15 and rows[15].method=="SUPER")
  assert(rows[1].weights[1]==50 and rows[15].slots[1].species=="5")
  assert(#ds:encounters("357",true)==18 and rows[1].safariArea==5)
  ds.ids.map=tostring
  package.loaded[module].strength=function(_,_,place,own)
    assert(not own)
    return {place.blocks or 0,0,0,0}
  end
  ds:refreshSafari(ds.game.player)
  assert(ds.safariMap=="357" and ds.safariRevision==1)
  places[1].blocks=2
  ds:refreshSafari(ds.game.player)
  ds:refreshSafari(ds.game.player)
  assert(ds.safariRevision==2)
  places[1],places[2]=places[2],places[1]
  ds:refreshSafari(ds.game.player)
  assert(ds.safariRevision==3)
  ds.game.player.safari=nil
  ds:refreshSafari(ds.game.player)
  assert(ds.safariRevision==4 and not ds.safariKey)
  package.loaded[module]=old
  for h,period in pairs({[3]="NITE",[4]="MORN",[9]="MORN",[10]="DAY",[19]="DAY",[20]="NITE"}) do
    ds.world={hour=function() return h end}
    assert(ds:encounterPeriod()==period)
  end
end
-- A second command is allowed only on the same live battle and Teleport slot.
do
  local native={ally={},foe={}}
  local ds,commands=adapter(true,native)
  ds.game.battle=native
  ds.game.input={isDown=function() return false end}
  ds.preferTeleport=function() return true end
  local disp={ds=ds,sourceGame=ds.game,walk={trip={encounters="flee"}},
    walkField={steering=function() return false end},noticeShadeActive=function() return false end,
    explorer={mapFull=true},Moments={legendary=function() return false end},
    ShinyHunt={active=function() end},shinyHunt={}}
  local move={id="TELEPORT",slot=2,pp=1}
  local b={revision=1,kind="wild",prompt="menu",catchable=true,
    enemy={species="PIDGEY",shiny=false},moves={move}}
  local session={battle=b,active=true,page="LOCAL",intentId=0}
  ds.mod.battle.snapshot=function() return b end
  ds.mod.battle.submit=function(_,cmd)
    commands[#commands+1]=cmd.choice or cmd.slot
    return true
  end
  assert(loadfile("mod/kanto_gear/runtime/journey_encounters.lua"))()(disp,{},session,ds.mod,function() return true end)
  local function encounter()
    disp.walkField.startEncounter({kind="wild"})
    b.revision,b.prompt=b.revision+1,"menu"
    disp.stepEncounter(ds.game)
    disp.stepEncounter(ds.game)
    b.revision,b.prompt=b.revision+1,"moves"
  end
  encounter()
  disp.stepEncounter(ds.game)
  disp.stepEncounter(ds.game)
  assert(#commands==2 and commands[1]=="fight" and commands[2]==2)
  encounter()
  move.disabled=true
  disp.stepEncounter(ds.game)
  assert(#commands==3)
  move.disabled=nil
  encounter()
  ds.game.battle={ally={},foe={}}
  disp.stepEncounter(ds.game)
  assert(#commands==4)
  move.pp=0
  encounter()
  assert(#commands==5 and commands[5]=="run")
  b.enemy.shiny=true
  encounter()
  assert(#commands==5)
end
do
  local page = dofile("mod/kanto_gear/ui/pages/trainer.lua")
  local front = { [4] = { "Score", 0, 0, "9876543" }, [5] = { "Time" },
    [6] = { "Start", 0, 0, "Feb. 28, 2024" } }
  local back = { { "Debut", 0, 0, "Mar. 19, 2025" }, { nil, 0, 0, "18:47" },
    { "Linked", 0, 0, "1189" }, { "Battles", 0, 0, "212" },
    { "W", 0, 0, "305" }, { "L" }, { "Trades", 0, 0, "674" } }
  local rows = page.johtoRecords(front, back)
  assert(#rows == 7 and rows[1].value == "9876543" and rows[2].value == "Feb. 28, 2024")
  assert(rows[3].value == "Mar. 19, 2025" and rows[4].label == "Time" and rows[4].value == "18:47")
  assert(rows[5].value == "1189" and rows[6].value == "212 W / 305 L" and rows[7].value == "674")
  local model = { name = "Test", region = "JOHTO", badgeOwned = {}, stars = 4,
    idText = "ID 00007", money = "100", time = "124:37", pokedex = "493", badgeText = "16/16" }
  local key = page.key(model)
  model.stars = 5
  assert(page.key(model) ~= key)
end
do
  -- Game4 keeps the same display and save wrapper when Continue changes slots.
  local function noop() end
  local events, theme = {}, { style = "hgss" }
  local mod = { events = { on = function(_, event, callback) events[event] = callback end } }
  local session = { game = { save = {} }, page = "STORE", touchDown = {}, partyActionSlot = 1 }
  local home = { storeConfirm = "steps", storeConfirmKind = "remove", page = 2 }
  local display = {
    ds = { four = true, refresh = noop }, explorer = {}, home = home, motion = {},
    endJourney = noop, closeDeviceApp = noop, closeDexResearch = noop,
    LevelUp = { new = function() return { scan = noop } end }, notes = { bind = noop },
    bindShinyHunt = noop, recentItem = { bind = noop }, resetAchievements = noop,
    pokedex = {}, loadHome = noop,
  }
  dofile("mod/kanto_gear/runtime/options_events.lua")({}, nil, theme, nil, nil, display,
    {}, noop, nil, mod, nil, noop, nil, session)
  events["save.loaded"]()
  assert(session.page == "HOME" and home.page == 1 and not home.storeConfirm and not home.storeConfirmKind)
  assert(not session.touchDown and not session.partyActionSlot)
  session.page = "STEPS"
  events["save.loaded"]()
  assert(session.page == "HOME")
  theme.style = "classic"
  session.trainerStepsOpen = true
  events["save.created"]()
  assert(session.page == "MAP" and not session.trainerStepsOpen)
end
-- The native DS keyboard uses one shared grid for rendering and input.
do
  local page = assert(loadfile("mod/kanto_gear/ui/pages/naming.lua"))()
  local function board(lower)
    local grid = {}
    for i, line in ipairs({"ABCDEFGHIJ ,.", "KLMNOPQRST '-", "UVWXYZ       ", " ", "0123456789"}) do
      grid[i] = {}
      for char in line:gmatch(".") do table.insert(grid[i],lower and char:lower() or char) end
    end
    return grid
  end
  for i=1,2 do
    for _, layout in ipairs({"qwerty", "qwertz"}) do
      local grid = page.heartGoldGrid(board(i==2),i,layout)
      local y = layout=="qwerty"
      local letters = table.concat(grid[1])..table.concat(grid[2])..table.concat(grid[3])
      local expected = (y and "QWERTYUIOP" or "QWERTZUIOP").." ,.ASDFGHJKL  '-"
        ..(y and "ZXCVBNM" or "YXCVBNM").."      "
      assert(letters==(i==2 and expected:lower() or expected))
      assert(table.concat(grid[5])=="0123456789")
    end
  end
  local grid = board()
  grid[3][7]="!"
  assert(page.heartGoldGrid(grid,1,"qwerty")[1][1]=="A" and grid[3][7]=="!")
  assert(page.heartGoldGrid(board(),3,"qwerty")[1][1]=="A")
end

-- A touch can span multiple party polls. A replacement with identical
-- species and item still invalidates an open slot action.
do
  local ds = adapter(true)
  local a, b = {species=19,item=239}, {species=19,item=239}
  local party = {a,b}
  local calls = 0
  ds.refreshParty = function(_, player)
    assert(player == ds.game.player)
    calls = calls + 1
  end
  assert(not ds:partyRevision())
  ds.game.adopted, ds.game.player.party = true, party
  local initial = ds:partyRevision()
  a.hp = 5
  assert(ds:partyRevision()==initial and calls==1)
  party[1],party[2] = b,a
  local swapped = ds:partyRevision()
  assert(swapped~=initial)
  a.item = nil
  local taken = ds:partyRevision()
  assert(taken~=swapped)
  party[2] = {species=19}
  local replaced = ds:partyRevision()
  assert(replaced~=taken)
  party[2].egg = true
  local egg = ds:partyRevision()
  assert(egg~=replaced)
  party[2] = nil
  local shorter = ds:partyRevision()
  assert(shorter~=egg)
  ds.game.player = {party={b}}
  assert(ds:partyRevision()~=shorter and calls==7)
  b.moves = {33,39,45,57}
  local first = ds:partyRevision()
  b.pp = {["33"]=3}
  assert(ds:partyRevision()==first and calls==8)
  for slot=1,4 do
    b.moves[slot] = slot
    local changed = ds:partyRevision()
    assert(changed~=first)
    first = changed
  end
  b.moves = nil
  assert(ds:partyRevision()~=first and calls==13)
end

-- HeartGold healing commands are slot-based. Preserve both selected
-- records across every ordering, including identical-looking teammates.
do
  local ds=adapter(true)
  local donor,recipient,twin={hp=44},{hp=1},{hp=1}
  local party={donor,recipient,twin}
  ds.game.player.party,ds.game.adopted=party,true
  local move="milk_drink"
  ds.mod.world={party=function() return {} end,availableFieldActions=function()
    local source={hp=44,cost=8,targets={}}
    for slot,member in ipairs(party) do
      if member==donor then source.slot=slot
      else table.insert(source.targets,{slot=slot,hp=member.hp,maxHp=41}) end
    end
    return {{id=move,sources={source}}}
  end}
  local action=ds:healingAction(move)
  local source=action.sources[1]
  local target=source.targets[1]
  for a=1,3 do
    for b=1,3 do
      if a~=b then
        party[a],party[b],party[6-a-b]=donor,recipient,twin
        local slots=ds:healingSlots(action,source,target)
        assert(slots.sourceSlot==a and slots.targetSlot==b)
      end
    end
  end
  party[1],party[2],party[3]=donor,recipient,twin
  move="softboiled"
  assert(not ds:healingSlots(action,source,target))
  move=action.id
  recipient.hp=3
  assert(not ds:healingSlots(action,source,target))
  recipient.hp=1
  party[2]={hp=1}
  assert(not ds:healingSlots(action,source,target))
  ds.game.adopted=false
  assert(not ds:healingAction(move))
end

-- Dig can change exits without changing the route name. Teleport uses
-- the saved Center's outdoor landing, including the default spawn.
do
  local spawn,rope="src.core.game4.field.Spawns","src.core.game4.field.Rope"
  local oldSpawn,oldRope=package.loaded[spawn],package.loaded[rope]
  local p={map=99,spawn=6,ropeExit={map=38,x=367,z=417}}
  local ds=setmetatable({four=true,game={player=p}},DS)
  package.loaded[spawn]={{land={map=60,x=695,z=397}},[6]={land={map=76,x=352,z=369}}}
  package.loaded[rope]={allowed=function(player) return player.ropeExit~=nil end,
    target=function(_,player) return player.ropeExit end}
  local key,map=ds:fieldReturn("dig")
  assert(map==38 and key=="99:38:367:417")
  p.ropeExit.x=368
  assert(ds:fieldReturn("dig")~=key)
  p.ropeExit=nil
  assert(not ds:fieldReturn("dig"))
  p.map=38
  assert(ds:fieldReturn("teleport")=="38:76:352:369")
  p.spawn=nil
  assert(ds:fieldReturn("teleport")=="38:60:695:397")
  ds.four=false
  assert(not ds:fieldReturn("teleport"))
  package.loaded[spawn],package.loaded[rope]=oldSpawn,oldRope
end
-- Info uses different buttons than the battle menu behind it. The same
-- visible foe slot may change occupants while a touch is held.
do
  local native={foes={{},{}}}
  local runtime={ds=adapter(true,native),enemyInfo=function() return {profileAvailable=true} end}
  local battle={double=true,battlers={{id=1,side="enemy"},{id=3,side="enemy"}}}
  local session={battle=battle}
  local theme={style="hgss",hgssScale=1,hgss={}}
  dofile("mod/kanto_gear/ui/base/enemy.lua")(theme.hgss)
  local install=dofile("mod/kanto_gear/runtime/battle_touch.lua")
  local tap=install(20,theme,function() return true end,nil,nil,nil,nil,nil,nil,nil,
    function() return "info" end,runtime,nil,nil,nil,nil,nil,session)
  local key,slot,foe=runtime.dsCommandAt(100,60)
  assert(key=="enemyInfo" and slot==1 and foe==native.foes[1])
  native.foes[1]={}
  assert(select(3,runtime.dsCommandAt(100,60))~=foe)
  assert(select(2,runtime.dsCommandAt(100,120))==nil)
  battle.battlers[2].absent=true
  assert(select(2,runtime.dsCommandAt(100,165))==nil)
  battle.battlers[2].absent=false
  tap(100,165)
  assert(runtime.enemyInfoSelection==3)
  local _,action,second=runtime.dsCommandAt(52,180)
  assert(action=="weak" and second==native.foes[2])
  assert(select(2,runtime.dsCommandAt(190,180))=="resist")
  tap(52,180)
  assert(session.battleInfoDetail=="weak" and select(2,runtime.dsCommandAt(14,12))=="back")
  theme.style="classic"
  session.battleInfoDetail=nil
  assert(select(2,runtime.dsCommandAt(30,60))=="profile")
  runtime.enemyInfoSelection=nil
  tap(45,50)
  assert(runtime.enemyInfoSelection==1)
end

do
  local native = { ally = {}, menu = "moves" }
  local runtime = { ds = adapter(true, native) }
  local battle = { prompt = "moves", moves = { { id = "SURF" }, { id = "SWIFT" } } }
  local theme = { style = "hgss", hgssScale = 1 }
  local details = true
  local install = assert(loadfile("mod/kanto_gear/runtime/battle_touch.lua"))()
  install(20, theme, function() return details end, nil, nil, function() return false end,
    nil, nil, nil, nil, function() return "gear" end, runtime,
    nil, nil, nil, nil, nil, { battle = battle })
  local action, move, actor = runtime.dsCommandAt(107, 45)
  assert(action == "info:1" and move == "SURF" and actor == native.ally)
  assert(runtime.dsCommandAt(95, 45) == "move:1")
  assert(runtime.dsCommandAt(124, 45) == "move:2")
  details = false
  assert(runtime.dsCommandAt(107, 45) == "move:1")
  local first, second = {}, {}
  runtime.ds.game.player.party = { first, second }
  runtime.ds.panel = { kind="party", battleOrder={2,1} }
  battle.party = { first, second }
  -- Gear cards start at y=32 on the 1.5x surface. The compact layout
  -- starts at logical y=23 and must not clip the first Gear row.
  local ui={partyPage=dofile("mod/kanto_gear/ui/pages/party.lua")}
  theme.hgss,theme.hgssScale={},1.5
  dofile("mod/kanto_gear/ui/base/party.lua")(theme.hgss,ui,{})
  dofile("mod/kanto_gear/ui/skins/party.lua")(theme.hgss,ui,{})
  dofile("mod/kanto_gear/ui/skins/menus.lua")(theme.hgss,ui,{hex=tostring})
  local partyPanel=runtime.ds.panel
  runtime.ds.panel={kind="bag",items={}}
  theme.hgss.battleBagOffsetY=8
  local function header(x,y)
    local _,key=runtime.dsCommandAt(x/1.5,y/1.5)
    return key
  end
  assert(header(16,16)==nil and header(16,40)==nil)
  assert(header(16,54)=="back" and header(26,54)=="back" and header(32,54)==nil)
  assert(header(70,54)=="left" and header(175,54)=="right")
  runtime.ds.panel=partyPanel
  assert(header(16,16)=="back")
  assert(select(3,runtime.dsCommandAt(100,22))==first)
  assert(select(2,runtime.dsCommandAt(100,21))==nil)
  local source={slot=1,targets={{slot=2},{slot=3}}}
  local session={fieldChoice={kind="soft_target",action={},source=source}}
  local used
  runtime.PartyPage=ui.partyPage
  local tap=dofile("mod/kanto_gear/runtime/field_touch.lua")(20,theme,nil,nil,runtime,nil,nil,
    session,function(_,opts) used=opts end)
  tap(84,40,{x=77,y=40})
  assert(not used and session.fieldChoice)
  tap(32,22,{x=32,y=22})
  assert(used.targetSlot==2 and not session.fieldChoice)
  session.fieldChoice={kind="fish",action={rods={{id="OLD_ROD"},{id="GOOD_ROD"}}}}
  used=nil
  tap(40,66,{x=40,y=61})
  assert(not used and session.fieldChoice)
  tap(40,66,{x=40,y=68})
  assert(used.rod=="GOOD_ROD" and not session.fieldChoice)
  theme.style="classic"
  assert(select(2,runtime.dsCommandAt(100,22))==nil)
  assert(select(2,runtime.dsCommandAt(100,23))==2)
  theme.style="hgss"
  local panel, slot, recipient = runtime.dsCommandAt(77, 45)
  assert(panel == runtime.ds.panel and slot == 1 and recipient == second)
  local _, other, partner = runtime.dsCommandAt(83, 45)
  assert(other == 2 and partner == first)
  runtime.ds.panel.itemUse=true
  battle.itemTargets={5,"EMBARGO"}
  assert(select(4,runtime.dsCommandAt(77,45))=="EMBARGO")
  assert(select(4,runtime.dsCommandAt(83,45))==5)
  runtime.ds.four = false
  assert(not runtime.dsCommandAt(107, 45))
end
do
  local methods = {}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(methods, function() end)
  local Recent = dofile("mod/kanto_gear/core/recent_item.lua")
  local r = Recent.new({get=function() end, set=function() end})
  local p = { count=3 }
  local bag = {player=p,chosen=79}
  local game = {player=p,menu={panel=bag}}
  local save = {inventory={REPEL=3}}
  local ds = {game=game,number=function() return 79 end,
    inventory={count=function(player) return player.count end},
    refreshBag=function() save.inventory.REPEL=p.count end}
  r:bind(save)
  local function use()
    r:watch(save,"REPEL",methods.bagUseCounter(ds,"REPEL"))
  end
  use()
  assert(not r:poll(save) and r.pending)
  bag.chosen=nil
  assert(not r:poll(save) and not r.pending)
  p.count=2 -- discarded after refusal
  assert(not r:poll(save) and not r.id)
  game.menu,bag.panel=bag,"image"
  bag.party={}
  use()
  assert(not r:poll(save) and r.pending)
  bag.party=nil
  p.count=1 -- consumed as the target picker closes
  assert(r:poll(save) and r.id=="REPEL" and save.inventory.REPEL==1)
  use()
  game.player={count=0}
  assert(not r:poll(save) and not r.pending)
end
do
  local methods, hook = {}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(methods, function() end)
  local game = {player={},save={inventory={BICYCLE=1,OLD_ROD=1,DOWSING_MCHN=1}}}
  local ds = setmetatable({game=game,four=true}, {__index=methods})
  local recent = dofile("mod/kanto_gear/core/recent_item.lua").new({get=function() end,set=function() end})
  recent:bind(game.save)
  local runtime = {ds=ds,sourceGame=game,recentItem=recent}
  local mod = {hooks={wrap=function(_,name,fn) assert(name=="item.use"); hook=fn end}}
  dofile("mod/kanto_gear/runtime/native_input.lua")(nil,nil,nil,nil,nil,nil,
    nil,nil,runtime,nil,nil,{},mod,nil,{game=game})
  local function refused() return true end -- registered button handled, no effect
  assert(hook(refused,game,nil,"BICYCLE") and not recent.id)
  hook(function() game.player.travel="bike" end,game,nil,"BICYCLE")
  assert(recent.id=="BICYCLE" and not recent.pending)
  hook(refused,game,nil,"OLD_ROD")
  assert(recent.id=="BICYCLE")
  hook(function() game.fishing={} end,game,nil,"OLD_ROD")
  assert(recent.id=="OLD_ROD")
  hook(function() game.dowsing={} end,game,nil,"DOWSING_MCHN")
  assert(recent.id=="DOWSING_MCHN")
  hook(function() game.player={} end,game,nil,"BICYCLE")
  assert(recent.id=="DOWSING_MCHN")
end
print("Kanto Gear DS adapter: OK")
