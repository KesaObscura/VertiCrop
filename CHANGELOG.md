# Changelog

**VertiCrop 1.6.9**

- The overlay steps aside while the game's options window is open: no more darkening over it
- The overlay key and `/vcrop` always bring back the layout, never recording mode
- New chat words, also for macros: `/vcrop on`, `off`, `rec on`, `rec off`
- Recording mode with a dark outside: for 10 seconds a line beside the frame (outside the crop) says how to end it
- Window resized while the overlay was off or you were logged out: the new crop values come when you show it
- Fixes for combat text placement, dragging windows, 16:9 on 1440p ultrawide and Macs with a notch

**VertiCrop 1.6.8**

- Behind the scenes: more automatic checks (also on every pull request on GitHub), so fewer bugs reach you
- `/vcrop selftest`:
  - it no longer starts in recording mode: it would show zones and windows in your clip;
  - your own key or click during the test (recording key, overlay key, settings key, the addon menu, the settings window, "Move...", `/vcrop tiktok`) ends the test first, then does what you asked; the test closes the settings window while it runs: `/vcrop opt` or your settings key ends the test and brings the window back to stay;
  - the platform steps now draw the zones even when you have them off;
  - one broken thing gives one line (with the number of steps), not dozens;
  - an error while your settings come back, and an action the game blocked, are reported now; the first error also goes to BugSack with its details;
  - with BugSack installed it no longer says "No errors": errors in windows and tooltips go to BugSack only, so it tells you to look there;
  - the overlay key during the test does what you see: it hides the overlay the test shows; the button in Options > AddOns ends the test too;
  - it checks the settings window in every step's format and platform again;
  - it also checks the chat line after a size change, the tooltip of the combat text box and the addon menu at the minimap
- Texts:
  - the editor line says what the scale is relative to (the original size) and that filling a project of the posted size gives the same picture; the scale is rounded up and covers what the rounded percentages cut away (in 9:16 ×1.34 on 1440p, ×1.79 on 2560×1080), so 9:16 clips no longer get black edges of up to 5 px on some ultrawide and 16:10 screens;
  - the format tooltip no longer promises the full screen height: 16:9 on a 16:10 screen uses the full width;
  - German, Spanish, French, Russian and Portuguese show decimal commas in the crop values (the copy line keeps points for other programs; Mexican clients keep the point); one percent style per language;
  - Options > AddOns lists one command per line and your bound keys;
  - the overlay key bringing back recording mode says how to end it, with your key;
  - smaller fixes in Russian (step counts), German, Portuguese, Korean and Spanish
- The settings window that failed to build on some client shows its error again at the next click instead of doing nothing
- The addon menu at the minimap no longer says "Recording mode: on" while the overlay is hidden
- README and CurseForge page: which recording size to set in OBS, the vertical canvas steps corrected (output size, Ctrl+E, plugin), the keys start unbound
- Bug report form on GitHub: a field for the `/vcrop selftest` lines
- Less work in the background: a size or UI scale change (or dragging the game window border) redraws the overlay once, the hidden settings window is no longer refreshed, the darkening slider redraws only when the value changes

**VertiCrop 1.6.7**

- `/vcrop tiktok` (or any platform or format) after the recording key and `/vcrop` showed recording mode with the settings window in it; now it shows the zones of the platform, as it should
- A change in the settings window opened during recording mode had no visible effect; now it shows the layout view
- "Move..." in the settings window stays usable when the mode row says Off
- `/vcrop` back into recording mode closes the settings window and the combat text box: they never end up in a clip; the chat says "recording mode on" then, not "overlay on"
- The warning about soft clips at low resolutions now also comes with the recording key, `/vcrop rec` and `/vcrop tiktok`, not only with `/vcrop`
- `/vcrop reset` in recording mode keeps recording mode: no zones pop up in a running clip; the Reset button in the window shows the layout view, so you see the reset
- The percentages for video editors round inward: on ultrawide screens the crop no longer takes in the frame border
- Retail 12.2.0 added to the supported game versions
- Players who never move the combat text: VertiCrop no longer adds anything to the game's combat text frame
- OBS help (README and CurseForge page): enter the crop values in OBS as they are, also on a 1080×1920 canvas; the old advice to scale them was wrong

**VertiCrop 1.6.6**

- Ready for the WoW Forever PTR (1.60.2): no "Out of date" there
- The name in the AddOns list and in the addon menu at the minimap is green, like the icon; the tooltip of that menu and the "VertiCrop:" in the chat lines too

**VertiCrop 1.6.2**

New icon in the addon list and the addon menu: the 9:16 frame cut out of the wide game screen.

New settings window:
- One row instead of two checkboxes: **Off / Layout / Recording**. Layout shows the frame with the zones, Recording the clean frame for your clip. The keys you bound stand under their buttons
- Format and platform are rows of buttons (9:16, 4:5, 1:1, 16:9 and All, Shorts, TikTok, Reels); a line below each row says what the chosen one is for. Without 9:16 the platform row is greyed out and the line says why
- Sections with headings: Frame, What to show, OBS and editor, Combat text. Everything stays visible, and the window is shorter than before
- A "Copy" button next to the crop values; a click on the values still works. An open copy box takes the new values when you change the format
- `/vcrop selftest` clicks through the mode row too; a combat text box that was open before the test is open again after it
- Chinese: no stray space between two sentences in the chat lines
- With the overlay hidden in recording mode (`/vcrop` or the overlay key), the window shows Off, and a change in it brings back the layout view, not recording mode

**VertiCrop 1.5.8**

Raid ready:
- `/vcrop selftest`: every setting in turn for half a second (formats, platforms, zones, recording mode, combat text, the settings window with every tooltip, the copy box), about 18 seconds, out of combat or in combat. At the end your settings are back and the chat says "No errors" or lists each error with the step it came from, ready for a bug report. `/vcrop selftest stop` ends it early; a /reload in the middle brings your settings back too, and Reset during the test ends it first. The steps print nothing else in the chat. Lua errors of other addons still reach BugSack during the test
- Key names in the tooltips and the recording line read like the game's menus: "Shift-R" instead of "SHIFT-R"; mouse buttons and special keys use the game's own names
- The window size line says the new size once: "the game window is now 1196 × 673. Crop for OBS: ..."
- Texts: French addresses you as "vous" everywhere again, Portuguese calls the settings "configurações" everywhere, small wording fixes in Russian and Korean

**VertiCrop 1.5.7**

New:
- `/vcrop shorts`, `/vcrop tiktok`, `/vcrop reels` and `/vcrop all` switch the platform: in 9:16 with the overlay shown, and say it in the chat. The help lists them
- The tooltips of "Show overlay", "Recording mode" and the close button of the settings name the key you bound for it, or where to bind one (Options > Key Bindings, "VertiCrop:")
- Window size warning: when the game window gets another size while the overlay is on, VertiCrop says the new size and the new crop values in the chat, a second after the last change. The values in OBS are from the old size then

Fixed:
- Tooltips that change (the crop values, the "Move..." button, now the keys) showed what they said at the first hover all session long: after switching to 1:1 the crop tooltip still had the 9:16 editor values. They are new on every hover now

**VertiCrop 1.5.6**

Easier to use:
- A change in the settings window shows the overlay, so you see right away what it did (format, platform, dead zones, safe box, grid, labels, darkness). Unticking "Show overlay" hides it as before
- Recording mode from the checkbox says in the chat how to end it: with your recording key (its name is in the line) or `/vcrop rec`. The settings window closes in recording mode, so the checkbox is out of reach then
- "Platform" has its own heading above the platform choice, "Dead zones" and "Safe box" follow below it. The heading is greyed out with the platforms when neither is shown or the format is not 9:16, and "Only for 9:16." stands next to it. The window grows by only 4 pixels and still fits at the largest UI scale (1.15)
- The crop values light up under the mouse: a click opens them to copy
- Russian: the overlay is now called "оверлей" everywhere ("рамка" is only the crop frame)
- Retail 12.1.7 in the list of game versions (not checked in game yet)

**VertiCrop 1.5.5**

New:
- Copy the crop values: a click on them in the settings window puts them into a box, Ctrl+C copies the whole line (size, left and right, the percent and the scale factor for your video editor), Esc or Enter closes it. Paste them into your notes, OBS or your editor instead of typing

**VertiCrop 1.5.4**

- Crop values for video editors: `/vcrop px` and the tooltip of the crop values also give the cut in percent of the recording (left / right, or top / bottom) and how much to scale it to the posted size (9:16 → 1080 × 1920, 4:5 → 1080 × 1350, 1:1 → 1080 × 1080, 16:9 → 1920 × 1080). On 1920 × 1080 in 9:16: left 34.2 %, right 34.2 %, then ×1.78
- On a low resolution (a stretch of ×2 or more, for example 1366 × 768: ×2.5) VertiCrop says once per session that the clip will look soft on a phone
- Texts no longer show a box where an arrow was: the game's Latin font has no "→", the menu paths now read "Options > AddOns"

**VertiCrop 1.5.2**

- The recording key ends recording mode with the overlay hidden: no zones flash at the end of a clip or before you save a replay. The overlay key brings back the layout view
- Recording mode closes the settings window, so it can never reach into a 1:1 or 16:9 frame
- Reset asks first: the button says "Sure?" for 3 seconds, a second click resets
- `/vcrop 9:16`, `4:5`, `1:1`, `16:9` say the new format in the chat, and the help lists them
- "Move..." is greyed out in recording mode: the combat text box can no longer be opened into a recording. Its tooltip says why
- The "Done" button has its own tooltip title
- Right crop advice for OBS everywhere (tooltip, README, CurseForge page): enter the values in the crop of the game capture item (Edit Transform, Ctrl+E), not in a Crop/Pad filter, which would crop the source on every canvas, a 16:9 stream too. Notes on streaming in 16:9 at the same time and on recording in another resolution
- The combat text box has its own word in every language, never the word for the crop frame
- New: safe zone templates for video editors, transparent 1080×1920 PNGs per platform in `docs/templates` (made from the addon's own numbers by `tools/templates.py`)

**VertiCrop 1.5.0**

- **Move combat text**: the game's own floating combat text about you (damage taken, heals received) starts where you want it, for example inside the 9:16 frame, and is drawn above other frames. "Move..." in the settings shows a small see-through box to drag: the real text appears at its line and follows the box while you drag; a sample number in the game's size rises from it like the game's text. Right-click on the box finishes. Font, colours and float mode stay the game's; the game's self combat text must be on in the game options (VertiCrop never changes game settings, and says so in the chat when it is off). Off by default; switched off, the game's own place comes back. Exact at every UI scale, back in place after Alt+Z, cinematics and loading screens, and safe with the secret combat values of WoW Forever (the game's combat text frame is only shifted as a whole, none of its data is touched)
- The combat text box never ends up in a recording: it closes with the settings window, when recording mode goes on and when the overlay goes off
- The frame is the OBS crop to the pixel: no column of the border or the darkening reaches into the video
- Easier to read on any ground: dead zones have a solid red inner edge, the yellow lines and the grid a thin shadow, the labels are a quarter larger, and "Safe box" sits above its top line, out of the space for your UI
- Crop values for OBS show top and bottom when there is something to cut there: 16:9 on a 16:10 screen (1920 × 1200: 60 and 60), or one pixel off an odd window height
- Recording mode is off after every login, like the overlay; a /reload keeps both as they were. The recording key always starts a clean recording mode, also right after hiding the overlay, and the recording mode checkbox shows the overlay too
- The settings key and `/vcrop opt` open and close the window. Reset keeps the overlay shown. "Dead zones" is greyed out for formats other than 9:16, like the safe box
- The game's Options → AddOns page lists the commands; its button opens the VertiCrop window without closing the game's options, and the window stays when you close them
- Key bindings start with "VertiCrop:", so you find them under "AddOns" in the game's key bindings
- Chat lines after the loading screen: new installs get one line on how to start (with the addon menu at the minimap on Retail and WoW Forever, the Classic clients have none), players who update hear once about Move combat text
- Right click in the addon menu at the minimap works on every client; a broken saved window position no longer breaks the settings window
- Clearer words: "Dead zones" in every tooltip; in Russian and French the safe box got its own word, so "frame" means only the crop frame
- "How to use it" in five steps: an Edit Mode layout for recording, combat text, which OBS source, why 1440p gives a sharper clip

**VertiCrop 1.4.1**

- Addon menu at the minimap: a tooltip shows whether the overlay and recording mode are on, and what a click does. Left click opens the settings, right click switches the overlay on or off

**VertiCrop 1.4.0**

- New format 16:9 for ultrawide screens (21:9, 32:9): see which part of the screen a normal YouTube video keeps, with the crop values for OBS (on 3440 × 1440: 2560 × 1440, left 440, right 440). `/vcrop 16:9` switches to it. On a 16:9 screen the frame is the whole screen

**VertiCrop 1.3.2**

- The settings window remembers where you dragged it, also after /reload and the next login. Reset keeps the place

**VertiCrop 1.3.1**

- The red zones are called "Dead zones" now: the old name "Safe zones (red)" read as if red were safe, next to the yellow safe box. The platform choice is called "Platform"
- The settings window is a little wider, and every text in it fits on one line in every language: the crop values for OBS are two fixed lines (size, then left and right), long notes are shorter. A test checks the length of every text in all 9 languages
- Chinese tooltip of the dead zones reworded

**VertiCrop 1.3.0**

- The yellow safe box has a step on the right: beside the side buttons it keeps clear of them as before, above the button column it reaches out to the edge that tall phones cut (9 %). On 1920 × 1080 that is about 88 px more room at the top right, for example for the target frame. The step follows the chosen platform: YouTube Shorts, TikTok, Instagram Reels or All

**VertiCrop 1.2.3**

- Crop values for OBS stay even in windowed mode with an odd window size (for example 1600 × 899: 506 × 898 instead of 506 × 899); video encoders need even sizes. 1:1 stays square there too

**VertiCrop 1.2.2**

- Up to date on Wrath of the Lich King Classic (3.4.5 and 3.80.2) and Cataclysm Classic (4.4.2) too, not only listed as out of date there

**VertiCrop 1.2.1**

- Own icon in the addon list and in the addon menu at the minimap: the 9:16 frame with its safe zones

**VertiCrop 1.2.0**

- The overlay starts off at every login: it is a tool for setting up your UI and recording, not for playing. Switch it on with `/vcrop`, your key binding, the settings window or the addon menu at the minimap; all other settings are kept
- The first time after installing, one chat line tells how to switch it on

**VertiCrop 1.1.0**

- New "Safe box" (yellow, on by default): keep what matters inside it and it stays visible even with long captions, automatic subtitles and on tall phones (19.5:9, 20:9) that fill the screen and cut the sides of a 9:16 video. It adds a reserve to the red zones of the chosen platform: 4 % at the top, 9 % at the bottom, 5 % beside the buttons, 9 % on each side
- The red button zone on the right now covers only the lower part of the edge, where the like, comment and share buttons are; the upper right corner is free again (for example for the target frame)

**VertiCrop 1.0.0**

- First release: a 9:16 crop frame over the game, the screen outside it darkened (0–100 %), a thin border just outside the frame
- Safe zones of YouTube Shorts, TikTok and Instagram Reels, or "All" (the largest margin of every side), with names on them
- Rule-of-thirds grid and center cross
- Recording mode: hides everything inside the frame, so only the dark sides and the border stay, outside the crop
- Formats 9:16, 4:5 (Instagram feed) and 1:1
- Crop values for OBS in pixels (width, height, left, right): in the settings window and with `/vcrop px`
- Settings window (`/vcrop opt`, the game's AddOns options and the addon menu at the minimap), key bindings, 9 languages
- One download for Retail, Classic Era, Mists of Pandaria Classic, TBC Anniversary and WoW Forever
