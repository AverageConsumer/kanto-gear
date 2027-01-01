-- Lobby and invitations over Recomp's shared online client. The host pumps it.
local Pss = {}
Pss.__index = Pss
-- Match Union Room Host4:ctx and Host5:ctx for the portrait and profile.
function Pss.trainerGender(player, generation)
  if generation==4 and player.sprite~=nil then return player.sprite==97 and 1 or 0 end
  local gender=player.gender
  return (gender==1 or gender=="female" or gender=="F" or gender=="girl") and 1 or 0
end
local events = { "state", "lobby", "room", "plaza", "upgrade_required",
  "invite_in", "invite_sent", "invite_closed" }
local function clean(value)
  return tostring(value or ""):gsub("[%z\1-\31\127]", " ")
end
local function call(obj, key, ...)
  if not obj or type(obj[key]) ~= "function" then return nil end
  local ok, a, b = pcall(obj[key], ...)
  if ok then return a, b end
  return nil, tostring(a)
end
function Pss.new(ctx)
  return setmetatable({ ctx = ctx, page = 1, rows = {}, state = "offline", stale = true }, Pss)
end
function Pss:open()
  if self.listener or self.state == "unavailable" then return end
  if not self.client then
    local ok, client, connect = pcall(self.ctx.resolve)
    if not ok or type(client) ~= "table" or type(connect) ~= "table"
        or type(client.lobby) ~= "function" or type(client.on) ~= "function"
        or type(client.off) ~= "function" or type(connect.start) ~= "function"
        or type(connect.state) ~= "function" or type(connect.disconnect) ~= "function" then
      self.state = "unavailable"; return
    end
    self.client, self.connect = client, connect
  end
  if self.ctx.session and not self.sessionProbed then
    self.sessionProbed = true
    local ok, session = pcall(self.ctx.session, self.client)
    if ok then self.session = session end
  end
  if not self.listener then
    self.listener = function() self.stale = true end
    for _, event in ipairs(events) do self.client.on(event, self.listener) end
  end
  self.stale = true
  self:refresh()
end
function Pss:close()
  self.nextRefresh = nil
  if self.listener then
    for _, event in ipairs(events) do self.client.off(event, self.listener) end
    self.listener = nil
  end
  if self.session then self.session:close() end
  self.session, self.sessionProbed = nil, nil
end
-- Observe throughout gameplay, even with the app hidden. The host owns all
-- transport work; this only samples local state and consumes event invalidation.
function Pss:tick(now)
  if not self.listener or now < (self.nextRefresh or 0) then return false end
  self.nextRefresh = now + 0.25
  return self:refresh()
end
function Pss:busy()
  if self.session then return self.session:blocked() end
  local c = self.client
  local presence = call(c, "presence") or {}
  return call(c, "room") ~= nil or call(c, "tournament") ~= nil
    or call(c, "group") ~= nil or call(c, "direct") ~= nil
    or call(c, "plaza") ~= nil or presence.where == "union" or presence.where == "direct"
end
function Pss:refresh()
  if not self.client then return end
  local session = self.session
  if session then
    session:tick()
    if session.revision ~= self.sessionRevision then
      self.sessionRevision, self.stale = session.revision, true
    end
    self.ready, self.enabled = session.ready, session.enabled
    self.incoming, self.pending, self.activity = session.incoming, session.pending, session.activity
    if self.incoming then self.selected = nil end
    self.canAccept = session.ready and session.incoming and session:peerCapable(session.incoming.fromId) or false
    self.onlineUnavailable = session.unavailable
    self.notice = session.notice
  end
  local state = call(self.connect, "state") or call(self.client, "state") or "offline"
  if state == "online" then self.localError = nil end
  local err = self.localError or call(self.connect, "error")
  local busy = self:busy() and true or false
  if state ~= self.state or err ~= self.error or busy ~= self.inUse then self.stale = true end
  if not self.stale then return false end
  self.stale, self.state, self.error, self.inUse = false, state, err, busy
  local me = call(self.client, "you") or {}
  self.name = clean(me.name or call(self.connect, "name")
    or call(self.connect, "storedName") or self.ctx.identity().name)
  local rows, seen = {}, {}
  if state == "online" then
    for _, entry in ipairs(call(self.client, "lobby") or {}) do
      if type(entry) == "table" and entry.id and entry.id ~= me.id
          and entry.online ~= false and not seen[entry.id] then
        seen[entry.id] = true
        local peer = session and session.peers and session.peers[entry.id]
        rows[#rows + 1] = { id = entry.id, name = clean(entry.name),
          version = clean(entry.version or (entry.profile or {}).version),
          gender = (entry.avatar or entry.profile or {}).gender or (peer and peer.gender),
          where = clean(entry.where), status = clean(entry.status),
          ready = session and session:peerReady(entry.id) or false,
          canInvite = session and session:canInvite(entry.id) or false }
      end
    end
  end
  -- Shared plaza members may arrive before the lobby delta.
  if state == "online" and session and session:ownsPlaza() then
    for id, peer in pairs(session.peers) do
      if not seen[id] then
        rows[#rows + 1] = { id = id, name = clean(peer.name), version = peer.game,
          gender = peer.gender or (peer.avatar or {}).gender,
          where = "union", status = peer.status, ready = session:peerReady(id),
          canInvite = session:canInvite(id) }
      end
    end
  end
  table.sort(rows, function(a, b)
    if a.ready ~= b.ready then return a.ready end
    if a.name ~= b.name then return a.name < b.name end
    return tostring(a.id) < tostring(b.id)
  end)
  self.rows = rows
  self.pages = math.max(1, math.ceil(#rows / 6))
  self.page = math.max(1, math.min(self.pages, self.page))
  self.selectedRow = nil
  for _, row in ipairs(rows) do if row.id == self.selected then self.selectedRow = row end end
  return true
end
function Pss:action(action, value)
  self:refresh()
  if action == "connect" and self.client and not self.inUse and self.state ~= "online"
      and self.state ~= "connecting" and self.state ~= "reconnecting" and self.state ~= "ticket" then
    local identity = self.ctx.identity()
    -- No battle profile is advertised by a read-only browser. Preserve any
    -- existing host connection instead of replacing its profiles or presence.
    local ok, err = call(self.connect, "start", { source = "game",
      trainerName = identity.name, version = identity.version,
      presence = { where = "game", status = "busy",
        engine = identity.generation, version = identity.version } })
    self.localError = not ok and (err or "CONNECTION FAILED") or nil
    if ok and self.session then self.session:enable(true) end
  elseif action == "disconnect" and self.client and not self:busy() then
    if self.session then self.session:close(); self.session.enabled = false end
    call(self.connect, "disconnect"); self.localError = nil
  elseif action == "ready" and self.session and self.state == "online" then
    self.session:enable(not self.session.enabled)
  elseif (action == "battle" or action == "trade") and self.session then
    if self.session:invite(self.selected, action) then self.selected = nil end
  elseif (action == "accept" or action == "decline") and self.session then
    self.session:reply(value, action == "accept")
  elseif action == "page" then
    self.page = math.max(1, math.min(self.pages or 1, self.page + value))
  elseif action == "player" then self.selected = value
  elseif action == "back" then self.selected = nil
  end
  self.stale = true
  self:refresh()
end
function Pss:step()
  if self.listener and self.session then self.session:step() end
end
function Pss:target(x, y)
  for _, hit in ipairs(self.hits or {}) do
    if x >= hit.x and x < hit.x + hit.w and y >= hit.y and y < hit.y + hit.h then
      return hit.action,hit.value
    end
  end
end
function Pss:hit(x, y, down)
  local action,value=self:target(x,y)
  -- A lobby delta can move another trainer or invitation into the
  -- same rectangle. Compare identifiers across repaints, not hit tables.
  if not action or down and (action~=down.pssAction or value~=down.pssValue) then return end
  self:action(action,value)
  return true
end
return Pss
