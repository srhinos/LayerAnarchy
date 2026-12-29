local _, LA = ...

local UI = { Settings = {} }
LA.UI = UI

local WHITE = "Interface\\Buttons\\WHITE8x8"
local MEDIA = "Interface\\AddOns\\LayerAnarchy\\Media\\"
local ICON = { layers = MEDIA .. "layers", cog = MEDIA .. "cog", minus = MEDIA .. "minus" }
local LATIN = { enUS = true, enGB = true, deDE = true, frFR = true, esES = true, esMX = true, ptBR = true, itIT = true }
local FONT = STANDARD_TEXT_FONT
local NARROW = LATIN[GetLocale()] and "Fonts\\ARIALN.TTF" or STANDARD_TEXT_FONT

local W, PAD, GAP, ROW, HOST_W, ANCHORED_W = 244, 8, 4, 22, 72, 10
local LINE1_TOP, LINE1_H, LINE_GAP, LINE2_H, ROW_GAP = 8, 18, 3, 15, 9
local BASE_H = LINE1_TOP + LINE1_H + LINE_GAP + LINE2_H + ROW_GAP + ROW + PAD
local GLYPH_BTN, GLYPH_INSET, BUTTON_INSET, DEFAULT_Y = 18, 3, 3, 200
local REST_ALPHA, SEP_H, SEP_GAP = 0.45, 14, 3
local CORNER_X, CORNER_Y = PAD - GLYPH_INSET, -7
local NOTE_TOP, NOTE_TEXT_TOP, NOTE_TEXT_H, NOTE_GAP, NOTE_LINES = 8, 7, 14, 5, 2
local OPT_H, PILL_W, PILL_H, HEAD_H, DRAWER_LEVEL = 22, 40, 18, 22, 5
local DRAWER_INSET, HEAD_TOP, LIST_TOP, DRAWER_BOTTOM, ROW_INSET = 6, 4, 6, 6, 4
local SLIDER_W, SLIDER_H, SLIDER_GAP, READOUT_W, TRACK_H, THUMB_W, THUMB_H = 56, 14, 4, 40, 3, 4, 10
local STEP_W, STEP_GLYPH, PAD_ICON = 14, 9, 14
local STAT_H, SECTION_H, SECTION_BASE, COL_W, GRID_COLUMNS, RECHECK = 15, 18, 2, 42, 4, 15
local SEG_H, SEG_GAP, SEG_INSET = 16, 4, 1
local BARS_W, BARS_GAP, BARS_H = 3, 2, { 5, 9, 13 }
local HUD_MIN_W, HUD_H, HUD_GLYPH, HUD_GLYPH_X, HUD_TEXT_GAP, HUD_PAD_R = 104, 28, 16, 8, 7, 9
local HUD_TEXT_X = HUD_GLYPH_X + HUD_GLYPH + HUD_TEXT_GAP
local HUD_WIDTH_STEP, HUD_SEP = 8, " · "
local HUD_SWAP = { W = 46, H = 20, INSET = 5, PAD = 10 }
local COG_SIZE, MINI_SIZE, CLOSE_SIZE = 13, 12, 13
local SIZE = {
  line1 = 16, line2 = 13, button = 11, title = 11, option = 10, infinity = 16,
  note = 12, hud = 13, stat = 11, caption = 9, seg = 10, chevron = 11, back = 11, layer = 11, layerSub = 10, report = 11,
}
local LIST = {
  NAME = "LayerAnarchyLayers", W = 176, ROW_H = 34, ROW_TOP = 5, WHEN_TOP = 6, LINE_GAP = 3,
  CHEVRON_W = 5, CHEVRON_GAP = 4, BACK_GAP = 2, TITLE_PAD = 3, TICK = 1, READY = "|cff5fd88a", WAIT = "|cfff0a64a",
}
local REPORT = {
  NAME = "LayerAnarchyReport", FONT = "LayerAnarchyReportFont", TITLE = "Layer Anarchy diag", HINT = "Ctrl+C copies",
  W = 460, TEXT_H = 300, PAD = 6, BAR_GAP = 4, BUTTON_GAP = 6,
}
local CROSS, PLUS = { 45, -45 }, { 0, 90 }
local MAX_INVITES, SCALE_MIN, SCALE_MAX, SCALE_STEP = 100, 0.7, 1.5, 0.05
local OPACITY = { MIN = 0.2, MAX = 1, STEP = 0.05 }
local REFERENCE_HEIGHT, BG_SUBLEVEL = 768, -8

local function rgb(hex, a)
  return { tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255, a or 1 }
end

local C = {
  bg = rgb("1d1e22"), hudBg = rgb("121316", 0.86), btn = rgb("3a3c42"), btnEdge = rgb("5c5f66"),
  hover = { 1, 1, 1, 0.07 }, text = rgb("e6e6e6"), white = rgb("f2f2f2"), bright = rgb("ffffff"),
  note = rgb("d9d9d9"), dim = rgb("76787e"), value = rgb("cfcfcf"), muted = rgb("8d8f95"), faint = rgb("5c5f66"),
  gold = rgb("e8cc6a"), green = rgb("5fd88a"), amber = rgb("f0a64a"), grey = rgb("9a9a9a"), soft = rgb("b9b9b4"),
  shadow = { 0, 0, 0, 0.8 }, goldHot = rgb("ffe38a"), rule = rgb("2b2c31"), busy = rgb("5fd88a", 0.08), well = rgb("141518"),
}
local TONE = { idle = C.soft, swap = C.green, fail = C.amber, off = C.dim, warn = C.amber }
local BORDER = { neutral = rgb("4a4c52"), swap = rgb("3fbf6a"), fail = rgb("e0912e") }
local GLYPH = { neutral = C.gold, swap = C.green, fail = C.amber }
local NOTE_EDGE = { warn = BORDER.fail, fail = BORDER.fail, swap = BORDER.swap }

local OPTIONS = {
  { "Host for others", "help", "Invite players who ask to swap to your layer through the layer networks. Hosting pauses "
    .. "in instances, during your own swap and while you're in a group." },
  { "Host while flying", "hostWhileFlying", "Keep hosting on a flight path. Off: hosting pauses until you land." },
  { "Host while queued", "hostWhileQueued", "Keep hosting while you're queued or listed in the group finder or for a "
    .. "battleground. A guest joining your group can drop you from the queue." },
  { "Accept invites automatically", "auto", "During a swap, accept the host's invite for you. Off: the game's invite "
    .. "popup appears and you accept it yourself. With Gamepad UI on, you always accept it yourself." },
  { "Leave the host's group automatically", "autoLeave", "Leave the host's group 3 seconds after you're moved. Off: you "
    .. "stay in the group until you press Leave." },
  { "Safe mode", "safeMode", "While you're dead, swap through the other networks only: LayerSwap hosts won't host anyone "
    .. "who joins them dead for a day." },
  { "Sound when moved", "sound", "Play the ready-check sound whenever you move to another layer." },
  { "Ask AutoLayer hosts too", "askAutoLayer", "If no one has invited you after 12 seconds, offer an Ask AutoLayer "
    .. "button. It fills in AutoLayer's request in chat for you to send, since the game doesn't let addons send chat." },
  { "Lock position", "locked", "Keep the box where it is when you drag it." },
  { "Minimap button", "minimap", "Show a minimap button that shows or hides the box." },
}
local NETWORKS = { { "layerswap", "LayerSwap" }, { "voidnet", "VoidNet" }, { "autolayer", "AutoLayer" }, { "flh", "Layer Hop" } }
local COLUMNS = { "Seen", "Talking", "Hosts" }
local WINDOWS = { { "1h", "hour", 22 }, { "Session", "session", 44 } }
local NONE = "–"

local root, box, hud, note, driver
local sliders, skinned, hairs, rows = {}, {}, {}, {}
local netRows, gridRows, segs = {}, {}, {}
local drawers, toggles, revealed, dimmed = {}, {}, {}, {}
local placed, pad, layers = {}, { listed = false, focused = false }, {}
local open, current

local function fontString(parent, font, size, c)
  local fs = parent:CreateFontString(nil, "OVERLAY")
  fs:SetFont(font, size, "")
  fs:SetShadowOffset(1, -1)
  fs:SetShadowColor(unpack(C.shadow))
  fs:SetJustifyH("LEFT")
  fs:SetWordWrap(false)
  fs:SetTextColor(c[1], c[2], c[3], c[4])
  fs.tint, fs.size = c, size
  return fs
end

local function setText(fs, s)
  if fs.cur == s then return false end
  fs.cur = s
  fs:SetText(s)
  return true
end

local function tint(fs, c)
  if fs.tint == c then return end
  fs.tint = c
  fs:SetTextColor(c[1], c[2], c[3], c[4])
end

local function solid(parent, layer, c, sub)
  local t = parent:CreateTexture(nil, layer, nil, sub)
  t:SetTexture(WHITE)
  t:SetVertexColor(c[1], c[2], c[3], c[4])
  return t
end

local function skin(f, bg, edge)
  solid(f, "BACKGROUND", bg, BG_SUBLEVEL):SetAllPoints()
  local e = {}
  for i = 1, 4 do e[i] = solid(f, "BORDER", edge) end
  e[1]:SetPoint("TOPLEFT"); e[1]:SetPoint("TOPRIGHT")
  e[2]:SetPoint("BOTTOMLEFT"); e[2]:SetPoint("BOTTOMRIGHT")
  e[3]:SetPoint("TOPLEFT"); e[3]:SetPoint("BOTTOMLEFT")
  e[4]:SetPoint("TOPRIGHT"); e[4]:SetPoint("BOTTOMRIGHT")
  f.edges, f.edge = e, edge
  skinned[#skinned + 1] = f
end

local function setEdge(f, c)
  if f.edge == c then return end
  f.edge = c
  for i = 1, 4 do f.edges[i]:SetVertexColor(c[1], c[2], c[3], c[4]) end
end

local function pixel(f)
  local _, h = GetPhysicalScreenSize()
  return REFERENCE_HEIGHT / h / f:GetEffectiveScale()
end

local function thinEdges()
  for _, f in ipairs(skinned) do
    local p, e = pixel(f), f.edges
    e[1]:SetHeight(p); e[2]:SetHeight(p); e[3]:SetWidth(p); e[4]:SetWidth(p)
  end
  for _, t in ipairs(hairs) do t:SetHeight(pixel(box)) end
end

local function paint(g, c)
  if g.c == c then return end
  g.c = c
  for _, t in ipairs(g.textures) do t:SetVertexColor(c[1], c[2], c[3], c[4]) end
end

local function glyph(parent, size, file, c, angles)
  local g = CreateFrame("Frame", nil, parent)
  g:SetSize(size, size)
  g.textures = {}
  for i, angle in ipairs(angles or { 0 }) do
    local t = g:CreateTexture(nil, "ARTWORK")
    t:SetAllPoints()
    t:SetTexture(file)
    t:SetSnapToPixelGrid(false)
    t:SetTexelSnappingBias(0)
    if angle ~= 0 then t:SetRotation(math.rad(angle)) end
    g.textures[i] = t
  end
  paint(g, c)
  return g
end

local function icon(size, file, angles)
  return function(parent) return glyph(parent, size, file, C.grey, angles) end
end

local function barsGlyph(parent)
  local g = CreateFrame("Frame", nil, parent)
  g:SetSize(#BARS_H * (BARS_W + BARS_GAP) - BARS_GAP, BARS_H[#BARS_H])
  g.textures = {}
  for i, h in ipairs(BARS_H) do
    local t = solid(g, "ARTWORK", C.grey)
    t:SetSize(BARS_W, h)
    t:SetPoint("BOTTOMLEFT", (i - 1) * (BARS_W + BARS_GAP), 0)
    g.textures[i] = t
  end
  g.c = C.grey
  return g
end

local function button(parent, w, h)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w, h)
  skin(b, C.btn, C.btnEdge)
  solid(b, "HIGHLIGHT", C.hover):SetAllPoints()
  b.label = fontString(b, FONT, SIZE.button, C.text)
  b.label:SetJustifyH("CENTER")
  b.label:SetPoint("LEFT", BUTTON_INSET, 0)
  b.label:SetPoint("RIGHT", -BUTTON_INSET, 0)
  return b
end

local function layoutDrawer(d, below)
  local head, body = d.head, d.body
  head:ClearAllPoints()
  body:ClearAllPoints()
  if below then
    head:SetPoint("TOPLEFT", DRAWER_INSET, -HEAD_TOP); head:SetPoint("TOPRIGHT", -DRAWER_INSET, -HEAD_TOP)
    body:SetPoint("TOPLEFT", head, "BOTTOMLEFT"); body:SetPoint("TOPRIGHT", head, "BOTTOMRIGHT")
  else
    body:SetPoint("TOPLEFT", DRAWER_INSET, -LIST_TOP); body:SetPoint("TOPRIGHT", -DRAWER_INSET, -LIST_TOP)
    head:SetPoint("TOPLEFT", body, "BOTTOMLEFT"); head:SetPoint("TOPRIGHT", body, "BOTTOMRIGHT")
  end
end

local function placeDrawer(d)
  local _, bottom, _, h = box:GetScaledRect()
  local above = select(4, UIParent:GetScaledRect()) - bottom - h
  local need = d:GetHeight() * box:GetEffectiveScale()
  local below = bottom >= need or (above < need and bottom >= above)
  local fit = math.min(1, (below and bottom or above) / need)
  if d:GetScale() ~= fit then
    d:SetScale(fit)
    thinEdges()
  end
  local p = pixel(d)
  d:ClearAllPoints()
  if below then
    d:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, p)
    d:SetPoint("TOPRIGHT", box, "BOTTOMRIGHT", 0, p)
  else
    d:SetPoint("BOTTOMLEFT", box, "TOPLEFT", 0, -p)
    d:SetPoint("BOTTOMRIGHT", box, "TOPRIGHT", 0, -p)
  end
  if d.below ~= below then
    d.below = below
    layoutDrawer(d, below)
  end
end

local function place()
  local s, pt = LA.Setting("scale"), LA.Setting("point")
  placed.s, placed.pt = s, pt
  for _, f in ipairs({ box, hud }) do
    f:SetScale(s)
    f:ClearAllPoints()
    if pt then
      f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", pt.x / s, pt.y / s)
    else
      f:SetPoint("TOPLEFT", UIParent, "TOP", -W / 2, -DEFAULT_Y / s)
    end
  end
  thinEdges()
  if open then placeDrawer(open) end
  if layers.panel:IsShown() then layers.Place() end
end

local function dragStart(f)
  if LA.Setting("locked") then return end
  f.moved, f.dragging = true, true
  f:StartMoving()
end

local function dragStop(f)
  if not f.dragging then return end
  f.dragging = nil
  f:StopMovingOrSizing()
  local s = f:GetScale()
  LA.SetSetting("point", { x = f:GetLeft() * s, y = f:GetTop() * s })
end

local function draggable(f)
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:SetDontSavePosition(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", dragStart)
  f:SetScript("OnDragStop", dragStop)
  f:Hide()
end

local function paintToggles()
  for _, b in pairs(toggles) do paint(b.glyph, (b.held() or b:IsMouseOver()) and C.gold or C.grey) end
end

local function applyHover()
  local list = layers.panel
  -- IsMouseOver() ignores visibility, so a hidden frame still claims the cursor inside its rect
  local hot = (box:IsShown() and box:IsMouseOver()) or (hud and hud:IsShown() and hud:IsMouseOver())
    or open ~= nil or pad.focused
    or (list and list:IsShown() and list:IsMouseOver()) or false
  for _, f in ipairs(revealed) do f:SetShown(hot) end
  for _, f in ipairs(dimmed) do f:SetAlpha(hot and 1 or REST_ALPHA) end
  local a = hot and 1 or LA.Setting("opacity")
  box:SetAlpha(a)
  if hud then hud:SetAlpha(a) end
end

local function queueSync() driver:Show() end

local function watchHover(f)
  f:HookScript("OnEnter", applyHover)
  f:HookScript("OnLeave", queueSync)
end

local function closeDrawer() if open then open:Hide() end end

local function openDrawer(d)
  if open and open ~= d then open:Hide() end
  open = d
  d.sync()
  placeDrawer(d)
  d:Show()
  paintToggles()
end

local function toggleDrawer(d) if open == d then closeDrawer() else openDrawer(d) end end

local function drawerHidden(d)
  d:Hide()
  if open ~= d then return end
  open = nil
  paintToggles()
  queueSync()
end

local function drawReadout(sl, v)
  local text, size = sl.fmt(v)
  local readout = sl.readout
  size = size or SIZE.option
  if readout.size ~= size then
    readout.size = size
    readout:SetFont(FONT, size, "")
  end
  setText(readout, text)
end

local function syncOptions()
  for _, r in ipairs(rows) do
    local on = LA.Setting(r.key) and true or false
    setText(r.pill.label, on and "On" or "Off")
    tint(r.pill.label, on and C.bright or C.grey)
  end
  for _, sl in ipairs(sliders) do
    local v = LA.Setting(sl.key)
    if not sl.held and sl.shown ~= v then
      sl.shown = v
      sl:SetValue(v)
      drawReadout(sl, v)
    end
  end
end

local function showTip(self)
  if not self.tip then return end
  GameTooltip:SetOwner(self, "ANCHOR_TOP")
  GameTooltip:SetText(self.tip, C.bright[1], C.bright[2], C.bright[3], C.bright[4], true)
  GameTooltip:Show()
end

local function hideTip() GameTooltip:Hide() end

local function tipped(f, tip)
  f.tip = tip
  f:SetScript("OnEnter", showTip)
  f:SetScript("OnLeave", hideTip)
end

local function glyphButton(parent, onClick, draw)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(GLYPH_BTN, GLYPH_BTN)
  b.glyph = draw(b)
  b.glyph:SetPoint("CENTER")
  b:SetScript("OnEnter", function(self) paint(self.glyph, C.gold) end)
  b:SetScript("OnLeave", function(self) paint(self.glyph, (self.held and self.held()) and C.gold or C.grey) end)
  b:SetScript("OnClick", onClick)
  return b
end

local function drawerButton(key, draw)
  local b = glyphButton(box, function() toggleDrawer(drawers[key]) end, draw)
  b.held = function() return open == drawers[key] end
  toggles[key] = b
  return b
end

local function row(list, y, h, kind)
  local r = CreateFrame(kind or "Frame", nil, list)
  r:SetHeight(h)
  r:SetPoint("TOPLEFT", 0, -y)
  r:SetPoint("TOPRIGHT", 0, -y)
  return r
end

local function label(r, font, size, c, text)
  local fs = fontString(r, font, size, c)
  fs:SetPoint("LEFT", ROW_INSET, 0)
  setText(fs, text)
end

local function optionRow(list, i, text, key, tip)
  local r = row(list, (i - 1) * OPT_H, OPT_H, "Button")
  solid(r, "HIGHLIGHT", C.hover):SetAllPoints()
  label(r, FONT, SIZE.option, C.text, text)
  local pill = CreateFrame("Frame", nil, r)
  pill:SetSize(PILL_W, PILL_H)
  pill:SetPoint("RIGHT", -ROW_INSET, 0)
  skin(pill, C.btn, C.btnEdge)
  pill.label = fontString(pill, FONT, SIZE.option, C.grey)
  pill.label:SetPoint("CENTER")
  r.key, r.pill = key, pill
  r:SetScript("OnClick", function(self) LA.ToggleSetting(self.key) end)
  tipped(r, tip)
  rows[i] = r
  UI.Settings[#UI.Settings + 1] = { key, text }
end

local function commit(sl, v)
  local lo, hi = sl:GetMinMaxValues()
  v = math.min(hi, math.max(lo, math.floor(v / sl.step + 0.5) * sl.step))
  if v ~= LA.Setting(sl.key) then LA.SetSetting(sl.key, v) end
end

local function nudge(sl, dir) commit(sl, sl:GetValue() + dir * sl.step) end

local function stepper(sl, dir, angles)
  local b = button(sl, STEP_W, STEP_W)
  glyph(b, STEP_GLYPH, ICON.minus, C.text, angles):SetPoint("CENTER")
  b:SetScript("OnClick", function() nudge(sl, dir) end)
  return b
end

local function sliderRow(list, i, text, key, lo, hi, step, fmt, tip)
  local r = row(list, (i - 1) * OPT_H, OPT_H, "Button")
  solid(r, "HIGHLIGHT", C.hover):SetAllPoints()
  label(r, FONT, SIZE.option, C.text, text)
  local readout = fontString(r, FONT, SIZE.option, C.value)
  readout:SetJustifyH("RIGHT")
  readout:SetWidth(READOUT_W)
  readout:SetPoint("RIGHT", -ROW_INSET, 0)
  local sl = CreateFrame("Slider", nil, r)
  sl:SetOrientation("HORIZONTAL")
  sl:SetSize(SLIDER_W, SLIDER_H)
  sl:SetPoint("RIGHT", readout, "LEFT", -(2 * SLIDER_GAP + STEP_W), 0)
  stepper(sl, -1):SetPoint("RIGHT", sl, "LEFT", -SLIDER_GAP, 0)
  stepper(sl, 1, PLUS):SetPoint("LEFT", sl, "RIGHT", SLIDER_GAP, 0)
  sl:EnableMouse(true)
  sl:SetMinMaxValues(lo, hi)
  sl:SetValueStep(step)
  sl:SetObeyStepOnDrag(true)
  local track = solid(sl, "BACKGROUND", C.btnEdge)
  track:SetHeight(TRACK_H)
  track:SetPoint("LEFT"); track:SetPoint("RIGHT")
  sl:SetThumbTexture(WHITE)
  local thumb = sl:GetThumbTexture()
  thumb:SetDrawLayer("OVERLAY")
  thumb:SetSize(THUMB_W, THUMB_H)
  thumb:SetVertexColor(C.white[1], C.white[2], C.white[3], 1)
  local fill = solid(sl, "ARTWORK", C.gold)
  fill:SetHeight(TRACK_H)
  fill:SetPoint("LEFT", track, "LEFT")
  fill:SetPoint("RIGHT", thumb, "CENTER")
  sl.key, sl.step, sl.fmt, sl.readout, sl.row = key, step, fmt, readout, r
  sl:SetScript("OnValueChanged", drawReadout)
  sl:SetScript("OnMouseDown", function(self) self.held = true end)
  sl:SetScript("OnMouseUp", function(self)
    self.held = nil
    commit(self, self:GetValue())
  end)
  tipped(r, tip)
  sliders[#sliders + 1] = sl
  UI.Settings[#UI.Settings + 1] = { key, text, fmt }
end

local function invitesText(v)
  v = math.floor(v + 0.5)
  if v == 0 then return "∞", SIZE.infinity end
  return tostring(v)
end

local function percentText(v) return math.floor(v * 100 + 0.5) .. "%" end

local function drawer(name, title, onHide, parent)
  parent = parent or box
  local d = CreateFrame("Frame", name, parent)
  d:EnableMouse(true)
  d:SetClampedToScreen(true)
  d:Hide()
  d:SetFrameLevel(parent:GetFrameLevel() + DRAWER_LEVEL)
  skin(d, C.bg, BORDER.neutral)
  tinsert(UISpecialFrames, name)
  d:SetScript("OnHide", onHide)
  d.head = CreateFrame("Frame", nil, d)
  d.head:SetHeight(HEAD_H)
  label(d.head, FONT, SIZE.title, C.value, title)
  d.close = glyphButton(d.head, function() d:Hide() end, icon(CLOSE_SIZE, ICON.minus, CROSS))
  d.close:SetPoint("RIGHT")
  d.body = CreateFrame("Frame", nil, d)
  return d
end

local function fitDrawer(d, bodyH)
  d.body:SetHeight(bodyH)
  d:SetHeight(HEAD_TOP + HEAD_H + bodyH + DRAWER_BOTTOM)
end

local function buildOptions()
  local d = drawer("LayerAnarchyOptions", "Options", drawerHidden)
  drawers.options = d
  local list = d.body
  for i, o in ipairs(OPTIONS) do optionRow(list, i, o[1], o[2], o[3]) end
  sliderRow(list, #OPTIONS + 1, "Invites per hour", "invitesPerHour", 0, MAX_INVITES, 1, invitesText,
    "The most invites you send as a host each hour; ∞ means no limit. Players report being silenced for invite spam, "
      .. "but the threshold is unknown.")
  sliderRow(list, #OPTIONS + 2, "Scale", "scale", SCALE_MIN, SCALE_MAX, SCALE_STEP, percentText, "The size of the box and its panels.")
  sliderRow(list, #OPTIONS + 3, "Opacity", "opacity", OPACITY.MIN, OPACITY.MAX, OPACITY.STEP, percentText,
    "How solid the box looks while your mouse is away from it. It goes fully solid whenever you're on it or a panel is open.")
  local y = (#OPTIONS + 3) * OPT_H + REPORT.BUTTON_GAP
  local diag = button(list, ANCHORED_W, ROW)
  diag:SetPoint("TOPLEFT", 0, -y)
  diag:SetPoint("TOPRIGHT", 0, -y)
  setText(diag.label, "Diagnostics")
  diag:SetScript("OnClick", LA.ShowDiag)
  tipped(diag, "A report of your settings, networks, swaps, layers and recent log, ready to copy into a bug report.")
  fitDrawer(d, y + ROW)
  d.sync = syncOptions
end

function REPORT.Fill()
  REPORT.text:SetText(REPORT.body)
  REPORT.text:SetFocus()
  REPORT.edit:HighlightText()
end

function REPORT.Build()
  local f = drawer(REPORT.NAME, REPORT.TITLE, function() REPORT.text:ClearFocus() end, UIParent)
  f:SetWidth(REPORT.W)
  f:SetPoint("CENTER")
  f:SetFrameStrata("DIALOG")
  f:SetMovable(true)
  f:SetDontSavePosition(true)
  layoutDrawer(f, true)
  fitDrawer(f, REPORT.TEXT_H)
  local head, well = f.head, f.body
  head:EnableMouse(true)
  head:RegisterForDrag("LeftButton")
  head:SetScript("OnDragStart", function() f:StartMoving() end)
  head:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
  local hint = fontString(head, NARROW, SIZE.seg, C.dim)
  hint:SetPoint("RIGHT", f.close, "LEFT", -SEG_GAP, 0)
  setText(hint, REPORT.HINT)
  skin(well, C.well, C.rule)
  local bar = CreateFrame("EventFrame", nil, well, "MinimalScrollBar")
  bar:SetPoint("TOPRIGHT", -REPORT.PAD, -REPORT.PAD)
  bar:SetPoint("BOTTOMRIGHT", -REPORT.PAD, REPORT.PAD)
  local text = CreateFrame("Frame", nil, well, "ScrollingEditBoxTemplate")
  text:SetPoint("TOPLEFT", REPORT.PAD, -REPORT.PAD)
  text:SetPoint("BOTTOMRIGHT", bar, "BOTTOMLEFT", -REPORT.BAR_GAP, 0)
  ScrollUtil.RegisterScrollBoxWithScrollBar(text:GetScrollBox(), bar)
  CreateFont(REPORT.FONT):SetFont(NARROW, SIZE.report, "")
  local edit = text:GetEditBox()
  -- the template's SetText re-applies edit.fontName
  edit.fontName = REPORT.FONT
  text:SetFontObject(REPORT.FONT)
  text:SetTextColor(CreateColor(C.note[1], C.note[2], C.note[3]))
  text:RegisterCallback("OnTextChanged", function(_, _, typed) if typed then REPORT.Fill() end end, REPORT)
  text:RegisterCallback("OnEscapePressed", function() f:Hide() end, f)
  edit:HookScript("OnMouseUp", function(self) self:HighlightText() end)
  REPORT.frame, REPORT.text, REPORT.edit = f, text, edit
  thinEdges()
end

function UI.Report(body)
  if not REPORT.frame then REPORT.Build() end
  REPORT.body = body
  REPORT.frame:Show()
  REPORT.Fill()
  return true
end

local function drawCell(fs, n, positive, text)
  setText(fs, n and (text or tostring(n)) or NONE)
  tint(fs, (n or 0) == 0 and C.faint or positive or C.text)
end

local function drawSwaps(cells, v)
  drawCell(cells[1], v.swaps)
  drawCell(cells[2], v.avg, nil, LA.Seconds(v.avg))
  drawCell(cells[3], v.best, C.gold, LA.Seconds(v.best))
  drawCell(cells[4], v.thisHour)
end

local function drawInvites(cells, v)
  drawCell(cells[1], v.taken)
  drawCell(cells[2], v.same)
  drawCell(cells[3], v.late)
end

local function drawHosting(key)
  return function(cells, v)
    local h = v[key]
    drawCell(cells[1], h.asked)
    drawCell(cells[2], h.invited)
    drawCell(cells[3], h.moved, C.green)
    drawCell(cells[4], h.failed)
  end
end

local SWAPS = {
  { head = { "Count", "Avg", "Best", "Hour" } },
  { "Swaps", drawSwaps },
  { head = { "Taken", "Same", "Late" } },
  { "Invites", drawInvites },
}
local HOSTING = {
  { head = { "Asked", "Invited", "Moved", "Failed" } },
  { "Ground", drawHosting("ground") },
  { "Flying", drawHosting("flying") },
}

local function pickWindow(b) LA.SetSetting("statsWindow", b.value) end

local function segment(head, right)
  local seg = CreateFrame("Frame", nil, head)
  skin(seg, C.bg, BORDER.neutral)
  local x = SEG_INSET
  for i, w in ipairs(WINDOWS) do
    local b = CreateFrame("Button", nil, seg)
    b:SetSize(w[3], SEG_H - 2 * SEG_INSET)
    b:SetPoint("LEFT", x, 0)
    b.picked = solid(b, "BACKGROUND", C.btn)
    b.picked:SetAllPoints()
    solid(b, "HIGHLIGHT", C.hover):SetAllPoints()
    b.label = fontString(b, NARROW, SIZE.seg, C.grey)
    b.label:SetPoint("CENTER")
    setText(b.label, w[1])
    b.value = w[2]
    b:SetScript("OnClick", pickWindow)
    segs[i] = b
    x = x + w[3]
  end
  seg:SetSize(x + SEG_INSET, SEG_H)
  seg:SetPoint("RIGHT", right, "LEFT", -SEG_GAP, 0)
end

local function columns(r, size, c, n, wide)
  wide = wide or n
  local cells = {}
  for j = 1, n do
    local fs = fontString(r, NARROW, size, c)
    fs:SetJustifyH("RIGHT")
    fs:SetWidth(COL_W)
    fs:SetPoint("RIGHT", -ROW_INSET - (wide - j) * COL_W, 0)
    cells[j] = fs
  end
  return cells
end

local function header(body, y, names, wide, title)
  local r = row(body, y, STAT_H)
  if title then label(r, NARROW, SIZE.caption, C.muted, title) end
  for j, fs in ipairs(columns(r, SIZE.caption, C.muted, #names, wide)) do setText(fs, names[j]) end
end

local function buildTable(body)
  header(body, 0, COLUMNS, #COLUMNS, "Network")
  for i, n in ipairs(NETWORKS) do
    local r = row(body, i * STAT_H, STAT_H)
    label(r, NARROW, SIZE.stat, C.note, n[2])
    r.id, r.cells = n[1], columns(r, SIZE.stat, C.text, #COLUMNS)
    netRows[i] = r
  end
  return (#NETWORKS + 1) * STAT_H
end

local function gridRow(body, y, line, n)
  local r = row(body, y, STAT_H)
  label(r, NARROW, SIZE.stat, C.note, line[1])
  r.cells, r.draw = columns(r, SIZE.stat, C.text, n, GRID_COLUMNS), line[2]
  gridRows[#gridRows + 1] = r
end

local function section(body, y, title, lines)
  local r = row(body, y, SECTION_H)
  local fs = fontString(r, NARROW, SIZE.caption, C.muted)
  fs:SetPoint("BOTTOMLEFT", ROW_INSET, SECTION_BASE)
  setText(fs, title)
  y = y + SECTION_H
  local n
  for _, line in ipairs(lines) do
    if line.head then
      n = #line.head
      header(body, y, line.head, GRID_COLUMNS)
    else
      gridRow(body, y, line, n)
    end
    y = y + STAT_H
  end
  return y
end

local function syncSegment()
  local window = LA.Setting("statsWindow")
  for _, b in ipairs(segs) do
    local on = b.value == window
    b.picked:SetShown(on)
    tint(b.label, on and C.white or C.grey)
  end
end

local function syncNetwork()
  syncSegment()
  local stats = LA.Stats
  for _, r in ipairs(netRows) do
    local seen, talking, hosts = stats.Net(r.id)
    drawCell(r.cells[1], seen)
    drawCell(r.cells[2], talking)
    drawCell(r.cells[3], hosts, C.gold)
  end
  local v = stats.View()
  for _, r in ipairs(gridRows) do r.draw(r.cells, v) end
  LA.WakeIn(RECHECK)
end

local function buildNetwork()
  local d = drawer("LayerAnarchyNetwork", "Network", drawerHidden)
  drawers.network = d
  segment(d.head, d.close)
  local y = buildTable(d.body)
  y = section(d.body, y, "YOUR SWAPS", SWAPS)
  fitDrawer(d, section(d.body, y, "HOSTING", HOSTING))
  d.sync = syncNetwork
  d:SetScript("OnShow", function() LA.Stats.Watch(true) end)
  d:HookScript("OnHide", function() LA.Stats.Watch(false) end)
end

function layers.Title(parent)
  local t = CreateFrame("Button", nil, parent)
  t:SetPoint("TOPLEFT", PAD, -LINE1_TOP)
  t:SetHeight(LINE1_H)
  t.chevron = fontString(t, NARROW, SIZE.chevron, C.grey)
  t.chevron:SetPoint("LEFT")
  setText(t.chevron, "‹")
  t.chevron:Hide()
  t.text = fontString(t, FONT, SIZE.line1, C.gold)
  t.text:SetPoint("LEFT", LIST.CHEVRON_W + LIST.CHEVRON_GAP, 0)
  t.back = fontString(parent, NARROW, SIZE.back, C.soft)
  t.back:SetPoint("LEFT", t, "RIGHT", LIST.BACK_GAP, 0)
  t:RegisterForDrag("LeftButton")
  t:SetScript("OnDragStart", function() dragStart(parent) end)
  t:SetScript("OnDragStop", function() dragStop(parent) end)
  t:SetScript("OnMouseDown", function() parent.moved = nil end)
  t:SetScript("OnClick", function()
    if not parent.moved then layers.Toggle() end
  end)
  t:SetScript("OnEnter", function() layers.Hover(true) end)
  t:SetScript("OnLeave", function() layers.Hover(false) end)
  layers.title = t
  return t
end

function layers.DrawTitle(v)
  local t = layers.title
  if setText(t.text, v.label) then
    t:SetWidth(LIST.CHEVRON_W + LIST.CHEVRON_GAP + t.text:GetUnboundedStringWidth() + LIST.TITLE_PAD)
  end
  setText(t.back, v.back or "")
end

function layers.Hover(hot)
  if hot ~= nil then layers.hot = hot end
  local on = layers.hot or layers.panel:IsShown()
  layers.title.chevron:SetShown(on)
  tint(layers.title.text, on and C.goldHot or C.gold)
end

function layers.Place()
  local p = layers.panel
  local left = box:GetScaledRect()
  p:ClearAllPoints()
  if left >= (LIST.W + GAP) * box:GetEffectiveScale() then
    p:SetPoint("TOPRIGHT", box, "TOPLEFT", -GAP, 0)
  else
    p:SetPoint("TOPLEFT", box, "TOPRIGHT", GAP, 0)
  end
end

function layers.Pick(r) if r.rec then LA.SwapTo(r.rec) end end

function layers.Row(i)
  local r = layers.rows[i]
  if r then return r end
  r = row(layers.panel.body, (i - 1) * LIST.ROW_H, LIST.ROW_H, "Button")
  solid(r, "HIGHLIGHT", C.hover):SetAllPoints()
  r.busy = solid(r, "BACKGROUND", C.busy)
  r.busy:SetAllPoints()
  local rule = solid(r, "ARTWORK", C.rule)
  rule:SetPoint("TOPLEFT"); rule:SetPoint("TOPRIGHT")
  hairs[#hairs + 1] = rule
  r.name = fontString(r, FONT, SIZE.layer, C.gold)
  r.name:SetPoint("TOPLEFT", ROW_INSET, -LIST.ROW_TOP)
  r.when = fontString(r, NARROW, SIZE.layerSub, C.soft)
  r.when:SetJustifyH("RIGHT")
  r.when:SetPoint("TOPRIGHT", -ROW_INSET, -LIST.WHEN_TOP)
  r.sub = fontString(r, NARROW, SIZE.layerSub, C.grey)
  r.sub:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -LIST.LINE_GAP)
  r:SetScript("OnClick", layers.Pick)
  layers.rows[i] = r
  thinEdges()
  return r
end

function layers.Draw(r, row)
  r.rec = row.rec
  setText(r.name, row.name)
  tint(r.name, row.here and C.soft or C.gold)
  setText(r.when, row.when)
  setText(r.sub, row.state and (row.hosts .. (row.ready and LIST.READY or LIST.WAIT) .. row.state .. "|r") or row.hosts)
  tint(r.sub, row.state and C.grey or C.dim)
  r.busy:SetShown(row.busy or false)
  local on = row.enabled or false
  if r.on ~= on then
    r.on = on
    r:SetEnabled(on)
  end
  r:Show()
end

function layers.Sync()
  if not layers.panel:IsShown() then return end
  local list = LA.Layers.List()
  for i, row in ipairs(list) do layers.Draw(layers.Row(i), row) end
  for i = #list + 1, #layers.rows do layers.rows[i]:Hide() end
  if layers.count ~= #list then
    layers.count = #list
    fitDrawer(layers.panel, layers.count * LIST.ROW_H)
  end
end

function layers.Toggle()
  local p = layers.panel
  if p:IsShown() then return p:Hide() end
  layers.Place()
  p:Show()
end

function layers.Shown()
  layers.Sync()
  layers.ticker = layers.ticker or C_Timer.NewTicker(LIST.TICK, layers.tick)
  layers.Hover()
  queueSync()
end

function layers.Hidden()
  layers.panel:Hide()
  if layers.ticker then
    layers.ticker:Cancel()
    layers.ticker = nil
  end
  layers.Hover()
  queueSync()
end

function layers.Build()
  local p = drawer(LIST.NAME, "Layers here", layers.Hidden)
  p:SetWidth(LIST.W)
  layoutDrawer(p, true)
  watchHover(p)
  p:SetScript("OnShow", layers.Shown)
  layers.panel, layers.rows, layers.count, layers.tick = p, {}, -1, LA.Guard("ui", layers.Sync)
end

local function buildNote()
  note = CreateFrame("Frame", nil, box)
  note:SetPoint("TOPLEFT", box.line2, "BOTTOMLEFT", 0, -NOTE_TOP)
  note:SetPoint("RIGHT", box, "RIGHT", -PAD, 0)
  note:SetHeight(1)
  note:Hide()
  local div = solid(note, "ARTWORK", C.btn)
  div:SetPoint("TOPLEFT"); div:SetPoint("TOPRIGHT")
  hairs[#hairs + 1] = div
  note.text = fontString(note, NARROW, SIZE.note, C.note)
  note.text:SetPoint("TOPLEFT", 0, -NOTE_TEXT_TOP)
  note.text:SetPoint("TOPRIGHT", 0, -NOTE_TEXT_TOP)
  note.text:SetWordWrap(true)
  note.text:SetMaxLines(NOTE_LINES)
  note.buttons = {}
end

local function buildBox()
  box = CreateFrame("Frame", "LayerAnarchyBox", root)
  box:SetSize(W, BASE_H)
  draggable(box)
  skin(box, C.bg, BORDER.neutral)

  local mini = glyphButton(box, function()
    closeDrawer()
    LA.SetSetting("minimized", true)
  end, icon(MINI_SIZE, ICON.minus))
  mini:SetPoint("TOPRIGHT", -CORNER_X, CORNER_Y)
  local sep = solid(box, "ARTWORK", BORDER.neutral)
  sep:SetSize(1, SEP_H)
  sep:SetPoint("RIGHT", mini, "LEFT", -SEP_GAP, 0)
  local cog = drawerButton("options", icon(COG_SIZE, ICON.cog))
  cog:SetPoint("RIGHT", sep, "LEFT", -SEP_GAP, 0)
  local bars = drawerButton("network", barsGlyph)
  bars:SetPoint("RIGHT", cog, "LEFT")
  revealed[1], revealed[2], revealed[3], dimmed[1] = bars, cog, sep, mini

  box.line1 = layers.Title(box)
  box.line2 = fontString(box, NARROW, SIZE.line2, TONE.idle)
  box.line2:SetPoint("TOPLEFT", box.line1, "BOTTOMLEFT", 0, -LINE_GAP)
  box.line2:SetPoint("RIGHT", box, "RIGHT", -PAD, 0)
  box.line2:SetHeight(LINE2_H)

  local help = button(box, HOST_W, ROW)
  help:SetPoint("BOTTOMLEFT", PAD, PAD)
  help:SetScript("OnClick", LA.ToggleHelp)

  local swap = button(box, ANCHORED_W, ROW)
  swap:SetPoint("TOPLEFT", help, "TOPRIGHT", GAP, 0)
  swap:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -PAD, PAD)
  swap:SetScript("OnClick", LA.SwapClick)

  box.help, box.swap, box.mini = help, swap, mini
  buildNote()
  for _, f in ipairs({ box, mini, cog, bars, help, swap, box.line1 }) do watchHover(f) end
  applyHover()
end

local function noteButton(i)
  local b = note.buttons[i]
  if b then return b end
  b = button(note, ANCHORED_W, ROW)
  b:SetScript("OnClick", function(self)
    if self.onClick then self.onClick() end
  end)
  tipped(b)
  watchHover(b)
  note.buttons[i] = b
  thinEdges()
  return b
end

local function shapeNotice(lines, count)
  local h, gap = NOTE_TEXT_TOP + lines * NOTE_TEXT_H, lines > 0 and NOTE_GAP or 0
  note.text:SetShown(lines > 0)
  note.text:SetHeight(math.max(lines, 1) * NOTE_TEXT_H)
  for i = 1, count do
    local b = noteButton(i)
    h = h + gap
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", 0, -h)
    b:SetPoint("TOPRIGHT", 0, -h)
    b:Show()
    h, gap = h + ROW, GAP
  end
  for i = count + 1, #note.buttons do note.buttons[i]:Hide() end
  local shown = lines > 0 or count > 0
  note:SetHeight(h)
  note:SetShown(shown)
  box:SetHeight(BASE_H + (shown and h + NOTE_TOP or 0))
  if open then placeDrawer(open) end
end

local function drawNotice(n)
  local text, list = n and n.text, n and n.buttons
  if text == "" then text = nil end
  local count, lines = list and #list or 0, 0
  if text then
    setText(note.text, text)
    tint(note.text, TONE[n.tone])
    lines = note.text:GetUnboundedStringWidth() > W - 2 * PAD and NOTE_LINES or 1
  end
  local shape = lines + (NOTE_LINES + 1) * count
  if shape ~= note.shape then
    note.shape = shape
    shapeNotice(lines, count)
  end
  for i = 1, count do
    local b = note.buttons[i]
    b.onClick, b.tip = list[i].onClick, list[i].tip
    setText(b.label, list[i].text)
    setEdge(b, NOTE_EDGE[n.tone])
  end
end

-- the box and the minimized bar carry the same Swap button
local function drawSwap(swap, v)
  local changed = setText(swap.label, v.swapText)
  setEdge(swap, v.swapWarn and BORDER.fail or C.btnEdge)
  local on = v.swapEnabled
  if swap.on ~= on then
    swap.on = on
    swap:SetEnabled(on)
    tint(swap.label, on and C.text or C.dim)
  end
  return changed
end

local function drawBox(v)
  layers.DrawTitle(v)
  setText(box.line2, v.status)
  tint(box.line2, TONE[v.tone])
  setEdge(box, BORDER[v.border])
  setText(box.help.label, v.help and "Host: On" or "Host: Off")
  tint(box.help.label, v.help and C.bright or C.text)
  drawSwap(box.swap, v)
  drawNotice(v.notice)
end

local function buildHud()
  hud = CreateFrame("Button", nil, root)
  hud:SetSize(HUD_MIN_W, HUD_H)
  draggable(hud)
  hud:SetScript("OnMouseDown", function(self) self.moved = nil end)
  hud:SetScript("OnClick", function(self)
    if not self.moved then LA.SetSetting("minimized", false) end
  end)
  skin(hud, C.hudBg, BORDER.neutral)
  hud.glyph = glyph(hud, HUD_GLYPH, ICON.layers, GLYPH.neutral)
  hud.glyph:SetPoint("LEFT", HUD_GLYPH_X, 0)
  hud.t1 = fontString(hud, FONT, SIZE.hud, C.white)
  hud.t1:SetPoint("LEFT", HUD_TEXT_X, 0)
  hud.t2 = fontString(hud, NARROW, SIZE.hud, TONE.idle)
  hud.t2:SetPoint("LEFT", hud.t1, "RIGHT", 0, 0)
  local swap = button(hud, HUD_SWAP.W, HUD_SWAP.H)
  swap:SetPoint("RIGHT", -HUD_SWAP.INSET, 0)
  swap:SetScript("OnClick", LA.SwapClick)
  hud.swap = swap
  for _, f in ipairs({ hud, swap }) do watchHover(f) end
end

local function fitHud()
  local swap = hud.swap
  local sw = math.max(HUD_SWAP.W, math.ceil(swap.label:GetUnboundedStringWidth()) + 2 * BUTTON_INSET + HUD_SWAP.PAD)
  swap:SetWidth(sw)
  local w = HUD_TEXT_X + hud.t1:GetUnboundedStringWidth() + hud.t2:GetUnboundedStringWidth()
    + HUD_PAD_R + sw + HUD_SWAP.INSET
  hud:SetWidth(math.max(HUD_MIN_W, math.ceil(w / HUD_WIDTH_STEP) * HUD_WIDTH_STEP))
end

local function drawHud(v)
  local a = setText(hud.t1, v.label)
  local b = setText(hud.t2, v.status and HUD_SEP .. v.status or "")
  local c = drawSwap(hud.swap, v)
  if a or b or c then fitHud() end
  tint(hud.t2, TONE[v.tone])
  setEdge(hud, BORDER[v.border])
  paint(hud.glyph, GLYPH[v.border])
end

function pad.Leave()
  pad.release = nil
  if not pad.listed then return end
  pad.listed = false
  if InputUtil.IsGamepadUIEnabled() then
    GamepadMode.FrameControlsManager:FrameHidden(root)
    SmartNavigation:RemovePanelInfo(root)
  end
  pad.focused = false
  applyHover()
end

function pad.Prepare()
  if pad.prepared then return end
  pad.prepared = true
  local function stay(sl, dir)
    return LA.Guard("pad", function()
      nudge(sl, dir)
      return true
    end)
  end
  for _, sl in ipairs(sliders) do
    SmartNavigation_MarkFrameIgnored(sl)
    SmartNavigation_AddJumpNavigationOverride(sl.row, SMART_NAV_INPUT_DIRECTION.LEFT, stay(sl, -1))
    SmartNavigation_AddJumpNavigationOverride(sl.row, SMART_NAV_INPUT_DIRECTION.RIGHT, stay(sl, 1))
  end
end

function pad.Sync()
  if not pad.listed then return end
  if pad.release or not (current and GamepadMode.FrameControlsManager.isUIFocused and InputUtil.IsGamepadUIEnabled()) then
    pad.Leave()
  end
end

function pad.Cursor()
  if not ConsolePort then return end
  local first = note.buttons[1]
  local want = open ~= nil or layers.panel:IsShown() or (first ~= nil and first:IsVisible())
  if want == pad.cursor then return end
  -- starts unknown: ConsolePort saves its cursor frames, so the first pass clears one left by a reload
  pad.cursor = want
  if want then ConsolePort:AddInterfaceCursorFrame(box) else ConsolePort:RemoveInterfaceCursorFrame(box) end
end

function pad.Focus()
  pad.focused = true
  queueSync()
end

function pad.Unfocus()
  pad.focused = false
  queueSync()
end

function pad.Close()
  if open then
    closeDrawer()
  elseif layers.panel:IsShown() then
    layers.panel:Hide()
  else
    pad.release = true
    queueSync()
  end
  return true
end

function pad.OnRestriction(_, kind, state)
  if kind == Enum.AddOnRestrictionType.Combat and state == Enum.AddOnRestrictionState.Activating then pad.Leave() end
end

function pad.Print()
  local manager = GamepadMode.FrameControlsManager
  LA.Print(string.format("pad: gamepad UI %s · listed %s · focused %s · UI focus %s · windows %d · combat %s · ConsolePort %s",
    tostring(InputUtil.IsGamepadUIEnabled()), tostring(pad.listed), tostring(pad.focused), tostring(manager.isUIFocused),
    manager:GetShownFrameCount(), tostring(LA.CombatLocked()), tostring(pad.cursor)))
end

local function buildRoot()
  root = CreateFrame("Frame", nil, UIParent)
  root:SetAllPoints()
  root.FocusGamepad = LA.Guard("pad", pad.Focus)
  root.UnfocusGamepad = LA.Guard("pad", pad.Unfocus)
  root.SmartNavigationCloseHandler = LA.Guard("pad", pad.Close)
  driver = CreateFrame("Frame")
  driver:Hide()
  driver:SetScript("OnUpdate", function(self)
    self:Hide()
    applyHover()
    LA.Try("pad", pad.Sync)
    LA.Try("pad", pad.Cursor)
  end)
end

function UI.Refresh()
  if not box then return end
  if LA.Setting("scale") ~= placed.s or LA.Setting("point") ~= placed.pt then place() end
  local was = current
  current = not LA.Setting("hidden") and (LA.Setting("minimized") and hud or box) or nil
  if current then
    local v = LA.View()
    if current == hud then drawHud(v) else drawBox(v) end
  end
  box:SetShown(current == box)
  hud:SetShown(current == hud)
  if open then open.sync() end
  layers.Sync()
  LA.MapButton.Sync()
  -- swapping between box and hud changes which frame the cursor is over, and a frame
  -- hidden under the cursor fires no OnLeave, so the alpha is re-asserted rather than latching
  applyHover()
  if pad.listed or ConsolePort or current ~= was then queueSync() end
end

-- listed only on request: a listed window takes the controller whenever another window closes
function UI.Focus()
  if pad.listed then return pad.Leave() end
  if not current or LA.CombatLocked() or not InputUtil.IsGamepadUIEnabled() then return end
  pad.Prepare()
  pad.listed = true
  -- as a popup it survives the game's HUD edit mode, which hides the other listed windows
  GamepadMode.FrameControlsManager:FrameShown(root, true)
  queueSync()
end

function UI.SendKey()
  if not InputUtil.IsGamepadUIEnabled() then return "Enter" end
  local atlas = InputIconTextureSetUtility.GetNormalActiveInputIconButtonTexture(GAMEPAD_FACE_BOTTOM)
  return CreateAtlasMarkup(atlas, PAD_ICON, PAD_ICON)
end

function UI.Init()
  buildRoot()
  buildBox()
  buildHud()
  buildOptions()
  buildNetwork()
  layers.Build()
  LA.On("UI_SCALE_CHANGED", place)
  LA.On("DISPLAY_SIZE_CHANGED", place)
  LA.On("PLAYER_REGEN_DISABLED", pad.Leave)
  LA.On("ADDON_RESTRICTION_STATE_CHANGED", pad.OnRestriction)
  LA.On("INPUT_DEVICE_INTERFACE_TRANSITION", LA.Refresh)
  EventRegistry:RegisterCallback("Gamepad.RefreshFrameFocus", queueSync, pad)
  LA.Command("diag pad", pad.Print)
  place()
  UI.Refresh()
end
