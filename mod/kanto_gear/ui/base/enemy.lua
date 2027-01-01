return function(H, ui, draw)

  function H:enemyInfoOpponentBounds(id, wide)
    if wide then return 30 + math.floor(id / 2) * 61, 56 end
    return id == 1 and 40 or 125, 78
  end

  function H:enemyInfoOpponentHit(x, y, wide)
    if x < 6 or x >= 234 then return end
    for id = 1, wide and 5 or 3, 2 do
      local top, height = self:enemyInfoOpponentBounds(id, wide)
      if y >= top and y < top + height then return id end
    end
  end

  function H:enemyInfoHit(x, y, hasDvs, info)
    if hasDvs and x >= 151 and x < 224 and y >= 72 and y < 93 then
      return "dvs"
    end
    if (not info or info.profileAvailable ~= false) and x >= 7 and x < 233 and y >= 105 and y < 144 then return "profile" end
    if (not info or info.matchupsAvailable ~= false) and y >= 149 and y < 210 then
      if x >= 7 and x < 117 then return "weak" end
      if x >= 123 and x < 233 then return "resist" end
    end
  end

end
