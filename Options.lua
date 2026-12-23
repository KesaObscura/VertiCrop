local _, ns = ...
local L = ns.L
local floor = math.floor

-- Own small window instead of Blizzard templates for checkboxes and sliders: those templates
-- differ between Retail, Classic and Forever. Only textures every client ships are used.
local win
local built -- set on the last line of Build(): a half-built window is never refreshed
local checks, radios = {}, {} -- radios: the buttons of the rows
local slider, sliderText, cropText, zonesNote, moveButton, platHead, aspectNote, keyToggle, keyRec
local refreshing = false

local TEXT_ON, TEXT_OFF = { 1, 1, 1 }, { 0.5, 0.5, 0.5 }

-- every frame with a tooltip, for the self-test
local tips = {}
local tipsBase -- the tips before the first window build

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
  ns.PlayerAction(true)
  -- the layout view, not recording mode, also when the window was opened in recording mode: there
  -- the change would not show, and the window would end up in the clip
  if not OWN[key] and ns.db and ns.Mode() ~= "layout" then ns.LayoutView() end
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

-- one button of a row (mode, format, platform): flat, the chosen one is lit. A CheckButton, so
-- the chosen state is the checked state; own textures (the game's radio art differs by client)
local function Seg(parent, key, value, label, title, tip, x, y, w, onClick)
  local cb = CreateFrame("CheckButton", nil, parent)
  cb:SetSize(w, 22)
  cb:SetPoint("TOPLEFT", x, y)
  local bg = Line(cb, "BACKGROUND", 0.13, 0.15, 0.21, 1)
  bg:SetAllPoints()
  local on = Line(cb, "BORDER", 0.12, 0.36, 0.52, 1)
  on:SetAllPoints()
  cb:SetCheckedTexture(on)
  -- greyed out (platforms outside 9:16): the chosen one still shows, dimmer
  local dim = Line(cb, "BORDER", 0.16, 0.22, 0.28, 1)
  dim:SetAllPoints()
  cb:SetDisabledCheckedTexture(dim)
  local hl = Line(cb, "HIGHLIGHT", 1, 1, 1, 0.08)
  hl:SetAllPoints()
  cb:SetHighlightTexture(hl)
  -- OVERLAY: always above the lit texture
  cb.text = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  cb.text:SetText(label)
  cb.text:SetPoint("CENTER", 0, 0)
  cb:SetScript("OnClick", function()
    if refreshing then return end
    onClick(value)
    -- a click on the chosen button unticks it in the game: show the real state again
    ns.RefreshOptions()
  end)
  Tip(cb, title, tip)
  cb.key, cb.value = key, value
  radios[#radios + 1] = cb
  return cb
end

local function SetActive(cb, on)
  if on then cb:Enable() else cb:Disable() end
  local c = on and (cb.onColor or TEXT_ON) or TEXT_OFF
  cb.text:SetTextColor(c[1], c[2], c[3])
end

-- ns.Mode (Core.lua): off, layout or rec
function ns.SetMode(mode)
  ns.PlayerAction(true)
  if mode == "rec" then
    Change("rec", true)
    return
  end
  -- "Off" while already off only ends a recording mode left set; an open combat text box stays
  if mode == "off" and not ns.db.enabled then
    ns.db.rec = false
    ns.Render()
    return
  end
  -- leaving recording mode from the window keeps the layout view unless "off" was asked
  if ns.db.rec then ns.Set("rec", false) end
  ns.Set("enabled", mode == "layout")
end

-- force: the self-test refreshes the hidden window in every step's state (errors that show only
-- with one format or platform); everyone else leaves a hidden window to OnShow
local Refresh
function ns.RefreshOptions(force)
  if not built or not ns.db or not (force or win:IsShown()) then return end
  -- an error must not leave the controls deaf (they ignore input while refreshing); it goes on
  -- with the stack of the line that failed (the re-raise would start the stack here)
  local stack
  local ok, err = xpcall(Refresh, function(e)
    stack = debugstack and debugstack(2) or nil
    return e
  end)
  refreshing = false
  if not ok then error(stack and (tostring(err) .. "\n" .. stack) or err, 0) end
end
function Refresh()
  local d = ns.db
  refreshing = true
  local is916 = d.aspect == "9x16"
  local zonesOn = (d.zones or d.box) and is916
  for _, cb in ipairs(checks) do
    cb:SetChecked(d[cb.key] and true or false)
    if cb.key == "box" or cb.key == "zones" then SetActive(cb, is916) end
  end
  local mode = ns.Mode()
  for _, cb in ipairs(radios) do
    if cb.key == "mode" then
      cb:SetChecked(mode == cb.value)
    else
      cb:SetChecked(d[cb.key] == cb.value)
    end
    if cb.key == "platform" then SetActive(cb, zonesOn) end
  end
  -- the keys bound to the overlay and to recording mode, under their buttons
  keyToggle:SetText(ns.KeyName("VERTICROP_TOGGLE") or "")
  keyRec:SetText(ns.KeyName("VERTICROP_REC") or "")
  local a = ns.Aspect(d.aspect)
  -- "9:16  Shorts, TikTok, Reels": the button already says 9:16
  aspectNote:SetText(a and (L[a.label]:gsub("^%S+%s+", "")) or "")
  if zonesOn then platHead:SetTextColor(1, 0.82, 0) else platHead:SetTextColor(0.5, 0.5, 0.5) end
  -- under the platform row: the chosen platform, or "Only for 9:16." outside 9:16
  local p = ns.Platform(d.platform)
  zonesNote:SetText(is916 and (p and p.name or L.platAll) or L.zonesNote)
  slider:SetValue(d.alpha)
  sliderText:SetText(L.optAlpha:format(d.alpha))
  cropText:SetText(ns.CropText())
  -- an open copy box takes the new values too (Ctrl+C would copy the old crop)
  if ns.RefreshCopy then ns.RefreshCopy() end
  moveButton:SetText(ns.TextMoverShown and ns.TextMoverShown() and L.btnCTDone or L.btnCTMove)
  -- the box would end up in the video
  if ns.Mode() == "rec" then moveButton:Disable() else moveButton:Enable() end
  refreshing = false
end

-- Esc closes the window (UISpecialFrames), but not while the game's options panel is open:
-- closing that panel goes back to the game menu and closes every special frame, so the window
-- opened from Options -> AddOns would vanish with it
local escCloses
local function EscCloses(on)
  escCloses = on
  if not UISpecialFrames then return end
  for i = #UISpecialFrames, 1, -1 do
    if UISpecialFrames[i] == "VertiCropOptions" then table.remove(UISpecialFrames, i) end
  end
  if on then table.insert(UISpecialFrames, "VertiCropOptions") end
end

local LEFT, WIDTH = 14, 302 -- the window's content column

-- section heading: gold text and a thin line to the right edge
local function Section(parent, text, y)
  local fs = Text(parent, "GameFontNormal", text)
  fs:SetPoint("TOPLEFT", LEFT, y)
  local line = Line(parent, "ARTWORK", 0.31, 0.76, 0.97, 0.35)
  line:SetPoint("LEFT", fs, "RIGHT", 8, 0)
  -- both ends at the heading's height (the window's RIGHT point is its vertical middle)
  line:SetPoint("RIGHT", parent, "TOPRIGHT", -LEFT, y - 6)
  line:SetHeight(1)
  return fs
end

local function Build()
  -- a build that failed before left its widgets in these lists: start them again (tips keeps what
  -- came before the first build: the AddOns page button)
  checks, radios = {}, {}
  tipsBase = tipsBase or #tips
  for i = #tips, tipsBase + 1, -1 do tips[i] = nil end
  win = CreateFrame("Frame", "VertiCropOptions", UIParent)
  win:Hide() -- a build that fails halfway leaves nothing on screen
  win:SetSize(330, 584)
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
  local dragging = false
  win:SetScript("OnDragStart", function(self)
    dragging = true
    self:StartMoving()
  end)
  -- also when the window hides in the middle of a drag (the recording key, Esc, Alt+Z)
  local function StopDrag(self)
    if not dragging then return end
    dragging = false
    self:StopMovingOrSizing()
    -- the place is ns.db.pos, not the client's layout cache
    if self.SetUserPlaced then self:SetUserPlaced(false) end
    local point, _, relPoint, x, y = self:GetPoint()
    if point and ns.db then ns.db.pos = { point, relPoint, x, y } end
  end
  win:SetScript("OnDragStop", StopDrag)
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
  title:SetPoint("TOPLEFT", LEFT, -12)
  local sub = Text(win, "GameFontHighlightSmall", L.subtitle)
  sub:SetPoint("TOPLEFT", LEFT, -34)

  local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", 2, 2)
  close:SetScript("OnClick", function() win:Hide() end)
  Tip(close, L.optClose, function() return ns.KeyLine("VERTICROP_OPTIONS") end)

  -- mode row: off / layout / recording. The tooltips name the key bound to the same thing (or
  -- where to bind one); the key itself stands under its button
  local y = -56
  local mw = 98
  Seg(win, "mode", "off", L.modeOff, L.modeOff, L.tipModeOff, LEFT, y, mw, ns.SetMode)
  local layout = Seg(win, "mode", "layout", L.modeLayout, L.optEnabled, function()
    return L.tipEnabled .. "\n\n" .. ns.KeyLine("VERTICROP_TOGGLE")
  end, LEFT + mw + 4, y, mw, ns.SetMode)
  local rec = Seg(win, "mode", "rec", L.modeRec, L.optRec, function()
    -- how to end it, before the click: with 100 % darkening the chat is black afterwards
    return L.tipRec .. "\n\n" .. ns.RecEnd()
  end, LEFT + 2 * (mw + 4), y, mw, ns.SetMode)
  -- the key names stay under their button (long ones like "Shift-Mouse Wheel Down" are cut)
  local function KeyText(button)
    local fs = Text(win, "GameFontDisableSmall", "")
    fs:SetPoint("TOP", button, "BOTTOM", 0, -3)
    fs:SetWidth(mw)
    fs:SetJustifyH("CENTER")
    if fs.SetWordWrap then fs:SetWordWrap(false) end
    return fs
  end
  keyToggle = KeyText(layout)
  keyRec = KeyText(rec)

  -- frame: format and platform as rows of buttons, the chosen one explained below the row
  y = y - 44
  Section(win, L.secFrame, y)
  local col, bw = LEFT + 94, 50 -- the buttons start right of the row labels
  y = y - 22
  local fmt = Text(win, "GameFontNormal", L.optAspect)
  fmt:SetPoint("TOPLEFT", LEFT + 2, y - 4)
  for i, a in ipairs(ns.ASPECTS) do
    Seg(win, "aspect", a.id, a.short, function() return L[a.label] end, L.tipAspect,
      col + (i - 1) * (bw + 2), y, bw, function(v) Change("aspect", v) end)
  end
  aspectNote = Text(win, "GameFontDisableSmall", "")
  aspectNote:SetPoint("TOPLEFT", col, y - 25)

  -- the platform has its own row: the dead zones and the safe box below both use it
  y = y - 42
  platHead = Text(win, "GameFontNormal", L.optPlatform)
  platHead:SetPoint("TOPLEFT", LEFT + 2, y - 4)
  for i, p in ipairs(ns.PLATFORMS) do
    Seg(win, "platform", p.id, p.short or L.platAllShort, L.optPlatform .. ": " .. (p.name or L.platAll),
      L.tipPlatform, col + (i - 1) * (bw + 2), y, bw, function(v) Change("platform", v) end)
  end
  -- the chosen platform, or outside 9:16 why platforms, dead zones and safe box are greyed out
  zonesNote = Text(win, "GameFontDisableSmall", "")
  zonesNote:SetPoint("TOPLEFT", col, y - 25)

  y = y - 46
  Section(win, L.secShow, y)
  y = y - 18
  Check(win, "zones", L.optZones, L.tipZones, 12, y)
  local box = Check(win, "box", L.optBox, L.tipBox, 12, y - 24)
  box.onColor = { 1, 0.82, 0.1 }
  Check(win, "grid", L.optGrid, L.tipGrid, 12, y - 48)
  Check(win, "labels", L.optLabels, L.tipLabels, 12, y - 72)

  y = y - 102
  sliderText = Text(win, "GameFontHighlight", "")
  sliderText:SetPoint("TOPLEFT", LEFT + 2, y)
  slider = CreateFrame("Slider", nil, win)
  slider:SetOrientation("HORIZONTAL")
  slider:SetSize(WIDTH - 8, 16)
  slider:SetPoint("TOPLEFT", LEFT + 4, y - 18)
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
    local v = floor(value / 5 + 0.5) * 5
    if ns.db and v == ns.db.alpha then return end -- a drag inside one 5 % step changes nothing
    Change("alpha", v)
  end)
  Tip(slider, function() return L.optAlpha:format(ns.db.alpha) end, L.tipAlpha)

  -- OBS and editor: the crop values and a button that puts them into a box to copy
  y = y - 48
  Section(win, L.secCrop, y)
  cropText = Text(win, "GameFontHighlightSmall", "")
  cropText:SetPoint("TOPLEFT", LEFT + 2, y - 22)
  cropText:SetWidth(298)
  local cropHover = CreateFrame("Frame", nil, win)
  cropHover:SetPoint("TOPLEFT", cropText, "TOPLEFT")
  cropHover:SetSize(298, 38)
  cropHover:EnableMouse(true)
  -- a light band under the values while the mouse is over them: they can be clicked
  local cropHl = Line(cropHover, "ARTWORK", 0.31, 0.76, 0.97, 0.14)
  cropHl:SetPoint("TOPLEFT", -4, 3); cropHl:SetPoint("BOTTOMRIGHT", 4, -3)
  cropHl:Hide()
  local function CropTip()
    local editor, soft = ns.CropEditorText()
    return L.tipCropInfo .. (editor and ("\n\n" .. editor) or "") .. (soft and ("\n\n" .. soft) or "")
      .. "\n\n" .. L.tipCopy
  end
  Tip(cropHover, ns.CropText, CropTip, cropHl)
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
  local edit = CreateFrame("EditBox", nil, copy)
  edit:SetSize(290, 20)
  edit:SetPoint("BOTTOMLEFT", 10, 6)
  edit:SetFontObject(_G.GameFontHighlightSmall)
  edit:SetAutoFocus(false)
  local editbg = Line(edit, "BACKGROUND", 0, 0, 0, 0.6)
  editbg:SetAllPoints()
  local function Close() edit:ClearFocus(); copy:Hide() end
  edit:SetScript("OnEscapePressed", Close)
  edit:SetScript("OnEnterPressed", Close)
  edit:SetScript("OnEditFocusLost", function() copy:Hide() end)
  copy.box = edit
  Tip(copy, L.copyHint)
  local function CopyText()
    local editor = ns.CropEditorText(true) -- decimal points: the values go into other programs
    return (ns.CropText():gsub("\n", " | ")) .. (editor and (" | " .. editor) or "")
  end
  function ns.RefreshCopy()
    if copy:IsShown() then
      edit:SetText(CopyText())
      edit:HighlightText()
    end
  end
  function ns.HideCopy() copy:Hide() end
  function ns.ShowCopy(noFocus)
    copy:Show()
    edit:SetText(CopyText())
    if noFocus then edit:ClearFocus() else edit:SetFocus() end
    edit:HighlightText()
  end
  cropHover:SetScript("OnMouseUp", function() ns.ShowCopy() end)
  -- the same as a button: a click on plain numbers is easy to miss
  local copyButton = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
  copyButton:SetSize(110, 22)
  copyButton:SetPoint("TOPRIGHT", -LEFT, y - 70) -- below the open copy box
  copyButton:SetText(L.btnCopy)
  copyButton:SetScript("OnClick", function() ns.ShowCopy() end)
  Tip(copyButton, L.btnCopy, CropTip)

  -- the game's own self combat text: move it, e.g. into the 9:16 frame
  y = y - 96
  Section(win, L.secCT, y)
  Check(win, "ctMove", L.optCT, L.tipCT, 12, y - 18)
  moveButton = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
  moveButton:SetSize(130, 22)
  moveButton:SetPoint("TOPLEFT", 40, y - 44)
  -- a running self-test ends first: its next step would close the box and undo a drag
  moveButton:SetScript("OnClick", function()
    local want = not (ns.TextMoverShown and ns.TextMoverShown()) -- what the player sees, as above
    ns.PlayerAction(true)
    ns.ToggleTextMover(want)
  end)
  Tip(moveButton, function()
    return ns.TextMoverShown and ns.TextMoverShown() and L.btnCTDone or L.btnCTMove
  end, function()
    return ns.db and ns.Mode() == "rec" and (L.tipCTMove .. "\n\n" .. L.ctMoveRec) or L.tipCTMove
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
      -- a change in the window shows the layout view (/vcrop reset in chat keeps the mode); through
      -- SetMode, so the overlay shown from Off gets the low-resolution warning like any other path
      -- a running self-test ends first: the mode is the player's, not that of a test step
      -- (the window stays open: the click came from it)
      if ns.SelfTestRunning and ns.SelfTestRunning() then ns.SelfTest(true, true) end
      local mode = ns.Mode()
      ns.Reset()
      if mode ~= "layout" then ns.SetMode("layout") end
      return
    end
    -- the first click already ends a running self-test: its next step would close the window and
    -- disarm the button, so the second click could never come
    ns.PlayerAction(true)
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
    EscCloses(not ns.GameOptionsShown())
    ns.RefreshOptions()
  end)
  -- the game's options opened or closed while the window is open: Esc follows. On the next frame,
  -- so the sweep of the special frames when the options close does not take the window with it
  win:SetScript("OnUpdate", function()
    local on = not ns.GameOptionsShown()
    if on ~= escCloses then EscCloses(on) end
  end)
  -- the combat text box belongs to the window: Esc or the close button ends moving too
  win:SetScript("OnHide", function(self)
    StopDrag(self)
    if self:IsShown() then return end -- only the UI around it was hidden (Alt+Z closes the special
      -- frames itself, before and after)
    if ns.TextMoverShown and ns.TextMoverShown() then ns.ToggleTextMover(false) end
  end)
  built = true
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

-- built and hidden (the self-test refreshes it in every step)
function ns.BuildOptions()
  if not built then Build() end
end

-- show = true opens, false closes, nil toggles
function ns.ToggleOptions(show)
  -- a build that failed on some client gives its error at every click (built again, not a
  -- silent dead button); it must not break the overlay
  if not built then Build() end
  if not built then return end
  if show == nil then show = not win:IsShown() end
  -- Show runs OnShow, which refreshes; an open window is refreshed again on purpose
  if show then
    if win:IsShown() then ns.RefreshOptions() else win:Show() end
  else
    win:Hide()
    -- closed while the UI is hidden: no OnHide then
    if ns.TextMoverShown and ns.TextMoverShown() then ns.ToggleTextMover(false) end
  end
end

------------------------------------------------------------------------
-- entry in the game's AddOns options (Settings on new clients, Interface Options on old ones)
------------------------------------------------------------------------
local BINDS = { { "VERTICROP_TOGGLE", "bindToggle" }, { "VERTICROP_REC", "bindRec" },
  { "VERTICROP_OPTIONS", "bindOptions" } }
function ns.PanelText()
  local lines = {}
  -- the commands are joined with ";" (Chinese: the full-width one)
  for part in (L.help:gsub("\239\188\155", ";") .. ";"):gmatch("%s*(.-)%s*;") do
    part = part:gsub("%.$", ""):gsub("\227\128\130$", "") -- the closing full stop of the list
    if part ~= "" then lines[#lines + 1] = part end
  end
  lines[#lines + 1] = ""
  local missing
  for _, b in ipairs(BINDS) do
    local key = ns.KeyName(b[1])
    missing = missing or not key
    lines[#lines + 1] = L.keyRow:format(L[b[2]], key or L.keyNone)
  end
  if missing then lines[#lines + 1] = L.tipNoKey end
  return table.concat(lines, "\n")
end

function ns.InitOptions()
  local panel = CreateFrame("Frame")
  panel.name = "VertiCrop"
  local t = Text(panel, "GameFontNormalLarge", "VertiCrop")
  t:SetPoint("TOPLEFT", 16, -16)
  local s = Text(panel, "GameFontHighlightSmall", L.subtitle)
  s:SetPoint("TOPLEFT", 16, -40)
  local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  b:SetSize(280, 26) -- 36 letters (budget test): the French and Portuguese texts are 32
  b:SetPoint("TOPLEFT", 16, -64)
  b:SetText(L.btnOpen)
  Tip(b, L.btnOpen, L.tipOpen)
  -- one command a line, then the bound keys (read on every show: they can change any time)
  local h = Text(panel, "GameFontHighlightSmall", ns.PanelText())
  h:SetPoint("TOPLEFT", 16, -100)
  h:SetWidth(560)
  h:SetJustifyH("LEFT")
  panel:SetScript("OnShow", function() h:SetText(ns.PanelText()) end)
  -- Blizzard's panel stays open: closing it from addon code runs its settings callbacks tainted
  -- (on WoW Forever that can break the game's combat text); our window is drawn above it
  b:SetScript("OnClick", function()
    ns.PlayerAction(true) -- a self-test step would close the window again
    ns.ToggleOptions(true)
  end)

  if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
    Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(panel, "VertiCrop"))
  elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(panel)
  end
end
