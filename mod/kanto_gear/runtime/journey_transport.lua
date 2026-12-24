return function(Journey,display,session,compat,mod,canFly,flyTargets)
  local Transport={}

  -- Compare unlocked landings using the atlas, without loading their maps.
  -- Keep the current route on a tie. Try at most one flight per trip.
  function Transport.fly(t,atlas)
    if t.expected and t.expected.flight then
      t.flightWait=t.flightWait+1
      if t.flightWait>120 then display.endJourney("PATH BLOCKED") end
      return true
    end
    if t.expected or t.flightChecked or (t.mode~="fly" and t.mode~="both") then return end
    if t.target.id==session.mapId or not atlas then return end
    if t.noFlyHere==session.mapId then return end
    if not canFly() then
      -- Starting indoors is common. Check again on the next map.
      t.noFlyHere=session.mapId
      return
    end
    t.flightChecked=true
    local points,spawns
    if display.gen3 then
      local model=display.homeRegionMap(true)
      if not model or not model.width or not model.key then return end
      points=display.gen3Region:points(model)
    else
      points=flyTargets()
      if compat.isGen2() then spawns=session.game.data.gen2Landmarks.spawns or {} end
    end
    local dist=Journey.distances(atlas,t.target.id,{})
    local cost=dist[session.mapId] or math.huge
    local best,landing
    for _,point in ipairs(points) do
      local id=point.id
      if display.gen3 then id=point.flyable and point.dest and point.dest.map
      elseif spawns then id=spawns[id] and spawns[id].map end
      if id and dist[id] and dist[id]<cost then
        cost,best,landing=dist[id],point,id
      end
    end
    if not best then return end
    -- map.entered may fire synchronously during flyTo.
    t.expected={key="fly/"..landing,to=landing,flight=true}
    t.flightWait=0
    if display.flyRegionTarget(best) then t.flew=true;return true end
    t.expected=nil
  end

  local function toggle()
    local f=display.gen3Field
    if not f then return mod.world and mod.world.useFieldAction and mod.world:useFieldAction("bicycle") end
    local save=display.gen3.session
    -- Native useBike checks terrain and forced riding, but expects the bag
    -- screen to have already established ownership of the exact item.
    for _,id in ipairs({"MACH_BIKE","ACRO_BIKE","BICYCLE"}) do
      if f.Bag.has(save.bag,id,1) then return f.ItemUse.useBike(save,id) end
    end
  end

  -- Hoenn samples the next direction on the same tick the wheel reaches
  -- a tile. An empty tick here resets Mach Bike acceleration.
  function Transport.pedal(t,p)
    if t.dismount or t.mode and t.mode~="bike" and t.mode~="both" or p.jumping or not t.enter or not p.stepFrames
        or p.progress~=p.stepFrames-1 or display.gen3.Field.locked then return end
    local landing=t.node.next
    -- A redirect starts at the landing already owned by the game. It
    -- has no input direction of its own if the old step is interrupted.
    if not landing or landing.x~=p.targetX or landing.y~=p.targetY
        or landing.dir and landing.dir~=p.facing or not landing.next then return end

    -- The Mach Bike can steer through a bend on the landing tick. At
    -- speed it rolls another 1 or 3 tiles after release, so only commit
    -- when the route has a clear braking stretch. Never write bike state.
    local needed=1
    if p.bikeType~="acro" then
      local counter=require("src.core.game3.bike.rse").state.frameCounter
      needed=counter==0 and 1 or counter==1 and 2 or 4
    end
    local C=display.gen3Field.Collision
    local from,level=landing,C.nextElevation(C._mapDef,p.currentElevation,landing.x,landing.y,p.cellX,p.cellY)
    local straight,previous=0
    for i=1,8 do
      local step=from.next
      if not step or step.action or math.abs(step.x-from.x)+math.abs(step.y-from.y)~=1
          or not C.inBounds(step.x,step.y) or C.warpAt(step.x,step.y) then return end
      local ok,z,action=t.enter(from.x,from.y,step.x,step.y,step.dir,level)
      if not ok or action then return end
      straight=step.dir==previous and straight+1 or 1
      -- If we have to turn before braking, we will be at full speed.
      if straight>=(straight==i and needed or 4) then
        display.walkField.repel(session.game.world,landing.next)
        t.token=mod.input:press(display.sourceGame,landing.next.dir)
        return
      end
      from,level,previous=step,z,step.dir
    end
  end

  function Transport.bike(t,world,p,step,localTap)
    if not t.dismount and t.mode~="bike" and t.mode~="both" then return end
    local riding
    if display.gen3Field then riding=display.gen3Field.Player.biking
    elseif compat.isGen2() then riding=require("src.world.gen2.FieldMoves").isBiking(world.playerState)
    else riding=session.game.save.onBike end
    if t.dismount then
      if not riding then t.dismount,t.mounted=nil,nil;return end
      if toggle() then
        t.dismount,t.mounted,t.idle=nil,nil,-2
        return true
      end
      return -- Forced cycling. Try again on the next safe tile.
    end
    if riding and not t.mounted then return end
    if not riding then
      t.mounted=nil
      if t.bikeAttempt or p.surfing or p.underwater then return end
    end
    -- In Hoenn pedal() already reserves the bike's full stopping distance.
    local hoenn=display.gen3 and display.gen3.hoenn
    for i=1,(localTap and 1 or riding and (hoenn and 1 or 3) or (hoenn and 6 or 8)) do
      if not step or step.action then
        if not riding then return end
        if toggle() then
          t.mounted,t.bikeAttempt,t.idle=nil,nil,-2
          return true
        end
        return
      end
      step=step.next
    end
    if riding then return end
    t.bikeAttempt=true
    if toggle() then
      t.mounted,t.idle=true,-2
      return true
    end
  end
  return Transport
end
