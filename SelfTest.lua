-- /vcrop selftest: every setting in turn for a moment, in the real game, and a list of the errors
-- with the step they came from (like /fmf selftest and /lbf selftest). The player's settings are
-- kept aside and come back at the end, on "/vcrop selftest stop", and after a /reload or logout in
-- the middle. Step names stay English: they go into bug reports.
local ADDON, ns = ...
local L = ns.L
-- the folder name: also right for a copy unpacked as "VertiCrop-main"
local OURS = "AddOns[/\\]" .. ADDON:gsub("%p", "%%%0") .. "[/\\]"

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
      -- zones, box and labels on: the player's own setting may have them off, then nothing is drawn
      add("platform=" .. p.id, function(db)
        on(db)
        db.aspect, db.platform, db.zones, db.box, db.labels = "9x16", p.id, true, true, true
      end)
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
    -- the line beside the frame that says how to end it
    add("rec at 100 %", function(db)
      on(db)
      db.aspect, db.alpha = "9x16", 100
      ns.Set("rec", true)
    end)
    add("chat words: rec on, rec off, layout, off", function(db)
      on(db)
      for _, w in ipairs({ "rec on", "rec off", "layout", "off" }) do SlashCmdList.VERTICROP(w) end
    end)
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
    add("combat text box and its tooltip", function(db)
      on(db)
      ns.ToggleTextMover(true)
      if ns.TouchMoverTip then ns.TouchMoverTip() end
    end)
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
    add("key names and the AddOns page text", function()
      ns.KeyLine("VERTICROP_TOGGLE")
      ns.KeyLine("VERTICROP_REC")
      ns.KeyLine("VERTICROP_OPTIONS")
      ns.PanelText()
    end)
    add("chat line after a size change", function(db)
      on(db)
      local w, h = ns.PhysicalSize()
      if w then ns.SizeLine(w, h) end
    end)
    -- the addon menu at the minimap (Retail, Forever): tooltip and both clicks
    if _G.AddonCompartmentFrame then
      add("addon menu: tooltip and clicks", function(db)
        on(db)
        VertiCrop_OnCompartmentEnter(nil, UIParent)
        VertiCrop_OnCompartmentLeave()
        VertiCrop_OnCompartmentClick(nil, { buttonName = "LeftButton" })
        VertiCrop_OnCompartmentClick(nil, "RightButton")
      end)
    end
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

  -- one entry per error message with the steps it came from: a broken shared function (Render,
  -- the window) gives one line, not one per step
  local function Add(r, name, msg, stack)
    msg = tostring(msg)
    -- an error that carries its stack (the window refresh): the first line for the chat, the
    -- stack for BugSack; the embedded stack is the failing line's: it wins
    local first, rest = msg:match("^([^\n]*)\n(.+)$")
    if first then msg, stack = first, rest end
    local e = r.seen[msg]
    if not e then
      e = { msg = msg, steps = {}, named = {} }
      r.seen[msg] = e
      r.errors[#r.errors + 1] = e
    end
    if stack and not r.stack then r.stack = msg .. "\n" .. stack end
    if not e.named[name] then
      e.named[name] = true
      e.steps[#e.steps + 1] = name
    end
  end

  -- an error of the running step
  local function Note(msg, where, stack)
    if not run then return end
    local step = run.steps[run.i]
    Add(run, where or (step and step.name) or "start", msg, stack)
  end

  -- pcall that also gives the failing line's stack: ok, message, stack (debugstack is missing on
  -- no client we know, but the test must not depend on it)
  local function Guard(f, ...)
    local a, b = ... -- Lua 5.1's xpcall passes no arguments
    local stack
    local ok, err = xpcall(function() return f(a, b) end, function(e)
      stack = debugstack and debugstack(2) or nil
      return e
    end)
    return ok, err, stack
  end

  local MAX_LINES = 10 -- a flooded chat hides the header; the rest is counted
  local function ErrorLines(errors)
    local out = {}
    for i, e in ipairs(errors) do
      if i > MAX_LINES then
        out[#out + 1] = ("... +%d"):format(#errors - MAX_LINES)
        break
      end
      local names = {}
      for j = 1, math.min(3, #e.steps) do names[j] = e.steps[j] end
      local where = table.concat(names, ", ")
      if #e.steps > 3 then where = where .. (" +%d"):format(#e.steps - 3) end
      out[#out + 1] = where .. ": " .. e.msg
    end
    return out
  end
  ns.SelfTestErrorLines = ErrorLines

  -- the window and the combat text box belong to single steps
  local function Tidy()
    if ns.TextMoverShown and ns.TextMoverShown() then ns.ToggleTextMover(false) end
    if ns.HideCopy then ns.HideCopy() end
  end

  local function Draw()
    ns.Render()
    if ns.ApplyCombatText then ns.ApplyCombatText() end
  end

  local function Finish(stopped, keepWindow)
    local db = ns.db
    -- the test ends here whatever fails below: never "already running" without a timer
    local r = run
    run = nil
    ns.quiet = false
    timer:Hide()
    -- the player's own state comes back; an error here goes into the list too ("end"), the summary
    -- must not say "no errors" over a half-restored screen
    local function AddEnd(err, stack) Add(r, "end", err, stack) end
    r.endErrors = AddEnd -- for our handler: errors in scripts the restore runs (OnShow)
    local function Try(f, ...)
      local ok, err, stack = Guard(f, ...)
      if not ok then AddEnd(err, stack) end
    end
    Try(Tidy)
    -- a failed restore keeps the backup: the next login or /reload tries again
    local restored = pcall(Restore, db, db.selftestBackup)
    if restored then db.selftestBackup = nil else Try(Restore, db, db.selftestBackup) end
    if keepWindow then r.window = true end
    if ns.OptionsShown and ns.OptionsShown() ~= r.window then Try(ns.ToggleOptions, r.window) end
    -- the combat text box was open before the test: open again (never in recording mode)
    if r.mover and r.window and ns.ToggleTextMover then Try(ns.ToggleTextMover, true) end
    Try(Draw)
    Try(ns.CheckSize) -- a size change during the test: with the player's format
    -- errors from scripts the restore ran (the window's OnShow) still came to our handler; now
    -- the handler from before the test comes back, only if ours is still the current one (an
    -- addon that set its own during the test keeps it)
    r.closing = true
    if r.oldHandler and seterrorhandler and geterrorhandler and geterrorhandler() == r.handler then
      seterrorhandler(r.oldHandler)
    end
    -- the first error with its stack goes to BugSack (the chat lines carry no stack)
    if r.stack and r.oldHandler then pcall(r.oldHandler, r.stack) end
    if r.blockEvents then timer:UnregisterAllEvents() end
    local done, total = r.i - 1, #r.steps
    if not stopped then done = total end
    local where = r.combat and L.stCombat or L.stNoCombat
    local secs = math.floor(r.time + 0.5)
    local errors = r.errors
    if stopped then
      ns.Say(L.stStopped:format(done, total, secs, where))
    else
      ns.Say(L.stDone:format(done, total, secs, where) .. (#errors == 0 and not r.blind and (ns.SEP .. L.stNoErrors) or ""))
    end
    if #errors > 0 then
      ns.Say(L.stErrors)
      for _, line in ipairs(ErrorLines(errors)) do print(line) end
    end
    if r.blind then ns.Say(L.stBlind) end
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
    local ok, err, stack = Guard(Tidy)
    if not ok then Note(err, nil, stack) end
    Restore(db, db.selftestBackup)
    if ns.OptionsShown and ns.OptionsShown() then pcall(ns.ToggleOptions, false) end
    ns.inStep = true -- what a step does is not the player's action (see ns.PlayerAction)
    -- the first error keeps its stack, handed to BugSack at the end
    ok, err, stack = Guard(step.fn, db)
    ns.inStep = false
    if not ok then Note(err, nil, stack) end
    ns.Validate(db)
    ok, err, stack = Guard(Draw)
    if not ok then Note(err, nil, stack) end
    if ns.RefreshOptions then
      ok, err, stack = Guard(ns.RefreshOptions, true)
      if not ok then Note(err, nil, stack) end
    end
    ns.quiet = false
    run.wait = 0
    timer:Show()
  end

  timer:SetScript("OnEvent", function(_, _, addon, what)
    if run and addon == ADDON then Note("blocked: " .. tostring(what)) end
  end)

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

  -- keepWindow: the player stopped it from the settings window, which stays open
  function ns.SelfTest(stop, keepWindow)
    if stop then
      if run then Finish(true, keepWindow) else ns.Say(L.stNotRunning) end
      return
    end
    if run then ns.Say(L.stRunning) return end
    -- the steps show zones, the windows and the combat text box: not in a running clip
    if ns.Mode() == "rec" then ns.Say(L.stRecFirst) return end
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
      local this = run
      -- after the test (if another addon wrapped this handler) it only passes errors on
      run.handler = function(e, ...)
        -- our files, or Blizzard code tainted by us (secret values); not another addon's error
        -- that only names one of our frames
        local s = tostring(e)
        local mine = s:find(OURS) or s:find("'" .. ADDON .. "'", 1, true)
        -- the erroring code is still on the stack here (that is how BugSack gets it)
        if mine and run then return Note(e, nil, debugstack and debugstack(2) or nil) end
        -- while Finish restores the player's state (run is already nil)
        if mine and this.endErrors and not this.closing then return this.endErrors(e, debugstack and debugstack(2) or nil) end
        if old then return old(e, ...) end
      end
      seterrorhandler(run.handler)
      -- BugGrabber (BugSack) replaces seterrorhandler with an empty function: then errors in
      -- frame scripts reach only that addon, and the summary must not say "no errors"
      run.blind = geterrorhandler() ~= run.handler
    end
    -- an action the game blocked comes as an event, not as a Lua error
    for _, ev in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
      if pcall(timer.RegisterEvent, timer, ev) then run.blockEvents = true end
    end
    -- the window built (hidden) before step 1: every step refreshes it in its own state, also on
    -- the first test after login
    if ns.BuildOptions then
      local ok, err, stack = Guard(ns.BuildOptions)
      if not ok then Note(err, "build", stack) end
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
    -- a backup that cannot be restored must not break every loading screen: dropped then
    local restored = pcall(Restore, db, db.selftestBackup)
    db.selftestBackup = nil
    if not reloading then db.enabled, db.rec = false, false end
    pcall(Draw)
    if restored then ns.Say(L.stCut) end -- "your settings are back" only when they are
  end

end
