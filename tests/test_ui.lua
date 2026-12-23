local M, test, eq, ok = T.M, T.test, T.eq, T.ok

local function open(opts)
  local ns = M.load(opts)
  ns.ToggleOptions(true)
  return ns, VertiCropOptions
end

local function controls(kind)
  local out = {}
  for _, o in ipairs(M.all) do
    if o.kind == kind and o.parent and (o.parent == VertiCropOptions or o.parent.parent == VertiCropOptions) then
      out[#out + 1] = o
    end
  end
  return out
end

local function find(kind, key, value)
  for _, cb in ipairs(controls(kind)) do
    if cb.key == key and (value == nil or cb.value == value) then return cb end
  end
end

test("every control in the window has a tooltip", function()
  open()
  local n = 0
  for _, o in ipairs(M.all) do
    if (o.kind == "CheckButton" or o.kind == "Button" or o.kind == "Slider" or o.mouse)
      and o.parent == VertiCropOptions then
      n = n + 1
      ok(o.scripts.OnEnter, o.kind .. " " .. tostring(o.key or o.text) .. " has no tooltip")
      o.scripts.OnEnter(o)
      ok(GameTooltip.text and GameTooltip.text ~= "", "tooltip title")
    end
  end
  ok(n >= 16, "controls found: " .. n)
end)

test("checkboxes show and change their setting", function()
  local ns = open()
  local grid = find("CheckButton", "grid")
  eq(grid:GetChecked(), true)
  M.click(grid)
  eq(ns.db.grid, false)
  ns.Set("grid", true)
  eq(grid:GetChecked(), true, "window follows changes from slash commands")
end)

test("format and platform radios", function()
  local ns = open()
  local tiktok = find("CheckButton", "platform", "tiktok")
  M.click(tiktok)
  eq(ns.db.platform, "tiktok")
  eq(find("CheckButton", "platform", "all"):GetChecked(), false)
  M.click(find("CheckButton", "aspect", "1x1"))
  eq(ns.db.aspect, "1x1")
  ok(not tiktok:IsEnabled(), "platforms greyed out without 9:16")
  M.click(tiktok)
  eq(ns.db.platform, "tiktok", "a greyed out radio does nothing")
  M.click(find("CheckButton", "aspect", "9x16"))
  ok(tiktok:IsEnabled())
  M.click(find("CheckButton", "zones"))
  ok(tiktok:IsEnabled(), "the safe box still uses the platform")
  M.click(find("CheckButton", "box"))
  ok(not tiktok:IsEnabled(), "platforms greyed out without safe zones and safe box")
  M.click(find("CheckButton", "aspect", "4x5"))
  ok(not find("CheckButton", "box"):IsEnabled(), "safe box greyed out without 9:16")
  ok(not find("CheckButton", "zones"):IsEnabled(), "dead zones greyed out without 9:16")
end)

test("crop values show top and bottom when the format is wider than the screen", function()
  local ns = M.load({ phys = { 1920, 1200 } })
  ns.db.aspect = "16x9"
  eq(ns.CropText(), ns.L.cropInfo:format(1920, 1080, 0, 0) .. "\n" .. ns.L.cropTB:format(60, 60))
  ns.db.aspect = "9x16"
  eq(ns.CropText(), ns.L.cropInfo:format(676, 1200, 622, 622), "nothing to cut at top and bottom: two lines")
  ns = M.load({ phys = { 1600, 899 } })
  eq(ns.CropText(), ns.L.cropInfo:format(506, 898, 547, 547) .. "\n" .. ns.L.cropTB:format(0, 1),
    "odd window height: one pixel off the bottom")
end)

test("closing the window, recording mode, overlay off or a right click hide the combat text box", function()
  local ns, win = open()
  ns.ToggleTextMover(true)
  local box = VertiCropTextMover
  win:Hide()
  ok(not box:IsShown(), "Esc or the close button")
  ns.ToggleOptions(true); ns.ToggleTextMover(true)
  VertiCrop_ToggleRec()
  ok(not box:IsShown(), "recording mode on")
  VertiCrop_ToggleRec()
  eq(ns.db.enabled, false, "the recording key ends with everything off, no zones at the end of a clip")
  ns.Set("enabled", true); ns.ToggleTextMover(true)
  VertiCrop_Toggle()
  eq(ns.db.enabled, false); ok(not box:IsShown(), "overlay off")
  ns.ToggleTextMover(true)
  box.scripts.OnMouseUp(box, "LeftButton")
  ok(box:IsShown(), "a left click is a drag, not the end")
  box.scripts.OnMouseUp(box, "RightButton")
  ok(not box:IsShown(), "right click: done")
  eq(ns.db.ctMove, true, "moving stays on")
end)

test("darkness slider in steps of 5", function()
  local ns = open()
  local s = controls("Slider")[1]
  eq(s:GetValue(), 60)
  s:SetValue(43)
  eq(ns.db.alpha, 45)
  s.scripts.OnMouseWheel(s, -1)
  eq(ns.db.alpha, 40)
end)

test("Reset button and Esc", function()
  local ns, win = open()
  ns.Set("alpha", 10)
  local reset
  for _, b in ipairs(controls("Button")) do if b.text == ns.L.btnReset then reset = b end end
  M.click(reset)
  eq(ns.db.alpha, 10, "the first click only asks")
  eq(reset.text, ns.L.btnResetSure)
  reset.scripts.OnUpdate(reset, 3.5)
  eq(reset.text, ns.L.btnReset, "after 3 s it asks again")
  M.click(reset); M.click(reset)
  eq(ns.db.alpha, 60, "two clicks reset")
  eq(UISpecialFrames[1], "VertiCropOptions")
  ns.ToggleOptions()
  ok(not win:IsShown())
end)

test("game options entry: Settings on new clients, Interface Options on old ones", function()
  M.load({ settings = true })
  eq(#M.categories, 1); eq(M.categories[1].name, "VertiCrop")
  M.load({ interfaceOptions = true })
  eq(#M.categories, 1); eq(M.categories[1].name, "VertiCrop")
  M.load() -- neither: no error, the window and /vcrop still work
end)

test("options entry button opens the window", function()
  M.load({ settings = true })
  local panel = M.categories[1].panel
  for _, c in ipairs(panel.children) do
    if c.kind == "Button" then M.click(c) end
  end
  ok(VertiCropOptions and VertiCropOptions:IsShown())
end)

test("window builds in every language", function()
  for _, loc in ipairs({ "enUS", "deDE", "esES", "esMX", "frFR", "ruRU", "koKR", "ptBR", "zhCN", "zhTW", "itIT" }) do
    local ns = open({ locale = loc })
    ok(controls("CheckButton")[1].text.text ~= nil, loc)
    ok(ns.CropText():find("810", 1, true), loc .. ": " .. ns.CropText())
  end
end)

test("the settings window remembers where it was dragged", function()
  local ns, win = open()
  win:ClearAllPoints()
  win:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 120, -80)
  win.scripts.OnDragStart(win); win.scripts.OnDragStop(win)
  local pos = ns.db.pos
  eq(pos[1], "TOPLEFT"); eq(pos[2], "TOPLEFT"); eq(pos[3], 120); eq(pos[4], -80)
  ns.Reset()
  eq(ns.db.pos, pos, "reset keeps the place")
  -- next login: the window opens there
  ns, win = open({ db = { pos = { "TOPLEFT", "TOPLEFT", 120, -80 } } })
  local p, _, rp, x, y = win:GetPoint()
  eq(p, "TOPLEFT"); eq(rp, "TOPLEFT"); eq(x, 120); eq(y, -80)
  -- a broken saved value falls back to the default place
  ns, win = open({ db = { pos = { "TOPLEFT", 5 } } })
  eq((win:GetPoint()), "RIGHT")
end)

test("opened from the game's options, the window stays when that panel closes", function()
  local ns = M.load({ settings = true })
  local function special()
    local n = 0
    for _, v in ipairs(UISpecialFrames) do if v == "VertiCropOptions" then n = n + 1 end end
    return n
  end
  ns.ToggleOptions(true)
  eq(special(), 1, "Esc closes it normally")
  ns.ToggleOptions(false); ns.ToggleOptions(true)
  eq(special(), 1, "never twice")
  ns.ToggleOptions(false)
  _G.SettingsPanel = M.new("Frame", UIParent, "SettingsPanel")
  ns.ToggleOptions(true)
  eq(special(), 0, "not while the game's options are open: closing them closes every special frame")
  _G.SettingsPanel = nil
end)

test("first-install line names the minimap menu only where it exists", function()
  local ns = M.load({ off = true })
  eq(M.printed[1]:find(ns.L.msgMenu, 1, true), nil, "Classic: no addon compartment")
  ns = M.load({ off = true, compartment = true })
  ok(M.printed[1]:find(ns.L.msgMenu, 1, true), "Retail / Forever")
end)

test("Move... is greyed out in recording mode, the box never opens there", function()
  local ns = open()
  local move
  for _, o in ipairs(controls("Button")) do if o.text == ns.L.btnCTMove then move = o end end
  ok(move and move:IsEnabled())
  VertiCrop_ToggleRec()
  ok(not ns.OptionsShown(), "recording mode closed the window")
  ns.ToggleOptions(true) -- opened again in recording mode
  ok(not move:IsEnabled(), "greyed out")
  move.scripts.OnEnter(move)
  ok(table.concat(GameTooltip.lines or {}, " "):find(ns.L.ctMoveRec, 1, true), "tooltip says why")
  ns.ToggleTextMover(true)
  ok(not (VertiCropTextMover and VertiCropTextMover:IsShown()), "not even from code")
  VertiCrop_ToggleRec()
  ok(move:IsEnabled())
end)

test("recording mode closes the settings window; /vcrop with a format says it", function()
  local ns, win = open()
  ns.Set("rec", true)
  ok(not win:IsShown(), "the window would reach into a 1:1 or 16:9 frame")
  SlashCmdList.VERTICROP("4:5")
  eq(ns.db.aspect, "4x5")
  ok(M.printed[#M.printed]:find(ns.L.msgFormat:format("4:5"), 1, true))
  ok(ns.L.help:find("16:9", 1, true), "the help names the formats")
end)

test("a click on the crop values opens a box to copy them; it closes with Esc and with the window", function()
  local ns, win = open({ phys = { 1920, 1080 } })
  local hover
  for _, o in ipairs(M.all) do if o.parent == win and o.scripts.OnMouseUp and o.w == 298 then hover = o end end
  ok(hover, "the crop values react to a click")
  hover.scripts.OnMouseUp(hover, "LeftButton")
  local copy = VertiCropCopy
  ok(copy:IsShown())
  ok(copy.box:GetText():find("608", 1, true) and copy.box:GetText():find("34.2", 1, true), copy.box:GetText())
  ok(not copy.box:GetText():find("\n", 1, true), "one line")
  copy.box.scripts.OnEscapePressed(copy.box)
  ok(not copy:IsShown(), "Esc closes it")
  hover.scripts.OnMouseUp(hover, "LeftButton")
  ns.Set("rec", true)
  ok(not win:IsShown(), "recording mode closes the window, and the box is its child")
  eq(copy.parent, win)
end)

test("a change in the window shows the overlay; the Off button itself does not", function()
  local ns = open()
  ns.Set("enabled", false)
  eq(find("CheckButton", "mode", "off"):GetChecked(), true)
  M.click(find("CheckButton", "platform", "tiktok"))
  eq(ns.db.enabled, true, "platform")
  eq(find("CheckButton", "mode", "layout"):GetChecked(), true, "the mode row follows")
  eq(find("CheckButton", "mode", "off"):GetChecked(), false)
  M.click(find("CheckButton", "mode", "off"))
  eq(ns.db.enabled, false, "Off keeps it off")
  M.click(find("CheckButton", "grid"))
  eq(ns.db.enabled, true, "grid")
  ns.Set("enabled", false)
  controls("Slider")[1]:SetValue(30)
  eq(ns.db.alpha, 30); eq(ns.db.enabled, true, "darkness")
  ns.Set("enabled", false)
  M.click(find("CheckButton", "ctMove"))
  eq(ns.db.enabled, false, "moving the combat text is not about the overlay")
end)

test("recording mode from the window says in the chat how to end it", function()
  local ns = open()
  M.click(find("CheckButton", "mode", "rec"))
  eq(ns.db.rec, true)
  local last = M.printed[#M.printed]
  ok(last:find(ns.L.msgRecNoKey, 1, true), "no key bound: /vcrop rec and where to bind one: " .. last)
  ns = open()
  _G.GetBindingKey = function(cmd) return cmd == "VERTICROP_REC" and "SHIFT-F9" or nil end
  _G.GetBindingText = function(k) return k == "SHIFT-F9" and "Shift-F9" or k end
  M.click(find("CheckButton", "mode", "rec"))
  last = M.printed[#M.printed]
  ok(last:find(ns.L.msgRecKey:format("Shift-F9"), 1, true), "the bound key in the game's words: " .. last)
  _G.GetBindingKey, _G.GetBindingText = nil, nil
end)

test("the platform has its own heading, greyed out with the platform choice", function()
  local ns, win = open()
  local head
  for _, o in ipairs(M.all) do if o.parent == win and o.text == ns.L.optPlatform then head = o end end
  ok(head, "heading")
  M.click(find("CheckButton", "aspect", "1x1"))
  eq(head.textColor and head.textColor[1], 0.5, "grey without 9:16")
  local note
  for _, o in ipairs(M.all) do if o.parent == win and o.text == ns.L.zonesNote then note = o end end
  ok(note, "the line under the row says why")
end)

test("mode row: Off, Layout, Recording are one choice", function()
  local ns, win = open()
  local off, layout, rec = find("CheckButton", "mode", "off"), find("CheckButton", "mode", "layout"), find("CheckButton", "mode", "rec")
  eq(layout:GetChecked(), true); eq(off:GetChecked(), false); eq(rec:GetChecked(), false)
  M.click(layout)
  eq(layout:GetChecked(), true, "a click on the chosen button keeps it chosen")
  M.click(off)
  eq(ns.db.enabled, false); eq(ns.Mode(), "off"); eq(off:GetChecked(), true); eq(layout:GetChecked(), false)
  M.click(rec)
  eq(ns.db.rec, true); eq(ns.db.enabled, true); ok(not win:IsShown(), "recording closes the window")
  ns.ToggleOptions(true)
  eq(rec:GetChecked(), true, "opened again in recording mode")
  M.click(layout)
  eq(ns.db.rec, false); eq(ns.db.enabled, true, "Layout ends recording mode and keeps the overlay")
  M.click(rec); ns.ToggleOptions(true); M.click(off)
  eq(ns.db.rec, false); eq(ns.db.enabled, false, "Off ends both")
end)

test("overlay hidden in recording mode (/vcrop, the overlay key): the row says Off, a change shows the layout", function()
  local ns, win = open()
  SlashCmdList.VERTICROP("rec")
  SlashCmdList.VERTICROP("")
  eq(ns.db.enabled, false); eq(ns.db.rec, false, "nothing left set")
  ns.ToggleOptions(true)
  eq(ns.Mode(), "off")
  eq(find("CheckButton", "mode", "off"):GetChecked(), true)
  eq(find("CheckButton", "mode", "rec"):GetChecked(), false)
  local move
  for _, o in ipairs(controls("Button")) do if o.text == ns.L.btnCTMove then move = o end end
  M.click(find("CheckButton", "aspect", "4x5"))
  eq(ns.db.enabled, true); eq(ns.db.rec, false, "the layout view, not recording mode with the window open")
  ok(win:IsShown()); ok(move:IsEnabled())
  eq(find("CheckButton", "mode", "layout"):GetChecked(), true)
end)

test("an open copy box takes the new values after a format change", function()
  local ns = open({ phys = { 1920, 1080 } })
  ns.ShowCopy(true)
  ok(VertiCropCopy.box:GetText():find("608", 1, true))
  M.click(find("CheckButton", "aspect", "1x1"))
  ok(VertiCropCopy.box:GetText():find("1080 × 1080", 1, true), VertiCropCopy.box:GetText())
end)

test("format and platform rows explain the chosen button below", function()
  local ns, win = open()
  local function has(text)
    for _, o in ipairs(M.all) do if o.kind == "FontString" and o.parent == win and o.text == text then return true end end
  end
  ok(has("Shorts, TikTok, Reels"), "format note without the 9:16 of the button")
  ok(has(ns.L.platAll), "platform note")
  M.click(find("CheckButton", "platform", "reels"))
  ok(has("Instagram Reels"), "full platform name")
  eq(find("CheckButton", "platform", "reels").text.text, "Reels", "short name on the button")
  eq(find("CheckButton", "platform", "all").text.text, ns.L.platAllShort)
end)

test("Copy button opens the same box as a click on the values", function()
  local ns = open({ phys = { 1920, 1080 } })
  local b
  for _, o in ipairs(controls("Button")) do if o.text == ns.L.btnCopy then b = o end end
  M.click(b)
  ok(VertiCropCopy:IsShown())
  ok(VertiCropCopy.box:GetText():find("608", 1, true))
end)

test("key bindings stay in the game's AddOns category (another category is reported to taint)", function()
  local xml = M.read("Bindings.xml")
  local n = 0
  for cat in xml:gmatch('category="([^"]+)"') do
    n = n + 1
    eq(cat, "ADDONS")
  end
  eq(n, 3)
end)

test("the crop values light up under the mouse: they can be clicked", function()
  local _, win = open({ phys = { 1920, 1080 } })
  local hover
  for _, o in ipairs(M.all) do if o.parent == win and o.scripts.OnMouseUp and o.w == 298 then hover = o end end
  local hl
  for _, o in ipairs(M.all) do if o.parent == hover and o.kind == "Texture" then hl = o end end
  ok(hl and not hl:IsShown(), "hidden at first")
  hover.scripts.OnEnter(hover)
  ok(hl:IsShown(), "shown under the mouse")
  hover.scripts.OnLeave(hover)
  ok(not hl:IsShown())
end)

test("tooltips name the bound key, or where to bind one", function()
  local ns = open()
  local function tip(f)
    f.scripts.OnEnter(f)
    return table.concat(GameTooltip.lines or {}, " ")
  end
  local rec, overlay = find("CheckButton", "mode", "rec"), find("CheckButton", "mode", "layout")
  ok(tip(rec):find(ns.L.msgRecNoKey, 1, true), "no key bound: the chat command ends it")
  _G.GetBindingKey = function(cmd)
    return ({ VERTICROP_REC = "SHIFT-F9", VERTICROP_TOGGLE = "F8", VERTICROP_OPTIONS = "CTRL-F8" })[cmd]
  end
  _G.GetBindingText = function(k) return (k:gsub("SHIFT", "Shift"):gsub("CTRL", "Ctrl")) end
  ok(tip(rec):find(ns.L.msgRecKey:format("Shift-F9"), 1, true), "recording key")
  ok(tip(overlay):find(ns.L.tipKey:format("F8"), 1, true), "overlay key")
  local close
  for _, o in ipairs(controls("Button")) do if o.scripts.OnEnter and not o.text then close = o end end
  ok(close and tip(close):find(ns.L.tipKey:format("Ctrl-F8"), 1, true), "settings key on the close button")
  -- the keys stand under their mode buttons too
  ns.RefreshOptions()
  local seen = {}
  for _, o in ipairs(M.all) do if o.kind == "FontString" and o.parent == VertiCropOptions then seen[o.text or ""] = true end end
  ok(seen["F8"] and seen["Shift-F9"], "overlay key under Layout, recording key under Recording")
  _G.GetBindingKey, _G.GetBindingText = nil, nil
end)

test("/vcrop shorts, tiktok, reels, all pick the platform in 9:16 and show the overlay", function()
  local ns = M.load({ off = true })
  ns.db.aspect = "4x5"
  SlashCmdList.VERTICROP("tiktok")
  eq(ns.db.platform, "tiktok"); eq(ns.db.aspect, "9x16"); eq(ns.db.enabled, true)
  ok(M.printed[#M.printed]:find(ns.L.msgPlatform:format("TikTok"), 1, true), M.printed[#M.printed])
  SlashCmdList.VERTICROP("ALL")
  eq(ns.db.platform, "all")
  ok(M.printed[#M.printed]:find(ns.L.msgPlatform:format(ns.L.platAll), 1, true))
  ok(ns.L.help:find("tiktok", 1, true), "the help names them")
end)

test("a new window size with the overlay on says the new crop values once, a second later", function()
  local ns = M.load({ phys = { 1920, 1080 } })
  local n = #M.printed
  _G.GetPhysicalScreenSize = function() return 2560, 1440 end
  M.fire("DISPLAY_SIZE_CHANGED")
  ns.sizeWatch.scripts.OnUpdate(ns.sizeWatch, 0.5)
  eq(#M.printed, n, "not while the window is still being dragged")
  ns.sizeWatch.scripts.OnUpdate(ns.sizeWatch, 0.6)
  eq(#M.printed, n + 1)
  local line = M.printed[#M.printed]
  ok(line:find(ns.L.msgSize:format(2560, 1440), 1, true) and line:find("810", 1, true), line)
  M.fire("UI_SCALE_CHANGED")
  ns.sizeWatch.scripts.OnUpdate(ns.sizeWatch, 1.1)
  eq(#M.printed, n + 1, "same pixel size: nothing to say")
  ns.Set("enabled", false)
  _G.GetPhysicalScreenSize = function() return 1920, 1080 end
  M.fire("DISPLAY_SIZE_CHANGED")
  ns.sizeWatch.scripts.OnUpdate(ns.sizeWatch, 1.1)
  eq(#M.printed, n + 1, "overlay off: no line")
  ns.Set("enabled", true)
  eq(#M.printed, n + 2, "said when it is shown again")
  ns.CheckSize()
  eq(#M.printed, n + 2, "once")
end)

test("tooltip texts from functions are new on every hover (crop values after a format change)", function()
  local ns, win = open({ phys = { 1920, 1080 } })
  local hover
  for _, o in ipairs(M.all) do if o.parent == win and o.scripts.OnMouseUp and o.w == 298 then hover = o end end
  hover.scripts.OnEnter(hover)
  ok(table.concat(GameTooltip.lines, " "):find("34.2", 1, true), "9:16 editor values")
  ns.Set("aspect", "1x1")
  GameTooltip.lines = {}
  hover.scripts.OnEnter(hover)
  ok(not table.concat(GameTooltip.lines, " "):find("34.2", 1, true), "1:1 values, not the old 9:16 ones")
end)

test("key names read like the game's menus: Shift-R, not SHIFT-R", function()
  local ns = M.load()
  local key
  _G.GetBindingKey = function() return key end
  _G.KEY_BUTTON4 = "Mouse Button 4"
  for raw, want in pairs({ ["SHIFT-R"] = "Shift-R", ["CTRL-ALT-F9"] = "Ctrl-Alt-F9",
    ["CTRL-BUTTON4"] = "Ctrl-Mouse Button 4", ["F8"] = "F8", ["SHIFT--"] = "Shift--", ["META-K"] = "Cmd-K" }) do
    key = raw
    eq(ns.KeyName("VERTICROP_REC"), want, raw)
  end
  key = nil
  eq(ns.KeyName("VERTICROP_REC"), nil)
  _G.GetBindingKey, _G.KEY_BUTTON4 = nil, nil
end)

-- 1.6.7 (audit of 1.6.6)
test("a change in a window opened in recording mode shows the layout view", function()
  local ns = M.load({ off = true, db = { seen = true, news = "1.5" } })
  VertiCrop_ToggleRec()
  VertiCrop_OpenOptions()
  ok(VertiCropOptions:IsShown(), "the options key opens the window in recording mode")
  local grid = find("CheckButton", "grid")
  grid:SetChecked(not grid:GetChecked()); grid.scripts.OnClick(grid)
  eq(ns.Mode(), "layout", "the change shows")
end)

test("Move... follows the mode row: enabled under Off even with recording mode left set", function()
  local ns = M.load({ off = true, db = { seen = true, news = "1.5" } })
  VertiCrop_ToggleRec(); VertiCrop_Toggle()
  ns.ToggleOptions(true)
  eq(ns.Mode(), "off")
  local move
  for _, b in ipairs(controls("Button")) do if b.text == ns.L.btnCTMove then move = b end end
  ok(move and move.enabled ~= false, "Move... is enabled")
  move.scripts.OnEnter(move)
  ok(not (GameTooltip.lines and table.concat(GameTooltip.lines, " "):find(ns.L.ctMoveRec, 1, true)), "no 'not in recording mode' text")
end)

test("Reset asked once and the window closed: the next opening needs two clicks again", function()
  local ns, win = open({ db = { alpha = 35 } })
  local reset
  for _, b in ipairs(controls("Button")) do if b.text == ns.L.btnReset then reset = b end end
  reset.scripts.OnClick(reset)
  eq(reset.text, ns.L.btnResetSure)
  win:Hide()
  ns.ToggleOptions(true)
  eq(reset.text, ns.L.btnReset, "disarmed when the window hid")
  reset.scripts.OnClick(reset)
  eq(ns.db.alpha, 35, "one click after reopening resets nothing")
end)

test("a settings window that failed to build does not break the overlay", function()
  local ns = M.load()
  local orig = CreateFrame
  CreateFrame = function(kind, ...) if kind == "Slider" then error("simulated") end return orig(kind, ...) end
  ok(not pcall(ns.ToggleOptions, true), "the failed build gives an error at the click")
  CreateFrame = orig
  ok(pcall(ns.ToggleOptions, true), "opening again does not throw")
  ok(pcall(VertiCrop_Toggle), "overlay key works")
  ok(pcall(ns.Render), "render works")
end)

test("the Reset button in a window opened in recording mode shows the layout view", function()
  local ns = M.load({ off = true, db = { seen = true, news = "1.5" } })
  VertiCrop_ToggleRec()
  VertiCrop_OpenOptions()
  local reset
  for _, b in ipairs(controls("Button")) do if b.text == ns.L.btnReset then reset = b end end
  reset.scripts.OnClick(reset); reset.scripts.OnClick(reset)
  eq(ns.Mode(), "layout")
end)

test("a window that failed to build is not left on screen", function()
  local ns = M.load()
  local orig = CreateFrame
  CreateFrame = function(kind, name, ...)
    local f = orig(kind, name, ...)
    if name == "VertiCropOptions" then f.SetSize = function() error("simulated") end end
    return f
  end
  ok(not pcall(ns.ToggleOptions, true), "failed at the first step")
  CreateFrame = orig
  ok(not VertiCropOptions:IsShown(), "hidden")
end)

test("Off clicked while already off ends a recording mode left set and keeps the combat text box", function()
  local ns = M.load({ off = true, db = { seen = true, news = "1.5" } })
  VertiCrop_ToggleRec(); VertiCrop_Toggle()
  ns.ToggleOptions(true)
  ns.ToggleTextMover(true)
  ns.SetMode("off")
  ok(ns.TextMoverShown(), "box kept")
  eq(ns.db.rec, false, "recording mode no longer set")
  VertiCrop_Toggle()
  eq(ns.Mode(), "layout", "the overlay key now shows the layout")
end)

test("the Reset button in a window opened with the overlay off shows the layout view", function()
  local ns = M.load({ off = true, db = { seen = true, news = "1.5" } })
  ns.ToggleOptions(true)
  local reset
  for _, b in ipairs(controls("Button")) do if b.text == ns.L.btnReset then reset = b end end
  reset.scripts.OnClick(reset); reset.scripts.OnClick(reset)
  eq(ns.Mode(), "layout")
end)

test("Reset asks for 3 seconds, then is a plain Reset again", function()
  local ns, win = open({ db = { alpha = 35 } })
  local reset
  for _, b in ipairs(controls("Button")) do if b.text == ns.L.btnReset then reset = b end end
  reset.scripts.OnClick(reset)
  reset.scripts.OnUpdate(reset, 2.9)
  eq(reset.text, ns.L.btnResetSure, "still asking after 2.9 s")
  reset.scripts.OnUpdate(reset, 0.2)
  eq(reset.text, ns.L.btnReset, "disarmed after 3 s")
  reset.scripts.OnClick(reset)
  eq(ns.db.alpha, 35, "one click after the timeout resets nothing")
end)

test("a combat text box that failed to build is not left on screen and does not break the overlay", function()
  local ns = M.load()
  local orig = CreateFrame
  CreateFrame = function(kind, name, ...)
    local f = orig(kind, name, ...)
    if name == "VertiCropTextMover" then f.SetSize = function() error("simulated") end end
    return f
  end
  ok(not pcall(ns.ToggleTextMover, true), "the failed build gives an error")
  CreateFrame = orig
  ok(not VertiCropTextMover:IsShown(), "hidden")
  ok(pcall(ns.ToggleTextMover, true), "a later click does not throw")
  ok(pcall(VertiCrop_ToggleRec), "recording key works")
end)

test("the Reset button shown from Off gives the low-resolution warning on the click, not on a later one", function()
  local ns = M.load({ phys = { 1366, 768 }, off = true, db = { seen = true, news = "1.5" } })
  ns.ToggleOptions(true)
  local reset
  for _, b in ipairs(controls("Button")) do if b.text == ns.L.btnReset then reset = b end end
  M.printed = {}
  reset.scripts.OnClick(reset); reset.scripts.OnClick(reset)
  eq(ns.Mode(), "layout")
  eq(#M.printed, 1, "warning on the Reset click")
  ok(M.printed[1]:find(ns.L.cropSoft:format(2.5), 1, true), "it is the low-resolution warning: " .. M.printed[1])
  ok(VertiCropOverlay:IsShown(), "overlay shown")
  ns.Set("grid", true)
  eq(#M.printed, 1, "no second warning on a later change")
end)

test("the Reset button during a self-test uses the player's mode, not the test step's", function()
  -- (the self-test does not start in recording mode; "hidden rec": rec set, overlay hidden = Off)
  for _, start in ipairs({ "off", "hidden rec", "layout" }) do
    local ns = M.load({ off = true, db = { seen = true, news = "1.5" } })
    if start == "layout" then ns.SetMode("layout") end
    if start == "hidden rec" then VertiCrop_ToggleRec(); VertiCrop_Toggle() end
    eq(ns.Mode(), start == "layout" and "layout" or "off", start .. ": player's mode before the test")
    ns.SelfTest()
    local t = ns.selfTestTimer
    -- step the timer until a test step shows the layout, whatever the step length
    for _ = 1, 200 do if ns.Mode() == "layout" then break end t.scripts.OnUpdate(t, 0.1) end
    eq(ns.Mode(), "layout", start .. ": a test step shows the layout (timer stepped 20 s)")
    ns.ToggleOptions(true)
    local reset
    for _, b in ipairs(controls("Button")) do if b.text == ns.L.btnReset then reset = b end end
    reset.scripts.OnClick(reset); reset.scripts.OnClick(reset)
    ok(not ns.SelfTestRunning(), start .. ": test ended")
    eq(ns.Mode(), "layout", start .. ": the Reset shows the layout view")
    ok(ns.OptionsShown(), start .. ": the window the player clicked in stays open")
  end
end)

test("a window that failed to build is built again at the next click: the error shows again, then it opens", function()
  local ns = M.load()
  local orig = CreateFrame
  CreateFrame = function(kind, ...) if kind == "Slider" then error("simulated") end return orig(kind, ...) end
  ok(not pcall(ns.ToggleOptions, true), "first click: the error")
  ok(not pcall(ns.ToggleOptions, true), "second click: the error again, not a silent dead button")
  CreateFrame = orig
  ok(pcall(ns.ToggleOptions, true), "fixed: opens")
  ok(VertiCropOptions:IsShown(), "the new window is shown")
end)

test("the AddOns page: one command a line, then the bound keys, read again on every show", function()
  M.load({ settings = true })
  local panel = M.categories[1].panel
  local fs
  for _, c in ipairs(panel.children) do
    if c.kind == "FontString" and c.text and c.text:find("/vcrop rec", 1, true) then fs = c end
  end
  ok(fs, "the help text is on the page")
  local L = M.ns.L
  ok(not fs.text:find(";", 1, true), "no run-on line: " .. fs.text)
  ok(fs.text:find("\n/vcrop rec", 1, true), "a command starts a line")
  ok(fs.text:find(L.keyRow:format(L.bindRec, L.keyNone), 1, true), "no key yet")
  ok(fs.text:find(L.tipNoKey, 1, true), "where to bind one")
  _G.GetBindingKey = function(cmd) return cmd == "VERTICROP_REC" and "SHIFT-F9" or nil end
  panel.scripts.OnShow(panel)
  ok(fs.text:find(L.keyRow:format(L.bindRec, "Shift-F9"), 1, true), "the key bound later: " .. fs.text)
  _G.GetBindingKey = function() return "SHIFT-F9" end
  panel.scripts.OnShow(panel)
  ok(not fs.text:find(L.tipNoKey, 1, true), "all three bound: no binding hint")
  _G.GetBindingKey = nil
  for _, lang in ipairs({ "frFR", "zhCN", "zhTW", "koKR" }) do
    M.load({ settings = true, locale = lang })
    local text = M.ns.PanelText()
    ok(not text:find(";", 1, true) and not text:find("\239\188\155", 1, true), lang .. ": one command a line")
  end
end)

test("a /reload in recording mode says how to end it, with the key", function()
  local reset = M.reset
  M.reset = function(o)
    reset(o)
    _G.GetBindingKey = function(cmd) return cmd == "VERTICROP_REC" and "SHIFT-F9" or nil end
  end
  local ns = M.load({ off = true, reload = true, db = { enabled = true, rec = true, seen = true, news = "1.5" } })
  M.reset = reset
  eq(ns.Mode(), "rec")
  local last = M.printed[#M.printed]
  ok(last:find(ns.L.msgRecKey:format("Shift-F9"), 1, true), "the key: " .. last)
  _G.GetBindingKey = nil
end)

test("shown values take the decimal comma in de/es/fr/ru/pt; the copy line keeps points", function()
  for lang, comma in pairs({ enUS = false, deDE = true, esES = true, frFR = true, ruRU = true, ptBR = true,
    koKR = false, zhCN = false }) do
    local ns = M.load({ phys = { 1366, 768 }, locale = lang })
    local editor, soft = ns.CropEditorText()
    local plain, softPlain = ns.CropEditorText(true)
    ok(soft and softPlain, lang .. ": a soft line on 1366x768")
    eq(editor:find("%d,%d") ~= nil, comma, lang .. " shown: " .. editor)
    eq(soft:find("%d,%d") ~= nil, comma, lang .. " soft: " .. soft)
    ok(not plain:find("%d,%d") and plain:find("%d%.%d"), lang .. " copy: points " .. plain)
  end
end)

test("dragged windows stay out of the game's layout cache (the place is ours)", function()
  local ns, win = open()
  win.scripts.OnDragStart(win); win.scripts.OnDragStop(win)
  eq(win.userPlaced, false, "settings window")
  ns.ToggleTextMover(true)
  local box = VertiCropTextMover
  box.GetLeft = function() return 900 end
  box.GetRight = function() return 1070 end
  box.GetTop = function() return 500 end
  box.scripts.OnDragStart(box); box.scripts.OnDragStop(box)
  eq(box.userPlaced, false, "combat text box")
  box.scripts.OnDragStart(box)
  ns.ToggleTextMover(false) -- hidden while dragged (Esc, the recording key)
  eq(box.userPlaced, false, "combat text box hidden while dragged")
end)

-- the timer of the self-test, stepped until a step shows the window (it closes it before each step)
local function stepUntilWindow(ns)
  local t = ns.selfTestTimer
  for _ = 1, 400 do
    if ns.OptionsShown() then return true end
    t.scripts.OnUpdate(t, 0.1)
  end
end

test("Reset during a self-test: the first click ends the test, so the second one can come", function()
  local ns = M.load({ db = { seen = true, news = "1.5" } })
  ns.SelfTest()
  ok(stepUntilWindow(ns), "a step shows the window")
  local reset
  for _, b in ipairs(controls("Button")) do if b.text == ns.L.btnReset then reset = b end end
  reset.scripts.OnClick(reset)
  ok(not ns.SelfTestRunning(), "first click: the test ended")
  ok(ns.OptionsShown(), "the window stays")
  local t = ns.selfTestTimer
  for _ = 1, 10 do t.scripts.OnUpdate(t, 0.1); if reset.scripts.OnUpdate then reset.scripts.OnUpdate(reset, 0.1) end end
  ok(ns.OptionsShown(), "one second later the window is still open")
  eq(reset.text, ns.L.btnResetSure, "still asking")
  ns.db.grid = not ns.DEFAULTS.grid
  reset.scripts.OnClick(reset)
  eq(ns.db.grid, ns.DEFAULTS.grid, "second click: reset")
end)

test("the options key, the addon menu and Move... during a self-test end it first", function()
  for _, how in ipairs({ "key", "menu", "move" }) do
    local ns = M.load({ db = { seen = true, news = "1.5" }, compartment = true })
    ns.SelfTest()
    if how == "key" then VertiCrop_OpenOptions()
    elseif how == "menu" then VertiCrop_OnCompartmentClick(nil, { buttonName = "LeftButton" })
    else
      ok(stepUntilWindow(ns), how .. ": a step shows the window")
      local move
      for _, b in ipairs(controls("Button")) do if b.text == ns.L.btnCTMove then move = b end end
      M.click(move)
    end
    ok(not ns.SelfTestRunning(), how .. ": the test ended")
    local t = ns.selfTestTimer
    for _ = 1, 10 do t.scripts.OnUpdate(t, 0.1) end
    ok(ns.OptionsShown(), how .. ": the window the player opened stays")
    if how == "move" then ok(ns.TextMoverShown(), "move: the box stays") end
  end
end)

test("during a self-test the options key and Move... do what the player sees, not the state before the test", function()
  -- window open before the test, hidden by a step: the key opens it
  local ns = M.load({ db = { seen = true, news = "1.5" } })
  ns.ToggleOptions(true)
  ns.SelfTest()
  local t = ns.selfTestTimer
  t.scripts.OnUpdate(t, 0.5) -- a step without the window
  ok(not ns.OptionsShown(), "a step hid the window")
  VertiCrop_OpenOptions()
  ok(not ns.SelfTestRunning() and ns.OptionsShown(), "the key opened it")
  -- window closed before the test, shown by a step: the key closes it
  ns = M.load({ db = { seen = true, news = "1.5" } })
  ns.SelfTest()
  ok(stepUntilWindow(ns), "a step shows the window")
  VertiCrop_OpenOptions()
  ok(not ns.SelfTestRunning() and not ns.OptionsShown(), "the key closed it")
  -- the addon menu's left click does the same
  ns = M.load({ db = { seen = true, news = "1.5" }, compartment = true })
  ns.ToggleOptions(true)
  ns.SelfTest()
  ns.selfTestTimer.scripts.OnUpdate(ns.selfTestTimer, 0.5)
  ok(not ns.OptionsShown(), "menu: a step hid the window")
  VertiCrop_OnCompartmentClick(nil, { buttonName = "LeftButton" })
  ok(not ns.SelfTestRunning() and ns.OptionsShown(), "menu: the click opened it")
  -- box open before the test, hidden by a step: Move... opens it
  ns = M.load({ db = { seen = true, news = "1.5" } })
  ns.ToggleOptions(true); ns.ToggleTextMover(true)
  ns.SelfTest()
  ok(stepUntilWindow(ns) and not ns.TextMoverShown(), "a window step without the box")
  local move
  for _, b in ipairs(controls("Button")) do if b.text == ns.L.btnCTMove then move = b end end
  M.click(move)
  ok(ns.TextMoverShown(), "Move... opened the box")
end)

test("the self-test touches the AddOns page button's tooltip, also after the window is built", function()
  local ns = M.load({ settings = true })
  local panel = M.categories[1].panel
  local b
  for _, c in ipairs(panel.children) do if c.kind == "Button" then b = c end end
  ns.ToggleOptions(true)
  local touched = false
  local enter = b.scripts.OnEnter
  b.scripts.OnEnter = function(...) touched = true; return enter(...) end
  ns.TouchTooltips()
  ok(touched)
end)

test("a refresh that fails does not leave the window's controls deaf", function()
  local ns = M.load()
  ns.ToggleOptions(true)
  local real = ns.KeyName
  ns.KeyName = function() error("refresh broke") end
  ok(not pcall(ns.RefreshOptions))
  ns.KeyName = real
  M.click(find("CheckButton", "grid"))
  eq(ns.db.grid, not ns.DEFAULTS.grid, "the next click still changes the setting")
end)
