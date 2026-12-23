-- 1.6.9: what is shown when, chat words, sizes, drags and the combat text's place
local M, test, eq, near, ok = T.M, T.test, T.eq, T.near, T.ok
local SEEN = { seen = true, news = "1.5" }
local function db(t) for k, v in pairs(SEEN) do t[k] = v end return t end
local function say(s) SlashCmdList.VERTICROP(s) end
local function tick(f, s) f.scripts.OnUpdate(f, s) end
local function last() return M.printed[#M.printed] or "" end
local function said(text)
  local n = 0
  for _, l in ipairs(M.printed) do if l:find(text, 1, true) then n = n + 1 end end
  return n
end

test("the overlay is see-through while the game's options are open, not with our window over them", function()
  for _, name in ipairs({ "SettingsPanel", "InterfaceOptionsFrame" }) do
    local ns = M.load({ gameOptions = name })
    eq(VertiCropOverlay.alpha, 1)
    _G[name].shown = true
    tick(VertiCropOverlay, 0.05); tick(VertiCropOverlay, 0.06)
    eq(VertiCropOverlay.alpha, 0, name .. " open")
    ns.ToggleOptions(true)
    tick(VertiCropOverlay, 0.2)
    eq(VertiCropOverlay.alpha, 1, "our window is open: the player looks at the overlay")
    ns.ToggleOptions(false)
    tick(VertiCropOverlay, 0.2)
    eq(VertiCropOverlay.alpha, 0)
    _G[name].shown = false
    tick(VertiCropOverlay, 0.2)
    eq(VertiCropOverlay.alpha, 1, name .. " closed")
    eq(ns.Mode(), "layout", "the mode never changed")
  end
end)

test("chat words set a fixed state, whatever was on before", function()
  local starts = { off = function() end, layout = function() VertiCrop_Toggle() end, rec = function() VertiCrop_ToggleRec() end }
  local want = { on = "layout", layout = "layout", off = "off", ["rec on"] = "rec", ["REC ON"] = "rec" }
  for start, go in pairs(starts) do
    for word, mode in pairs(want) do
      local ns = M.load({ off = true, db = db({}) })
      go(); say(word)
      eq(ns.Mode(), mode, start .. " > " .. word)
      eq(ns.db.rec, mode == "rec", start .. " > " .. word .. ": nothing left set")
      say(word)
      eq(ns.Mode(), mode, word .. " twice")
    end
    local ns = M.load({ off = true, db = db({}) })
    go(); local n = #M.printed; say("rec off")
    eq(ns.Mode(), start == "layout" and "layout" or "off", start .. " > rec off: a layout stays")
    ok(#M.printed > n, "an answer in chat")
  end
end)

test("chat words: unknown second words give the help, 9x16 and the full-width colon work", function()
  local ns = M.load({ off = true, db = db({}) })
  for _, w in ipairs({ "rec foo", "selftest nonstop" }) do
    say(w)
    ok(last():find(ns.L.help, 1, true), w)
    eq(ns.Mode(), "off"); eq(ns.SelfTestRunning(), false)
  end
  say("9x16"); eq(ns.db.aspect, "9x16"); eq(ns.Mode(), "layout")
  say("4\239\188\1545"); eq(ns.db.aspect, "4x5")
  say("selftest"); eq(ns.SelfTestRunning(), true)
  say("selftest stop"); eq(ns.SelfTestRunning(), false)
end)

test("16:9 from 1080 lines on is posted as it is, not shrunk to 1080p", function()
  for _, s in ipairs({ { 3440, 1440, 2560, 1440 }, { 5120, 1440, 2560, 1440 }, { 3840, 2160, 3840, 2160 },
    { 2560, 1080, 1920, 1080 } }) do
    local ns = M.load({ phys = { s[1], s[2] } })
    ns.db.aspect = "16x9"
    local k, w, h = ns.CropStretch(ns.db, s[1], s[2])
    eq(k, 1); eq(w, s[3]); eq(h, s[4])
    ok(ns.CropEditorText():find("1.00", 1, true) and ns.CropEditorText():find(tostring(s[3]), 1, true))
  end
  local ns = M.load({ phys = { 1366, 768 } })
  ns.db.aspect = "16x9"
  local _, w = ns.CropStretch(ns.db, 1366, 768)
  eq(w, 1920, "smaller screens still scale up")
end)

test("a size change with the overlay off or between two logins is said when the overlay shows", function()
  local ns = M.load({ off = true, phys = { 3440, 1440 }, db = db({ aspect = "16x9" }) })
  VertiCrop_Toggle()
  eq(said("3440"), 0, "the first size is not a change")
  VertiCrop_Toggle()
  local saved = ns.db
  ns = M.load({ off = true, phys = { 2560, 1080 }, db = saved })
  eq(#M.printed, 0, "nothing at login: the overlay is off")
  VertiCrop_ToggleRec()
  eq(said(ns.L.msgSize:format(2560, 1080)), 1)
  VertiCrop_ToggleRec(); VertiCrop_ToggleRec()
  eq(said(ns.L.msgSize:format(2560, 1080)), 1, "once")
  ns.Reset()
  eq(ns.db.size[1], 2560, "reset keeps it")
  ns = M.load({ off = true, phys = { 1920, 1080 }, db = ns.db })
  say("px"); local n = #M.printed
  VertiCrop_Toggle()
  eq(said(ns.L.msgSize:format(1920, 1080)), 0, "/vcrop px already gave the values"); ok(#M.printed > n)
  ns = M.load({ phys = { 1920, 1080 }, db = db({ size = "broken" }) })
  eq(ns.db.size[2], 1080, "a broken saved size is replaced")
end)

test("a size change during a self-test is said at its end, with the player's format", function()
  local ns = M.load({ phys = { 1920, 1080 } })
  ns.SelfTest()
  local t = ns.selfTestTimer
  tick(t, 0.5); tick(t, 0.5)
  _G.GetPhysicalScreenSize = function() return 2560, 1440 end
  M.fire("DISPLAY_SIZE_CHANGED"); tick(ns.sizeWatch, 1.1)
  eq(said(ns.L.msgSize:format(2560, 1440)), 0, "not in the middle of the test")
  for _ = 1, 500 do if not t:IsShown() then break end tick(t, 0.5) end
  eq(said(ns.L.msgSize:format(2560, 1440)), 1)
  ok(said("810") >= 1, "9:16, the player's format")
end)

test("/vcrop px during a self-test ends it: the player's values, not a step's", function()
  local ns = M.load({ phys = { 2560, 1440 } })
  ns.SelfTest()
  for _ = 1, 40 do if ns.db.aspect == "1x1" then break end tick(ns.selfTestTimer, 0.5) end
  eq(ns.db.aspect, "1x1")
  say("px")
  eq(ns.SelfTestRunning(), false); eq(said("810"), 1)
end)

test("recording with a dark outside: a line outside the crop says how to end it, for a while", function()
  local function line(ns)
    for _, o in ipairs(M.all) do
      if o.kind == "FontString" and o.shown and o.text == ns.RecEnd() then return o end
    end
  end
  local ns = M.load({ off = true, phys = { 1920, 1080 }, db = db({ alpha = 100 }) })
  VertiCrop_ToggleRec()
  local fs = line(ns)
  ok(fs, "shown")
  local _, crop = ns.Layout(UIParent:GetWidth(), 768, ns.db, 768 / 1080, 1920, 1080)
  ok((fs.points[1][4] + fs.w / 2) * 1.25 <= crop.x, "left of the frame, never in the clip")
  tick(ns.hint, 5); ns.Render(); ok(line(ns), "a render keeps it")
  tick(ns.hint, 6); ok(not line(ns), "gone"); ns.Render(); ok(not line(ns), "and stays gone")
  VertiCrop_ToggleRec(); VertiCrop_Toggle(); ok(not line(ns), "not in the layout")
  ns = M.load({ off = true, reload = true, db = db({ alpha = 100, enabled = true, rec = true }) })
  ok(line(ns), "again after a /reload"); ok(last():find(ns.RecEnd(), 1, true), "and in chat")
  ns = M.load({ off = true, db = db({ alpha = 60 }) })
  VertiCrop_ToggleRec(); ok(not line(ns), "the chat is readable at 60 %")
end)

test("where the game hides the UI the chat says why nothing shows", function()
  for _, w in ipairs({ "", "rec", "on", "opt", "tiktok", "1:1" }) do
    local ns = M.load({ off = true, db = db({}) })
    UIParent:Hide(); say(w)
    eq(said(ns.L.msgHidden), 1, "/vcrop " .. w)
    say("off"); eq(said(ns.L.msgHidden), 1, "not when switching off")
    ns = M.load({ off = true, db = db({}) })
    say(w); eq(said(ns.L.msgHidden), 0)
  end
end)

test("Mac with a notch: the frame is as high as the window, other mismatches change nothing", function()
  local ns = M.load({ phys = { 3024, 1964 } })
  local scale = 0.8
  UIParent.ownScale = scale
  local full = 768 / scale
  UIParent.w, UIParent.h = full * 3024 / 1964, full * (1964 - 64) / 1964
  ns.db.aspect = "16x9"; ns.Render()
  local top = 0
  for _, t in ipairs(M.shownTextures("BACKGROUND")) do top = math.max(top, t.points[1][5] + t.h) end
  near(top, full, "the darkening reaches the top of the window")
  UIParent.h = full
  eq(ns.FullHeight(full, 1964), full); eq(ns.FullHeight(500, 1964), 500, "far off: UIParent's own height")
  eq(ns.FullHeight(full * 0.96, nil), full * 0.96, "no pixel size: UIParent's own height")
  UIParent.y0 = 30
  eq(ns.FullHeight(full * 0.96, 1964), full * 0.96, "raised from below by an addon: not a notch")
end)

test("the window hidden in the middle of a drag stops moving and keeps its place", function()
  local ns = M.load({ db = db({}) })
  ns.ToggleOptions(true)
  local win, stops = VertiCropOptions, 0
  win.StopMovingOrSizing = function() stops = stops + 1 end
  win.scripts.OnDragStart(win, "LeftButton")
  win:ClearAllPoints(); win:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 50, -60)
  VertiCrop_ToggleRec()
  eq(win.moveArg, nil, "the mouse button is not StartMoving's argument")
  eq(stops, 1); eq(win.userPlaced, false); eq(ns.db.pos[3], 50)
  ns.ToggleOptions(true); ns.ToggleOptions(false)
  eq(stops, 1, "no stop without a drag")
end)

test("Alt+Z as the game does it: window and box close, the overlay comes back, the place is kept", function()
  local ns = M.load({ db = db({}) })
  local function sweep() -- CloseSpecialWindows, before the UI hides and when it shows again
    for _, n in ipairs(UISpecialFrames) do local f = _G[n]; if f and f:IsShown() then f:Hide() end end
  end
  ns.ToggleOptions(true); ns.ToggleTextMover(true)
  local x, y = ns.db.ctX, ns.db.ctY
  sweep(); UIParent:Hide(); UIParent:Show(); sweep()
  ok(not ns.OptionsShown() and not ns.TextMoverShown()); eq(ns.Mode(), "layout"); ok(VertiCropOverlay:IsShown())
  ns.ToggleOptions(true); ns.ToggleTextMover(true)
  eq(ns.db.ctX, x); eq(ns.db.ctY, y); ok(VertiCropTextMover.sampleGroup.playing)
end)

test("UI hidden without closing windows: window and box stay; a box without its window goes", function()
  local ns = M.load({ db = db({}) })
  ns.ToggleOptions(true); ns.ToggleTextMover(true)
  local box, stops = VertiCropTextMover, 0
  box.GetLeft, box.GetRight, box.GetTop = function() return 100 end, function() return 300 end, function() return 400 end
  box.StopMovingOrSizing = function() stops = stops + 1 end
  box.scripts.OnDragStart(box)
  box.sampleGroup:Stop()
  UIParent:Hide()
  eq(stops, 1, "the drag ends"); eq(box.scripts.OnUpdate, nil)
  UIParent:Show()
  ok(ns.OptionsShown() and ns.TextMoverShown(), "both back"); ok(box.sampleGroup.playing, "the sample runs again")
  UIParent:Hide(); ns.ToggleOptions(false); UIParent:Show()
  ok(not ns.TextMoverShown(), "window closed while hidden: no box alone on screen")
end)

test("reset in the middle of dragging the box: the default place, not the dragged one", function()
  local ns = M.load({ db = db({}) })
  ns.ToggleTextMover(true)
  local box = VertiCropTextMover
  box.GetLeft, box.GetRight, box.GetTop = function() return 100 end, function() return 300 end, function() return 400 end
  box.scripts.OnDragStart(box)
  ns.Reset()
  eq(ns.db.ctX, ns.DEFAULTS.ctX); eq(ns.db.ctY, ns.DEFAULTS.ctY); ok(not box:IsShown())
end)

test("a combat text box that failed to build gives its error at every click, then opens", function()
  local ns = M.load({ db = db({}) })
  local orig = CreateFrame
  CreateFrame = function(kind, name, ...)
    local f = orig(kind, name, ...)
    if name == "VertiCropTextMover" then f.SetMovable = function() error("simulated") end end
    return f
  end
  ok(not pcall(ns.ToggleTextMover, true)); ok(not pcall(ns.ToggleTextMover, true), "again, not a dead button")
  ok(not ns.TextMoverShown()); ns.TouchMoverTip()
  CreateFrame = orig
  ns.ToggleTextMover(true); ok(ns.TextMoverShown())
end)

test("Esc closes the window again once the game's options are closed", function()
  local ns = M.load({ gameOptions = "SettingsPanel", gameOptionsShown = true, db = db({}) })
  local function special()
    local n = 0
    for _, v in ipairs(UISpecialFrames) do if v == "VertiCropOptions" then n = n + 1 end end
    return n
  end
  ns.ToggleOptions(true); eq(special(), 0)
  SettingsPanel.shown = false; tick(VertiCropOptions, 0.01); eq(special(), 1)
  tick(VertiCropOptions, 0.01); eq(special(), 1, "once")
  SettingsPanel.shown = true; tick(VertiCropOptions, 0.01); eq(special(), 0)
end)

test("a key bound while the window is open shows under its button", function()
  local ns = M.load({ db = db({}) })
  ns.ToggleOptions(true)
  _G.GetBindingKey = function(c) return c == "VERTICROP_REC" and "F9" or nil end
  M.fire("UPDATE_BINDINGS")
  local found
  for _, o in ipairs(M.all) do if o.kind == "FontString" and o.text == "F9" then found = true end end
  ok(found); _G.GetBindingKey = nil
end)

test("combat text with a viewport addon: the box stands where the game's text starts", function()
  local ns = M.load({ db = db({}) })
  WorldFrame.x0, WorldFrame.y0, WorldFrame.w, WorldFrame.h = 100, 150, 1700, 930
  ns.db.ctX, ns.db.ctY = 0.1, 0.4
  ns.ToggleTextMover(true)
  local box = VertiCropTextMover
  local k = 1 / UIParent:GetEffectiveScale()
  near(box.points[1][4], (0.6 * 1700 + 100) * k); near(box.points[1][5], (0.4 * 930 + 150) * k)
  local x, y = box.points[1][4], box.points[1][5]
  box.GetLeft, box.GetRight, box.GetTop = function() return x - 50 end, function() return x + 50 end, function() return y end
  box.scripts.OnDragStart(box); box.scripts.OnDragStop(box)
  near(ns.db.ctX, 0.1); near(ns.db.ctY, 0.4, "reading the place back gives the same")
end)

test("combat text follows WorldFrame and the float mode without an event, and only then", function()
  local ns = M.load({ db = db({ ctMove = true, ctX = 0, ctY = 0.3 }) })
  local watcher
  for _, o in ipairs(M.all) do
    if o.kind == "Frame" and o.parent == UIParent and o.scripts.OnShow and o.scripts.OnUpdate and not o.name then watcher = o end
  end
  local g = CombatText.animGroup
  local plays, play = 0, g.Play
  g.Play = function(s) plays = plays + 1; play(s) end
  tick(watcher, 0.6); eq(plays, 0, "nothing changed")
  local _, up = ns.CombatTextShift()
  WorldFrame.h = 900; tick(watcher, 0.6); eq(plays, 1)
  near(g.applied[1].y, select(2, ns.CombatTextShift()))
  WorldFrame.h = 1080; M.cvars.floatingCombatTextFloatMode_v2 = "2"; tick(watcher, 0.6)
  near(g.applied[1].y, up - 60, "scrolling down: no font height below the start")
  eq(#M.ctWrites, 0)
end)

test("the sample moves like the game's text: up, down or in an arc", function()
  for mode, want in pairs({ ["1"] = { 0, 1 }, ["2"] = { 0, -1 }, ["3"] = { 1, 1 } }) do
    local ns = M.load({ db = db({}) })
    M.cvars.floatingCombatTextFloatMode_v2 = mode
    ns.ToggleTextMover(true)
    local r = VertiCropTextMover.sampleRise
    eq(r.x > 0 and 1 or 0, want[1], mode); eq(r.y > 0 and 1 or -1, want[2], mode)
  end
end)

test("settings of an older version with recording set behind a hidden overlay: a /reload clears it", function()
  local ns = M.load({ off = true, reload = true, db = db({ enabled = false, rec = true }) })
  eq(ns.Mode(), "off"); eq(ns.db.rec, false)
end)

test("combat text above a bottom viewport: the real line starts at the box, as the game computes it", function()
  for mode, drop in pairs({ ["1"] = true, ["2"] = false }) do
    local ns = M.load({ db = db({ ctMove = true, ctX = 0.1, ctY = 0.4 }) })
    M.cvars.floatingCombatTextFloatMode_v2 = mode
    WorldFrame.y0, WorldFrame.h = 150, 930
    ns.ToggleTextMover(true)
    local wk, ck = WorldFrame:GetEffectiveScale(), CombatText:GetEffectiveScale()
    -- AddMessage: a line hangs 384/768 up in WorldFrame; its bottom (up) or top (down), measured
    -- from the screen's bottom, becomes the distance from WorldFrame's bottom
    local y0 = 150 * wk / ck
    local edge = y0 + 0.5 * 930 - (drop and 60 or 0)
    local top = (y0 + edge + select(2, ns.CombatTextShift())) * ck
    near(top, VertiCropTextMover.points[1][5] * UIParent:GetEffectiveScale(), "mode " .. mode)
  end
end)

test("a chat word during a self-test ends it first: the player's choice stays", function()
  for word, mode in pairs({ on = "layout", off = "off", ["rec on"] = "rec", ["rec off"] = "layout" }) do
    local ns = M.load({ db = db({}) })
    ns.SelfTest(); tick(ns.selfTestTimer, 0.5); tick(ns.selfTestTimer, 0.5)
    say(word)
    eq(ns.SelfTestRunning(), false, word); eq(ns.Mode(), mode, word)
  end
end)

test("a /reload in another window size with the overlay on says the new values", function()
  local ns = M.load({ off = true, reload = true, phys = { 2560, 1440 }, db = db({ enabled = true, size = { 1920, 1080 } }) })
  ok(ns.sizeWatch:IsShown(), "the check is on its way")
  tick(ns.sizeWatch, 1.1)
  eq(said(ns.L.msgSize:format(2560, 1440)), 1)
end)

test("the hint: not restarted by a setting changed later, not without room beside the frame", function()
  local ns = M.load({ off = true, phys = { 1920, 1080 }, db = db({ alpha = 100 }) })
  VertiCrop_ToggleRec(); tick(ns.hint, 11)
  ns.Set("rec", true); ok(not ns.hint:IsShown())
  ns = M.load({ off = true, phys = { 1920, 1080 }, db = db({ alpha = 100, aspect = "16x9" }) })
  VertiCrop_ToggleRec()
  for _, o in ipairs(M.all) do ok(not (o.kind == "FontString" and o.shown and o.text == ns.RecEnd())) end
end)

test("combat text box: a viewport change moves it, but never out of the player's hand", function()
  local ns = M.load({ db = db({}) })
  ns.ToggleOptions(true); ns.ToggleTextMover(true)
  local watcher
  for _, o in ipairs(M.all) do
    if o.kind == "Frame" and o.parent == UIParent and o.scripts.OnShow and o.scripts.OnUpdate and not o.name then watcher = o end
  end
  local box = VertiCropTextMover
  local y = box.points[1][5]
  WorldFrame.y0 = 100; tick(watcher, 0.6)
  local k = 1 / UIParent:GetEffectiveScale()
  near(box.points[1][5], y + 100 * k)
  box.GetLeft, box.GetRight, box.GetTop = function() return 100 end, function() return 300 end, function() return 400 end
  box.scripts.OnDragStart(box)
  local held = box.points[1][5]
  WorldFrame.y0 = 50; tick(watcher, 0.6)
  eq(box.points[1][5], held, "not while dragged")
  box.scripts.OnDragStop(box)
  near(box.points[1][5], 400, "snapped to where it was dropped")
end)
