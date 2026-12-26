local _, LA = ...

local Host = { guests = {}, sent = {} }
LA.Host = Host

local RECENT, INVITE_WAIT, SAME_WAIT, MOVE_WAIT, RELEASE_AFTER, BACKOFF, LINES_FOR = 60, 60, 10, 60, 30, 300, 150
local LIMIT_WINDOW, GROUP_MAX, OUTCOME_FOR, PULL_WINDOW = 3600, 5, 5, 20
local GUEST_READ_AFTER = 1.5
local OUTCOMES = {
  moved = "Hosting (moved %s)", stuck = "Hosting (%s didn't move)", same = "Hosting (%s on your layer)", noshow = "Hosting (%s didn't join)",
  pulled = "Hosting (%s pulled you)",
}
local TAXI_RECHECKS = { 1, 3 }
local SHARDING = Enum.PhaseReason.Sharding
local NO_SHOW = { ERR_DECLINE_GROUP_S = true, ERR_ALREADY_IN_GROUP_S = true, ERR_BAD_PLAYER_NAME_S = true }

local wakeTimer, wakeDue, releaseRequestedAt
local playerInvites = {}
local dropped, droppedAt = {}, -math.huge
local outcome

function Host.Recent(sec)
  local sent, now, n = Host.sent, time(), 0
  for i = #sent, 1, -1 do
    if now - sent[i] >= sec then break end
    n = n + 1
  end
  return n
end

local function pruneSent(now)
  local sent, kept = Host.sent, 0
  for i = 1, #sent do
    if now - sent[i] < LIMIT_WINDOW then
      kept = kept + 1
      sent[kept] = sent[i]
    end
  end
  for i = #sent, kept + 1, -1 do sent[i] = nil end
end

local function limitReached()
  local limit = LA.Setting("invitesPerHour")
  return limit > 0 and Host.Recent(LIMIT_WINDOW) >= limit
end

local function limitLiftsAt()
  local at = Host.sent[#Host.sent - LA.Setting("invitesPerHour") + 1]
  return at and at + LIMIT_WINDOW
end

local function playerInvitesUntil()
  local now, last = time(), nil
  for key, at in pairs(playerInvites) do
    if now - at < INVITE_WAIT then last = math.max(last or 0, at + INVITE_WAIT) else playerInvites[key] = nil end
  end
  return last
end

local function groupIsOurs()
  local invitedUntil = playerInvitesUntil()
  if invitedUntil then return false, invitedUntil end
  if not IsInGroup() then return true end
  if IsInRaid() or not UnitIsGroupLeader("player") then return false end
  for key in pairs(LA.Party()) do
    if not Host.guests[key] then return false end
  end
  return true
end

local function lastMove()
  local last
  for key, g in pairs(Host.guests) do
    if LA.UnitFor(key) then
      if not g.movedAt then return nil end
      last = math.max(last or 0, g.movedAt)
    end
  end
  return last
end

local function invitesOut()
  for _, g in pairs(Host.guests) do
    if not g.joinedAt then return true end
  end
  return false
end

local function releasable()
  if not groupIsOurs() or IsInInstance() or invitesOut() then return nil end
  return lastMove()
end

local FINDER_BUSY = { queued = true, listed = true, rolecheck = true, proposal = true }
local BATTLEGROUND_BUSY = { queued = true, confirm = true }
local QUEUE_EVENTS = { "LFG_UPDATE", "LFG_LIST_ACTIVE_ENTRY_UPDATE", "UPDATE_BATTLEFIELD_STATUS" }

-- a guest joining the group takes the host off a group finder listing or out of a battleground queue
local function queued()
  if LA.Safe(C_LFGList.HasActiveEntryInfo()) == true then return true end
  for category = 1, NUM_LE_LFG_CATEGORYS do
    if FINDER_BUSY[LA.Safe(GetLFGMode(category))] then return true end
  end
  for i = 1, GetMaxBattlefieldID() do
    if BATTLEGROUND_BUSY[LA.Safe(GetBattlefieldStatus(i))] then return true end
  end
  return false
end

local function blocked()
  if LA.disabled or not LA.Setting("help") then return "off" end
  if IsInInstance() then return "instance" end
  if not LA.Setting("hostWhileQueued") and queued() then return "queued" end
  -- forming a group while the layer is closing makes the game move us at once
  if LA.Closing() then return "closing" end
  if UnitOnTaxi("player") and not LA.Setting("hostWhileFlying") then return "flying" end
  if LA.Swap.Busy() then return "swapping" end
  local ours, liftsAt = groupIsOurs()
  if not ours then return "in group", liftsAt end
  if limitReached() then return "invite limit", limitLiftsAt() end
end

local function groupFull() return IsInGroup() and GetNumGroupMembers() >= GROUP_MAX end

local function blindKind() return "blind " .. LA.LayerEpoch() end

local function check(asker, askerZone, blind)
  local why = blocked()
  if why then return false, why end
  if asker == nil then return true end
  local key = LA.NameKey(asker)
  if not key or key == LA.MyKey() then return false, "self" end
  local zone = LA.ZoneMapID()
  if askerZone and zone and askerZone ~= zone then return false, "zone" end
  if not LA.Gate("invite", key, RECENT, true) or (blind and not LA.Gate(blindKind(), key, BACKOFF, true)) then
    return false, "recent"
  end
  if groupFull() and not lastMove() then return false, "full" end
  return true
end

function Host.Can(asker, askerZone, blind)
  local ok, why = check(asker, askerZone, blind)
  LA.Stats.Asked(asker, why)
  return ok, why
end

local function woke()
  wakeTimer, wakeDue = nil, nil
  Host.Check()
end

local function wakeAt(at)
  if at == wakeDue then return end
  if wakeTimer then wakeTimer:Cancel() end
  wakeDue = at
  wakeTimer = at and LA.After(math.max(0, at - time()), woke)
end

local function notify(g, method) LA.Call(LA.Net(g.net), method, g.name) end

local function tallyKey(g, event) return (g.flying and "fly." or "host.") .. event end

local function settle(key, result)
  local g = Host.guests[key]
  local tally = tallyKey(g, result)
  outcome = { name = g.name, result = result, at = GetTime() }
  LA.Tally(tally)
  LA.Stats.Note(tally)
  LA.Gate(blindKind(), key, 0)
end

local function drop(key, result)
  if result then settle(key, result) end
  Host.guests[key] = nil
  local now = time()
  if now - droppedAt >= LINES_FOR then wipe(dropped) end
  dropped[key], droppedAt = now, now
end

function Host.Owns(key)
  local now = time()
  if not key then return next(Host.guests) ~= nil or now - droppedAt < LINES_FOR end
  local at = dropped[key]
  return Host.guests[key] ~= nil or (at ~= nil and now - at < LINES_FOR)
end

-- LayerSwap hosts bar a guest for a day when its combat flag reads true this long after the join, even from another
-- layer; the log records whether a host can read it from there at all
local function logGuestRead(key)
  local unit = LA.UnitFor(key)
  if not unit then return end
  LA.Log("guest", key, "view " .. tostring(LA.Safe(UnitIsVisible(unit))), "fight " .. tostring(LA.Safe(UnitAffectingCombat(unit))))
end

local function track(key, g, now)
  local unit = LA.UnitFor(key)
  if not unit then
    if not g.joinedAt and now - g.invitedAt < INVITE_WAIT then return g.invitedAt + INVITE_WAIT end
    drop(key, not g.joinedAt and "noshow" or nil)
    return nil
  end
  if not g.joinedAt then
    g.joinedAt = now
    notify(g, "OnGuestJoined")
    LA.After(GUEST_READ_AFTER, logGuestRead, key)
  end
  if g.movedAt then return nil end
  local phase = LA.PhaseOf(unit)
  g.apart = g.apart or phase == SHARDING
  if not g.apart then
    if now - g.joinedAt < SAME_WAIT then return g.joinedAt + SAME_WAIT end
    drop(key, "same")
  elseif phase == nil then
    g.movedAt = now
    settle(key, "moved")
    notify(g, "OnGuestMoved")
  elseif now - g.joinedAt >= MOVE_WAIT then
    g.movedAt = now
    settle(key, "stuck")
  else
    return g.joinedAt + MOVE_WAIT
  end
end

local function earliest(a, b) return (a and b) and math.min(a, b) or a or b end

function Host.Check()
  local now, due = time(), nil
  for key, g in pairs(Host.guests) do due = earliest(due, track(key, g, now)) end
  local last, released = releasable(), false
  if last then
    local releaseAt = releaseRequestedAt or last + RELEASE_AFTER
    released = now >= releaseAt
    if released then LA.LeaveGroup("released") else due = earliest(due, releaseAt) end
  end
  releaseRequestedAt = nil
  wakeAt(due)
  LA.Refresh()
  return released
end

function Host.Release()
  releaseRequestedAt = time()
  return Host.Check()
end

function Host.Invite(name, netId)
  local ok, why = check(name)
  if not ok then
    LA.Log("host-skip", netId, name, why)
    return false
  end
  if groupFull() then
    LA.LeaveGroup("full")
    wipe(Host.guests)
  end
  local now, key = time(), LA.NameKey(name)
  local g = { name = name, net = netId, invitedAt = now, flying = UnitOnTaxi("player") }
  Host.guests[key] = g
  LA.ExpectGroupLines()
  local sent, err = pcall(C_PartyInfo.InviteUnit, name)
  if not sent then
    Host.guests[key] = nil
    LA.Log("error", "invite", name, err)
    return false
  end
  LA.Gate("invite", key, 0)
  pruneSent(now)
  Host.sent[#Host.sent + 1] = now
  LA.Stats.Note(tallyKey(g, "invited"))
  LA.Log("invite", netId, name)
  Host.Check()
  return true
end

local function newestGuest()
  local newest
  for _, g in pairs(Host.guests) do
    if not g.movedAt and (not newest or g.invitedAt > newest.invitedAt) then newest = g end
  end
  return newest
end

-- a capped guest can't be moved, so the game moves the host onto the guest's layer instead
function Host.Pulled()
  local now = time()
  for key, g in pairs(Host.guests) do
    if g.joinedAt and now - g.joinedAt <= PULL_WINDOW then
      drop(key, "pulled")
      return g.name
    end
  end
end

function Host.View(v)
  local why, liftsAt = blocked()
  if why == "off" then
    v.status, v.tone = "Host off", "off"
    return
  end
  local g = newestGuest()
  if g then
    v.status = g.joinedAt and ("Hosting (" .. g.name .. " joined)") or ("Hosting (inviting " .. g.name .. ")")
    return
  end
  if why then
    if liftsAt then LA.WakeIn(liftsAt - time()) end
    v.status, v.tone = "Paused (" .. why .. ")", "warn"
    return
  end
  local left = outcome and outcome.at + OUTCOME_FOR - GetTime()
  if left and left > 0 then
    v.status = OUTCOMES[outcome.result]:format(outcome.name)
    return LA.WakeIn(left)
  end
  outcome, v.status = nil, "Hosting"
end

local function onRoster() if next(Host.guests) then Host.Check() else LA.Refresh() end end

local function onUnitPhase() if next(Host.guests) then Host.Check() end end

local function onGroupLeft()
  for key, g in pairs(Host.guests) do
    if g.joinedAt then drop(key) end
  end
  Host.Check()
end

local function onSystem(_, text)
  if not (next(playerInvites) or invitesOut()) then return end
  local kind, key = LA.GroupLine(LA.Safe(text))
  if not NO_SHOW[kind] then return end
  local g = Host.guests[key]
  if g and not g.joinedAt then
    drop(key, "noshow")
  elseif not playerInvites[key] then
    return
  end
  playerInvites[key] = nil
  Host.Check()
end

local function onInviteUnit(name)
  local key = LA.NameKey(name)
  if not key or Host.guests[key] then return end
  dropped[key] = nil
  LA.PlayerGrouped()
  local opens = playerInvitesUntil() == nil
  playerInvites[key] = time()
  if opens then Host.Check() end
end

local function onControlGained()
  LA.Refresh()
  -- the taxi flag clears a moment after control returns
  for _, sec in ipairs(TAXI_RECHECKS) do LA.After(sec, LA.Refresh) end
end

local function restore()
  local saved = LA.char.host or {}
  LA.char.host = saved
  saved.guests, saved.sent = saved.guests or {}, saved.sent or {}
  Host.guests, Host.sent = saved.guests, saved.sent
  local now = time()
  for key, g in pairs(Host.guests) do
    if not g.joinedAt and now - g.invitedAt >= INVITE_WAIT then Host.guests[key] = nil end
  end
  pruneSent(now)
end

function Host.Init()
  restore()
  hooksecurefunc(C_PartyInfo, "InviteUnit", onInviteUnit)
  LA.On("PLAYER_ENTERING_WORLD", onRoster)
  LA.On("GROUP_ROSTER_UPDATE", onRoster)
  LA.On("UNIT_PHASE", onUnitPhase)
  LA.On("GROUP_LEFT", onGroupLeft)
  LA.On("CHAT_MSG_SYSTEM", onSystem)
  LA.On("PLAYER_CONTROL_LOST", LA.Refresh)
  LA.On("PLAYER_CONTROL_GAINED", onControlGained)
  for _, event in ipairs(QUEUE_EVENTS) do LA.On(event, LA.Refresh) end
end
