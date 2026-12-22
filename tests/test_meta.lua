local M, test, eq, ok = T.M, T.test, T.eq, T.ok

local function tocField(name)
  return M.read("VertiCrop.toc"):match("## " .. name:gsub("%-", "%%-") .. ":%s*([^\r\n]+)")
end

test("version is the same in the TOC, Core.lua and the changelog", function()
  local ns = M.load()
  eq(tocField("Version"), ns.VERSION, "TOC")
  eq(M.read("CHANGELOG.md"):match("%*%*VertiCrop ([%d%.]+)%*%*"), ns.VERSION, "CHANGELOG")
end)

test("TOC: Forever and the other game versions, notes in every language", function()
  local versions = {}
  for v in tocField("Interface"):gmatch("%d+") do versions[v] = true end
  ok(versions["16001"], "WoW Forever")
  ok(versions["16002"], "WoW Forever PTR 1.60.2")
  ok(versions["120200"], "Retail 12.2.0 (format 12.2.0 = 120200, as 12.1.7 = 120107)")
  ok(versions["11509"] and versions["50504"], "Classic Era and Mists Classic")
  for _, loc in ipairs({ "deDE", "esES", "esMX", "frFR", "ruRU", "koKR", "ptBR", "zhCN", "zhTW" }) do
    ok(tocField("Notes-" .. loc), "Notes-" .. loc)
  end
  ok(#M.tocFiles() == 5)
end)

test("TOC title: green like the icon and the chat prefix, the plain name inside", function()
  local title = tocField("Title")
  eq(title, "|cff5be37dVertiCrop|r")
  eq((title:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")), "VertiCrop", "sorts as VertiCrop")
  ok(M.read("Core.lua"):find('ns.NAME = "|cff5be37dVertiCrop|r"', 1, true), "ns.NAME in the same green")
  ok(M.read("Core.lua"):find('PREFIX = ns.NAME .. ": "', 1, true), "chat prefix uses ns.NAME")
  for line in M.read("Core.lua"):gmatch("[^\n]+") do
    ok(not line:find('SetText%("VertiCrop'), "Core.lua: plain gold name: " .. line)
  end
  local opt = M.read("Options.lua") -- headings stay gold, like Blizzard's and Full Mana Forever's
  ok(opt:find('Text(win, "GameFontNormalLarge", "VertiCrop |cff8a93a6"', 1, true), "window title gold")
  ok(opt:find('Text(panel, "GameFontNormalLarge", "VertiCrop")', 1, true), "AddOns panel heading gold")
  ok(not M.read("VertiCrop.toc"):find("## Title%-"), "no localized titles to colour")
end)

test("own icon: TOC points to icon.tga, 64x64 uncompressed 32-bit", function()
  eq(tocField("IconTexture"), "Interface\\AddOns\\VertiCrop\\icon")
  local h = M.read("icon.tga"):sub(1, 18)
  eq(h:byte(3), 2, "uncompressed true color")
  eq(h:byte(13) + 256 * h:byte(14), 64); eq(h:byte(15) + 256 * h:byte(16), 64)
  eq(h:byte(17), 32, "bits per pixel")
end)

test("plain Lua 5.1, no globals leak besides the documented ones", function()
  local allowed = T.ALLOWED_GLOBALS
  -- earlier tests may have left globals (also an addon leak, run before): back to the start
  for k in pairs(_G) do if T.G0 and not T.G0[k] then _G[k] = nil end end
  local before = {}
  M.reset()
  for k in pairs(_G) do before[k] = true end
  -- every new global the addon writes, also one set back to nil later
  local written = {}
  setmetatable(_G, { __newindex = function(t, k, v) if v ~= nil then written[k] = true end; rawset(t, k, v) end })
  local ns = M.load()
  -- not only the load: every control of the window, the boxes, the commands, a whole self-test
  ns.ToggleOptions(true)
  for _, o in ipairs(M.all) do
    local p = o.parent
    while p and p ~= VertiCropOptions do p = p.parent end
    if p and (o.kind == "Button" or o.kind == "CheckButton") and o ~= nil then
      if o.scripts.OnEnter then o.scripts.OnEnter(o) end
      M.click(o)
      if not ns.OptionsShown() then ns.ToggleOptions(true) end
    end
  end
  ns.ShowCopy(true); ns.ToggleTextMover(true); ns.ToggleTextMover(false)
  for _, c in ipairs({ "", "rec", "rec", "opt", "px", "9:16", "tiktok", "nonsense", "reset" }) do
    SlashCmdList.VERTICROP(c)
  end
  M.fire("DISPLAY_SIZE_CHANGED"); ns.sizeWatch.scripts.OnUpdate(ns.sizeWatch, 2)
  ns.SelfTest()
  local t = ns.selfTestTimer
  for i = 1, 500 do
    if not t:IsShown() then break end
    t.scripts.OnUpdate(t, 0.5)
  end
  ok(not t:IsShown(), "the self-test ends")
  setmetatable(_G, T.GLOBALS_MT) -- the runner's recorder of addon writes again
  for k in pairs(_G) do written[k] = written[k] or not before[k] end
  for k in pairs(written) do
    if not before[k] and not allowed[k] then error("leaked global " .. k) end
  end
end)

test("every game version ticked on CurseForge has its interface number in the TOC", function()
  local versions = {}
  for v in tocField("Interface"):gmatch("%d+") do versions[v] = true end
  for _, gv in ipairs({ "12.1.7", "12.1.5", "1.60.1", "1.15.9", "2.5.6", "3.4.5", "3.80.2", "4.4.2", "5.5.4" }) do
    local a, b, c = gv:match("(%d+)%.(%d+)%.(%d+)")
    local n = tostring(a * 10000 + b * 100 + c)
    ok(versions[n], gv .. " -> " .. n)
  end
end)

-- the never-rules of CLAUDE.md, read from the code itself (the mock catches only what runs)
test("code: nothing written on Blizzard's CombatText, no hooks, no CVars set, the game's options never closed", function()
  local allowedCT = { CreateAnimationGroup = true, GetFrameStrata = true, SetFrameStrata = true,
    GetEffectiveScale = true }
  for _, f in ipairs(M.tocFiles()) do
    if f:match("%.lua$") then
      for line in M.read(f):gmatch("[^\n]+") do
        local code = line:gsub("%-%-.*$", "")
        for _, bad in ipairs({ "SetCVar", "hooksecurefunc", "HideUIPanel", "SettingsPanel:Hide",
          "InterfaceOptionsFrame:Hide", "CombatText:", "CombatText%.%a" }) do
          ok(not code:find(bad), f .. ": '" .. bad .. "' in: " .. line)
        end
        -- the game's options panels are only looked at (IsShown), never driven, also not by alias
        for name, m in code:gmatch("(%f[%w_][%a_]*%f[^%w_])[:%.](%a+)") do
          if name == "SettingsPanel" or name == "InterfaceOptionsFrame" then
            ok(m == "IsShown", f .. ": " .. name .. "." .. m .. " in: " .. line)
          end
          if name == "Settings" then
            ok(m:find("^Register"), f .. ": Settings." .. m .. " in: " .. line)
          end
        end
        ok(not code:find("=%s*_?G?%.?SettingsPanel%s*$") and not code:find("=%s*SettingsPanel[%s,;)]"),
          f .. ": SettingsPanel kept in a variable in: " .. line)
        if f == "TextMover.lua" then
          for m in code:gmatch("[^%w_]ct:(%a+)") do ok(allowedCT[m], "TextMover.lua: ct:" .. m .. " in: " .. line) end
        end
      end
    end
  end
end)

test("the test runner loads every tests/test_*.lua", function()
  local runner = M.read("tests/run.lua")
  local p = io.popen("ls " .. M.ROOT .. "tests")
  if not p then return end
  for f in p:read("*a"):gmatch("[^\n]+") do
    if f:match("^test_.*%.lua$") then ok(runner:find('"' .. f .. '"', 1, true), "tests/run.lua does not load " .. f) end
  end
  p:close()
end)

-- what goes into the player's zip is written twice: the packager's list and the zip command
test("zip contents: .pkgmeta and the CLAUDE.md zip command leave out the same files; nothing new ships", function()
  local pk = {}
  for item in M.read(".pkgmeta"):match("ignore:(.*)$"):gmatch("%-%s*(%S+)") do pk[item] = true end
  local cmd = M.read("CLAUDE.md"):match("git archive[^`]*")
  ok(cmd, "zip command in CLAUDE.md")
  local cl = {}
  for item in cmd:gmatch("':!([^']+)'") do cl[item] = true end
  pk[".pkgmeta"] = true -- the packager never ships its own file
  for k in pairs(pk) do ok(cl[k], k .. " is left out by .pkgmeta but not by the zip command") end
  for k in pairs(cl) do ok(pk[k], k .. " is left out by the zip command but not by .pkgmeta") end
  local ships = { ["Bindings.xml"] = true, ["CHANGELOG.md"] = true, ["Core.lua"] = true, LICENSE = true,
    ["Locale.lua"] = true, ["Options.lua"] = true, ["README.md"] = true, ["SelfTest.lua"] = true,
    ["TextMover.lua"] = true, ["VertiCrop.toc"] = true, ["icon.tga"] = true }
  -- git -C: with an empty root (lua5.1 tests/run.lua) a bare "cd" went to the home folder and
  -- the check saw no file at all
  local root = M.ROOT == "" and "." or M.ROOT
  local p = io.popen('git -C "' .. root .. '" ls-files 2>/dev/null')
  if not p then return end
  local seen = 0
  for path in p:read("*a"):gmatch("[^\n]+") do
    seen = seen + 1
    local top = path:match("^[^/]+")
    ok(cl[top] or ships[top], path .. " would go into the player's zip: add it to both lists or to this test")
  end
  p:close()
  local git = io.open(root .. "/.git/HEAD") or io.open(root .. "/.git")
  if git then git:close() end
  ok(seen > 0 or not (git or os.getenv("CI")), "git lists the files of the repository")
  if seen > 0 then for f in pairs(ships) do ok(M.read(f), f) end end
end)

-- docs/templates (a release asset) are drawn from ns.Layout by tools/templates.py
test("templates: the editor templates still match the overlay geometry", function()
  local ns = M.load({ off = true })
  local rows = {}
  for _, p in ipairs(ns.PLATFORMS) do
    local d = { aspect = "9x16", zones = true, box = true, platform = p.id }
    for _, r in ipairs((ns.Layout(1080, 1920, d, 2))) do
      if r.kind == "zone" or r.kind == "edge" or r.kind == "box" then
        rows[#rows + 1] = ("%s %s %.2f %.2f %.2f %.2f"):format(p.id, r.name, r.x, r.y, r.w, r.h)
      end
    end
  end
  local sig = M.read("tests/templates.sig"):gsub("%s+$", "")
  eq(table.concat(rows, "\n"), sig, "zones or the safe box changed: rerun tools/templates.py, then update tests/templates.sig")
end)

-- one-line mistakes here lose every player's settings, the command or a key, and break no other test
test("TOC, slash commands and key bindings name what the code has", function()
  local before = { SLASH_VERTICROP1, SLASH_VERTICROP2 }
  SLASH_VERTICROP1, SLASH_VERTICROP2 = nil, nil
  M.load()
  eq(SLASH_VERTICROP1, "/vcrop")
  eq(SLASH_VERTICROP2, "/verticrop")
  eq(tocField("SavedVariables"), "VertiCropDB")
  eq(tocField("AddonCompartmentFunc"), "VertiCrop_OnCompartmentClick")
  eq(tocField("AddonCompartmentFuncOnEnter"), "VertiCrop_OnCompartmentEnter")
  eq(tocField("AddonCompartmentFuncOnLeave"), "VertiCrop_OnCompartmentLeave")
  local xml = M.read("Bindings.xml")
  for name, fn in pairs({ VERTICROP_TOGGLE = "VertiCrop_Toggle", VERTICROP_REC = "VertiCrop_ToggleRec",
    VERTICROP_OPTIONS = "VertiCrop_OpenOptions" }) do
    eq(xml:match('name="' .. name .. '"[^>]*>([^<]*)<'), fn .. "()", name)
  end
  SLASH_VERTICROP1, SLASH_VERTICROP2 = SLASH_VERTICROP1 or before[1], SLASH_VERTICROP2 or before[2]
end)
