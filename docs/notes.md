# VertiCrop – development notes

## Interface numbers in VertiCrop.toc

`## Interface: 120107, 120105, 120100, 50504, 40402, 38002, 30405, 20506, 11509, 16001`

| Number | Client | Status |
|---|---|---|
| 16001 | WoW Forever 1.60.1 | confirmed, also at the launch on 2026-11-05 (same as Full Mana Forever and FloorCraft) |
| 120107 | Retail 12.1.7 | PTR in late November 2026; ticked on CurseForge by the owner since 1.5.4 ("let them test"), in the TOC since 1.5.6; not checked in game |
| 120105 / 120100 | Retail (Midnight) 12.1.5 / 12.1.0 | 12.1.5 offered by CurseForge (2026-10-15), not checked in game |
| 50504 | Mists of Pandaria Classic 5.5.4 | confirmed in game (1.3.1, 2026-10-15): loads, icon, settings entry, dead zones, safe box, recording mode, tooltips, OBS values on two lines |
| 40402 | Cataclysm Classic 4.4.2 | probably not live anywhere any more (owner, 2026-10-15); kept, costs nothing |
| 38002 | Wrath Classic 3.80.2 (Titan) | China only (owner); kept for Chinese players (zhCN locale), not checkable |
| 30405 | Wrath Classic 3.4.5 | probably not live anywhere any more (owner, 2026-10-15); kept, costs nothing |
| 20506 | TBC Anniversary 2.5.6 | confirmed in game (1.3.1, 2026-10-15): loads, icon, settings entry, dead zones, safe box, recording mode |
| 11509 | Classic Era 1.15.9 | confirmed in game (1.3.0, 2026-10-15): loads, settings, recording mode, icon |

Game versions to tick on CurseForge for each file: 12.1.7, 12.1.5, 1.60.1, 1.15.9, 2.5.6, 3.4.5, 3.80.2,
4.4.2, 5.5.4 (the list CurseForge offered on 2026-10-15). Interface number = major·10000 +
minor·100 + patch.

A number that does not match only makes the game list the addon as out of date on that client;
it never stops it from loading code. Check in game with `/dump (select(4, GetBuildInfo()))` and
drop the guesses once confirmed.

## Safe zones (Core.lua `ns.PLATFORMS`)

Shares of the 1080×1920 frame, rounded. No platform publishes one official number for organic
posts; the sources disagree, especially at the bottom.

| Platform | top | bottom | left | right | from (px of 1080×1920) |
|---|---|---|---|---|---|
| YouTube Shorts | 0.125 | 0.20 | 0.055 | 0.185 | ~241 / 381 / 60 / 201, measured from ad previews, March 2026 (Google's ad-safe margins are larger: 288 / 672 / 48 / 192) |
| TikTok | 0.115 | 0.25 | 0.055 | 0.13 | 220 / 480 / 60 / 140 |
| Instagram Reels | 0.135 | 0.205 | 0.045 | 0.165 | type-safe 896×1264 from 260 px top, 48 px sides; ~180 px right for the icons |

Right button column: only the lower part of the right edge (from 33 % below the top down to the
caption zone), as in all three apps; the upper right corner is free. 33 % is already on the safe
side (the column starts lower in the apps), so the safe box steps out right at that line, without
an extra reserve (owner, 2026-10-15: a 4 % reserve would cut a target frame placed at the top).

Safe box reserve (`ns.RESERVE`): top +4 %, bottom +9 % (long captions and automatic subtitles push
the text up), +5 % beside the buttons, 9 % on each side. The side value is geometry, not a guess:
a phone of 19.5:9 that fills its screen with a 9:16 video cuts 1 - (9/19.5)/(9/16) = 18 % of the
width, 9 % per side (20:9: 10 %). Top, bottom and button reserves are estimates.

Sources: socialync.io safe-zone tools (Shorts, TikTok), adkit.so (YouTube Shorts ad safe
zones), reap.video and vidpros.com (comparisons, Reels).

## Store and repo metadata (set by hand by the owner)

- CurseForge project ID 1746139, page https://www.curseforge.com/wow/addons/verticrop (created 2026-10-15, first file 1.2.2,
  waiting for moderation). `## X-Curse-Project-ID: 1746139` is in the TOC since 1.2.3.
  GitHub About → Website: the CurseForge page.

- GitHub About (at most 350; SEO review 2026-11-29, 303): "9:16 crop frame with YouTube Shorts,
  TikTok and Instagram Reels safe zones in World of Warcraft (Retail, Classic, WoW Forever). A WoW
  addon for creators and streamers: lay out your UI for vertical video, record a clean frame, get
  the OBS crop values and safe zone templates for your editor. 9 languages." (link previews cut
  About at about 160 characters: the clients must come first.) Website: the CurseForge page.
- GitHub topics: world-of-warcraft, wow-addon, warcraft-addon, lua, wow-classic, wow-forever,
  youtube-shorts, tiktok, instagram-reels, vertical-video, safe-zone, content-creator, streaming,
  obs, overlay, aspect-ratio, obs-studio, safe-area, shorts, streamer (20, the maximum); SEO review
  2026-11-29: `lua` (25k repos) -> `world-of-warcraft-addon`, `streaming` (15k) ->
  `wow-forever-addon` (the series' topic). Keep `wow-classic`: VertiCrop runs on Classic. Social preview: `docs/images/social-preview.png`.
- CurseForge summary (at most 256; 2026-12-05, 203, no "exact" by the series' rule; search snippets
  show about the first 155 characters, so "OBS crop values" comes before the clients, which were
  cut off at 160 before): "9:16 crop frame and Shorts / TikTok / Reels safe zones in WoW: lay out
  your UI for vertical video, record a clean frame, get the OBS crop values. Retail, Classic, WoW
  Forever. For streamers and creators."
- CurseForge fields: Source = the GitHub repo, Issues = its issues page, no Wiki. Categories: main
  Audio & Video if offered for WoW, else HUDs; extra HUDs, Miscellaneous; never Development Tools
  or Twitch Integration.
- CurseForge page (`CURSEFORGE.md`), the way of Full Mana Forever and Last Breath Forever: no H1
  (CurseForge shows the name), a bold first line with the search words, a "New in X.Y.Z" line, a
  line to the other Forever addons near the top and a section at the end, headings with the words
  people search for, alt texts that describe the picture with them, one section of synonyms
  ("Looking for a vertical video overlay for WoW?"). Image file names with words (next gallery).
- CurseForge avatar: `docs/images/logo.png` (400×400). The in-game icon `icon.tga` (64×64,
  32-bit uncompressed TGA) is drawn from the same picture by `tools/preview.py`.
- CurseForge description images (`CURSEFORGE.md`): 01, 02, 03 from `docs/gallery/` on `main`
  via raw.githubusercontent.com. If CurseForge does not show them, use the forgecdn address of the
  same image from the Media tab instead.
- CurseForge categories: the owner decides; candidates: HUDs, Miscellaneous,
  Development Tools. Game versions: every listed client.
- Gallery: 1280×720 PNGs in `docs/gallery/`, built by `tools/gallery.py <work dir>` from the
  owner's in-game screenshots (1920×1080, English client; the chat box is blurred). Source
  screenshots never go into the repo (names, chat). Order and CurseForge descriptions (≤ 256):
  1. 01_hero — "Lay out your UI for 9:16 in game and see what the phone will show: crop frame,
     YouTube Shorts / TikTok / Reels safe zones and the yellow safe box."
  2. 02_before_after — "Before: unit frames and mana bar outside the crop. After: everything
     inside the safe box, nothing under the app's buttons and captions."
  3. 03_layout_and_recording — "Set up with the zones, then /vcrop rec: nothing inside the frame,
     the crop cuts the dark sides and the border away."
  4. 04_darkening — "Darken the screen outside the frame from 0 to 100 %."
  5. 05_edit_mode — "Works with Edit Mode: save a layout just for recording."
  6. 06_settings — "Everything in one small window: format, platform, safe box, grid,
     recording mode and the crop values for OBS in pixels."
  Screenshots taken on WoW Forever 1.60.1 with Full Mana Forever (owner's addon) under the
  character.
- GitHub release: tag `vX.Y.Z` (the owner creates it), not a pre-release, zip
  `VertiCrop-X.Y.Z.zip`, body = two-line pitch, install line, the changelog, bug-report link.

## 1.5.0 (released 2026-11-03)

- Released by the owner on 2026-11-03 after a full test on a Classic client (test builds 1.5.5-1.5.12,
  OBS crop checked to the pixel on a 1920×1080 recording). Not checked on WoW Forever after 1.5.5:
  the beta had ended. On Forever launch day check the interface number, the combat text after
  Alt+Z and loading screens, the right click in the minimap menu and Options → AddOns.

## Plan before 1.5.0 (owner, 2026-10-15)

- The combat text mover ships as **1.5.0**, the last release during the Forever beta, on the 22nd.
  PR #10 stays open until right before that release; more may be found and added until then.
- Test zips until then count on (1.5.5, 1.5.6, ...). Right before the release: set the version
  back to 1.5.0 in `VertiCrop.toc`, `Core.lua` and the top `CHANGELOG.md` block (one block, no
  test-build history), run the tests, build the zip from that commit.
- The 1.5.0 test zip of 2026-10-15 is broken (Lua errors on Forever): never upload it.
- Gallery for 1.5.0 (owner, 2026-10-17): all six images are out of date (box without the step,
  settings window 1.2.0 with "Safe zones"). Re-shoot everything in PNG with the test build and
  rebuild them for 1.5.0; new 07_combat_text. Plus three GIFs for the description, cut from the
  owner's videos: G1 the cropped vertical result, G2 recording mode on/off, G3 dragging the combat
  text box. The version number in the settings window is covered in the collage. Until then the
  CurseForge gallery stays as it is.

## 1.5.2 (released 2026-11-05)

- WoW Forever launched with interface number 16001 (already in the TOC; no "out of date"),
  checked in game by the owner on 1.5.2: combat text mover in combat, after Alt+Z and loading
  screens, minimap menu clicks, Options → AddOns, recording key, Reset. 1.5.1 was never
  released; its change is part of 1.5.2.

## Settings window concept (owner, 2026-11-29, from three UI reviews)

- Before the raids (1.5.6, 1.5.7): a change in the window shows the overlay; recording mode from
  the checkbox says in chat how to end it (with the key); Russian "оверлей" for the overlay
  ("рамка" is the crop frame only); the copy click is visible; "Platform" gets its own heading;
  the assigned keys in the tooltips; `/vcrop shorts|tiktok|reels|all`; a window-size warning.
  Done: 1.5.6 (overlay on change, recording line, "оверлей", platform heading, copy hover) and
  1.5.7 (keys in tooltips, platform commands, window-size line: physical size compared a second
  after the last size event, only while the overlay is on; Tip asks function texts on every hover).
- Done in 1.6.0 (built 2026-12-08, the owner asked for it before the raids; new screenshots, videos and the gallery follow with it). Concept C: a mode row Off / Layout / Recording (later Stream) instead
  of the two checkboxes, format and platform as rows of buttons, sections with headings
  (Frame, What to show, OBS and editor, Combat text, later Recording and stream). All settings
  stay visible; sections can become collapsible later. Stream mode lands as the fourth mode.

## 1.6.0 (test build 2026-12-08, release planned 2-3 days later)

- 1.6.0 stayed a test build; three code reviews (2026-12-08) found no blocker. Fixed in 1.6.1: the
  mode row showed Recording while the overlay was hidden in recording mode, and a change in the
  window then started recording mode with the window open; heading lines anchored to the window's
  vertical middle; key names under the mode buttons without width; chosen platform invisible in
  the greyed row; copy box kept old values and covered the Copy button; Chinese space in two more
  chat lines; Russian "ваша" > "твоя". Left as they are: the platform tooltip title joins with ": "
  in every language; in 9:16 with zones and box off the line under the platform row shows the
  platform, not why the row is grey; the minimap tooltip says "Recording mode: on" while the overlay
  is hidden in recording mode (1.5 behaviour).
- Owner, 2026-12-08: release together with new screenshots; photos and videos are made on the test
  build the day after (also a GIF for the description, like Full Mana Forever has), then the store
  texts get another SEO pass. Until then: only the test plan.
- Left out of 1.6.0, to look at for the next versions (owner: keep as a to-do list): own key binding
  section (taint report, see below), stream mode as the fourth mode, "Strg" on German clients,
  decimal comma, all bound keys in the tooltips (not only the first), combat text mode "scroll
  down", "No errors" with an error addon's own handler, colour squares instead of "(red)" /
  "(yellow)", collapsible sections. Details in the list below.

## TODO after 1.5.x (owner, 2026-11-03, from the streamer review)

- Own section in the game's key bindings (owner, 2026-12-02): `Bindings.xml` uses
  `category="ADDONS"`, so the three keys sit in the shared "AddOns" list; other addons (Questie,
  LayerSwap) have their own collapsible section through their own `category` name. **Not in 1.6.0**
  (2026-12-08): built and taken out again. A Blizzard forum thread ("Bindings.xml - taint and other
  issues", us.forums.blizzard.com/en/wow/t/bindingsxml-taint-and-other-issues/1394681) reports that
  any category other than ADDONS taints and that the header is ignored; a 2014 WoWInterface thread
  says custom categories work. Neither page could be read from the session, nothing is checked in
  game, and taint on WoW Forever already broke the combat text once (1.5.0). If ever: a test build
  with only this change, the owner checks combat text, key binding screen and /vcrop selftest.
- Done in 1.5.8: key names formatted by VertiCrop (modifiers Shift/Ctrl/Alt/Cmd, the key from the
  game's `KEY_*` strings), because `GetBindingText(key)` gave raw names like "SHIFT-R" in game; the window size
  line no longer repeats "crop for OBS"; `/vcrop selftest` (`SelfTest.lua`, about 35 steps of 0.5 s).
- From the 1.5.8 bug hunt (2026-12-05), left for after the raids:
  - "No errors" can be wrong when an error addon keeps its own handler (`seterrorhandler` blocked or
    replaced during the test): check `geterrorhandler() == run.handler` and say where the errors went
    (new line, 9 languages). Not checked in game whether BugGrabber does this.
  - Combat text mode "scroll down" (`floatingCombatTextFloatMode_v2` = "2"): the game starts the text
    from the top of the font string, the sample "-123" still moves up. Read the CVar in TextMover.lua.
  - Done in 1.6.0: a combat text box open before the self-test is open again after it; zhCN/zhTW
    join two sentences without a space (`ns.SEP`).
  - Decimal comma in de/fr/es/ru/pt
    for the shown values (not in the copy line); "Strg" instead of "Ctrl" on German clients (check
    `CTRL_KEY_TEXT` in game first); tooltips name only the first key bound (`GetBindingKey`).
- Streaming mode: corner marks outside the frame instead of the darkening and the full border,
  or a "border" checkbox (all three reviewers). New setting, 9 languages.
- Separate darkening for recording mode (frames kept outside the crop, healer raid frames).
- A 3:4 cover outline inside 9:16 (profile grid of Instagram / TikTok) and a 3:4 format.
- Layout "facecam on top + game below" with the platform zones counted from the whole phone.
- Crop values as percentages and the stretch factor in `/vcrop px` and the window; a warning on
  low resolutions (1366×768: 432×768, ×2.5).
- New gallery with real content (raid / PvP with WeakAuras) and a phone with the app's UI on top;
  CurseForge title and summary with the words people search for (Shorts, TikTok, Reels, OBS).
- Edit Mode layout import strings for 1080p and 1440p (Forever / Retail).

## Pinned comment on CurseForge (part of every release; SEO review 2026-11-29, text of 1.5.8)

The owner pins it in the Comments tab and updates it with new commands and features. Text:

> Thanks for trying VertiCrop! What changed in each version: the Changelog tab.
>
> Quick start: /vcrop tiktok (or shorts, reels, all) shows the 9:16 frame with that app's zones >
> lay out your UI inside the yellow safe box > /vcrop rec (or your key) and record > crop with the
> values from /vcrop px. More options: /vcrop opt. In OBS: Edit Transform of the game capture
> (Ctrl+E), not a Crop/Pad filter. In CapCut, DaVinci Resolve or Premiere: /vcrop px also gives
> the cut in percent and the scale factor. Click the values in the settings to copy them.
>
> Safe zone templates for your video editor (transparent 1080x1920 PNGs):
> https://github.com/KesaObscura/VertiCrop/releases/latest/download/VertiCrop-safe-zone-
> templates.zip
>
> Something looks wrong? Type /vcrop selftest (about 18 seconds, your settings come back) and send
> its lines with your game version (Retail, Classic Era, Forever, ...), your screen resolution and
> UI scale, and a screenshot. Lua errors are easiest to read with BugGrabber + BugSack. Here or on
> GitHub: https://github.com/KesaObscura/VertiCrop/issues
>
> Playing Retail, Wrath or Cataclysm Classic? Tell us if it works for you: those clients are not
> confirmed in game yet.
>
> Missing a format, a platform or a feature? Ask here: features asked for in the comments get
> built.
>
> More addons for WoW Forever: Full Mana Forever (never waste a mana potion)
> https://www.curseforge.com/wow/addons/full-mana-forever and Last Breath Forever (time to die)
> https://www.curseforge.com/wow/addons/last-breath-forever

## Release format (series style, SEO review 2026-11-29)

- GitHub: tag `vX.Y.Z` (no dot after v), target main, not a pre-release, latest. Assets:
  `VertiCrop-X.Y.Z.zip` and, with every release and always under this name,
  `VertiCrop-safe-zone-templates.zip` (so `releases/latest/download/VertiCrop-safe-zone-templates.zip`
  always works). Title: "VertiCrop X.Y.Z – WoW 9:16 crop frame and Shorts / TikTok / Reels safe
  zone addon". Body: the bold pitch line, "New in X.Y.Z: …", the install line with the CurseForge
  link and the client folders, the templates line, the changelog block word for word, the "More
  Forever addons" line with both links, the bug report line.
- CurseForge file: Display name `VertiCrop X.Y.Z`, Release, the game versions above; changelog in
  sections "Asked for by players:" (only when a player really asked), "New:" / "Also new:",
  "Fixed:", and at the end the line "More addons for WoW Forever from the author: …".
- Description: the whole `CURSEFORGE.md` when it changed (update its "New in" line each release).
- The pinned comment: checked with every release.
- Line for the "More Forever addons" blocks of Full Mana Forever and Last Breath Forever (their
  sessions add it): "[VertiCrop](https://www.curseforge.com/wow/addons/verticrop): 9:16 crop frame
  with YouTube Shorts, TikTok and Instagram Reels safe zones in WoW, also on WoW Forever: lay out
  your UI for vertical video before you record."
