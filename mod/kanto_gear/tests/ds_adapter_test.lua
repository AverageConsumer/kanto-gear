local DS = assert(loadfile("mod/kanto_gear/adapters/ds/init.lua"))()
for _, name in ipairs({ "battle", "stamps", "gear", "calendar" }) do
  assert(loadfile("mod/kanto_gear/adapters/ds/" .. name .. ".lua"))()(DS)
end
-- Unova's visited zones can be absent from the current town map after reload.
do
  local encounters=assert(loadfile("mod/kanto_gear/runtime/encounters.lua"))()
  local ds={generation=5,mapName=function(_,id)
    if id=="ZONE_155" then return "Pinwheel Forest" end
  end}
  local locations={}
  local session={game={data={field={townMap={locations=locations}}}}}
  local _,name=encounters(nil,nil,{isGen2=function() return false end},{ds=ds},
    function(text) return text end,session)
  assert(name("ZONE_155")=="Pinwheel Forest")
  assert(name("ZONE_999")=="ZONE_999")
  locations.ZONE_155={name="Custom Forest"}
  assert(name("ZONE_155")=="Custom Forest")
end
-- Route 10 scenery keeps its own seasonal bank and skips only missing houses.
do
  local function prop(id)
    if id==5 then error("Unknown Black building") end
    return id
  end
  local scene={banks={[57]=prop},season=4,blocks={}}
  function scene:block(i,z,p)
    if self.blocks[i] then return self.blocks[i] end
    local lookup=self.banks[57]
    self.blocks[i]={lookup(69),lookup(p.id),lookup(6)}
    return self.blocks[i]
  end
  local field={view=function() return scene end}
  local ds=setmetatable({game={field=field}},{__index=DS})
  ds:guardRouteTen()
  local z={id=355,area=54}
  local s=field:view()
  local wrapped=s.block
  ds:guardRouteTen()
  assert(field:view().block==wrapped)
  assert(not pcall(s.block,s,253,z,{id=5}))
  assert(not pcall(s.block,s,254,{id=356,area=54},{id=5}))
  local row=s:block(254,z,{id=5})
  assert(row[1]==69 and row[2]==nil and row[3]==6 and row==scene.blocks[254])
  assert(scene.banks[57]==prop and not pcall(prop,5))
  scene.blocks={}
  scene.banks[57]=function() error("other error") end
  local ok,err=pcall(s.block,s,254,z,{id=5})
  assert(not ok and tostring(err):find("other error",1,true))
end
-- Unova uses the Badge Case cells, including the polish level, without
-- opening the native menu or modifying the player's card.
do
  local art,card="src.core.game5.menu.DexDetail","src.core.game5.CardData"
  local oldArt,oldCard=package.loaded[art],package.loaded[card]
  local player,cart={},{}
  local ds=setmetatable({generation=5,game={player=player,cart=cart}},{__index=DS})
  local loads,draws,depth,alpha=0,0,0
  package.loaded[card]={fade=function(p) assert(p==player) return {240} end}
  local palette
  package.loaded[art]={art=function(g)
    assert(g.cart==cart and g~=ds.game)
    loads=loads+1
    return {cell=function(path,tiles,cells,id,pal,x,y)
      assert(path=="a/0/4/0" and tiles==27 and cells==45)
      assert(x==0 and y==0 and depth==1)
      palette=pal
      draws=draws+1
      if id==7 then error("missing cell") end
    end}
  end}
  local function noop() end
  local G={push=function() depth=depth+1 end,pop=function() depth=depth-1 end,
    scale=noop,translate=noop,setColor=function(_,_,_,a) alpha=a end}
  local function paint(owned,shine) assert(ds:drawBadge(G,0,20,20,owned,shine)) end
  paint(false)
  assert(alpha<1 and loads==1)
  paint(true,ds:badgeShine()[1])
  assert(alpha==1 and loads==1 and palette==2)
  paint(true,96)
  assert(loads==2 and palette==3)
  paint(true,0)
  assert(loads==3 and palette==4)
  assert(not ds:drawBadge(G,7,0,0,true) and not ds:drawBadge(G,7,0,0,true))
  assert(loads==3 and draws==5 and depth==0 and not next(player))
  package.loaded[art],package.loaded[card]=oldArt,oldCard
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
  local host,gear={},{}
  local b={mode="commands",draw=function()end,press=function(_,key)host[#host+1]=key end}
  local ds=adapter(false,b)
  local function send(key)gear[#gear+1]=key end
  ds:splitBattle(true,send)
  assert(ds:openPanel("party",{prompt="menu"}) and b.showCursor)
  ds.panel={kind="party",back={kind="bag"}}
  b:press("down");b:press("a");b:press("b");b:press("start")
  assert(table.concat(gear,",")=="down,z,x" and #host==0)
  ds.submitting=true;b:press("a");ds.submitting=nil
  ds.panel.back.native=true;b:press("right");ds.panel.back.native=nil
  b.mode="message";b:press("a");b.mode="commands"
  ds:splitBattle(false);b:press("b")
  ds:splitBattle(true,send);ds.panel=nil;b:press("up")
  assert(table.concat(host,",")=="a,right,a,b,up" and #gear==3)
end

do
  local ds=adapter(false)
  local rows={
    {key="left",choiceGroup="trainer:157",done=true,x=31},
    {key="solo",choiceGroup="trainer:180"},
    {key="right",choiceGroup="trainer:157",done=true,x=32},
    {key="other"}
  }
  local entries=ds:trainerEntries(rows)
  assert(#entries==3 and entries[1]==rows[1] and entries[2]==rows[2] and entries[3]==rows[4])
  assert(#rows==4 and rows[3].key==entries[1].key and rows[3].x==32 and rows[1].x==31)
end

-- A trainer's victory flag is set after the battle, before the final
-- dialogue closes. Refresh once when control returns, even if stationary.
for _,four in ipairs({true,false}) do
  local ds=adapter(four)
  local phase,refreshes="battle",0
  ds.world={}
  function ds:player() return self.game.player end
  function ds:battleNative() if phase=="battle" then return {} end end
  ds.mod.world={}
  function ds.mod.world:isBusy() return phase~="idle",phase end
  function ds:refresh(all) assert(all); refreshes=refreshes+1 end
  ds:gameView()
  phase="dialog"
  ds.syncScreens()
  assert(not ds.fieldRevision and refreshes==0)
  phase="idle"
  ds.syncScreens()
  assert(ds.stale and ds.fieldRevision==1 and refreshes==1)
  ds.stale=nil
  phase="moving"
  ds.syncScreens()
  phase="idle"
  ds.syncScreens()
  assert(not ds.stale and ds.fieldRevision==1 and refreshes==1)
end

-- A mod's screen on the host's stack pauses the field and its menus, even
-- though the world itself reports nothing to wait for.
for _,four in ipairs({true,false}) do
  local ds=adapter(four)
  local screens={}
  ds.world={}
  ds.mod.world={isBusy=function() return false end}
  function ds:player() return self.game.player end
  function ds:battleNative() end
  function ds:refresh() end
  local states=ds:gameView().stack
  ds.syncScreens()
  assert(not ds:busy() and states:top()==ds.world)
  ds.game.stack={top=function() return screens[#screens] end}
  ds.syncScreens()
  assert(not ds:busy() and not ds:modScreen() and states:top()==ds.world)
  screens[1]={screenId="other_mod"}
  ds.syncScreens()
  assert(ds:modScreen()==screens[1] and ds:busy())
  assert(states:top()~=ds.world and not states:top().isTextBox)
  screens[1]=nil
  ds.syncScreens()
  assert(not ds:busy() and states:top()==ds.world)
end

-- Only a free switch can be declined by tapping the answer title.
do
  local battle={mode="ask",offered=true,picks={{label="SWITCH"},{label="KEEP BATTLING"}}}
  local ds=adapter(false,battle)
  local snap={prompt="party",canSwitch=true,party={{},{}}}
  ds:syncPanel(snap)
  assert(ds.panel.keepLabel=="KEEP BATTLING")
  battle.mode,battle.offered="party",nil
  ds:syncPanel(snap)
  assert(not ds.panel.keepLabel)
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

-- The next battle snapshot must not restart a slide which has already
-- captured the live bag or party, or its return to the command menu.
do
  local function noop() end
  local ds=adapter(false)
  local runtime={ds=ds,home={},explorer={},moveLearnScreen=noop}
  local session={battle={prompt="menu"}}
  dofile("mod/kanto_gear/runtime/motion.lua")({style="hgss"},nil,{isScreen=noop},noop,
    noop,runtime,nil,noop,noop,noop,nil,function() return "locked",ds.panel end,session)
  local root=runtime.motionKey()
  for kind,field in pairs({bag="itemIndex",party="partyIndex"}) do
    ds.panel={kind=kind,index=1}
    assert(runtime.battlePanel()==kind)
    local opened=runtime.motionKey()
    assert(opened~=root)
    session.battle[field]=1
    assert(runtime.motionKey()==opened)
    ds.panel.index=2
    assert(runtime.motionKey()~=opened)
    ds.panel=nil
    assert(runtime.motionKey()==root)
    session.battle[field]=nil
  end
end

-- Shiny Hunt observes both wild opponents once, including a late
-- snapshot and two identical species. A shiny ally is never a find.
for _,four in ipairs({true,false}) do
  local events,writes={},0
  local oldLove=love
  love={timer={getTime=function()return 1 end}}
  local ds=adapter(four)
  local hunt=dofile("mod/kanto_gear/features/shiny_hunt.lua")
  local runtime={ds=ds,ShinyHunt=hunt}
  local session={game={data={pokemon={}}}}
  local mod={events={on=function(_,name,fn) events[name]=fn end},
    log={info=function()end},save={set=function() writes=writes+1;return true end}}
  dofile("mod/kanto_gear/runtime/shiny_hunt.lua")(nil,nil,nil,function()end,
    {partyEgg=function()return false end},runtime,nil,nil,nil,mod,nil,session)
  local data=runtime.shinyHunt.data
  local target=hunt.setTarget(data,"WATCHOG","Watchog",1)
  local first={id=1,side="enemy",species="WATCHOG",shiny=false}
  local second={id=3,side="enemy",species="WATCHOG",shiny=true}
  local snap={kind="wild",double=true,enemy=first,battlers={
    {id=0,side="player",species="SNIVY",shiny=true},second,first},targets={3,1}}
  ds.battle=function() if four then return snap end end
  events["battle.started"]({kind="wild",double=true})
  runtime.shinyObserveSnapshot(snap)
  events["battle.started"]({kind="wild",double=true})
  runtime.shinyObserveSnapshot(snap)
  assert(data.encounters==2 and target.battles==2 and data.met==1 and writes==1)
  assert(target.found and target.found.count==2 and data.log[1].kind=="target")
  if not four then
    local rows=ds:targetRows(snap)
    assert(rows[1].shiny and not rows[2].shiny)
  end
  events["battle.ended"]({})
  events["battle.started"]({kind="trainer",double=true})
  runtime.shinyObserveSnapshot(snap)
  assert(data.encounters==2 and writes==1)
  love=oldLove
end

-- A mixed formation has no single move multiplier. Use the actual
-- picks (field order, including allies), never the party roster.
do
  local a,b,c={},{},{}
  local native={mode="moves",format=2,hero={},cursor=2,enemies={a,b},lanes={[a]=1,[b]=3}}
  local ds=adapter(false,native)
  ds.game.mode="battle"
  ds.game.input={wasPressed=function(_,key) return key=="a" end}
  ds.data.pokemon={A={types={"DARK"}},B={types={"FLYING"}},C={types={"FIRE"}}}
  ds.data.type_chart={matchups={{attacker="ICE",defender="FLYING",multiplier=20},
    {attacker="ICE",defender="FIRE",multiplier=5}}}
  ds.data.moves.ICE_BEAM={index=58}
  local v={format="triple",prompt="moves",battlers={{id=1,side="enemy",species="A"},
    {id=5,side="enemy",species="B"},{id=0,side="player",species="C"}},
    moves={{type="NORMAL",power=60},{id="ICE_BEAM",type="ICE",power=95}}}
  local function rows(hints,details)
    ds:prepareBattle(v,{type_hints=hints,enemy_details=details})
    return ds:targetRows(v,hints)
  end
  rows(true)
  assert(v.moves[1].effectiveness==10 and v.moves[2].effectiveness==nil)
  ds:observeUnovaMove()
  native.mode,native.picks,native.cursor="target",{b,a,c},1
  v.prompt,v.targets="target",{5,1,0}
  ds:observeUnovaMove()
  local picked=rows(true)
  assert(picked[1].effectiveness==20 and picked[2].effectiveness==10 and picked[3].effectiveness==5)
  assert(not ds:targetRows(v,false)[1].effectiveness)
  assert(not rows(false)[1].effectiveness)
  native.picks={b,a,c}
  assert(not rows(true)[1].effectiveness)
  native.move=function(_,id) return id end
  ds.unovaRules={multiplier=function(_,move,target) if move==58 and target==b then return 0 end end}
  assert(ds:submitBattle({kind="move",slot=2}))
  assert(rows(true,true)[1].effectiveness==0 and rows(true,false)[1].effectiveness==20)
  native.hero={}
  assert(not rows(true)[1].effectiveness)
end

-- The fourth command edits the previous order for later allies only.
do
  local native={mode="commands",canBack=true}
  local ds=adapter(false,native)
  local menu={prompt="menu",format="triple",active=4}
  assert(ds:prepareBattle(menu).backToFirst)
  native.canBack=false
  assert(not ds:prepareBattle(menu).backToFirst)
  native.canBack=true
  native.mode="moves"
  assert(not ds:prepareBattle(menu).backToFirst)
end

-- Rotation offers only the return direction after a turn. Never
-- reinterpret a stale rotation as Shift (both use native key 5).
do
  local a,b,c={},{},{}
  local native={mode="moves",script=true,hero=a,allies={a,b,c},
    lanes={[a]=1,[b]=2,[c]=3},canTurn={[2]=3,[3]=2}}
  local ds=adapter(false,native)
  local pressed,checked
  function native:tap(x,y,dual) assert(dual and y==172);pressed=x end
  ds.game.mode,ds.game.battle="battle",native
  function ds.game:checkBattle() checked=true end
  local v={prompt="moves",battlers={{id=0,name="A"},{id=2,name="B"},{id=4,name="C"}}}
  v.formation=ds:formation(v)
  assert(v.formation[2].label=="C" and v.formation[3].label=="B")
  assert(ds:pressFormation(v,2) and pressed==40 and checked)
  native.canTurn={[3]=2}
  assert(not ds:pressFormation(v,3))
  v.formation=ds:formation(v)
  assert(not v.formation[2] and not ds:pressFormation(v,2))
  assert(ds:pressFormation(v,3) and pressed==120)
  native.canTurn,native.canShift=nil,true
  assert(not ds:pressFormation(v,2))
  v.formation=ds:formation(v)
  assert(v.formation.shift and not ds:pressFormation(v,3))
  native.hero=b
  assert(not ds:pressFormation(v,2))
  native.hero=a
  ds.game.cover=true
  assert(not ds:pressFormation(v,2))
  ds.game.cover=nil
  assert(ds:pressFormation(v,2) and pressed==40)
  native.canShift=false
  assert(not ds:formation(v) and not ds:pressFormation(v,2))
  native.canShift,native.tape=true,{playing=true}
  assert(not ds:formation(v))
end

-- Game5 returns the available targets in cursor order, with enemy
-- lanes mirrored. Two identical names must still resolve to distinct IDs.
do
  local b={mode="target",cursor=2,picks={{},{},{}}}
  local ds=adapter(false,b)
  local runtime={ds=ds}
  local battle={prompt="target",format="double",active=0,targets={3,1,2},battlers={}}
  for id=0,5 do
    battle.battlers[id+1]={id=id,name="Same",side=id%2==0 and "player" or "enemy"}
  end
  local function inside(x,y,a,c,w,h) return x>=a and y>=c and x<a+w and y<c+h end
  dofile("mod/kanto_gear/runtime/battle_touch.lua")(20,{style="hgss",hgssScale=1},
    nil,nil,nil,nil,nil,nil,nil,nil,function() return "gear" end,runtime,nil,inside,
    nil,nil,nil,{battle=battle})
  local rows=ds:targetRows(battle)
  assert(#rows==3 and rows[2].selected and not rows[1].selected)
  local first,picks,actor=runtime.dsCommandAt(40,70)
  assert(first==3 and picks==b.picks and actor==0)
  assert(runtime.dsCommandAt(160,70)==1 and runtime.dsCommandAt(160,150)==2)
  assert(not runtime.dsCommandAt(40,150) and runtime.dsCommandAt(10,10)=="back")
  b.picks={{},{},{}}
  assert(select(2,runtime.dsCommandAt(40,70))~=picks)
  b.whole=true
  local spread,title=ds:targetRows(battle)
  assert(title=="CONFIRM" and spread[1].selected and spread[2].selected and spread[3].selected)
  battle.format,battle.targets,b.whole="triple",{5,1,0,4},false
  assert(runtime.dsCommandAt(30,70)==5 and runtime.dsCommandAt(180,70)==1)
  assert(not runtime.dsCommandAt(120,70) and runtime.dsCommandAt(180,160)==4)
  assert(runtime.dsCommandAt(30,160)==0)
  b.mode="ask"
  assert(not runtime.dsCommandAt(30,70))
end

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
  local moves={dive="DIVE",milk_drink="MILK_DRINK",rock_climb="ROCK_CLIMB",chatter="CHATTER"}
  local test=adapter(true)
  for _,def in ipairs(theme.fieldTools.widgets) do
    if moves[def.action] then
      local gen=({dive=5,milk_drink="ds"})[def.action] or 4
      assert(def.gen==gen and def.move==moves[def.action] and icons[def.icon])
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
do
  local ds=adapter(false)
  local g, mon, zone, calls=ds.game, {}, 241, 0
  g.mode,g.background,g.quickSaveAllowed="field","field",function() return true end
  g.player.services={dive={x=801,y=276}}
  g.field={zone=function() return {id=zone} end}
  ds.unovaServices={user=function(_,id) if id==291 or id==148 then return mon end end}
  ds.unovaMoves={use=function() end}
  ds.unovaDive={valid=function(s) return s.dive.x==801 end}
  ds.unovaDark={lit=function(p) return p.services.flash end,uses=function() return zone==325 end}
  function g:event(fn,id,user)
    assert(fn==ds.unovaMoves.use and user==mon and id==(zone==325 and 148 or 291))
    calls=calls+1
  end
  assert(ds:useUnovaFieldMove("dive"))
  g.script=true
  assert(not ds:useUnovaFieldMove("dive"))
  g.script=nil
  g.player.services.dive.x=0
  assert(not ds:useUnovaFieldMove("dive"))
  g.player.services.dive.x=801
  zone=245
  assert(not ds:useUnovaFieldMove("dive") and not ds:useUnovaFieldMove("flash"))
  zone,g.player.services=325,{}
  assert(ds:useUnovaFieldMove("flash"))
  g.player.services.flash=true
  assert(not ds:useUnovaFieldMove("flash") and calls==2)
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
  display.ds.four = false
  player = { services = {} }
  handler() -- Unova gift
  display.pollNoticeSources(7)
  assert(count == 3)
  player.services.eggWaiting = true
  display.pollNoticeSources(8)
  display.pollNoticeSources(9)
  player.services.eggWaiting = nil
  handler() -- collected
  display.pollNoticeSources(10)
  assert(count == 4)
  display.ds = nil
  handler()
  assert(count == 5)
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

-- Unova compares the selected form against party members, excluding eggs.
do
  local ds=adapter(false)
  local p={caught={}}
  ds.player=function() return p end
  ds.formData=function(_,name,form)
    assert(name~="EGG")
    return {name=name,dexEntry={heightText=form==1 and "22'08\"" or "1'08\"",
      weightText=form==1 and "1433.0 lbs." or "13.0 lbs."}}
  end
  local look={species="GIRATINA",form=1}
  local first={species="OSHAWOTT"}
  ds.save.party={{isEgg=true,species="EGG"}}
  assert(not ds:canCompareSize(look))
  ds.save.party[2]=first
  assert(ds:canCompareSize(look) and not ds:dexSize(487,look))
  p.caught["487"]=true
  local size=assert(ds:dexSize(487,look))
  assert(size:current(look) and size.subject.height==272 and size.subject.weight==1433)
  assert(#size.team==1 and size.team[1].height==20 and size.team[1].weight==13)
  first.isEgg=true
  assert(not size:current(look))
  local page=assert(loadfile("mod/kanto_gear/ui/pages/pokedex.lua"))()
  local model={view="size",reference={},teamCount=2}
  assert(page.hit(model,30,166)=="team_prev" and page.hit(model,210,166)=="team_next")
  model.teamCount=1
  assert(not page.hit(model,210,166))
end

-- Only mark visible Unova habitats for the selected season. The source
-- table also serves other seasons and must remain unmodified.
do
  local path="src.core.game5.menu.TownMap"
  local old=package.loaded[path]
  local places={{zone=1},{zone=2},{zone=3,secret=true}}
  package.loaded[path]={places=function() return places end,
    hidden=function(_,place) return place.secret end,
    name=function(_,place) return "Route "..place.zone end}
  local ds=adapter(false)
  ds.game.field={mapName=function(_,id) return id end}
  ds.lifecycle={mapId=function(_,id) return "ZONE_"..id end}
  local a={{known=true,places={2,4,8}},{known=false,places={1,1,1}}}
  local rows,mask=ds:unovaAreaRows(a,1,function(id) return id~="ZONE_2" end)
  assert(#rows==1 and rows[1].name=="Route 1" and mask.known)
  assert(mask.places[1]==2 and mask.places[2]==0 and mask.places[3]==0)
  assert(a[1].places[2]==4 and a[1].places[3]==8)
  rows,mask=ds:unovaAreaRows(a,2,function() return true end)
  assert(#rows==0 and not mask.known and mask.places[1]==0)
  package.loaded[path]=old
  local page=assert(loadfile("mod/kanto_gear/ui/pages/pokedex.lua"))()
  local model={view="area",dsArea={},areaWidth=200,seasonal=true}
  assert(page.hit(model,30,33)=="l" and page.hit(model,135,33)=="r")
  local action,point=page.hit(model,120,105.125)
  assert(action=="place" and point.x==128 and point.y==100)
  assert(not page.hit(model,120,160))
  model.seasonal=false
  assert(page.hit(model,30,33)=="place")
end

-- Unova uses separate shiny masks and a preferred look per species.
do
  local forms,info="src.core.game5.menu.DexForms","src.core.game5.menu.DexInfo"
  local oldForms,oldInfo=package.loaded[forms],package.loaded[info]
  local ds=adapter(false)
  local p={seen={},seenForms={["585"]=3},seenShinyForms={},seenLooks={["585"]=1}}
  ds.player=function() return p end
  ds.number=function() return 585 end
  ds.text=function() return nil end
  package.loaded[info]={metric=function() return 585 end}
  package.loaded[forms]={entries=function()
    local rows={{kind="form",form=0,gender=0},{kind="form",form=1,gender=0}}
    if p.seenShinyForms["585"] then rows[3]={kind="form",form=1,gender=1,shiny=true} end
    return rows,p.dexShown and 3 or 1
  end}
  assert(not ds:dexForms("DEERLING"))
  p.seen["585"]=true
  local first=ds:dexForms("DEERLING")
  assert(#first==2 and first[1].label=="SPRING" and ds:dexForms("DEERLING")==first)
  p.seenShinyForms["585"]=2
  local second=ds:dexForms("DEERLING")
  assert(#second==3 and second[3].gender=="F" and second[3].shiny)
  p.dexShown={["585"]={form=1,look=8}}
  local third=ds:dexForms("DEERLING")
  assert(third[1].label=="* SUMMER" and third[2].form==0)
  p={seen={["585"]=true},seenForms={["585"]=3},seenShinyForms={},seenLooks={["585"]=1}}
  assert(ds:dexForms("DEERLING")~=first and #ds:dexForms("DEERLING")==2)
  package.loaded[forms],package.loaded[info]=oldForms,oldInfo
end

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
  assert(ds:canPlayCry(493) and not ds:canPlayCry(494))
  local bw=adapter(false)
  bw.game.audio={archive={},maxSpecies=649,cryPlaying=audio.cryPlaying}
  assert(not bw:canPlayCry(585))
  bw.game.audio.cry=function(self,id)
    assert(id==649)
    self.lastCry=source
    return true
  end
  assert(bw:canPlayCry(649) and not bw:canPlayCry(650))
  local last=bw:dexCry(649)
  last:play()
  assert(last:playing() and last:wave()[0]<0)
  bw.game.audio.archive=nil
  assert(not bw:canPlayCry(585) and not bw:dexCry(585))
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

-- A Unova beach has an impassable strip on each bank. Both transitions
-- need field actions, including when the destination itself is dry.
do
  local known, attr = false, 68
  local ds = {generation=5, origin={mapId="ROUTE",x=20,y=30},
    current=function() return {mapId="ROUTE",x=0,y=0} end,
    unovaServices={user=function(_,id) return id == 57 and known end}}
  local game = {player={map="route"},field={attribute=function(_,_,x,y)
    assert(y==30 and (x==22 or x==25))
    return attr
  end}}
  local hands = {available=function() return true end,cell=dofile("mod/kanto_gear/features/walk.lua").cell}
  local mod = {world={isBusy=function() return false end,useFieldAction=function() error("planning only") end}}
  local walk = dofile("mod/kanto_gear/adapters/ds/walk.lua")({ds=ds,sourceGame=game},{mapId="ROUTE"},mod,{},hands)
  local model = {mapFull=true,overview={mapId="ROUTE",rows={".. ~~ .."},width=8,height=1},
    walkLayout={left=0,top=0,innerX=0,innerY=0,innerW=64,innerH=8,tileSize=8}}
  local function plan() return walk.walkTo(model,60,4,false,true) end
  assert(plan().reason=="NEED SURF")
  known=true
  local path=plan()
  assert(path.count==5 and path.node.next.next.surf and path.node.next.next.x==3)
  local landing=path.node.next.next.next.next
  assert(landing.surf and landing.x==6 and landing.next.x==7)
  attr=0
  assert(not plan().node)
  attr=65
  model.overview.markers={{kind="trainer",x=2,y=0}}
  assert(not plan().node)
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

-- Map overview uses the same floor symbol for dry land and currents.
-- Resolve the surface at absolute coordinates only for the live map.
do
  local ds = adapter(false)
  local calls = 0
  local attributes = {61,67,148,149,150,151,64,156,63,61,61}
  ds.game.field = {surface=function(_,p,x,y)
    assert(p==ds.game.player and y==748 and x>=695)
    calls=calls+1
    return attributes[x-694], x==704 and 1 or 2
  end}
  ds.mod.world={}
  ds.mod.world.mapOverview=function()
    return {mapId="ZONE_423",width=11,height=1,x0=695,y0=748,originX=695,originY=748,
      rows={"  .... ...+"},detailRows={"  .... ...+"},markers={}}
  end
  assert(ds:overview(true).rows[1]=="  .... ...+" and calls==0)
  local view=ds:overview()
  assert(view.rows[1]=="~~~~~~ ...+" and view.detailRows[1]==view.rows[1] and calls==10)
  ds.game.player.services={dive={}}
  assert(ds:overview().rows[1]=="  .... ...+" and calls==10)
end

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

-- Unova's first boarder can level up before the second slot opens.
do
  local ds = adapter(false)
  local mon = {id=504,pid=123,level=7,moves={{id=33},{id=43},{id=44},{id=15}}}
  local entry = {mon=mon,level=7}
  local player = {party={},flags={},services={care={entry}}}
  ds.player = function() return player end
  ds.mapName = function() return "Route 3" end
  ds.records = {name=function(_,_,id) return tostring(id) end}
  ds.data.pokemon = {}
  ds.save.party = {}
  local function model() return Daycare.build(ds:dayCare(Daycare,false),{}) end
  local saved
  ds.mod.save={get=function() return saved end,set=function(_,key,value)
    assert(key=="unova_care_moves")
    saved=value
  end}
  ds:rememberCareMoves(player)
  mon.level=8
  table.remove(mon.moves,1)
  mon.moves[4]={id=117}
  local m = model()
  assert(m.singleSlot and m.fees==200 and not entry.moves)
  assert(m.parents[1].learned[1]=="117" and m.parents[1].forgotten[1]=="33")
  assert(m.parents[1].after[4]=="117" and not m.parents[1].unknownMoves)
  player.flags[153]=true
  assert(not model().singleSlot)
  player.flags[153]=nil
  player.services.care[1]={mon=mon,level=7}
  assert(model().parents[1].forgotten[1]=="33")
  local other={id=504,pid=456,level=8,moves={{id=15}}}
  player.services.care[2]=player.services.care[1]
  player.services.care[1]={mon=other,level=7}
  assert(model().parents[1].unknownMoves)
  assert(not model().singleSlot and model().parents[2].learned[1]=="117")
  player.services.care={{mon=mon,level=8}}
  local returned=model().parents[1]
  assert(not returned.unknownMoves and #returned.learned==0 and #returned.forgotten==0)
end

-- Stamp Book trips only carry a map-local object key. Recheck discovery
-- after a warp, before handing off to the native item route.
do
  local ds=adapter(false)
  local g=ds.game
  g.field={}
  g.player.map="ZONE_352"
  ds.lifecycle={mapNumber=function(_,id) return id end}
  ds.unovaDark={uses=function(_,p) return p.map=="ZONE_352" or p.map=="ZONE_353" end,
    lit=function(p) return p.flash end}
  assert(ds:darkCave() and not ds:darkCave("ZONE_321"))
  g.player.flash=true
  assert(not ds:darkCave() and ds:darkCave("ZONE_353"))
  ds.unovaRoute={}
  local session={mapId="ZONE_323",page="LOCAL",discoveryPolicy={mode="enhanced"}}
  local allowed={items=true,area_map=true}
  local started,ended,picked
  local display={ds=ds,knownMap=function()return true end,caveMask=function()return false end,
    explorer={},walkField={steering=function()return false end},noticeShadeActive=function()return false end,
    beginJourney=function(dest) started=dest end,explorerControls=function()return {} end,
    endJourney=function(reason) ended=reason or true end}
  local targets=dofile("mod/kanto_gear/runtime/travel_targets.lua")(display,{},session,function(k)return allowed[k]end)
  display.travelTargets=targets
  local row={mapId="ZONE_321",id="ZONE_321_obj_25",itemId="MAX_ETHER",kind="item",x=9,y=38}
  targets.startPickup(row)
  assert(started.ds==row.mapId and started.interaction.id==row.id and started.interaction~=row)
  row.mapId="ZONE_319"
  assert(not targets.pickup(row))
  row.mapId,row.id="ZONE_353","ZONE_353_obj_1"
  assert(not targets.pickup(row))
  local world={current=function()return {mapId="ZONE_321"}end,isBusy=function()return false end}
  local step=dofile("mod/kanto_gear/adapters/ds/unova_journey.lua")(display,{world=world},session)
  local trip={destination=started.ds,target=started}
  step(trip,g)
  assert(not ended and not picked)
  session.mapId,ds.origin="ZONE_321",{mapId="ZONE_321"}
  allowed.items=false
  step(trip,g)
  assert(ended=="TARGET UNAVAILABLE" and not picked)
  allowed.items,ended=true,nil
  g.player.map,g.player.flags="ZONE_321",{}
  local goal={gearOwner=g.player,map=g.player.map,pickupFlag=1149}
  local attempts=0
  display.pickupUnova=function(target,previous)
    assert(previous==(attempts>0 and goal or nil))
    attempts=attempts+1
    picked,g.route=target,{goal=goal}
  end
  world.current=function()return {mapId="ZONE_321",x=5,y=6}end
  step(trip,g)
  assert(not ended and picked.id=="ZONE_321_obj_25" and picked.x==9 and trip.pickupRoute==g.route)
  step(trip,g)
  assert(not ended and attempts==1)
  g.route,g.script=nil,{}
  step(trip,g)
  assert(not ended and attempts==1)
  g.script,trip.pickupBattle=nil,true
  step(trip,g)
  assert(not ended and attempts==2 and trip.pickupRoute==g.route and not trip.pickupBattle)
  g.route=nil
  step(trip,g)
  assert(ended==true and attempts==2)
  ended,trip.pickupBattle=nil,true
  step(trip,g)
  assert(ended=="PATH BLOCKED" and attempts==2)
  ended,g.player.flags[1149]=nil,true
  step(trip,g)
  assert(ended==true and attempts==2)
  ended,goal.pickupFlag,goal.giftVariable=nil,nil,16521
  g.player.vars={[16521]=1}
  step(trip,g)
  assert(ended==true and attempts==2)
  ended,g.player.vars[16521]=nil,0
  step(trip,g)
  assert(ended=="PATH BLOCKED" and attempts==2)
  ended,goal.giftVariable,goal.giftStage=nil,16527,4
  g.player.vars[16527]=4
  step(trip,g)
  assert(ended=="PATH BLOCKED" and attempts==2)
  ended,g.player.vars[16527]=nil,5
  step(trip,g)
  assert(ended==true and attempts==2)
end

-- A closed Black City door is ordinary terrain, including on remote maps.
do
  local ds=adapter(false)
  local p={map="zone:378",services={city={}}}
  ds.game.player=p
  local zone={id=0,warps={[0]={x=11,y=20,width=2,height=1},[1]={x=13,y=20,width=1,height=1}}}
  ds.game.field={zone=function(_,map) assert(map=="zone:0") return zone end,
    walkable=function(_,probe,x,y) assert(probe.map=="zone:0" and y==20) return x==11 end}
  ds.unovaCity={shut=function(_,probe,id,i)
    assert(probe.services.city==p.services.city and id==0)
    return i==0
  end}
  local host={mapId="ZONE_0",x0=10,y0=20,originX=10,originY=20,width=4,height=1,
    rows={".+++"},detailRows={"g+++"},markers={{kind="warp",x=11,y=20},{kind="warp",x=13,y=20}}}
  ds.mod.world={mapOverview=function() return host end}
  local v,all=ds:readMap("ZONE_0",true)
  assert(v.rows[1]==".. +" and v.detailRows[1]=="g. +")
  assert(#v.markers==1 and #all==1 and all[1].x==3 and p.map=="zone:378")
  assert(host.rows[1]==".+++" and #host.markers==2)
end

-- Indoor Rotation and Triple Battle records are per-script flags.
do
  for _,case in ipairs({{"ZONE_5",10,14,16,615,333},{"ZONE_426",852,4,5,529,335}}) do
    local id,member,actor,script,trainer,flag=unpack(case)
    local ds=adapter(false)
    local zone={script=member}
    local npc={id=actor,script=script,x=9,y=4}
    local p={map="zone:378",flags={},defeatedTrainers={[trainer]=true}}
    ds.game.player=p
    ds.game.field={zone=function() return zone end,actors=function() return {npc} end}
    ds.text=function(_,bank,n) assert(bank==190 and n==trainer) return "Challenger" end
    local host={mapId=id,width=1,height=1,rows={"."},markers={}}
    ds.mod.world={mapOverview=function() return host end}
    local row=ds:readMap().markers[1]
    assert(row.trainerId==trainer and not row.defeated and row.id==id.."_obj_"..actor)
    ds.unovaCity={shut=function(_,probe,number,index)
      assert(probe.map=="zone:0" and number==0 and index==4)
      return true
    end}
    assert((ds:readMap().markers[1].later==true)==(id=="ZONE_5"))
    p.flags[flag]=true
    assert(ds:readMap().markers[1].defeated and not ds:readMap().markers[1].later)
    host.markers={row}
    assert(#ds:readMap().markers==1)
    host.markers={}
    npc.hidden=true
    assert(#ds:readMap().markers==0)
    npc.hidden,zone.script=nil,member+1
    assert(#ds:readMap().markers==0)
  end
end

-- Black City wins reset daily. White Forest hides collected actors but
-- keeps them in today's item total until a new set of finds is rolled.
do
  local ds=adapter(false)
  local resident={id=10,flags=5}
  local city={residents={resident}}
  local p={map="zone:0",services={city=city},flags={},defeatedTrainers={[469]=true}}
  ds.game.player=p
  ds.game.field={}
  ds.text=function(_,bank,n) assert(bank==190 and n==469) return "Marie" end
  ds.unovaCity={
    append=function(_,probe,zone,list)
      assert(probe.flags~=p.flags and probe.services.city==city)
      if zone==0 then list[1]={id=138,x=22,y=53,script=2}
      elseif city.finds[10] then list[1]={id=169,x=22,y=39,script=7068,flag=2729} end
    end,
    find=function(c,id) assert(c==city and id==138) return resident end,
    person=function(_,id) assert(id==10) return {trainer=469} end}
  ds.world={map={id="ZONE_378"}}
  ds.unovaWorld={world={map=function() return "zone:0" end,
    overview=function() return {left=10,top=20},{} end}}
  local remote=ds:reading("ZONE_0")
  assert(#remote==1 and remote[1].x==12 and remote[1].y==33 and not remote[1].defeated)
  local host={mapId="ZONE_0",width=1,height=1,rows={"."},markers={}}
  ds.mod.world={mapOverview=function() return host end}
  resident.flags=4
  local view,rows=ds:readMap()
  assert(#rows==1 and rows[1].defeated and rows[1].name=="Marie")
  host.markers=rows
  assert(#ds:readMap().markers==1)
  host.markers={}
  resident.flags=7
  assert(not ds:readMap().markers[1].defeated)
  city.forest,city.finds=true,{[10]=7068}
  assert(#ds:readMap().markers==0)
  host.mapId,p.map="ZONE_424","zone:424"
  ds.unovaRewards={holds=function(_,n) assert(n==7068) return 87,1 end}
  ds.records={name=function(_,kind,n) assert(kind=="item" and n==87) return "BIG_MUSHROOM" end}
  assert(ds:readMap().markers[1].item=="BIG_MUSHROOM")
  local ball,other={id=169,model=110},{id=168,model=110}
  ds.game.field.animation={map=p.map,commit=true,list={ball,other}}
  ds:hideForestFinds(p)
  assert(not ball.hidden)
  p.flags[2729]=true
  ds.game.script=true
  ds:hideForestFinds(p)
  assert(not ball.hidden)
  ds.game.script=nil
  ds:hideForestFinds(p)
  assert(ball.hidden and not other.hidden)
  view,rows=ds:readMap()
  assert(#view.markers==0 and #rows==1 and rows[1].taken)
  city.finds={}
  view,rows=ds:readMap()
  assert(#rows==0)
end

-- Route 3 uses a shared story variable instead of the trainer win table.
do
  local ds=adapter(false)
  local zone={triggers={{script=15,var=16510,value=0}}}
  local pair={{id=1,script=19,x=740,y=562},{id=2,script=18,x=741,y=562}}
  local p={map="zone:323",vars={},defeatedTrainers={[18]=true}}
  ds.game.player=p
  ds.game.field={zone=function(_,map) assert(map=="zone:321") return zone end,
    actors=function(_,probe) assert(probe.map=="zone:321") return pair end}
  ds.text=function(_,bank,id) assert(bank==190 and id==18) return "Twins" end
  ds.world={map={id="ZONE_323"}}
  ds.unovaWorld={world={map=function() return "zone:321" end,
    overview=function() return {left=672,top=544},{} end}}
  local id="ZONE_321"
  local rows=ds:reading(id)
  assert(#rows==2 and rows[1].x==68 and rows[2].x==69 and not rows[1].defeated)
  assert(p.map=="zone:323")
  local trainers=ds:areaRows({id})[1]
  assert(#ds:trainerEntries(trainers)==1 and trainers[1].label=="Twins")
  p.vars[16510]=1
  local host={mapId=id,width=96,height=1,x0=672,y0=544,originX=672,originY=544,
    rows={string.rep(".",96)},markers={}}
  ds.mod.world={mapOverview=function() return host end}
  local view,all=ds:readMap()
  assert(#view.markers==2 and #all==2 and all[1].defeated and all[2].defeated)
  host.markers={{kind="trainer",id="ZONE_321_obj_1",x=740,y=562,trainerId=18}}
  assert(#ds:readMap().markers==2)
  pair[2].script=42
  assert(#ds:readMap().markers==1)
  pair[2].script,zone.triggers[1].var=18,123
  assert(#ds:readMap().markers==1)
end

-- Marvelous Bridge uses a variable for the final direction operand.
do
  local ds=adapter(false)
  local commands={[0x6d]=function() return "native" end}
  local stop={place=function(_,id,x,h,y,dir)
    assert(id==0 and x==63 and h==0 and y==31)
    return dir
  end}
  ds:guardBridgeFacing(commands,stop)
  local place=commands[0x6d]
  ds:guardBridgeFacing(commands,stop)
  assert(commands[0x6d]==place)
  local s={g=ds.game,zone={id=263},member=526,entry=1,at=0x1b5,
    r={u16=function(pos) assert(pos==0x1bf) return 0x8009 end}}
  local args={0,63,0,31,3}
  function s:value() return table.remove(args,1) end
  assert(place(s)==3 and #args==0)
  s.entry=2
  assert(place(s)=="native")
  s.entry,s.g=1,{}
  assert(place(s)=="native")
end

-- The first Route 18 egg question sets an intro flag before the choice.
do
  local ds=adapter(false)
  local commands={[0x47]=function(s) return s.prompt,s.asker end}
  ds:guardEggChoice(commands)
  local choose=commands[0x47]
  ds:guardEggChoice(commands)
  assert(commands[0x47]==choose)
  local g=ds.game
  g.page,g.balloon,g.balloonTop={"Receive","the Egg?"},"#0",true
  local s={zone={id=388},member=776,entry=1,at=0x6a,
    r={u16=function(i)return i==0x66 and 0x23 or 314 end},g={page=g.page}}
  assert(not choose(s))
  s.g,s.at=g,0x68
  assert(not choose(s))
  s.at,s.prompt=0x6a,"Native"
  assert(choose(s)=="Native" and not s.asker)
  s.prompt=nil
  local prompt,by=choose(s)
  assert(prompt=="Receive the Egg?" and by.speaker=="#0" and by.top)
end

-- Dreamyard follows the story starter and the actual handoff.
do
  local ds=adapter(false)
  local p={map="zone:152",vars={},flags={},party={1,2,3,4,5,6}}
  local actor={id=0,script=1,flag=531,x=32,y=27,model=14}
  ds.game.player=p
  ds.game.field={zone=function()return {actors={[0]=actor}} end,actors=function()return {actor} end}
  ds.world={map={id="ZONE_324"}}
  ds.unovaWorld={world={map=function()return p.map end,overview=function()return {left=0,top=0},{} end}}
  ds.records={name=function(_,_,n)return tostring(n)end}
  ds.data.pokemon={["511"]={},["513"]={},["515"]={}}
  local function gift()
    ds.readings={}
    return ds:areaRows({"ZONE_152"})[4][1]
  end
  assert(not gift())
  for choice,n in pairs({[0]=515,[1]=511,[2]=513}) do
    p.vars[0x4030]=choice
    assert(gift().order==n and gift().noRoom and not gift().available)
  end
  assert(not ds:unovaGiftActor(gift()))
  p.party[6],p.vars[0x4083]=nil,1
  p.vars[0x4030]=0
  local row=gift()
  assert(row.available and not row.done and ds:unovaGiftActor(row)==actor)
  p.vars[0x4030]=1
  assert(not ds:unovaGiftActor(row))
  p.vars[0x4030]=0
  p.vars[0x4083]=2
  assert(not ds:unovaGiftActor(row))
  assert(gift().done and not gift().available)
  p.map,actor.model,actor.flag="zone:388",36,0
  ds.game.field.zone=function()return {script=776,actors={[0]=actor}} end
  ds.data.pokemon["636"]={name="Larvesta"}
  local function egg()
    ds.readings={}
    return ds:areaRows({"ZONE_388"})[4][1]
  end
  p.flags[314],p.party[6]=true,6
  assert(egg().isEgg and egg().label=="EGG" and egg().noRoom and not egg().done)
  assert(not ds:unovaGiftActor(egg()))
  p.party[6]=nil
  local offer=egg()
  assert(offer.available and ds:unovaGiftActor(offer)==actor)
  p.flags[315]=true
  assert(egg().done and not egg().available and not ds:unovaGiftActor(offer))
  actor.model=37
  assert(not egg())
end

-- Nacrene's introductory gift is a step event. Later museum stages
-- retain the receipt even when all three Chesto Berries are gone.
do
  local ds=adapter(false)
  local p={map="zone:27",vars={},flags={}}
  local t={script=10,var=16530,value=0,x=665,y=598,width=1,height=6}
  ds.game.player=p
  ds.game.field={zone=function(_,id)assert(id=="zone:16");return {triggers={t}} end}
  ds.world={map={id="ZONE_27"}}
  ds.unovaWorld={world={map=function()return "zone:16" end,
    overview=function()return {left=608,top=576},{} end}}
  ds.data.items.CHESTO_BERRY={name="Chesto Berry"}
  local function event()
    ds.readings={}
    return ds:areaRows({"ZONE_16"})[2][1]
  end
  local row=event()
  assert(row.stepGift and row.available and row.label=="Chesto Berry x3" and row.x==57 and row.y==23)
  local x,y=ds:unovaGiftTrigger(row)
  assert(x==665 and y==599 and p.map=="zone:27")
  row.script=11
  assert(not ds:unovaGiftTrigger(row))
  row.script=10
  for _,stage in ipairs({1,6}) do
    p.vars[16530]=stage
    assert(event().done and not event().available and not ds:unovaGiftTrigger(row))
  end
  t.var=16531
  assert(not event())
end

-- Looker's automatic gift only counts once the rod is in the bag.
do
  local ds=adapter(false)
  local p={map="bedroom",inventory={},postgame=true}
  ds.game.player=p
  ds.game.field={zone=function()return {} end}
  ds.world={map={id="ZONE_391"}}
  ds.unovaWorld={world={map=function()return "home" end,overview=function()return {left=0,top=0},{} end}}
  ds.data.items.SUPER_ROD={name="Super Rod"}
  local function rows()
    ds.readings={}
    return ds:areaRows({"ZONE_390"})[2]
  end
  assert(#rows()==0)
  p.inventory[447]=1
  local r=rows()
  assert(#r==1 and r[1].itemId=="SUPER_ROD" and r[1].done and not r[1].available)
  p.postgame=false
  assert(#rows()==0)
end

-- Flag 578 is set before the theater owner gives item 578.
do
  local ds=adapter(false)
  local p={map="zone:62",vars={[16521]=1},flags={[578]=true},inventory={}}
  ds.game.player=p
  ds.game.field={zone=function()return {} end}
  ds.world={map={id="ZONE_62"}}
  ds.unovaWorld={world={map=function()return "zone:77" end,overview=function()return {left=0,top=0},{} end}}
  ds.data.items.PROP_CASE={name="Prop Case"}
  local function rows()
    ds.readings={}
    return ds:areaRows({"ZONE_77"})[2]
  end
  assert(#rows()==0)
  p.inventory[578]=1
  local r=rows()
  assert(#r==1 and r[1].itemId=="PROP_CASE" and r[1].done and not r[1].available)
end

-- Nimbasa's rescue has two cards but one trigger. A blackout
-- leaves both open, later story stages retain both receipts.
do
  local ds=adapter(false)
  local p={map="zone:41",vars={},flags={},inventory={}}
  local t={script=1,var=16521,value=0,x=427,y=471,width=7,height=1}
  ds.game.player=p
  ds.game.field={zone=function(_,map)assert(map=="zone:62");return {triggers={t}} end}
  ds.world={map={id="ZONE_41"}}
  ds.unovaWorld={world={map=function()return "zone:62" end,
    overview=function()return {left=384,top=416},{} end}}
  ds.data.items.BICYCLE={name="Bicycle"}
  function ds:text(bank,n)assert(bank==190 and n==279);return "Grunt" end
  local function rescue()
    ds.readings={}
    local rows=ds:areaRows({"ZONE_62"})
    assert(#rows[1]==1 and #rows[2]==1)
    return rows[1][1],rows[2][1]
  end
  local grunt,bike=rescue()
  assert(grunt.storyTrainer and grunt.sprite==98 and not grunt.done)
  assert(bike.stepGift and bike.battleId==grunt.id and bike.available and not bike.done)
  assert(grunt.x==46 and grunt.y==55 and bike.x==grunt.x and bike.y==grunt.y)
  local x,y,variable=ds:unovaGiftTrigger(bike)
  assert(x==430 and y==471 and variable==16521)
  for _,stage in ipairs({1,2}) do
    p.vars[16521]=stage
    local win,receipt=rescue()
    assert(win.done and receipt.done and not receipt.available and not ds:unovaGiftTrigger(bike))
  end
end

-- These gifts share a trigger with a starter-dependent rival battle.
-- The reward must remain open after a loss and close with the battle.
for _,event in ipairs({
  {map=96,item="HM02",first=491,left=160,top=384,script=16,var=16527,value=4,x=164,y=403,width=1,height=5},
  {map=198,item="HM03",first=539,left=128,top=192,script=2,var=16564,value=1,x=144,y=206,width=1,height=3},
  {map=345,item="FULL_RESTORE",first=494,left=192,top=160,script=8,var=16587,value=0,x=243,y=180,width=1,height=1},
  {map=355,item="MAX_REVIVE",first=588,left=416,top=96,script=1,var=16568,value=3,x=477,y=117,width=1,height=3},
}) do
  local ds=adapter(false)
  local p={map="zone:331",vars={},flags={},inventory={}}
  local zone="zone:"..event.map
  ds.game.player=p
  ds.game.field={zone=function(_,map)assert(map==zone);return {triggers={event}} end}
  ds.world={map={id="ZONE_331"}}
  ds.unovaWorld={world={map=function()return zone end,
    overview=function()return {left=event.left,top=event.top},{} end}}
  ds.data.items[event.item]={name=event.item}
  function ds:text(bank,n)assert(bank==190);return tostring(n) end
  local function rows(stage)
    ds.readings={}
    p.vars[event.var]=stage
    return ds:areaRows({"ZONE_"..event.map})
  end
  for starter=0,2 do
    p.vars[16432]=starter
    local before=rows(event.value-1)
    assert(#before[1]==0 and #before[2]==0)
    local open=rows(event.value)
    local rival,gift=open[1][1],open[2][1]
    if event.map==355 then assert(gift.label=="MAX_REVIVE x2") end
    assert(rival.label==tostring(event.first+starter) and rival.storyTrainer and not rival.done)
    local center=event.y+math.floor(event.height/2)
    assert(gift.battleId==rival.id and gift.x==event.x-event.left and gift.y==center-event.top and gift.available)
    local x,y,variable,stage=ds:unovaGiftTrigger(gift)
    assert(x==event.x and y==center and variable==event.var and stage==event.value)
    local won=rows(event.value+1)
    assert(won[1][1].done and won[2][1].done and not ds:unovaGiftTrigger(gift))
    local retry=rows(event.value)
    assert(not retry[1][1].done and retry[2][1].available)
  end
end

-- Lucky Egg becomes reachable after N, and is recorded even if held.
do
  local ds=adapter(false)
  local p={map="zone:195",vars={},flags={}}
  local t={script=1,var=16539,value=1,x=15,y=41,width=4,height=1}
  ds.game.player=p
  ds.game.field={zone=function()return {triggers={t}} end}
  ds.world={map={id="ZONE_195"}}
  ds.unovaWorld={world={map=function()return p.map end,overview=function()return {left=0,top=0},{} end}}
  ds.data.items.LUCKY_EGG={name="Lucky Egg"}
  local function card(n)
    ds.readings={}
    p.vars[16539]=n
    return ds:areaRows({"ZONE_195"})[2][1]
  end
  assert(not card(0))
  local gift=card(1)
  local x,y=ds:unovaGiftTrigger(gift)
  assert(x==16 and y==41 and gift.available and not gift.done)
  assert(card(2).done and not ds:unovaGiftTrigger(gift))
end

-- Cedric's gift is tied to the six-wide entrance event. A Gateau
-- already in the bag does not count, and using the gift cannot reset it.
do
  local ds=adapter(false)
  local p={map="zone:205",vars={},flags={},inventory={[54]=1}}
  local t={script=1,var=16551,value=1,x=177,y=146,width=6,height=1}
  ds.game.player=p
  ds.game.field={zone=function()return {triggers={t}} end}
  ds.world={map={id="ZONE_205"}}
  ds.unovaWorld={world={map=function()return p.map end,overview=function()return {left=160,top=128},{} end}}
  ds.data.items.OLD_GATEAU={name="Old Gateau"}
  local function card(n)
    ds.readings={}
    p.vars[16551]=n
    return ds:areaRows({"ZONE_205"})[2][1]
  end
  assert(not card(0))
  local gift=card(1)
  local x,y=ds:unovaGiftTrigger(gift)
  assert(gift.available and not gift.done and x==179 and y==146)
  p.inventory={}
  assert(card(2).done and not ds:unovaGiftTrigger(gift))
  t.width=5
  assert(not card(1))
end

-- Juniper gives ten Ultra Balls on the approach to Nimbasa. Spending
-- them must not reopen the route to the gift.
do
  local ds=adapter(false)
  local p={map="zone:326",vars={},flags={},inventory={}}
  local t={script=4,var=16578,value=0,x=2,y=10,width=6,height=1}
  ds.game.player=p
  ds.game.field={zone=function(_,id)assert(id=="zone:90");return {triggers={t}} end}
  ds.world={map={id="ZONE_326"}}
  ds.unovaWorld={world={map=function()return "zone:90" end,
    overview=function()return {left=0,top=0},{} end}}
  ds.data.items.ULTRA_BALL={name="Ultra Ball"}
  local function event()
    ds.readings={}
    return ds:areaRows({"ZONE_90"})[2][1]
  end
  local row=event()
  assert(row.stepGift and row.available and row.label=="Ultra Ball x10")
  local x,y=ds:unovaGiftTrigger(row)
  assert(x==5 and y==10)
  p.vars[16578]=1
  assert(event().done and not event().available and not ds:unovaGiftTrigger(row))
end

-- Rival encounters belong to the trigger strip, including after the
-- temporary actor disappears. Do not count a battle before it unlocks.
for _,spec in ipairs({{51,4,16556,507,134},{326,6,16540,403,7}}) do
  local ds=adapter(false)
  local zone="zone:"..spec[1]
  local id="ZONE_"..spec[1]
  local t={script=spec[2],var=spec[3],value=1,x=101,y=209,width=7,height=1}
  local vars={}
  ds.game.player={map="zone:20",vars=vars,flags={}}
  ds.game.field={zone=function(_,key)assert(key==zone);return {triggers={t,t}} end}
  ds.world={map={id="ZONE_20"}}
  ds.unovaWorld={world={map=function()return zone end,
    overview=function()return {left=100,top=200},{} end}}
  function ds:text(bank,n)assert(bank==190);return tostring(n) end
  local function rows()
    ds.readings={}
    return ds:areaRows({id})[1]
  end
  for starter=0,2 do
    vars[0x4030]=starter
    vars[t.var]=0
    assert(#rows()==0)
    vars[t.var]=1
    local rr=rows()
    local r=rr[1]
    assert(#rr==1 and r.storyTrainer and r.sprite==spec[5] and r.label==tostring(spec[4]+starter))
    assert(r.x==4 and r.y==9 and not r.done)
    vars[t.var]=2
    assert(rows()[1].done)
  end
  t.width=2
  assert(#rows()==0)
end

-- A rider is represented once, at the live coordinates. The other
-- decks contribute to the total without putting pins on this floor.
do
  local ds=adapter(false)
  local p={map="zone:97",liftHeight=640,vars={},flags={},badges={},defeatedTrainers={[203]=true,[24]=true}}
  local zone={actors={[0]={script=1,model=89,x=15,y=5}}}
  for id,n in pairs({[13]=202,[14]=95,[15]=168,[17]=203,[22]=201}) do
    zone.actors[id]={script=3000+n,x=id,y=23,model=155}
  end
  ds.game.player=p
  ds.game.field={zone=function(_,map)assert(map=="zone:97");return zone end}
  ds.world={map={id="ZONE_97"}}
  local active={{kind="trainer",id="ZONE_97_obj_22",trainerId=201,name="Felix",x=20,y=24}}
  ds.unovaWorld={world={map=function()return "zone:97" end,
    overview=function()return {left=0,top=0},active end}}
  function ds:text(_,n)return tostring(n) end
  local function roster()
    ds.readings={}
    local list=ds:areaRows({"ZONE_97"})[1]
    assert(#list==6)
    local byId={}
    for _,r in ipairs(list) do byId[r.id]=r end
    return byId.ZONE_97_obj_22,byId.ZONE_97_obj_17,byId.ZONE_97_obj_0
  end
  local felix,don,clay=roster()
  assert(felix.y==24 and not felix.absent and don.done and don.offDeck)
  assert(clay.absent and clay.location=="OTHER FLOOR" and not clay.done)
  active={}
  p.liftHeight=-944
  felix,don,clay=roster()
  assert(felix.offDeck and not clay.absent and not clay.done)
  p.badges[5]=true
  assert(select(3,roster()).done)
end

-- Route 5 has one walk target for Cheren and the two preschoolers.
do
  local ds=adapter(false)
  local t={script=1,var=16531,value=1,x=372,y=437,width=1,height=5}
  local vars={[16432]=0}
  ds.game.player={map="zone:91",vars=vars,flags={}}
  ds.game.field={zone=function(_,key)assert(key=="zone:329");return {triggers={t}} end}
  ds.world={map={id="ZONE_91"}}
  ds.unovaWorld={world={map=function()return "zone:329" end,
    overview=function()return {left=320,top=416},{} end}}
  function ds:text(bank,n)assert(bank==190);return tostring(n) end
  local function rows(stage)
    vars[16531]=stage
    ds.readings={}
    return ds:trainerEntries(ds:areaRows({"ZONE_329"})[1])
  end
  assert(#rows(0)==0)
  for starter=0,2 do
    vars[16432]=starter
    local rr=rows(1)
    assert(#rr==3 and rr[1].label==tostring(90+starter) and not rr[1].absent)
    assert(rr[2].label=="401" and rr[2].sprite==154 and rr[2].absent)
    assert(rr[3].label=="402" and rr[3].sprite==153 and rr[3].absent)
    for _,r in ipairs(rr) do
      assert(r.storyTrainer and r.available and not r.done and r.x==52 and r.y==23)
    end
    for _,stage in ipairs({2,3}) do
      local complete=rows(stage)
      assert(#complete==3 and complete[1].done and complete[2].done and complete[3].done)
    end
  end
  t.script=5
  assert(#rows(1)==0)
end

-- Losing the last fight does not reopen N's encounter.
for _,edition in ipairs({"black","white"}) do
  local ds=adapter(false)
  local p={map="zone:278",vars={},flags={}}
  local zone={script=556,actors={[4]={model=163,script=8,x=16,y=39}},triggers={}}
  for _,stage in ipairs({0,1,3,5}) do
    table.insert(zone.triggers,{var=16566,value=stage,x=14,y=stage==0 and 47 or 42,width=5,height=1})
  end
  ds.game.player,ds.game.version=p,edition
  ds.game.field={zone=function()return zone end}
  ds.world={map={id="ZONE_278"}}
  ds.unovaWorld={world={map=function()return p.map end,overview=function()return {left=0,top=0},{} end}}
  function ds:text(bank,n)
    if n==232 then return "Ghetsis" end
    assert(bank==190 and n==(edition=="white" and 586 or 587))
    return "N"
  end
  local function rows(stage)
    p.vars[16566],ds.readings=stage,{}
    return ds:areaRows({"ZONE_278"})[1]
  end
  local r=rows(0)
  assert(#r==2 and r[1].y==47 and r[2].triggerId==r[1].id and r[2].absent)
  assert(rows(1)[1].y==42 and rows(2)[1].y==39 and rows(2)[1].absent and not rows(3)[1].done)
  r=rows(5)
  assert(r[1].done and not r[2].done and not r[2].absent and r[2].label=="Ghetsis")
  p.postgame=true
  assert(rows(5)[2].done)
end

-- N waits beyond a vertical trigger in the amusement park. The
-- battle ends by the wheel, but travel must aim at the entrance.
do
  local ds=adapter(false)
  local p={map="zone:41",vars={},flags={}}
  local t={script=5,var=16526,value=0,x=22,y=12,width=1,height=5}
  ds.game.player=p
  ds.game.field={zone=function(_,key)assert(key=="zone:64");return {triggers={t}} end}
  ds.world={map={id="ZONE_41"}}
  ds.unovaWorld={world={map=function()return "zone:64" end,
    overview=function()return {left=0,top=0},{} end}}
  function ds:text(bank,n)assert(bank==190 and n==89);return "N" end
  local function opponent()
    ds.readings={}
    return ds:areaRows({"ZONE_64"})[1][1]
  end
  local r=opponent()
  assert(r.storyTrainer and r.label=="N" and r.sprite==103 and r.x==22 and r.y==14 and not r.done)
  p.vars[16526]=1
  assert(opponent().done)
  t.height=1
  assert(not opponent())
end

-- The cave shares one variable for Juniper, the bridge and N.
do
  local ds=adapter(false)
  local p={map="zone:195",vars={},flags={}}
  local t={script=4,var=16539,value=4,x=66,y=12,width=1,height=3}
  ds.game.player=p
  ds.game.field={zone=function()return {triggers={t}} end}
  ds.world={map={id="ZONE_195"}}
  ds.unovaWorld={world={map=function()return p.map end,overview=function()return {left=0,top=0},{} end}}
  function ds:text(bank,n)assert(bank==190 and n==218);return "N" end
  local function opponent(stage)
    ds.readings={}
    p.vars[16539]=stage
    return ds:areaRows({"ZONE_195"})[1][1]
  end
  assert(not opponent(3))
  local r=opponent(4)
  assert(r.storyTrainer and r.label=="N" and r.sprite==103 and r.x==66 and r.y==13 and not r.done)
  assert(opponent(5).done and not opponent(4).done)
end

-- Dragonspiral Tower's gauntlet starts by walking into the corridor.
do
  local ds=adapter(false)
  local p={map="zone:212",vars={},flags={}}
  local t={script=1,var=16551,value=7,x=13,y=10,width=1,height=5}
  ds.game.player=p
  ds.game.field={zone=function()return {triggers={t}} end}
  ds.world={map={id="ZONE_212"}}
  ds.unovaWorld={world={map=function()return p.map end,overview=function()return {left=0,top=0},{} end}}
  function ds:text(bank,n)assert(bank==190);return "Grunt "..n end
  local function wave(stage)
    ds.readings={}
    p.vars[16551]=stage
    return ds:areaRows({"ZONE_212"})[1]
  end
  assert(#wave(6)==0)
  for _,stage in ipairs({7,8,7}) do
    local rows,seen=wave(stage),{}
    assert(#rows==4)
    for _,r in ipairs(rows) do
      assert(r.storyTrainer and r.x==13 and r.y==12 and not seen[r.label])
      if r.label=="Grunt 305" then
        assert(not r.absent and not r.triggerId and r.id=="ZONE_212:story:1")
      else
        assert(r.absent and r.triggerId=="ZONE_212:story:1")
      end
      assert(r.done==(stage>7))
      seen[r.label]=true
    end
    for _,n in ipairs({305,306,313,307}) do assert(seen["Grunt "..n]) end
  end
end

-- N is a temporary museum encounter. Ordinary trainer flags do not
-- distinguish a loss from a win, and a later story stage keeps credit.
do
  local ds=adapter(false)
  local p={map="zone:20",vars={},flags={[562]=true}}
  local t={script=11,var=16530,value=1,x=644,y=582,width=1,height=1}
  ds.game.player=p
  ds.game.field={zone=function()return {triggers={t}} end}
  ds.world={map={id="ZONE_20"}}
  ds.unovaWorld={world={map=function()return "zone:16" end,
    overview=function()return {left=608,top=576},{} end}}
  function ds:text(bank,n)assert(bank==190 and n==65);return "N" end
  local function opponent()
    ds.readings={}
    return ds:areaRows({"ZONE_16"})[1][1]
  end
  assert(not opponent())
  p.vars[16530]=1
  local r=opponent()
  assert(r.storyTrainer and r.label=="N" and r.x==36 and r.y==6 and r.sprite==103 and not r.done)
  p.vars[16530]=2
  assert(opponent().done)
  ds.data.items.DOWSING_MCHN={name="Dowsing MCHN"}
  local function radar()
    ds.readings={}
    return ds:areaRows({"ZONE_16"})[2][1]
  end
  p.vars[16530]=3
  assert(not radar())
  for _,stage in ipairs({4,6}) do
    p.vars[16530]=stage
    local gift=radar()
    assert(gift.itemId=="DOWSING_MCHN" and gift.done and not gift.available)
    assert(gift.x==36 and gift.y==11 and opponent().done)
  end
  t.script=12
  assert(not opponent())
end

-- Lenora gives one version-specific stone when the player returns.
do
  local ds=adapter(false)
  local p={map="zone:16",vars={},flags={}}
  local t={script=12,var=16530,value=6,x=640,y=586,width=9,height=1}
  ds.game.player=p
  ds.game.field={zone=function()return {triggers={t}} end}
  ds.world={map={id="ZONE_16"}}
  ds.unovaWorld={world={map=function()return p.map end,overview=function()return {left=608,top=576},{} end}}
  ds.data.items.LIGHT_STONE={name="Light Stone"}
  ds.data.items.DARK_STONE={name="Dark Stone"}
  local function card(stage)
    ds.readings={}
    p.vars[16530]=stage
    return ds:areaRows({"ZONE_16"})[2][1]
  end
  for version,item in pairs({black="LIGHT_STONE",white="DARK_STONE"}) do
    ds.game.version=version
    assert(not card(5))
    local row=card(6)
    assert(row.itemId==item and row.available and row.x==36 and row.y==10)
    local x,y,v,n=ds:unovaGiftTrigger(row)
    assert(x==644 and y==586 and v==16530 and n==6)
    row.itemId=item=="LIGHT_STONE" and "DARK_STONE" or "LIGHT_STONE"
    assert(not ds:unovaGiftTrigger(row))
    assert(card(7).done and not card(8).available)
  end
end

-- Only four of the eight Cold Storage grunts fight the player. They
-- may be challenged in any order and disappear after the last battle.
do
  local ds=adapter(false)
  local p={map="zone:192",vars={[16523]=2},flags={}}
  local actors={}
  for _,id in ipairs({0,1,5,6,7,8,9,10}) do
    actors[id]={id=id,script=id+1,x=id,y=10,model=98}
  end
  ds.game.player=p
  ds.game.field={zone=function(_,map)assert(map=="zone:193");return {actors=actors} end,
    actors=function()return p.flags[626] and {} or {actors[5],actors[7],actors[9],actors[10]} end}
  ds.world={map={id="ZONE_192"}}
  ds.unovaWorld={world={map=function()return "zone:193" end,
    overview=function()return {left=0,top=0},{} end}}
  function ds:text(_,n)return tostring(n) end
  local function rows()
    ds.readings={}
    return ds:areaRows({"ZONE_193"})[1]
  end
  local r=rows()
  assert(#r==4 and not r[1].available)
  p.vars[16523]=3
  for _,row in ipairs(rows()) do assert(row.available and not row.done) end
  for i,flag in ipairs({285,282,284,283}) do
    p.flags[flag]=true
    p.vars[16523]=3+i
    r=rows()
    assert(#r==4)
    for n,id in ipairs({81,278,276,610}) do
      assert(r[n].label==tostring(id) and r[n].done==(p.flags[281+n]==true))
    end
  end
  p.flags[626]=true
  p.vars[16523]=8
  r=rows()
  assert(#r==4)
  for _,row in ipairs(r) do assert(row.done and row.absent) end
end

-- Nacrene library wins are independent of reading the next book.
do
  local ds=adapter(false)
  local p={map="zone:18",vars={[16522]=3},flags={},badges={}}
  local a={id=0,script=6,x=6,y=3,model=74}
  local b={id=2,script=5,x=13,y=11,model=16}
  local leader={id=0,script=2,x=5,y=10,model=86}
  local library={actors={[0]=a,[2]=b},triggers={{var=16522,script=3,value=0,x=8,y=29}}}
  local gym={actors={[0]=leader}}
  ds.game.player=p
  ds.game.field={zone=function(_,id)return id=="zone:18" and library or gym end,
    actors=function(_,probe)if probe.map=="zone:18" then return {a,b} end
      return p.flags[564] and {} or {leader} end}
  ds.world={map={id="ZONE_18"}}
  ds.unovaWorld={world={map=function(_,id)return id=="ZONE_18" and "zone:18" or "zone:19" end,
    overview=function()return {left=0,top=0},{} end}}
  function ds:text(_,n)return ({[88]="Satomi",[87]="Lydia",[21]="Lenora"})[n] end
  ds.data.items.FRESH_WATER={name="Fresh Water"}
  ds.data.items.TM67={name="TM67"}
  local function gymRows(id)
    ds.readings={}
    return ds:areaRows({id or "ZONE_18"})
  end
  p.vars[16522]=2
  gymRows()
  ds:noteMarkers("ZONE_18",ds.readings.ZONE_18.rows)
  local key=ds.progressKey or 0
  p.vars[16522]=3
  local previous=ds.readings
  local rows=gymRows()
  local current=ds.readings.ZONE_18.rows
  ds.readings=previous
  ds:noteMarkers("ZONE_18",current)
  assert(ds.progressKey==key+1)
  ds:noteMarkers("ZONE_18",current)
  assert(ds.progressKey==key+1)
  assert(rows[1][1].available and rows[1][2].status=="LATER" and rows[2][1].done)
  p.vars[16522],p.flags[128],a.x=6,true,7
  rows=gymRows()
  assert(rows[1][1].done and rows[1][1].x==7 and rows[1][2].available and not rows[1][2].done)
  p.flags[129]=true
  assert(gymRows()[1][2].done)
  p.vars[16522]=7
  assert(not gymRows("ZONE_19")[1][1].done)
  p.flags[564],p.badges[2],p.vars[16524]=true,true,1
  rows=gymRows("ZONE_19")
  assert(rows[1][1].absent and rows[1][1].done and rows[2][1].itemId=="TM67")
end

-- Skyla is a scripted battle. Award the TM only after the handoff.
do
  local ds=adapter(false)
  local p={map="zone:108",vars={[16537]=1},flags={},badges={}}
  local leader={id=1,script=5,x=15,y=5,model=90}
  ds.game.player=p
  ds.game.field={zone=function()return {actors={[1]=leader}} end,
    actors=function()return {leader} end}
  ds.world={map={id="ZONE_108"}}
  ds.unovaWorld={world={map=function()return p.map end,overview=function()return {left=0,top=0},{} end}}
  function ds:text(_,n)if n==25 then return "Skyla" end end
  ds.data.items.TM62={name="TM62"}
  local function gym()
    ds.readings={}
    return ds:areaRows({"ZONE_108"})
  end
  local rows=gym()
  assert(rows[1][1].label=="Skyla" and not rows[1][1].done and not rows[2][1])
  p.badges[6]=true
  rows=gym()
  assert(rows[1][1].done and not rows[2][1])
  p.vars[16537]=2
  rows=gym()
  assert(rows[2][1].itemId=="TM62" and rows[2][1].done)
end

-- Route 9's pitcher gives TM56 automatically on entry.
do
  local ds=adapter(false)
  local p={map="zone:348",vars={},flags={},inventory={}}
  local pitcher={id=8,script=5,x=337,y=171,model=57}
  ds.game.player=p
  ds.game.field={zone=function()return {actors={[8]=pitcher}} end,
    actors=function()return {pitcher} end}
  ds.world={map={id="ZONE_348"}}
  ds.unovaWorld={world={map=function()return p.map end,overview=function()return {left=320,top=160},{} end}}
  ds.data.items.TM56={name="TM56"}
  assert(not ds:areaRows({"ZONE_348"})[2][1])
  p.inventory[383],ds.readings=1,{}
  local rows=ds:areaRows({"ZONE_348"})[2]
  assert(#rows==1 and rows[1].itemId=="TM56" and rows[1].done and not rows[1].available)
  assert(rows[1].actorId=="ZONE_348_obj_8" and rows[1].mapVisible==false)
  assert(rows[1].x==17 and rows[1].y==11)
end

-- Hugo changes position on the dragon after the approach battle.
do
  local ds=adapter(false)
  local p={map="zone:121",vars={},flags={},defeatedTrainers={}}
  local hugo={id=9,script=12,x=1,y=0,rail=40,model=32}
  ds.game.player=p
  ds.game.field={zone=function()return {actors={[9]=hugo}} end,actors=function()return {hugo} end}
  ds.world={map={id="ZONE_121"}}
  ds.unovaWorld={world={map=function()return p.map end,overview=function()return {left=0,top=0},{} end}}
  ds.unovaRails={spot=function(_,probe,x,y,rail)
    assert(probe==p and y==0 and rail==40)
    return 32,38-x
  end}
  function ds:text(_,n)assert(n==274) return "Hugo" end
  local row=ds:areaRows({"ZONE_121"})[1][1]
  assert(row.label=="Hugo" and row.x==32 and row.y==37 and not row.done)
  hugo.x,p.defeatedTrainers[274],ds.readings=3,true,{}
  row=ds:areaRows({"ZONE_121"})[1][1]
  assert(row.y==35 and row.done)
end

-- League wins are per challenge, independently of any old trainer wins.
for i,n in ipairs({228,230,229,231}) do
  local ds=adapter(false)
  local id="ZONE_"..(139+i)
  local p={map="zone:"..(139+i),flags={},vars={},defeatedTrainers={[n]=true}}
  local a={id=0,kind="actor",script=1,x=15,y=({8,8,10,6})[i],model=92+i}
  ds.game.player=p
  ds.game.field={zone=function()return {actors={[0]=a}} end,actors=function()return {a} end}
  ds.world={map={id=id}}
  ds.unovaWorld={world={map=function()return p.map end,overview=function()return {left=0,top=0},{} end}}
  function ds:text(_,trainer) assert(trainer==n) return "Elite Four" end
  local function check(done)
    ds.readings={}
    local rows=ds:areaRows({id})[1]
    assert(#rows==1 and rows[1].x==15 and rows[1].y==a.y and rows[1].done==done)
  end
  check(false)
  p.flags[0x968+i]=true
  check(true)
  p.flags[0x968+i]=nil
  check(false)
end

-- The Opelucid leader is a textureless actor with a version-specific battle.
for version,info in pairs({black={133,"Drayden",180},white={132,"Iris",92}}) do
  local ds=adapter(false)
  local p={map="zone:121",vars={},flags={},badges={},inventory={}}
  local leader={id=4,kind="actor",script=1,x=27,y=2,model=162,texture=0}
  ds.game.player,ds.game.version=p,version
  ds.game.field={zone=function()return {actors={[4]=leader}} end,
    actors=function()return {leader} end}
  ds.world={map={id="ZONE_121"}}
  ds.unovaWorld={world={map=function()return p.map end,overview=function()return {left=0,top=0},{} end}}
  function ds:text(_,n)assert(n==info[1]) return info[2] end
  ds.data.items.TM82={name="TM82"}
  local rows=ds:areaRows({"ZONE_121"})
  assert(rows[1][1].label==info[2] and not rows[1][1].done)
  local targets=dofile("mod/kanto_gear/runtime/field_targets.lua")({},{},{})
  local x,y,sprite=targets.unovaActor(ds,p,nil,leader)
  assert(x==27 and y==2 and sprite==info[3])
  leader.hidden=true
  assert(not targets.unovaActor(ds,p,nil,leader))
  leader.hidden,p.badges[8],ds.readings=nil,true,{}
  rows=ds:areaRows({"ZONE_121"})
  assert(rows[1][1].done and not rows[2][1])
  p.inventory[409],ds.readings=1,{}
  rows=ds:areaRows({"ZONE_121"})
  assert(rows[2][1].done and rows[2][1].itemId=="TM82")
end

-- The Freeze Badge is awarded before TM79. Keep the leader in the
-- checklist even while he is away from the gym during the next scene.
do
  local ds=adapter(false)
  local p={map="zone:114",vars={},flags={},badges={},inventory={}}
  local leader={id=11,script=1,x=17,y=14,model=91}
  ds.game.player=p
  ds.game.field={zone=function()return {actors={[11]=leader}} end,
    actors=function()return p.flags[580] and {} or {leader} end}
  ds.world={map={id="ZONE_114"}}
  ds.unovaWorld={world={map=function()return p.map end,overview=function()return {left=0,top=0},{} end}}
  function ds:text(_,n)if n==131 then return "Brycen" end end
  ds.data.items.TM79={name="TM79"}
  local function gym()
    ds.readings={}
    return ds:areaRows({"ZONE_114"})
  end
  local rows=gym()
  assert(rows[1][1].label=="Brycen" and not rows[1][1].done and not rows[2][1])
  p.badges[7]=true
  rows=gym()
  assert(rows[1][1].done and not rows[2][1])
  p.inventory[406],p.flags[580]=1,true
  rows=gym()
  assert(rows[1][1].done and rows[2][1].itemId=="TM79" and rows[2][1].done)
end

-- Recruiting either dancer first must leave the other battle available.
-- The coin belongs to the fountain, Flash to the alley trigger.
do
  local ds=adapter(false)
  local p={map="zone:30",vars={},flags={},defeatedTrainers={}}
  local leader={id=0,model=55,script=1,flag=0,x=15,y=17}
  local event={script=5,var=16574,value=0,x=14,y=49,width=5,height=1}
  local zones={
    ["zone:30"]={actors={[0]=leader}},
    ["zone:35"]={actors={[3]={model=55,script=6,flag=700,x=14,y=38}},triggers={event}},
    ["zone:37"]={actors={[1]={model=55,script=2,flag=701,x=17,y=22}}},
  }
  ds.game.player=p
  ds.game.field={zone=function(_,map)return zones[map] end,actors=function()return {leader} end}
  ds.world={map={id="ZONE_30"}}
  ds.unovaWorld={world={map=function(_,id)return "zone:"..id:sub(6) end,
    overview=function()return {left=0,top=0},{} end}}
  function ds:text(_,n)return tostring(n)end
  ds.data.items.TM70={name="TM70"}
  ds.data.items.AMULET_COIN={name="Amulet Coin"}
  local function rows(n)
    ds.readings={}
    return ds:areaRows({"ZONE_"..n})
  end
  assert(not rows(35)[1][1].available and not rows(37)[1][1].available)
  p.vars[16580],p.defeatedTrainers[600]=2,true
  assert(rows(30)[1][1].done and #rows(30)[2]==0)
  for _,n in ipairs({35,37}) do
    p.vars[16580],p.flags[700],p.flags[701]=3,n==35,n==37
    local won,other=rows(n)[1][1],rows(72-n)[1][1]
    assert(won.absent and won.done and other.available and not other.absent and not other.done)
  end
  local flash=rows(35)[2][1]
  local x,y=ds:unovaGiftTrigger(flash)
  assert(x==16 and y==49 and flash.stepGift and flash.itemId=="TM70")
  p.vars[16574]=1
  assert(rows(35)[2][1].done and not ds:unovaGiftTrigger(flash))
  p.flags[700],p.vars[16580]=true,4
  local coin=rows(30)[2][1]
  assert(coin.available and ds:unovaGiftActor(coin)==leader)
  p.vars[16580]=5
  assert(rows(30)[2][1].done and not ds:unovaGiftActor(coin))
end

-- Castelia's three street triggers lead to one battle. The Grunt
-- disappears with the group after the win.
do
  local ds=adapter(false)
  local p={map="zone:31",vars={},flags={}}
  local id="ZONE_31"
  local a={id=2,script=15,flag=796,x=9,y=33}
  local t={script=8,var=16559,value=2}
  local zone={actors={[2]=a},triggers={t,t,t}}
  local source={}
  ds.game.player=p
  ds.game.field={zone=function()return zone end,actors=function()
    return p.flags[796] and {} or {a}
  end}
  ds.world={map={id=id}}
  ds.unovaWorld={world={map=function()return p.map end,overview=function()
    return {left=1,top=16},source
  end}}
  function ds:text(_,n)return tostring(n)end
  local function trainers(stage)
    p.vars[16559]=stage
    p.flags[796]=stage~=2
    ds.readings={}
    return ds:areaRows({id})[1]
  end
  assert(#trainers(1)==0)
  local rows=trainers(2)
  assert(#rows==1 and rows[1].label=="552" and not rows[1].done and not rows[1].absent)
  assert(rows[1].x==8 and rows[1].y==17)
  rows=trainers(3)
  assert(#rows==1 and rows[1].done and rows[1].absent)
  source[1]={kind="trainer",trainerId=552,x=9,y=33}
  assert(#trainers(2)==1)
end

-- The Smoke Ball appears only after returning Munna. The berry and
-- ball have distinct receipts even if neither remains in the bag.
do
  local ds=adapter(false)
  local p={map="zone:31",vars={},flags={}}
  local id="ZONE_56"
  local a={id=9,model=110,x=5,y=4,script=2,flag=843}
  local zone={script=112,actors={[9]=a}}
  ds.game.player=p
  ds.game.field={zone=function()return zone end}
  ds.world={map={id="ZONE_31"}}
  ds.unovaWorld={world={map=function()return "zone:56" end,overview=function()
    return {left=0,top=0},{}
  end}}
  ds.data.items.YACHE_BERRY={name="Yache Berry"}
  ds.data.items.SMOKE_BALL={name="Smoke Ball"}
  local function items()
    ds.readings={}
    return ds:areaRows({id})[2]
  end
  p.vars[16601]=1
  assert(#items()==0)
  p.vars[16601]=2
  local rows=items()
  assert(#rows==2 and rows[1].itemId=="YACHE_BERRY" and rows[1].done)
  assert(rows[2].id=="ZONE_56_obj_9" and rows[2].itemId=="SMOKE_BALL" and not rows[2].done)
  p.flags[843]=true
  assert(items()[2].done)
  a.script=3
  assert(#items()==0)
end

-- Castelia Gym switch progress survives the room resetting. Only
-- the two real trainer switches count, even with repeated triggers.
do
  local ds=adapter(false)
  local p={map="zone:29",vars={[16599]=1},flags={},badges={}}
  local id="ZONE_29"
  local t={script=15,var=16392,value=0,x=38,y=25}
  local zone={actors={[7]={script=18},[8]={script=19},[9]={script=20,x=32,y=4}},
    triggers={t,t,{script=16,var=16393,value=0,x=20,y=29},{script=7,var=16384,value=0}}}
  ds.game.player=p
  ds.game.field={zone=function()return zone end}
  ds.world={map={id=id}}
  ds.unovaWorld={world={map=function()return p.map end,overview=function()
    return {left=0,top=0},{}
  end}}
  function ds:text(_,n)return tostring(n)end
  ds.data.items.TM76={name="TM76"}
  local function read()
    ds.readings={}
    return ds:areaRows({id})
  end
  p.vars[16392]=1
  local rows=read()[1]
  assert(#rows==3 and rows[1].storyTrainer and rows[1].x==38 and rows[1].y==25 and not rows[1].done)
  assert(rows[2].label=="200" and rows[2].storyTrainer and rows[3].label=="22" and not rows[3].done)
  p.vars[16392],p.flags[130]=0,true
  rows=read()[1]
  assert(rows[1].done and not rows[2].done)
  p.flags[131],p.badges[3]=true,true
  assert(#read()[2]==0)
  p.vars[16559]=4
  local result=read()
  assert(result[1][2].done and result[1][3].done and result[2][1].itemId=="TM76" and result[2][1].done)
end

-- Roller coaster passengers start at the platform. Neither an open
-- switch nor the presence of the leader is a victory receipt.
do
  local ds=adapter(false)
  local p={map="zone:63",vars={},flags={},badges={}}
  local zone={actors={[0]={model=17},[4]={model=13},[5]={model=88,script=1,x=28,y=4}}}
  ds.game.player=p
  ds.game.field={zone=function()return zone end}
  ds.world={map={id="ZONE_63"}}
  ds.unovaWorld={world={map=function()return p.map end,overview=function()
    return {left=0,top=0},{}
  end}}
  function ds:text(_,n)return tostring(n)end
  local key="src.core.game5.field.Coaster"
  local old=package.loaded[key]
  package.loaded[key]={load=function()
    return {tracks={{trainer={slot=1,actor=4,station=3}},{trainer={slot=2,actor=0,station=5}}},
      stations={[3]={x=16,y=15},[5]={x=49,y=40}}}
  end,trainerDefeated=function(player,slot)return player.flags[115+slot]==true end}
  ds.data.items.TM72={name="TM72"}
  local function read()
    ds.readings={}
    return ds:areaRows({"ZONE_63"})
  end
  local trainers=read()[1]
  assert(#trainers==3 and trainers[1].label=="67" and trainers[1].storyTrainer)
  assert(trainers[1].x==16 and trainers[1].y==15 and not trainers[1].done)
  assert(trainers[2].x==49 and trainers[2].y==40 and trainers[2].label=="69")
  assert(trainers[3].label=="23" and not trainers[3].done)
  p.flags[116]=true
  trainers=read()[1]
  assert(trainers[1].done and not trainers[2].done)
  p.flags[117],p.badges[4]=true,true
  assert(#read()[2]==0)
  p.vars[16531]=1
  local result=read()
  assert(result[1][2].done and result[1][3].done and result[1][3].absent)
  assert(result[2][1].itemId=="TM72" and result[2][1].done)
  package.loaded[key]=old
end

-- Pinwheel progress uses the pursuit stage even after all four
-- actors disappear. A ranger's berry stays recorded after use.
do
  local ds=adapter(false)
  local p={map="zone:155",vars={[16525]=2},flags={}}
  local binary="src.import.gen5.Binary"
  local old=package.loaded[binary]
  package.loaded[binary]={reader=function(r)return r end}
  local reads=0
  ds.game.cart={member=function(_,path,n)
    assert(path=="a/0/9/2")
    reads=reads+1
    return {size=20,u8=function(i)assert(i==1);return n==26 and 24 or n==186 and 25 or 1 end,
      u16=function(i)assert(i==18);return n==26 and 150 or 149 end}
  end}
  ds.records={name=function(_,kind,n)
    assert(kind=="item")
    return n==150 and "CHESTO_BERRY" or "CHERI_BERRY"
  end}
  local zone={actors={},triggers={}}
  for i,spec in ipairs({{24,16,13},{25,18,17},{5,20,19},{26,2000,21}}) do
    zone.actors[spec[1]]={id=spec[1],script=spec[2],flag=549,x=i,y=10}
    zone.triggers[i]={script=spec[3],var=16554,value=i-1,x=43,y=33}
  end
  ds.game.player=p
  ds.game.field={zone=function()return zone end,actors=function()
    return p.flags[549] and {} or {zone.actors[24],zone.actors[25],zone.actors[5],zone.actors[26]}
  end}
  ds.world={map={id="ZONE_155"}}
  ds.unovaWorld={world={map=function()return "zone:155" end,overview=function()
    return {left=0,top=0},{{kind="trainer",trainerId=26,x=6,y=7,defeated=true}}
  end}}
  function ds:text(_,n)return tostring(n)end
  ds.data.items.CHESTO_BERRY={name="Chesto Berry"}
  ds.data.items.MOON_STONE={name="Moon Stone"}
  for stage=0,4 do
    p.vars[16554]=stage
    p.flags[549]=stage==4
    ds.readings={}
    local rows=ds:areaRows({"ZONE_155"})
    assert(#rows[1]==5 and rows[2][1].itemId=="CHESTO_BERRY" and rows[2][1].done)
    for i,n in ipairs({295,309,296,297}) do
      local row=rows[1][i+1]
      assert(row.label==tostring(n) and row.done==(stage>=i))
      assert(row.available==(stage+1>=i) and row.absent==(stage==4))
    end
    if stage==4 then assert(rows[2][2].itemId=="MOON_STONE" and rows[2][2].done)
    else assert(#rows[2]==1) end
  end
  assert(reads==1)
  ds.data.items.CHERI_BERRY={name="Cheri Berry"}
  ds.world.map.id="ZONE_331"
  p.map="zone:331"
  local ranger={kind="trainer",trainerId=186,x=7,y=4,defeated=true}
  ds.unovaWorld.world.map=function()return p.map end
  ds.unovaWorld.world.overview=function()
    return {left=0,top=0},{ranger,ranger,{kind="trainer",trainerId=1,x=2,y=3,defeated=true}}
  end
  for _,won in ipairs({true,false,true}) do
    ranger.defeated=won
    ds.readings={}
    local items=ds:areaRows({"ZONE_331"})[2]
    assert(#items==(won and 1 or 0))
    if won then assert(items[1].itemId=="CHERI_BERRY" and items[1].done) end
  end
  assert(reads==3)
  package.loaded[binary]=old
end

-- Route 3 Heal Balls are a single story receipt, not a bag count.
do
  local ds=adapter(false)
  local id="ZONE_321"
  local p={map="zone:324",vars={[16533]=3},flags={}}
  local actor={id=6,script=9,flag=572,x=720,y=563,model=134}
  local zone={actors={[6]=actor},triggers={{var=16533,value=4,script=11,x=715,y=565}}}
  ds.game.player=p
  ds.game.field={zone=function() return zone end,actors=function() return {actor} end}
  ds.world={map={id="ZONE_324"}}
  ds.unovaWorld={world={map=function() return "zone:321" end,
    overview=function() return {left=672,top=544},{} end}}
  ds.data.items.HEAL_BALL={name="Heal Ball"}
  local function reward()
    ds.readings={}
    return ds:areaRows({id})[2][1]
  end
  local row=reward()
  assert(row.dsGift and row.status=="LATER" and not row.available and not row.done)
  p.vars[16533]=4
  row=reward()
  assert(row.available and row.label=="Heal Ball x3" and row.x==43 and row.y==22)
  assert(p.map=="zone:324" and ds:unovaGiftActor(row)==actor)
  p.map="zone:321"
  assert(reward().x==48)
  actor.hidden=true
  assert(not ds:unovaGiftActor(row) and not reward().available)
  actor.hidden=nil
  p.flags[572]=true
  assert(not reward().done and not ds:unovaGiftActor(row))
  p.vars[16533]=5
  assert(reward().done and not reward().mapVisible and not ds:unovaGiftActor(row))
  zone.triggers[1].script=42
  assert(not reward())
end

-- Only complete common-gift scripts may advertise a reward. Keep actor
-- positions and flags live even when the script metadata is reused.
do
  local key="src.import.gen5.Binary"
  local old=package.loaded[key]
  local data={[0]=0x2e,[66]=0xcc,[68]=0x8006,[70]=28,[72]=2800,[102]=48,[104]=47,[106]=2}
  for i=0,6 do
    data[2+i*4],data[4+i*4]=9,32768+i
    data[98-i*4],data[100-i*4]=10,32768+i
  end
  for i,n in ipairs({17,3,132,0,1,1}) do
    local offset=30+(i-1)*6
    data[offset],data[offset+2],data[offset+4]=42,32767+i,n
  end
  local r={size=118,s32=function(offset) assert(offset==4);return 2 end,
    u16=function(offset) if offset==8 then return 0xfd13 end;return data[offset-10] or 0 end}
  package.loaded[key]={reader=function() return r end}
  local ds=adapter(false)
  local id="ZONE_317"
  local p={map="route",flags={}}
  local a={id=0,script=2,x=794,y=703,model=8,flag=0}
  local loads=0
  ds.game.player=p
  ds.game.cart={member=function() loads=loads+1 end}
  ds.game.field={zone=function() return {list={a},script=634} end,actors=function() return {a} end}
  ds.records={name=function(_,kind,n) assert(kind=="item" and n==17);return "POTION" end}
  ds.data.items.POTION={name="Potion"}
  ds.world={map={id=id}}
  ds.unovaWorld={world={map=function() return "route" end,
    overview=function() return {left=736,top=672},{} end}}
  local function scan()
    ds.readings={}
    return ds:areaRows({id})[2][1]
  end
  local row=scan()
  assert(row.label=="Potion x3" and row.available and row.x==58 and ds:unovaGiftActor(row)==a)
  a.x=796
  assert(scan().x==60 and loads==1)
  p.potionGift=true
  assert(scan().done and not ds:unovaGiftActor(row))
  p.potionGift,p.flags[132]=nil,true
  assert(scan().done and not ds:unovaGiftActor(row))
  p.flags[132],ds.unovaGifts=nil,nil
  data[40]=0x8001
  assert(not scan())
  data[40],data[72],ds.unovaGifts=3,2811,nil
  assert(not scan())
  data[72],r.size,ds.unovaGifts=2800,117,nil
  assert(not scan())
  package.loaded[key]=old
end

-- The Nugget brothers share a single receipt for two items.
do
  local key="src.import.gen5.Binary"
  local old=package.loaded[key]
  package.loaded[key]={reader=function()return {size=10,u16=function(i)return i==8 and 0xfd13 or 0 end,s32=function()return 0 end} end}
  local ds=adapter(false)
  local p={map="zone:196",flags={}}
  local pair={{id=0,script=2,x=40,y=52,model=24,flag=0},{id=1,script=1,x=41,y=52,model=24,flag=0}}
  ds.game.player=p
  ds.game.cart={member=function()return {} end}
  ds.game.field={zone=function()return {list=pair,script=392}end,actors=function()return pair end}
  ds.records={name=function(_,kind,n)assert(kind=="item" and n==92);return "NUGGET" end}
  ds.data.items.NUGGET={name="Nugget"}
  ds.world={map={id="ZONE_196"}}
  ds.unovaWorld={world={map=function()return p.map end,overview=function()return {left=0,top=0},{} end}}
  local function card()
    ds.readings={}
    local items=ds:areaRows({"ZONE_196"})[2]
    assert(#items==1)
    return items[1]
  end
  local row=card()
  assert(row.label=="Nugget x2" and row.available and ds:unovaGiftActor(row)==pair[2])
  p.flags[169]=true
  assert(card().done and not ds:unovaGiftActor(row))
  -- The Relic Castle backpacker offers a choice, not two pickups.
  p.map="zone:160"
  ds.world.map.id="ZONE_160"
  local backpacker={id=3,script=3,x=9,y=17,model=49,flag=0}
  ds.game.field={zone=function()return {list={backpacker},script=320}end,
    actors=function()return {backpacker}end}
  local function fossils()
    ds.readings={}
    return ds:areaRows({"ZONE_160"})[2]
  end
  local rows=fossils()
  assert(#rows==1 and rows[1].label=="Fossil" and ds:unovaGiftActor(rows[1])==backpacker)
  p.flags[145]=true
  assert(fossils()[1].done and not ds:unovaGiftActor(rows[1]))
  ds.unovaGifts=nil
  backpacker.script=4
  assert(#fossils()==0)
  -- The castle's first Ultra Ball counts even with other balls in the bag.
  p.map,ds.world.map.id="zone:272","ZONE_272"
  local grunt={id=3,script=4,x=5,y=6,model=99,flag=0}
  ds.game.field={zone=function()return {list={grunt},script=544}end,
    actors=function()return {grunt}end}
  ds.records.name=function(_,kind,n)assert(kind=="item" and n==2);return "ULTRA_BALL" end
  ds.data.items.ULTRA_BALL={name="Ultra Ball"}
  local function balls()
    ds.readings={}
    return ds:areaRows({"ZONE_272"})[2]
  end
  p.inventory={[2]=14}
  local gift=balls()[1]
  assert(gift.label=="Ultra Ball" and not gift.done and ds:unovaGiftActor(gift)==grunt)
  p.flags[362],p.inventory[2]=true,0
  assert(#balls()==1 and balls()[1].done and not ds:unovaGiftActor(gift))
  grunt.script,ds.unovaGifts=3,nil
  assert(#balls()==0)
  -- Rood is hidden before the first clear and after Looker takes him away.
  p.map,ds.world.map.id="zone:387","ZONE_387"
  local rood={id=9,script=1,x=616,y=758,model=191,flag=708}
  ds.game.field={zone=function()return {list={rood},script=774}end,
    actors=function()return {rood} end}
  ds.records.name=function(_,kind,n)assert(kind=="item" and n==359);return "TM32" end
  ds.data.items.TM32={name="TM32"}
  local function sage()
    ds.readings={}
    return ds:areaRows({"ZONE_387"})[2]
  end
  p.postgame,p.flags[708]=false,true
  local locked=sage()[1]
  assert(not locked.done and not locked.available and not ds:unovaGiftActor(locked))
  p.postgame,p.flags[708]=true,nil
  local ready=sage()[1]
  assert(ready.itemId=="TM32" and ready.available and ds:unovaGiftActor(ready)==rood)
  p.flags[708]=true
  assert(sage()[1].done and not ds:unovaGiftActor(ready))
  rood.model,ds.unovaGifts=190,nil
  assert(#sage()==0)
  -- The Dreamyard sage uses a step event, not the nearby actor.
  p.map,ds.world.map.id="zone:152","ZONE_152"
  local event={script=8,var=16610,value=0,width=1,height=1,x=51,y=53}
  ds.game.field={zone=function()return {triggers={event},actors={}}end,actors=function()return {}end}
  ds.data.items.TM75={name="TM75"}
  local function dream()
    ds.readings={}
    return ds:areaRows({"ZONE_152"})[2]
  end
  p.postgame,p.vars=false,{}
  assert(#dream()==0)
  p.postgame=true
  local card=dream()[1]
  local x,y=ds:unovaGiftTrigger(card)
  assert(card.stepGift and card.available and x==51 and y==53)
  p.vars[16610]=1
  assert(dream()[1].done and not ds:unovaGiftTrigger(card))
  event.script=7
  assert(#dream()==0)
  local bronius={id=5,script=1,model=188,flag=706,x=16,y=49}
  ds.game.field={zone=function()return {list={bronius},script=394}end,actors=function()return {bronius}end}
  ds.records.name=function(_,_,n)assert(n==396);return "TM69" end
  ds.data.items.TM69={name="TM69"}
  function ds:text(_,n) assert(n==599 or n==597);return "Grunt" end
  p.map,ds.world.map.id="zone:197","ZONE_197"
  local function cave()
    ds.readings={}
    return ds:areaRows({"ZONE_197"})
  end
  p.postgame,p.flags[706]=false,true
  assert(#cave()[1]==0 and not cave()[2][1].done)
  p.postgame,p.flags[706]=true,nil
  local active=cave()
  assert(#active[1]==2 and active[1][2].triggerId==active[1][1].id)
  assert(active[2][1].battleId==active[1][1].id and ds:unovaGiftActor(active[2][1])==bronius)
  p.flags[706]=true
  local complete=cave()
  assert(complete[1][1].done and complete[1][2].done and complete[2][1].done)
  assert(not ds:unovaGiftActor(active[2][1]))
  package.loaded[key]=old
end

-- Stamp scans share the terrain reader's marker coordinates but never
-- sample the tile grid when Game5 exposes its native overview.
do
  local ds=adapter(false)
  local fallback=0
  ds.world={map={id="ZONE_4"}}
  ds.readMap=function()
    fallback=fallback+1
    return {},{{kind="warp",x=5,y=6}}
  end
  local source={{kind="hidden",x=55,y=-4,taken=true,item="POTION"},{kind="trainer",x=56,y=0,defeated=true}}
  ds.unovaWorld={world={
    map=function(g,id) return id=="ZONE_4" and "room" end,
    overview=function(g,map,all)
      assert(g==ds.game and map=="room" and all)
      return {left=48,top=-8,at=function()error("unexpected tile read")end},source
    end}}
  local rows=ds:reading("ZONE_4")
  assert(fallback==0 and rows[1].x==7 and rows[1].y==4 and rows[1].item=="POTION")
  assert(rows[2].x==8 and rows[2].y==8 and ds.readings.ZONE_4.done==2)
  assert(source[1].x==55 and source[1].y==-4 and ds:reading("ZONE_4")==rows)
  assert(ds:reading("unknown")[1].kind=="warp" and fallback==1)
end

-- Juniper's gift is tied to the completed scene, not the ball count.
do
  local ds=adapter(false)
  local p={map="zone:120",vars={[16568]=1},badges={[8]=true},inventory={[1]=1}}
  ds.game.player=p
  ds.world={map={id="ZONE_120"}}
  ds.data.items.MASTER_BALL={name="Master Ball"}
  ds.unovaWorld={world={map=function()return p.map end,overview=function()return {left=384,top=128},{} end}}
  assert(not ds:areaRows({"ZONE_120"})[2][1])
  p.vars[16568],p.inventory[1],ds.readings=2,nil,{}
  local rows=ds:areaRows({"ZONE_120"})[2]
  assert(#rows==1 and rows[1].itemId=="MASTER_BALL" and rows[1].done)
  assert(not rows[1].available and rows[1].mapVisible==false)
end

-- The two pairs of Opelucid signs share tiles and receipts.
do
  local ds=adapter(false)
  local function sign(n,x,y,item)
    return {kind="hidden",id="ZONE_120_hidden_"..n,x=x,y=y,item=item}
  end
  local source={sign(6,428,179,"MAX_REPEL"),sign(7,419,148,"ULTRA_BALL"),
    sign(8,419,148,"ULTRA_BALL"),sign(9,428,179,"MAX_REPEL")}
  ds.world={map={id="ZONE_120"}}
  ds.unovaWorld={world={map=function()return "zone:120" end,
    overview=function()return {left=384,top=128},source end}}
  local rows=ds:reading("ZONE_120")
  assert(#rows==2 and rows[1].id==source[1].id and rows[2].id==source[2].id)
  assert(rows[1].x==44 and rows[2].y==20 and #source==4)
  source[3].x,source[4].item,ds.readings=420,"REPEL",{}
  assert(#ds:reading("ZONE_120")==4)
  for _,pair in ipairs({{240,1,3},{370,3,10},{387,2,3}}) do
    local id="ZONE_"..pair[1]
    source={sign(0,400,159,"PEARL"),sign(1,400,159,"PEARL"),sign(2,401,159,"PEARL")}
    source[1].id=id.."_hidden_"..pair[2]
    source[2].id=id.."_hidden_"..pair[3]
    source[3].id=id.."_hidden_12"
    local kept=ds:reading(id)
    assert(#kept==2 and kept[1].id==source[1].id and kept[2].id==source[3].id)
  end
  local progress=dofile("mod/kanto_gear/features/achievements.lua")
  source={sign(4,730,589,"RARE_CANDY"),sign(5,690,578,"RARE_CANDY")}
  for i,r in ipairs(source) do r.id="ZONE_321_hidden_"..(i+3) end
  local candies=ds:areaRows({"ZONE_321"})[3]
  assert(#candies==2 and candies[1].x~=candies[2].x)
  assert(progress.section(candies,3,{save=ds.save}).total==1)
  candies[1].done,candies[2].done=true,true
  assert(progress.section(candies,2,{save=ds.save}).done==1)
  ds.game.player.flags={}
  local ball={kind="hidden",item="ULTRA_BALL",id="ZONE_152_hidden_1",taken=false}
  ds:noteMarkers("ZONE_152",{ball})
  ds:noteMarkers("ZONE_321",{})
  assert(ds.readings.ZONE_152)
  ds.game.player.flags[903]=true
  ds:noteMarkers("ZONE_321",{})
  assert(not ds.readings.ZONE_152)
  ds:noteMarkers("ZONE_321",{{id="ZONE_321_hidden_3",item="ULTRA_BALL",taken=true}})
  ds.game.player.flags[903]=nil
  ds:noteMarkers("ZONE_152",{ball})
  assert(not ds.readings.ZONE_321)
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
do
  local now={weekday=5,hour=19,minute=15,period="EVENING",season="SUMMER"}
  local cruise={id="ROYAL_UNOVA",kind="cruise",days={5},hours={from=19,to=21},state="open"}
  local show={id="BLACK_EMPIRE",kind="battle",days={5},hours={from=19,to=24},state="open"}
  local unova=setmetatable({translate=word,save={},data=week.data,generation=5,
    mod={world={clock=function() return now end,weeklyEvents=function() return {cruise,show} end}}},{__index=DS})
  local function rows() return unova:calendar({schedule=true},function() return false end,days) end
  assert(rows().period=="EVENING" and #rows().now==2)
  now.hour,now.period,cruise.state=21,"NIGHT","later"
  local m=rows()
  assert(m.period=="NITE" and m.today[1].key=="BLACK_EMPIRE" and m.today[2].state=="missed")
  now.hour,now.period,show.state=18,"DAY","later"
  assert(rows().today[1].inMinutes==45 and rows().period=="DAY")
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
  local d={ds={four=true,menuTouch=noop,modScreen=noop},gearModules={anyShown=noop,resting=noop},
    notesShown=noop,noticeShadeTouch=noop,walk={focus={kind="item"}},regionCursor={},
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
  d.ds.four,d.ds.generation=false,5
  press(); lift()
  assert(count==2)
  d.walk.focus=nil
  d.explorer.mapFull,model.mapFull=false,false
  d.explorer.view,d.explorer.selected="items","potion"
  model.selected,model.selectedMarker={key="potion",kind="item"},{}
  press(); lift()
  assert(count==3)
  press(); d.explorer.selected,model.selected.key="ball","ball"; lift()
  press(); touch("move,120,110"); lift()
  press(); guard.epoch=guard.epoch+1; lift()
  press(); touch("cancel,223,39")
  assert(count==3 and not session.touchDown)
  d.ds.four,d.ds.generation=true,4
  press(); lift()
  assert(count==4)
  -- A mod's screen or a resting Gear takes the finger off the page.
  for _,owner in ipairs({d.ds,d.gearModules}) do
    local key=owner==d.ds and "modScreen" or "resting"
    press(); assert(session.touchDown)
    owner[key]=function() return true end
    touch("move,223,39"); lift()
    assert(count==4 and not session.touchDown)
    press(); lift(); touch("tap,223,39")
    assert(count==4 and not session.touchDown)
    owner[key]=noop
    press(); lift()
    assert(count==5)
    count=4
  end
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

-- A visible Unova border can display a known neighbor's readable
-- sign and person without publishing hidden actors or duplicating pins.
do
  local known=false
  local ds=adapter(false)
  ds.generation,ds.origin=5,{x=768,y=672}
  local session={mapId="ZONE_317",discoveryPolicy={mode="spoiler"}}
  local display={ds=ds,knownMap=function(id) return known and id=="ZONE_397" end,walkField={}}
  display.walkField.targets=dofile("mod/kanto_gear/runtime/field_targets.lua")({},display,session)
  local t=dofile("mod/kanto_gear/runtime/travel_targets.lua")(display,{},session,function() return true end)
  local sign={kind="sign",script=11,id=0,type=0,x=775,y=670}
  local person={kind="local",id=2,script=1,look=17,x=772,y=671}
  ds.game.player={map="route"}
  ds.lifecycle={mapNumber=function() return "city" end}
  ds.game.field={zone=function() return {signs={sign}} end,
    objectAt=function() return sign end,tile=function() return "sign" end,
    actors=function(p,probe) assert(probe.map=="city");return {person} end}
  local model={walkLayout={left=0,top=24,innerX=0,innerY=0,innerW=80,innerH=80,tileSize=8},
    overview={width=32,height=32,connectedLand=function(_,y) if y<0 then return "ZONE_397" end end}}
  local function rows()
    local out={}
    t.borderMarkers(model,out,{})
    return out
  end
  assert(#rows()==0)
  known=true
  local r=rows()
  assert(#r==2 and r[1].y==-2 and r[2].x==4 and not r[2].npc)
  assert(t.interaction(r[1]).id==0 and t.interaction(r[2]).objectId==2)
  person.hidden,sign.script=true,8001
  assert(#rows()==0 and ds.game.player.map=="route")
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

-- Local cave walks can spend over 240 ticks in the encounter intro.
do
  local manual=false
  local game={mode="encounter",script={},input={isDown=function(_,key) return manual and key=="left" end}}
  local state={game=game,node={},tx=30,ty=5,mapId="CAVE"}
  local display={sourceGame=game,ds={generation=5},
    stopWalk=function() state.node,state.paused=nil,nil end}
  local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")(display,{page="LOCAL",mapId="CAVE"},
    {world={isBusy=function() return true,"script" end}},state,{run=function() end})
  for i=1,360 do walk.step(game) end
  assert(state.node and not state.stuck)
  walk.pause()
  assert(state.paused.x==30 and state.paused.y==5 and not state.node)
  state.paused,state.node,manual=nil,{},true
  walk.step(game)
  assert(not state.node)
  state.node,manual,game.mode={},false,"field"
  for i=1,241 do walk.step(game) end
  assert(not state.node)
end

-- Game5 clears its native route between world.stepped and battle.started.
do
  local p={map="route",x=793,y=705}
  local actor={id=2,script=2,kind="local"}
  local goal={gearOwner=p,map=p.map,ax=794,ay=703,actorId=2,script=2,actorKind="local"}
  local game={player=p,field={objectAt=function() return actor end},input={isDown=function() return false end}}
  local state,session={},{page="LOCAL",mapId="ROAD"}
  local display={sourceGame=game,explorer={mapFull=true},
    stopWalk=function() state.paused,state.unovaLanding=nil,nil end,
    ds={generation=5,current=function() return {mapId="ROAD"} end,
      unovaRoute={plan=function(_,target) assert(target==goal);return {goal=target,face="right"} end}}}
  local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")(display,session,
    {world={isBusy=function() return false end}},state,{available=function() return true end})
  local function interrupt(kind)
    game.route={goal=goal}
    walk.stepped()
    game.route,game.script,game.mode=nil,true,"encounter"
    walk.step(game)
    game.battle={kind=kind}
    walk.pause()
    game.mode,game.script="field",nil
  end
  local function settle()
    state.paused.phase="return"
    for i=1,12 do walk.step(game) end
  end
  interrupt("wild")
  settle()
  assert(game.route.goal==goal and not state.paused)
  interrupt("wild")
  actor.script=8
  settle()
  assert(not game.route and not state.paused)
  actor.script=2
  interrupt("trainer")
  assert(not state.paused)
  interrupt("wild")
  p.x=p.x+1
  settle()
  assert(not game.route and not state.paused)
  local function event()
    game.route={goal=goal}
    walk.stepped()
    game.route,game.script,game.mode=nil,{},"dialogue"
    walk.step(game)
  end
  local function finish()
    game.script,game.mode=nil,"field"
    for i=1,14 do walk.step(game) end
  end
  p.party={{egg=true,friendship=0}}
  event()
  finish()
  assert(not game.route,"unrelated script did not hatch the egg")
  event()
  p.party[1].egg=nil
  finish()
  assert(game.route and game.route.goal==goal)
  p.repelSteps=1
  event()
  p.repelSteps=nil
  finish()
  assert(game.route and game.route.goal==goal)
  p.repelSteps=1
  event()
  game.script={}
  walk.step(game)
  p.repelSteps=nil
  finish()
  assert(not game.route,"a replacement event invalidates the tap")
  p.repelSteps=1
  event()
  p.repelSteps,actor.script=nil,5
  finish()
  assert(not game.route,"the target changed during Repel expiry")
  actor.script,p.repelSteps=2,1
  event()
  p.repelSteps=nil
  game.input.isDown=function(_,key) return key=="left" end
  finish()
  assert(not game.route and not state.paused,"manual steering cancels the return")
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
  local over={}
  g.stack={top=function() return over end}
  assert(not ds:fieldMenu() and not ds:fieldMenu(true))
  over=nil
  assert(ds:fieldMenu()==g.prompt)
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

-- Route 13. A tap on the far corner should push from the adjacent
-- side, and the same two-wide passage must open when the rock sinks.
do
  local id="ZONE_370"
  local p={map="zone:370",x=10,y=15,services={objects={}}}
  local rock={kind="actor",model=8195,script=10000,texture=0,x=10,y=14,id=1}
  local size={width=2,depth=2}
  local field={solids={[8195]=size},zone=function() return {actors={[1]=rock}} end,
    actors=function() return {rock} end,attribute=function() return 0 end,
    objectAt=function() return rock end}
  local game={player=p,field=field}
  local native={cancel=function(g) g.route=nil end}
  function native.plan(g,goal)
    assert(goal.x==10 and goal.y==14)
    return {goal=goal,nodes={{x=10,y=15}},face="up"}
  end
  local ds={game=game,generation=5,origin={mapId=id,x=9,y=10},unovaRoute=native,filledRocks=DS.filledRocks}
  function ds:current() return {mapId=id,x=1,y=5} end
  local display={ds=ds,sourceGame=game,stopWalk=function() end}
  local session={mapId=id,game={world={map={id=id}}}}
  dofile("mod/kanto_gear/runtime/field_targets.lua")({},display,session)
  local model={mapFull=true,mapSnapshot={},overview={mapId=id,width=4,height=6,
    rows={" .. ","    ","    "," .. "," .. "," .. "}},markers={},walkLayout={},precise=true}
  assert(display.refreshPeople(model,0) and model.markers[1].boulder==size)
  local tx,ty=2,3
  local hands={available=function() return true end,cell=function() return tx,ty end}
  local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")(display,session,
    {world={isBusy=function() return false end}},{},hands)
  walk.walkTo(model,tx,ty,false,false,model.markers[1])
  assert(game.route and game.route.goal.rockY==14)
  rock.y=13
  walk.step(game)
  assert(not game.route)
  tx,ty=1,0
  model.walkLayout={left=0,top=0,tileSize=8}
  assert(not walk.walkTo(model,tx,ty,false,true).node)
  p.services.objects[p.map]={[1]={x=10,y=12,sunk=true}}
  field.actors=function() return {} end
  assert(display.refreshPeople(model,.2) and model.markers[1].kind=="filled")
  assert(walk.walkTo(model,tx,ty,false,true).count==5)
  assert(model.overview.rows[2]=="    ")

  -- Chargestone crystals have no script. Pass index zero through to
  -- the native push route and cancel if it moved during the approach.
  local crystal={kind="stone",stone=0,id="stone:0",model=253,script=0,x=10,y=14}
  p.services.objects={}
  field.actors=function()return {crystal}end
  field.objectAt=function()return crystal end
  assert(display.refreshPeople(model,.5) and model.markers[1].crystal)
  tx,ty=1,4
  walk.walkTo(model,tx,ty,false,false,model.markers[1])
  assert(game.route and game.route.goal.stone==0 and game.route.goal.use)
  crystal.still=true
  walk.step(game)
  assert(not game.route)
  -- Approach from the other side without activating the push animation.
  model.overview.rows={" .. "," .. "," .. "," .. "," .. "," .. "}
  tx,ty=1,0
  assert(walk.walkTo(model,tx,ty,false,true).count==7)
  crystal.x=11
  assert(walk.walkTo(model,tx,ty,false,true).count==5)
end

-- Every column of a closed curtain blocks traversal, including both
-- edges. A solved puzzle opens the same cached map without reloading.
do
  local id="ZONE_7"
  local p={map="zone:7",vars={[0x4082]=1}}
  local game={player=p,field={curtains=function(_,player)
    return player.vars[0x4082]==1 and {{x=9,y=34}} or {}
  end}}
  local ds={game=game,generation=5,origin={mapId=id,x=9,y=32}}
  function ds:current() return {mapId=id,x=3,y=4} end
  local model={mapFull=true,precise=true,walkLayout={left=0,top=0,tileSize=8},
    overview={mapId=id,width=7,height=5,rows={".......",".......",".......",".......","......."}}}
  local hands={available=function() return true end,cell=function() return 3,0 end}
  local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")(
    {ds=ds,sourceGame=game},{mapId=id},{world={isBusy=function() return false end}},{},hands)
  assert(not walk.walkTo(model,28,4,false,true).node)
  p.vars[0x4082]=2
  assert(walk.walkTo(model,28,4,false,true).count==4)
end

-- Trim the unused gate tiles and disconnected lab block without
-- moving the doors or mutating the host's terrain rows.
do
  local rows={}
  for y=1,64 do rows[y]=string.rep(".",32) end
  local host={rows=rows,detailRows=rows,width=32,height=32,mapId="ZONE_27",
    markers={{kind="warp",x=15,y=4}}}
  local field={room=function() return 514 end}
  local ds=setmetatable({generation=5,game={field=field,player={map="route"}},
    lifecycle={mapNumber=function(_,id) return id end},
    mod={world={mapOverview=function() return host end}}},DS)
  local v=ds:readMap(host.mapId,true)
  assert(v.width==17 and v.height==10 and #v.detailRows[10]==17 and #v.rows==10)
  assert(v.markers[1].x==15 and v.markers[1].y==4 and v.roomBounds.width==17)
  host.mapId,host.height="ZONE_239",64
  v=ds:readMap(host.mapId,true)
  assert(v.width==12 and v.height==11 and #v.rows[11]==12 and #v.detailRows==11)
  host.mapId="ZONE_240"
  v=ds:readMap(host.mapId,true)
  assert(v.width==32 and v.height==64 and not v.roomBounds and #host.rows[1]==32)
end

-- A flat shortest path would turn on ice. Follow actual stops even if
-- that means heading away from the destination first.
do
  local id="ZONE_192"
  local p={map="zone:192",x=19,y=18}
  local game={player=p,field={attribute=function()return 24 end}}
  local ice={uses=function(player)return player==p end,
    preview=function(_,_,dir)assert(dir=="up");return 19,12 end}
  local ds={generation=5,origin={mapId=id,x=14,y=12},game=game,unovaRoute={},unovaIce=ice}
  function ds:current()return {mapId=id,x=5,y=6}end
  local display={ds=ds,sourceGame=game}
  local model={mapFull=true,precise=true,walkLayout={left=0,top=0,tileSize=8},
    overview={mapId=id,width=7,height=7,rows={".......",".......",".......",".......",".......",".......","......+"}}}
  local hands={available=function()return true end,cell=function(_,x,y)return x,y end}
  local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")(display,{mapId=id},
    {world={isBusy=function()return false end}},{},hands)
  function ds.unovaRoute.plan(_,goal)
    local nodes={{x=19,y=18}}
    if goal.warp then return {nodes=nodes,face="right"} end
    nodes[2]={x=19,y=12,dir="up"}
    if goal.x==15 then
      nodes[3]={x=15,y=12,dir="left"}
      nodes[4]={x=15,y=16,dir="down"}
    end
    return {nodes=nodes}
  end
  local turn=walk.walkTo(model,1,4,false,true)
  assert(turn.count==3 and turn.node.next.dir=="up" and turn.node.next.y==0 and turn.dir=="down")
  local straight=walk.walkTo(model,5,3,false,true)
  assert(straight.count==1 and straight.y==0)
  assert(not walk.walkTo(model,2,2,false,true).node)
  local exit=walk.walkTo(model,6,6,false,true)
  assert(exit.warp and exit.node.next.dir=="right" and exit.count==1)

end

-- The return slide bends across the void. Never turn a near miss,
-- partial path or unrelated approach to the landing into a ride.
do
  local id="ZONE_114"
  local p={map="zone:114",x=9,y=22}
  local game={player=p,field={tile=function()return "wall" end,attribute=function()return 1 end}}
  local ds={generation=5,origin={mapId=id,x=4,y=16},game=game,unovaRoute={},
    unovaIce={uses=function()return true end,preview=function()end}}
  function ds:current()return {mapId=id,x=5,y=6}end
  local model={mapFull=true,precise=true,walkLayout={left=0,top=0,tileSize=8},
    overview={mapId=id,width=12,height=46,rows={}}}
  for y=1,46 do model.overview.rows[y]="            " end
  local hands={available=function()return true end,cell=function(_,x,y)return x,y end}
  local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")({ds=ds,sourceGame=game},{mapId=id},
    {world={isBusy=function()return false end}},{},hands)
  local run={path={{x=9,y=22},{x=8,y=22},{x=6.23,y=22.70},{x=15,y=61}}}
  game.field.icePaths={paths={slide=run}}
  local prev={x=9,y=22}
  function ds.unovaRoute.plan(_,goal)
    if goal.x==15 and goal.y==61 then return {nodes={prev,{x=15,y=61,dir="left"}}} end
  end
  local ride=walk.walkTo(model,4,6,false,true)
  assert(ride.count==1 and ride.x==11 and ride.y==45 and ride.dir=="left")
  assert(walk.walkTo(model,2,7,false,true).node)
  assert(not walk.walkTo(model,4,5,false,true).node)
  prev.x=10
  assert(not walk.walkTo(model,4,6,false,true).node)
end

-- A flat overview marks a one-way ledge as wall. A native two-tile
-- step needs an exact landing and must be legal from that side.
do
  local id="ZONE_155"
  local p={map="zone:155",x=63,y=34}
  local game={player=p,field={}}
  local native={}
  local ds={generation=5,origin={mapId=id,x=61,y=32},game=game,unovaRoute=native}
  function ds:current()return {mapId=id,x=p.x-61,y=2}end
  local display={ds=ds,sourceGame=game}
  local model={mapFull=true,precise=true,walkLayout={left=0,top=0,tileSize=8},
    overview={mapId=id,width=7,height=3,rows={"       ","       ","... ..."}}}
  local hands={available=function()return true end,cell=function(_,x,y)return x,y end}
  local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")(display,{mapId=id},
    {world={isBusy=function()return false end}},{},hands)
  local landing=65
  function game.field:ledge(at,x,y)
    assert(x==64 and y==34)
    if at.x==63 then return "floor",landing,34 end
  end
  function native.plan(_,goal)
    return {nodes={{x=p.x,y=34},{x=goal.x,y=goal.y,dir=p.x==63 and "right" or "left"}}}
  end
  local plan=walk.walkTo(model,4,2,false,true)
  assert(plan.count==1 and plan.node.next.x==4 and plan.node.next.dir=="right")
  landing=66
  assert(not walk.walkTo(model,4,2,false,true).node)
  p.x=65
  assert(not walk.walkTo(model,2,2,false,true).node)
  p.x=63
  function native.plan()return {nodes={{x=63,y=34},{x=64,y=34,dir="right"}}}end
  assert(not walk.walkTo(model,4,2,false,true).node)
end

-- Dragonspiral's fallen columns share cells with the ground. Keep
-- native deck changes, and never reach a pickup from above.
do
  local id="ZONE_208"
  local p={map="zone:208",x=5,y=9,flags={}}
  local ball={kind="actor",id=1,x=22,y=8,model=110,script=7012,flag=1237}
  local game={player=p,field={objectAt=function()return ball end}}
  local ds={generation=5,origin={mapId=id,x=0,y=0},game=game,unovaRoute={}}
  function ds:current()return {mapId=id,x=p.x,y=p.y}end
  local display={ds=ds,sourceGame=game}
  local model={mapFull=true,precise=true,walkLayout={left=0,top=0,tileSize=8},
    overview={mapId=id,width=32,height=32,rows={}}}
  for y=1,32 do model.overview.rows[y]=string.rep(".",32) end
  local hands={available=function()return true end,cell=function(_,x,y)return x,y end}
  local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")(display,{mapId=id},
    {world={isBusy=function()return false end}},{},hands)
  local calls=0
  function ds.unovaRoute.plan(_,goal)
    if goal.use then
      assert(goal.upper==false)
      calls=calls+1
      return {nodes={{x=23,y=8}},face="left"}
    end
    return {nodes={{x=5,y=9},{x=6,y=9,dir="right",upper=true}}}
  end
  local plan=walk.walkTo(model,6,9,false,true)
  assert(plan.count==1 and plan.node.next.upper)
  assert(not walk.walkTo(model,7,9,false,true).node)
  p.x,p.upper=22,true
  local row={kind="item",mapId=id,id=id.."_obj_1",x=22,y=8}
  assert(display.unovaPickupSteps(row)==0 and calls==1)
  p.upper=nil
  assert(display.unovaPickupSteps(row)==0 and calls==2)
end

-- Chargestone planning simulates the push on a copy, then the native
-- field must actually free the square before the player can enter it.
do
  local p={map="zone:195",x=41,y=12,dir="left",services={}}
  local field,world={},{}
  function field:objectAt(probe,x,y)
    if x==40 and y==12 and not probe.services.stones then return {kind="stone",stone=8} end
  end
  function field:attribute(_,x) return x==37 and 50 or 10 end
  function field:tile()return "floor" end
  function field:water()return false end
  function world:isBusy()return false end
  function world:current()return {mapId="ZONE_195",x=p.x,y=p.y} end
  function world:useFieldAction()error("unexpected action") end
  function world:canStep(x,y,dir)
    if p.services.stones and dir=="left" then return {mapId="ZONE_195",x=x-1,y=y} end
  end
  local game={player=p,field=field}
  local api={map=function()return p.map end,name=function()return "ZONE_195" end}
  function api.stepFrom(shadow,map,x,y,dir)
    local moved=shadow.player.services.stones
    assert(moved and moved[8].x==38 and moved[8].y==12 and not p.services.stones)
    if dir=="left" then return {map=map,x=x-1,y=y} end
  end
  local ds={unovaWorld={world=api},unovaServices={user=function()end},
    unovaBike=function()end,unovaRepel=function()end}
  local ended,presses=nil,0
  local display={ds=ds,walkField={steering=function()end},noticeShadeActive=function()end,
    endJourney=function(reason)ended=reason end}
  local input={press=function(_,_,dir)assert(dir=="left");presses=presses+1 end}
  local step=dofile("mod/kanto_gear/adapters/ds/unova_journey.lua")(display,
    {world=world,input=input,log={warn=function(_,_,err)error(err)end}},{})
  local function trip()return {destination="ZONE_195",target={point={worldX=39,worldZ=12}},
    mode="walk",blocked={},wait=0,failures=0} end
  local t=trip()
  step(t,game)
  assert(presses==1 and not p.services.stones and t.path.next.push)
  step(t,game)
  assert(presses==1 and t.failures==1)
  t=trip()
  step(t,game)
  p.services.stones={map=p.map,[8]={x=38,y=12}}
  step(t,game)
  assert(presses==3 and not ended)
  p.x=40
  step(t,game)
  p.x=39
  step(t,game)
  assert(presses==4 and ended=="ARRIVED")
end

-- A Relic Castle journey must walk on the rim, skip the center, then
-- restore running on ordinary tiles. The direct line is a trap.
do
  local p={map="zone:160",x=0,y=0}
  local world={isBusy=function()end,useFieldAction=function()end}
  function world:current()return {mapId="ZONE_160",x=p.x,y=p.y}end
  function world:canStep(x,y,dir)
    if dir=="right" and x<2 then return {mapId="ZONE_160",x=x+1,y=y} end
    if dir=="down" and y==0 then return {mapId="ZONE_160",x=x,y=1} end
  end
  local sand={uses=function(probe)return probe.map==p.map end,
    pitAt=function(_,_,x,y)return x==1 or x==0 and y==1 end,
    falls=function(_,_,x,y,running)assert(not running);return y==0 end}
  local game={player=p,field={attribute=function()return 0 end,water=function()return false end}}
  local ds={unovaWorld={world={map=function()return p.map end,stepFrom=function()end}},
    unovaServices={user=function()end},unovaSand=sand,unovaBike=function()end,unovaRepel=function()end}
  local display={ds=ds,walkField={steering=function()end},noticeShadeActive=function()end,endJourney=error}
  local keys={}
  local input={press=function(_,_,dir)keys[#keys+1]=dir;return dir end,
    release=function(_,key)keys[#keys+1]="release "..key end}
  local step=dofile("mod/kanto_gear/adapters/ds/unova_journey.lua")(display,
    {world=world,input=input,log={warn=function(_,_,err)error(err)end}},{})
  local t={destination="ZONE_160",target={point={worldX=2,worldZ=1}},mode="run",
    blocked={},wait=0,failures=0,runToken="b"}
  step(t,game)
  assert(table.concat(keys,",")=="release b,down")
  p.y=1
  step(t,game)
  assert(not t.runToken and keys[#keys]=="right")
  p.x=1
  step(t,game)
  assert(t.runToken=="b" and keys[#keys]=="right")
end

-- Castle Rise changes the floor grid without a map transition.
do
  local ds=adapter(false)
  ds.game.player={map="zone:144"}
  local room=0
  ds.game.field={room=function()return room end}
  function ds:readMap()
    return {mapId="ZONE_144",markers={{kind="warp",x=14,y=0},{kind="warp",x=15,y=29}}},{},0,0
  end
  function ds:addSigns() end
  local hall=ds:overview(true)
  assert(not hall.layoutChanged() and #hall.markers==1 and hall.markers[1].y==29)
  room=617
  assert(hall.layoutChanged())
  local ruins=ds:overview(true)
  assert(not ruins.layoutChanged() and #ruins.markers==2)
end

-- Before the book switch the native map still lists the locked stairs.
do
  local ds=adapter(false)
  ds.game.player={map="zone:18",vars={[16522]=6}}
  function ds:readMap()
    return {mapId="ZONE_18",markers={{kind="warp",x=12,y=9},{kind="warp",x=8,y=30}}},{},0,0
  end
  function ds:addSigns() end
  local closed=ds:overview(true)
  assert(#closed.markers==1 and closed.markers[1].y==30 and not closed.layoutChanged())
  ds.game.player.vars[16522]=7
  assert(closed.layoutChanged())
  local open=ds:overview(true)
  assert(#open.markers==2 and not open.layoutChanged())
end

-- Snow gates the approach, without hiding scanned items or changing counts.
do
  local ds=adapter(false)
  ds.game.player={}
  function ds:refreshMarkers() end
  function ds:reading(id)
    return {{kind="item",id=id.."_obj_15"},{kind="hidden",id=id.."_hidden_7"},
      {kind="hidden",id=id.."_hidden_8"}}
  end
  for season=1,4 do
    ds.game.player.season=season
    local rows=ds:areaRows({"ZONE_113"})
    local status=season~=4 and "WINTER ONLY" or nil
    assert(rows[2][1].status==status and rows[3][1].status==status and rows[3][1].available)
    assert(not rows[3][2].status and not ds:needsSnow("ZONE_199_obj_4"))
    assert(ds:needsSnow("ZONE_199_hidden_1")==(season~=4))
  end
end

-- The web is interactable before Clay opens the cave. Do not mask it
-- with the static warp or let an old gift card target the open door.
do
  local ds=adapter(false)
  local p={map="zone:194",vars={},flags={}}
  local a={id=0,model=148,flag=583,script=1,x=107,y=339}
  ds.game.player=p
  ds.game.field={zone=function()return {script=388,list={a}} end,actors=function()return {a} end}
  ds.game.cart={member=function()return {} end}
  ds.records={name=function(_,kind,n)assert(kind=="item" and n==405);return "TM78" end}
  ds.data.items.TM78={name="TM78"}
  ds.world={map={id="ZONE_194"}}
  ds.unovaWorld={world={map=function()return p.map end,overview=function()return {left=96,top=320},{} end}}
  function ds:readMap()
    return {mapId="ZONE_194",markers={{kind="warp",x=11,y=19},{kind="person",x=11,y=19}}},{},96,320
  end
  function ds:addSigns()end
  local key="src.import.gen5.Binary"
  local old=package.loaded[key]
  package.loaded[key]={reader=function()return {size=6,u16=function(i)return i==4 and 0xfd13 or 0 end,s32=function()return 0 end} end}
  local function card()
    ds.readings={}
    return ds:areaRows({"ZONE_194"})[2][1]
  end
  assert(not card().available)
  p.vars[0x409a]=1
  local row=card()
  assert(row.available and row.itemId=="TM78" and ds:unovaGiftActor(row)==a)
  local closed=ds:overview(true)
  assert(#closed.markers==1 and closed.markers[1].kind=="person" and not closed.layoutChanged())
  p.vars[0x409a],p.flags[583]=2,true
  assert(closed.layoutChanged() and ds:overview(true).markers[1].kind=="warp")
  assert(card().done and not ds:unovaGiftActor(row))
  package.loaded[key]=old
end

-- A multi-cell doorway has a single marker but accepts every active
-- tile, even after a script has moved it. Closed tiles stay closed.
do
  local zone={id=41,warpCount=2,warps={
    [0]={x=1,y=1,width=3,height=1},[1]={x=8,y=3,width=1,height=3}}}
  local p={map="center",services={warps={center={[0]={x=6,y=19}}}}}
  local field={}
  function field:tile(at,x,y)
    assert(at==p)
    if y==19 and x>=6 and x<=8 then return {map="street"} end
    if y==4 then return {map="other"} end
    return "wall"
  end
  local ds=setmetatable({game={field=field},lifecycle={mapId=function(_,map) return map end}},DS)
  local v={overview={width=16,height=22},markers={},cells={},x0=0,y0=0,from="street"}
  ds:unovaDoors(v,p,zone)
  assert(#v.markers==2 and v.focus.x==7 and v.focus.y==19 and not v.cells[17])
  for x=6,8 do assert(v.cells[19*16+x]==v.markers[1] and v.markers[1].to=="street") end
  assert(not v.cells[56] and v.cells[72].to=="other" and not v.cells[88])
end

-- Lift signs can occupy the same XY on different decks. Only show
-- panels on a platform at the player's current height.
do
  local ds=adapter(false)
  local p={map="zone:97",liftHeight=800}
  local signs={{x=18,y=24,id=0,script=2},{x=8,y=24,id=8,script=6}}
  ds.game.player=p
  ds.game.field={zone=function()return {signs=signs} end}
  ds.unovaRoute={}
  ds.unovaLifts={platforms=function()return {
    {x=18,y=24,width=5,level=800},{x=8,y=24,width=5,level=640}} end}
  function ds:unovaSign(_,s)return s.x,s.y end
  function ds:readMap()
    return {mapId="ZONE_97",width=32,height=32,markers={}}, {},0,0
  end
  local top=ds:overview(true)
  assert(#top.markers==1 and top.markers[1].id==0 and not top.layoutChanged())
  p.liftHeight=640
  assert(top.layoutChanged())
  local lower=ds:overview(true)
  assert(#lower.markers==1 and lower.markers[1].id==8 and not lower.layoutChanged())
end

-- Driftveil's down control is an event actor, not a regular sign.
do
  local id="ZONE_98"
  local p={map="zone:98",x=8,y=9}
  local obj={kind="actor",model=0,id=0,script=1,x=9,y=3}
  local field={zone=function()return {signs={}} end,attribute=function()return 0 end}
  function field:objectAt(_,x,y)if x==9 and y==3 then return obj end end
  local native={}
  function native.plan(_,goal)
    assert(goal.panel and goal.use and goal.x==9 and goal.y==3)
    return {goal=goal,nodes={{x=9,y=4}},face="up"}
  end
  local game={player=p,field=field}
  local ds=setmetatable({generation=5,game=game,origin={mapId=id,x=0,y=0},unovaRoute=native},DS)
  local display={ds=ds,sourceGame=game}
  dofile("mod/kanto_gear/adapters/ds/walk.lua")(display,{mapId=id},{},{},{})
  local view={mapId=id,width=16,height=16}
  local pins={}
  ds:addSigns(view,0,0,pins)
  assert(#pins==1 and pins[1].kind=="sign" and pins[1].x==9 and pins[1].y==3)
  assert(display.unovaTalkPlan(pins[1]).face=="up")
  obj.script=2
  assert(not display.unovaTalkPlan(pins[1]))
  ds:addSigns(view,0,0,pins)
  assert(#pins==1)
end

-- Ordinary signs follow their current position. Never reveal hidden
-- pickups or let an actor occupying a sign's cell receive its input.
do
  local panel={kind="sign",id=0,script=8,type=0,x=791,y=725}
  local hidden={kind="sign",id=1,script=8123,type=2,x=760,y=756}
  local p={map="route",services={signs={route={[0]={x=792,y=725}}}}}
  local field={zone=function() return {signs={panel,hidden}} end}
  local obj=panel
  function field:objectAt(at,x,y)
    assert(at==p and x==792 and y==725)
    return obj
  end
  function field:tile() return "sign" end
  local ds=setmetatable({generation=5,unovaRoute={},game={player=p,field=field}},DS)
  local markers={}
  ds:addSigns({mapId="ZONE_317",width=96,height=96},736,672,markers)
  assert(#markers==1 and markers[1].id==0 and markers[1].x==56 and markers[1].y==53)
  obj={kind="actor",id=0,script=8}
  assert(not ds:unovaSign(p,panel))
  hidden.type=0
  assert(not ds:unovaSign(p,hidden))
  p.rail,p.upper=3,true
  local q=ds:unovaProbe("zone:321")
  assert(q.map=="zone:321" and q.rail==nil and q.upper==nil)
  assert(p.rail==3 and p.upper and ds:unovaProbe(p.map)==p)
end

-- Castle billboards have no ordinary texture. Both must remain touchable
-- after the awakening without exposing hidden actors or other placeholders.
do
  local targets=dofile("mod/kanto_gear/runtime/field_targets.lua")({},{},{})
  for _,version in ipairs({"black","white"}) do
    local ds,p={game={version=version}},{map="zone:278"}
    for i=4,5 do
      local a={id=i,script=12-i,model=167-i,texture=0,x=16,y=i==4 and 39 or 35}
      local x,y,sprite=targets.unovaActor(ds,p,nil,a)
      assert(x==16 and y==a.y)
      assert(sprite==(version=="black" and (i==4 and "RESHIRAM" or "ZEKROM")
        or (i==4 and "ZEKROM" or "RESHIRAM")))
      a.hidden=true
      assert(not targets.unovaActor(ds,p,nil,a))
      a.hidden,a.script=nil,1
      assert(not targets.unovaActor(ds,p,nil,a))
    end
  end
end

-- N's train set has multiple touch points and one visible pin.
do
  local signs={{id=0,x=10,y=16,script=8},{id=1,x=11,y=16,script=8},
    {id=2,x=12,y=16,script=8},{id=3,x=16,y=11,script=9}}
  local ds=setmetatable({generation=5,unovaRoute={},game={player={map="zone:274"},
    field={zone=function()return {signs=signs}end}}},DS)
  function ds:unovaSign(_,s)return s.x,s.y end
  local function pins(left)
    local markers={}
    ds:addSigns({mapId="ZONE_274",width=20,height=20},left,0,markers)
    return markers
  end
  local m=pins(1)
  assert(#m==4 and m[1].hitOnly and not m[2].hitOnly and m[3].hitOnly and not m[4].hitOnly)
  assert(m[1].id==0 and m[2].x==10 and m[3].script==8)
  assert(not pins(12)[1].hitOnly)
end

-- A Castelia board occupies seven consecutive rail cells in unsorted
-- order. Adjacent unrelated panels and separate rails stay independent.
do
  local signs={}
  for i,x in ipairs({7,4,6,5,3,2,1,9,8,7}) do
    signs[i]={id=i-1,rail=i==10 and 3 or 2,x=x,y=3,script=i==9 and 13 or 11}
  end
  local ds=setmetatable({generation=5,unovaRoute={},game={player={map="zone:28"},
    field={zone=function()return {signs=signs}end}}},DS)
  function ds:unovaSign(_,s)return s.x,s.y end
  local markers={}
  ds:addSigns({mapId="ZONE_28",width=20,height=20},0,0,markers)
  assert(#markers==10)
  for i,m in ipairs(markers)do
    assert(m.id==i-1 and (not m.hitOnly)==(i==2 or i>=8))
  end
end

-- The Ice Rock is a single landmark. Its eight sign IDs must still
-- work, including on a cropped map with a nonzero origin.
do
  local signs={}
  for y=11,13 do for x=12,14 do
    if x~=13 or y~=12 then signs[#signs+1]={id=#signs,x=x,y=y,script=1} end
  end end
  local ds=setmetatable({generation=5,unovaRoute={},game={player={map="zone:203",x=15,y=12},
    field={zone=function()return {signs=signs}end}}},DS)
  function ds:unovaSign(_,s)return s.x,s.y end
  local function pins()
    local markers={}
    ds:addSigns({mapId="ZONE_203",width=10,height=10},9,8,markers)
    return markers
  end
  local markers=pins()
  assert(#markers==9 and markers[9].iceRock and markers[9].x==4 and markers[9].y==4)
  assert(markers[9].id==4 and markers[9].script==1)
  for i=1,8 do assert(markers[i].hitOnly and markers[i].id==i-1) end
  signs[8].script=2
  assert(#pins()==8 and not pins()[1].hitOnly)
  signs[8]=nil
  assert(#pins()==7 and not pins()[1].hitOnly)
end

-- Unova presents fresh copies of moved actors. Only the original
-- counter staff member may receive a conversation from the Gear tap.
do
  local id="ZONE_323"
  local p={map="zone:323",x=6,y=12}
  local lady={id=0,kind="actor",model=29,script=2201,texture=34,x=6,y=7,dir="down"}
  local guest={id=1,kind="actor",model=61,script=1,texture=66,x=7,y=10,dir="down"}
  local ball={id=2,kind="actor",model=110,script=7100,texture=114,x=3,y=10}
  local field={actors=function() return {lady,guest,ball} end,zone=function() return {} end}
  function field:objectAt(_,x,y)
    for _,a in ipairs(self:actors()) do if a.x==x and a.y==y then return a end end
  end
  function field:attribute(_,x,y) return x==6 and y==8 and 212 or 0 end
  local game={player=p,field=field}
  local native={cancel=function(g) g.route=nil end}
  function native.plan(g,goal)
    assert(g==game and goal.use and goal.x==6 and goal.y==8)
    return {goal=goal,nodes={{x=6,y=9}},face="up"}
  end
  local ds={game=game,generation=5,origin={mapId=id,x=0,y=0},unovaRoute=native}
  function ds:current() return {mapId=id,x=p.x,y=p.y} end
  local display={ds=ds,sourceGame=game,stopWalk=function() end}
  local session={mapId=id,game={world={map={id=id}}}}
  display.walkField={}
  display.walkField.targets=dofile("mod/kanto_gear/runtime/field_targets.lua")({},display,session)
  local model={mapFull=true,mapSnapshot={},overview={mapId=id,width=32,height=32},markers={},walkLayout={}}
  assert(display.refreshPeople(model,0))
  assert(#model.markers==2 and model.markers[1].source.sprite==29)
  local marker=model.markers[1]
  local copy={}
  for k,v in pairs(lady) do copy[k]=v end
  lady=copy
  assert(not display.refreshPeople(model,.2))
  local blocked=false
  local hands={available=function() return true end,cell=function() return 6,7 end,
    blocked=function() blocked=true end}
  local mod={world={isBusy=function() return false end}}
  local state={}
  local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")(display,session,mod,state,hands)
  local pin={mapId=id,objectId=0,script=2201,kind="person"}
  assert(display.unovaTalkPlan(pin).goal.counter)
  local plan,attribute=native.plan,field.attribute
  lady.model=77
  assert(display.unovaTalkPlan(pin).goal.counter)
  for _,dx in ipairs({-1,1}) do
    function field:attribute(_,x,y) return x==6+dx and y==7 and 212 or 0 end
    function native.plan(_,goal)
      assert(goal.x==6+dx and goal.y==7)
      return {goal=goal,nodes={{x=6+2*dx,y=7}},face=dx==1 and "left" or "right"}
    end
    assert(display.unovaTalkPlan(pin).goal.counter)
  end
  lady.model,native.plan,field.attribute=29,plan,attribute
  local holding
  hands.run=function(g,want) assert(g==game);holding=want end
  state.options={mode="run"}
  local path=display.unovaTalkPlan(pin)
  assert(path.running and path.goal.gearRun and not holding)
  path.nodes,path.index={{x=6,y=11},{x=6,y=10},{x=6,y=9}},1
  game.route=path
  walk.step(game)
  assert(holding)
  path.index=3
  walk.step(game)
  assert(not holding)
  path.index=1
  walk.step(game)
  assert(holding)
  game.route=nil
  walk.step(game)
  assert(not holding and not state.nativeRun)
  state.trip={mode="walk"}
  assert(not display.unovaTalkPlan(pin).goal.gearRun)
  state.trip,p.cycling=nil,true
  assert(not display.unovaTalkPlan(pin).goal.gearRun)
  state.options,p.cycling=nil,nil
  lady.hidden=true
  assert(not display.unovaTalkPlan(pin))
  lady.hidden=nil
  pin.script=999
  assert(not display.unovaTalkPlan(pin))
  pin.script,pin.mapId=2201,"ZONE_321"
  assert(not display.unovaTalkPlan(pin))
  walk.walkTo(model,6,7,false,false,marker)
  walk.step(game)
  assert(game.route and not blocked)
  lady.x,guest.x,guest.y=5,6,7
  walk.step(game)
  assert(not game.route)
  walk.walkTo(model,6,7,false,false,marker)
  assert(blocked and not game.route)

  -- PCs have a tile attribute but no actor. The same wall becoming
  -- ordinary terrain must invalidate a pending interaction.
  local computer=true
  function field:attribute(_,x,y) return computer and x==6 and y==7 and 214 or 0 end
  function native.plan(g,goal)
    assert(g==game and goal.use and goal.gearPC and goal.x==6 and goal.y==7)
    return {goal=goal,nodes={{x=6,y=8}},face="up"}
  end
  blocked=false
  guest.x=7
  walk.walkTo(model,6,7,false,false)
  walk.step(game)
  assert(game.route and not blocked)
  computer=false
  walk.step(game)
  assert(not game.route)

  p.flags,ball.flag={},1149
  local row={kind="item",mapId=id,id=id.."_obj_2",x=3,y=10}
  function native.plan(g,goal)
    assert(g==game and goal.use and goal.x==3 and goal.y==10)
    return {goal=goal,nodes={{x=4,y=10}},face="left"}
  end
  -- A detail card can measure the path without enabling live input.
  local available,plan=hands.available,native.plan
  hands.available=function() return false end
  local probes=0
  function native.plan(g,goal)
    probes=probes+1
    return {goal=goal,nodes={{x=4,y=12},{x=4,y=11},{x=4,y=10}},face="left"}
  end
  assert(display.unovaPickupSteps(row)==2 and not game.route)
  assert(display.unovaPickupSteps(row)==2 and probes==1)
  display.pickupUnova(row)
  assert(blocked and not game.route and probes==1)
  display.unovaPickupSteps(nil)
  native.plan=function() return nil end
  assert(display.unovaPickupSteps(row)==false and not game.route)
  -- Cold Storage can leave the sage just behind the warp. Only a
  -- completed approach to the landing may start the live script.
  do
    local oldId,oldMap,oldBall,oldPlan=id,p.map,ball,native.plan
    local oldTile,oldDir,oldX,oldY=field.tile,p.dir,p.x,p.y
    id,p.map,p.postgame="ZONE_193","zone:193",true
    ds.origin.mapId,session.mapId=id,id
    ball={id=2,kind="actor",model=192,texture=1,x=4,y=18,script=2,flag=716}
    field.tile=function(_,_,x,y)if x==4 and y==17 then return {map="zone:192"} end end
    ds.unovaStory={talk=function()end}
    local count=0
    game.mode="field"
    function game:event(fn,kind,x,y)
      assert(fn==ds.unovaStory.talk and kind=="actor" and x==4 and y==18)
      count=count+1
    end
    function native.plan(_,target)
      assert(target.coldDoor and target.x==4 and target.y==16 and not target.use)
      return {goal=target,index=1,nodes={{x=4,y=15},{x=4,y=16}}}
    end
    hands.available=available
    for pass=1,3 do
      p.x,p.y,p.flags[716]=4,15,nil
      game.route=display.unovaTalkPlan({mapId=id,objectId=2,script=2})
      walk.step(game)
      if pass>1 then p.y,game.route.index=16,2 end
      p.flags[716]=pass==2 or nil
      game.route=nil
      display.finishUnovaPickup(game)
      display.finishUnovaPickup(game)
      assert(count==(pass==3 and 1 or 0))
    end
    id,p.map,ball,native.plan=oldId,oldMap,oldBall,oldPlan
    field.tile,p.dir,p.x,p.y=oldTile,oldDir,oldX,oldY
    p.postgame,ds.unovaStory,game.mode,game.event=nil,nil,nil,nil
    ds.origin.mapId,session.mapId=id,id
  end
  -- The tunnel leads back into the same excavation on another terrace.
  do
    local oldId,oldMap,oldBall,oldTile=id,p.map,ball,field.tile
    id,p.map="ZONE_199","zone:199"
    ds.origin.mapId,session.mapId=id,id
    ball={id=4,kind="actor",model=110,x=40,y=49,script=7109,flag=1178}
    local heal={kind="item",mapId=id,id=id.."_obj_4",x=40,y=49}
    field.tile=function(_,_,x,y) assert(x==40 and y==50);return "floor" end
    assert(display.unovaPickupSteps(heal)=="DETOUR")
    hands.available=available
    local point=display.pickupUnova(heal)
    assert(point.worldX==40 and point.worldZ==50 and not game.route)
    p.flags[1178]=true
    assert(not display.pickupUnova(heal))
    p.flags[1178]=nil
    field.tile=function()return "wall" end
    assert(not display.pickupUnova(heal))
    local oldSeason=p.season
    for _,v in ipairs({{201,13,30,24,7117,1266},{202,8,58,48,7113,1182}}) do
      id,p.map="ZONE_"..v[1],"zone:"..v[1]
      ds.origin.mapId,session.mapId=id,id
      ball={id=v[2],kind="actor",model=110,x=v[3],y=v[4],script=v[5],flag=v[6]}
      local item={kind="item",mapId=id,id=id.."_obj_"..ball.id,x=ball.x,y=ball.y}
      field.tile=function() return "floor" end
      for season=1,3 do
        p.season=season
        local steps,reason=display.unovaPickupSteps(item)
        assert(steps==false and reason=="WINTER ONLY" and not display.pickupUnova(item))
      end
      p.season=4
      assert(display.unovaPickupSteps(item)=="DETOUR")
      local approach=display.pickupUnova(item)
      assert(approach.worldX==ball.x and approach.worldZ==ball.y+1)
    end
    p.season=oldSeason
    id,p.map,ball,field.tile=oldId,oldMap,oldBall,oldTile
    ds.origin.mapId,session.mapId=id,id
    display.unovaPickupSteps(nil)
  end
  -- The snowy approach to the Dragonspiral Nugget crosses Icirrus.
  do
    local oldId,oldMap,oldX,oldY=id,p.map,p.x,p.y
    local oldBall=ball
    id,p.map,p.x,p.y,p.season="ZONE_205","zone:205",179,146,1
    ds.origin.mapId,session.mapId=id,id
    ball={id=5,kind="actor",model=110,x=174,y=147,script=7008,flag=1410}
    local nugget={kind="item",mapId=id,id=id.."_obj_5",x=174,y=147}
    for season=1,3 do
      p.season=season
      local steps,reason=display.unovaPickupSteps(nugget)
      assert(steps==false and reason=="WINTER ONLY")
    end
    p.season=4
    assert(display.unovaPickupSteps(nugget)=="DETOUR")
    hands.available=available
    local point=display.pickupUnova(nugget)
    assert(point.worldX==174 and point.worldZ==148 and not game.route)
    p.flags[1410]=true
    assert(not display.pickupUnova(nugget))
    p.flags[1410]=nil
    id,p.map,p.x,p.y,p.season,ball=oldId,oldMap,oldX,oldY,nil,oldBall
    ds.origin.mapId,session.mapId=id,id
    display.unovaPickupSteps(nil)
  end
  -- The only way to stand beside the pickup is across two shoreline
  -- tiles. Travel must stop on dry land before native interaction.
  do
    local rows={}
    for i=1,13 do rows[i]="          " end
    rows[11]="   .. ~ . "
    local view={mapId=id,width=10,height=13,rows=rows}
    display.explorer={renderModel={overview=view}}
    local attr=field.attribute
    field.attribute=function(_,_,x,y) return y==10 and (x==5 or x==7) and 68 or 0 end
    local surf=false
    ds.unovaServices={user=function(_,move) return move==57 and surf end}
    mod.world.useFieldAction=function() error("preview must not use Surf") end
    p.x,p.y=8,10
    local count,reason=display.unovaPickupSteps(row)
    assert(count==false and reason=="NEED SURF")
    surf=true
    assert(display.unovaPickupSteps(row)==2)
    hands.available=available
    local bank=display.pickupUnova(row)
    assert(bank.worldX==4 and bank.worldZ==10 and not game.route)
    walk.preview(view,row.x,row.y,row)
    assert(state.preview.count==2 and state.preview.node.next.surf and state.preview.node.next.next.surf)
    p.flags[ball.flag]=true
    assert(not display.pickupUnova(row))
    p.flags[ball.flag]=nil
    p.x,p.y=6,12
    display.explorer,ds.unovaServices,mod.world.useFieldAction,field.attribute=nil,nil,nil,attr
  end
  display.unovaPickupSteps(nil)
  native.plan=plan
  assert(display.unovaPickupSteps(row)==0)
  hands.available=available
  blocked=false
  walk.preview(model.overview,row.x,row.y,row)
  assert(not game.route and state.preview.count==0 and state.preview.x==4 and state.preview.y==10)
  display.pickupUnova(row)
  walk.step(game)
  assert(game.route and not blocked)
  local previous=game.route.goal
  game.route,ball.flag=nil,1150
  display.pickupUnova(row,previous)
  assert(blocked and not game.route)
  ball.flag,blocked=1149,false
  display.pickupUnova(row,previous)
  assert(game.route and not blocked)
  p.flags[1149]=true
  local oldZone=field.zone
  local taken,other,person={id=2},{id=3},{id=4}
  field.zone=function() return {actors={[2]=ball,[3]={script=7000,flag=1150},[4]={script=1,flag=1149}}} end
  field.animation={map=p.map,list={taken,other,person,ball}}
  game.mode,game.script="field",{}
  display.finishUnovaPickup(game)
  assert(not taken.hidden)
  game.script=nil
  display.finishUnovaPickup(game)
  assert(taken.hidden and not ball.hidden and not other.hidden and not person.hidden)
  field.animation,field.zone,game.mode=nil,oldZone,nil
  walk.step(game)
  assert(not game.route)
  display.pickupUnova(row)
  assert(blocked and not game.route)
  p.flags[1149],blocked,ball.id=nil,false,3
  display.pickupUnova(row)
  assert(blocked and not game.route)
  ball.id,blocked,row.kind=2,false,"hidden"
  display.pickupUnova(row)
  assert(blocked and not game.route)

  -- A hidden sign may be floor. Only the scanned tile can receive
  -- the native event, after the last step and another live object check.
  do
    local hidden={kind="hidden",itemId="SUPER_POTION",id=id.."_hidden_1",key="signal",mapId=id,x=3,y=10}
    local sign={kind="sign",script=8041,id=1,x=3,y=10}
    local allowed={items=true,area_map=true,item_radar=true}
    display.caveMask=function() return false end
    display.explorer={scanMapId=id,scanRevealed={}}
    display.travelTargets=dofile("mod/kanto_gear/runtime/travel_targets.lua")(display,{},session,function(k)return allowed[k]end)
    local targets=display.travelTargets
    ds.hasItemfinder=function()return true end
    ds.unovaRewards={hiddenFlag=function(_,n)assert(n==8041);return 941 end}
    ds.unovaStory={talk=function()end}
    assert(not targets.pickup(hidden))
    display.explorer.scanRevealed.signal=true
    local target=assert(targets.pickup(hidden))
    allowed.item_radar=false
    assert(not targets.pickup(target))
    allowed.item_radar=true
    local old=field.objectAt
    field.objectAt=function()return sign end
    display.pickupUnova(target)
    local route=assert(game.route)
    assert(route.hiddenFace=="left" and not route.face)
    local fired=0
    function game:event(fn,k,x,y)
      assert(fn==ds.unovaStory.talk and k=="sign" and x==3 and y==10 and p.dir=="left")
      fired=fired+1
    end
    game.route,game.mode,route.index=nil,"field",1
    assert(not display.finishHiddenPickup(game,route,target))
    p.x,p.y=4,10
    field.objectAt=old
    assert(not display.finishHiddenPickup(game,route,target))
    field.objectAt=function()return sign end
    p.flags[941]=true
    assert(not display.finishHiddenPickup(game,route,target))
    p.flags[941]=nil
    assert(display.finishHiddenPickup(game,route,target) and fired==1)
    -- A stationary mound can mask a real hidden sign. Verify its
    -- identity at arrival, even when the path has no walking steps.
    local mound={kind="actor",model=8200,id=7,x=3,y=10,movement=0,script=2000}
    local savedZone=field.zone
    field.objectAt=function() return mound end
    sign.type=2
    field.zone=function() return {signs={sign}} end
    function ds.unovaStory.common(g,n)
      assert(g==game and n==8041)
      fired=fired+1
      return true
    end
    display.pickupUnova(target)
    route=assert(game.route)
    route.index,game.route=1,nil
    mound.movement=1
    assert(not display.finishHiddenPickup(game,route,target))
    mound.movement,mound.id=0,8
    assert(not display.finishHiddenPickup(game,route,target))
    mound.id=7
    p.flags[941]=true
    assert(not display.finishHiddenPickup(game,route,target))
    p.flags[941]=nil
    assert(display.finishHiddenPickup(game,route,target) and fired==2)
    field.zone=savedZone
    p.x,p.y,game.mode,field.objectAt=6,12,nil,old
  end

  -- Only adjacent walkers with a live conversation accept a tap.
  -- A reused crowd slot or a disappearing script invalidates the plan.
  do
    local old=native.plan
    local a={id=51,model=53,dir="down",x=6,y=11,active=true}
    field.street,field.activeStreet={slots={a},id=32},32
    function field:mapName() return p.map end
    native.plan=function(_,goal)
      assert(goal.use and goal.x==6 and goal.y==11)
      return {goal=goal,nodes={{x=6,y=12}},face="up"}
    end
    local now=(model.peopleAt or 0)+1
    display.refreshPeople(model,now)
    assert(#model.markers==2)
    a.script=10365
    assert(display.refreshPeople(model,now+1))
    local walker=model.markers[3]
    assert(walker.streetSlot==1 and walker.source.sprite==53)
    walk.walkTo(model,6,11,false,false,walker)
    assert(game.route and game.route.goal.walker==a)
    a.script=nil
    walk.step(game)
    assert(not game.route)
    assert(display.refreshPeople(model,now+2) and #model.markers==2)
    field.street.slots[1]={active=true,id=51,x=6,y=11,script=10365}
    walk.walkTo(model,6,11,false,false,walker)
    assert(not game.route)
    field.street,field.activeStreet,field.mapName,native.plan=nil,nil,nil,old
    model.peopleAt=nil
  end

  -- The fountain is a grid reached from a curved street. A false
  -- rail would still select the street branch in Field:step.
  p.rail,p.upper=2,true
  local actor=guest
  local plan=native.plan
  local ox,oy=actor.x,actor.y
  actor.x,actor.y=15,17
  function native.plan(_,goal)
    return {goal=goal,nodes={{x=15,y=18}},face="up"}
  end
  function field:step(at,dir)
    assert(at.rail==nil and at.upper==nil and at.map==p.map and at.x==15 and at.y==18 and dir=="up")
    return "actor",15,17,nil
  end
  assert(display.unovaTalkPlan({mapId=id,objectId=actor.id,script=actor.script,kind="person"}))
  assert(p.rail==2 and p.upper)
  actor.x,actor.y,p.rail,p.upper,native.plan=ox,oy,nil,nil,plan

  -- A rail marker is drawn in map coordinates, but the game interacts
  -- in distance/lane coordinates. Moving to a different rail cancels it.
  ds.railDoorSpot=DS.railDoorSpot
  p.rail,guest.rail,guest.x,guest.y=8,8,2,-1
  ds.unovaRails={spot=function(_,_,x,y,line)
    if line==8 then return 4+x,8+y end
    return x,y
  end}
  function ds:current() return {mapId=id,x=10,y=7,rail={line=8,distance=6,lane=-1}} end
  function field:step(at,dir)
    assert(at.rail==8 and dir=="left")
    return "actor",2,-1,8
  end
  function native.plan(_,goal)
    assert(goal.rail==8 and goal.x==2 and goal.y==-1)
    return {goal=goal,nodes={{x=3,y=-1,rail=8}},face="left"}
  end
  assert(display.refreshPeople(model,1))
  marker=model.markers[2]
  assert(marker.x==6 and marker.y==7)
  blocked=false
  walk.walkTo(model,6,7,false,false,marker)
  walk.step(game)
  assert(game.route and not blocked)
  guest.rail=7
  walk.step(game)
  assert(not game.route)
  guest.rail=8
  function field:supportsRail() return true end
  guest.script,guest.flag=7101,1151
  row={kind="item",mapId=id,id=id.."_obj_1",x=6,y=7}
  walk.preview(model.overview,row.x,row.y,row)
  assert(state.preview.x==7 and state.preview.y==7)
  display.pickupUnova(row)
  assert(game.route and game.route.goal.pickupFlag==1151)
  do
    local original=native.plan
    function native.plan(_,goal)
      if goal.use then return {goal=goal,nodes={{x=0,y=0,rail=7}},face="right"} end
      if goal.x==3 and goal.y==-1 then return {goal=goal,nodes={{x=3,y=-1,rail=8}}} end
      return {goal=goal,nodes={{x=0,y=0,rail=7}},short=true}
    end
    game.route=nil
    display.pickupUnova(row)
    assert(game.route and game.route.face=="left" and game.route.goal.pickupFlag==1151)
    assert(game.route.goal.rail==8 and game.route.nodes[1].rail==8)
    native.plan=original
  end
  p.flags[1151]=true
  walk.step(game)
  assert(not game.route)
  function field:zone()
    return {warpCount=1,warps={[0]={rail=8,x=2,y=-2,width=1,height=3,zone=41}}}
  end
  function field:mapName(id) return "zone:"..id end
  function field:step() return {map="zone:41"} end
  walk.walkTo(model,6,7,false,false)
  assert(game.route and game.route.goal.warp)
  -- The edge of the gate must select its own lane, not the center.
  function native.plan(_,goal)
    assert(goal.rail==8 and goal.x==2 and goal.y==0)
    return {goal=goal,nodes={{x=3,y=0,rail=8}},face="left"}
  end
  hands.cell=function() return 6,8 end
  walk.walkTo(model,6,8,false,false)
  assert(game.route and game.route.goal.y==0)
  do
    local oldMap,oldStep,oldCell=p.map,field.step,hands.cell
    p.map="zone:214"
    hands.cell=function() return 10,8 end
    function field:step(at,dir)
      assert(at==p and dir=="down")
      return "floor",1,-1,63,nil,nil,{victory="slide"}
    end
    local slid
    function game:walk(dir) slid=dir end
    walk.walkTo(model,10,8,false,false)
    assert(slid=="down" and not game.route)
    p.map,field.step,hands.cell,game.walk=oldMap,oldStep,oldCell,nil
  end
  -- A tap from the tower floor must use the exit above the grid.
  local onRail=ds.current
  p.rail=nil
  function ds:current() return {mapId=id,x=10,y=7} end
  function ds.unovaRails.isMixed(map) return map==p.map end
  game.route=nil
  walk.walkTo(model,6,8,false,false)
  assert(game.route and game.route.goal.gearDoor and game.route.goal.rail==8)
  p.rail,ds.current=8,onRail
  function field:step() return {map="zone:42"} end
  walk.walkTo(model,6,7,false,false)
  assert(blocked and not game.route)
  -- An off-grid exit projects from its landing, one step beyond
  -- the player's feet. A missing landing cannot create a fake exit.
  local door={rail=8,x=2,y=0,width=1,height=1,dir="right",zone=65535}
  function field:zone() return {warpCount=1,warps={[0]=door}} end
  function ds.unovaRails.spot(_,_,x,y) if x==3 then return 7,8 end end
  assert(not ds:railDoorSpot(p,door,2,0))
  function ds.unovaRails.landing() return {rail=8,x=3,y=0} end
  local dx,dy=ds:railDoorSpot(p,door,2,0)
  assert(dx==6 and dy==8)
  function field:step() return "floor",2,0,8 end
  blocked=false
  walk.walkTo(model,6,8,false,false)
  assert(blocked and not game.route)
  function field:triggerAt(_,x,y) return x==2 and y==0 end
  blocked=false
  walk.walkTo(model,6,8,false,false)
  assert(not blocked and game.route and game.route.goal.gearDoor)
end

-- The first dragon can be boarded by tapping its projected path from
-- the flat approach. Rail 2, distance 1 appears at world tile (38,37).
do
  local id="ZONE_121"
  local p={map="zone:121",x=44,y=44}
  local game={player=p,field={},mode="field"}
  local ds={game=game,generation=5,origin={x=0,y=0},
    current=function() return {mapId=id,x=44,y=44} end,
    unovaRails={plan=function(_,player)
      assert(player==p)
      return {spots={["38:37"]={rail=2,x=1,y=0}}}
    end},
    unovaRoute={plan=function(_,goal)
      if not goal.rail then return {short=true} end
      assert(goal.map==p.map and goal.rail==2 and goal.x==1 and goal.y==0)
      return {goal=goal,nodes={{x=44,y=44},{rail=2,x=1,y=0}}}
    end}}
  local display={ds=ds,sourceGame=game,stopWalk=function()end}
  local hands={available=function()return true end,cell=function(_,x,y)return x,y end}
  local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")(display,{mapId=id},
    {world={isBusy=function()return false end}},{},hands)
  walk.walkTo({mapFull=true,overview={mapId=id,markers={}},walkLayout={}},38,37,false,false)
  assert(game.route and game.route.goal.gearDoor and not p.rail)
  p.upper,game.route=true,nil
  function ds.unovaRoute.plan(_,goal)
    if not goal.upper then return {nodes={{},{},{}}} end
    assert(goal.x==38 and goal.y==37 and not goal.rail)
    return {goal=goal,nodes={{x=44,y=44,upper=true},{x=38,y=37,upper=true}}}
  end
  walk.walkTo({mapFull=true,overview={mapId=id,markers={}},walkLayout={}},38,37,false,false)
  assert(game.route and game.route.goal.upper)
  local clara={id=5,x=52,y=19,script=3266,model=31,kind="actor"}
  p.x,p.y,game.route=53,17,nil
  ds.origin.mapId=id
  function ds:current()return {mapId=id,x=p.x,y=p.y,upper=true} end
  function game.field:objectAt(player,x,y)
    if player.upper and x==52 and y==19 then return clara end
  end
  function game.field:attribute()return 0 end
  function ds.unovaRoute.plan(_,goal)
    assert(goal.upper and goal.use and goal.actorId==5)
    return {goal=goal,nodes={{x=53,y=17},{x=53,y=18},{x=53,y=19}},face="left"}
  end
  walk.walkTo({mapFull=true,overview={mapId=id,markers={}},walkLayout={}},52,19,false,false,
    {kind="person",npc=clara,x=52,y=19,script=3266})
  assert(game.route and game.route.face=="left")
  p.x,p.y,p.upper,game.route=27,3,nil,nil
  function game.field:zone()
    return {warpCount=1,warps={[0]={x=27,y=0,width=1,height=1,zone=121}}}
  end
  function ds.unovaRoute.plan(_,goal)
    assert(goal.warp and goal.x==27 and goal.y==0 and not goal.upper)
    return {goal=goal,nodes={{x=27,y=3},{x=26,y=3},{x=26,y=2},{x=26,y=1},{x=26,y=0}},face="right"}
  end
  walk.walkTo({mapFull=true,overview={mapId=id,markers={}},walkLayout={}},27,0,false,false)
  assert(game.route and game.route.face=="right" and game.route.goal.warp)
end

-- Cannon zero has two possible approaches. Only a tap on the center
-- may fall back to another direction when an entry is unreachable.
do
  local id="ZONE_108"
  local p={map="zone:108",x=15,y=30}
  local game={player=p,field={},mode="field"}
  local ds={game=game,generation=5,origin={x=2,y=3},unovaProbe=DS.unovaProbe,
    current=function() return {mapId=id,x=13,y=27} end,
    unovaCannons={map=p.map,launches={
      {cannon=0,cx=15,cy=28,stepX=15,stepY=29,dir="up"},
      {cannon=0,cx=15,cy=28,stepX=15,stepY=27,dir="down"}}},
    unovaRoute={cancel=function()game.route=nil end,plan=function(_,goal)
      assert(goal.x==15 and goal.y==28 and goal.cannon==0)
      return {goal=goal,face="up",nodes={{x=15,y=30}}}
    end}}
  local display={ds=ds,sourceGame=game,stopWalk=function()end}
  local blocked=0
  local hands={available=function()return true end,cell=function(_,x,y)return x,y end,
    blocked=function()blocked=blocked+1 end}
  local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")(display,{mapId=id},
    {world={isBusy=function()return false end}},{},hands)
  local model={mapFull=true,overview={mapId=id,markers={}},walkLayout={}}
  local pins=model.overview.markers
  DS.addSigns(ds,model.overview,2,3,pins)
  assert(#pins==2 and pins[1].kind=="cannon" and pins[1].x==13 and pins[1].y==26)
  walk.walkTo(model,13,26,false,false)
  assert(game.route.goal.preferred=="up" and game.route.goal.gearDoor)
  walk.walkTo(model,13,24,false,false)
  assert(blocked==1 and not game.route)
  walk.walkTo(model,13,25,false,false)
  assert(game.route and not game.route.goal.preferred)
end

-- Only an active station can consume the boarding gesture. Closing a
-- track between drawing and tapping must invalidate the old button.
do
  local id="ZONE_63"
  local p={map="zone:63",x=14,y=39}
  local rides,blocked,open=0,0,true
  local game={player=p,field={},mode="field",walk=function(_,dir)
    assert(dir=="up");rides=rides+1
  end}
  local key="src.core.game5.field.Coaster"
  local prev=package.loaded[key]
  package.loaded[key]={canBoard=function(field,player,dir)
    return field==game.field and player==p and dir=="up" and player.x==14
  end,route=function() if open then return {kind="ride"} end end}
  local ds={generation=5,current=function()return {mapId=id,x=p.x,y=p.y}end}
  local display={ds=ds,sourceGame=game,stopWalk=function()end}
  local hands={available=function()return true end,cell=function(_,x,y)return x,y end,
    blocked=function()blocked=blocked+1 end}
  local walk=dofile("mod/kanto_gear/adapters/ds/walk.lua")(display,{mapId=id},
    {world={isBusy=function()return false end}},{},hands)
  local model={mapFull=true,overview={mapId=id},walkLayout={},rideButton={x=12,y=25,w=5}}
  assert(display.coasterReady())
  walk.walkTo(model,14,38,false,false)
  walk.walkTo(model,13,28,false,false)
  assert(rides==2)
  open=false
  walk.walkTo(model,13,28,false,false)
  assert(not display.coasterReady() and rides==2 and blocked==1)
  open,p.x=true,15
  assert(not display.coasterReady())
  p.x,game.motion=14,{}
  assert(not display.coasterReady())
  package.loaded[key]=prev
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

  -- Game5 returns odds for both foes but accepts a ball only after
  -- one leaves the active list. The roster still contains both.
  local first,last={},{}
  local b={mode="commands",foe=first,enemies={first,last},foes={first,last},
    stages={[last]={}},captureRoom=function(self) return self.room end,room=true}
  ds=adapter(false,b)
  display.ds=ds
  ds.itemIcon=function() end
  ds.panel=ds:bagPanel(snap)
  check("TWO WILD POKEMON")
  b.trainer=true;check("TRAINER BATTLE")
  b.trainer=nil;b.foe=last;b.enemies={last};b.room=false;check("NO SPACE")
  b.room=true;b.stages[last].hidden=true;check("OUT OF SIGHT")
  b.stages[last].hidden=nil;check(nil)
  b.enemies={first,last}
  assert(not ds:pressPanel("a") and ds.panel.notice=="TWO WILD POKEMON")
  ds:refusePanel("there is more than one wild Pokemon")
  assert(ds.panel.title=="TWO WILD POKEMON")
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
  native.foes=party
  party[4].status="sleep"
  local unova=adapter(false,native)
  unova.data.pokemon={}
  local seen=unova:prepareBattle({kind="trainer"}).trainerBalls
  assert(#seen==4 and not seen[3].alive and seen[4].alive and not seen[4].status and not seen[4].species)
  party[1].status,party[4].status=0,2
  unova.records={status=function(mon) return ({ "PAR","SLP" })[mon.status] end}
  seen=unova:prepareBattle({kind="trainer"}).trainerBalls
  assert(not seen[1].status and seen[4].status=="SLP" and not seen[4].species)
  assert(not unova:prepareBattle({kind="wild"}).trainerBalls)
end

do
  local runtime={}
  local snapshot={format="triple",active=4,prompt="moves",battlers={}}
  for id=0,5 do
    snapshot.battlers[id+1]={id=id,side=id%2==0 and "player" or "enemy",hp=10,maxHp=20,level=5}
  end
  local theme={format=function(_,fmt,...) return string.format(fmt,...) end,
    translate=function(_,text)return text end,statusName=function()return "" end}
  dofile("mod/kanto_gear/runtime/battle_models.lua")(
    theme,function()return false end,nil,nil,nil,nil,{},nil,{ds=adapter(false)},nil,runtime,
    {read=readModFile,options={get=function()return false end}},nil,{battle=snapshot,game={data={pokemon={}},save={}}})
  local rows=runtime.battleStatuses()
  assert(#rows==6 and rows.formation=="triple" and rows[5].active and not rows[1].active)
  snapshot.format="rotation"
  assert(runtime.battleStatuses().formation=="rotation")
  snapshot.format="single"
  assert(not runtime.battleStatuses())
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

-- Unova Battle Videos use native playback buttons but never live commands.
do
  local screen,hits=nil,0
  local b={mode="message",tape={playing={}}}
  function b:draw(time,index) screen=index end
  function b:tap(x,y,dual)
    assert(dual and x>=184 and y<24)
    hits=hits+1
  end
  local ds,inputs=adapter(false,b)
  ds.battle,ds.battleNative=nil,nil
  ds.game.mode,ds.game.adopted,ds.game.battle="battle",{battle=b},b
  ds.lifecycle={adventure=function(g) return g.player end}
  ds.game.checkBattle=function() assert(hits==1) end
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(ds,function() end)
  dofile("mod/kanto_gear/adapters/ds/battle.lua")(ds)
  assert(ds:replaying() and not ds:battleNative() and not ds:battle())
  assert(not ds:submitBattle({revision=7,kind="menu",choice="fight"}) and #inputs==0)
  ds:splitBattle(true)
  b:draw(0)
  assert(screen==1 and ds:fieldMenu()==b)
  ds:menuTouch("down",210,28)
  b.tape={playing={}}
  ds:menuTouch("up",210,28)
  assert(hits==0)
  ds:menuTouch("tap",210,28)
  assert(hits==1)
  ds:splitBattle(false)
  b:draw(0)
  assert(not screen and not ds:fieldMenu())
  b.tape={playing=false}
  assert(not ds:replaying() and ds:battleNative()==b)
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

-- Unova refusal hints follow the current battler, not the party lead.
do
  local mon = {moves={{id=39,pp=12}},item=220}
  local b = {mode="moves",hero=mon,stages={},
    label=function(_,member) assert(member==mon) return "Test" end,
    move=function(_,id) return {category=id==39 and 0 or 1,name="Move"..id} end,
    msg=function(_,bank,id,...)
      return table.concat({bank,id,...},"/")
    end}
  local ds = adapter(false,b)
  ds.data.moves.TAIL_WHIP = {index=39,name="Tail Whip"}
  local move = {id="TAIL_WHIP",disabled=true,pp=12}
  local function check(state,expected)
    b.stages[mon]=state
    assert(ds:moveRefusal(1,move)==expected)
  end
  check({disable=2,disabled=39},"14/595/Test/Tail Whip")
  check({taunt=3},"14/571/Test/Tail Whip")
  check({torment=true,last={id=39}},"14/580/Test")
  check({encore=2,encored=33},"15/100/Test/Move33")
  check({choice=55},"15/99/54/220/Move55")
  check({choice=39})
  check({disable=2,disabled=33})
  check({torment=true,last={id=33}})
  check({encore=2,encored=39})
  move.disabled=false
  check({taunt=3})
  move.disabled,move.pp=true,0
  check({taunt=3})
  move.pp,mon.moves[1].id=12,33
  check({taunt=3})
  mon.moves[1].id,b.mode=39,"commands"
  check({taunt=3})
  b.mode,b.msg="moves",function() error("unavailable text") end
  check({taunt=3})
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
do
  local ds=adapter(false)
  ds.world={map={id="ROUTE"},player={cellX=20,cellY=20}}
  ds.markers={mapId="ROUTE",rows={
    {kind="hidden",x=5,y=9},{kind="hidden",x=35,y=32},
    {kind="hidden",x=20,y=8},{kind="hidden",x=36,y=20},
    {kind="hidden",x=20,y=33},{kind="hidden",x=4,y=20},
    {kind="hidden",x=20,y=20,taken=true}
  }}
  assert(ds:dowsingRadius()==math.sqrt(369))
  assert(ds:dowsingReached(20,20,35,32,1))
  assert(not ds:dowsingReached(20,20,35,32,.99))
  local signals=ds:radarSignals()
  assert(#signals==2 and signals[1].dx==-15 and signals[2].dy==12)
  ds.game.player.rail=1
  assert(#ds:radarSignals()==0)
end
-- Game5 checks the base PP ceiling on both snapshot and submit.
do
  local move={id=33,pp=48,ppUps=3}
  local mon={moves={move},hp=70,maxHp=83}
  local base={pp=35,name="Tackle"}
  local b=setmetatable({hero=mon,p={party={mon}},data={pp=function() return 56 end}},
    {__index={move=function() return base end}})
  local ds=adapter(false,b)
  ds.game.player,ds.game.battle=b.p,b
  ds.lifecycle={adventure=function() return b.p end}
  ds.battle=nil
  local api=ds.mod.battle
  api.snapshot=function()
    if move.pp>b:move(33).pp then return nil,"battle snapshot unavailable" end
    return {revision=9}
  end
  api.submit=function()
    assert(b:move(33).pp==56 and b:move(33).name=="Tackle" and base.pp==35)
    return true
  end
  assert(ds:battle().revision==9 and ds:battle().revision==9 and not rawget(b,"move"))
  assert(ds:submitBattle({kind="menu"}) and not rawget(b,"move"))
  api.submit=function() error("interrupted") end
  assert(not pcall(ds.submitBattle,ds,{kind="menu"}) and not rawget(b,"move"))
  move.pp=57
  assert(not ds:battle())
  move.pp=48
  ds.number=function(_,kind) return kind=="item" and 38 or 33 end
  local info={hp=20,revive=false}
  ds.inventory={info=function() return info end}
  ds.unovaItems={useful=function(_,_,m) return m==mon end}
  local item={id="ETHER",needsMove=true}
  ds.panel=ds:partyPanel(item)
  assert(ds:medicineTargets(b)[1]==13)
  mon.hp,info.hp,info.revive=0,254,true
  assert(ds:medicineTargets(b)[1]==41)
  info={pp=10}
  local row={native=mon,moves={{id="TACKLE",pp=48,maxPp=56,ppUps=3}}}
  ds:syncPanel({prompt="menu",party={row}})
  assert(ds:medicineTargets(b)[1]=="+8 PP")
  info.singlePP=true
  local back=ds.panel
  ds.panel=ds:movePanel(item,1,back)
  assert(ds.panel.items[1].gain==8 and ds:pressPanel("a")=="item")
  move.ppUps=2
  assert(not ds:pressPanel("a") and ds.panel==back)
  ds.unovaItems.useful=function() return false end
  assert(ds:medicineTargets(b)[1]=="NO EFFECT" and not ds:pressPanel("a"))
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
  ds.four,ds.generation=false,5
  ds.game.battle=native
  ds.game.adopted={battle=native}
  ds.game.field={encounterMethod=function() return 1 end}
  ds.unovaRules={trapped=function() return false end}
  ds.save.pokedex={caught={}}
  native.kind,native.turn,native.foe.id="wild",1,504
  b.format,b.enemy.speciesId,b.enemy.species="single",504,"PATRAT"
  disp.Moments=dofile("mod/kanto_gear/features/moments.lua")
  encounter()
  b.enemy.shiny=false
  disp.walk.trip.stopUncaught=true
  encounter()
  disp.walk.trip.stopUncaught=false
  disp.ShinyHunt.active=function() return {species="PATRAT"} end
  encounter()
  disp.ShinyHunt.active=function() end
  b.enemy.species="GENESECT"
  encounter()
  b.enemy.species="PATRAT"
  native.flees=true
  encounter()
  native.flees=nil
  assert(#commands==5)
  encounter()
  assert(#commands==6 and commands[6]=="run")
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
-- Game5's world API calls the entire tutorial a script. Only ordinary
-- field control between scenes permits local map input.
do
  local ds=adapter(false)
  local g=ds.game
  local p={stage=1}
  g.player,g.mode,g.background=p,"field","field"
  g.quickSaveAllowed=function() return true end
  ds.player=function() return p end
  ds.mod.world={isBusy=function() return true,"script" end}
  assert(not ds:busy())
  for _,k in ipairs({"script","pending","motion","route","pendingTap","cannonFlight"}) do
    g[k]=true
    assert(ds:busy())
    g[k]=nil
  end
  p.stage=5
  assert(ds:busy())
  p.stage=0
  g.quickSaveAllowed=function() return false end
  assert(ds:busy())
end

-- A pan starting on the current Fly destination must never confirm it.
do
  local ds=adapter(false)
  local g=ds.game
  local taps,drags=0,0
  local map={upper=function() end,draw=function() end,
    tap=function() taps=taps+1 end,
    drag=function(game)
      assert(game.service.touch and game.service.dragX==128)
      game.service.place=nil
      drags=drags+1
    end}
  local entry={upper=function() end,draw=function() end}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(ds,function(name)
    if name=="src.core.game5.menu.TownMap" then return map end
    if name=="src.core.game5.menu.Entry" then return entry end
  end)
  local panel={places={},place={},screen=map,mode="fly",zoom=2}
  g.mode,g.background,g.script,g.service="services","field",{},panel
  g.dualScreen,ds.fieldAvailable=false,true
  assert(ds:fieldMenu()==panel and ds:unovaItemTop()==map.upper)
  ds:menuTouch("down",120,94)
  ds:menuTouch("move",134,94)
  ds:menuTouch("up",146,94)
  assert(drags==2 and taps==0 and not ds.menuDown)
  ds:menuTouch("down",120,94)
  panel.place={}
  ds:menuTouch("up",120,94)
  assert(taps==0)
  ds:menuTouch("down",120,94)
  ds:menuTouch("up",121,94)
  assert(taps==1)
  g.service={order={},count=2,screen=entry,index=1}
  assert(ds:fieldMenu()==g.service and ds:unovaItemTop()==entry.upper)
  assert(g.service.screen.gearLower==entry.draw)
end

-- The transfer bow uses full lower-screen coordinates even in single-screen mode.
do
  local ds=adapter(false)
  local g=ds.game
  local shots=0
  local play={pull=function(self,x,y,compact)
    assert(not compact and x==128)
    self.grip={x=x,y=y}
    return true
  end}
  local native={upper=function() end,draw=function() end,
    drag=function(game,x,y) game.service.play.grip.y=y end,
    lift=function(game)
      assert(game.service.pointer and play.grip.y>100)
      shots=shots+1
      game.service.pointer,play.grip=nil,nil
    end}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(ds,function(name)
    if name=="src.core.game5.offline.TransferLab" then return {Play=native} end
  end)
  local panel={play=play,art={},screen=native}
  g.mode,g.background,g.script,g.service="services","field",{},panel
  g.dualScreen,ds.fieldAvailable=false,true
  assert(ds:fieldMenu()==panel and ds:unovaItemTop()==native.upper)
  ds:menuTouch("down",120,84)
  ds:menuTouch("move",120,132)
  ds:menuTouch("cancel")
  assert(not play.grip and not panel.pointer and shots==0 and not ds.menuDown)
  ds:menuTouch("down",120,84)
  ds:menuTouch("up",120,135)
  assert(shots==1 and not ds.menuDown)
end

-- Dress Up takes continuous gestures. During a show, appeals fire on
-- press and only Back waits for release.
do
  local ds,keys=adapter(false,{})
  local g=ds.game
  local count,drag,lift=0,0,0
  local dress={upper=function() end,draw=function() end,
    tap=function() count=count+1 end,drag=function() drag=drag+1 end,lift=function() lift=lift+1 end}
  local view={draw=function() end,shade=function() return 0 end,
    hit=function(x,y) return x==32 and y==160 and 7 end}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(ds,function(name)
    if name=="src.core.game5.activities.Dressing" then return dress end
    if name=="src.core.game5.activities.MusicalView" then return view end
  end)
  ds.fieldAvailable=true
  g.mode,g.background,g.script,g.service="services","field",{},{screen=dress,outfit={}}
  assert(ds:fieldMenu()==g.service and ds:unovaItemTop()==dress.upper)
  ds:menuTouch("down",120,138)
  ds:menuTouch("move",120,95)
  ds:menuTouch("up",120,95)
  assert(count==1 and drag==2 and lift==1)
  ds:menuTouch("tap",120,188)
  assert(count==2 and lift==2)
  ds:menuTouch("down",120,138)
  ds:menuTouch("cancel")
  assert(lift==3 and not ds.menuDown)
  g.mode,g.service,g.musical="musical",nil,{scene={draw=function() end}}
  assert(ds:fieldMenu()==g.musical)
  ds:menuTouch("down",30,168)
  assert(g.musicalTap.x==32 and g.musicalTap.y==160)
  g.musicalTap=nil
  ds:menuTouch("up",120,187)
  assert(not g.musicalTap and #keys==0)
  ds:menuTouch("down",120,187)
  ds:menuTouch("move",180,187)
  ds:menuTouch("up",120,187)
  assert(#keys==0)
  ds:menuTouch("tap",120,187)
  assert(#keys==1 and keys[1]:match("press:b:"))
  ds.fieldAvailable=false
  assert(not ds:fieldMenu() and not ds:unovaItemTop())
end

-- A compact list must not redraw the 3D field for every cursor change.
do
  local ds=adapter(false)
  local g=ds.game
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(ds,function() end)
  local renders,draws,old=0,0,love.graphics
  local surface={}
  local function noop() end
  love.graphics={push=noop,pop=noop,origin=noop,setScissor=noop,setCanvas=noop,clear=noop,scale=noop,
    draw=function(canvas) assert(canvas==surface);draws=draws+1 end}
  ds.ensureLowerCanvas=function() return surface end
  g.player.map="zone:10"
  g.mode,g.background,g.script,g.service="services","field",{},{rows={"A","B"}}
  g.field={scene={map=g.player.map,draw=function() renders=renders+1 end}}
  ds.fieldAvailable=true
  ds:unovaItemTop()(g)
  g.service.index=2
  ds:unovaItemTop()(g)
  assert(renders==1 and draws==2)
  g.service={rows=g.service.rows}
  ds:unovaItemTop()(g)
  assert(renders==2 and draws==3)
  g.field.scene.map="zone:9"
  assert(not ds:unovaItemTop())
  g.field.scene.map=g.player.map
  g.service.box={}
  assert(not ds:unovaItemTop())
  g.service={screen={gearParty=true}}
  ds:unovaItemTop()(g)
  assert(renders==3 and draws==4)
  g.mode,g.usingPotion,g.service="party",true,nil
  ds:unovaItemTop()(g)
  ds:unovaItemTop()(g)
  assert(renders==4 and draws==6)
  g.script={}
  ds:unovaItemTop()(g)
  assert(renders==5 and draws==7)
  g.dualScreen=true
  assert(not ds:unovaItemTop())
  love.graphics=old
end

-- C-Gear opens only in the field after Fennel's gift. Its native
-- power action owns confirmation and a drag must never activate it.
do
  local ds=adapter(false)
  local g=ds.game
  local hits=0
  g.menu={idle=function() end}
  local gear={tap=function(game,x,y)
    assert(game==g)
    hits=hits+1
  end}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(ds,function(name)
    if name=="src.core.game5.menu.Gear" then return gear end
  end)
  g.mode,ds.fieldAvailable="field",true
  assert(not ds:openCGear())
  g.player.cgear=true
  assert(ds:openCGear() and ds:fieldMenu()==ds.cgearPanel)
  ds:menuTouch("down",208,177)
  ds:menuTouch("move",120,39)
  ds:menuTouch("up",208,177)
  assert(hits==0)
  ds:menuTouch("tap",120,39)
  assert(hits==1 and ds.cgearPanel)
  ds:menuTouch("tap",120,206)
  assert(hits==1 and not ds.cgearPanel)
  assert(ds:openCGear())
  ds:menuTouch("down",208,177)
  g.script={}
  ds:menuTouch("up",208,177)
  assert(not ds.cgearPanel and hits==1 and not ds:openCGear())
  g.script=nil
  assert(ds:openCGear())
  ds:menuTouch("tap",208,177)
  assert(hits==2 and not ds.cgearPanel)
  ds.generation=4
  assert(not ds:hasCGear())
end

-- Opening or paging a word list with buttons invalidates a held touch.
do
  local ds=adapter(false)
  local g=ds.game
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(ds,function() end)
  local key="src.core.game5.View"
  local old=package.loaded[key]
  local hits,screen=0,nil
  package.loaded[key]={tap=function() hits=hits+1 end}
  local words={stage="group",top=0,draw=function(_,i) screen=i end}
  g.mode,g.words,g.script,g.dualScreen,ds.fieldAvailable="words",words,{},false,true
  assert(ds:fieldMenu()==words)
  ds:unovaItemTop()(g)
  assert(screen==1)
  for _,change in ipairs({{"stage","list"},{"top",7},{"list",{}},{"prefix","P"},{"id",1},{"kind",2}}) do
    ds:menuTouch("down",60,90)
    words[change[1]]=change[2]
    ds:menuTouch("up",60,90)
    assert(hits==0)
  end
  ds:menuTouch("tap",60,90)
  assert(hits==1)
  g.dualScreen=true
  assert(not ds:unovaItemTop())
  package.loaded[key]=old
end

-- Global Terminal apps use their own pointer and two independent LCDs.
do
  local ds=adapter(false)
  local g=ds.game
  local hits,screen=0,nil
  local native={
    paint=function(_,index) screen=index end,
    pointer=function(_,x,y,upper)
      assert(x==128 and y==96 and upper==false)
      hits=hits+1
    end
  }
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(ds,function(name)
    if name=="src.core.game5.gts.App" then return native end
  end)
  local app=setmetatable({game=g,scene={},dark=0,view=1},{__index=native})
  g.mode,g.script,g.global,g.dualScreen,ds.fieldAvailable="global",{},app,false,true
  assert(ds:fieldMenu()==app)
  ds:unovaItemTop()(g)
  assert(screen==1)
  ds:menuTouch("down",120,108)
  app.scene={}
  ds:menuTouch("up",120,108)
  ds:menuTouch("down",120,108)
  app.question={}
  ds:menuTouch("up",120,108)
  ds:menuTouch("down",120,108)
  ds:menuTouch("up",140,108)
  assert(hits==0)
  ds:menuTouch("tap",120,108)
  assert(hits==1 and app.view==2)
  g.dualScreen=true
  assert(ds:fieldMenu()==app and not ds:unovaItemTop())
  ds:menuTouch("tap",120,108)
  assert(hits==2)
  app.detail={}
  assert(not ds:fieldMenu())
end

-- Native single-page services must keep taps local to the active page.
do
  local ds=adapter(false)
  local g=ds.game
  local pad,photo={draw=function() end},{draw=function() end}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(ds,function(name)
    if name=="src.core.game5.global.Pad" then return pad end
    if name=="src.core.game5.activities.MusicalPhoto" then return photo end
  end)
  local panel={digits="",at=1,screen=pad}
  g.mode,g.background,g.script,g.service="services","field",{},panel
  g.dualScreen,ds.fieldAvailable=false,true
  assert(ds:fieldMenu()==panel and panel.screen.gearLower==pad.draw)
  ds:menuTouch("down",120,94)
  panel.digits="0"
  ds:menuTouch("up",120,94)
  assert(not ds.menuDown)
  ds:menuTouch("down",120,94)
  panel.at=3
  ds:menuTouch("up",120,94)
  assert(not ds.menuDown)
  g.service={cast={},screen=photo}
  assert(ds:fieldMenu()==g.service and g.service.screen.gearLower==photo.draw)
  assert(not pad.gearLower and not photo.gearLower)
  g.player.map="zone:78"
  g.field={scene={map=g.player.map,draw=function() end}}
  assert(ds:unovaItemTop())
  g.dualScreen=true
  assert(not ds:unovaItemTop())
end

-- The Move Reminder keeps one service alive when its cursor changes.
do
  local ds=adapter(false)
  local g=ds.game
  local reminder={upper=function() end,draw=function() end}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(ds,function(name)
    if name=="src.core.game5.menu.Reminder" then return reminder end
  end)
  local panel={ids={33,43,22,35,74},mon={},top=1,at=0,screen=reminder}
  g.mode,g.background,g.script,g.service="services","field",{},panel
  g.dualScreen,ds.fieldAvailable=false,true
  assert(ds:fieldMenu()==panel and ds:unovaItemTop()==reminder.upper)
  assert(panel.screen.gearLower==reminder.draw)
  ds:menuTouch("down",120,94)
  panel.at=1
  ds:menuTouch("up",120,94)
  assert(not ds.menuDown)
  ds:menuTouch("down",120,94)
  panel.top=2
  ds:menuTouch("up",120,94)
  assert(not ds.menuDown)
end

-- Ready: scrolling is separate from activation. A changed order or
-- insertion cursor must invalidate a pending shortcut.
do
  local ds=adapter(false)
  local g,ready=ds.game,{}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(ds,function(name)
    if name=="src.core.game5.menu.Ready" then return ready end
  end)
  local list={21,22,23,24,10,15,16}
  local s={screen=ready,index=1,top=0}
  ds.fieldAvailable,ds.translate=true,function(k) return k end
  g.mode,g.background,g.script,g.service,g.player="services","field",{},s,{ready=list}
  g.text={get=function(_,bank,id) assert(bank==173) return "{ff00:2}"..id end}
  local activated=0
  function g:press(k)
    if k=="a" then activated=activated+1
    elseif k=="select" then s.line=s.index-1
    elseif k=="b" then s.line=nil
    elseif k=="down" then s.index=s.index+1
    elseif k=="up" then s.index=s.index-1 end
  end
  local function render()
    ds.promptModel=assert(ds:fieldPrompt(ds:fieldMenu()))
    return ds.promptModel
  end
  assert(render().entries[1].label=="21")
  ds:menuTouch("down",120,40)
  list[1],list[2]=list[2],list[1]
  render()
  ds:menuTouch("up",120,40)
  ds:menuTouch("tap",220,190)
  assert(activated==0 and s.index==6 and render().first==6)
  ds:menuTouch("tap",80,190)
  assert(s.line==5 and render().first==6)
  ds:menuTouch("down",120,40)
  s.line=6
  render()
  ds:menuTouch("up",120,40)
  assert(activated==0)
  ds:menuTouch("tap",110,190)
  assert(not s.line)
  render()
  ds:menuTouch("tap",120,70)
  assert(s.index==7 and activated==0)
  render()
  ds:menuTouch("tap",120,70)
  assert(activated==1)
end

-- The host reuses its pause menu. A release must refer to the same
-- opening, layout, shortcut and cursor, even when the owner is unchanged.
do
  local ds=adapter(false)
  local g=ds.game
  local buttonsCreated=0
  local buttons={new=function(cart,font)
    assert(cart==g.cart and font==g.font)
    buttonsCreated=buttonsCreated+1
    return {}
  end}
  local draws,actions,strokes=0,0,0
  local menu={choice=1,layout={1,3,4,5,6},openAt=2}
  function menu:scroll() return self.offset or 0 end
  function menu:draw() draws=draws+1 end
  function menu:tap(x,y)
    assert(math.abs(x-192)<1 and math.abs(y-92)<1)
    return 4
  end
  function g:menuAction(id) assert(id==4) actions=actions+1 end
  local card={draw=function() end,upper=function() end}
  function card.tap() strokes=strokes+1 end
  function card.drag() strokes=strokes+10 end
  function card.lift() strokes=strokes+100 end
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(ds,function(name)
    if name=="src.core.game5.menu.Buttons" then return buttons end
    if name=="src.core.game5.menu.TrainerCard" then return card end
  end)
  g.mode,g.cart,g.font,g.dualScreen="field",{},{},true
  ds:fieldMenu()
  assert(buttonsCreated==0)
  g.dualScreen=false
  ds:fieldMenu()
  ds:fieldMenu()
  assert(g.buttons and buttonsCreated==1)
  g.mode,g.background,g.menu,g.script,g.dualScreen,g.player="menu","field",menu,nil,false,{}
  ds.fieldAvailable=true
  assert(ds:fieldMenu()==menu)
  menu:draw()
  assert(draws==0)
  menu:gearDraw()
  g.dualScreen=true
  menu:draw()
  g.dualScreen,ds.fieldAvailable=false,false
  menu:draw()
  assert(draws==3 and not ds:fieldMenu())
  ds.fieldAvailable=true
  local function event(action) ds:menuTouch(action,180,104) end
  event("down");menu.openAt=5;event("up")
  event("down");menu.choice=2;event("up")
  event("down");menu.layout={3,4,5,6};event("up")
  event("down");g.player.ready=7;event("up")
  menu.offset=64;event("down");menu.offset=0;event("up")
  assert(actions==0)
  event("down");event("up")
  assert(actions==1)
  g.mode,g.script="options",{}
  local page={index=1}
  menu.recomp={top=function() return page end,draw=function() end,pointer=function() end}
  g.optionsPage=menu.recomp
  assert(ds:fieldMenu()==page)
  event("down");page.index=2;event("up")
  event("down");page={index=2};event("up")
  assert(not ds.menuDown)
  menu.recomp,g.mode,g.service=nil,"services",{screen=card,page="back",ink={}}
  assert(ds:fieldMenu()==g.service)
  event("down");event("move");event("cancel")
  assert(strokes==111 and not ds.menuDown)
  event("down");g.service.page="front";event("up")
  assert(strokes==212 and not ds.menuDown)
end

-- Only show native title rows. A held press cannot migrate between
-- saves, even when both saves offer the exact same set of commands.
do
  local ds=adapter(false)
  local g=ds.game
  local saved={"continue","new","gift","competition","exit"}
  local fresh={"new","exit"}
  local refused={"exit"}
  local title={rows=function(g) return g.continue and saved or g.refused and refused or fresh end}
  local gift={}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(ds,function(name)
    if name=="src.core.game5.menu.Title" then return title end
    if name=="src.core.game5.menu.MysteryGift" then return gift end
  end)
  ds.translate=function(k) return k end
  local function render()
    ds.promptModel=ds:fieldPrompt(ds:fieldMenu())
    return ds.promptModel
  end
  local key
  function g:press(k) key=k end
  g.mode,g.background,g.script,ds.fieldAvailable="titlesave","titlesave",nil,true
  g.cursor,g.continue=1,{}
  assert(#render().entries==5)
  ds:menuTouch("down",45,78)
  g.continue={}
  render()
  ds:menuTouch("up",45,78)
  assert(not key and g.cursor==1)
  ds:menuTouch("tap",45,78)
  assert(key=="a" and g.cursor==2)
  g.cursor,g.continue=1,nil
  assert(#render().entries==2)
  g.refused="damaged"
  assert(#render().entries==1 and ds.promptModel.entries[1].label=="EXIT GAME")
  g.mode,g.background,g.script="services","mysterygift",{}
  g.service={screen=gift,index=3,buttons={"Swap","Discard","Back"}}
  key=nil
  assert(render().entries[2].label=="Discard")
  ds:menuTouch("down",60,170)
  g.service.buttons={"Swap","Discard","Back"}
  render()
  ds:menuTouch("up",60,170)
  assert(not key)
  g.service={screen=gift,index=1,job={}}
  assert(render().entries[1].label=="CANCEL")
  ds:menuTouch("tap",80,160)
  assert(key=="b")
end

-- Opening choices still belong to the story coroutine. Changing scripts
-- or holding through a transition cannot confirm another choice.
do
  local ds=adapter(false)
  local g=ds.game
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(ds,function() end)
  ds.translate=function(k) return k end
  g.mode,g.background,g.script,ds.fieldAvailable="gender","gender",{},true
  g.cursor=1
  local count=0
  function g:press(k)
    if k=="a" and self.mode=="starter" and not self.choice then self.choice=1
    elseif k=="a" then count=count+1
    elseif self.mode=="gender" then self.cursor=3-self.cursor
    else self.choice=(self.choice-1+(k=="right" and 1 or -1))%3+1 end
  end
  local function render()
    ds.promptModel=ds:fieldPrompt(ds:fieldMenu())
    return ds.promptModel
  end
  assert(render().entries[2].label=="GIRL")
  ds:menuTouch("down",60,150)
  g.script={}
  render()
  ds:menuTouch("up",60,150)
  assert(count==0)
  ds:menuTouch("tap",60,150)
  assert(count==1 and g.cursor==2)
  g.mode,g.background,g.letter,g.giftTime="letter","field","Letter",1
  assert(render().entries[1].index==0)
  ds:menuTouch("tap",60,150)
  assert(count==2)
  g.mode,g.background,g.battle="starter","starter",{name=function(_,id) return tostring(id) end}
  assert(render().entries[3].label=="501")
  ds:menuTouch("tap",60,155)
  assert(count==3 and g.choice==3)
  g.mode,g.page,g.printing,g.time,g.zoomAt="confirm",{"Sure?"},function() return false end,1,1
  assert(not render())
  g.time=2
  assert(render().prompt[1]=="501")
  g.background="unrelated"
  assert(not render())
  g.mode,g.background,g.portrait="portrait","field",{id=495}
  assert(render().entries[1].index==0)
  ds:menuTouch("down",60,150)
  g.portrait={id=501}
  render()
  ds:menuTouch("up",60,150)
  assert(count==3)
  ds:menuTouch("tap",60,150)
  assert(count==4)
  g.portrait=nil
  assert(not render())
  g.mode,g.field="board",{gateCamera={}}
  assert(render().entries[1].index==0)
  ds:menuTouch("down",60,150)
  g.field.gateCamera={}
  render()
  ds:menuTouch("up",60,150)
  assert(count==4)
  ds:menuTouch("tap",60,150)
  assert(count==5)
  g.mode="gate"
  assert(not render())
end

-- Unova reuses the same naming object across sessions. A different key,
-- page, text or event must invalidate a pending confirmation.
do
  local ds=adapter(false)
  local g=ds.game
  local n={rows={{{x=24,y=40,w=16},{x=40,y=40,w=16}}},chars={}}
  g.mode,g.script,g.naming,ds.fieldAvailable="name",{},n,true
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(ds,function() end)
  local count=0
  function n:tap(x,y)
    assert(x==32 and y==48)
    return true,"Z"
  end
  function g:acceptName(done,text)
    assert(done and text=="Z")
    count=count+1
  end
  assert(ds:fieldMenu()==n)
  local function press() ds:menuTouch("down",30,63) end
  local function release() ds:menuTouch("up",30,63) end
  press();ds:menuTouch("move",45,63);release()
  press();n.rows={n.rows[1]};release()
  press();n.chars[1]="x";release()
  press();g.script={};release()
  press();ds:menuTouch("cancel");release()
  press();g.mode="field";release()
  g.mode,n.change="name",{}
  press();n.change=nil;release()
  assert(count==0 and not ds.menuDown)
  press();release()
  assert(count==1)
  ds:menuTouch("tap",30,63)
  assert(count==2)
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
  assert(page.unovaGrid(board(),1,"qwertz")[1][6]=="Z")
  for i=4,5 do
    local keys={}
    for j,line in ipairs({"QWERTYUIOP","ASDFGHJKL","ZXCVBNM-"}) do
      keys[j]={}
      for ch in line:gmatch(".") do table.insert(keys[j],i==4 and ch:lower() or ch) end
    end
    local first=keys[1][6]
    assert(page.unovaGrid(keys,i,"qwerty")[1][6]==first)
    assert(page.unovaGrid(keys,3,"qwertz")[1][6]==first)
    keys[2][1]="!"
    assert(page.unovaGrid(keys,i,"qwertz")[1][6]==first)
    keys[2][1]=i==4 and "a" or "A"
    assert(page.unovaGrid(keys,i,"qwertz")[1][6]==(i==4 and "z" or "Z"))
    assert(keys[3][1]==first and keys[3][8]=="-")
  end
end

-- Unova bag grouping uses the item record even with localized names.
do
  local ds=adapter(false)
  local ids={SMOKE_BALL=228,LIGHT_BALL=236,IRON_BALL=278,POKE_BALL=4,LOCALIZED=492,DREAM_BALL=576}
  ds.number=function(_,kind,key) if kind=="item" then return ids[key] end end
  ds.inventory={info=function(_,n)
    return {pocket=0,kind=(n==4 or n==492 or n==576) and 4 or 1}
  end}
  ds.text=function() return "Item" end
  ds.matchups=function() return {} end
  ds:buildData()
  for key,n in pairs(ids) do
    assert(ds.data.items[key].pocket==((n==228 or n==236 or n==278) and "ITEM" or "BALL"),key)
  end
end
-- Gear uses the same description bank as the native Unova summary.
do
  local ds = adapter(false)
  ds.records = {types={[0]="NORMAL"},categories={[1]="physical"}}
  ds.number = function(_,kind,id)
    if kind=="move" and id=="TACKLE" then return 33 end
  end
  ds.game.battle = {data={move=function(_,id)
    assert(id==33)
    return {name="Tackle",kind=0,category=1,pp=35}
  end}}
  ds.game.text = {get=function(_,bank,id)
    assert(bank==202 and id==33)
    return "Move text"
  end}
  ds.matchups = function() return {} end
  ds:buildData()
  assert(ds.data.moves.TACKLE.description=="Move text")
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

do
  local ds = adapter(false)
  ds.lifecycle = {adventure = function(game) return game.player end}
  local a, b = {id=501,moves={{id=33,pp=12}}}, {id=504}
  ds.game.player.party = {a,b}
  local refreshes = 0
  ds.refreshParty = function() refreshes = refreshes + 1 end
  local initial = ds:partyRevision()
  a.moves[1].pp = 11
  assert(ds:partyRevision()==initial)
  a.moves[1] = {id=33,pp=10}
  assert(ds:partyRevision()==initial)
  a.moves[1].id = 39
  local replaced = ds:partyRevision()
  assert(replaced~=initial)
  ds.game.player.party = {b,a}
  local swapped = ds:partyRevision()
  assert(swapped~=replaced)
  b.item = 17
  assert(ds:partyRevision()~=swapped and refreshes==4)
end

-- DS healing commands are slot-based. Preserve both selected
-- records across every ordering, including identical-looking teammates.
for _,four in ipairs({true,false}) do
  local ds=adapter(four)
  ds.lifecycle={adventure=function(g) return g.adopted and g.player end}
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

  local left,right={},{}
  native.enemies,native.lanes={right,left},{[left]=1,[right]=3}
  runtime.ds=adapter(false,native)
  battle.double,battle.format=false,"triple"
  battle.battlers[3]={id=5,side="enemy"}
  battle.battlers[2].absent=true
  theme.style="hgss"
  runtime.enemyInfoSelection=nil
  assert(select(2,runtime.dsCommandAt(100,88))==nil)
  assert(select(2,runtime.dsCommandAt(100,120))==nil)
  local _,third,active=runtime.dsCommandAt(100,170)
  assert(third==5 and active==right)
  tap(100,170)
  assert(runtime.enemyInfoSelection==5)
  native.lanes[left],native.lanes[right]=3,1
  assert(select(3,runtime.dsCommandAt(52,180))==left)
  runtime.enemyInfoSelection=nil
  battle.format="rotation"
  theme.style="classic"
  tap(45,115)
  assert(runtime.enemyInfoSelection==5)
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
-- Game5 has continuous route crossings, disconnected indoor origins,
-- and guards that walk the player backwards after a dialogue.
do
  local display={ds=setmetatable({origin={mapId="A",x=100,y=20}},DS),walkField={}}
  local game={player={}}
  display.ds.game=game
  local at,busy,manual,ended,pressed,wall=100
  function display.walkField.steering() return manual end
  function display.noticeShadeActive() return false end
  function display.endJourney(reason) ended=reason or "cancelled" end
  local function point(x)
    return {mapId=x==103 and "B" or "A",x=x,y=20}
  end
  local world={}
  function world:current() return point(at) end
  function world:isBusy() return busy end
  function world:canStep(x,y,dir,from)
    assert(from.mapId=="A" and y==20)
    if dir=="right" and x~=wall then return point(x+1) end
  end
  local input={press=function(_,_,dir) pressed=dir;return dir end}
  local step,preview=dofile("mod/kanto_gear/adapters/ds/unova_journey.lua")(display,{world=world,input=input},{})
  local ok,node,goal=coroutine.resume(preview(game,3,0,"B"))
  assert(ok and node.next.next.next.x==3 and goal.x==3 and goal.y==0 and not pressed)
  wall=101
  local success,path,_,reason=coroutine.resume(preview(game,3,0,"B"))
  assert(success and not path and reason=="PATH BLOCKED" and not pressed)
  wall=nil
  local function trip() return {destination="B",wait=0,failures=0,blocked={},mode="run"} end
  game.mode,game.scriptError,game.page="dialogue","Zone 263, error",{"Zone 263,"}
  step(trip(),game)
  assert(ended=="PATH BLOCKED" and not pressed)
  game.mode,game.scriptError,game.page,ended=nil,nil,nil,nil
  -- The walk to Black City reaches over 41k states. The planning
  -- coroutine must still yield before issuing the first direction.
  local normal=world.canStep
  function world:canStep(x,y,dir)
    if dir=="right" then return {mapId=x==41856 and "B" or "A",x=x+1,y=y} end
  end
  local long=trip()
  step(long,game)
  assert(long.job and not pressed and not ended)
  for i=1,1800 do
    if pressed or ended then break end
    step(long,game)
  end
  assert(pressed=="right" and not ended)
  world.canStep,pressed=normal,nil
  -- A local pin must not finish at the map boundary or at departure.
  local pinned=trip()
  pinned.destination="A"
  pinned.target={point={worldX=102,worldZ=20}}
  step(pinned,game)
  assert(not ended and pressed=="right" and pinned.node.next.next.x==2)
  at,pressed=101,nil
  step(pinned,game)
  assert(not ended and pressed=="right")
  at,pressed=102,nil
  step(pinned,game)
  assert(ended=="ARRIVED" and not pressed)
  at,ended=100,nil
  local t=trip()
  step(t,game)
  assert(pressed=="right" and t.runToken=="b" and not t.expected)
  assert(t.node.x==0 and t.node.next.next.x==2 and not t.node.next.next.next)
  at=101
  step(t,game)
  assert(t.node.x==1)
  at=102
  step(t,game)
  assert(t.expected.to=="B")
  at=103
  step(t,game)
  assert(ended=="ARRIVED")
  t,ended,at=trip(),nil,100
  step(t,game)
  game.mode,busy,at,pressed="dialogue",true,101,nil
  step(t,game)
  assert(not pressed and not ended)
  game.mode,busy,at="field",false,100
  step(t,game)
  assert(ended=="PATH BLOCKED" and not pressed)
  t,ended,manual=trip(),nil,true
  step(t,game)
  assert(ended=="cancelled" and not pressed)
  manual,ended=false,nil
  step(t,game)
  at,wall,pressed=101,101,nil
  step(t,game)
  assert(not t.node and not pressed)
  step(t,game)
  assert(ended=="PATH BLOCKED" and not pressed)

  -- Register the expected map before a synchronous flight. A refusal
  -- or a locked town must still allow movement on the current map.
  local attempts,allowed,open=0,true,true
  function world:canFly() return true end
  function world:flyTo(id)
    assert(id=="B" and t.expected.to==id and t.expected.flight)
    attempts=attempts+1
    return allowed
  end
  function display.ds:travelAtlas()
    return {places={{mapId="A",x=0,y=0,current=true},{mapId="B",x=1,y=0,fly=open}}}
  end
  at,wall,ended=100,nil,nil
  t=trip()
  t.mode="fly"
  step(t,game)
  assert(t.flew and attempts==1 and not pressed)
  at=103
  step(t,game)
  assert(ended=="ARRIVED")
  t,allowed,at,ended=trip(),false,100,nil
  t.mode="both"
  step(t,game)
  assert(not t.flew and not t.expected and attempts==2 and pressed=="right")
  step(t,game)
  assert(attempts==2)
  t,open,pressed=trip(),false,nil
  t.mode="fly"
  step(t,game)
  assert(pressed=="right" and attempts==2)
  -- A previous indoor leg has no next tile after reaching open air.
  t,open,pressed=trip(),true,nil
  t.path=point(100)
  t.mode="fly"
  step(t,game)
  assert(pressed=="right" and attempts==3 and t.path.next.x==101)

  local reachable=false
  display.ds.unovaWorld={world={map=function(_,id) return id end}}
  game.field={zone=function() return {x=2,y=1,startHeight=8} end,isRailMap=function() return true end}
  display.ds.unovaRails={spot=function(_,probe,x,y,line)
    assert(probe.map=="C" and line==2 and x==8 and y==1)
    return 17,21
  end}
  function display.ds:travelAtlas()
    return {places={{mapId="A",x=0,y=0,current=true},{mapId="C",x=7,y=0,fly=true},{mapId="B",x=8,y=0}}}
  end
  function world:canStep(x,y,dir,from)
    if from.mapId=="C" then
      assert(x==17 and y==21 and from.rail.line==2)
      if reachable and dir=="up" then return point(103) end
    elseif dir=="right" then return point(x+1) end
  end
  function world:flyTo(id)
    assert(id=="C" and reachable)
    attempts=attempts+1
    return true
  end
  t,pressed=trip(),nil
  t.mode="fly"
  step(t,game)
  assert(pressed=="right" and attempts==3)
  t,pressed,reachable=trip(),nil,true
  t.mode="fly"
  step(t,game)
  assert(not pressed and attempts==4 and t.path.mapId=="C" and t.path.next.mapId=="B")
end
-- Regional travel can look beyond both banks without changing the live
-- player's Surf state. A missing move must not mask a longer dry route.
do
  local known, detour, ended, pressed, actions = false, false, nil, nil, 0
  local p={map="A",x=0,y=0,dir="right",services={}}
  local field={}
  function field:water(_,x,y) return y==0 and (x==2 or x==3) end
  function field:attribute(_,x,y) return y==0 and (x==1 or x==4) and 68 or 0 end
  function field:objectAt() end
  function field:gridCell() return 1,1 end
  function field:mapName() return "A" end
  function field:tile(probe,x,y)
    return y==0 and (x==0 or x==5 or self:water(probe,x,y)) and "floor" or "wall"
  end
  local game={player=p,field=field}
  local function identity(_,v) return v end
  local api={map=identity,name=identity}
  function api.stepFrom(shadow,map,x,y,dir)
    assert(shadow.player~=p and shadow.player.services~=p.services)
    if dir=="right" and x==2 and shadow.player.services.surf==map then return {map=map,x=3,y=0} end
  end
  local ds={game=game,unovaWorld={world=api},unovaServices={user=function() return known end},
    unovaBike=function() end,unovaRepel=function() end}
  local display={ds=ds,walkField={steering=function() end},noticeShadeActive=function() end,
    endJourney=function(reason) ended=reason end}
  local world={isBusy=function() end,current=function() return {mapId=p.map,x=p.x,y=p.y} end}
  function world:canStep(x,y,dir)
    if dir=="right" and x==5 then return {mapId="B",x=6,y=y} end
    if dir=="right" and x==2 and p.services.surf then return {mapId="A",x=3,y=0} end
    if detour and dir=="down" and x==0 and y==0 then return {mapId="A",x=0,y=1} end
    if detour and dir=="right" and y==1 then return {mapId="A",x=x+1,y=1} end
  end
  function world:useFieldAction(id)
    assert(id=="surf" and known)
    actions=actions+1
    return true
  end
  local input={press=function(_,_,dir) pressed=dir end}
  local step=dofile("mod/kanto_gear/adapters/ds/unova_journey.lua")(display,{world=world,input=input,log={warn=function(_,_,err) error(err) end}},{})
  local function trip() return {destination="B",wait=0,failures=0,blocked={},mode="walk"} end
  step(trip(),game)
  assert(ended=="NEED SURF" and not pressed and actions==0 and not p.services.surf)
  ended,detour=nil,true
  step(trip(),game)
  assert(not ended and pressed=="down" and actions==0)
  known,detour,pressed=true,false,nil
  local t=trip()
  step(t,game)
  assert(actions==1 and not pressed and not p.services.surf)
  p.x,p.services.surf=2,"A"
  step(t,game)
  assert(pressed=="right" and actions==1)
  p.x,pressed=3,nil
  step(t,game)
  assert(not pressed and actions==2)
  p.x,p.services.surf=5,nil
  step(t,game)
  assert(pressed=="right" and t.expected.to=="B")
  -- Shallow ground cancels Surf by walking, while a seamless water
  -- crossing must check the landing using the destination map.
  p.x,p.services.surf,pressed=3,"A",nil
  function api.stepFrom(_,_,x,_,dir)
    if x==3 and dir=="right" then return {map="A",x=4,y=0} end
    if x==4 and dir=="right" then return {map="B",x=5,y=0} end
  end
  function world:canStep(x,_,dir)
    if dir=="right" then return {mapId="A",x=x+1,y=0} end
  end
  t=trip()
  step(t,game)
  assert(pressed=="right" and not t.path.next.wet and not t.path.next.surf and actions==2)
  function api.stepFrom(_,_,_,_,dir)
    if dir=="right" then return {map="B",x=4,y=0} end
  end
  function field:water(probe,x,y) return probe.map=="B" and x==4 and y==0 end
  function world:canStep(_,_,dir)
    if dir=="right" then return {mapId="B",x=4,y=0} end
  end
  t=trip()
  step(t,game)
  assert(t.path.next.wet and t.expected.to=="B" and p.map=="A" and p.services.surf=="A")
end

-- Game5 native battle panels must retain their own button geometry
-- while the main screen keeps drawing the field.
do
  local adapter={}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(adapter,function() end)
  dofile("mod/kanto_gear/adapters/ds/battle.lua")(adapter)
  local taps,checked,screen=0,0
  local b={mode="bag",sack={page="pockets"}}
  function b:draw(time,index) screen=index end
  function b:tap(x,y,dual)
    assert(x==128 and y==96 and dual)
    taps=taps+1
  end
  local g={mode="battle",battle=b,checkBattle=function() checked=checked+1 end}
  local ds=setmetatable({game=g,battleNative=function()return b end},{__index=adapter})
  ds:splitBattle(true)
  b:draw(0)
  assert(screen==1 and ds:fieldMenu()==b)
  b:draw(0,2)
  assert(screen==2)
  local function touch(action,x) assert(ds:menuTouch(action,x or 120,108)) end
  touch("down");touch("move",138);touch("up")
  touch("down");b.sack.page="items";touch("up")
  touch("down");touch("cancel");touch("up")
  assert(taps==0 and checked==0)
  touch("down");touch("up")
  assert(taps==1 and checked==1)
  b.mode,b.roster="party",{page="party"}
  touch("down");b.roster.page="moves";touch("up")
  assert(taps==1)
  touch("tap")
  assert(taps==2 and checked==2)
  ds.panel={kind="party",native=true}
  b:draw(0)
  assert(screen==1 and not ds:fieldMenu())
  b:draw(0,2)
  assert(screen==2)
  ds:splitBattle(false)
  b:draw(0)
  assert(not screen)
  ds.panel=nil
  ds:splitBattle(false)
  b:draw(0)
  assert(not screen and not ds:fieldMenu())
  ds:splitBattle(true)
  b.mode="commands"
  b:draw(0)
  assert(not screen and not ds:fieldMenu())
end
do
  local attach=assert(loadfile("mod/kanto_gear/adapters/ds/unova_terrain.lua"))()
  local original=love
  local created,released,stack=0,0,0
  local function noop() end
  local graphics={
    push=function() stack=stack+1 end, pop=function() stack=stack-1 end,
    reset=noop,setCanvas=noop,clear=noop,setDepthMode=noop,setShader=noop,draw=noop,
    newShader=function() return {send=noop} end,
    newCanvas=function()
      created=created+1
      return {setFilter=noop,release=function() released=released+1 end}
    end,
  }
  love={graphics=graphics}
  local field={
    zone=function() return {} end,room=noop,mapName=noop,
    cell=function(_,_,x,y) if y==0 and x>=0 and x<3 then return x+1 end end,
  }
  local view={}
  local warned=false
  attach({game={field=field,player={map="route"}},origin={x=0,y=0},
    mod={log={warn=function() warned=true end}}},view)
  local function draw() view.drawLand(0,0,1,0,0,96,32) end
  draw()
  assert(created==0 and not view.refreshLand())
  -- Block 250 has no owner and does not belong to Route 4's prop bank.
  local attempts=0
  field.cell=function(_,_,x,y)
    if x==1 and y==1 then return 250,4294967295 end
    if y==0 and x>=0 and x<3 then return x+1,326 end
  end
  field.mapName=function(_,id) if id==326 then return "route" end end
  field.zone=function(_,map) if map=="route" then return {} end end
  field.scene={map="route",season=1,blocks={},block=function(self,id)
    if id==250 then attempts=attempts+1;error("Unknown Black building") end
    self.blocks[id]={}
    return self.blocks[id]
  end}
  assert(view.refreshLand())
  draw()
  assert(created==2 and view.refreshLand())
  draw()
  draw()
  assert(created==3 and not view.refreshLand() and not next(field.scene.blocks))
  assert(attempts==1 and not warned)
  field.scene.season=2
  assert(view.refreshLand())
  draw()
  assert(released==3 and created==5)
  graphics.clear=function() error("unsupported depth buffer") end
  draw()
  assert(released==created and stack==0 and warned and not view.drawLand and not view.refreshLand)

  -- The courtyard spans two canvas columns. A late statue mesh
  -- invalidates both once, without re-baking every frame.
  do
    local name="src.core.game5.field.LeagueStatueView"
    local old=package.loaded[name]
    local calls,seen=0,{}
    package.loaded[name]={props=function()
      calls=calls+1
      return {{id=0,x=32,z=42},{id=1,x=32,z=42,active=true},
        {id=2,x=34,z=44,active=true},{id=3,x=28,z=39,active=false}}
    end}
    local zone={id=137,matrix={width=2,height=2}}
    local scene={map="zone:137",season=1,blocks={},block=function()return {} end}
    local f={scene=scene,zone=function()return zone end,room=noop,mapName=noop,
      supportsRail=function()return true end,cell=function()return 1,137 end}
    local v={}
    graphics.clear,graphics.setMeshCullMode=noop,noop
    graphics.draw=function(mesh) if mesh.id then seen[mesh.id]=(seen[mesh.id] or 0)+1 end end
    attach({game={field=f,player={map=scene.map}},origin={x=0,y=0},
      mod={log={warn=function(_,_,err)error(err)end}}},v)
    local function frame() v.drawLand(0,0,8,0,256,512,256) end
    frame()
    assert(not v.refreshLand() and calls==0)
    scene.leagueStatueMeshes={}
    for i=0,3 do scene.leagueStatueMeshes[i]={{alpha=1,mesh={id=i,getTexture=function()return true end}}} end
    assert(v.refreshLand())
    frame()
    frame()
    assert(calls==2 and seen[0]==2 and seen[2]==2 and not seen[1] and not seen[3])
    assert(not v.refreshLand())
    v.drawLand(0,0,8,0,256,0,0)
    assert(created==released)
    graphics.draw,package.loaded[name]=noop,old
    local pad={x=17,y=8,script=3,var=16394,value=555}
    zone={id=142,matrix={width=1,height=1},triggers={pad}}
    scene.map="zone:142"
    local player={map=scene.map,vars={}}
    local oldRect,oldColor,hits=graphics.rectangle,graphics.setColor,0
    graphics.setColor=noop
    graphics.rectangle=function(_,x,y,w,h)
      if x==136 and y==64 and w==8 and h==8 then hits=hits+1 end
    end
    attach({game={field=f,player=player},origin={x=0,y=0},
      mod={log={warn=function(_,_,err)error(err)end}}},v)
    local function room() v.drawLand(0,0,8,0,0,256,256) end
    room()
    assert(hits==0 and not v.refreshLand())
    player.vars[16394]=555
    assert(v.refreshLand())
    room()
    assert(hits==1 and not v.refreshLand())
    player.vars[16394]=0
    assert(v.refreshLand())
    room()
    assert(hits==1)
    v.drawLand(0,0,8,0,0,0,0)
    graphics.rectangle,graphics.setColor=oldRect,oldColor
  end

  -- Only adjacent outdoor cells owned by a zone on the same matrix
  -- can extend the live Explorer. Ignore decorative and rail blocks.
  do
    local matrix={width=29,height=27}
    local a,b={id=317,matrix=matrix},{id=397,matrix=matrix}
    local rail=false
    local f={zone=function(_,map) return map=="route" and a or b end,room=noop,
      mapName=function(_,id) if id==397 then return "city" end end,
      supportsRail=function(_,map) return rail and map=="city" end,
      cell=function(_,_,x,y)
        if x==24 and y==20 then return 5,397 end
        if x==24 and y==21 then return 4,317 end
        return 104,4294967295
      end}
    local v={width=64,height=96}
    attach({game={field=f,player={map="route"}},origin={x=736,y=672}},v)
    assert(v.connectedLand(54,-4)=="ZONE_397" and not v.connectedLand(54,0) and not v.connectedLand(12,-4))
    local _,top=v.extendLand(-272,0,236,146,8,54.5,1.5)
    assert(top==61)
    rail=true
    assert(not v.connectedLand(54,-4))
    rail=false
    b.matrix={}
    assert(not v.connectedLand(54,-4))
    b.matrix=matrix
    v.cave=true
    assert(not v.connectedLand(54,-4))
  end

  -- Preview a remote pin from inside a room. No partial overlay, no
  -- inherited rail, no writes into the active scene or player.
  local drawn=0
  graphics.clear=noop
  graphics.draw=function() drawn=drawn+1 end
  local away={map="room",x=5,y=6,rail=19,upper=true}
  field.scene.map="room"
  field.blocks={[12]="static",[65540]="live city"}
  function field.scene:block(id,zone,p)
    assert(self.field.blocks[12]=="static" and not self.field.blocks[65540])
    assert(self.field~=field and self.map=="route" and self.season==2)
    assert(p.map=="route" and p.x==22 and p.y==12 and not p.rail and not p.upper)
    self.field.blocks[id]=true
    self.blocks[id]={}
    return self.blocks[id]
  end
  local remote={}
  attach({game={field=field,player=away},origin={x=99,y=99}},remote,
    {map="route",x=0,y=0,focus={x=22,y=12}})
  local function pin() remote.drawLand(0,0,1,0,0,96,32,true) end
  local start=created
  pin()
  assert(remote.refreshLand() and created==start+2 and drawn==0)
  pin()
  assert(not remote.refreshLand() and created==start+3 and drawn==3)
  assert(away.map=="room" and away.rail==19 and away.upper and field.scene.map=="room")
  assert(field.blocks[65540]=="live city" and not field.blocks[1] and not next(field.scene.blocks))
  remote.releaseLand()
  assert(released==created and not remote.drawLand and not remote.refreshLand)
  graphics.draw=noop

  -- Skyarrow uses 128-tile mesh cells and two roads above the same
  -- map location. Change decks without replacing the scene or panning.
  local player={map="sky",rail=1}
  local zone={id=249,matrix={width=2,height=3}}
  local offsets,shaders,cuts={},0,{}
  graphics.clear=noop
  graphics.newShader=function()
    shaders=shaders+1
    return {send=function(_,name,value)
      if name=="offset" then offsets[value[1]]=value[3] end
      if name=="crossing" then cuts[#cuts+1]=value end
    end}
  end
  function field:zone() return zone end
  function field:cell(_,x,y)
    assert(x>=0 and x<2 and y>=0 and y<3)
    return 639+x*3+y,249
  end
  field.scene={map="sky",season=1,blocks={},block=function()
    return {{x=0,y=0,z=0,angle=0,parts={}}}
  end}
  view={}
  attach({game={field=field,player=player},origin={x=0,y=0}},view)
  local function deck() view.drawLand(-96,-256,1,0,0,32,32) end
  deck()
  assert(offsets[-768]==768 and offsets[1280]==768 and shaders==1)
  local count=created
  deck()
  assert(created==count and not view.refreshLand())
  player.rail=15
  assert(view.refreshLand())
  deck()
  assert(created==count+1 and shaders==2 and not view.refreshLand())
  player.rail=1
  deck()
  assert(created==count+2 and shaders==2 and stack==0)

  assert(#cuts==2 and cuts[1][1]==0 and cuts[1][2]==1 and cuts[1][3]==64 and cuts[1][4]==352)

  -- The northbound cutaway belongs to block 30 only. An adjacent
  -- highway block and a second draw must not issue another cut.
  player.map,player.rail="route4",nil
  field.scene.map=player.map
  zone={id=326}
  function field:room() return nil end
  function field:cell(_,x,y) if y==16 and (x==13 or x==14) then return 17+x,326 end end
  view={}
  attach({game={field=field,player=player},origin={x=0,y=0}},view)
  count=created
  for i=1,2 do view.drawLand(-416,-512,1,0,0,64,32) end
  assert(created==count+2 and #cuts==3 and not view.refreshLand())
  assert(cuts[3][1]==1 and cuts[3][2]==0 and cuts[3][3]==-72 and cuts[3][4]==48)

  -- The League entrance uses one 64x64 mesh. All four quadrant
  -- canvases must sample its root and retain the two-cell draw budget.
  player.map,player.rail="league",nil
  field.scene.map=player.map
  zone={id=136,matrix={width=1,height=1}}
  function field:room() return 120 end
  function field:block(index) assert(index==120);return {width=64,height=64} end
  function field:cell(_,x,y) if x==0 and y==0 then return 120,136 end end
  local quadrants={}
  graphics.newShader=function()
    return {send=function(_,name,value)
      if name=="offset" then quadrants[value[1]..":"..value[3]]=true end
    end}
  end
  view={}
  attach({game={field=field,player=player},origin={x=0,y=0}},view)
  count=created
  view.drawLand(0,0,1,0,0,64,64)
  assert(created==count+2 and view.refreshLand())
  view.drawLand(0,0,1,0,0,64,64)
  assert(created==count+4 and not view.refreshLand())
  for _,x in ipairs({-256,256}) do for _,y in ipairs({-256,256}) do
    assert(quadrants[x..":"..y])
  end end
  view.drawLand(0,0,1,32,32,32,32)
  assert(created==count+4 and stack==0)

  -- Switches follow the current stage even with a stationary camera.
  local gym={map="zone:7",vars={[0x4082]=1}}
  local room={id=7,indoor=true,triggers={
    {var=0x4082,value=1,x=9,y=16,width=1,height=1},
    {var=0x4082,value=2,x=12,y=6,width=1,height=1},
    {var=0x4082,value=2,x=11,y=2,width=3,height=1}}}
  local arena={zone=function() return room end,room=noop,mapName=noop,
    scene={map=gym.map,season=1,blocks={},block=function() return {} end},
    cell=function(_,_,x,y) if x==0 and y==0 then return 1,7 end end,
    curtains=function(_,p) return p.vars[0x4082]==1 and {{x=9,y=14}} or {} end}
  local gate,plate
  graphics.setColor=noop
  graphics.rectangle=function(_,x,y,w,h)
    if w==56 then gate=y elseif w==8 then plate=x end
  end
  view={}
  attach({game={field=arena,player=gym},origin={x=0,y=0}},view)
  view.drawLand(0,0,8,0,0,256,256)
  assert(gate==112 and plate==72 and not view.refreshLand())
  gate,plate,count=nil,nil,created
  gym.vars[0x4082]=2
  assert(view.refreshLand())
  view.drawLand(0,0,8,0,0,256,256)
  assert(not gate and plate==96 and created==count and not view.refreshLand())

  -- A Castelia passage stays closed until both switches are active.
  -- Changing its overlay must not allocate another terrain canvas.
  local module="src.core.game5.field.CasteliaGates"
  local old=package.loaded[module]
  local reads=0
  package.loaded[module]={
    load=function(f)
      assert(f==arena)
      reads=reads+1
      return {walls={[1]={x=12,y=14}}}
    end,
    wallOpen=function(p,wall)
      return not wall or p.vars[16390]==1 and p.vars[16391]==1
    end,
  }
  local barriers=0
  graphics.rectangle=function(_,x,y,w,h)
    if w==24 and h==6 then
      assert(x==88 and y==113)
      barriers=barriers+1
    end
  end
  gym.map,room.id,arena.scene.map="zone:29",29,"zone:29"
  view={}
  attach({game={field=arena,player=gym},origin={x=0,y=0}},view)
  local function paintGym() view.drawLand(0,0,8,0,0,256,256) end
  paintGym()
  count=created
  assert(barriers==1 and not view.refreshLand())
  gym.vars[16390]=1
  assert(not view.refreshLand())
  gym.vars[16391]=1
  assert(view.refreshLand())
  paintGym()
  assert(barriers==1 and not view.refreshLand())
  gym.vars[16390]=0
  assert(view.refreshLand())
  paintGym()
  assert(barriers==2 and created==count and reads==1)
  package.loaded[module]=old
  -- The second pivot is mirrored. Each button changes only its own
  -- arms, with the terrain cache retained for every combination.
  gym.map,room.id,arena.scene.map="zone:114",114,"zone:114"
  room.triggers={}
  for i=1,3 do
    room.triggers[i]={script=3+i,var=16399,x=i,y=4,width=1,height=1}
  end
  local arms,plates
  graphics.rectangle=function(_,x,y,w,h)
    if w==16 and h==8 then arms[#arms+1]=x end
    if w==8 and h==16 then arms[#arms+1]=y end
    if w==10 and h==10 then plates=plates+1 end
  end
  view={}
  attach({game={field=arena,player=gym},origin={x=0,y=0}},view)
  for mask=0,7 do
    arms,plates={},0
    for i=1,3 do gym.vars[0x4000+i]=math.floor(mask/2^(i-1))%2 end
    assert(view.refreshLand())
    paintGym()
    if mask==0 then count=created end
    assert(plates==3 and #arms==6 and created==count and not view.refreshLand())
    for i,t in ipairs({{18,54},{55,43},{17,33}}) do
      local moved=gym.vars[0x4000+i]==1
      assert(arms[i*2-1]==8*(t[1]-((i==2)==moved and 1 or 0)))
      assert(arms[i*2]==8*(t[2]-(moved and 1 or 0)))
    end
  end
  love=original
end
do
  local h={}
  dofile("mod/kanto_gear/ui/skins/dex.lua")(h,{pokedexPage={}}, {hex=tostring})
  local choices={"walk","run"}
  local view={departure={ds=317},controls={{choices=choices}}}
  assert(not h:departureHit(55,84,view))
  choices[3]="bike"
  assert(h:departureHit(55,84,view).index==3)
  view.controls[2],view.controls[3]={choices={1,2,3}},{choices={1,2,3,4}}
  assert(h:departureHit(55,84,view).index==3)
  assert(h:departureHit(110,165,view)=="encounters")
  assert(h:departureHit(110,129,view).field=="textSpeed")
  assert(not h:departureHit(175,84,view))
  local p={map="route",x=788,y=732}
  local count,calls,allowed=0,0,false
  local ds=setmetatable({game={player=p},generation=5,
    inventory={count=function(player,item) assert(player==p and item==450);return count end},
    mod={world={useFieldAction=function(_,id)
      assert(id=="bicycle")
      calls=calls+1
      if allowed then p.cycling=not p.cycling;return true end
    end}}},DS)
  local state={}
  assert(not ds:unovaBike(state,"bike") and calls==0)
  count=1
  assert(not ds:unovaBike(state,"bike") and calls==1)
  assert(not ds:unovaBike(state,"bike") and calls==1)
  p.y,allowed=731,true
  assert(ds:unovaBike(state,"bike") and p.cycling)
  assert(not ds:unovaBike(state,"bike") and calls==2)
  assert(ds:unovaBike(state,"walk") and not p.cycling and calls==3)
end
do
  local ds=adapter(false)
  local p={map="route",season=1}
  local used=0
  ds.game.player=p
  ds.game.field={zone=function() return {encounter=77} end,
    encounterMethod=function(_,tile)
      assert(tile.upper==nil and tile.x==791)
      if tile.y==705 then return 1 end
    end}
  ds.game.battle={rate=function(_,zone,method,season)
    assert(zone==77 and method==1 and season==1)
    return 10
  end}
  ds.inventory={count=function(_,id) return id==79 and 2 or 0 end}
  ds.records={name=function() return "REPEL" end}
  ds.mod.world={useItem=function(_,item)
    assert(item=="REPEL")
    used=used+1
    p.repelSteps=100
    return true
  end}
  ds.refreshBag=function() end
  local t={encounters="both"}
  assert(not ds:unovaRepel(t,791,706,nil,false))
  assert(ds:unovaRepel(t,791,705,nil,false,true) and used==0)
  assert(ds:unovaRepel(t,791,705,nil,false) and used==1)
  assert(not ds:unovaRepel(t,791,705,nil,false) and used==1)
end
do
  local ds=adapter(false)
  local path="src.core.game5.Species"
  local old=package.loaded[path]
  package.loaded[path]={unova=function(_,n) return n>=494 and n-494 or 999 end}
  local numbers=ds:unovaNumbers()
  package.loaded[path]=old
  assert(not numbers[493] and numbers[494]==0 and numbers[495]==1 and numbers[649]==155)
  assert(ds:unovaNumbers()==numbers)

  ds.lifecycle={mapNumber=function() return 1 end,adventure=function(g) return g.player end}
  ds.game.field={zone=function() return {id=1,encounter=0} end}
  ds.records={name=function(_,_,n) return "MON"..n end}
  ds.game.season=4
  ds.game.battle={data={
    rate=function(_,id,method)
      assert(id==0)
      return (method==1 or method==7) and 10 or 0
    end,
    wildSlots=function(_,_,method,season)
      if method==7 then return {{species=3,minLevel=5,maxLevel=6,chance=100}} end
      assert(method==1)
      return {{species=1,minLevel=2,maxLevel=3,chance=20},
        {species=1,minLevel=3,maxLevel=4,chance=30},
        {species=season==4 and 4 or 2,minLevel=3,maxLevel=3,chance=50}}
    end}}
  local pools=ds:encounters("ROUTE_1")
  assert(#pools==2 and pools[2].method=="FISH RIPPLE")
  local add=dofile("mod/kanto_gear/core/encounters.lua")()
  local seen={}
  local pool=pools[1]
  add({},seen,pool.slots,pool.method,pool.weights,{mapId="ROUTE_1"})
  local found=seen.MON1.appearances[1]
  assert(found.chance==50 and found.minLevel==2 and found.maxLevel==4)
  assert(seen.MON4 and not seen.MON2)
  local all=ds:encounters("ROUTE_1",nil,nil,true)
  assert(#all==3 and all[1].slots[3].species=="MON2" and all[3].slots[3].species=="MON4")
  local p=ds.game.player
  p.map="zone:387"
  ds.game.field.zone=function(_,map) return {id=map==2 and 319 or 387,encounter=0} end
  ds.lifecycle.mapNumber=function(_,id) return id=="OTHER" and 2 or 1 end
  local storm={state=1,at=15,mon={id=641,level=40}}
  p.services={roamers={{state=0},storm}}
  local live=ds:encounters("ZONE_387")
  assert(ds:visitorMask()==2 and #live==3 and live[3].method=="ROAMING")
  assert(live[1].weights[4]==200 and #live[2].weights==1)
  local here={}
  for _,row in ipairs(live) do add({},here,row.slots,row.method,row.weights,{}) end
  assert(here.MON641.appearances[1].chance==50 and here.MON1.appearances[1].chance==25)
  assert(here.MON3.appearances[1].chance==100)
  assert(#ds:encounters("OTHER")==2 and #ds:encounters("ZONE_387",true)==2)
  assert(#ds:encounters("ZONE_387",nil,nil,true)==3)
  p.repelSteps,p.party=10,{{hp=0,level=5},{egg=true},{hp=1,level=41}}
  assert(ds:visitorMask()==0 and #ds:encounters("ZONE_387")==2)
  p.party[3].level=40
  assert(ds:visitorMask()==2)
  storm.at=16
  assert(ds:visitorMask()==0)
  storm.at,storm.state=15,3
  assert(ds:visitorMask()==0)
end
do
  local ds=adapter(false)
  local p=ds.game.player
  ds.lifecycle={adventure=function() return p end}
  ds.game.dex={cursor=72}
  ds.searchModule={find=function(ctx)
    assert(ctx.national and ctx.dex.filters.type1==0 and ctx.player==p)
    assert(#ctx.regional==1 and ctx.regional[1]==504)
    ctx.dexOrders={loaded=true}
    return {504},649
  end}
  assert(not ds:unovaSearch())
  p.dexUpgrade=true
  local matches,forms=ds:dexMatches(true,{type1=0},{[504]={}})
  assert(#matches==1 and matches[1]==504 and not forms)
  assert(ds.game.dex.cursor==72 and not ds.game.dex.filters and ds.dexOrders.loaded)

  local read=dofile("mod/kanto_gear/adapters/ds/evolutions.lua")
  ds.records={name=function(_,kind,n) return kind..n end}
  ds.game.cart={member=function(_,path,n)
    assert(path=="a/0/1/9")
    if n==588 then return string.char(7,0,0,0,77,2) end
    if n==616 then return string.char(7,0,0,0,105,2) end
    return string.char(8,0,83,0,26,0,21,0,205,0,207,1,26,0,0,0,214,1)
  end}
  assert(read(ds,588)[1].partner=="species616" and read(ds,616)[1].partner=="species588")
  local raw=read(ds,133)
  assert(raw[1].method=="ITEM" and raw[1].item=="item83")
  assert(raw[2].method=="KNOW_MOVE" and raw[2].move=="move205")
  assert(raw[3].method=="MOSS_ROCK")
  local model=dofile("mod/kanto_gear/models/evolutions.lua")
  local options={format=string.format,knownSpecies=function() return true end,
    speciesName=function(id) assert(id=="species616");return "Shelmet" end}
  local function rows(n,list) return model.rows({index=n,evolutions=list},5,options) end
  assert(rows(588,read(ds,588))[1].conditions[1]=="TRADE FOR Shelmet")
  local rock=rows(133,{raw[3]})[1]
  assert(not rock.blocked and rock.conditions[2]=="LEVEL UP")
  assert(#rows(64,{{method="TRADE",species="ALAKAZAM"}})[1].conditions==1)
end
do
  local ds=adapter(false)
  ds.game.cart={version="white"}
  local scanned=0
  ds.inventory={learns=function(_,species,item)
    assert(species==495)
    scanned=scanned+1
    return item==419 or item==618 or item==620 or item==420 or item==425
  end,info=function(_,item) return {machine=item+1} end}
  ds.records={name=function(_,kind,id) assert(kind=="move");return tostring(id) end}
  local def=ds:research(495,{})
  assert(scanned==0)
  assert(table.concat(def.tmhm,",")=="420,619,621,421,426")
  assert(#def.tmhm==5 and scanned==101)
end
-- Only a level evolution in the host's interruptible animation can receive B.
do
  local ds=adapter(false)
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(ds,function() end)
  local g=ds.game
  local v={state=4,part=2,old={id=495},new={id=496}}
  g.mode,g.evolution,g.script="evolution",{view=v},{}
  g.battle={label=function(_,mon) assert(mon==v.old);return "Snivy" end}
  ds.fieldAvailable=true
  ds.records={name=function(_,kind,id) assert(kind=="species");return id end}
  local row={species=496}
  ds.data.pokemon={[495]={evolutions={row}}}
  for _,method in ipairs({"TRADE","TRADE_PARTNER","TRADE_ITEM","ITEM","ITEM_MALE","ITEM_FEMALE"}) do
    row.method=method
    assert(not ds:fieldMenu())
  end
  row.method="LEVEL"
  local presses=0
  function g:press(key) assert(key=="b");presses=presses+1 end
  ds.promptModel=assert(ds:fieldPrompt(ds:fieldMenu()))
  assert(ds.promptModel.prompt[1]=="Snivy" and ds.promptModel.header=="EVOLUTION")
  ds:menuTouch("down",120,145)
  v.part=4
  ds:menuTouch("up",120,145)
  assert(presses==0 and not ds:fieldMenu())
  v.part=3
  ds:menuTouch("tap",120,145)
  assert(presses==1)
  v.cancelled=true
  assert(not ds:fieldMenu())
  v.cancelled,v.part=nil,1
  assert(not ds:fieldMenu())
end

-- Field text changes pages within a single event. Printing the final
-- glyph while a finger is down cannot turn Continue into Yes.
do
  local ds=adapter(false)
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(ds,function() end)
  local g=ds.game
  g.background,g.mode,g.page,g.script="field","confirm",{"Pokémon","OK?"},{}
  g.printTime,g.printRate,g.cursor=4,1,2
  function g:printing() return self.printTime<10 end
  local answers={}
  function g:press(key)
    if key=="up" then self.cursor=1
    elseif key=="down" then self.cursor=2
    elseif key=="a" then answers[#answers+1]=self.cursor end
  end
  ds.fieldAvailable=true
  local function render()
    ds.promptModel=assert(ds:fieldPrompt(ds:fieldMenu()))
  end
  render()
  assert(ds.promptModel.prompt[1]=="Poké" and ds.promptModel.prompt[2]=="")
  ds:menuTouch("down",120,110)
  assert(ds.menuDown)
  g.printTime=10
  render()
  ds:menuTouch("up",120,110)
  assert(not ds.menuDown and #answers==0)
  ds:menuTouch("down",120,110)
  ds:menuTouch("move",120,175)
  ds:menuTouch("up",120,110)
  ds:menuTouch("down",120,110)
  ds:menuTouch("cancel")
  ds:menuTouch("down",120,110)
  g.page={"New question"}
  render()
  ds:menuTouch("up",120,110)
  assert(#answers==0)
  ds:menuTouch("tap",120,110)
  ds:menuTouch("tap",120,175)
  assert(#answers==2 and answers[1]==1 and answers[2]==2)
  ds:menuTouch("down",120,110)
  g.saveWindow=true
  render()
  ds:menuTouch("up",120,110)
  assert(#answers==2)
  ds:menuTouch("tap",120,175)
  assert(#answers==3 and answers[3]==2)
  ds:menuTouch("down",120,110)
  g.saveWindow={}
  assert(not ds:fieldMenu())
  ds:menuTouch("up",120,110)
  assert(#answers==3)
end

-- PC services use native upper and lower pages even in single-screen mode.
do
  local ds=adapter(false)
  local g=ds.game
  local help={draw=function() end,upper=function() end}
  local mail={upper=function() end,draw=function(game) assert(game.dualScreen and game.service==g.service) end}
  local fame={draw=function() end,upper=function() end}
  local modules={
    ["src.core.game5.menu.Help"]=help,
    ["src.core.game5.menu.Mail"]=mail,
    ["src.core.game5.menu.Fame"]=fame,
  }
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(ds,function(name) return modules[name] end)
  g.mode,g.script,ds.fieldAvailable="services",{},true
  g.service={screen=fame,entries={}}
  assert(ds:fieldMenu()==g.service and ds:unovaItemTop()==fame.upper)
  local s={screen=mail,index=1,step="read"}
  g.service=s
  assert(ds:fieldMenu()==s and ds:unovaItemTop()==mail.upper)
  s.screen.gearLower(g)
  assert(not g.dualScreen and not mail.gearLower)
  s.step,s.text,s.since,g.time="erase","Pokémon?",0,0
  ds:menuTouch("down",190,88)
  g.time=8/30
  ds:menuTouch("up",190,88)
  assert(not ds.menuDown)
  s={screen=help,topics={},kind="topics",rows={1,2,3,4,5,6,7}}
  g.service=s
  function help.tap(game,x,y) s.sliding=true end
  function help.drag(game,x,y) s.last=y end
  function help.lift(game) s.sliding=nil end
  assert(ds:fieldMenu()==s and ds:unovaItemTop()==help.upper)
  ds:menuTouch("down",229,45)
  assert(s.sliding)
  ds:menuTouch("move",229,108)
  assert(s.last==96)
  ds:menuTouch("cancel")
  assert(not ds.menuDown and not s.sliding)
end

-- Native Unova boxes retain the original inventory until a valid lift.
do
  local ds=adapter(false)
  local g=ds.game
  local drops={}
  local screen={draw=function() end,upper=function() end}
  function screen.tap(game,x,y) game.service.dragging={x,y} end
  function screen.drag(game,x,y) game.service.dragging={x,y} end
  function screen.lift(game)
    drops[#drops+1]=game.service.dragging
    game.service.dragging=nil
  end
  local modules={
    ["src.core.game5.menu.Boxes"]={screen=screen},
    ["src.core.game5.menu.BoxCursor"]={at=function(_,x,y) if x<50 and y<70 then return 1 end end},
  }
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(ds,function(name) return modules[name] end)
  local s={mode="move",screen=screen,current=1,quick=true,places=function() return {} end,
    where=function() return 1,1 end,at=function() return {} end}
  g.mode,g.service,g.script,ds.fieldAvailable="services",s,{},true
  assert(ds:fieldMenu()==s and ds:unovaItemTop()==screen.upper and not screen.gearLower)
  ds:menuTouch("down",24,63)
  assert(s.dragging and ds.menuDown.boxDrag)
  ds:menuTouch("move",60,108)
  assert(s.dragging[1]==64 and s.dragging[2]==96)
  ds:menuTouch("up",90,108)
  assert(drops[1][1]==96 and not ds.menuDown and not s.dragging)
  ds:menuTouch("down",24,63)
  ds:menuTouch("cancel")
  assert(drops[2][1]==-1 and not s.dragging)
  ds:menuTouch("down",24,63)
  s.current=2
  ds:menuTouch("up",90,108)
  assert(drops[3][1]==-1)
  ds:menuTouch("tap",24,63)
  assert(#drops==4 and not ds.menuDown and not s.dragging)
  s.quick=nil
  ds:menuTouch("down",24,63)
  s.menu={}
  ds:menuTouch("up",24,63)
  assert(not s.dragging and not ds.menuDown)
end

-- Shop text becomes a live Yes/No question while the user is touching it.
-- Only submit the transaction the user actually saw.
do
  local ds=adapter(false)
  local shop={}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(ds,function(name)
    if name=="src.core.game5.menu.Shop" then return shop end
  end)
  local g=ds.game
  local s={screen=shop,index=1,stage="list",rows={"A","B","C","D","E","F","Cancel"},
    items={1,2,3,4,5,6},prices={[6]=50}}
  ds.inventory={info=function() return {price=200} end}
  g.mode,g.service,g.script,ds.fieldAvailable="services",s,{},true
  local keys={}
  function g:press(key)
    if s.stage=="list" and key=="down" then s.index=s.index+1
    else keys[#keys+1]=key end
  end
  local function render()
    assert(ds:fieldMenu()==s)
    ds.promptModel=assert(ds:fieldPrompt(s))
    return ds.promptModel
  end
  assert(render().entries[1].label:match("200$"))
  ds:menuTouch("tap",202,190)
  assert(#keys==0 and s.index==6 and render().entries[1].label:match("50$"))
  s.stage,s.count="amount",2
  assert(render().prompt[2]:match("100$"))
  ds:menuTouch("down",60,170)
  s.count=3
  render()
  ds:menuTouch("up",60,170)
  s.stage,s.lines="sure",{"Buy?"}
  render()
  ds:menuTouch("down",120,125)
  s.asked=true
  render()
  ds:menuTouch("up",120,125)
  assert(#keys==0)
  ds:menuTouch("tap",120,175)
  ds:menuTouch("tap",120,115)
  assert(table.concat(keys,",")=="b,up,a")
  g.mode,g.items,g.bagPick="bag",{},"sell"
  assert(ds:fieldMenu()==g.items)
  g.bagPick=nil
  assert(not ds:fieldMenu())
end

-- Unova field bag swipes never select or cross into another pocket.
do
  local ds=adapter(false)
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(ds,function() end)
  local g=ds.game
  ds.inventory={info=function(_,i)return {pocket=i>10 and 1 or 0}end}
  ds.fieldAvailable=true
  g.mode,g.bagPick,g.script,g.dualScreen,g.cursor="bag","sell",{},true,2
  g.items={1,2,3,4,5,6,7,8,9,10,11,12}
  local function drag(a,b)
    ds:menuTouch("down",175,a)
    ds:menuTouch("move",175,b)
    ds:menuTouch("up",175,b)
    assert(not ds.menuDown and not g.bagDetail)
  end
  drag(155,35)
  assert(g.cursor==6 and g.bagTops[0]==4)
  drag(35,155)
  assert(g.cursor==2 and g.bagTops[0]==0)
  ds:menuTouch("down",175,155)
  g.cursor=3
  ds:menuTouch("up",175,35)
  assert(g.cursor==3)
  g.dualScreen=false
  drag(155,42)
  assert(g.cursor==8)
  ds:menuTouch("down",175,155)
  g.bagPick=true
  ds:menuTouch("up",175,42)
  assert(g.cursor==8)
end

-- Script lists use the host cursor. Paging should never submit, and
-- neither a changed row nor a cursor move may redirect a held touch.
do
  local ds=adapter(false)
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(ds,function() end)
  local g=ds.game
  local s={box={cancel=false},rows={"A","B","C","D","E","F","G"},index=1}
  g.background,g.mode,g.service,g.script="field","services",s,{}
  ds.fieldAvailable=true
  local answer
  function g:press(key)
    if key=="up" then s.index=s.index-1
    elseif key=="down" then s.index=s.index+1
    elseif key=="a" then answer=s.index
    elseif key=="b" then answer="cancel" end
  end
  local function render()
    assert(ds:fieldMenu()==s)
    ds.promptModel=assert(ds:fieldPrompt(s))
  end
  render()
  ds:menuTouch("tap",202,190)
  assert(not answer and s.index==6)
  render()
  ds:menuTouch("tap",25,190)
  assert(not answer and s.index==5)
  render()
  ds:menuTouch("down",120,39)
  s.index=4
  render()
  ds:menuTouch("up",120,39)
  assert(not answer)
  ds:menuTouch("down",120,39)
  s.rows[1]="New"
  ds:menuTouch("up",120,39)
  assert(not answer)
  render()
  ds:menuTouch("tap",120,39)
  assert(answer==1)
  s.box.cancel=true
  render()
  ds:menuTouch("tap",120,190)
  assert(answer=="cancel")
  s.rows={"Leave Pokémon","Cancel"}
  render()
  assert(#ds.promptModel.entries==2)
  -- The Musical desk offers five topics plus a native Cancel.
  s.rows={"A","B","C","D","E","Cancel"}
  answer,s.box.cancel=nil,false
  render()
  assert(#ds.promptModel.entries==6 and ds.promptModel.entries[6].index==6)
  ds:menuTouch("tap",202,190)
  assert(not answer and s.index==1)
  ds:menuTouch("tap",120,190)
  assert(answer==6)
  render()
  assert(ds.promptModel.first==1 and ds.promptModel.entries[6].selected)
  ds:menuTouch("tap",120,39)
  assert(answer==1)
  ds.translate=function(key) return key=="CANCEL" and "ABBRECHEN" or key end
  s.rows={"A","B","C","D","E","F","G","H","I","J","Abbrechen"}
  s.index,answer=11,nil
  render()
  assert(ds.promptModel.first==6 and ds.promptModel.entries[7].selected)
  ds:menuTouch("tap",25,190)
  assert(not answer and s.index==5)
  s.index=1
  s.rows={"Oshawott⑭","Snivy⑮"}
  render()
  assert(ds.promptModel.entries[1].label=="Oshawott♂" and ds.promptModel.entries[2].label=="Snivy♀")
end

-- Learning prompts are separate from the optional replacement picker.
-- A stale Yes release cannot answer the next "give up" question.
do
  local ds=adapter(false)
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(ds,function() end)
  local b={gearSplit=true,mode="ask",picks={{},{}}}
  ds.game.mode,ds.splitAvailable="battle",true
  ds.battleNative=function() return b end
  local taps,checks=0,0
  function b:tap(x,y,dual)
    assert(dual and x==128 and y==48)
    taps=taps+1
  end
  function ds.game:checkBattle() checks=checks+1 end
  assert(ds:fieldMenu()==b)
  ds:menuTouch("down",120,63)
  b.picks={{},{}}
  ds:menuTouch("up",120,63)
  ds:menuTouch("down",120,92)
  ds:menuTouch("up",120,94)
  ds:menuTouch("tap",120,47)
  assert(taps==0 and checks==0)
  ds:menuTouch("tap",120,63)
  assert(taps==1 and checks==1)
  ds.game.battle=b
  b.question="Should a move be deleted and\nreplaced with Fury Swipes?"
  b.picks={{label="YES"},{label="NO"}}
  b.cursor=2
  local prompt=ds:fieldPrompt(b)
  assert(prompt.answers==b.picks and prompt.prompt[2]=="replaced with Fury Swipes?")
  assert(prompt.entries[2].selected and prompt.entries[2].label=="NO")
  ds.promptModel=prompt
  local answers={}
  function b:tap(x,y,dual)
    assert(dual and x==128)
    answers[#answers+1]=y
  end
  ds:menuTouch("down",120,110)
  b.picks={{label="YES"},{label="NO"}}
  ds:menuTouch("up",120,110)
  ds:menuTouch("tap",120,110)
  ds.promptModel=ds:fieldPrompt(b)
  ds:menuTouch("down",120,140)
  ds:menuTouch("up",120,147)
  assert(#answers==0)
  ds:menuTouch("tap",120,110)
  ds:menuTouch("tap",120,199)
  assert(#answers==2 and answers[1]==56 and answers[2]==104 and checks==3)
  ds.promptModel=nil
  b.offered=true
  assert(not ds:fieldMenu())
  b.offered,b.mode,b.roster,b.candidate=nil,"learn",{page="forget",move=2},{}
  ds:menuTouch("down",120,178)
  b.roster.move=3
  ds:menuTouch("up",120,178)
  assert(taps==1)
end

-- The first stats page carries gains and the second carries totals.
-- The recipient can be a benched party member holding Exp. Share.
do
  local ds=adapter(false)
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(ds,function() end)
  dofile("mod/kanto_gear/adapters/ds/battle.lua")(ds)
  local mon={level=16,id=495}
  ds.save.party={{native={}},{native=mon}}
  ds.records={name=function(_,kind,id) assert(kind=="species" and id==495);return "SNIVY" end}
  local effect={kind="stats",page=16,values={2,1,1,3,2,1},mon=mon}
  local b={gearSplit=true,mode="message",effect=effect,duration=0,
    label=function(_,m) assert(m==mon);return "Snivy" end,
    data={stat=function(_,m,i) assert(m==mon);return 20+i end}}
  ds.battleNative=function() return b end
  ds.game.mode,ds.game.battle="battle",b
  local presses=0
  function b:press(key) assert(key=="a");presses=presses+1 end
  function ds.game:checkBattle() end
  ds.splitAvailable=true
  ds.promptModel=assert(ds:fieldPrompt(ds:fieldMenu()))
  local result=ds.promptModel
  assert(result.stats.source==ds.save.party[2] and result.stats.stats.speed==24)
  assert(result.stats.stats.specialAttack==25 and result.gain.deltas.speed==3 and result.gain.from==15)
  ds:menuTouch("down",120,180)
  b.effect={kind="stats",page=17,values={30,31,32,33,34,35},mon=mon}
  ds.promptModel=assert(ds:fieldPrompt(ds:fieldMenu()))
  ds:menuTouch("up",120,180)
  assert(presses==0 and not ds.promptModel.gain and ds.promptModel.stats.stats.specialDefense==35)
  ds:menuTouch("tap",120,180)
  assert(presses==1)
  b.duration=1
  assert(not ds:fieldMenu())
  b.duration,b.duel=0,{}
  assert(not ds:fieldMenu())
end

-- A bite must use touch-down. The same finger lifting after the
-- native script changes modes must not dismiss a message or act in battle.
do
  local menus={}
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function() end)
  local g={mode="fishing",fishing={bite=1},script={},menu={}}
  local ds=setmetatable({generation=5,fieldAvailable=true,game=g},{__index=menus})
  local presses=0
  function g:press(key)
    assert(key=="a")
    presses=presses+1
    self.mode="dialogue"
  end
  assert(ds:fieldMenu()==g.fishing)
  assert(ds:menuTouch("down",120,158) and presses==1)
  assert(ds:menuTouch("move",126,155) and ds:menuTouch("up",126,155) and presses==1)
  assert(ds:menuTouch("tap",10,8) and presses==2)
  assert(ds:menuTouch("down",-1,8) and ds:menuTouch("cancel") and presses==2)
  g.mode="fishing"
  ds:menuTouch("down",100,110)
  g.mode,g.fishing,g.script="battle",nil,nil
  assert(ds:menuTouch("up",100,110) and presses==3 and not ds.rodDown)
  g.mode,g.fishing,g.script="fishing",{},{}
  g.menu.recomp=true
  assert(not ds:fieldMenu())
  g.menu.recomp,ds.fieldAvailable=nil,false
  assert(not ds:fieldMenu())
end

-- Unova's Bicycle is Ready number zero. Machines, letters and ordinary
-- items have distinct native actions, including when a menu is already open.
do
  local menus={}
  local player={party={{item=137,mail={}}},ready={21,0}}
  local g={player=player,mode="field",text={get=function() return "Check" end},
    quickSaveAllowed=function() return true end,event=function() error("unexpected event") end}
  local member={draw=function() end,press=function() error("overwrote mail") end,
    tap=function() error("overwrote mail") end}
  local modules={
    ["src.core.game5.menu.Ready"]={items={[450]=0},has=function(p) return p.ready~=nil end},
    ["src.core.game5.Mail"]={is=function(n) return n==137 end},
    ["src.core.game5.menu.Trash"]={allowed=function(_,n) return n==17 or n==137 end},
    ["src.core.game5.menu.Member"]=member,
  }
  dofile("mod/kanto_gear/adapters/ds/menus.lua")(menus,function(name) return modules[name] end)
  local ds=setmetatable({generation=5,fieldAvailable=true,game=g,mod={world={isBusy=function() return false end}},
    number=function(_,_,id) return id end,contestActive=function() return false end,
    inventory={info=function(_,n) return {pocket=n==450 and 4 or 0,machine=n==328} end,
      count=function() return 1 end},usable={[450]=true,[17]=true,[328]=true}},{__index=menus})
  assert(ds:registeredSlot(450)==2 and ds:itemActions(450)[2].id=="unregister")
  assert(not ds:bagAction(450,"register") and not ds:bagAction(450,"give"))
  assert(#ds:itemActions(328)==1 and not ds:bagAction(328,"toss"))
  assert(ds:itemActions(137)[1].id=="check" and ds:itemActions(17)[3].id=="toss")
  assert(not ds:heldMenu(1,{native={}}))
  g.mode,g.script,g.service="services",{}, {prompt=12,index=1,screen=member}
  g.battle={partyTap=function() return 1 end}
  local refused=0
  g.audio={effect=function() refused=refused+1 end}
  assert(ds:fieldMenu()==g.service and g.service.screen~=member)
  g.service.screen.press(g,"a")
  g.service.screen.tap(g,10,20)
  assert(refused==2 and player.party[1].mail)
  ds:menuTouch("down",120,55)
  g.service.step="sure"
  ds:menuTouch("up",120,55)
  assert(not ds.menuDown and not ds:bagAction(17,"give"))
  local summary={draw=function() end,upper=function() end,tap=function() end}
  modules["src.core.game5.menu.Summary"]=summary
  g.service={screen=summary}
  assert(not ds:fieldMenu() and g.service.screen==summary)
  for _,id in ipairs({182,536,0}) do
    g.service={screen=summary,learn=id,select={}}
    assert(ds:fieldMenu()==g.service and ds:unovaItemTop()==summary.upper)
    ds:menuTouch("down",65,180)
    g.service.asking,g.service.select.picked=true,2
    ds:menuTouch("up",65,180)
    assert(not ds.menuDown)
    assert(g.service.screen.gearLower==summary.draw and g.service.screen.tap==summary.tap)
    g.dualScreen=true
    assert(not ds:unovaItemTop() and ds:fieldMenu()==g.service)
    g.dualScreen=false
  end
  assert(not summary.gearLower)
end
print("Kanto Gear DS adapter: OK")
