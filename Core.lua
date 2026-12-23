local ADDON, ns = ...
local L = ns.L

ns.VERSION = "1.6.9"
ns.NAME = "|cff5be37dVertiCrop|r" -- the green of the icon and of the TOC title
local PREFIX = ns.NAME .. ": "
local floor, max, min = math.floor, math.max, math.min

------------------------------------------------------------------------
-- formats and platform safe zones
------------------------------------------------------------------------
ns.ASPECTS = {
  { id = "9x16", w = 9, h = 16, short = "9:16", label = "aspect9x16" },
  { id = "4x5",  w = 4, h = 5,  short = "4:5",  label = "aspect4x5" },
  { id = "1x1",  w = 1, h = 1,  short = "1:1",  label = "aspect1x1" },
  -- for ultrawide screens (21:9, 32:9): the part a normal 16:9 video keeps
  { id = "16x9", w = 16, h = 9, short = "16:9", label = "aspect16x9" },
}

-- Share of the 9:16 frame each app covers (top bar, captions + buttons, side buttons).
-- Rounded from measured 1080x1920 layouts; the apps change them, so they are a guide only.
ns.PLATFORMS = {
  { id = "all" },
  { id = "shorts", name = "YouTube Shorts",  short = "Shorts", top = 0.125, bottom = 0.20,  left = 0.055, right = 0.185 },
  { id = "tiktok", name = "TikTok",          short = "TikTok", top = 0.115, bottom = 0.25,  left = 0.055, right = 0.13 },
  { id = "reels",  name = "Instagram Reels", short = "Reels",  top = 0.135, bottom = 0.205, left = 0.045, right = 0.165 },
}
do -- "all" = the largest margin of every side
  local all = ns.PLATFORMS[1]
  for _, side in ipairs({ "top", "bottom", "left", "right" }) do
    all[side] = 0
    for i = 2, #ns.PLATFORMS do all[side] = max(all[side], ns.PLATFORMS[i][side]) end
  end
end

-- The side buttons (like, comment, share, sound) sit in the lower part of the right edge:
-- their column starts this share of the frame height below the top.
ns.BUTTONS_TOP = 0.33

-- Safe box = the red margins plus a reserve for what moves: long captions push the text up,
-- automatic subtitles, and tall phones (19.5:9, 20:9) that fill the screen and cut up to 9 %
-- of a 9:16 video on each side (1 - (9/19.5) / (9/16) = 18 % in total).
ns.RESERVE = { top = 0.04, bottom = 0.09, right = 0.05, side = 0.09 }

ns.DEFAULTS = {
  enabled = false, rec = false, aspect = "9x16", platform = "all",
  zones = true, box = true, grid = true, labels = true, alpha = 60,
  -- self combat text: moved or not, start point as share of the game window
  ctMove = false, ctX = 0, ctY = 0.5,
}

local function Find(list, id)
  for _, e in ipairs(list) do if e.id == id then return e end end
  return list[1]
end
function ns.Aspect(id) return Find(ns.ASPECTS, id) end
function ns.Platform(id) return Find(ns.PLATFORMS, id) end

------------------------------------------------------------------------
-- geometry (pure functions, tested headless)
------------------------------------------------------------------------
-- largest aw:ah box inside W x H, centered: x, y (bottom-left), w, h
function ns.Fit(W, H, aw, ah)
  local w, h
  if W * ah >= H * aw then h = H; w = H * aw / ah else w = W; h = W * ah / aw end
  return (W - w) / 2, (H - h) / 2, w, h
end

-- Everything the overlay draws, as rectangles in UIParent units from the bottom-left corner.
-- px = one screen pixel in UIParent units (lines stay 1-2 pixels thick at any UI scale).
-- With the screen size in pixels the frame is the OBS crop to the pixel (same numbers as
-- ns.CropPixels), so no part of the border or the darkening can reach into the video.
function ns.Layout(W, H, d, px, physW, physH)
  px = px or 1
  local a = ns.Aspect(d.aspect)
  local x, y, w, h = ns.Fit(W, H, a.w, a.h)
  local cw, ch, cl, _, _, cb = ns.CropPixels(d, physW, physH)
  if cw then
    local pxW, pxH = W / physW, H / physH
    x, y, w, h = cl * pxW, cb * pxH, cw * pxW, ch * pxH
  end
  -- a line on whole screen pixels, so it is sharp and never half a pixel wide
  local function Snap(v) return floor(v / px + 0.5) * px end
  local rects = {}
  local function add(name, kind, rx, ry, rw, rh)
    if rw > 0 and rh > 0 then
      rects[#rects + 1] = { name = name, kind = kind, x = rx, y = ry, w = rw, h = rh }
    end
  end

  -- darkened screen outside the frame
  add("maskL", "mask", 0, 0, x, H)
  add("maskR", "mask", x + w, 0, W - x - w, H)
  add("maskT", "mask", x, y + h, w, H - y - h)
  add("maskB", "mask", x, 0, w, y)

  -- the border sits just outside the frame, so the crop cuts it away
  local t = 2 * px
  if x >= t then
    add("borderL", "border", x - t, y, t, h)
    add("borderR", "border", x + w, y, t, h)
  end
  if y >= t then
    add("borderT", "border", x, y + h, w, t)
    add("borderB", "border", x, y - t, w, t)
  end

  -- inside the frame: nothing in recording mode
  if not d.rec then
    local p = ns.Platform(d.platform)
    if d.zones and a.id == "9x16" then
      local zt, zb = p.top * h, p.bottom * h
      add("zoneT", "zone", x, y + h - zt, w, zt)
      add("zoneB", "zone", x, y, w, zb)
      add("zoneR", "zone", x + w - p.right * w, y + zb, p.right * w, h * (1 - ns.BUTTONS_TOP) - zb)
      add("zoneL", "zone", x, y + zb, p.left * w, h - zt - zb)
      -- a solid inner edge: the light fill alone fades on dark ground and turns purple on snow
      local et, eb = Snap(y + h - zt), Snap(y + zb)
      local er, el, ebt = Snap(x + w - p.right * w), Snap(x + p.left * w), Snap(y + h * (1 - ns.BUTTONS_TOP))
      add("edgeT", "edge", x, et, w, px)
      add("edgeB", "edge", x, eb - px, w, px)
      add("edgeR", "edge", er, eb, px, ebt - eb)
      add("edgeRT", "edge", er, ebt - px, x + w - er, px)
      add("edgeL", "edge", el - px, eb, px, et - eb)
    end
    if d.box and a.id == "9x16" then
      -- a step on the right: beside the button column the box keeps clear of the buttons,
      -- above the column only the side crop of tall phones is cut
      local R = ns.RESERVE
      local bl = max(p.left, R.side) * w
      local brLow, brTop = max(p.right + R.right, R.side) * w, R.side * w
      local bt, bb = (p.top + R.top) * h, (p.bottom + R.bottom) * h
      local stepY = Snap(y + h * (1 - ns.BUTTONS_TOP)) -- the same pixel row as the red edge
      local top, t2 = y + h - bt, 2 * px
      add("boxL", "box", x + bl, y + bb, t2, top - y - bb)
      add("boxB", "box", x + bl, y + bb, w - bl - brLow, t2)
      add("boxT", "box", x + bl, top - t2, w - bl - brTop, t2)
      -- the step line lies just above the button column, never on it
      add("boxR", "box", x + w - brLow - t2, y + bb, t2, stepY + t2 - y - bb)
      add("boxS", "box", x + w - brLow - t2, stepY, brLow - brTop + t2, t2)
      add("boxRT", "box", x + w - brTop - t2, stepY, t2, top - stepY)
    end
    if d.grid then
      -- on whole pixels: a line between two pixel rows smears into a grey double line
      add("gridV1", "grid", Snap(x + w / 3), y, px, h)
      add("gridV2", "grid", Snap(x + w * 2 / 3), y, px, h)
      add("gridH1", "grid", x, Snap(y + h / 3), w, px)
      add("gridH2", "grid", x, Snap(y + h * 2 / 3), w, px)
      local len = min(w, h) * 0.08
      add("crossV", "grid", Snap(x + w / 2) - px, y + h / 2 - len / 2, 2 * px, len)
      add("crossH", "grid", x + w / 2 - len / 2, Snap(y + h / 2) - px, len, 2 * px)
    end
  end
  -- a dark shadow one pixel down-right of every yellow and white line: readable on snow too
  local n = #rects
  for i = 1, n do
    local r = rects[i]
    if r.kind == "box" or r.kind == "grid" then
      -- the grid is faint on purpose: its shadow is lighter, else the lines read as black
      add("s_" .. r.name, r.kind == "grid" and "shadowGrid" or "shadow", r.x + px, r.y - px, r.w, r.h)
    end
  end
  return rects, { x = x, y = y, w = w, h = h, aspect = a }
end

local function Even(v) return floor(v / 2 + 0.5) * 2 end

-- Crop in screen pixels for OBS: width, height, left, right, top, bottom.
-- Width and height are even: video encoders need even sizes.
function ns.CropPixels(d, physW, physH)
  if not physW or not physH or physW <= 0 or physH <= 0 then return nil end
  local a = ns.Aspect(d.aspect)
  -- even limits: a window with an odd size (windowed mode) must not give an odd crop
  local maxW, maxH = physW - physW % 2, physH - physH % 2
  local w, h
  if physW * a.h >= physH * a.w then
    h = maxH
    w = min(Even(h * a.w / a.h), maxW)
  else
    w = maxW
    h = min(Even(w * a.h / a.w), maxH)
  end
  local left, top = floor((physW - w) / 2), floor((physH - h) / 2)
  return w, h, left, physW - w - left, top, physH - h - top
end

function ns.PhysicalSize()
  if GetPhysicalScreenSize then
    local w, h = GetPhysicalScreenSize()
    if w and h and w > 0 and h > 0 then return w, h end
  end
end

function ns.CropText()
  local w, h, left, right, top, bottom = ns.CropPixels(ns.db, ns.PhysicalSize())
  if not w then return L.cropUnknown end
  local text = L.cropInfo:format(w, h, left, right)
  -- a screen narrower than the format (16:9 on 16:10) or an odd window height: cut there too
  if top + bottom > 0 then text = text .. "\n" .. L.cropTB:format(top, bottom) end
  return text
end

-- the size a clip of each format is posted in (16:9: at least this size, see CropStretch)
ns.OUTPUT = { ["9x16"] = { 1080, 1920 }, ["4x5"] = { 1080, 1350 }, ["1x1"] = { 1080, 1080 },
  ["16x9"] = { 1920, 1080 } }

-- how much the crop is scaled up to the posted size (2.5 on a 1366x768 laptop in 9:16)
function ns.CropStretch(d, physW, physH)
  local w, h = ns.CropPixels(d, physW, physH)
  if not w then return nil end
  local id = ns.Aspect(d.aspect).id
  -- a normal video has no 1080p limit: a 2560x1440 crop is posted as it is, not shrunk
  if id == "16x9" and h >= 1080 then return 1, w, h end
  local out = ns.OUTPUT[id]
  return out[2] / h, out[1], out[2]
end

-- percentages for video editors and the scale to the posted size; plus a line when the clip
-- will look soft. nil when the screen size is unknown
local SOFT = 2 -- from this stretch on a clip looks soft on a phone
-- a margin in percent, rounded up to 0.1 %: the editor crop never takes in more than the OBS crop
-- (the frame border sits right outside it)
local function Pct(v, total)
  return math.ceil(v / total * 1000 - 1e-6) / 10 + 0 -- + 0: no "-0.0" for a 0 px margin
end
ns.Pct = Pct
-- shown numbers take the decimal comma where the language writes one (tipBox already says
-- "19,5:9" there); the copy line keeps points (plain = true): it is pasted into other programs
-- (Mexico uses the Spanish texts, but writes a point)
local COMMA = { deDE = true, esES = not (GetLocale and GetLocale() == "esMX"), frFR = true, ruRU = true,
  ptBR = true }
local function Shown(text, plain)
  if plain or not COMMA[ns.lang] or not text then return text end
  return (text:gsub("(%d)%.(%d)", "%1,%2"))
end
function ns.CropEditorText(plain)
  local physW, physH = ns.PhysicalSize()
  local w, h, left, right, top, bottom = ns.CropPixels(ns.db, physW, physH)
  if not w then return nil end
  local parts = {}
  local pl, pr, pt, pb = Pct(left, physW), Pct(right, physW), Pct(top, physH), Pct(bottom, physH)
  if left + right > 0 then parts[#parts + 1] = L.cropPctLR:format(pl, pr) end
  if top + bottom > 0 then parts[#parts + 1] = L.cropPctTB:format(pt, pb) end
  if #parts == 0 then parts[1] = L.cropPctLR:format(0, 0) end
  local stretch, ow, oh = ns.CropStretch(ns.db, physW, physH)
  -- rounded up to 0.01, like the percentages: ×1.33 on 1440p would leave black edges (1915 px)
  local scale = math.ceil(stretch * 100 - 1e-6) / 100
  -- the rounded percentages keep a little less than the pixel crop: on some sizes (2560x1080,
  -- 2560x1600) that alone left a black edge of up to 5 px. More than 2.5 px in all: scale up to
  -- cover it; never for an exact 1.00, which would resample a pixel-exact crop
  local keptW, keptH = physW * (1 - (pl + pr) / 100), physH * (1 - (pt + pb) / 100)
  if scale ~= 1 and max(ow - keptW * scale, oh - keptH * scale) > 2.5 then
    scale = math.ceil(max(ow / keptW, oh / keptH) * 100 - 1e-6) / 100
  end
  local text = Shown(L.cropEditor:format(table.concat(parts, "; "), scale, ow, oh), plain)
  if stretch >= SOFT then return text, Shown(L.cropSoft:format(stretch), plain) end
  return text
end

------------------------------------------------------------------------
-- overlay
------------------------------------------------------------------------
local overlay = CreateFrame("Frame", "VertiCropOverlay", UIParent)
overlay:SetAllPoints(UIParent)
overlay:SetFrameStrata("DIALOG")
overlay:Hide()

-- The game's own options window lies below our DIALOG strata: the darkening and the lines would
-- cover it. While it is open the overlay is see-through, unless our settings window is open too
-- (then the player looks at the overlay). Only read, a few times a second, on our own frame:
-- nothing is hooked or written on Blizzard's window.
function ns.GameOptionsShown()
  return (SettingsPanel and SettingsPanel:IsShown()) or (InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown())
    or false
end
function ns.StepAside()
  overlay:SetAlpha(ns.GameOptionsShown() and not (ns.OptionsShown and ns.OptionsShown()) and 0 or 1)
end
local sinceAside = 0
overlay:SetScript("OnUpdate", function(_, elapsed)
  sinceAside = sinceAside + (elapsed or 0)
  if sinceAside >= 0.1 then
    sinceAside = 0
    ns.StepAside()
  end
end)

local LAYERS = { mask = "BACKGROUND", zone = "BORDER", shadow = "BORDER", shadowGrid = "BORDER", edge = "ARTWORK",
  grid = "ARTWORK", box = "ARTWORK", border = "OVERLAY" }
local SUBLEVELS = { shadow = 7, shadowGrid = 7 } -- above the red fill, below the lines
local COLORS = {
  zone = { 0.95, 0.15, 0.15, 0.28 },
  edge = { 0.95, 0.2, 0.2, 0.85 },
  shadow = { 0, 0, 0, 0.55 },
  shadowGrid = { 0, 0, 0, 0.25 },
  grid = { 1, 1, 1, 0.35 },
  box = { 1, 0.82, 0.1, 0.9 },
  border = { 0.31, 0.76, 0.97, 0.95 },
}
local pool, labels = {}, {}

-- labels a bit larger than the game's small font; their offsets count in this frame's scale
local LABEL_SCALE = 1.25
local labelLayer = CreateFrame("Frame", nil, overlay)
labelLayer:SetAllPoints(overlay)
labelLayer:SetScale(LABEL_SCALE)

local function Color(tex, r, g, b, a)
  if tex.SetColorTexture then tex:SetColorTexture(r, g, b, a) else tex:SetTexture(r, g, b, a) end
end

local function Texture(name, kind)
  local t = pool[name]
  if not t then
    t = overlay:CreateTexture(nil, LAYERS[kind])
    if SUBLEVELS[kind] and t.SetDrawLayer then t:SetDrawLayer(LAYERS[kind], SUBLEVELS[kind]) end
    pool[name] = t
  end
  return t
end

-- the game's "...Outline" font objects keep the whole font family (Latin, Cyrillic, Korean,
-- Chinese); a single font file set by hand would turn other alphabets into boxes
local function Label(name)
  local fs = labels[name]
  if not fs then
    fs = labelLayer:CreateFontString(nil, "OVERLAY")
    fs:SetFontObject(_G.GameFontHighlightSmallOutline or _G.GameFontHighlightSmall)
    labels[name] = fs
  end
  return fs
end

local function PlaceLabel(name, text, rect, wrap)
  local fs = Label(name)
  fs:ClearAllPoints()
  fs:SetPoint("CENTER", UIParent, "BOTTOMLEFT", (rect.x + rect.w / 2) / LABEL_SCALE,
    (rect.y + rect.h / 2) / LABEL_SCALE)
  fs:SetWidth(wrap and rect.w / LABEL_SCALE or 0)
  fs:SetText(text)
  fs:Show()
end

-- Recording mode with a (nearly) black outside hides the chat with the line that says how to end
-- it: the same line stands beside the frame for a while, outside the crop.
local HINT_ALPHA, HINT_SECONDS = 85, 10
local hintLeft = 0
local hint = CreateFrame("Frame")
hint:Hide()
hint:SetScript("OnUpdate", function(self, elapsed)
  hintLeft = hintLeft - (elapsed or 0)
  if hintLeft <= 0 then
    self:Hide()
    if labels.recHint then labels.recHint:Hide() end
  end
end)
ns.hint = hint
function ns.StartHint()
  hintLeft = HINT_SECONDS
  hint:Show()
end

-- UIParent's full height in its own units. On a Mac with a notch ("Shift UI") UIParent is lower
-- than the window, the physical size is not: the full height comes from the scale (the screen is
-- 768 units high at scale 1). Only for a plausible notch; any other mismatch keeps UIParent's.
function ns.FullHeight(H, physH)
  local scale = UIParent:GetEffectiveScale()
  if not physH or not scale or scale <= 0 then return H end
  if (UIParent:GetBottom() or 0) >= 1 then return H end -- an addon raised it: not a notch
  local full = 768 / scale
  if full > H * 1.005 and full < H * 1.1 then return full end
  return H
end

function ns.Render()
  local d = ns.db
  if not d then return end
  if not d.enabled then
    overlay:Hide()
    if ns.RefreshOptions then ns.RefreshOptions() end
    return
  end
  overlay:Show()
  ns.StepAside()

  local physW, physH = ns.PhysicalSize()
  local W, H = UIParent:GetWidth(), ns.FullHeight(UIParent:GetHeight(), physH)
  local rects, crop = ns.Layout(W, H, d, physH and H / physH or 1, physW, physH)
  local used, byName = {}, {}
  for _, r in ipairs(rects) do
    local t = Texture(r.name, r.kind)
    if r.kind == "mask" then
      Color(t, 0, 0, 0, d.alpha / 100)
    else
      local c = COLORS[r.kind]
      Color(t, c[1], c[2], c[3], c[4])
    end
    t:ClearAllPoints()
    t:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", r.x, r.y)
    t:SetSize(r.w, r.h)
    t:Show()
    used[r.name], byName[r.name] = true, r
  end
  for name, t in pairs(pool) do if not used[name] then t:Hide() end end

  for _, fs in pairs(labels) do fs:Hide() end
  if d.labels and not d.rec then
    if byName.zoneT then PlaceLabel("zoneT", L.zoneTop, byName.zoneT) end
    if byName.zoneB then PlaceLabel("zoneB", L.zoneBottom, byName.zoneB) end
    if byName.zoneR then PlaceLabel("zoneR", L.zoneRight, byName.zoneR, true) end
    if byName.boxT then
      local b = byName.boxT
      -- above the top line, in the reserve strip: inside the box is the player's space
      PlaceLabel("box", L.zoneBox, { x = b.x, y = b.y + b.h + 1, w = b.w, h = 14 })
    end
    -- frame size beside the frame, outside the crop
    if crop.x >= 110 then
      local w, h = ns.CropPixels(d, ns.PhysicalSize())
      local fs = Label("info")
      fs:ClearAllPoints()
      fs:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", (crop.x - 10) / LABEL_SCALE,
        (crop.y + crop.h - 10) / LABEL_SCALE)
      fs:SetWidth(0)
      fs:SetText(w and ("%s\n%d × %d"):format(crop.aspect.short, w, h) or crop.aspect.short)
      fs:Show()
    end
  end
  if d.rec and hint:IsShown() and d.alpha >= HINT_ALPHA and crop.x >= 110 then
    local w = min(crop.x - 20, 320)
    PlaceLabel("recHint", ns.RecEnd(), { x = crop.x - 10 - w, y = crop.y + crop.h - 90, w = w, h = 60 }, true)
  end
  if ns.RefreshOptions then ns.RefreshOptions() end
end

------------------------------------------------------------------------
-- settings
------------------------------------------------------------------------
local function Validate(d)
  for k, v in pairs(ns.DEFAULTS) do
    if type(d[k]) ~= type(v) then d[k] = v end
  end
  d.alpha = max(0, min(100, floor(d.alpha + 0.5)))
  d.ctX = max(-0.5, min(0.5, d.ctX))
  d.ctY = max(0, min(1, d.ctY))
  d.aspect = ns.Aspect(d.aspect).id
  d.platform = ns.Platform(d.platform).id
  return d
end
ns.Validate = Validate

-- the three states of the overlay as one choice: off, layout (frame and zones), recording
-- a hidden overlay is "off", whatever rec says
function ns.Mode()
  local d = ns.db
  if not d.enabled then return "off" end
  return d.rec and "rec" or "layout"
end

-- a setting changed from the window or by /vcrop <format|platform> shows the layout view, so you
-- see what it did: never recording mode (the window and the zones would end up in the clip)
local turnedOn
function ns.LayoutView()
  if not ns.db.enabled then turnedOn = true end
  ns.db.enabled, ns.db.rec = true, false
end

function ns.Set(key, value)
  -- shown before? (LayoutView may already have switched it on for this change)
  local wasOn = ns.db.enabled and not turnedOn
  local wasRec = ns.db.enabled and ns.db.rec
  turnedOn = nil
  if key == "ctMove" and ns.SetCombatTextMove then
    ns.SetCombatTextMove(value)
  else
    ns.db[key] = value
  end
  -- recording mode is only useful with the overlay shown (the checkbox, the key, /vcrop rec)
  if key == "rec" and value then ns.db.enabled = true end
  -- entering recording mode by any path (also /vcrop with rec still set): the settings window
  -- (it reaches into 1:1 and 16:9) and the combat text box must not end up in the recording
  local recNow = ns.db.enabled and ns.db.rec
  if recNow and (key == "rec" or key == "enabled") and ns.OptionsShown and ns.OptionsShown() then
    ns.ToggleOptions(false)
  end
  if (recNow or (key == "enabled" and not value)) and ns.ToggleTextMover and ns.TextMoverShown
    and ns.TextMoverShown() then
    ns.ToggleTextMover(false)
  end
  Validate(ns.db)
  if recNow and not wasRec then ns.StartHint() end
  ns.Render()
  -- the window got another size since the crop values were last shown: say the new ones
  if ns.db.enabled and not wasOn then ns.CheckSize() end
  -- once per session: a low resolution makes soft clips, better to know before recording; on
  -- every path that shows the overlay (the overlay key, the recording key, /vcrop tiktok, ...)
  if ns.db.enabled and not wasOn and not ns.softSaid and not ns.quiet then
    local _, soft = ns.CropEditorText()
    if soft then
      ns.softSaid = true
      ns.Say(soft)
    end
  end
end

function ns.Reset()
  -- a running self-test ends first and gives the player's settings back, then they are reset
  if ns.SelfTestRunning and ns.SelfTestRunning() then ns.SelfTest(true) end
  -- the combat text box closes before the settings are wiped: closing it in the middle of a drag
  -- saves its place
  if ns.TextMoverShown and ns.TextMoverShown() then ns.ToggleTextMover(false) end
  -- the first-install message, the window position, the screen size of the last crop values and
  -- whether the overlay is shown are not settings: they stay
  -- a reset in recording mode stays in recording mode: no zones pop up in the running clip
  local seen, news, pos, size, enabled = ns.db.seen, ns.db.news, ns.db.pos, ns.db.size, ns.db.enabled
  local rec = enabled and ns.db.rec
  for k in pairs(ns.db) do ns.db[k] = nil end
  ns.db.seen, ns.db.news, ns.db.pos, ns.db.size, ns.db.enabled = seen, news, pos, size, enabled
  if rec then ns.db.rec = true end
  turnedOn = nil -- only ns.Set uses it; it must not carry over a reset
  Validate(ns.db)
  if ns.SetCombatTextMove then ns.SetCombatTextMove(false) end
  ns.Render()
end

-- ns.quiet: the self-test's steps switch things on and off, their chat lines would only confuse
local function Say(msg) if not ns.quiet then print(PREFIX .. msg) end end
ns.Say = Say

-- recording mode from the settings window: the window closes, so say how to end it, with the key
-- if one is bound (GetBindingText gives the game's own name of the key in the player's language)
-- the key bound to one of our bindings, readable ("Shift-R", "Ctrl-Mouse Button 4"), or nil.
-- GetBindingText can return raw names like "SHIFT-R": modifiers are written here, the key
-- itself takes the game's own name where it has one (KEY_BUTTON4, KEY_SPACE, KEY_NUMPAD1, ...)
local MODS = { SHIFT = "Shift", CTRL = "Ctrl", ALT = "Alt", META = "Cmd" }
function ns.KeyName(binding)
  local key = GetBindingKey and GetBindingKey(binding)
  if type(key) ~= "string" or key == "" then return end
  local out = {}
  local mod, rest = key:match("^(%a+)%-(.+)$")
  while mod and MODS[mod] do
    out[#out + 1] = MODS[mod]
    key = rest
    mod, rest = key:match("^(%a+)%-(.+)$")
  end
  local name = _G["KEY_" .. key]
  out[#out + 1] = (type(name) == "string" and name ~= "") and name or key
  return table.concat(out, "-")
end

-- last tooltip line: the bound key, or where to bind one
function ns.KeyLine(binding)
  local key = ns.KeyName(binding)
  return key and L.tipKey:format(key) or L.tipNoKey
end

-- between two sentences: Chinese full stops carry their own space
local SEP = (ns.lang == "zhCN" or ns.lang == "zhTW") and "" or " "
ns.SEP = SEP
-- how to end recording mode, with the key if one is bound
function ns.RecEnd()
  local key = ns.KeyName("VERTICROP_REC")
  return key and L.msgRecKey:format(key) or L.msgRecNoKey
end
function ns.SayRecHow() Say(L.msgRecOn .. SEP .. ns.RecEnd()) end

-- the game hides the whole UI in some full-screen windows (house editor, barber shop, Trading
-- Post) and with Alt+Z: say why nothing shows. The house editor keeps the chat on screen,
-- elsewhere the line is read afterwards
function ns.SayHidden()
  if not UIParent:IsVisible() then Say(L.msgHidden) end
end

-- the overlay off, recording mode ended: rec first, so no zones flash at the end of a clip
local function AllOff()
  ns.db.rec = false
  ns.Set("enabled", false)
end
local function ShowLayout()
  ns.LayoutView()
  ns.Set("enabled", true)
end

-- the player's own action during a self-test ends the test first (their settings come back, then
-- the action applies), like Reset; what a test step itself does is not ended (ns.inStep)
-- keepWindow: the action came from the settings window, which stays open
function ns.PlayerAction(keepWindow)
  if ns.SelfTestRunning and ns.SelfTestRunning() and not ns.inStep then ns.SelfTest(true, keepWindow) end
end

function VertiCrop_Toggle()
  -- what the player sees decides on or off: ending a self-test first puts back the state of
  -- before the test (see VertiCrop_OpenOptions)
  local want = not ns.db.enabled
  ns.PlayerAction()
  -- always the layout view: only the recording key (or /vcrop rec) starts recording mode
  if want then
    ShowLayout()
    Say(L.msgOn)
    ns.SayHidden()
  else
    AllOff()
    Say(L.msgOff)
  end
end

-- the recording key is "clean frame on / everything off": it never shows the zones, neither when
-- it starts (also with the overlay hidden) nor when it ends (the end of a clip, Save Replay)
function VertiCrop_ToggleRec()
  ns.PlayerAction()
  if ns.db.enabled and ns.db.rec then
    AllOff()
    Say(L.msgRecOff)
  else
    ns.Set("rec", true)
    Say(L.msgRecOn)
    ns.SayHidden()
  end
end

-- the key and /vcrop opt open and close the window, like the minimap menu
function VertiCrop_OpenOptions()
  -- what the player sees decides open or close: ending a self-test first puts back the window of
  -- before the test, a plain toggle would then flip that one
  local want = not (ns.OptionsShown and ns.OptionsShown())
  ns.PlayerAction() -- a self-test step would close the window the player just opened
  if ns.ToggleOptions then ns.ToggleOptions(want) end
  if want then ns.SayHidden() end
end

-- addon menu at the minimap: left click settings, right click overlay on/off
function VertiCrop_OnCompartmentClick(_, input)
  -- newer clients pass a table with the button name instead of the name
  local button = type(input) == "table" and input.buttonName or input
  if button == "RightButton" then
    VertiCrop_Toggle()
  else
    VertiCrop_OpenOptions()
  end
end

local function State(on)
  if on then return L.stateOn, 0.4, 1, 0.4 end
  return L.stateOff, 0.6, 0.6, 0.6
end

function VertiCrop_OnCompartmentEnter(_, button)
  GameTooltip:SetOwner(button or UIParent, "ANCHOR_LEFT")
  GameTooltip:SetText(ns.NAME .. " |cff8a93a6" .. ns.VERSION .. "|r")
  local text, r, g, b = State(ns.db and ns.db.enabled)
  GameTooltip:AddDoubleLine(L.optEnabled, text, 1, 1, 1, r, g, b)
  -- the mode the player sees, as in the window
  text, r, g, b = State(ns.db and ns.Mode() == "rec")
  GameTooltip:AddDoubleLine(L.optRec, text, 1, 1, 1, r, g, b)
  GameTooltip:AddDoubleLine(L.clickLeft, L.doOptions, 0.4, 0.8, 1, 1, 1, 1)
  GameTooltip:AddDoubleLine(L.clickRight, L.doToggle, 0.4, 0.8, 1, 1, 1, 1)
  GameTooltip:Show()
end

function VertiCrop_OnCompartmentLeave()
  GameTooltip:Hide()
end

BINDING_HEADER_VERTICROP = "VertiCrop"
-- the new key binding settings (Classic too) list the names under "AddOns" without the header:
-- the addon name goes into every name
BINDING_NAME_VERTICROP_TOGGLE = "VertiCrop: " .. L.bindToggle
BINDING_NAME_VERTICROP_REC = "VertiCrop: " .. L.bindRec
BINDING_NAME_VERTICROP_OPTIONS = "VertiCrop: " .. L.bindOptions

------------------------------------------------------------------------
-- slash commands
------------------------------------------------------------------------
SLASH_VERTICROP1 = "/vcrop"
SLASH_VERTICROP2 = "/verticrop"
SlashCmdList.VERTICROP = function(msg)
  -- the command and one word after it; the full-width colon of Chinese keyboards counts too
  local cmd, arg = (msg or ""):lower():gsub("\239\188\154", ":"):match("^%s*(%S*)%s*(%S*)")
  if cmd == "" or cmd == "toggle" then
    VertiCrop_Toggle()
  -- fixed states next to the toggles: for macros, and for what the window calls Off and Layout
  elseif cmd == "on" or cmd == "layout" then
    ns.PlayerAction()
    ShowLayout()
    Say(L.msgOn)
    ns.SayHidden()
  elseif cmd == "off" then
    ns.PlayerAction()
    AllOff()
    Say(L.msgOff)
  elseif cmd == "rec" and arg == "" then
    VertiCrop_ToggleRec()
  elseif cmd == "rec" and (arg == "on" or arg == "off") then
    ns.PlayerAction()
    if (ns.Mode() == "rec") ~= (arg == "on") then
      VertiCrop_ToggleRec()
    else -- nothing to do: a layout on screen stays
      Say(L.keyRow:format(L.optRec, arg == "on" and L.stateOn or L.stateOff))
    end
  elseif cmd == "opt" or cmd == "options" or cmd == "config" then
    VertiCrop_OpenOptions()
  elseif cmd == "px" then
    ns.PlayerAction() -- the values of the player's format, not of a self-test step
    ns.CheckSize(true)
    Say(ns.CropText())
    local editor, soft = ns.CropEditorText()
    if editor then Say(editor) end
    if soft then Say(soft) end
  elseif cmd == "selftest" and (arg == "" or arg == "stop") then
    if ns.SelfTest then ns.SelfTest(arg == "stop") end
  elseif cmd == "reset" then
    ns.Reset()
    Say(L.msgReset)
  else
    -- /vcrop shorts, tiktok, reels, all: the platform, in 9:16 (zones exist only there)
    for _, p in ipairs(ns.PLATFORMS) do
      if cmd == p.id then
        ns.PlayerAction()
        ns.LayoutView()
        ns.db.aspect = "9x16"
        ns.Set("platform", p.id)
        Say(L.msgPlatform:format(p.name or L.platAll))
        ns.SayHidden()
        return
      end
    end
    for _, a in ipairs(ns.ASPECTS) do
      if cmd == a.short or cmd == a.id then
        ns.PlayerAction()
        ns.LayoutView()
        ns.Set("aspect", a.id)
        Say(L.msgFormat:format(a.short))
        ns.SayHidden()
        return
      end
    end
    Say(L.help)
  end
end

------------------------------------------------------------------------
-- events
------------------------------------------------------------------------
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
for _, e in ipairs({ "DISPLAY_SIZE_CHANGED", "UI_SCALE_CHANGED", "UPDATE_BINDINGS" }) do
  pcall(events.RegisterEvent, events, e)
end
local NEWS = "1.5" -- the last version with news worth one chat line for players who update
local saved, entered

-- size and scale changes come as two events plus UIParent's OnSizeChanged, and a dragged window
-- border fires many of them: one render on the next frame for all of them
local renderSoon = CreateFrame("Frame")
renderSoon:Hide()
renderSoon:SetScript("OnUpdate", function(self)
  self:Hide()
  ns.Render()
end)
function ns.RenderSoon() renderSoon:Show() end
ns.renderSoon = renderSoon

events:SetScript("OnEvent", function(_, event, arg1, arg2)
  if event == "DISPLAY_SIZE_CHANGED" or event == "UI_SCALE_CHANGED" then
    ns.RenderSoon()
    return
  end
  if event == "UPDATE_BINDINGS" then -- a key bound while the settings window is open
    if ns.RefreshOptions then ns.RefreshOptions() end
    return
  end
  if event == "ADDON_LOADED" then
    if arg1 ~= ADDON then return end
    VertiCropDB = Validate(type(VertiCropDB) == "table" and VertiCropDB or {})
    ns.db = VertiCropDB
    -- a setup tool, not something to play with: every login starts with the overlay and
    -- recording mode off (else the recording key would switch the zones on instead of off);
    -- a /reload brings them back, see PLAYER_ENTERING_WORLD
    saved = { enabled = ns.db.enabled, rec = ns.db.rec }
    ns.db.enabled, ns.db.rec = false, false
    if ns.InitOptions then ns.InitOptions() end
  elseif event == "PLAYER_ENTERING_WORLD" and ns.db and not entered then
    entered = true
    if arg2 and saved then -- isReloadingUi: not a login
      ns.db.enabled, ns.db.rec = saved.enabled, saved.enabled and saved.rec
    end
    -- a self-test cut off by the /reload or logout: here, after the lines above, so the step's
    -- enabled/rec values saved in VertiCropDB never win (frames get one event in no fixed order)
    if ns.SelfTestRecover then ns.SelfTestRecover(arg2) end
    -- chat lines after the loading screen, where they are not lost among the login messages
    if not ns.db.seen then
      ns.db.seen, ns.db.news = true, NEWS
      -- the addon menu at the minimap exists on Retail and WoW Forever only
      Say(L.msgFirst .. (_G.AddonCompartmentFrame and (SEP .. L.msgMenu) or ""))
    elseif ns.db.news ~= NEWS then
      ns.db.news = NEWS
      Say(L.msgNews)
    end
    -- a /reload brought recording mode back: say how to end it
    if ns.Mode() == "rec" then
      ns.StartHint()
      ns.SayRecHow()
    end
  end
  ns.Render()
end)

-- The game window has another size than when the crop values were last shown: the OBS values set
-- then are wrong now. One chat line with the new values, a second after the last change (dragging
-- a window border fires many size events) or, with the overlay off, when it is shown again. The
-- size is saved (ns.db.size), so a change between two logins is noticed too.
local sizeWatch = CreateFrame("Frame")
sizeWatch:Hide()
local waited = 0
-- the chat line after a size change (its own function: the self-test builds it too)
function ns.SizeLine(w, h)
  return L.msgSize:format(w, h) .. SEP .. ns.CropText():gsub("\n", " | ")
end
-- told: the caller shows the values itself (/vcrop px)
function ns.CheckSize(told)
  local w, h = ns.PhysicalSize()
  if not w or not ns.db then return end -- old clients: no pixel size, no crop values
  -- a self-test's formats are not the player's: checked when it ends
  if ns.quiet or (ns.SelfTestRunning and ns.SelfTestRunning()) then return end
  if not (told or ns.db.enabled) then return end
  local s = ns.db.size
  if type(s) == "table" and s[1] == w and s[2] == h then return end
  ns.db.size = { w, h }
  if type(s) == "table" and not told then Say(ns.SizeLine(w, h)) end
end
sizeWatch:SetScript("OnUpdate", function(self, elapsed)
  waited = waited + (elapsed or 0)
  if waited >= 1 then
    self:Hide()
    ns.CheckSize()
  end
end)
function ns.SizeChanged()
  waited = 0
  sizeWatch:Show()
end
ns.sizeWatch = sizeWatch

events:HookScript("OnEvent", function(_, event)
  if event == "PLAYER_ENTERING_WORLD" then
    ns.SizeChanged() -- after a /reload the overlay is on already
  elseif event == "DISPLAY_SIZE_CHANGED" or event == "UI_SCALE_CHANGED" then
    ns.SizeChanged()
  end
end)
UIParent:HookScript("OnSizeChanged", function()
  ns.RenderSoon()
  ns.SizeChanged()
end)
