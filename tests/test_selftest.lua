local M, test, eq, ok = T.M, T.test, T.eq, T.ok

-- run the timer until the test ends (or n steps)
local function drive(ns, n)
  local t = ns.selfTestTimer
  local i = 0
  while t:IsShown() and (not n or i < n) do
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
