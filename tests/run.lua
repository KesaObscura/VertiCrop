-- Run from the repository root: lua5.1 tests/run.lua
local M = dofile((arg[0]:match("^(.*)run%.lua$") or "./") .. "mock_wow.lua")
local T = { M = M }
local tests, failed = {}, 0
function T.test(name, fn) tests[#tests + 1] = { name = name, fn = fn } end
function T.eq(a, b, msg) if a ~= b then error((msg or "") .. " expected " .. tostring(b) .. ", got " .. tostring(a), 2) end end
function T.near(a, b, msg) if math.abs(a - b) > 1e-6 then error((msg or "") .. " expected " .. tostring(b) .. ", got " .. tostring(a), 2) end end
function T.ok(v, msg) if not v then error(msg or "expected true", 2) end end
_G.T = T
-- the globals before any test: the leak test starts from these, not from what earlier tests left
T.G0 = {}
for k in pairs(_G) do T.G0[k] = true end
-- the only globals the addon may create (named frames: UISpecialFrames needs the window's name)
T.ALLOWED_GLOBALS = {
  VertiCropDB = true, VertiCrop_Toggle = true, VertiCrop_ToggleRec = true, VertiCrop_OpenOptions = true,
  VertiCrop_OnCompartmentClick = true, VertiCrop_OnCompartmentEnter = true, VertiCrop_OnCompartmentLeave = true,
  SLASH_VERTICROP1 = true, SLASH_VERTICROP2 = true, BINDING_HEADER_VERTICROP = true,
  BINDING_NAME_VERTICROP_TOGGLE = true, BINDING_NAME_VERTICROP_REC = true, BINDING_NAME_VERTICROP_OPTIONS = true,
  VertiCropOverlay = true, VertiCropOptions = true, VertiCropCopy = true, VertiCropTextMover = true,
}
-- during the whole run: a new global written by addon code (not by the tests or the mock), in any
-- path a test reaches (error paths too); reported at the end
local addonWrites = {}
setmetatable(_G, { __newindex = function(t, k, v)
  local src = debug.getinfo(2, "S").source or ""
  -- the tests and the mock live in <root>tests/ (a prefix: the checkout itself may sit under a
  -- folder named tests)
  local testsDir = "@" .. (M.ROOT or "") .. "tests/"
  if v ~= nil and src:sub(1, #testsDir) ~= testsDir and src:sub(1, 1) == "@" then addonWrites[k] = src end
  rawset(t, k, v)
end })
T.GLOBALS_MT = getmetatable(_G)
local dir = arg[0]:match("^(.*)run%.lua$") or "./"
for _, f in ipairs({ "test_core.lua", "test_ui.lua", "test_states.lua", "test_locale.lua", "test_meta.lua", "test_selftest.lua" }) do
  assert(loadfile(dir .. f))()
end
for _, t in ipairs(tests) do
  local ok, err = pcall(t.fn)
  if ok then io.write("ok   ", t.name, "\n") else failed = failed + 1; io.write("FAIL ", t.name, "\n     ", tostring(err), "\n") end
end
local leaks = {}
for k, src in pairs(addonWrites) do
  if not T.ALLOWED_GLOBALS[k] then leaks[#leaks + 1] = k .. " (" .. src .. ")" end
end
table.sort(leaks)
if #leaks > 0 then
  failed = failed + 1
  io.write("FAIL the addon writes no global outside its list, in any path the tests reach\n     ",
    table.concat(leaks, ", "), "\n")
end
io.write(("\n%d tests, %d failed\n"):format(#tests + 1, failed))
os.exit(failed == 0 and 0 or 1)
