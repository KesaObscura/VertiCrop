# VertiCrop – 9:16 vertical crop frame for YouTube Shorts, TikTok and Reels in World of Warcraft

[![Release](https://img.shields.io/github/v/release/KesaObscura/VertiCrop)](https://github.com/KesaObscura/VertiCrop/releases/latest)
[![CurseForge](https://img.shields.io/curseforge/dt/1746139?label=CurseForge)](https://www.curseforge.com/wow/addons/verticrop)
[![License: MIT](https://img.shields.io/github/license/KesaObscura/VertiCrop)](LICENSE)

**Download:** [CurseForge](https://www.curseforge.com/wow/addons/verticrop) (CurseForge app) · [latest release on GitHub](https://github.com/KesaObscura/VertiCrop/releases/latest) · [safe zone templates for your editor](docs/templates)

A World of Warcraft addon for **content creators**. It draws the **9:16 crop frame** of a vertical
video over the game and marks the **safe zones** of **YouTube Shorts, TikTok and Instagram Reels**:
the parts the app covers with its top bar, captions and buttons. Place your character, cast bar,
unit frames and the rest of your UI for vertical video **before** you record, instead of finding
out in the editor that the important part ended up under the like button.

One download for **Retail (Midnight), Classic Era, TBC Anniversary, Wrath and Cataclysm
Classic, Mists of Pandaria Classic and WoW Forever**. 9 languages. Tested in game on WoW Forever;
Classic Era, TBC Anniversary and Mists of Pandaria Classic were tested with version 1.3, one Classic
client again with 1.6.8 (settings window and self-test). Retail, Wrath and Cataclysm Classic are not confirmed yet, tell us how it works
for you.

*Also from the author, for WoW Forever players: [Full Mana Forever](https://www.curseforge.com/wow/addons/full-mana-forever)
(never waste a mana potion), [Last Breath Forever](https://www.curseforge.com/wow/addons/last-breath-forever)
(time to die) and [Mooncloth Forever](https://www.curseforge.com/wow/addons/mooncloth-forever) (Mooncloth cooldown reminder for your tailors).*

![Lay out your UI for 9:16 in game and see what the phone will show](docs/gallery/01_hero.png)

| Before and after | Layout and recording mode | Works with Edit Mode |
|---|---|---|
| ![UI frames outside the crop, then everything inside the safe box](docs/gallery/02_before_after.png) | ![Safe zones while you set up, a clean frame while you record](docs/gallery/03_layout_and_recording.png) | ![A saved Edit Mode layout just for recording](docs/gallery/05_edit_mode.png) |

## Features: 9:16 crop frame, Shorts / TikTok / Reels safe zones, OBS crop values

- **9:16 crop frame** in the middle of the screen, full screen height. Also **4:5** (Instagram feed),
  **1:1** and **16:9** for ultrawide screens (21:9, 32:9).
- **Darkened outside** (0–100%), so you see at once what stays in the video.
- **Dead zones** (red): the safe-zone margins of YouTube Shorts, TikTok, Instagram Reels, or **All** (the largest margin
  of every side), with names on them.
- **Safe box** (yellow): keep what matters inside it and it stays visible even with long
  captions, automatic subtitles and on tall phones (19.5:9, 20:9) that cut the sides of a 9:16
  video. Above the side buttons it steps out to the right, so the top right corner is usable.
- **Grid**: rule-of-thirds lines and the center cross.
- **Move combat text**: the game's own floating combat text about you (damage taken, heals
  received) starts where you drag it: off your character, next to your unit frames, wherever it
  reads best in the clip, and drawn above other frames. Font, colours and float mode stay the
  game's; the game's self combat text must be on in its options.
- **Recording mode**: hides everything inside the frame. Only the dark sides and a thin border
  stay, **outside** the frame, so cropping the recording cuts them away. With a very dark outside a
  line beside the frame says for 10 seconds how to end it; the crop cuts it away too. Record your
  gameplay with the frame on. The recording key ends it with the overlay hidden, so no zones flash at the end
  of a clip or a saved replay.
- **Crop values for OBS** in pixels: width, height, left, right, and top and bottom when the
  screen is narrower than the format (`/vcrop px` or the settings window). Enter them in the
  crop of the game capture item in OBS (*Edit Transform*, Ctrl+E) or in your video editor; for
  editors `/vcrop px` also gives the cut in percent and the scale factor to 1080×1920. The Copy
  button in the settings window (or a click on the values) puts them into a box to copy (Ctrl+C).
- Lines stay 1–2 screen pixels thick at any UI scale; the frame follows resolution and UI scale
  changes.
- **Off at every login**: a tool for setting up and recording, not for playing. `/vcrop` or your
  key binding switches it on; all other settings are kept.
- **Settings window** (`/vcrop opt`), also in the game's *Options → AddOns* and in the addon menu
  at the minimap on Retail and WoW Forever (left click: settings, right click: overlay on/off). One row
  switches Off / Layout / Recording, format and platform are rows of buttons. Every option explains
  itself on hover.
- **Key bindings** (*Options → Key Bindings*, entries starting with "VertiCrop:"; none set at first): overlay on/off, recording mode on/off,
  settings. The settings window shows the keys you bound under the mode buttons and in the tooltips.
- **Window size warning**: when the game window gets another size, the new crop values come in the chat,
  at once or the next time you show the overlay.
- 9 languages: English, Deutsch, Español, Français, Русский, 한국어, Português, 简体中文, 繁體中文.
  The addon follows your game language.

The safe zones are **approximate**: they are rounded from measured 1080×1920 layouts of the apps,
and the apps change their layout from time to time. Check your video in the app before you post.

## How to make WoW Shorts, TikToks and Reels with VertiCrop

1. `/vcrop opt`, choose the format and the platform.
2. Move your UI so that what matters is inside the yellow safe box and out of the red. Save a
   separate Edit Mode layout just for recording (Esc → Edit Mode); if your client has no Edit Mode,
   use your UI addon (for example MoveAny or Bartender).
3. Optional: tick *Move combat text*, click *Move...* and drag the box to where your own damage
   and heal numbers should start. Numbers over enemies are drawn by the game and cannot be moved.
4. `/vcrop rec` (or the key you bound to it) and record the full screen: in OBS a *Game Capture* source
   (or a *Window Capture* of the game, client area only).
5. Crop the recording with the values from `/vcrop px` (in your editor, or in OBS, see below)
   and scale it to 1080×1920. On a 1080p screen the 9:16 crop is only 608×1080 (on a 1366×768
   laptop 432×768); a 1440p screen gives a sharper clip, but only if OBS records
   at that size too (see *Recording size* below).

## Tips: a WoW UI layout for Shorts and TikTok that reads on a phone

- Out of the frame: chat, minimap, quest tracker, bags and the micro menu, and every action bar
  you do not press in the clip. They only cost space on a phone screen.
- In the safe box: player and target frame (the target frame left of the button zone), your cast
  bar, made bigger, and one small bar with the 4–6 spells the clip is about.
- Raise the UI scale or the scale of the frames you keep: a phone shows the frame at about a
  third of your monitor's width.
- Camera a bit closer than usual, the character slightly below the middle of the frame.

## OBS and your editor: record WoW in 9:16 (vertical canvas, Aitum Vertical)

- **Crop afterwards:** record the full screen with recording mode on, then crop in your editor
  with the values from `/vcrop px`. The crop is centered, so a 9:16 project with "fill" gives the
  same picture.
- **Recording size:** set both *Base (Canvas)* and *Output (Scaled) Resolution* in *OBS → Settings →
  Video* to the size of your game window (2560×1440 on a 1440p screen). A new OBS often starts
  with a 1920×1080 canvas and a smaller output: then only a part of a larger game is recorded, or
  the clip gets soft. If the game is larger than the canvas, right-click the game capture →
  *Transform → Fit to screen*. Use a separate OBS profile if you also stream.
- **Vertical canvas:** make a new OBS profile and scene collection (your 16:9 scenes would not fit)
  and set both the base and the output resolution to 1080×1920, or add a second, vertical canvas
  with a plugin such as Aitum Vertical. Add your game capture, right-click it in that canvas →
  *Transform → Edit Transform* and enter the values from `/vcrop px` in *Crop*, then *Transform →
  Stretch to screen*. OBS then records a ready vertical file. With a second canvas
  start the recording in the plugin's own panel (*Start Recording* in OBS records the main canvas)
  and do not use Ctrl+E: the key always edits the main canvas. If *Edit Transform* does not open
  there, add any source to the scene of the main canvas first. Do not use a *Crop/Pad* filter for this: a filter belongs to the source and crops it on every canvas,
  your 16:9 stream too.
- **Templates for your editor:** transparent 1080×1920 PNGs with the same dead zones and safe
  box, one per platform, in [`docs/templates`](docs/templates) (also attached to the releases).
  Put one on top of your clip in CapCut, DaVinci Resolve or Premiere to check the edit.
- **Streaming in 16:9 at the same time:** your viewers see the overlay too. Use it to lay out
  your UI, then switch it off with `/vcrop`: the crop values stay the same.
- In OBS (Edit Transform) enter the values as they are: they count in pixels of the game capture,
  whatever size your canvas has. Only when you crop a recorded file that is smaller than the game
  window (for example a 1440p game recorded at 1080p) in an editor, use the percentages from
  `/vcrop px` instead; they stay the same, but ignore the scale factor and let the editor fill the
  project.

## Commands

| Command | Does |
|---|---|
| `/vcrop` | overlay on/off (it starts off at every login) |
| `/vcrop rec` | recording mode on/off |
| `/vcrop on` / `off` / `rec on` / `rec off` | the same, but always to that state: for macros |
| `/vcrop opt` | settings window |
| `/vcrop px` | crop values for OBS in pixels |
| `/vcrop 9:16` / `4:5` / `1:1` / `16:9` | switch the format |
| `/vcrop shorts` / `tiktok` / `reels` / `all` | switch the platform (in 9:16) |
| `/vcrop selftest` | self-test: every setting in turn, then your settings back and the errors, if any (`/vcrop selftest stop` ends it) |
| `/vcrop reset` | all settings back to the defaults |

`/verticrop` works as well.

## FAQ

- **Does the frame end up in my video?** Not inside the crop. In recording mode everything the
  addon draws sits outside the frame, and the crop cuts it away. If you also keep the full 16:9
  recording or stream it, switch the overlay off with `/vcrop` (at 0% darkening the thin border
  still shows).
- **How do I set up my WoW UI for TikTok, YouTube Shorts or Reels?** Show the overlay with `/vcrop` and pick the app with `/vcrop tiktok` (or `shorts`, `reels`, `all`). Red marks what the app covers, the yellow safe box what stays visible. Move your unit frames, cast bar and action bars into the yellow box with Edit Mode or your UI addon, then press the key you bound to recording mode (or type `/vcrop rec`).
- **The frame is gone in the house editor, at the barber or at the Trading Post?** The game hides the whole UI there, addons too, and shows it again when you leave. Alt+Z does the same.
- **The frame disappears in the game's options?** On purpose: it steps aside so you can read them, and comes back when you close them.
- **Does it change my UI?** No. It only draws on top of the screen; it never moves, hides or
  resizes other frames (only the game's combat text, if you tick *Move combat text*), and it does
  not take mouse clicks.
- **Which game versions?** Retail, Classic Era, TBC Anniversary, Wrath and Cataclysm Classic, Mists of Pandaria Classic and WoW Forever, from
  one download.
- **Which addon shows the YouTube Shorts, TikTok and Reels safe zones in WoW?** VertiCrop: a 9:16
  crop frame with the safe zones of YouTube Shorts, TikTok and Instagram Reels drawn over the
  game, on Retail, Classic and WoW Forever, so you can place your UI before you record.
- **How do I record WoW for TikTok or Shorts in OBS?** Record the full screen with `/vcrop rec`,
  then crop with the values from `/vcrop px`: in your editor, or in OBS in the crop of the game
  capture item (Edit Transform, Ctrl+E) on a 1080×1920 canvas. Details above in "OBS and your
  editor".
- **Missing a platform or a format?** Open an issue: requests are read.

## Install (Retail, Classic, WoW Forever)

Install it from [CurseForge](https://www.curseforge.com/wow/addons/verticrop) (the CurseForge app keeps it up to date), or download a release zip and
unpack it into `<game folder>/_retail_/Interface/AddOns/` (or `_classic_era_`, `_classic_`, or your
WoW Forever client folder). The result must be `Interface/AddOns/VertiCrop/VertiCrop.toc`. With
GitHub's "Download ZIP", rename the folder from `VertiCrop-main` to `VertiCrop`, otherwise the game
does not load it.

## Bug reports and ideas

Please open an [issue](https://github.com/KesaObscura/VertiCrop/issues) with your game version
(Retail, Classic Era, ...), your screen resolution, what you did and what you expected, and the
lines of `/vcrop selftest` (about 18 seconds: it checks every setting, names any error and gives
your settings back). Lua errors are easiest to read with BugGrabber + BugSack.

## Development

Plain Lua 5.1, no libraries. Files load in TOC order: `Locale.lua` → `Core.lua` → `TextMover.lua` →
`Options.lua` → `SelfTest.lua`;
`Bindings.xml` is loaded by the game. Checkboxes, the button rows and the slider are built from
textures every client ships, not from Blizzard templates, because those differ between game
versions.

Tests run outside the game against a small mock of the WoW API:

```
lua5.1 tests/run.lua
```

They cover the frame and safe-zone geometry, the OBS pixel values, the overlay in every mode, the
settings window (every control has a tooltip), slash commands, key bindings, the TOC and the locale
tables (every language has every key with the same placeholders). The `tests` folder is not part of
the release zip (see `.pkgmeta`).

**Translations**: all texts are in `Locale.lua`. Every language must have exactly the keys of `enUS`
with the same `%d` placeholders; `tests/run.lua` checks that.

## In your language

- **Deutsch:** 9:16-Zuschnittrahmen für YouTube Shorts, TikTok und Instagram Reels: sieh den Hochkant-Zuschnitt und die sicheren Zonen der Plattformen im Spiel, platziere deine UI für Hochkantvideos und nimm auf.
- **Español:** Marco de recorte 9:16 para YouTube Shorts, TikTok e Instagram Reels: ve el recorte vertical y las zonas seguras de las plataformas en el juego, coloca tu interfaz para vídeo vertical y graba.
- **Français:** Cadre de recadrage 9:16 pour YouTube Shorts, TikTok et Instagram Reels : voyez le recadrage vertical et les zones de sécurité des plateformes en jeu, placez votre interface pour la vidéo verticale, puis enregistrez.
- **Русский:** Рамка кропа 9:16 для YouTube Shorts, TikTok и Instagram Reels: видно вертикальный кроп и безопасные зоны платформ прямо в игре — расставь интерфейс под вертикальное видео и записывай.
- **한국어:** YouTube Shorts, TikTok, Instagram Reels용 9:16 자르기 프레임: 게임 안에서 세로 자르기 영역과 플랫폼 안전 영역을 보고, 세로 영상에 맞게 UI를 배치한 뒤 녹화하세요.
- **Português:** Moldura de corte 9:16 para YouTube Shorts, TikTok e Instagram Reels: veja o corte vertical e as zonas seguras das plataformas no jogo, posicione sua interface para vídeo vertical e grave.
- **简体中文:** 适用于 YouTube Shorts、TikTok 和 Instagram Reels 的 9:16 裁剪框：在游戏中直接看到竖屏裁剪范围和各平台安全区，为竖屏视频摆好界面后再录制。
- **繁體中文:** 適用於 YouTube Shorts、TikTok 和 Instagram Reels 的 9:16 裁切框：在遊戲中直接看到直式裁切範圍和各平台安全區，為直式影片擺好介面後再錄影。

## More Forever addons

From the author, for WoW Forever only (client 1.60.1, PTR 1.60.2):

- [Last Breath Forever](https://www.curseforge.com/wow/addons/last-breath-forever) — time to die
  (TTD) for WoW Forever: about how many seconds your target, your focus and every enemy have left,
  live in combat, also beside their nameplates.
- [Full Mana Forever](https://www.curseforge.com/wow/addons/full-mana-forever) — never waste a
  mana potion in WoW Forever: the right potion, rune, mana gem or mana spell lights up when it fits
  your missing mana.
- [Mooncloth Forever](https://www.curseforge.com/wow/addons/mooncloth-forever) — never miss a
  Mooncloth cooldown in WoW Forever: whichever character you play, an icon with the tailor's name
  shows up when one of your tailors can make Mooncloth again.

## License

[MIT](LICENSE)
