local ADDON, LA = ...
LA.VERSION = C_AddOns.GetAddOnMetadata(ADDON, "Version")

local TITLE = "|cffe8cc6aLayer Anarchy|r"
local DEFAULTS = {
  help = true, hostWhileFlying = true, hostWhileQueued = false, auto = true, autoLeave = true, safeMode = true, sound = false, askAutoLayer = true, invitesPerHour = 0,
  locked = false, scale = 1, opacity = 1, minimized = false, hidden = false, statsWindow = "hour", minimap = false,
}
local UNDEFAULTED = { point = true }
local OTHERS = {
  "LayerSwap", "BuloLayerForever", "ForeverLayers", "AutoLayer", "LayerHopForAutoLayer",
  "ForeverLayerHop", "VoidLayer", "VoidSweep", "VoidQuest", "VoidGather", "VoidBounty", "VoidDungeon", "VoidMap", "VoidHonor",
  "ChangeLayer", "LayerHop", "MerrinxUI_LayerHop", "Meshly", "MyLayerTracker",
  "ForeverLayerSwapCombined", "!LayerSwapperNoRestrictions", "LayerAnarchyGroups", "SwapForever", "UnlimitedLayerHop",
  "LayerPanic", "WaymakerLayers", "ReLayerRelayer_Layers", "Beckon", "EZSwitchLayers", "ForeverLayerAtlas", "LayerDrift",
}
local API_CHECKS = {
  "JoinTemporaryChannel", "JoinChannelByName", "JoinPermanentChannel", "GetSelectedDisplayChannel",
  "C_FriendList.SendWho", "C_FriendList.SetWhoToUi", "UnitPhaseReason", "GetEvictionTimeRemaining",
  "C_PlayerInteractionManager.ShardTransferConfirm", "ChatFrameUtil.OpenChat", "ERR_UNINVITE_YOU",
  "C_ChatInfo.AreOutgoingAddonChatMessagesRestricted", "C_AccountServices.GetPreferredPlaySettings",
}

local TOKEN_MIN, TOKEN_MAX = 100000, 999999
local MINUTE, HOUR, DAY = 60, 3600, 86400
local LOG_MAX, LOG_SHOWN, RECENT_SHOWN, FLASH_FOR, WAKE_SLACK = 400, 100, 10, 10, 0.02
local ZONE_CAP, MOVES_MAX, RECORDS_MAX, SECONDS_SHOWN = 10, 200, 50, 60
local COUNTDOWN_MINUTES = { 5, 10, 15, 30, 45 }
local BORDER_BEFORE, BORDER_AFTER, TRANSFER_SETTLE, SIGHTINGS_HELD = 10, 2, 2, 3
local NOT_FOUND_FOR, OFFLINE_FOR, GATE_MAX, GATE_AGE = 30, 1800, 256, 300
local BOOK_DAYS, BOOK_MAX, PARTY_SIZE, RAID_SIZE, MAP_CLIMB = 7, 300, 4, 40, 10
local GROUP_QUIET_FOR = 60
local MAX_WINDOWS = Constants.ChatFrameConstants.MaxChatWindows
local ZONE = Enum.UIMapType.Zone
local RESULT = Enum.SendAddonMessageResult
local ROUTINE_RESULTS = {
  [RESULT.Success] = true, [RESULT.AddonMessageThrottle] = true,
  [RESULT.AddOnMessageLockdown] = true, [RESULT.TargetOffline] = true,
}
local TARGET_ATTRIBUTE = { WHISPER = "tellTarget", CHANNEL = "channelTarget" }
local PREFILL_ATTRIBUTES = { "chatType", "stickyType", "channelTarget", "tellTarget" }
local NAMED_LINES = {
  "ERR_INVITE_PLAYER_S", "ERR_JOINED_GROUP_S", "ERR_LEFT_GROUP_S", "ERR_DECLINE_GROUP_S", "ERR_ALREADY_IN_GROUP_S",
  "ERR_BAD_PLAYER_NAME_S", "ERR_INVITED_TO_GROUP_SS", "ERR_INVITED_ALREADY_IN_GROUP_SS",
}
local GROUP_LINES = {
  "ERR_GROUP_DISBANDED", "ERR_LEFT_GROUP_YOU", "ERR_NOT_IN_GROUP", "ERR_UNINVITE_YOU",
  "ERR_SET_LOOT_FREEFORALL", "ERR_SET_LOOT_GROUP", "ERR_SET_LOOT_MASTER", "ERR_SET_LOOT_NBG",
  "ERR_SET_LOOT_ROUNDROBIN", "ERR_SET_LOOT_THRESHOLD_S", "ERR_SET_LOOT_PERSONAL",
}
local LAYER_WORD = "%f[%a][Ll][Aa][Yy][Ee][Rr][Ss]?%f[%A]"
local LEADING_ASKS = { "^%A*" .. LAYER_WORD, "^%A*[Ii][Nn][Vv]%s+" .. LAYER_WORD }
local ASK_BLOCKED_PREFIXES = { "^%[nwb%]", "^%[autolayer%]" }
local ASK_BLOCKED_PHRASES = { "what layer", "which layer", "how many layer", "auto inv", "pst for" }
local ASK_BLOCKED_WORDS = {}
for word in ("wts wtb wtt lfm lfg guild raid enchant enchanting recruiting selling buying worldbuffs autoinv"):gmatch("%a+") do
  ASK_BLOCKED_WORDS[word] = true
end
local CONFLICT = "Layer addons running together answer the same invites and leave the same groups, undoing each other's swaps."
local JOINED = { YOU_CHANGED = true, YOU_JOINED = true }
local LEFT = { YOU_LEFT = true, SUSPENDED = true }
-- Forever answers a join it refuses (a ban) with NOT_ALLOWED_IN_CHANNEL, then lists the channel as joined but disabled
-- until logout: it can't be left, and joining it again sends nothing
local REFUSED = { WRONG_PASSWORD = true, BANNED = true, NOT_ALLOWED_IN_CHANNEL = true, password = true }
local CHAN = {
  DELAY = 10, JOIN_TIMEOUT = 10,
  -- refused channels count toward the game's limit until logout: the player keeps room for their own, and ours stop
  -- at OURS_MAX entries, refused ones included
  FREE_KEPT = 2, OURS_MAX = 5,
  -- the game's notice for a channel we left or that refused us comes after we've let it go
  QUIET_FOR = 10,
  -- a join sent before the server has let go of a channel we just left is refused (VoidLayer 0.6.8): joins wait for
  -- the leave, and a refused join is tried once more after leaving the refused entry
  LEAVE_WAIT = 6, LEAVE_POLL = 0.5, RETRY_AFTER = 3,
  -- a channel that asks for a password asks at every login, and with Gamepad UI on only the player can close the
  -- popup: it isn't joined again for a day
  PASSWORD_FOR = DAY,
}
local MAP_EVENTS = { "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD" }
local NOTICE_EVENTS = { "CHAT_MSG_CHANNEL_NOTICE", "CHAT_MSG_CHANNEL_NOTICE_USER" }
local EMPTY = {}

local secret = issecretvalue

function LA.Safe(v)
  if secret(v) then return nil end
  return v
end

local lastLine, repeats = nil, 0
local counts = {}

local function logIndex(db) return db.logAt or (#db.log % LOG_MAX + 1) end

local function logText(kind, ...)
  local parts, n = { tostring(kind) }, select("#", ...)
  while n > 0 and select(n, ...) == nil do n = n - 1 end
  for i = 1, n do
    local v = select(i, ...)
    parts[i + 1] = secret(v) and "<secret>" or tostring(v)
  end
  return table.concat(parts, " ")
end

function LA.Log(kind, ...)
  local db = LA.db
  if not db then return end
  local line, at = logText(kind, ...), logIndex(db)
  if line == lastLine then
    repeats = repeats + 1
    db.log[(at - 2) % LOG_MAX + 1] = date("%H:%M:%S ") .. line .. " x" .. repeats
    return
  end
  lastLine, repeats = line, 1
  db.log[at] = date("%H:%M:%S ") .. line
  db.logAt = at % LOG_MAX + 1
end

function LA.Count(key) counts[key] = (counts[key] or 0) + 1 end

function LA.Tally(key)
  local tallies = LA.db.tallies
  tallies[key] = (tallies[key] or 0) + 1
end

function LA.Print(text) print(TITLE .. ": " .. text) end

function LA.Try(where, fn, ...)
  local ok, result = pcall(fn, ...)
  if ok then return result end
  LA.Log("error", where, result)
end

function LA.Guard(where, fn) return function(...) return LA.Try(where, fn, ...) end end

local bus, handlers = CreateFrame("Frame"), {}

bus:SetScript("OnEvent", function(_, event, ...)
  local list = handlers[event]
  if not list then return end
  for i = 1, #list do LA.Try(event, list[i], event, ...) end
end)

function LA.On(event, fn)
  local list = handlers[event]
  if not list then
    list = {}
    handlers[event] = list
    pcall(bus.RegisterEvent, bus, event)
  end
  list[#list + 1] = fn
end

function LA.Off(event, fn)
  local kept = {}
  for _, f in ipairs(handlers[event] or EMPTY) do
    if f ~= fn then kept[#kept + 1] = f end
  end
  handlers[event] = kept[1] and kept or nil
  if not kept[1] then bus:UnregisterEvent(event) end
end

function LA.After(sec, fn, a, b)
  return C_Timer.NewTimer(sec, function() LA.Try("timer", fn, a, b) end)
end

function LA.Setting(key)
  local v = LA.db.settings[key]
  if v == nil then return DEFAULTS[key] end
  return v
end

function LA.SetSetting(key, value)
  if value == DEFAULTS[key] then value = nil end
  LA.db.settings[key] = value
  LA.Refresh()
end

function LA.ToggleSetting(key) LA.SetSetting(key, not LA.Setting(key)) end

function LA.ToggleHelp()
  if LA.disabled then return end
  LA.ToggleSetting("help")
end

function LA.Bare(name) return name:match("^(.-)%-[^%-%s]+$") or name end

function LA.NameKey(name)
  name = LA.Safe(name)
  if not name or name == "" then return nil end
  return LA.Bare(name):lower()
end

local myName, myKey

function LA.Me()
  if not myName then
    myName = LA.Safe(GetUnitName("player", false))
    myKey = LA.NameKey(myName)
  end
  return myName
end

function LA.MyKey()
  LA.Me()
  return myKey
end

function LA.IsMe(name)
  local key = LA.NameKey(name)
  return key ~= nil and key == LA.MyKey()
end

local zoneOfMap = {}
local rawMap, zoneMap

function LA.MapChain(map)
  local id, steps = map, 0
  return function()
    if not id or id <= 0 or steps >= MAP_CLIMB then return nil end
    steps = steps + 1
    local at, info = id, C_Map.GetMapInfo(id)
    id = info and info.parentMapID
    return at, info
  end
end

local function climbToZone(map)
  for id, info in LA.MapChain(map) do
    if not info or info.mapType < ZONE then return map end
    if info.mapType == ZONE then return id end
  end
  return map
end

function LA.ZoneOf(map)
  map = tonumber(map)
  if not map or map <= 0 then return nil end
  zoneOfMap[map] = zoneOfMap[map] or climbToZone(map)
  return zoneOfMap[map]
end

local function readMaps()
  rawMap = LA.Safe(C_Map.GetBestMapForUnit("player"))
  zoneMap = LA.ZoneOf(rawMap)
end

function LA.RawMapID()
  if not rawMap then readMaps() end
  return rawMap
end

function LA.ZoneMapID()
  if not rawMap then readMaps() end
  return zoneMap
end

function LA.ZoneName(zone)
  local info = zone and C_Map.GetMapInfo(zone)
  return info and LA.Safe(info.name) or tostring(zone)
end

local function mapsChanged() rawMap = nil end

for _, event in ipairs(MAP_EVENTS) do LA.On(event, mapsChanged) end

local whisperedAt, offlineAt, lastWhisperAt = {}, {}, -math.huge
local notFoundPattern

local function forgetOldWhispers(now)
  wipe(whisperedAt)
  for key, at in pairs(offlineAt) do
    if now - at > OFFLINE_FOR then offlineAt[key] = nil end
  end
end

local function stampWhisper(target, result)
  local key = LA.NameKey(target)
  if not key then return end
  local now = GetTime()
  if now - lastWhisperAt > NOT_FOUND_FOR then forgetOldWhispers(now) end
  whisperedAt[key], lastWhisperAt = now, now
  if result == RESULT.TargetOffline then offlineAt[key] = now end
end

function LA.SendAddon(prefix, text, chatType, target)
  local ok, result = pcall(C_ChatInfo.SendAddonMessage, prefix, text, chatType, target)
  if not ok then
    LA.Log("error", "send", prefix, chatType, result)
    return nil
  end
  if chatType == "WHISPER" then stampWhisper(target, result) end
  if not ROUTINE_RESULTS[result] then LA.Log("send-result", prefix, chatType, result) end
  return result
end

function LA.Offline(key)
  local at = offlineAt[key]
  return at ~= nil and GetTime() - at < OFFLINE_FOR
end

local function linePattern(s)
  if type(s) ~= "string" or s == "" then return nil end
  local escaped = s:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1")
  local named = escaped:gsub("%%%%s", "(.-)", 1)
  return "^" .. named:gsub("%%%%s", ".-") .. "$"
end

local groupLines, classified = {}, {}
local groupActAt = -math.huge

local function addGroupLine(kind, named)
  local pattern = linePattern(_G[kind])
  if pattern then groupLines[#groupLines + 1] = { kind = kind, pattern = pattern, named = named } end
end

local function buildGroupLines()
  for _, kind in ipairs(NAMED_LINES) do addGroupLine(kind, true) end
  for _, kind in ipairs(GROUP_LINES) do addGroupLine(kind, false) end
end

function LA.GroupLine(text)
  if not text then return nil end
  if text ~= classified.text then
    classified.text, classified.kind, classified.key = text, nil, nil
    for _, line in ipairs(groupLines) do
      local name = text:match(line.pattern)
      if name then
        classified.kind, classified.key = line.kind, line.named and LA.NameKey(name) or nil
        break
      end
    end
  end
  return classified.kind, classified.key
end

function LA.ExpectGroupLines() groupActAt = GetTime() end

-- the player invites, accepts or leaves on their own: the group lines from now on are theirs to see
function LA.PlayerGrouped() groupActAt = -math.huge end

function LA.HasLayerWord(text) return text:find(LAYER_WORD) ~= nil end

local function leadsWithLayer(text)
  for _, pattern in ipairs(LEADING_ASKS) do
    if text:find(pattern) then return true end
  end
  return false
end

function LA.LayerAsk(text, strict)
  if not LA.HasLayerWord(text) then return false end
  if strict and not leadsWithLayer(text) then return false end
  local low = text:lower()
  for _, pattern in ipairs(ASK_BLOCKED_PREFIXES) do
    if low:find(pattern) then return false end
  end
  for _, phrase in ipairs(ASK_BLOCKED_PHRASES) do
    if low:find(phrase, 1, true) then return false end
  end
  for word in low:gmatch("%a+") do
    if ASK_BLOCKED_WORDS[word] then return false end
  end
  return true
end

local function hideGroupLine(msg, now)
  local acting = now - groupActAt < GROUP_QUIET_FOR
  if not (acting or LA.Swap.Owns() or LA.Host.Owns()) then return false end
  local kind, key = LA.GroupLine(msg)
  if not kind then return false end
  if key then return LA.Swap.Owns(key) or LA.Host.Owns(key) end
  return acting
end

local function hideNotFound(msg, now)
  if now - lastWhisperAt > NOT_FOUND_FOR or not notFoundPattern then return false end
  local key = LA.NameKey(msg:match(notFoundPattern))
  local at = key and whisperedAt[key]
  if not at or now - at > NOT_FOUND_FOR then return false end
  offlineAt[key] = now
  return true
end

local function hideSystemLine(_, _, msg)
  msg = LA.Safe(msg)
  if not msg then return false end
  local now = GetTime()
  return hideNotFound(msg, now) or hideGroupLine(msg, now)
end

local prefill = {}

local function endPrefill()
  local box = prefill.box
  if not box then return end
  prefill.box = nil
  for _, name in ipairs(PREFILL_ATTRIBUTES) do box:SetAttribute(name, prefill.saved[name]) end
  pcall(box.UpdateHeader, box)
  local onEnd = prefill.onEnd
  prefill.onEnd = nil
  if onEnd then LA.Try("prefill", onEnd, prefill.sent) end
  LA.Refresh()
end

local function settlePrefill()
  local box = prefill.box
  if box and not (box:IsShown() and ChatFrameUtil.GetActiveWindow() == box) then endPrefill() end
end

local function onPreSend(_, box) if box == prefill.box then prefill.sent = true end end

local function onBoxClosed(_, box) if box == prefill.box then LA.After(0, settlePrefill) end end

local PREFILL_EVENTS = {
  ["ChatFrame.OnEditBoxPreSendText"] = onPreSend,
  ["ChatFrame.OnEditBoxHide"] = onBoxClosed,
  ["ChatFrame.OnEditBoxFocusLost"] = onBoxClosed,
}

for event, fn in pairs(PREFILL_EVENTS) do EventRegistry:RegisterCallback(event, fn, prefill) end

function LA.PrefillChat(text, chatType, target, onEnd)
  local typing = ChatFrameUtil.GetActiveWindow()
  if typing and typing:GetText() ~= "" then return nil end
  endPrefill()
  local box = ChatFrameUtil.ChooseBoxForSend(DEFAULT_CHAT_FRAME)
  local saved = {}
  for _, name in ipairs(PREFILL_ATTRIBUTES) do saved[name] = box:GetAttribute(name) end
  ChatFrameUtil.OpenChat(text, DEFAULT_CHAT_FRAME)
  box = ChatFrameUtil.GetActiveWindow() or box
  box:SetAttribute("chatType", chatType)
  local attribute = TARGET_ATTRIBUTE[chatType]
  if attribute then box:SetAttribute(attribute, target) end
  pcall(box.UpdateHeader, box)
  prefill.box, prefill.text, prefill.saved, prefill.onEnd, prefill.sent = box, text, saved, onEnd, false
  LA.Refresh()
  return "prefilled"
end

function LA.ClearPrefill()
  local box = prefill.box
  if not box then return end
  if box:GetText() == prefill.text then
    box:SetText("")
    ChatFrameUtil.DeactivateChat(box)
  end
  endPrefill()
end

local joins, mine, wanted, placed, refused, quiet, leaving, reloaded = {}, {}, {}, {}, {}, {}, {}

LA.On("PLAYER_ENTERING_WORLD", function(_, _, isReloadingUi)
  if reloaded == nil then reloaded = LA.Safe(isReloadingUi) == true end
end)

local function claim(name) mine[name:lower()] = name end

function LA.ChannelId(name)
  if refused[name:lower()] then return nil end
  local id = GetChannelName(name)
  if type(id) == "number" and id > 0 then return id end
end

local function hideChannel(name)
  local low = name:lower()
  for i = 1, MAX_WINDOWS do
    local frame = _G["ChatFrame" .. i]
    for _, listed in pairs(frame and frame.channelList or EMPTY) do
      if listed:lower() == low then
        pcall(frame.RemoveChannel, frame, name)
        break
      end
    end
  end
end

-- GetChannelList's id, name, disabled triples
local function channelList()
  local list, i = { GetChannelList() }, -2
  return function()
    i = i + 3
    if i > #list then return nil end
    return LA.Safe(list[i]), LA.Safe(list[i + 1]), LA.Safe(list[i + 2])
  end
end

function LA.Refusal(why) return REFUSED[why] == true end

local function listedDisabled(name)
  local low = name:lower()
  for _, listed, disabled in channelList() do
    if type(listed) == "string" and listed:lower() == low then return disabled == true end
  end
  return false
end

local function letGo(name)
  LA.db.channels[name] = nil
  quiet[name:lower()] = GetTime() + CHAN.QUIET_FOR
end

-- a channel the game refused stays listed, disabled, until logout; after a /reload only the list remembers it
function LA.ChannelRefused(name)
  local low = name:lower()
  if not refused[low] and listedDisabled(name) then refused[low] = "NOT_ALLOWED_IN_CHANNEL" end
  return refused[low] ~= nil
end

local function listed(name) return (LA.Safe(GetChannelName(name)) or 0) > 0 end

local function stillLeaving()
  local now = GetTime()
  for name, at in pairs(leaving) do
    if not listed(name) or now - at > CHAN.LEAVE_WAIT then leaving[name] = nil end
  end
  return next(leaving) ~= nil
end

local function leave(name)
  pcall(LeaveChannelByName, name)
  leaving[name] = GetTime()
end

local finishJoin

function LA.ChatLocked() return InCombatLockdown() or C_ChatInfo.InChatMessagingLockdown() end

local function sendJoin(job)
  local name = job.name
  if joins[name] ~= job then return end
  if stillLeaving() then return LA.After(CHAN.LEAVE_POLL, sendJoin, job) end
  -- the game blocks an addon's channel join in combat and in chat lockdown
  if LA.ChatLocked() then
    if not job.lockedOut then LA.Log("channel-wait", name, InCombatLockdown() and "combat" or "chat lockdown") end
    job.lockedOut = true
    return
  end
  job.lockedOut = nil
  if job.leaveFirst then
    job.leaveFirst = nil
    quiet[name:lower()] = GetTime() + CHAN.QUIET_FOR
    leave(name)
    return sendJoin(job)
  end
  if job.retried then LA.Log("channel-retry", name, listed(name) and "refused entry still listed" or "refused entry left") end
  job.timer = LA.After(CHAN.JOIN_TIMEOUT, finishJoin, name)
  local ok, err = pcall(JoinTemporaryChannel or JoinChannelByName or JoinPermanentChannel, name, job.pw)
  if not ok then finishJoin(name, err) end
end

for _, event in ipairs({ "PLAYER_REGEN_ENABLED", "ZONE_CHANGED_NEW_AREA", "ENCOUNTER_END", "ADDON_RESTRICTION_STATE_CHANGED" }) do
  LA.On(event, function()
    if LA.ChatLocked() then return end
    for _, job in pairs(joins) do
      if job.lockedOut then sendJoin(job) end
    end
  end)
end

finishJoin = function(name, why)
  local job = joins[name]
  if not job then return end
  if job.timer then job.timer:Cancel() end
  job.timer = nil
  local id = not why and LA.ChannelId(name)
  if id and listedDisabled(name) then id, why = nil, "NOT_ALLOWED_IN_CHANNEL" end
  if why == "NOT_ALLOWED_IN_CHANNEL" and not job.retried then
    job.retried = true
    quiet[name:lower()] = GetTime() + CHAN.QUIET_FOR
    leave(name)
    return LA.After(CHAN.RETRY_AFTER, sendJoin, job)
  end
  joins[name] = nil
  if REFUSED[why] then refused[name:lower()] = why end
  if why == "password" or why == "WRONG_PASSWORD" then LA.char.passwords[name:lower()] = time() end
  if not id then
    why = why or "timeout"
    letGo(name)
    LA.Log("channel-failed", name, why, C_ChatInfo.GetNumActiveChannels() .. " channels")
    return job.onDone(name, nil, why)
  end
  claim(name)
  hideChannel(name)
  job.onDone(name, id)
end

local function startJoin(job)
  local name = job.name
  if joins[name] then return end
  if LA.ChannelRefused(name) then return job.onDone(name, nil, refused[name:lower()]) end
  local id = LA.ChannelId(name)
  if id then
    if mine[name:lower()] then return job.onDone(name, id) end
    -- our channels outlive a /reload but not a logout: one already joined at login is the player's
    if reloaded and LA.db.channels[name] then claim(name) else LA.db.channels[name] = nil end
    return job.onDone(name, id)
  end
  local asked = LA.char.passwords[name:lower()]
  if asked and time() - asked < CHAN.PASSWORD_FOR then
    refused[name:lower()] = "password"
    return job.onDone(name, nil, "password")
  end
  local used, cap, ours = C_ChatInfo.GetNumActiveChannels(), Constants.ChatFrameConstants.MaxChatChannels, 0
  for _, listedName in channelList() do
    local low = type(listedName) == "string" and listedName:lower()
    if low and (mine[low] or refused[low]) then ours = ours + 1 end
  end
  if used >= cap - CHAN.FREE_KEPT or ours >= CHAN.OURS_MAX then
    LA.Log("channel-skipped", name, ("%d of %d channels, %d ours"):format(used, cap, ours))
    return job.onDone(name, nil, "full")
  end
  joins[name] = job
  LA.db.channels[name] = job.owner
  sendJoin(job)
end

function LA.JoinChannel(owner, name, pw, onDone)
  wanted[name] = owner
  startJoin({ owner = owner, name = name, pw = pw, onDone = onDone })
end

-- a channel that refused us can let us in later (a full one once someone leaves): its entry is left and the join sent again
function LA.RetryChannel(owner, name, pw, onDone)
  if joins[name] then return end
  refused[name:lower()] = nil
  wanted[name], LA.db.channels[name] = owner, owner
  joins[name] = { owner = owner, name = name, pw = pw, onDone = onDone, retried = true, leaveFirst = true }
  sendJoin(joins[name])
end

function LA.LeaveChannels(owner, keep)
  local channels = LA.db.channels
  for name, by in pairs(channels) do
    if by == owner and not keep[name] then
      if (mine[name:lower()] or reloaded) and LA.ChannelId(name) then leave(name) end
      mine[name:lower()] = nil
      letGo(name)
    end
  end
  for name, by in pairs(wanted) do
    if by == owner and not keep[name] then wanted[name] = nil end
  end
end

local function placeChannels()
  for id, name in channelList() do
    if type(id) == "number" and type(name) == "string" then placed[name:lower()] = id end
  end
end

local function followSwap(from, to)
  local box = prefill.box
  if box and box:GetAttribute(TARGET_ATTRIBUTE.CHANNEL) == from then
    box:SetAttribute(TARGET_ATTRIBUTE.CHANNEL, to)
    pcall(box.UpdateHeader, box)
  end
end

-- the game hands a joining channel the lowest free number: ours below it took the number it would have had
local function giveBackSlot(index)
  local lowest
  for _, name in pairs(mine) do
    local id = LA.ChannelId(name)
    if id and id < index and (not lowest or id < lowest) then lowest = id end
  end
  if not (lowest and pcall(C_ChatInfo.SwapChatChannelsByChannelIndex, lowest, index)) then return index end
  followSwap(lowest, index)
  return lowest
end

local function onPlayerChannel(kind, index, low)
  if LEFT[kind] then
    placed[low] = nil
  elseif JOINED[kind] and type(index) == "number" and placed[low] ~= index then
    placed[low] = giveBackSlot(index)
  end
end

local function onChannelNotice(_, kind, _, _, _, _, _, _, index, base)
  kind, index, base = LA.Safe(kind), LA.Safe(index), LA.Safe(base)
  if not base then return end
  local low = base:lower()
  if joins[base] or mine[low] then LA.Log("channel", kind, base) end
  if joins[base] then
    if JOINED[kind] then
      finishJoin(base)
    elseif REFUSED[kind] then
      finishJoin(base, kind)
    end
    return
  end
  if not mine[low] then return onPlayerChannel(kind, index, low) end
  if LEFT[kind] then mine[low] = nil end
end

-- the request can come for a channel we've stopped joining (after its refusal notice, or late) and in another case
local function onPasswordRequest(_, name)
  name = LA.Safe(name)
  if type(name) ~= "string" then return end
  local low, job = name:lower(), nil
  local ours = mine[low] or refused[low] or (quiet[low] or 0) > GetTime()
  for _, list in ipairs({ joins, wanted, LA.db.channels }) do
    for listedName, v in pairs(list) do
      if listedName:lower() == low then
        ours = true
        if list == joins then job = v end
      end
    end
  end
  if not ours then return end
  if not InputUtil.IsGamepadUIEnabled() then
    StaticPopup_Hide("CHAT_CHANNEL_PASSWORD", name)
    LA.After(0, StaticPopup_Hide, "CHAT_CHANNEL_PASSWORD", name)
  end
  if job then return finishJoin(job.name, "password") end
  LA.char.passwords[low] = time()
end

local function isOurNotice(_, _, _, _, _, _, _, _, _, _, base)
  base = LA.Safe(base)
  return base ~= nil and (LA.db.channels[base] ~= nil or (quiet[base:lower()] or 0) > GetTime())
end

local gates, gateCount = {}, 0

local function pruneGates(now)
  gateCount = 0
  for _, byKey in pairs(gates) do
    for key, at in pairs(byKey) do
      if now - at > GATE_AGE then byKey[key] = nil else gateCount = gateCount + 1 end
    end
  end
end

function LA.Gate(kind, key, gap, peek)
  local byKey = gates[kind] or {}
  gates[kind] = byKey
  local now, last = GetTime(), byKey[key]
  if last and now - last < gap then return false end
  if peek then return true end
  byKey[key] = now
  if last then return true end
  gateCount = gateCount + 1
  if gateCount > GATE_MAX then pruneGates(now) end
  return true
end

local Book = {}
Book.__index = Book

local function pruneBook(entries, now)
  local cutoff, keys = now - BOOK_DAYS * DAY, {}
  for key, e in pairs(entries) do
    if e.at < cutoff then entries[key] = nil else keys[#keys + 1] = key end
  end
  if #keys <= BOOK_MAX then return #keys end
  table.sort(keys, function(x, y) return entries[x].at > entries[y].at end)
  for i = BOOK_MAX + 1, #keys do entries[keys[i]] = nil end
  return BOOK_MAX
end

function LA.Book(netId)
  local store = LA.db.nets[netId]
  store.book = store.book or {}
  return setmetatable({ entries = store.book, size = pruneBook(store.book, time()) }, Book)
end

function Book:Remember(name, fields)
  local key = LA.NameKey(name)
  if not key then return end
  local e = self.entries[key]
  if not e then
    e = {}
    self.entries[key] = e
    self.size = self.size + 1
  end
  e.name, e.at = name, time()
  for field, value in pairs(fields or EMPTY) do e[field] = value end
  if self.size > BOOK_MAX then self.size = pruneBook(self.entries, e.at) end
end

function Book:List(keep)
  local out = {}
  for key, e in pairs(self.entries) do
    if keep(e, key) then out[#out + 1] = e end
  end
  table.sort(out, function(a, b) return a.at > b.at end)
  return out
end

local party, partyStale, leader = {}, true, nil

local function scanParty()
  wipe(party)
  leader, partyStale = nil, false
  local raid, me = IsInRaid(), LA.MyKey()
  for i = 1, raid and RAID_SIZE or PARTY_SIZE do
    local unit = (raid and "raid" or "party") .. i
    if UnitExists(unit) then
      local name = LA.Safe(GetUnitName(unit, true))
      if not name or name == UNKNOWNOBJECT then partyStale = true end
      local key = LA.NameKey(name)
      if key ~= me then
        party[key or unit] = unit
        if UnitIsGroupLeader(unit) then leader = unit end
      end
    end
  end
end

function LA.Party()
  if partyStale then scanParty() end
  return party
end

function LA.UnitFor(key) return LA.Party()[key] end

function LA.LeaderUnit()
  LA.Party()
  return leader
end

function LA.PhaseOf(unit)
  local phase = UnitPhaseReason(unit)
  if secret(phase) then return false end
  return phase
end

function LA.CombatLocked()
  return InCombatLockdown() or C_RestrictedActions.IsAddOnRestrictionActive(Enum.AddOnRestrictionType.Combat)
end

-- The game's own count-down to a world refresh, for the log: a move-back that follows a leave may be announced by one
function LA.RefreshNote()
  local left = LA.Safe(GetEvictionTimeRemaining())
  return left and left > 0 and ("refresh in " .. LA.Seconds(left)) or nil
end

function LA.LeaveGroup(why)
  LA.Log("leave", why, LA.RefreshNote())
  pcall(C_PartyInfo.LeaveParty)
  -- after the call: its hook takes every leave for the player's own
  LA.ExpectGroupLines()
end

hooksecurefunc(C_PartyInfo, "LeaveParty", LA.PlayerGrouped)
hooksecurefunc("AcceptGroup", function() if not LA.Swap.Busy() then LA.PlayerGrouped() end end)

local function partyChanged() partyStale = true end

LA.On("GROUP_ROSTER_UPDATE", partyChanged)
LA.On("PARTY_LEADER_CHANGED", partyChanged)

local nets, netById, byPrefix = {}, {}, {}

function LA.RegisterNetwork(net)
  nets[#nets + 1] = net
  netById[net.id] = net
end

function LA.Net(id) return netById[id] end

function LA.Call(net, method, ...)
  local fn = net and net[method]
  if fn then return LA.Try(net.id, fn, net, ...) end
end

function LA.Each(method, ...)
  local result
  for i = 1, #nets do result = LA.Call(nets[i], method, ...) or result end
  return result
end

local router = CreateFrame("Frame")

router:SetScript("OnEvent", function(_, _, prefix, text, chatType, sender)
  if secret(prefix) then return end
  local net = byPrefix[prefix]
  if not net then return end
  sender = LA.Safe(sender)
  local key = LA.NameKey(sender)
  if not key or key == LA.MyKey() then return end
  offlineAt[key] = nil
  LA.Stats.Heard(net.id, key)
  LA.Layers.Reach(key, net.id)
  LA.Call(net, "OnAddon", prefix, LA.Safe(text), LA.Safe(chatType), sender, key)
end)

local tokens = {}

function LA.LayerEpoch() return LA.char.epoch end

function LA.LayerToken(netId)
  local epoch, token = LA.LayerEpoch(), tokens[netId]
  if not token or token.epoch ~= epoch then
    token = { epoch = epoch, value = math.random(TOKEN_MIN, TOKEN_MAX) }
    tokens[netId] = token
  end
  return token.value
end

function LA.Moved(why)
  local before = LA.LayerEpoch()
  LA.char.epoch = before + 1
  LA.Layers.Moved(before)
  LA.Log("moved", why, (LA.Layers.Label()))
  if LA.Setting("sound") then PlaySound(SOUNDKIT.READY_CHECK) end
  LA.Refresh()
end

local Limit = {}
LA.Limit = Limit

-- Forever moves you ZONE_CAP times a zone, each zone counted on its own (LayerSwap's logs, build 71139). Its count is
-- taken to run an hour from the zone's first move: nobody has timed when a zone reopens, so the moves and refusals, and
-- when each refused zone took a move again, are kept for /la diag
local function keep(list, max) if #list > max then table.remove(list, 1) end end

-- the zone's window: its first move, the moves in it (0 once its hour is over) and the zone's last move
local function window(c, zone, now)
  local start, n, last = nil, 0, nil
  for _, m in ipairs(c.moves) do
    if m.zone == zone then
      if not start or m.at >= start + HOUR then start, n = m.at, 0 end
      n, last = n + 1, m.at
    end
  end
  if start and now >= start + HOUR then n = 0 end
  return start, n, last
end

-- the zone's last refusal, while no move has come since
local function pendingRefusal(c, zone, last)
  for i = #c.refusals, 1, -1 do
    local r = c.refusals[i]
    if r.zone == zone then return (not last or r.at > last) and r or nil end
  end
end

function Limit.CappedUntil(zone)
  if not zone then return nil end
  local c, now = LA.char, time()
  local start, n, last = window(c, zone, now)
  local r = pendingRefusal(c, zone, last)
  if n > 0 then return (r or n >= ZONE_CAP) and start + HOUR or nil end
  if not r then return nil end
  local at = (last and last + HOUR > now) and last + HOUR or r.at + HOUR
  return at > now and at or nil
end

function Limit.CapText(zone)
  local resetAt = Limit.CappedUntil(zone)
  if not resetAt then return nil end
  local text, nextIn = LA.Countdown(resetAt - time())
  return "Game cap in " .. LA.ZoneName(zone) .. " · reset in " .. text, nextIn
end

function Limit.ZoneMoves(zone) return (select(2, window(LA.char, zone, time()))) end

function Limit.Moved(zone)
  local c, now = LA.char, time()
  local r = pendingRefusal(c, zone, (select(3, window(c, zone, now))))
  if r then
    r.reopenedAt = now
    LA.Log("limit", "reopened", zone, LA.Span(now - r.at), "after the refusal")
  end
  c.moves[#c.moves + 1] = { at = now, zone = zone }
  keep(c.moves, MOVES_MAX)
  local from, n = window(c, zone, now)
  LA.Log("limit", "move", n, zone, LA.Span(now - from), "into the window")
end

function Limit.Refused(host, zone)
  local c, now = LA.char, time()
  local start, n, last = window(c, zone, now)
  local r = { at = now, zone = zone, host = host, moves = n, into = n > 0 and now - start or nil, sinceLast = last and now - last }
  c.refusals[#c.refusals + 1] = r
  keep(c.refusals, RECORDS_MAX)
  LA.Log("limit", "refused", host, zone, n, "moves", LA.Span(r.into), "into the window")
end

function Limit.Report(lines)
  local c, now = LA.char, time()
  lines[#lines + 1] = "Swap limit, " .. ZONE_CAP .. " moves a zone, each zone for about an hour from its first move:"
  local seen = {}
  for i = #c.moves, 1, -1 do
    local m = c.moves[i]
    if now - m.at > 2 * HOUR then break end
    if m.zone and not seen[m.zone] then
      seen[m.zone] = true
      local start, n = window(c, m.zone, now)
      local resetAt = Limit.CappedUntil(m.zone)
      lines[#lines + 1] = ("  %s (%d): %s · %s"):format(LA.ZoneName(m.zone), m.zone,
        n > 0 and (n .. " moves since " .. date("%H:%M:%S", start)) or "window closed",
        resetAt and ("capped, reset about " .. date("%H:%M", resetAt)) or "open")
    end
  end
  if not next(seen) then lines[#lines + 1] = "  no swaps in the last two hours" end
  lines[#lines + 1] = "Refused (host pulled to you):" .. (#c.refusals > 0 and "" or " none")
  for i = math.max(1, #c.refusals - RECENT_SHOWN + 1), #c.refusals do
    local r = c.refusals[i]
    lines[#lines + 1] = ("  %s %s · %s · after %d moves · %s into the window · %s after the last move · %s"):format(
      date("%H:%M:%S", r.at), tostring(r.host), LA.ZoneName(r.zone), r.moves, LA.Span(r.into), LA.Span(r.sinceLast),
      r.reopenedAt and ("took a move " .. LA.Span(r.reopenedAt - r.at) .. " later") or "no move since")
  end
end

function LA.Countdown(sec)
  if sec <= SECONDS_SHOWN then
    local shown = math.max(1, math.ceil(sec))
    return shown .. "s", sec - (shown - 1)
  end
  local below = SECONDS_SHOWN
  for _, minutes in ipairs(COUNTDOWN_MINUTES) do
    if sec <= minutes * MINUTE then return "~" .. minutes .. "m", sec - below end
    below = minutes * MINUTE
  end
  return "~1hr", sec - below
end

local pendingRefresh = false
local wakeAt, wakeTimer

local function flush()
  pendingRefresh = false
  LA.Try("ui", LA.UI.Refresh)
end

function LA.Refresh()
  if pendingRefresh then return end
  pendingRefresh = true
  C_Timer.After(0, flush)
end

local function wake()
  wakeAt, wakeTimer = nil, nil
  LA.Refresh()
end

function LA.WakeIn(sec)
  local at = GetTime() + sec
  if wakeAt and wakeAt <= at then return end
  if wakeTimer then wakeTimer:Cancel() end
  wakeAt, wakeTimer = at, C_Timer.NewTimer(sec + WAKE_SLACK, wake)
end

local flash = { untilAt = 0 }
local refreshAt, offBy, offNotice

function LA.Flash(text, notice, seconds, tone)
  flash.text, flash.untilAt, flash.tone = text, GetTime() + (seconds or FLASH_FOR), tone or "fail"
  flash.notice = notice and { text = notice, tone = "warn" } or nil
  LA.Refresh()
end

function LA.ClearFlash() flash.untilAt = 0 end

local function confirmRefresh() C_PlayerInteractionManager.ShardTransferConfirm() end

local REFRESH_NOTICE = { text = "", tone = "warn", buttons = { { text = "Refresh now", onClick = confirmRefresh } } }
local CONFIRM_NOTICE = { text = "May pull the host here – press again", tone = "warn" }

function LA.Seconds(sec) return sec and ("%.1fs"):format(sec) or "–" end

function LA.Span(sec)
  if not sec then return "–" end
  if sec < MINUTE then return math.floor(sec + 0.5) .. "s" end
  if sec < HOUR then return math.floor(sec / MINUTE + 0.5) .. "m" end
  return math.floor(sec / HOUR + 0.5) .. "h"
end

function LA.ListText(list, sep) return #list > 0 and table.concat(list, sep) or "none" end

function LA.Clock(sec)
  sec = math.max(0, math.floor(sec + 0.5))
  return string.format("%d:%02d", math.floor(sec / MINUTE), sec % MINUTE)
end

local view = {}

local function resetView(v)
  v.label, v.back = LA.Layers.Label()
  v.help = LA.Setting("help") and true or false
  v.status, v.tone, v.border, v.notice = nil, "idle", "neutral", nil
  v.swapText, v.swapEnabled, v.swapWarn = "Swap", true, nil
end

local function idleView(v, now)
  if now < flash.untilAt then
    v.status, v.tone, v.notice = flash.text, flash.tone, flash.notice
    v.border = flash.tone == "fail" and "fail" or "neutral"
    return LA.WakeIn(flash.untilAt - now)
  end
  if refreshAt and refreshAt > now then
    local remaining = refreshAt - now
    v.status, v.tone, v.border, v.notice = "Refresh in " .. LA.Clock(remaining), "warn", "fail", REFRESH_NOTICE
    return LA.WakeIn((remaining + 0.5) % 1)
  end
  refreshAt = nil
  LA.Host.View(v)
  local capped, nextIn = LA.Limit.CapText(LA.ZoneMapID())
  if capped and not v.notice then
    v.swapWarn = true
    if LA.Swap.Confirming() then
      v.notice, v.swapText = CONFIRM_NOTICE, "Swap anyway"
      return
    end
    v.notice = { text = capped, tone = "warn" }
    LA.WakeIn(nextIn)
  end
end

function LA.View()
  local v = view
  resetView(v)
  if LA.disabled then
    v.status, v.tone, v.swapEnabled, v.help = "Off – " .. offBy .. " loaded", "off", false, false
    v.notice = offNotice
  elseif not LA.Swap.View(v) then
    idleView(v, GetTime())
  end
  return v
end

local lastZoneAt = 0

local function zoneChanged()
  lastZoneAt = GetTime()
  LA.Refresh()
end

LA.On("ZONE_CHANGED_NEW_AREA", zoneChanged)
LA.On("PLAYER_ENTERING_WORLD", zoneChanged)

local function evictionLeft() return LA.Safe(GetEvictionTimeRemaining()) or 0 end

local function onTransferImminent()
  refreshAt = GetTime() + evictionLeft()
  LA.Refresh()
end

local function readEviction() if evictionLeft() > 0 then onTransferImminent() end end

function LA.Closing() return refreshAt ~= nil and refreshAt > GetTime() end

local function onTransferCancelled()
  refreshAt = nil
  LA.Refresh()
end

local function crossedBorder(at)
  local sinceZone = at - lastZoneAt
  return (sinceZone >= 0 and sinceZone <= BORDER_BEFORE) or (sinceZone < 0 and -sinceZone <= BORDER_AFTER)
end

local backWatch

function LA.WatchMoveBack(epoch, seconds) backWatch = { epoch = epoch, untilAt = GetTime() + seconds } end

local PHASES = { [0] = "phasing", [1] = "sharding", [2] = "war mode", [3] = "chromie time" }
local BACKS_KEPT = 10

local function noteMoveBack(at)
  local m = LA.Swap.Landed() or EMPTY
  local left = m.leftAt
  local back = {
    at = date("%H:%M:%S"), zone = LA.ZoneMapID(), host = m.host or "?",
    grouped = LA.Seconds(left and m.joinedAt and left - m.joinedAt), stayed = LA.Seconds(left and m.movedAt and left - m.movedAt),
    after = left and (LA.Seconds(at - left) .. " after leaving") or "while still grouped",
    phase = m ~= EMPTY and (PHASES[m.phase] or tostring(m.phase)) or "?",
  }
  local backs = LA.db.backs
  backs[#backs + 1] = back
  keep(backs, BACKS_KEPT)
  LA.Log("moved", "moved back", (LA.Layers.Label()), back.host, back.grouped, back.stayed, back.after, back.phase)
end

local function movedBack(at)
  local w = backWatch
  backWatch = nil
  if not (w and GetTime() < w.untilAt) then return false end
  LA.char.epoch = w.epoch
  LA.Layers.MovedBack(w.epoch)
  noteMoveBack(at)
  LA.Swap.MovedBack()
  LA.Flash("Moved back – try again")
  return true
end

local function judgeTransfer(at, wasRefresh)
  if not wasRefresh and (crossedBorder(at) or movedBack(at)) then return end
  local guest = not wasRefresh and LA.Host.Pulled()
  LA.Moved(wasRefresh and "world refresh" or guest and ("pulled by " .. guest) or "transfer")
end

local function onTransfer()
  local wasRefresh = refreshAt ~= nil
  refreshAt = nil
  LA.Layers.Hold(SIGHTINGS_HELD)
  if LA.Swap.TakeTransfer(wasRefresh or crossedBorder(GetTime())) then return end
  -- the zone change of a border crossing can arrive after its transfer
  LA.After(TRANSFER_SETTLE, judgeTransfer, GetTime(), wasRefresh)
end

local function otherLoaded()
  local found = {}
  for _, name in ipairs(OTHERS) do
    if C_AddOns.IsAddOnLoaded(name) then found[#found + 1] = name end
  end
  if #found == 0 then return nil end
  return table.concat(found, ", "), #found == 1 and found[1] or (#found .. " layer addons"), found
end

local function disableOthers(others)
  local me = UnitGUID("player")
  for _, name in ipairs(others) do C_AddOns.DisableAddOn(name, me) end
  ReloadUI()
end

local function startNetwork(net)
  LA.db.nets[net.id] = LA.db.nets[net.id] or {}
  net.db = LA.db.nets[net.id]
  for _, prefix in ipairs(net.prefixes or EMPTY) do
    byPrefix[prefix] = net
    C_ChatInfo.RegisterAddonMessagePrefix(prefix)
  end
  LA.Call(net, "Init")
end

local function openChannels() LA.Each("OnChannels") end

local function watchChat()
  placeChannels()
  notFoundPattern = linePattern(ERR_CHAT_PLAYER_NOT_FOUND_S)
  buildGroupLines()
  ChatFrameUtil.AddMessageEventFilter("CHAT_MSG_SYSTEM", hideSystemLine)
  for _, event in ipairs(NOTICE_EVENTS) do
    ChatFrameUtil.AddMessageEventFilter(event, isOurNotice)
    LA.On(event, onChannelNotice)
  end
  LA.On("CHANNEL_PASSWORD_REQUEST", onPasswordRequest)
  router:RegisterEvent("CHAT_MSG_ADDON")
  router:RegisterEvent("CHAT_MSG_ADDON_LOGGED")
end

local function watchTransfers()
  LA.On("SHARD_TRANSFER_IMMINENT", onTransferImminent)
  LA.On("SHARD_TRANSFER_CANCELLED", onTransferCancelled)
  LA.On("SHARD_TRANSFER", onTransfer)
  LA.On("PLAYER_ENTERING_WORLD", readEviction)
end

local function start()
  LA.Log("login", LA.VERSION, date("%Y-%m-%d"))
  local others
  LA.disabled, offBy, others = otherLoaded()
  if LA.disabled then
    print(TITLE .. " off: " .. LA.disabled .. " loaded.")
    offNotice = { text = "", tone = "warn", buttons = { {
      text = "Disable " .. offBy, onClick = function() disableOthers(others) end,
      tip = (#others > 1 and (LA.disabled .. "\n") or "") .. CONFLICT,
    } } }
  else
    for _, net in ipairs(nets) do startNetwork(net) end
    LA.Layers.Init()
    watchChat()
    watchTransfers()
    LA.Host.Init()
    LA.Swap.Init()
    LA.After(CHAN.DELAY, openChannels)
  end
  LA.Try("ui", LA.UI.Init)
  LA.Refresh()
end

local MIGRATE = {
  function(db)
    for owner, store in pairs(db.nets) do
      for name in pairs(store.mine or EMPTY) do db.channels[name] = owner end
      store.mine = nil
    end
    local voidnet = db.nets.voidnet
    for _, e in pairs(voidnet and voidnet.book or EMPTY) do e.at, e.t = e.at or e.t, nil end
    local flh = db.nets.flh
    if flh and flh.peers then
      flh.book = {}
      for key, p in pairs(flh.peers) do
        if p.a and p.n then flh.book[key] = { name = p.n, at = p.a } end
      end
      flh.peers = nil
    end
    db.chars["?"] = nil
  end,
  function(db)
    if db.settings.auto == false then db.settings.autoLeave = false end
  end,
  function(db)
    for _, c in pairs(db.chars) do c.moves, c.learned, c.hold, c.lockouts = nil, nil, nil, nil end
  end,
}

local function sweepSettings(settings)
  for key, value in pairs(settings) do
    if value == DEFAULTS[key] or (DEFAULTS[key] == nil and not UNDEFAULTED[key]) then settings[key] = nil end
  end
end

local function onAddonLoaded(_, name)
  if name ~= ADDON then return end
  LA.Off("ADDON_LOADED", onAddonLoaded)
  LayerAnarchyDB = LayerAnarchyDB or {}
  local db = LayerAnarchyDB
  db.settings, db.nets, db.chars, db.channels = db.settings or {}, db.nets or {}, db.chars or {}, db.channels or {}
  if db.diagFor ~= LA.VERSION then db.diagFor, db.log, db.logAt, db.tallies, db.backs = LA.VERSION, nil, nil, nil, nil end
  db.log, db.tallies, db.backs = db.log or {}, db.tallies or {}, db.backs or {}
  for version = (db.version or 0) + 1, #MIGRATE do MIGRATE[version](db) end
  db.version = #MIGRATE
  sweepSettings(db.settings)
  LA.db = db
end

local function charRecord(guid, name)
  local chars = LA.db.chars
  local c = chars[guid] or (name and chars[name]) or { epoch = 0 }
  chars[guid] = c
  if name then chars[name] = nil end
  c.moves, c.refusals, c.passwords = c.moves or {}, c.refusals or {}, c.passwords or {}
  for channel, at in pairs(c.passwords) do
    if time() - at >= CHAN.PASSWORD_FOR then c.passwords[channel] = nil end
  end
  return c
end

LA.On("ADDON_LOADED", onAddonLoaded)
LA.On("PLAYER_LOGIN", function()
  LA.char = charRecord(UnitGUID("player"), LA.Me())
  start()
end)

BINDING_HEADER_LAYERANARCHY = "Layer Anarchy"
BINDING_NAME_LAYERANARCHY_SWAP = "Swap layer"
BINDING_NAME_LAYERANARCHY_TOGGLE = "Show or hide"
BINDING_NAME_LAYERANARCHY_FOCUS = "Controller focus"

function LayerAnarchy_Swap() LA.SwapClick() end

function LayerAnarchy_Toggle() LA.ToggleSetting("hidden") end

function LayerAnarchy_Focus() LA.UI.Focus() end

local function missingApis()
  local missing = {}
  for _, path in ipairs(API_CHECKS) do
    local v = _G
    for part in path:gmatch("[^.]+") do v = type(v) == "table" and v[part] or nil end
    if v == nil then missing[#missing + 1] = path end
  end
  return LA.ListText(missing, ", ")
end

local function countsText()
  local keys = {}
  for key in pairs(counts) do keys[#keys + 1] = key end
  table.sort(keys)
  for i, key in ipairs(keys) do keys[i] = key .. "=" .. counts[key] end
  return table.concat(keys, ", ")
end

local function logLines(n, keep)
  local log, at, out = LA.db.log, logIndex(LA.db), {}
  for back = n, 1, -1 do
    local line = log[(at - 1 - back) % LOG_MAX + 1]
    if line and (not keep or keep(line)) then out[#out + 1] = line end
  end
  return out
end

local function isError(line) return line:match("^%S+ error ") ~= nil end

local function tallies(prefix)
  local t = LA.db.tallies
  return string.format("moved %d, stuck %d, same %d, no-show %d, pulled you %d", t[prefix .. "moved"] or 0, t[prefix .. "stuck"] or 0,
    t[prefix .. "same"] or 0, t[prefix .. "noshow"] or 0, t[prefix .. "pulled"] or 0)
end

-- every setting, named as the options name it; the report stands even when the options never got built
local function settingsText()
  local named, keys, changed = {}, {}, {}
  for _, row in ipairs(LA.UI.Settings) do named[row[1]] = row end
  for key in pairs(DEFAULTS) do keys[#keys + 1] = key end
  table.sort(keys)
  for _, key in ipairs(keys) do
    local v, row = LA.Setting(key), named[key] or EMPTY
    if v ~= DEFAULTS[key] then
      local shown = row[3] and (row[3](v)) or type(v) == "boolean" and (v and "on" or "off") or tostring(v)
      changed[#changed + 1] = (row[2] or key) .. " " .. shown
    end
  end
  return LA.ListText(changed, " · ")
end

local function channelsText()
  local list = {}
  for name, owner in pairs(wanted) do
    local id = LA.ChannelId(name)
    local low = name:lower()
    local note = refused[low] and (", refused " .. refused[low]) or mine[low] and ", ours" or ""
    list[#list + 1] = { id or math.huge, ("%s %s (%s%s)"):format(id or "–", name, owner, note) }
  end
  table.sort(list, function(a, b) return a[1] < b[1] end)
  for i, c in ipairs(list) do list[i] = c[2] end
  return ("%d of %d in use · %s"):format(C_ChatInfo.GetNumActiveChannels(), Constants.ChatFrameConstants.MaxChatChannels,
    LA.ListText(list, " · "))
end

local function appendAll(lines, more)
  for _, line in ipairs(more) do lines[#lines + 1] = line end
end

local function diagLines()
  local v, c, st = LA.View(), LA.char, LA.Stats.View()
  local version, build = GetBuildInfo()
  local window = LA.Setting("statsWindow") == "session" and "this session" or "last hour"
  local lines = {
    ("Layer Anarchy %s · game %s.%s · %s · %s (%s)"):format(LA.VERSION, version, build, GetLocale(), GetZoneText(), tostring(LA.ZoneMapID())),
    ("%s · %s · addon chat %s"):format(v.label, v.status,
      C_ChatInfo.AreOutgoingAddonChatMessagesRestricted() and "blocked" or "allowed"),
    "",
    "Changed settings: " .. settingsText(),
    "",
    "Networks, " .. window .. ":",
  }
  for _, net in ipairs(nets) do
    local seen, talking, hosts = LA.Stats.Net(net.id)
    lines[#lines + 1] = ("  %s: %d seen · %d talking%s"):format(net.name, seen, talking, hosts and (" · " .. hosts .. " hosts") or "")
  end
  appendAll(lines, { "Channels: " .. channelsText(), "" })
  LA.Limit.Report(lines)
  appendAll(lines, {
    ("Swaps, %s: %d held of %d moves (%d moved back) · avg %s · best %s · invites taken %d, same layer %d, late %d"):format(
      window, st.swaps, st.moves, st.backs, LA.Seconds(st.avg), LA.Seconds(st.best), st.taken, st.same, st.late),
    "Hosted: " .. tallies("host.") .. " · flying: " .. tallies("fly."),
  })
  local counted = countsText()
  if counted ~= "" then lines[#lines + 1] = "Counts: " .. counted end
  local backs = LA.db.backs
  lines[#lines + 1] = "Moved back:" .. (#backs > 0 and "" or " none")
  for _, b in ipairs(backs) do
    lines[#lines + 1] = ("  %s %s · zone %s · grouped %s · left %s after the move · back %s · host phase %s"):format(
      b.at, b.host, tostring(b.zone), b.grouped, b.stayed, b.after, b.phase)
  end
  lines[#lines + 1] = ""
  LA.Layers.Report(lines)
  local errors = logLines(LOG_MAX, isError)
  appendAll(lines, { "", "Missing APIs: " .. missingApis(), "Errors:" .. (#errors > 0 and "" or " none") })
  for i = math.max(1, #errors - RECENT_SHOWN + 1), #errors do lines[#lines + 1] = "  " .. errors[i] end
  appendAll(lines, { "", ("Log (last %d):"):format(LOG_SHOWN) })
  appendAll(lines, logLines(LOG_SHOWN))
  return lines
end

function LA.ShowDiag()
  local lines = diagLines()
  if LA.Try("ui", LA.UI.Report, table.concat(lines, "\n")) then return end
  for _, line in ipairs(lines) do print(line) end
end

local function cpuShare(metric)
  local P = C_AddOnProfiler
  local mine = P.GetAddOnMetric(ADDON, metric)
  local whole = P.GetApplicationMetric(metric) - P.GetOverallMetric(metric) + mine
  return mine, whole > 0 and (mine / whole * 100) or 0
end

local function printPerf()
  local M, P = Enum.AddOnProfilerMetric, C_AddOnProfiler
  local recent, recentShare = cpuShare(M.RecentAverageTime)
  local average, averageShare = cpuShare(M.SessionAverageTime)
  print(string.format("%s cpu: now %.3f ms (%.2f%%), avg %.3f ms (%.2f%%), peak %.2f ms, ticks >1ms %d", TITLE,
    recent, recentShare, average, averageShare, P.GetAddOnMetric(ADDON, M.PeakTime),
    P.GetAddOnMetric(ADDON, M.CountTimeOver1Ms)))
  UpdateAddOnMemoryUsage()
  print(string.format("memory: %.0f KB", GetAddOnMemoryUsage(ADDON)))
end

local function setHost(on) return function() LA.SetSetting("help", on) end end

local COMMANDS = {
  swap = LayerAnarchy_Swap, focus = LayerAnarchy_Focus,
  ["host on"] = setHost(true), ["host off"] = setHost(false),
  diag = LA.ShowDiag, ["diag perf"] = printPerf,
}

function LA.Command(text, fn) COMMANDS[text] = fn end

local function printCommands()
  local names = {}
  for name in pairs(COMMANDS) do names[#names + 1] = name end
  table.sort(names)
  LA.Print("/la, /la " .. table.concat(names, ", /la "))
end

SLASH_LAYERANARCHY1 = "/la"
SLASH_LAYERANARCHY2 = "/layeranarchy"
SlashCmdList.LAYERANARCHY = function(msg)
  local text = msg:lower():match("^%s*(.-)%s*$")
  if text ~= "" then return (COMMANDS[text] or printCommands)() end
  LayerAnarchy_Toggle()
  if LA.Setting("hidden") then LA.Print("hidden – /la to show") end
end
