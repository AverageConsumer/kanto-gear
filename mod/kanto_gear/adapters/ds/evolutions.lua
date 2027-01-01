-- Read the seven DS evolution slots only when opening a species.
-- Keep item, move and species identifiers in their respective namespaces.
local methods = {
  "FRIENDSHIP","FRIENDSHIP_DAY","FRIENDSHIP_NIGHT","LEVEL","TRADE","TRADE_ITEM","ITEM",
  "ATK_GT_DEF","ATK_EQ_DEF","ATK_LT_DEF","SILCOON","CASCOON","NINJASK","SHEDINJA","BEAUTY",
  "ITEM_MALE","ITEM_FEMALE","HOLD_DAY","HOLD_NIGHT","KNOW_MOVE","PARTY_SPECIES",
  "LEVEL_MALE","LEVEL_FEMALE","MAGNETIC","MOSS_ROCK","ICE_ROCK"
}
return function(ds,number)
  local unova=ds.generation==5
  local bytes=ds.game.cart:member(unova and "a/0/1/9" or "a/0/3/4",number)
  local function word(i) return bytes:byte(i)+256*bytes:byte(i+1) end
  local function id(kind,n) return ds.records.name(ds.game,kind,n) end
  local out={}
  for i=1,math.min(#bytes,42)-5,6 do
    local method,param,target=word(i),word(i+2),word(i+4)
    if method>0 and target>0 then
      -- Game5 inserts the Karrablast/Shelmet trade at 7. Its argument
      -- is zero, so the partner comes from the source species.
      if unova and method>=7 then method=method==7 and 0 or method-1 end
      local row={species=id("species",target),method=methods[method],level=param}
      if method==0 then
        row.method="TRADE_PARTNER"
        row.partner=id("species",number==588 and 616 or 588)
      elseif method==6 or method==7 or method>=16 and method<=19 then
        row.item=id("item",param)
      elseif method==20 then row.move=id("move",param)
      elseif method==21 then row.partner=id("species",param) end
      out[#out+1]=row
    end
  end
  return out
end
