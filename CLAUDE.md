# Working on VertiCrop

World of Warcraft addon: 9:16 crop frame and Shorts/TikTok/Reels safe zones over the game.
One zip for Retail, Classic Era, TBC Anniversary, Wrath/Cata Classic, Mists Classic and WoW Forever (comma list in
`## Interface`). Plain Lua 5.1 (no `goto`, no `//`), no libraries, no Blizzard templates for
checkboxes, radios or sliders (they differ between clients; `UIPanelButtonTemplate` and
`UIPanelCloseButton` exist everywhere). Files load in TOC order: `Locale.lua` → `Core.lua` →
`TextMover.lua` → `Options.lua` → `SelfTest.lua`; `Bindings.xml` is loaded by the game.

## Rules

- **Public repository.** No `Claude-Session:` links, no `Co-Authored-By:` trailers, no e-mail
  addresses in commits, PR texts, code or docs. Commit messages describe the change only. Commits
  under the session's default author are fine.
- **Every user-visible text in all 9 locale tables** of `Locale.lua` (esMX uses esES).
  Platform names and slash command words stay English.
- **Every control that can be clicked has a tooltip**; a test walks the settings window.
- **`/vcrop selftest` grows with the addon**: every new
  setting gets a step in `SelfTest.lua` (`KEYS` and a step) or goes into `SKIP` with a reason; a
  test checks every `ns.DEFAULTS` key. New windows, boxes and texts built on demand get a step too.
  Every release is tested with it out of combat and in combat.
- **Run the tests after every change:** `lua5.1 tests/run.lua` must end with `0 failed`. GitHub Actions
  (`.github/workflows/test.yml`) runs them on every PR. `tests/run.lua` must list every `tests/test_*.lua`
  (a test checks it); the zip lists in `.pkgmeta` and the command below must match (a test checks it).
  `tests/templates.sig` is the geometry of `docs/templates`: when zones or the box change, rerun
  `tools/templates.py` and update it.
- **After every change, bump the version** (`VertiCrop.toc`, `ns.VERSION` in `Core.lua`, a new
  `**VertiCrop X.Y.Z**` block on top of `CHANGELOG.md`; a test checks they match) **and hand the
  owner a test zip** built from the committed state:
  `git archive --format=zip --prefix=VertiCrop/ -o VertiCrop-<version>.zip HEAD -- . ':!tests' ':!tools' ':!docs' ':!.gitignore' ':!.pkgmeta' ':!CURSEFORGE.md' ':!CLAUDE.md' ':!.github'`
  (same contents as `.pkgmeta` packages).
- **Changelog short (owner, from 1.6.9 on):** at most 6 bullets a version, one line each (about 120
  characters), no sub-bullets, only what a player notices, the most important first. Tests, code
  and small wording fixes: one closing line at most, or nothing. The details go into the PR text.
- Work on the session branch; `main` changes only through a PR the owner merges (squash).
- Notes (confirmed interface numbers, safe zone sources, release format, plans) are kept outside
  this repository, in the owner's private repository (folder `VertiCrop/`: `VC-NOTES.md`,
  `notes.md`). Before any work, attach that repository (ask the owner if it is not in the
  session) and read them. This repository holds only what the addon needs: code, tests, tools, player
  docs, license, gallery images and this file.

## Keep in sync on every user-visible change

- `CHANGELOG.md`, `CURSEFORGE.md` (the CurseForge page; the owner copies it by hand),
  `README.md` (features, commands).
- Interface numbers in `VertiCrop.toc`: when a client gets a new patch, add its number
  (`/dump (select(4, GetBuildInfo()))` in game).

## Facts the code relies on

- The frame is computed in UIParent units; one screen pixel = `UIParent:GetHeight() / physH`
  from `GetPhysicalScreenSize` (nil on clients without it: lines fall back to 1 unit, OBS values
  show "unknown").
- OBS crop width and height are rounded to even numbers (encoders need even sizes).
- Safe zones are shares of the 9:16 frame in `ns.PLATFORMS` (Core.lua), rounded from measured
  1080×1920 layouts. Shown only for 9:16. The right button zone
  starts `ns.BUTTONS_TOP` (0.33) below the top. The yellow safe box = the platform's red margins
  plus `ns.RESERVE` (long captions, auto subtitles, 9 % side crop of 19.5:9 phones). It
  has a step on the right: beside the button column right margin = platform right + 5 %, above
  it (from `ns.BUTTONS_TOP` up) only the 9 % side crop; the step line lies just above the column.
- `icon.tga` (in-game icon, `## IconTexture`) and `docs/images/logo.png` come from the series'
  icon script kept with the private notes (`VertiCrop/icon/draw_vc.py`, style of the KesaObscura
  addon icons); TGA because every client reads it (64×64, 32-bit, uncompressed).
- The TOC title is `|cff5be37dVertiCrop|r`, the green of the icon (not #4fa3ff, that is Full Mana
  Forever's); `ns.NAME` in Core.lua holds the same green name for the chat prefix and the
  compartment tooltip; the settings window title and the AddOns panel heading stay gold like
  Blizzard's headings (and Full Mana Forever's). The list still sorts it as VertiCrop; the
  settings category name is set in code and stays white. WoW Forever has two interface numbers in
  the TOC: 16001 (live) and 16002 (PTR 1.60.2).
- Combat text mover (`TextMover.lua`): Blizzard_CombatText anchors its self text to the bottom
  centre of WorldFrame and starts it at x 0, y 384/768 of the WorldFrame height, scrolling up
  225/768 in 1.9 s (Blizzard UI source, Gethe/wow-ui-source). Those numbers come from the
  WorldFrame size but count in CombatText units (UI scale): below scale 1 the game's text starts
  under the middle of the window. A new message's top goes to the bottom of a font string hanging
  from the start in `CombatTextFont` (one font height lower), then it is set to 25 high; messages
  during others go lower, by up to 130/768. The shift adds that height, measured on an own font
  string in `CombatTextFont` (64, fixedSize). The sample "-123" uses the game's way too:
  `SetFontObject(CombatTextFont)` + `SetTextHeight(25)` (SetFont at 25 draws far smaller than the
  game's text). The mover box is only an outline (a dark fill hides the real text), one line of
  text high (25 + 2, label below). **Never write a Lua field of the `CombatText` frame, never
  `hooksecurefunc` its methods, never `SetCVar`**: on WoW Forever that taints Blizzard's
  AddMessage and every message fails on a secret number ("tainted by 'VertiCrop'"). The frame is
  only shifted as a whole by a looping Translation animation (offset from the game's start to
  `ctX`/`ctY`, shares of the window) and raised with `SetFrameStrata("HIGH")`. The mover box's top
  edge is the start point; the real text follows it during the drag. The mock records every field
  write and every changing method call on CombatText (`M.ctWrites`, must stay empty); its
  `hooksecurefunc` and `HideUIPanel` raise errors, and a static test scans the code for them. Target text (over enemies) is drawn by the engine and is
  not moved.
- Self-test (`SelfTest.lua`): the steps run with `ns.quiet` (no chat lines from `ns.Say`, so every
  addon chat line goes through `ns.Say`); a test cut off by /reload or logout is restored by
  `ns.SelfTestRecover`, called from Core's first PLAYER_ENTERING_WORLD after enabled/rec are set
  (one handler: the game gives no fixed order between frames); Reset (already its first click) ends
  a running test first, and so does every own action of the player (`ns.PlayerAction`:
  overlay/recording/options keys, the addon menu, window changes, "Move...", `/vcrop
  <platform|format>`; not what a step does, `ns.inStep`); from the window the window stays open
  (every step closes it, so anything the player opens during a test would vanish). The options
  key, the addon menu and "Move..." read what the player sees before ending the test and set that
  (a toggle would flip the state of before the test). It does not
  start in recording mode (`L.stRecFirst`). The window is built (hidden, `ns.BuildOptions`) before
  step 1 and every step refreshes it in its own state (`ns.RefreshOptions(true)`; for the player a
  hidden window waits for OnShow); a failed refresh never leaves `refreshing` set and carries the
  failing line's stack after its message (the self-test shows the first line, keeps the stack). Errors are grouped
  by message with their steps (at most 10 lines); errors while the player's state comes back are
  "end", also from scripts the restore runs (our handler stays until the restore is done); a failed
  restore keeps `selftestBackup`; the first failed step's stack goes to the old handler (BugSack)
  at the end; ADDON_ACTION_BLOCKED/FORBIDDEN naming the addon are noted; the error handler keeps
  only our files' errors (folder name from `...`) and "tainted by 'VertiCrop'". `tests/run.lua`
  records every global written by addon code in any test and fails on one outside
  `T.ALLOWED_GLOBALS`.
- At login `enabled` and `rec` are set off (ADDON_LOADED); after a /reload
  (PLAYER_ENTERING_WORLD isReloadingUi) they come back. Reset keeps
  `enabled`, `seen`, `news` and `pos`, and `rec` when the overlay is shown (no zones in a running clip). Chat lines come after the loading screen: msgFirst on a new
  install, msgNews once per `NEWS` value for players who update. The combat text box is hidden when the settings window hides, when
  recording mode goes on and when the overlay goes off: it must never be in a recording. In
  recording mode (`ns.Mode() == "rec"`, not the raw `rec`) "Move..." is disabled and
  `ns.ToggleTextMover(true)` does nothing. `ns.Set` closes the window and the box whenever the
  result is recording mode, and gives the low-resolution
  warning on every path that shows the overlay.
- The overlay key and `/vcrop` show the layout or nothing (`rec` is cleared both ways): only the
  recording key and `/vcrop rec` start recording mode. `/vcrop on|layout|off|rec on|rec off` set a
  fixed state; `rec off` leaves a layout on screen alone.
- While the game's options window (strata HIGH, below ours) is open and our window is not, the
  overlay has alpha 0 (`ns.StepAside`, polled on our own frame; never hook SettingsPanel). The mode
  does not change. The settings window follows the same check for Esc (UISpecialFrames).
- `ns.db.size` is the screen size the crop values were last shown for (chat line in `ns.CheckSize`
  when it differs and the overlay shows; Reset keeps it; not checked during a self-test).
- Recording mode with darkening from 85 % on shows the "End it with" line left of the frame for 10 s
  (`ns.StartHint`), outside the crop: the chat is black there.
- `ns.FullHeight`: on Macs with a notch UIParent is lower than the window; the height then comes
  from the scale (768 / effective scale), only for a difference of 0.5 to 10 %. Not seen on a Mac.
- `ns.Set("rec", true)` also sets `enabled` and closes the settings window; the recording key is
  "clean frame on / everything off": it starts recording mode (also with the overlay hidden) and
  ends it with the overlay hidden (no zones at the end of a clip).
  The settings window has one mode row (`ns.Mode()` in Core / `ns.SetMode` in Options: off, layout, rec) instead of two checkboxes: a hidden overlay is "off" even with `rec` set, "Layout" from recording mode keeps the overlay, "Off" ends both, and a change in the window or `/vcrop <format|platform>` shows the layout view (`ns.LayoutView()`), never recording mode, also when the window was opened in recording mode. Format and platform are rows of flat CheckButtons (`Seg`, own colour textures), sections have headings; all settings stay visible (584 high). The compartment click gets a button name or a table with `buttonName`.
- Never close Blizzard's SettingsPanel / InterfaceOptionsFrame from addon code (tainted settings
  callbacks); our window is FULLSCREEN_DIALOG above it. Closing that panel goes back to the game
  menu and hides every UISpecialFrames entry, so the window is in UISpecialFrames (Esc closes it)
  only while the game's options are not shown (checked every frame while it is open).
- Key bindings stay in `category="ADDONS"`: an own category is reported to taint. Try one only in a
  separate test build, never together with other changes.
- The addon compartment (minimap addon menu) exists only on Mainline (Retail, Forever), not on
  the Classic clients: `msgMenu` is added to msgFirst only with
  `AddonCompartmentFrame`.
- The combat text shift is applied again on PLAYER_ENTERING_WORLD, size/scale events and when an
  own watcher frame on UIParent shows (Alt+Z, cinematics may stop animations of hidden frames);
  the watcher also compares WorldFrame, scales and the float mode twice a second while the text is
  moved (no event tells). Float mode "down" (CVar floatingCombatTextFloatMode_v2 = 2, only read)
  starts at the line itself, without the font height. The game counts WorldFrame's bottom offset
  twice (GetBottom from the screen, SetPoint from WorldFrame): the shift takes it off once.
- OBS crop text shows top/bottom only when they are not 0 (`L.cropTB`, a third line).
- With `GetPhysicalScreenSize` the frame is built from the `ns.CropPixels` numbers (pixel-exact
  with the OBS crop; the exact 9:16 width is 607.5 px on 1080p). Dead zones have a solid inner
  edge snapped to pixels, box and grid lines a 1 px shadow (BORDER sublevel 7; the grid one only 25 %, a stronger one makes the
  faint grid read as black lines). Grid lines and the cross are snapped to pixels too. Overlay labels
  sit on a child frame scaled 1.25: their offsets are divided by `LABEL_SCALE`.
- Words: Russian and French name the safe box "область" / "zone sûre"; "рамка" / "cadre" /
  "Rahmen" / "moldura" is the crop frame only; the combat text box is "окошко" / "Feld" / "boîte"
  / "janela" / "示例窗口" or has no noun ("Combat text starts here"); the copy box is "поле" /
  "Eingabefeld" / "case" / "campo de texto" (pt and es; never the safe box's or the combat text box's noun).
- Shown numbers (crop tooltip, `/vcrop px`, the soft-clip line) take the decimal comma in de/es/fr/
  ru/pt (`Shown` in Core); the copy line keeps points (`ns.CropEditorText(true)`): it is pasted
  into other programs. Percent: a space before % in de/es/fr/ru ("34,2 %"), none in en/ko/pt/zh
  ("34.2%"); a test keeps optAlpha, cropPct and tipAlpha in one style a language.
- Texts use only characters the game fonts draw: no "→" (a box in the Latin font), menu
  paths with ">"; a test checks Locale.lua.
- `docs/templates/*.png` (editor templates) come from `tools/templates.py`, which reads the
  geometry from `ns.Layout` through `tools/templates.lua`: rerun it when zones or the box change.
- The overlay is a child of UIParent (hidden with Alt+Z), strata DIALOG, never takes the mouse.
  The settings window is FULLSCREEN_DIALOG so the darkening never covers it.
