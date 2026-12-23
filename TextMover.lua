local _, ns = ...
local L = ns.L
local max, min = math.max, math.min

-- Moves the game's own self combat text (damage taken, heals received ...), drawn by
-- Blizzard_CombatText. Its messages are font strings of the CombatText frame, anchored with
-- their top to the bottom centre of WorldFrame at x 0, y = 384/768 of the WorldFrame height in
-- every float mode, and scroll up 225/768 of it in 1.9 s. Those numbers come from the WorldFrame
-- size but count in the font strings' own units (CombatText, a UIParent child): at a UI scale
-- below 1 the game's text starts below the middle of the window.
-- A new message goes under the start point: its top is put at the bottom of a font string that
-- hangs from the start point in CombatTextFont (one font height lower), then the text is set to
-- 25 high. Messages that come while others still fly go lower, by up to 130/768 of the height.
--
-- Nothing on Blizzard's frame may be written from addon code: in clients with secret combat
-- values (WoW Forever) a Lua field written by an addon taints Blizzard's AddMessage, and every
-- combat message then fails on a secret number. So the frame is only shifted as a whole by a
-- Translation animation (it changes where the frame draws, no Lua field) and raised by
-- SetFrameStrata. The game's self combat text setting is only read, never set.

local GAME_START_Y = 384 / 768 -- the game's start, share of the WorldFrame height (CombatText units)
local GAME_RISE = 225 / 768    -- how far the game's text scrolls up, same units
local GAME_SECONDS = 1.9       -- in this time
local ARC = 150                -- "arc" mode: as far up and to the side, CombatText units
local GAME_TEXT_HEIGHT = 25    -- height of the game's messages, CombatText units
local HOLD = 86400             -- one animation cycle (a day: the restart practically never comes)

local shiftGroup, shift, origStrata, mover
local moverBuilt -- set on the last line of BuildMover(): a half-built box is never used

local function Frame() return _G.CombatText end

-- how far below the start point the game puts the first message, CombatText units: the height
-- of a line in CombatTextFont, measured like the game does on a font string of our own
local measure
local function FontDrop()
  local font, ct = _G.CombatTextFont, Frame()
  if not (font and ct) then return 0 end
  if not measure then
    local holder = CreateFrame("Frame", nil, UIParent)
    holder:SetSize(1, 1)
    holder:SetAlpha(0)
    local fs = holder:CreateFontString(nil, "OVERLAY")
    fs:SetPoint("TOP")
    fs.holder = holder
    measure = fs -- last: a build that failed halfway is tried again
  end
  measure:SetFontObject(font)
  measure:SetText("0")
  local h = measure:GetStringHeight()
  if h and h > 0 then return h * measure.holder:GetEffectiveScale() / ct:GetEffectiveScale() end
  return tonumber(font.GetFont and select(2, font:GetFont())) or 0
end

local function CVar(name)
  local get = (C_CVar and C_CVar.GetCVar) or GetCVar
  return get and get(name)
end
-- an unknown CVar (a client without it) counts as on: no false warning
local function GameTextOn() return CVar("enableFloatingCombatText") ~= "0" end

-- the game's float mode: "up" (its default), "down" or "arc". In "down" the first message starts
-- right at the start point (the game anchors it by its top), in the others a font height lower
local function FloatMode()
  local v = CVar("floatingCombatTextFloatMode_v2")
  if v == nil or v == "1" then return "up" end
  return v == "2" and "down" or "arc"
end

-- shift from the game's start point to the saved one, in the CombatText frame's own units
function ns.CombatTextShift()
  local ct = Frame()
  if not ct or not WorldFrame then return 0, 0 end
  local W, H = WorldFrame:GetWidth(), WorldFrame:GetHeight()
  local k = WorldFrame:GetEffectiveScale() / ct:GetEffectiveScale()
  -- the game reads where a new line stands from the screen's bottom (GetBottom / GetTop) and uses
  -- it as the distance from WorldFrame's bottom: above a bottom viewport it starts that much too high
  local y0 = (WorldFrame:GetBottom() or 0) * k
  return ns.db.ctX * W * k,
    ns.db.ctY * H * k - GAME_START_Y * H - y0 + (FloatMode() == "down" and 0 or FontDrop())
end

-- what the shift and the box's place are made of. No event tells when only WorldFrame changes
-- (viewport addons, cinematics) or the float mode: compared twice a second while the text is moved
local applied
local function Geometry()
  local ct = Frame()
  return ("%.1f %.1f %.1f %.1f %.4f %.4f %s"):format(WorldFrame:GetWidth(), WorldFrame:GetHeight(),
    WorldFrame:GetLeft() or 0, WorldFrame:GetBottom() or 0, WorldFrame:GetEffectiveScale(),
    ct and ct:GetEffectiveScale() or 0, FloatMode())
end

function ns.ApplyCombatText()
  local ct = Frame()
  if not ct or not ns.db then return end
  -- nothing on Blizzard's frame for players who never move the text (origStrata needs no group)
  if not shiftGroup and not ns.db.ctMove then return end
  applied = Geometry()
  if not shiftGroup then
    shiftGroup = ct:CreateAnimationGroup()
    shiftGroup:SetLooping("REPEAT")
    shift = shiftGroup:CreateAnimation("Translation")
    shift:SetDuration(0)
    shift:SetEndDelay(HOLD)
  end
  shiftGroup:Stop() -- a running group keeps its old offset
  if ns.db.ctMove then
    shift:SetOffset(ns.CombatTextShift())
    shiftGroup:Play()
    if not origStrata then
      origStrata = ct:GetFrameStrata()
      ct:SetFrameStrata("HIGH") -- above the frames it would otherwise hide behind
    end
  elseif origStrata then
    ct:SetFrameStrata(origStrata)
    origStrata = nil
  end
end

function ns.SetCombatTextMove(on)
  ns.db.ctMove = on and true or false
  if on and not GameTextOn() then ns.Say(L.msgCTOff) end
  ns.ApplyCombatText()
  if not on and mover and mover:IsShown() then ns.ToggleTextMover(false) end
end

------------------------------------------------------------------------
-- mover: a box with sample text, dragged to where the text should start
------------------------------------------------------------------------
local function ToMover()
  return WorldFrame:GetEffectiveScale() / mover:GetEffectiveScale()
end

-- WorldFrame's bottom left corner: not the screen's with a viewport addon (the game's text hangs
-- on WorldFrame)
local function WorldCorner() return WorldFrame:GetLeft() or 0, WorldFrame:GetBottom() or 0 end

local function PlaceMover()
  local k = ToMover()
  local x0, y0 = WorldCorner()
  mover:ClearAllPoints()
  mover:SetPoint("TOP", UIParent, "BOTTOMLEFT", ((ns.db.ctX + 0.5) * WorldFrame:GetWidth() + x0) * k,
    (ns.db.ctY * WorldFrame:GetHeight() + y0) * k)
end

-- the box's top centre is the start point
local function ReadMover()
  local left, right, top = mover:GetLeft(), mover:GetRight(), mover:GetTop()
  if not (left and right and top) then return end
  local k = ToMover()
  local x0, y0 = WorldCorner()
  ns.db.ctX = max(-0.5, min(0.5, ((left + right) / 2 / k - x0) / WorldFrame:GetWidth() - 0.5))
  ns.db.ctY = max(0, min(1, (top / k - y0) / WorldFrame:GetHeight()))
  ns.ApplyCombatText()
end

-- while dragged the real text follows the box (a few times a second is enough)
local sinceRead = 0
local function FollowDrag(_, elapsed)
  sinceRead = sinceRead + (elapsed or 0)
  if sinceRead >= 0.1 then
    sinceRead = 0
    ReadMover()
  end
end

-- the box is one line of the game's text: the first message appears in it (the next ones,
-- while others still fly, a bit lower); the sample rises from it like the game's text: same
-- size, distance and time
local LABEL = 18
local function StartSample()
  local ct = Frame()
  local toMover = (ct and ct:GetEffectiveScale() or UIParent:GetEffectiveScale()) / mover:GetEffectiveScale()
  local H = WorldFrame:GetHeight()
  local line = (GAME_TEXT_HEIGHT + 2) * toMover
  mover.area:SetHeight(line)
  mover:SetHeight(line + LABEL)
  -- the game's own way: CombatTextFont set to the message height, so the sizes match exactly
  -- (a font size of 25 by SetFont draws much smaller than the game's 25 high fixed-size text)
  if _G.CombatTextFont then mover.sample:SetFontObject(_G.CombatTextFont) end
  if mover.sample.SetTextHeight then mover.sample:SetTextHeight(GAME_TEXT_HEIGHT * toMover) end
  local mode = FloatMode()
  if mode == "arc" then
    mover.sampleRise:SetOffset(ARC * toMover, ARC * toMover)
  else
    mover.sampleRise:SetOffset(0, (mode == "down" and -1 or 1) * GAME_RISE * H * toMover)
  end
  mover.sampleGroup:Stop()
  mover.sampleGroup:Play()
end

-- ends a drag, also when the box hides in the middle of it (Esc, the recording key, Alt+Z)
local function StopDrag()
  if not mover:GetScript("OnUpdate") then return end
  mover:SetScript("OnUpdate", nil)
  mover:StopMovingOrSizing()
  -- the place is ours (ctX / ctY), not the client's layout cache
  if mover.SetUserPlaced then mover:SetUserPlaced(false) end
  ReadMover()
  PlaceMover()
end

local function BuildMover()
  mover = CreateFrame("Frame", "VertiCropTextMover", UIParent)
  mover:Hide()
  mover:SetSize(260, 45) -- height set by StartSample
  mover:SetFrameStrata("FULLSCREEN_DIALOG")
  mover:SetClampedToScreen(true)
  mover:EnableMouse(true)
  mover:SetMovable(true)
  mover:RegisterForDrag("LeftButton")
  mover:SetScript("OnDragStart", function(self)
    self:StartMoving()
    sinceRead = 0
    self:SetScript("OnUpdate", FollowDrag)
  end)
  mover:SetScript("OnDragStop", StopDrag)
  mover:SetScript("OnHide", StopDrag)
  -- only an outline: the real text appears inside the box and must stay visible
  local area = mover:CreateTexture(nil, "BACKGROUND")
  area:SetPoint("TOPLEFT")
  area:SetPoint("TOPRIGHT")
  area:SetHeight(27)
  mover.area = area
  local function Edge(p1, p2, w, h, a)
    local t = mover:CreateTexture(nil, "ARTWORK")
    t:SetPoint(p1, area)
    t:SetPoint(p2, area)
    if w then t:SetWidth(w) else t:SetHeight(h) end
    t:SetColorTexture(0.31, 0.76, 0.97, a)
  end
  Edge("TOPLEFT", "TOPRIGHT", nil, 2, 1) -- the start line
  Edge("TOPLEFT", "BOTTOMLEFT", 1, nil, 0.6)
  Edge("TOPRIGHT", "BOTTOMRIGHT", 1, nil, 0.6)
  Edge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1, 0.6)
  -- the label below: no fill (the next messages appear there) and white, not the safe box's yellow
  local tab = mover:CreateTexture(nil, "BACKGROUND")
  tab:SetPoint("TOPLEFT", area, "BOTTOMLEFT", 0, -1)
  tab:SetPoint("BOTTOMRIGHT")
  local title = mover:CreateFontString(nil, "OVERLAY",
    _G.GameFontHighlightSmallOutline and "GameFontHighlightSmallOutline" or "GameFontHighlightSmall")
  title:SetPoint("TOPLEFT", tab, "TOPLEFT", 4, -3)
  title:SetPoint("TOPRIGHT", tab, "TOPRIGHT", -4, -3)
  title:SetText(L.moverHere)
  -- sample text in our own frame, never through Blizzard's AddMessage: its top starts on the
  -- line and it rises like the real text, again and again
  local sample = mover:CreateFontString(nil, "OVERLAY", _G.CombatTextFont and "CombatTextFont" or "GameFontNormalLarge")
  sample:SetPoint("TOP", mover, "TOP", 0, 0)
  sample:SetText("|cffff4040-123|r")
  mover.sample = sample
  mover.sampleGroup = sample:CreateAnimationGroup()
  mover.sampleGroup:SetLooping("REPEAT")
  mover.sampleRise = mover.sampleGroup:CreateAnimation("Translation")
  mover.sampleRise:SetDuration(GAME_SECONDS)
  local fade = mover.sampleGroup:CreateAnimation("Alpha")
  fade:SetFromAlpha(1)
  fade:SetToAlpha(0)
  fade:SetStartDelay(GAME_SECONDS * 0.7)
  fade:SetDuration(GAME_SECONDS * 0.3)
  mover:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(L.optCT, 1, 1, 1)
    GameTooltip:AddLine(L.tipMover, 0.9, 0.82, 0.5, true)
    GameTooltip:Show()
  end)
  mover:SetScript("OnLeave", function() GameTooltip:Hide() end)
  mover:SetScript("OnMouseUp", function(_, button)
    if button == "RightButton" then ns.ToggleTextMover(false) end
  end)
  moverBuilt = true
end

-- show = true / false, nil toggles
function ns.ToggleTextMover(show)
  -- a build that failed on some client gives its error at every click (built again), like the
  -- settings window: not a silent dead button
  if not moverBuilt then BuildMover() end
  if show == nil then show = not mover:IsShown() end
  -- never in recording mode: the box would end up in the video
  if show and ns.Mode() == "rec" then return end
  if show then
    if not ns.db.ctMove then
      ns.SetCombatTextMove(true)
    elseif not GameTextOn() then -- the box alone would look as if the text should show
      ns.Say(L.msgCTOff)
    end
    PlaceMover()
    mover:Show()
    StartSample()
  else
    mover.sampleGroup:Stop()
    StopDrag() -- before it hides: its place is read from the screen
    mover:Hide()
  end
  if ns.RefreshOptions then ns.RefreshOptions() end
end

function ns.TextMoverShown() return mover and mover:IsShown() or false end

-- self-test: the box's tooltip once (set on the box itself, not through the window's Tip)
function ns.TouchMoverTip()
  if not moverBuilt then return end
  local enter, leave = mover:GetScript("OnEnter"), mover:GetScript("OnLeave")
  if enter then enter(mover) end
  if leave then leave(mover) end
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
for _, e in ipairs({ "DISPLAY_SIZE_CHANGED", "UI_SCALE_CHANGED" }) do
  pcall(events.RegisterEvent, events, e) -- the shift is in screen units
end
events:SetScript("OnEvent", function(_, event, name)
  if event ~= "ADDON_LOADED" or name == "Blizzard_CombatText" then
    ns.ApplyCombatText()
    -- an open box follows a new window size or UI scale
    if mover and mover:IsShown() then PlaceMover(); StartSample() end
  end
end)
events:RegisterEvent("PLAYER_ENTERING_WORLD") -- after every loading screen
-- the client may stop animations of a hidden frame (Alt+Z, cinematics): start the shift again
-- when the UI shows again; this watcher is our own frame, nothing is written on CombatText
local watcher = CreateFrame("Frame", nil, UIParent)
watcher:SetScript("OnShow", function()
  ns.ApplyCombatText()
  if not ns.TextMoverShown() then return end
  -- the box belongs to the settings window: closed while the UI was hidden, the box goes too
  if ns.OptionsShown and not ns.OptionsShown() then
    ns.ToggleTextMover(false)
  else
    PlaceMover()
    StartSample()
  end
end)
local sinceLook = 0
watcher:SetScript("OnUpdate", function(_, elapsed)
  sinceLook = sinceLook + (elapsed or 0)
  if sinceLook < 0.5 then return end
  sinceLook = 0
  if not (ns.db and ns.db.ctMove and applied) or applied == Geometry() then return end
  ns.ApplyCombatText()
  if ns.TextMoverShown() and not mover:GetScript("OnUpdate") then PlaceMover(); StartSample() end
end)
