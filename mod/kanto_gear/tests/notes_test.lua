local root = os.getenv("KANTO_GEAR_MOD_PATH") or "mod/kanto_gear"
local Notes = assert(loadfile(root .. "/features/notes.lua"))()
local count, clock, writes, area = 0, 0, 0, "ROUTE_2"
local function check(value, label) assert(value, label); count = count + 1 end
local function clone(v) if type(v)~="table" then return v end;local out={};for k,item in pairs(v) do out[k]=clone(item) end;return out end
local values,failWrites={},false
local storage={
 read=function(_,game,key)local v=values[game.save.version..game.save.meta.playthroughId..key];return clone(v),v and nil or "not_found" end,
 write=function(_,game,key,v)writes=writes+1;if failWrites then return false end;values[game.save.version..game.save.meta.playthroughId..key]=clone(v);return true end,
}
local function state()
 return Notes.new({time=function()return clock end,measure=function(s)return #s*5 end,
   area=function()return area,area:gsub("_"," ") end,translate=function(s)return s end,leave=function()end})
end
local game={save={version="red",meta={playthroughId="one"}}}
do
  local pad=state()
  pad:action("new");pad:action("finish");pad:action("view","draw")
  local function line(y)
    pad:pointer("down",35,y);pad:pointer("move",120,y);pad:pointer("up",197,y)
  end
  line(81);pad:action("width");line(119)
  pad:pointer("down",109,166);pad:pointer("up",109,166)
  local n=pad:note()
  local first,second,dot=unpack(n.strokes)
  pad:action("pen","eraser")
  pad:pointer("down",109,49);pad:pointer("up",109,152)
  check(#n.strokes==3,"no imaginary eraser path on a down/up-only host")
  pad:pointer("down",109,49);pad:pointer("move",109,98);pad:pointer("up",109,152)
  check(#n.strokes==1 and n.strokes[1]==dot and n.pointCount==1,"sparse eraser crosses two strokes and stops short of the dot")
  pad:action("undo")
  check(n.strokes[1]==first and n.strokes[2]==second and n.strokes[3]==dot and n.pointCount==7,"one undo restores stroke order and points")
  pad:pointer("down",178,157);pad:pointer("moved",47,157);pad:pointer("up",35,157)
  check(#n.strokes==2 and n.strokes[2]==second,"sweep reaches a dot at the edge of the eraser")
  pad:pointer("down",190,109);pad:pointer("move",80,109);pad:pointer("up",30,109)
  check(#n.strokes==2,"parallel near miss preserves ink")
  pad:pointer("down",200,110);pad:pointer("move",75,110);pad:pointer("cancel")
  check(#n.strokes==1 and n.strokes[1]==first,"parallel pass within the radius erases thick ink")
  pad:action("undo")
  check(n.strokes[2]==second,"cancelled erase remains undoable")
  pad:action("delete")
  pad:action("new");pad:action("finish");pad:action("view","draw")
  pad:action("pen","pen");line(62)
  pad:action("pen","eraser");pad:pointer("down",80,62);pad:pointer("up",80,62)
  local other=pad:note()
  pad:action("back");pad:action("back");pad:action("restore");pad:action("undo")
  check(pad:note()==n and #n.strokes==3 and n.strokes[3]==dot,"restored note retains its own erase history")
  check(#other.strokes==0 and other.pointCount==0,"undo leaves the intervening note untouched")
end
local a=state();a:bind(game,storage);a:action("new");a:type("Remember äöü");a:action("finish")
check(a:note().title=="Remember äöü","Unicode title")
a:action("edit","text");a:type("Return with Cut.");a:action("finish")
check(a:note().area=="ROUTE_2","current-route note")
a:action("view","tasks");a:action("addTask");a:type("Catch Abra");a:action("finish");a:action("check",1)
check(a:note().tasks[1].done,"task check")
a:action("task",1);a:type("! ");a:type("",true);a:action("finish")
check(a:note().tasks[1].text=="Catch Abra!","task edit preserves note text")
check(a:note().text=="Return with Cut.","independent text and task")
a:action("addTask");a:action("finish");check(#a:note().tasks==1,"empty task discarded")
a:action("view","draw");a:takeChanged();local before=writes
a:pointer("down",20.25,50.5);for i=1,80 do a:pointer("move",20.25+i*1.5,50.5+math.sin(i/10)*8) end
clock=3;a:flush();check(writes==before,"no disk writes during stroke")
check(#a:note().strokes[1].points==162,"all movement samples retained")
check(a:note().strokes[1].points[1]==10.25,"subpixel coordinate retained")
a:takeChanged();a:pointer("move",140.25,50.5+math.sin(8)*8);check(not a:takeChanged(),"stationary stroke schedules no redraw")
a:pointer("up",141,51);check(not a.stroke,"release commits stroke")
clock=4;a:flush();check(writes==before+1,"only changed note is saved once after release")
a:action("color",2);a:pointer("down",30,70);a:pointer("move",140,70);a:pointer("up",150,70)
check(a:note().strokes[2].color==2,"per-stroke color")
a:action("pen","eraser");a:pointer("down",80,70);a:pointer("up",80,70)
check(#a:note().strokes==1,"eraser hits between sparse samples")
a:action("undo");check(#a:note().strokes==2,"erase undo restores stroke")
a:action("undo");check(#a:note().strokes==1,"draw undo removes the last stroke")
a:action("pen","pen");a:pointer("down",20,80);a:pointer("move",90,90);a:pointer("cancel",0,0)
check(not a.stroke and #a:note().strokes==2,"cancel preserves the partial drawing")
clock=6;a:flush(true)
local b=state();b:bind(game,storage)
check(#b.records==1 and #b.records[1].strokes==2,"drawing reloads from durable storage")
b:action("open",1);check(b:note().tasks[1].done,"task state survives reload")
b:action("delete");check(#b.records==0,"delete removes catalog entry")
b:action("restore");check(#b.records==1 and #b:note().strokes==2,"restore includes drawing")
local second=state();second:bind({save={version="red",meta={playthroughId="two"}}},storage)
check(#second.records==0,"new playthrough is isolated")
local gold=state();gold:bind({save={version="gold",meta={playthroughId="one"}}},storage)
check(#gold.records==0,"different game is isolated")
area="ROUTE_3";check(#b:list()==0,"here tracks current area")
b.filter="all";check(#b:list()==1,"all includes other routes")
b:action("area");check(not b:note().area,"route binding can be removed")
b:action("area");check(b:note().area=="ROUTE_3","route binding uses current area")
failWrites=true;clock=8;b:flush(true);check(b.saveAt~=nil and b.error=="NOT SAVED - TRY AGAIN","write failure retains dirty data")
failWrites=false;clock=12;b:flush();check(not b.saveAt and not b.error,"failed save retries successfully")
local rows=b:wrapped(string.rep("one two three ",80),100)
check(#rows>6,"long text creates pages")
local idle=writes;b:takeChanged();for i=1,10000 do b:flush() end
check(writes==idle and not b:takeChanged(),"idle loop does no writes or redraws")
local started=os.clock();b:action("view","draw");b:pointer("down",20,60)
for i=1,10000 do b:pointer("move",20+(i%200),70+math.sin(i)*12) end
b:pointer("up",30,60)
print(string.format("Notes input benchmark: 10000 points %.2f ms (CPU, no device/render timing)",(os.clock()-started)*1000))
local strokes, points = #b:note().strokes, b:note().pointCount
b:pointer("down",20,80); b:pointer("up",180,90)
check(b.error=="HOST MISSING LIVE DRAWING INPUT", "down/up-only hosts report missing motion")
check(#b:note().strokes==strokes and b:note().pointCount==points,"missing motion never invents a straight line")
b:action("dismiss"); b:pointer("down",50,70); b:pointer("up",50,70)
check(#b:note().strokes==strokes+1,"a deliberate tap still draws a dot")
failWrites=true; b:bind({save={version="gold",meta={playthroughId="three"}}},storage)
check(b.pendingBind and b.saveAt,"save failure on playthrough switch keeps pending data")
local oldCount=#b.records; b:action("new")
check(#b.records==oldCount,"new playthrough cannot edit the failed old save")
failWrites=false;clock=20;b:flush()
check(not b.pendingBind and #b.records==0,"successful retry completes the playthrough switch")
local old=state();old:bind(game,storage)
check(#old.records[1].strokes==strokes+1,"retry writes to the original playthrough")
local unavailable=state();unavailable:bind(game,nil);unavailable:action("new")
check(unavailable.readFailed and #unavailable.records==0,"unavailable storage does not accept unsavable notes")
print(count.." Notes checks passed")

do
  local original={version="heartgold",meta={playthroughId="route34"}}
  local hg={save=function() error("must not save the game") end,adopted={player=original}}
  local notes=state()
  notes:bind(hg,{read=function() return nil,"not_found" end,write=function(_,bound)
    assert(bound.save==original)
    return true
  end})
  notes:action("new");notes:type("Day Care");notes:action("finish")
  hg.adopted.player={}
  notes:flush(true)
  assert(not notes.saveAt and not notes.error)
end
