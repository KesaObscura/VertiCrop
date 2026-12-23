local M, test, eq, ok = T.M, T.test, T.eq, T.ok

-- run the timer until the test ends (or n steps)
local function drive(ns, n)
  local t = ns.selfTestTimer
  local i = 0
  while t:IsShown() and (not n or i < n) do
    if i > 500 then error("the self-test never ended") end
    t.scripts.OnUpdate(t, 0.5)
    i = i + 1
  end
end

local function snapshot(db)
  local s = {}
  for k in pairs(T.M.ns.DEFAULTS) do s[k] = db[k] end
  return s
end

local function custom(ns)
  ns.db.aspect, ns.db.platform, ns.db.alpha, ns.db.grid = "4x5", "reels", 35, false
  ns.db.ctMove, ns.db.ctX, ns.db.ctY = true, 0.1, 0.4
end

local function printed(text)
  for _, l in ipairs(M.printed) do if l:find(text, 1, true) then return l end end
end

test("self-test covers every saved setting (or says why not)", function()
  local ns = M.load()
  local covered = {}
  for _, k in ipairs(ns.SELFTEST_KEYS) do covered[k] = true end
  for k in pairs(ns.DEFAULTS) do
    ok(covered[k] or ns.SELFTEST_SKIP[k], "setting " .. k .. " is in no self-test step and not in SELFTEST_SKIP")
  end
  ok(#ns.SelfTestSteps() >= 30, "steps: " .. #ns.SelfTestSteps())
end)

test("a clean self-test run brings every setting back and names no error", function()
  local ns = M.load()
  custom(ns)
  local before = snapshot(ns.db)
  SlashCmdList.VERTICROP("selftest")
  ok(printed(ns.L.stStart:format(#ns.SelfTestSteps(), math.ceil(#ns.SelfTestSteps() * 0.5))), "start line")
  drive(ns)
  local done = printed(ns.L.stDone:format(#ns.SelfTestSteps(), #ns.SelfTestSteps(),
    math.floor(#ns.SelfTestSteps() * 0.5 + 0.5), ns.L.stNoCombat))
  ok(done and done:find(ns.L.stNoErrors, 1, true), table.concat(M.printed, "\n"))
  for k, v in pairs(before) do eq(ns.db[k], v, "setting " .. k) end
  eq(ns.db.selftestBackup, nil)
  ok(not ns.OptionsShown(), "the window was closed before, it is closed after")
  ok(not ns.TextMoverShown(), "no combat text box left")
  ok(not (VertiCropCopy and VertiCropCopy:IsShown()), "no copy box left")
  eq(#M.ctWrites, 0, "no Lua field written on Blizzard's CombatText")
end)

test("self-test in combat says so; the open settings window stays open", function()
  local ns = M.load()
  _G.InCombatLockdown = function() return true end
  ns.ToggleOptions(true)
  ns.SelfTest()
  drive(ns)
  ok(printed(ns.L.stCombat), "in combat")
  ok(ns.OptionsShown(), "the window was open before")
end)

test("an error in a step is found and named after the step", function()
  local ns = M.load()
  ns.ToggleOptions(true); ns.ToggleOptions(false) -- the window builds ns.ShowCopy
  local real = ns.ShowCopy
  ns.SelfTest()
  ns.ShowCopy = function() error("boom") end
  drive(ns)
  ns.ShowCopy = real
  ok(printed(ns.L.stErrors), "error header")
  ok(printed("copy box: ") and printed("boom"), table.concat(M.printed, "\n"))
  ok(not printed(ns.L.stNoErrors))
end)

test("stop in the middle and a reload in the middle bring the settings back", function()
  local ns = M.load()
  custom(ns)
  local before = snapshot(ns.db)
  ns.SelfTest()
  drive(ns, 5)
  ns.SelfTest() -- already running
  ok(printed(ns.L.stRunning))
  SlashCmdList.VERTICROP("selftest stop")
  ok(printed(ns.L.stStopped:format(5, #ns.SelfTestSteps(), 3, ns.L.stNoCombat)), table.concat(M.printed, "\n"))
  for k, v in pairs(before) do eq(ns.db[k], v, "stop: " .. k) end
  SlashCmdList.VERTICROP("selftest stop")
  ok(printed(ns.L.stNotRunning))
  -- cut off by a /reload: the saved values come back, the overlay as it was
  ns.SelfTest()
  drive(ns, 20)
  local db = VertiCropDB
  ok(db.selftestBackup, "backup kept in the saved variables")
  ns = M.load({ db = db, reload = true, off = true })
  ok(printed(ns.L.stCut))
  for k, v in pairs(before) do eq(ns.db[k], v, "reload: " .. k) end
  -- cut off and the next start is a login: overlay and recording mode off, like every login
  ns.SelfTest()
  drive(ns, 12)
  db = VertiCropDB
  ns = M.load({ db = db, off = true })
  ok(printed(ns.L.stCut))
  eq(ns.db.enabled, false); eq(ns.db.rec, false)
  eq(ns.db.aspect, "4x5"); eq(ns.db.ctX, 0.1)
end)

test("during the self-test only VertiCrop's errors are caught; other addons' go to BugSack", function()
  local ns = M.load()
  local handler, passed = nil, {}
  _G.geterrorhandler = function() return handler or function(e) passed[#passed + 1] = e end end
  _G.seterrorhandler = function(h) handler = h end
  ns.SelfTest()
  handler("Interface/AddOns/VertiCrop/Core.lua:10: overlay broke")
  handler("Interface/AddOns/OtherAddon/x.lua:5: not ours")
  drive(ns)
  eq(#passed, 1, "the other addon's error went on"); ok(passed[1]:find("OtherAddon", 1, true))
  ok(printed("overlay broke"), "ours is in the list")
  ok(not printed("not ours"))
  _G.geterrorhandler, _G.seterrorhandler = nil, nil
end)

test("an error handler another addon sets during the self-test stays after it", function()
  local ns = M.load()
  local handler, passed = nil, {}
  local base = function(e) passed[#passed + 1] = e end
  _G.geterrorhandler = function() return handler or base end
  _G.seterrorhandler = function(h) handler = h end
  ns.SelfTest()
  local ours = handler
  ok(ours and ours ~= base)
  local theirs = function(e) return ours(e) end -- e.g. a bug catcher loaded late, wrapping ours
  handler = theirs
  drive(ns)
  ok(handler == theirs, "not overwritten with the one from before the test")
  -- after the test ours, still called by theirs, passes even our own errors on (no silent list)
  theirs("Interface/AddOns/VertiCrop/Core.lua:1: after the test")
  eq(passed[#passed], "Interface/AddOns/VertiCrop/Core.lua:1: after the test")
  -- nobody changed it: the old one comes back
  handler = nil
  ns.SelfTest(); drive(ns)
  ok(handler == base)
  _G.geterrorhandler, _G.seterrorhandler = nil, nil
end)

test("reset during the self-test ends it first; the test can run again", function()
  local ns = M.load()
  custom(ns)
  ns.SelfTest()
  drive(ns, 3)
  SlashCmdList.VERTICROP("reset")
  ok(not ns.SelfTestRunning(), "the test ended")
  ok(printed(ns.L.stStopped:format(3, #ns.SelfTestSteps(), 2, ns.L.stNoCombat)), table.concat(M.printed, "\n"))
  -- the reset wins over the backup
  eq(ns.db.aspect, ns.DEFAULTS.aspect); eq(ns.db.alpha, ns.DEFAULTS.alpha); eq(ns.db.ctMove, false)
  eq(ns.db.selftestBackup, nil)
  ok(not ns.selfTestTimer:IsShown(), "no timer left")
  -- a backup lost some other way does not lock the test either
  M.printed = {}
  ns.SelfTest()
  drive(ns, 2)
  ns.db.selftestBackup = nil
  drive(ns)
  ok(not ns.SelfTestRunning(), "ended")
  ok(printed(ns.L.stNoErrors), table.concat(M.printed, "\n"))
  SlashCmdList.VERTICROP("selftest stop")
  ok(printed(ns.L.stNotRunning))
end)

test("the steps print nothing in chat, only the test's own lines", function()
  local ns = M.load({ selfText = false }) -- the game's self combat text off: steps would say so
  M.printed = {}
  ns.SelfTest()
  drive(ns)
  for _, l in ipairs(M.printed) do
    ok(not l:find(ns.L.msgRecOn, 1, true) and not l:find(ns.L.msgCTOff, 1, true)
      and not l:find(ns.L.msgRecOff, 1, true), "chat line from a step: " .. l)
  end
  eq(#M.printed, 1 + 3 + 1, table.concat(M.printed, "\n")) -- start, 10/20/30 of 35, done
  -- outside the test the lines are back
  ns.SetCombatTextMove(true)
  ok(printed(ns.L.msgCTOff), "combat text off said again outside the test")
end)

test("a self-test that runs into combat later says in combat", function()
  local ns = M.load()
  _G.InCombatLockdown = function() return false end
  ns.SelfTest()
  drive(ns, 4)
  _G.InCombatLockdown = function() return true end
  drive(ns)
  _G.InCombatLockdown = nil
  ok(printed(ns.L.stCombat), table.concat(M.printed, "\n"))
end)

test("a /reload during a recording step leaves the overlay as the player had it", function()
  local ns = M.load({ off = true })
  local idx
  for i, s in ipairs(ns.SelfTestSteps()) do if s.name == "rec in 9x16" then idx = i end end
  ns.SelfTest()
  drive(ns, idx - 1)
  eq(ns.db.rec, true, "the step is on"); eq(ns.db.enabled, true)
  ns = M.load({ db = VertiCropDB, reload = true, off = true })
  eq(ns.db.enabled, false); eq(ns.db.rec, false)
  ok(printed(ns.L.stCut))
end)

test("a combat text box open before the self-test is open again after it", function()
  local ns = M.load()
  ns.ToggleOptions(true)
  ns.ToggleTextMover(true)
  ok(VertiCropTextMover:IsShown())
  ns.SelfTest()
  for _ = 1, #ns.SelfTestSteps() + 1 do ns.selfTestTimer.scripts.OnUpdate(ns.selfTestTimer, 0.6) end
  ok(not ns.SelfTestRunning(), "finished")
  ok(VertiCropOptions:IsShown() and VertiCropTextMover:IsShown(), "window and box are back")
  eq(ns.db.rec, false); eq(ns.db.ctMove, true)
end)

test("the mode row step runs without error and leaves no recording mode behind", function()
  local ns = M.load()
  local step
  for _, s in ipairs(ns.SelfTestSteps()) do if s.name:find("mode row", 1, true) then step = s end end
  ok(step, "the self-test has a mode row step")
  step.fn(ns.db)
  eq(ns.db.rec, false); eq(ns.db.enabled, false); eq(ns.Mode(), "off")
end)

test("Chinese joins two sentences without a space, the others with one", function()
  local ns = M.load({ locale = "zhCN", off = true, compartment = true })
  eq(ns.SEP, "")
  ok(M.printed[1]:find(ns.L.msgFirst .. ns.L.msgMenu, 1, true), M.printed[1])
  ns.SayRecHow()
  ok(M.printed[#M.printed]:find(ns.L.msgRecOn .. ns.L.msgRecNoKey, 1, true), M.printed[#M.printed])
  eq(M.load().SEP, " ")
end)

test("the low-resolution warning stays out of the self-test, also on a laptop screen", function()
  local ns = M.load({ off = true, phys = { 1366, 768 } })
  M.printed = {}
  ns.SelfTest()
  drive(ns)
  ok(not printed(ns.L.cropSoft:format(2.5)), table.concat(M.printed, "\n"))
  -- outside the test it comes, once
  ns.Set("enabled", false); ns.Set("enabled", true)
  ok(printed(ns.L.cropSoft:format(2.5)), "said outside the test")
end)

-- CLAUDE.md: every setting gets a step; a key only in KEYS would never be tried in game
test("every self-test setting is changed by at least one step", function()
  local ns = M.load()
  local flipped = { aspect = "1x1", platform = "reels", alpha = 35, ctX = 0.2, ctY = 0.3 }
  local changed = {}
  for _, base in ipairs({ {}, flipped }) do
    for _, step in ipairs(ns.SelfTestSteps()) do
      for k, v in pairs(ns.DEFAULTS) do
        if type(v) == "boolean" and base == flipped then ns.db[k] = not v else ns.db[k] = base[k] or v end
      end
      if ns.OptionsShown() then ns.ToggleOptions(false) end
      local before = {}
      for k in pairs(ns.DEFAULTS) do before[k] = ns.db[k] end
      ns.quiet = true
      step.fn(ns.db)
      ns.quiet = false
      for k in pairs(ns.DEFAULTS) do if ns.db[k] ~= before[k] then changed[k] = true end end
    end
  end
  for _, k in ipairs(ns.SELFTEST_KEYS) do ok(changed[k] or ns.SELFTEST_SKIP[k], "no step changes " .. k) end
end)

test("the self-test does not start in recording mode (zones and windows would be in the clip)", function()
  local ns = M.load({ off = true })
  VertiCrop_ToggleRec()
  M.printed = {}
  ns.SelfTest()
  ok(not ns.SelfTestRunning())
  ok(printed(ns.L.stRecFirst), table.concat(M.printed, "\n"))
  eq(ns.Mode(), "rec", "recording mode untouched")
  VertiCrop_ToggleRec() -- ended: the test runs
  ns.SelfTest()
  ok(ns.SelfTestRunning())
end)

test("the player's own action during the self-test ends it first, then applies", function()
  local ns = M.load({ off = true })
  ns.SelfTest()
  drive(ns, 3)
  VertiCrop_ToggleRec()
  ok(not ns.SelfTestRunning(), "the recording key ended the test")
  eq(ns.Mode(), "rec", "and recording mode is on, not undone by the next step")
  drive(ns)
  eq(ns.Mode(), "rec")
  -- a click in the settings window: the test ends, the window stays open
  VertiCrop_ToggleRec()
  ns.SelfTest()
  drive(ns, 2)
  ns.ToggleOptions(true)
  ns.SetMode("layout")
  ok(not ns.SelfTestRunning()); ok(ns.OptionsShown(), "window stays")
  eq(ns.Mode(), "layout")
  -- a platform command too
  ns.SelfTest(); drive(ns, 2)
  SlashCmdList.VERTICROP("reels")
  ok(not ns.SelfTestRunning()); eq(ns.db.platform, "reels")
end)

test("platform steps draw the zones even when the player has zones, box and labels off", function()
  local ns = M.load({ db = { zones = false, box = false, labels = false } })
  ns.PLATFORMS[3].top = "broken" -- TikTok
  ns.SelfTest()
  drive(ns)
  ok(printed("platform=tiktok"), table.concat(M.printed, "\n"))
end)

test("one broken shared function gives one line with the steps counted, not one per step", function()
  local ns = M.load()
  ns.SelfTest()
  local real = ns.Layout
  ns.Layout = function() error("layout broke") end
  M.printed = {}
  drive(ns)
  ns.Layout = real
  local n = 0
  for _, l in ipairs(M.printed) do if l:find("layout broke", 1, true) then n = n + 1 end end
  eq(n, 1, table.concat(M.printed, "\n"))
  ok(printed("layout broke") and printed("layout broke"):find(" %+%d+: "), "steps counted: " .. tostring(printed("layout broke")))
  -- more than ten different errors: ten lines and a count
  local lines = ns.SelfTestErrorLines((function()
    local e = {}
    for i = 1, 14 do e[i] = { msg = "e" .. i, steps = { "s" } } end
    return e
  end)())
  eq(#lines, 11); eq(lines[11], "... +4")
end)

test("an error while the player's settings come back is reported, never 'no errors'", function()
  local ns = M.load()
  ns.SelfTest()
  drive(ns, #ns.SelfTestSteps() - 1) -- the last step ran; the next tick ends the test
  ok(ns.SelfTestRunning())
  local real = ns.Render
  ns.Render = function() error("restore broke") end
  drive(ns)
  ns.Render = real
  ok(printed("end: ") and printed("restore broke"), table.concat(M.printed, "\n"))
  ok(not printed(ns.L.stNoErrors))
end)

test("an action the game blocked during the self-test is reported; other addons' are not", function()
  local ns = M.load()
  ns.SelfTest()
  M.fire("ADDON_ACTION_BLOCKED", "VertiCrop", "Frame:SetPoint()")
  M.fire("ADDON_ACTION_FORBIDDEN", "OtherAddon", "CastSpell()")
  drive(ns)
  ok(printed("blocked: Frame:SetPoint()"), table.concat(M.printed, "\n"))
  ok(not printed("CastSpell"))
  ok(not next(ns.selfTestTimer.events), "events dropped after the test")
end)

test("the error handler keeps our files and our taint, passes errors that only name our frames", function()
  local ns = M.load()
  local handler, passed = nil, {}
  _G.geterrorhandler = function() return handler or function(e) passed[#passed + 1] = e end end
  _G.seterrorhandler = function(h) handler = h end
  ns.SelfTest()
  handler("Interface\\AddOns\\VertiCrop\\Options.lua:3: old client path")
  handler("Blizzard_CombatText.lua:9: attempt to compare a secret number (tainted by 'VertiCrop')")
  handler("Interface/AddOns/SkinAddon/skin.lua:5: VertiCropOptions has no backdrop")
  drive(ns)
  ok(printed("old client path")); ok(printed("tainted by 'VertiCrop'"))
  eq(#passed, 1); ok(passed[1]:find("SkinAddon", 1, true))
end)

test("the self-test builds the size line, the box tooltip and the addon menu", function()
  local ns = M.load({ compartment = true })
  local names = {}
  for _, s in ipairs(ns.SelfTestSteps()) do names[s.name] = true end
  ok(names["addon menu: tooltip and clicks"], "addon menu step on Mainline")
  local realSize, realTip = ns.SizeLine, ns.TouchMoverTip
  ns.SizeLine = function() error("size line broke") end
  ns.TouchMoverTip = function() error("box tip broke") end
  ns.SelfTest(); drive(ns)
  ns.SizeLine, ns.TouchMoverTip = realSize, realTip
  ok(printed("size line broke")); ok(printed("box tip broke"))
  ok(not ns.OptionsShown(), "the menu click's window closed again")
  ns = M.load()
  for _, s in ipairs(ns.SelfTestSteps()) do ok(not s.name:find("addon menu", 1, true), "no menu on Classic") end
end)

test("every step refreshes the hidden settings window in its own state (an error only in 16:9 is found)", function()
  local ns = M.load() -- the window never opened: the first test after login
  local real = ns.KeyName
  ns.KeyName = function(b)
    if ns.db.aspect == "16x9" then error("refresh broke in 16:9") end
    return real(b)
  end
  ns.SelfTest()
  drive(ns)
  ns.KeyName = real
  local line = printed("refresh broke in 16:9") or ""
  ok(line:find("aspect=16:9", 1, true), "named after the 16:9 step: " .. table.concat(M.printed, "\n"))
end)

test("an error in a script the end of the test runs (the window's OnShow) is reported, not lost", function()
  local handler
  local passed = {}
  local ns = M.load()
  _G.geterrorhandler = function() return handler or function(e) passed[#passed + 1] = e end end
  _G.seterrorhandler = function(h) handler = h end
  ns.ToggleOptions(true) -- open before the test: it opens again at the end
  local win = VertiCropOptions
  local show = win.scripts.OnShow
  ns.SelfTest()
  drive(ns, #ns.SelfTestSteps() - 1)
  -- in the game an error inside a script started by Show() goes to the error handler
  win.scripts.OnShow = function(self)
    geterrorhandler()("Interface/AddOns/VertiCrop/Options.lua:1: onshow broke")
    return show(self)
  end
  drive(ns)
  ok(printed("end: ") and printed("onshow broke"), table.concat(M.printed, "\n"))
  ok(not printed(ns.L.stNoErrors))
  eq(#passed, 0, "not passed on to BugSack as another addon's error")
  _G.geterrorhandler, _G.seterrorhandler = nil, nil
end)

test("a restore that fails keeps the backup: the next login tries again", function()
  local ns = M.load()
  ns.SelfTest()
  drive(ns, 2)
  local real = ns.Validate
  ns.Validate = function() error("validate broke") end
  ns.SelfTest(true)
  ns.Validate = real
  ok(ns.db.selftestBackup, "backup kept")
end)

test("the first failed step's stack goes to the game's handler (BugSack) at the end", function()
  local got = {}
  _G.debugstack = function() return "Interface/AddOns/VertiCrop/SelfTest.lua:99: in function <stack>" end
  local handler
  local ns = M.load()
  _G.geterrorhandler = function() return handler or function(e) got[#got + 1] = e end end
  _G.seterrorhandler = function(h) handler = h end
  local real = ns.CropEditorText -- called by the "crop values" step itself
  ns.CropEditorText = function() error("crop text broke") end
  ns.SelfTest()
  drive(ns)
  ns.CropEditorText = real
  _G.debugstack = nil
  ok(printed("crop text broke"), "named in chat")
  local found
  for _, e in ipairs(got) do if e:find("crop text broke", 1, true) and e:find("<stack>", 1, true) then found = true end end
  ok(found, "the stack reached the old handler: " .. table.concat(got, " | "))
  _G.geterrorhandler, _G.seterrorhandler = nil, nil
end)

test("the error handler knows the addon by its folder name (a copy unpacked as VertiCrop-main)", function()
  local handler
  local passed = {}
  local ns = M.load({ folder = "VertiCrop-main" })
  _G.geterrorhandler = function() return handler or function(e) passed[#passed + 1] = e end end
  _G.seterrorhandler = function(h) handler = h end
  ns.SelfTest()
  handler("Interface/AddOns/VertiCrop-main/Core.lua:5: ours broke")
  handler("Interface/AddOns/Other/Other.lua:5: theirs broke")
  handler("Interface/AddOns/Blizzard_CombatText/x.lua:1: secret number tainted by 'VertiCrop-main'")
  M.fire("ADDON_ACTION_BLOCKED", "VertiCrop-main", "Frame:Show()")
  drive(ns)
  ok(printed("ours broke"), "our error in the list")
  ok(printed("tainted by 'VertiCrop-main'"), "our taint by the folder name")
  ok(printed("blocked: Frame:Show()"), "our blocked action")
  eq(#passed, 1, "the other addon's error passed on")
  _G.geterrorhandler, _G.seterrorhandler = nil, nil
end)

test("an error our handler catches during a step keeps its stack for BugSack too", function()
  local handler
  local got = {}
  local ns = M.load()
  _G.geterrorhandler = function() return handler or function(e) got[#got + 1] = e end end
  _G.seterrorhandler = function(h) handler = h end
  _G.debugstack = function() return "<handler stack>" end
  ns.SelfTest()
  handler("Interface/AddOns/VertiCrop/Options.lua:9: script broke")
  drive(ns)
  _G.debugstack = nil
  local found
  for _, e in ipairs(got) do if e:find("script broke", 1, true) and e:find("<handler stack>", 1, true) then found = true end end
  ok(found, table.concat(got, " | "))
  _G.geterrorhandler, _G.seterrorhandler = nil, nil
end)

test("a backup that cannot be restored at login is dropped, the loading screen goes on", function()
  local ns = M.load()
  ns.db.selftestBackup = { aspect = "9x16" } -- as left by a test cut off by a crash
  local real = ns.Validate
  ns.Validate = function() error("validate broke") end
  local before = #M.printed
  ok(pcall(ns.SelfTestRecover, false), "no error at the loading screen")
  ns.Validate = real
  eq(ns.db.selftestBackup, nil)
  eq(#M.printed, before, "no 'your settings are back' when they are not")
end)

test("a window refresh error keeps the stack of the failing line; the chat shows only its message", function()
  local handler
  local got = {}
  local ns = M.load()
  _G.geterrorhandler = function() return handler or function(e) got[#got + 1] = e end end
  _G.seterrorhandler = function(h) handler = h end
  -- a real stack, so the test sees where it was taken: it must name the function that failed
  _G.debugstack = function(level) return "<refresh stack>\n" .. debug.traceback("", (level or 1) + 1) end
  local real = ns.KeyName
  local broken = function(b) -- only in the window refresh (16:9 steps), not in the key names step
    if ns.db.aspect == "16x9" then error("refresh broke") end
    return real(b)
  end
  ns.KeyName = broken
  -- the line of error() inside it, as a stack frame
  local where = "test_selftest.lua:" .. (debug.getinfo(broken, "S").linedefined + 1) .. ": in function"
  ns.SelfTest()
  drive(ns)
  ns.KeyName = real
  _G.debugstack = nil
  for _, l in ipairs(M.printed) do ok(not l:find("<refresh stack>", 1, true), "no stack in chat: " .. l) end
  ok(printed("refresh broke"), "named in chat")
  local found
  for _, e in ipairs(got) do if e:find("<refresh stack>", 1, true) and e:find(where, 1, true) then found = true end end
  ok(found, "the failing function's stack reached BugSack: " .. table.concat(got, " | "))
  _G.geterrorhandler, _G.seterrorhandler = nil, nil
end)

test("a refresh error while the settings come back: one chat line, the stack only for BugSack", function()
  local handler
  local got = {}
  local ns = M.load()
  _G.geterrorhandler = function() return handler or function(e) got[#got + 1] = e end end
  _G.seterrorhandler = function(h) handler = h end
  _G.debugstack = function() return "<end stack line 1>\n<end stack line 2>" end
  ns.ToggleOptions(true) -- open before the test: it opens again at the end
  ns.SelfTest()
  drive(ns, #ns.SelfTestSteps() - 1)
  local real = ns.KeyName
  ns.KeyName = function() error("end refresh broke") end
  drive(ns)
  ns.KeyName = real
  _G.debugstack = nil
  ok(printed("end refresh broke"), table.concat(M.printed, "\n"))
  for _, l in ipairs(M.printed) do ok(not l:find("<end stack", 1, true), "no stack in chat: " .. l) end
  local found
  for _, e in ipairs(got) do if e:find("end refresh broke", 1, true) and e:find("<end stack", 1, true) then found = true end end
  ok(found, "the stack reached BugSack: " .. table.concat(got, " | "))
  _G.geterrorhandler, _G.seterrorhandler = nil, nil
end)

test("an error with its own stack that reaches our handler keeps that stack, not the handler's", function()
  local handler
  local got = {}
  local ns = M.load()
  _G.geterrorhandler = function() return handler or function(e) got[#got + 1] = e end end
  _G.seterrorhandler = function(h) handler = h end
  _G.debugstack = function() return "<handler stack>" end
  ns.SelfTest()
  -- in the game an OnShow refresh error goes to the handler, with the failing line's stack inside
  handler("Interface/AddOns/VertiCrop/Options.lua:181: onshow refresh broke\n<failing line stack>")
  drive(ns)
  _G.debugstack = nil
  local found
  for _, e in ipairs(got) do if e:find("<failing line stack>", 1, true) then found = true end end
  ok(found, table.concat(got, " | "))
  ok(not printed("<failing line stack>"), "not in chat")
  _G.geterrorhandler, _G.seterrorhandler = nil, nil
end)

test("overlay key and right click in the addon menu during a self-test do what the player sees", function()
  for _, on in ipairs({ false, true }) do
    for name, press in pairs({ key = function() VertiCrop_Toggle() end,
      menu = function() VertiCrop_OnCompartmentClick(nil, "RightButton") end }) do
      local ns = M.load({ off = not on, compartment = true })
      ns.db.enabled = on
      ns.SelfTest()
      drive(ns, 2)
      eq(ns.db.enabled, true, "the step shows the overlay")
      press()
      eq(ns.SelfTestRunning(), false, name)
      eq(ns.db.enabled, false, name .. ": the overlay the player saw is hidden, before the test " .. tostring(on))
    end
  end
end)

test("the button on the AddOns page ends a self-test and the window stays", function()
  local ns = M.load({ settings = true })
  ns.SelfTest()
  drive(ns, 2)
  for _, o in ipairs(M.all) do
    if o.kind == "Button" and o.text == ns.L.btnOpen then M.click(o) end
  end
  eq(ns.SelfTestRunning(), false)
  ok(ns.OptionsShown(), "open")
end)

test("an error addon that keeps its own handler (BugGrabber): never 'no errors', a hint instead", function()
  local ns = M.load()
  local grab = function() end
  _G.geterrorhandler = function() return grab end
  _G.seterrorhandler = function() end -- as BugGrabber leaves it
  ns.SelfTest()
  drive(ns)
  ok(not printed(ns.L.stNoErrors), "no all-clear")
  ok(printed(ns.L.stBlind), "says where to look")
  local handler
  ns = M.load()
  _G.geterrorhandler = function() return handler or grab end
  _G.seterrorhandler = function(h) handler = h end
  ns.SelfTest()
  drive(ns)
  ok(printed(ns.L.stNoErrors) and not printed(ns.L.stBlind), "our handler in place: the usual line")
  _G.geterrorhandler, _G.seterrorhandler = nil, nil
end)

test("errors while drawing a step and at the end of the test reach BugSack with the failing line", function()
  local function broken() error("draw broke") end
  local where = "test_selftest.lua:" .. debug.getinfo(broken, "S").linedefined .. ": in function"
  for _, case in ipairs({ "step", "end" }) do
    local handler
    local got = {}
    local ns = M.load()
    _G.geterrorhandler = function() return handler or function(e) got[#got + 1] = e end end
    _G.seterrorhandler = function(h) handler = h end
    _G.debugstack = function(level) return "<stack>\n" .. debug.traceback("", (level or 1) + 1) end
    local real = ns.Layout
    ns.SelfTest()
    if case == "end" then
      drive(ns, 3)
      ns.Layout = broken
      ns.SelfTest(true)
    else
      ns.Layout = function(w, h, d, ...)
        if d.platform == "tiktok" then broken() end
        return real(w, h, d, ...)
      end
      drive(ns)
    end
    ns.Layout = real
    _G.debugstack = nil
    ok(printed("draw broke"), case .. ": in chat")
    for _, l in ipairs(M.printed) do ok(not l:find("<stack>", 1, true), case .. ": no stack in chat") end
    eq(#got, 1, case .. ": one error passed on")
    ok(got[1]:find("draw broke", 1, true) and got[1]:find(where, 1, true), case .. ": " .. got[1])
  end
  _G.geterrorhandler, _G.seterrorhandler = nil, nil
end)
