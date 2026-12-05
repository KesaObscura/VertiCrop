local _, ns = ...
local L = ns.L
local floor = math.floor

-- Own small window instead of Blizzard templates for checkboxes and sliders: those templates
-- differ between Retail, Classic and Forever. Only textures every client ships are used.
local win
local checks, radios = {}, {}
local slider, sliderText, cropText, zonesNote, moveButton, platHead
local refreshing = false

local TEXT_ON, TEXT_OFF = { 1, 1, 1 }, { 0.5, 0.5, 0.5 }

-- every frame with a tooltip, for the self-test
local tips = {}

-- hover: an optional texture shown while the mouse is over f (shows that it can be clicked)
local function Tip(f, title, text, hover)
  tips[#tips + 1] = f
  f:SetScript("OnEnter", function(self)
    if hover then hover:Show() end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(type(title) == "function" and title() or title, 1, 1, 1)
    -- a function is asked on every hover (keys, crop values and states change)
    local t = text
    if type(t) == "function" then t = t() end
    if t then GameTooltip:AddLine(t, 0.9, 0.82, 0.5, true) end
    GameTooltip:Show()
  end)
  f:SetScript("OnLeave", function()
    if hover then hover:Hide() end
    GameTooltip:Hide()
  end)
  if f.SetMotionScriptsWhileDisabled then f:SetMotionScriptsWhileDisabled(true) end
end

local function Text(parent, font, text)
  local fs = parent:CreateFontString(nil, "ARTWORK", font)
  fs:SetJustifyH("LEFT")
  fs:SetText(text or "")
  return fs
end

local function Line(parent, layer, r, g, b, a)
  local t = parent:CreateTexture(nil, layer)
  t:SetColorTexture(r, g, b, a)
  return t
end

-- a change in the window shows the overlay, so you see what it did; the overlay checkbox itself,
-- recording mode (shows it anyway) and moving the combat text are not about the overlay
local OWN = { enabled = true, rec = true, ctMove = true }
local function Change(key, value)
  if not OWN[key] and ns.db and not ns.db.enabled then ns.db.enabled = true end
  ns.Set(key, value)
  -- the window closes in recording mode: say how to end it
  if key == "rec" and value and ns.SayRecHow then ns.SayRecHow() end
end

-- checkbox bound to a boolean setting
local function Check(parent, key, label, tip, x, y)
  local cb = CreateFrame("CheckButton", nil, parent)
  cb:SetSize(24, 24)
  cb:SetPoint("TOPLEFT", x, y)
  cb:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
  cb:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
  cb:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight", "ADD")
  cb:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
  cb:SetDisabledCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check-Disabled")
  cb.text = Text(cb, "GameFontHighlight", label)
  cb.text:SetPoint("LEFT", cb, "RIGHT", 2, 1)
  cb:SetHitRectInsets(0, -230, 0, 0)
  cb:SetScript("OnClick", function(self)
    if refreshing then return end
    Change(key, self:GetChecked() and true or false)
  end)
  Tip(cb, label, tip)
  cb.key = key
  checks[#checks + 1] = cb
  return cb
end

-- radio button bound to one value of a setting
local RADIO = "Interface\\Buttons\\UI-RadioButton"
local function RadioTexture(cb, left, right)
  local t = cb:CreateTexture()
  t:SetTexture(RADIO)
  t:SetTexCoord(left, right, 0, 1)
  t:SetAllPoints()
  return t
end

local function Radio(parent, key, value, label, tip, x, y)
  local cb = CreateFrame("CheckButton", nil, parent)
  cb:SetSize(16, 16)
  cb:SetPoint("TOPLEFT", x, y)
  cb:SetNormalTexture(RadioTexture(cb, 0, 0.25))
  cb:SetCheckedTexture(RadioTexture(cb, 0.25, 0.5))
  local hl = RadioTexture(cb, 0.5, 0.75)
  hl:SetBlendMode("ADD")
  cb:SetHighlightTexture(hl)
  cb.text = Text(cb, "GameFontHighlightSmall", label)
  cb.text:SetPoint("LEFT", cb, "RIGHT", 4, 0)
  cb:SetHitRectInsets(0, -200, 0, 0)
  cb:SetScript("OnClick", function()
    if refreshing then return end
    Change(key, value)
  end)
  Tip(cb, label, tip)
  cb.key, cb.value = key, value
  radios[#radios + 1] = cb
  return cb
end

local function SetActive(cb, on)
  if on then cb:Enable() else cb:Disable() end
  local c = on and (cb.onColor or TEXT_ON) or TEXT_OFF
  cb.text:SetTextColor(c[1], c[2], c[3])
end

function ns.RefreshOptions()
  if not win or not ns.db then return end
  local d = ns.db
  refreshing = true
  local is916 = d.aspect == "9x16"
  for _, cb in ipairs(checks) do
    cb:SetChecked(d[cb.key] and true or false)
    if cb.key == "box" or cb.key == "zones" then SetActive(cb, is916) end
  end
  for _, cb in ipairs(radios) do
    cb:SetChecked(d[cb.key] == cb.value)
    if cb.key == "platform" then SetActive(cb, (d.zones or d.box) and is916) end
  end
  if (d.zones or d.box) and is916 then platHead:SetTextColor(1, 0.82, 0) else platHead:SetTextColor(0.5, 0.5, 0.5) end
  if is916 then zonesNote:Hide() else zonesNote:Show() end
  slider:SetValue(d.alpha)
  sliderText:SetText(L.optAlpha:format(d.alpha))
  cropText:SetText(ns.CropText())
  moveButton:SetText(ns.TextMoverShown and ns.TextMoverShown() and L.btnCTDone or L.btnCTMove)
  -- the box would end up in the video
  if d.rec then moveButton:Disable() else moveButton:Enable() end
  refreshing = false
end

-- Esc closes the window (UISpecialFrames), but not while the game's options panel is open:
-- closing that panel goes back to the game menu and closes every special frame, so the window
-- opened from Options -> AddOns would vanish with it
local function GameOptionsShown()
  return (SettingsPanel and SettingsPanel:IsShown()) or (InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown())
end
local function EscCloses(on)
  if not UISpecialFrames then return end
  for i = #UISpecialFrames, 1, -1 do
    if UISpecialFrames[i] == "VertiCropOptions" then table.remove(UISpecialFrames, i) end
  end
  if on then table.insert(UISpecialFrames, "VertiCropOptions") end
end

local function Build()
  win = CreateFrame("Frame", "VertiCropOptions", UIParent)
  win:SetSize(330, 666)
  win:SetPoint("RIGHT", UIParent, "RIGHT", -40, 0)
  -- the place the window was dragged to last time
  local pos = ns.db and ns.db.pos
  if type(pos) == "table" and type(pos[1]) == "string" and type(pos[2]) == "string"
    and type(pos[3]) == "number" and type(pos[4]) == "number" then
    win:ClearAllPoints()
    -- a broken point name would stop the window from building: fall back to the default place
    if not pcall(win.SetPoint, win, pos[1], UIParent, pos[2], pos[3], pos[4]) then
      win:ClearAllPoints()
      win:SetPoint("RIGHT", UIParent, "RIGHT", -40, 0)
      ns.db.pos = nil
    end
  end
  win:SetFrameStrata("FULLSCREEN_DIALOG")
  win:SetClampedToScreen(true)
  win:EnableMouse(true)
  win:SetMovable(true)
  win:RegisterForDrag("LeftButton")
  win:SetScript("OnDragStart", win.StartMoving)
  win:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local point, _, relPoint, x, y = self:GetPoint()
    if point and ns.db then ns.db.pos = { point, relPoint, x, y } end
  end)
  win:Hide()
  -- Esc closes it, see EscCloses

  local bg = Line(win, "BACKGROUND", 0.05, 0.06, 0.09, 0.95)
  bg:SetAllPoints()
  for _, e in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" } }) do
    local t = Line(win, "BORDER", 0.31, 0.76, 0.97, 0.6)
    t:SetPoint(e[1]); t:SetPoint(e[2]); t:SetHeight(1)
  end
  for _, e in ipairs({ { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
    local t = Line(win, "BORDER", 0.31, 0.76, 0.97, 0.6)
    t:SetPoint(e[1]); t:SetPoint(e[2]); t:SetWidth(1)
  end

  local title = Text(win, "GameFontNormalLarge", "VertiCrop |cff8a93a6" .. ns.VERSION .. "|r")
  title:SetPoint("TOPLEFT", 14, -12)
  local sub = Text(win, "GameFontHighlightSmall", L.subtitle)
  sub:SetPoint("TOPLEFT", 14, -34)

  local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", 2, 2)
  close:SetScript("OnClick", function() win:Hide() end)
  Tip(close, L.optClose, function() return ns.KeyLine("VERTICROP_OPTIONS") end)

  local y = -56
  -- the tooltips name the key bound to the same thing (or where to bind one)
  Check(win, "enabled", L.optEnabled, function()
    return L.tipEnabled .. "\n\n" .. ns.KeyLine("VERTICROP_TOGGLE")
  end, 12, y)
  Check(win, "rec", L.optRec, function()
    return L.tipRec .. "\n\n" .. ns.KeyLine("VERTICROP_REC")
  end, 12, y - 26)

  y = y - 62
  local fmt = Text(win, "GameFontNormal", L.optAspect)
  fmt:SetPoint("TOPLEFT", 16, y)
  for i, a in ipairs(ns.ASPECTS) do
    Radio(win, "aspect", a.id, L[a.label], L.tipAspect, 18, y - 2 - 20 * i)
  end

  -- the platform has its own heading: the dead zones and the safe box below both use it
  y = y - 2 - 20 * (#ns.ASPECTS + 1) - 8
  platHead = Text(win, "GameFontNormal", L.optPlatform)
  platHead:SetPoint("TOPLEFT", 16, y)
  -- why platforms, dead zones and safe box are greyed out: on the heading's line, keeps the window
  -- short enough for UI scale 1.15 (about 668 high)
  zonesNote = Text(win, "GameFontDisableSmall", L.zonesNote)
  zonesNote:SetPoint("LEFT", platHead, "RIGHT", 8, 0)
  for i, p in ipairs(ns.PLATFORMS) do
    local r = Radio(win, "platform", p.id, p.name or L.platAll, L.tipPlatform, 18, y - 2 - 20 * i)
    Tip(r, L.optPlatform .. ": " .. (p.name or L.platAll), L.tipPlatform)
  end

  y = y - 2 - 20 * (#ns.PLATFORMS + 1) - 8
  Check(win, "zones", L.optZones, L.tipZones, 12, y)
  local box = Check(win, "box", L.optBox, L.tipBox, 12, y - 26)
  box.onColor = { 1, 0.82, 0.1 }

  y = y - 58
  Check(win, "grid", L.optGrid, L.tipGrid, 12, y)
  Check(win, "labels", L.optLabels, L.tipLabels, 12, y - 26)

  y = y - 64
  sliderText = Text(win, "GameFontNormal", "")
  sliderText:SetPoint("TOPLEFT", 16, y)
  slider = CreateFrame("Slider", nil, win)
  slider:SetOrientation("HORIZONTAL")
  slider:SetSize(260, 16)
  slider:SetPoint("TOPLEFT", 18, y - 20)
  slider:SetMinMaxValues(0, 100)
  slider:SetValueStep(5)
  if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
  slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
  local track = Line(slider, "BACKGROUND", 0.3, 0.33, 0.4, 0.9)
  track:SetPoint("LEFT"); track:SetPoint("RIGHT"); track:SetHeight(4)
  slider:EnableMouseWheel(true)
  slider:SetScript("OnMouseWheel", function(self, delta)
    self:SetValue(self:GetValue() + delta * 5)
  end)
  slider:SetScript("OnValueChanged", function(_, value)
    if refreshing then return end
    Change("alpha", floor(value / 5 + 0.5) * 5)
  end)
  Tip(slider, function() return L.optAlpha:format(ns.db.alpha) end, L.tipAlpha)

  cropText = Text(win, "GameFontHighlightSmall", "")
  cropText:SetPoint("TOPLEFT", 16, y - 44)
  cropText:SetWidth(298)
  local cropHover = CreateFrame("Frame", nil, win)
  cropHover:SetPoint("TOPLEFT", cropText, "TOPLEFT")
  cropHover:SetSize(298, 38)
  cropHover:EnableMouse(true)
  -- a light band under the values while the mouse is over them: they can be clicked
  local cropHl = Line(cropHover, "ARTWORK", 0.31, 0.76, 0.97, 0.14)
  cropHl:SetPoint("TOPLEFT", -4, 3); cropHl:SetPoint("BOTTOMRIGHT", 4, -3)
  cropHl:Hide()
  Tip(cropHover, ns.CropText, function()
    local editor, soft = ns.CropEditorText()
    return L.tipCropInfo .. (editor and ("\n\n" .. editor) or "") .. (soft and ("\n\n" .. soft) or "")
      .. "\n\n" .. L.tipCopy
  end, cropHl)
  -- a click puts the values into a box to copy (WoW has no clipboard API: Ctrl+C in an edit box);
  -- a child of the window, so it closes with it and never ends up in a recording
  local copy = CreateFrame("Frame", "VertiCropCopy", win)
  -- over the crop values themselves: below the window it could leave a small screen
  copy:SetSize(310, 52)
  copy:SetPoint("TOPLEFT", cropText, "TOPLEFT", -6, 6)
  if copy.SetFrameLevel and win.GetFrameLevel then copy:SetFrameLevel(win:GetFrameLevel() + 10) end
  copy:EnableMouse(true)
  copy:Hide()
  local cbg = Line(copy, "BACKGROUND", 0.05, 0.06, 0.09, 0.95)
  cbg:SetAllPoints()
  local hint = Text(copy, "GameFontDisableSmall", L.copyHint)
  hint:SetPoint("TOPLEFT", 10, -6)
  local box = CreateFrame("EditBox", nil, copy)
  box:SetSize(290, 20)
  box:SetPoint("BOTTOMLEFT", 10, 6)
  box:SetFontObject(_G.GameFontHighlightSmall)
  box:SetAutoFocus(false)
  local boxbg = Line(box, "BACKGROUND", 0, 0, 0, 0.6)
  boxbg:SetAllPoints()
  local function Close() box:ClearFocus(); copy:Hide() end
  box:SetScript("OnEscapePressed", Close)
  box:SetScript("OnEnterPressed", Close)
  box:SetScript("OnEditFocusLost", function() copy:Hide() end)
  copy.box = box
  Tip(copy, L.copyHint)
  function ns.ShowCopy(noFocus)
    local editor = ns.CropEditorText()
    local text = ns.CropText():gsub("\n", " | ") .. (editor and (" | " .. editor) or "")
    copy:Show()
    box:SetText(text)
    if noFocus then box:ClearFocus() else box:SetFocus() end
    box:HighlightText()
  end
  cropHover:SetScript("OnMouseUp", function() ns.ShowCopy() end)

  -- the game's own self combat text: move it, e.g. into the 9:16 frame
  y = y - 92
  local sep = Line(win, "ARTWORK", 0.31, 0.76, 0.97, 0.35)
  sep:SetPoint("TOPLEFT", 14, y + 8); sep:SetSize(300, 1)
  Check(win, "ctMove", L.optCT, L.tipCT, 12, y)
  moveButton = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
  moveButton:SetSize(130, 22)
  moveButton:SetPoint("TOPLEFT", 40, y - 28)
  moveButton:SetScript("OnClick", function() ns.ToggleTextMover() end)
  Tip(moveButton, function()
    return ns.TextMoverShown and ns.TextMoverShown() and L.btnCTDone or L.btnCTMove
  end, function()
    return ns.db and ns.db.rec and (L.tipCTMove .. "\n\n" .. L.ctMoveRec) or L.tipCTMove
  end)

  local reset = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
  reset:SetSize(120, 22)
  reset:SetPoint("BOTTOMLEFT", 14, 12)
  reset:SetText(L.btnReset)
  -- two clicks: the first one asks (3 s), so a stray click keeps the settings
  local armed = 0
  local function Disarm(self)
    self:SetScript("OnUpdate", nil)
    self:SetText(L.btnReset)
  end
  reset:SetScript("OnClick", function(self)
    if self:GetScript("OnUpdate") then
      Disarm(self)
      ns.Reset()
      return
    end
    armed = 0
    self:SetText(L.btnResetSure)
    self:SetScript("OnUpdate", function(s, elapsed)
      armed = armed + (elapsed or 0)
      if armed > 3 then Disarm(s) end
    end)
  end)
  reset:SetScript("OnHide", Disarm)
  Tip(reset, L.btnReset, L.tipReset)

  win:SetScript("OnShow", function()
    EscCloses(not GameOptionsShown())
    ns.RefreshOptions()
  end)
  -- the combat text box belongs to the window: Esc or the close button ends moving too
  win:SetScript("OnHide", function()
    if ns.TextMoverShown and ns.TextMoverShown() then ns.ToggleTextMover(false) end
  end)
end

-- self-test: every tooltip of the window once (their texts are built on hover)
function ns.TouchTooltips()
  for _, f in ipairs(tips) do
    local enter, leave = f:GetScript("OnEnter"), f:GetScript("OnLeave")
    if enter then enter(f) end
    if leave then leave(f) end
  end
end

function ns.OptionsShown() return win and win:IsShown() or false end

-- show = true opens, false closes, nil toggles
function ns.ToggleOptions(show)
  if not win then Build() end
  if show == nil then show = not win:IsShown() end
  if show then win:Show(); ns.RefreshOptions() else win:Hide() end
end

------------------------------------------------------------------------
-- entry in the game's AddOns options (Settings on new clients, Interface Options on old ones)
------------------------------------------------------------------------
function ns.InitOptions()
  local panel = CreateFrame("Frame")
  panel.name = "VertiCrop"
  local t = Text(panel, "GameFontNormalLarge", "VertiCrop")
  t:SetPoint("TOPLEFT", 16, -16)
  local s = Text(panel, "GameFontHighlightSmall", L.subtitle)
  s:SetPoint("TOPLEFT", 16, -40)
  local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  b:SetSize(240, 26)
  b:SetPoint("TOPLEFT", 16, -64)
  b:SetText(L.btnOpen)
  Tip(b, L.btnOpen, L.tipOpen)
  local h = Text(panel, "GameFontHighlightSmall", L.help)
  h:SetPoint("TOPLEFT", 16, -100)
  h:SetWidth(560)
  -- Blizzard's panel stays open: closing it from addon code runs its settings callbacks tainted
  -- (on WoW Forever that can break the game's combat text); our window is drawn above it
  b:SetScript("OnClick", function() ns.ToggleOptions(true) end)

  if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
    Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(panel, "VertiCrop"))
  elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(panel)
  end
end
