-- /vcrop selftest: every setting in turn for a moment, in the real game, and a list of the errors
-- with the step they came from (like /fmf selftest and /lbf selftest). The player's settings are
-- kept aside and come back at the end, on "/vcrop selftest stop", and after a /reload or logout in
-- the middle. Step names stay English: they go into bug reports.
local _, ns = ...
local L = ns.L

do
  local STEP = 0.5 -- seconds per step: the overlay is drawn and the combat text shift applied
  -- every saved setting a step may change; ns.DEFAULTS keys not here must be in SKIP with a reason
  local KEYS = { "enabled", "rec", "aspect", "platform", "zones", "box", "grid", "labels", "alpha",
    "ctMove", "ctX", "ctY" }
  local SKIP = {}
  ns.SELFTEST_KEYS, ns.SELFTEST_SKIP = KEYS, SKIP
  local NIL = "__nil"

  local function Save(db)
    local b = {}
    for _, k in ipairs(KEYS) do
      if db[k] == nil then b[k] = NIL else b[k] = db[k] end
    end
    return b
  end

  -- only the KEYS, only when there is a backup (a hand-edited or missing one must not break the test)
  local function Restore(db, b)
    if type(b) == "table" then
      for _, k in ipairs(KEYS) do
        local v = b[k]
        if v == NIL then db[k] = nil elseif v ~= nil then db[k] = v end
      end
    end
    ns.Validate(db)
  end

  local function Steps()
    local steps = {}
    local function add(name, fn) steps[#steps + 1] = { name = name, fn = fn } end
    local function on(db) db.enabled, db.rec = true, false end
    -- the overlay in every format and for every platform
    for _, a in ipairs(ns.ASPECTS) do
      add("aspect=" .. a.short, function(db) on(db) db.aspect = a.id end)
    end
    for _, p in ipairs(ns.PLATFORMS) do
      add("platform=" .. p.id, function(db) on(db) db.aspect, db.platform = "9x16", p.id end)
    end
    for _, k in ipairs({ "zones", "box", "grid", "labels" }) do
      add(k .. " flipped", function(db) on(db) db.aspect = "9x16" db[k] = not db[k] end)
    end
    add("zones and box off (platforms greyed)", function(db) on(db) db.zones, db.box = false, false end)
    add("alpha=0", function(db) on(db) db.alpha = 0 end)
    add("alpha=100", function(db) on(db) db.alpha = 100 end)
    -- recording mode through the same path as the checkbox and the key
    for _, id in ipairs({ "9x16", "1x1", "16x9" }) do
      add("rec in " .. id, function(db) on(db) db.aspect = id ns.Set("rec", true) end)
    end
    add("recording key twice", function(db)
      on(db)
      VertiCrop_ToggleRec()
      VertiCrop_ToggleRec()
    end)
    -- the game's own combat text, moved (only the shift of the whole frame, see TextMover.lua)
    add("ctMove on", function(db) on(db) ns.SetCombatTextMove(true) end)
    for _, v in ipairs({ { "ctX", -0.5 }, { "ctX", 0.5 }, { "ctY", 0 }, { "ctY", 1 } }) do
      add(v[1] .. "=" .. v[2], function(db) on(db) db.ctMove = true db[v[1]] = v[2] end)
    end
    add("ctMove off", function(db) on(db) ns.SetCombatTextMove(false) end)
    add("combat text box", function(db) on(db) ns.ToggleTextMover(true) end)
    -- the settings window, every tooltip, the copy box
    add("settings window and tooltips", function(db)
      on(db)
      ns.ToggleOptions(true)
      ns.TouchTooltips()
    end)
    add("settings window in 1:1, tooltips", function(db)
      on(db)
      db.aspect = "1x1"
      ns.ToggleOptions(true)
      ns.TouchTooltips()
    end)
    -- the mode row, through the same path as its buttons
    add("mode row: off, layout, recording, off", function(db)
      on(db)
      ns.ToggleOptions(true)
      ns.SetMode("off")
      ns.SetMode("layout")
      ns.SetMode("rec")
      ns.SetMode("off")
    end)
    add("copy box", function(db)
      on(db)
      ns.ToggleOptions(true)
      ns.ShowCopy(true) -- without the keyboard focus: the test may run in combat
    end)
    -- the texts built from the screen size and the key bindings
    add("crop values in every format", function(db)
      on(db)
      for _, a in ipairs(ns.ASPECTS) do
        db.aspect = a.id
        ns.CropText()
        ns.CropEditorText()
      end
    end)
    add("key names", function()
      ns.KeyLine("VERTICROP_TOGGLE")
      ns.KeyLine("VERTICROP_REC")
      ns.KeyLine("VERTICROP_OPTIONS")
    end)
    add("window size check", function(db) on(db) ns.CheckSize() end)
    -- where trouble is most likely: many things at once, at the ends of the ranges
    add("everything on, TikTok, darkest", function(db)
      on(db)
      db.aspect, db.platform, db.alpha = "9x16", "tiktok", 100
      db.zones, db.box, db.grid, db.labels = true, true, true, true
    end)
    add("only the frame, no darkening", function(db)
      on(db)
      db.zones, db.box, db.grid, db.labels, db.alpha = false, false, false, false, 0
    end)
    add("4:5 recording, combat text moved", function(db)
      on(db)
      db.aspect, db.ctMove, db.ctX, db.ctY = "4x5", true, 0.3, 0.2
      ns.Set("rec", true)
    end)
    return steps
  end
  ns.SelfTestSteps = Steps

  local run -- the running test, or nil
  local timer = CreateFrame("Frame")
  timer:Hide()
  ns.selfTestTimer = timer

  local function Note(msg)
    if not run then return end
    local step = run.steps[run.i]
    local line = (step and step.name or "start") .. ": " .. tostring(msg)
    if not run.seen[line] then
      run.seen[line] = true
      run.errors[#run.errors + 1] = line
    end
  end

  -- the window and the combat text box belong to single steps
  local function Tidy()
    if ns.TextMoverShown and ns.TextMoverShown() then ns.ToggleTextMover(false) end
    if _G.VertiCropCopy then VertiCropCopy:Hide() end
  end

  local function Draw()
    ns.Render()
    if ns.ApplyCombatText then ns.ApplyCombatText() end
  end

  local function Finish(stopped)
    local db = ns.db
    -- the test ends here whatever fails below: never "already running" without a timer
    local r = run
    run = nil
    ns.quiet = false
    timer:Hide()
    -- the handler from before the test comes back only if ours is still the current one: an addon
    -- that set its own during the test keeps it
    if r.oldHandler and seterrorhandler and geterrorhandler and geterrorhandler() == r.handler then
      seterrorhandler(r.oldHandler)
    end
    pcall(Tidy)
    Restore(db, db.selftestBackup)
    db.selftestBackup = nil
    if ns.OptionsShown and ns.OptionsShown() ~= r.window then pcall(ns.ToggleOptions, r.window) end
    -- the combat text box was open before the test: open again (never in recording mode)
    if r.mover and r.window and ns.ToggleTextMover then pcall(ns.ToggleTextMover, true) end
    pcall(Draw)
    local done, total = r.i - 1, #r.steps
    if not stopped then done = total end
    local where = r.combat and L.stCombat or L.stNoCombat
    local secs = math.floor(r.time + 0.5)
    local errors = r.errors
    if stopped then
      ns.Say(L.stStopped:format(done, total, secs, where))
    else
      ns.Say(L.stDone:format(done, total, secs, where) .. (#errors == 0 and (ns.SEP .. L.stNoErrors) or ""))
    end
    if #errors > 0 then
      ns.Say(L.stErrors)
      for _, e in ipairs(errors) do print(e) end
    end
  end

  local function Next()
    if not run then return end
    local db = ns.db
    run.i = run.i + 1
    local step = run.steps[run.i]
    if not step then return Finish(false) end
    if run.i > 1 and (run.i - 1) % 10 == 0 then
      ns.Say(L.stProgress:format(run.i - 1, #run.steps))
    end
    -- "in combat" when any step ran in combat, not only the first
    if InCombatLockdown and InCombatLockdown() == true then run.combat = true end
    -- back to the player's settings, the window closed, then this step's values on top; no chat
    -- lines from the steps (recording mode on/off, combat text off)
    ns.quiet = true
    local ok, err = pcall(Tidy)
    if not ok then Note(err) end
    Restore(db, db.selftestBackup)
    if ns.OptionsShown and ns.OptionsShown() then pcall(ns.ToggleOptions, false) end
    ok, err = pcall(step.fn, db)
    if not ok then Note(err) end
    ns.Validate(db)
    ok, err = pcall(Draw)
    if not ok then Note(err) end
    if ns.RefreshOptions then
      ok, err = pcall(ns.RefreshOptions)
      if not ok then Note(err) end
    end
    ns.quiet = false
    run.wait = 0
    timer:Show()
  end

  timer:SetScript("OnUpdate", function(self, elapsed)
    if not run then self:Hide() return end
    run.wait = run.wait + (elapsed or 0)
    run.time = run.time + (elapsed or 0)
    if run.wait >= STEP then
      self:Hide()
      Next()
    end
  end)

  function ns.SelfTestRunning() return run ~= nil end

  function ns.SelfTest(stop)
    if stop then
      if run then Finish(true) else ns.Say(L.stNotRunning) end
      return
    end
    if run then ns.Say(L.stRunning) return end
    local db = ns.db
    db.selftestBackup = Save(db)
    run = { steps = Steps(), i = 0, errors = {}, seen = {}, time = 0, wait = 0,
      combat = InCombatLockdown and InCombatLockdown() == true or false,
      window = ns.OptionsShown and ns.OptionsShown() or false,
      mover = ns.TextMoverShown and ns.TextMoverShown() or false }
    -- errors in our frame scripts (the overlay, tooltips) go into the list too; other addons'
    -- errors go on to the game's handler (BugSack) as usual
    if geterrorhandler and seterrorhandler then
      local old = geterrorhandler()
      run.oldHandler = old
      -- after the test (if another addon wrapped this handler) it only passes errors on
      run.handler = function(e, ...)
        if run and tostring(e):find("VertiCrop", 1, true) then return Note(e) end
        if old then return old(e, ...) end
      end
      seterrorhandler(run.handler)
    end
    ns.Say(L.stStart:format(#run.steps, math.ceil(#run.steps * STEP)))
    Next()
  end

  -- a test cut off by a /reload or logout: the player's settings come back; after a login (not a
  -- reload) the overlay and recording mode stay off, like at every login. Called by Core.lua on the
  -- first PLAYER_ENTERING_WORLD, after it set enabled/rec (one handler, so the order is fixed)
  function ns.SelfTestRecover(reloading)
    local db = ns.db
    if run or not db or type(db.selftestBackup) ~= "table" then return end
    Restore(db, db.selftestBackup)
    db.selftestBackup = nil
    if not reloading then db.enabled, db.rec = false, false end
    pcall(Draw)
    ns.Say(L.stCut)
  end

end
