**9:16 crop frame and safe zones for YouTube Shorts, TikTok and Instagram Reels in World of Warcraft — lay out your UI for vertical video before you hit record. Retail, Classic and WoW Forever.**

VertiCrop draws the **9:16 crop frame** over World of Warcraft and marks the **safe zones** of the apps: the top bar, the captions and the like/comment/share buttons that cover your video on the phone. Place your character, cast bar and UI for vertical video **before** you hit record, record a clean frame with **one key** (yours to bind) or `/vcrop rec`, and crop it with the **OBS crop values** VertiCrop gives you, instead of finding out in the editor that your health bar ended up under the like button.

![9:16 crop frame with YouTube Shorts, TikTok and Instagram Reels safe zones in World of Warcraft; on the phone: the cropped vertical video](https://raw.githubusercontent.com/KesaObscura/VertiCrop/main/docs/gallery/01_hero.png)

**New in 1.6.2:** a new icon and a new settings window: one row Off / Layout / Recording, format and platform as rows of buttons, sections with headings, a Copy button for the crop values. Since 1.6.7: enter the crop values in OBS as they are; the older advice here to scale them was wrong.

One download for **Retail (Midnight), Classic Era, TBC Anniversary, Wrath and Cataclysm Classic, Mists of Pandaria Classic and WoW Forever** (see *Tested so far*).

*Features asked for in the comments get built. Tell us what you need: comment here or open an issue on [GitHub](https://github.com/KesaObscura/VertiCrop/issues).*

*Also from the author, for WoW Forever players: [Full Mana Forever](https://www.curseforge.com/wow/addons/full-mana-forever) (never waste a mana potion), [Last Breath Forever](https://www.curseforge.com/wow/addons/last-breath-forever) (time to die) and [Mooncloth Forever](https://www.curseforge.com/wow/addons/mooncloth-forever) (Mooncloth cooldown reminder for your tailors).*

## Features: 9:16 crop frame, Shorts / TikTok / Reels safe zones, OBS crop values

- **9:16 crop frame** in the middle of your screen, full screen height. Also **4:5** (Instagram feed), **1:1** (square) and **16:9** for ultrawide screens (21:9, 32:9): the part a normal YouTube video keeps.
- **Darkened outside the frame** (0–100%): you see at a glance what stays in your video.
- **Dead zones** (red) — the safe-zone margins of **YouTube Shorts**, **TikTok**, **Instagram Reels**, or **All** — the largest margin of every side, safe for posting the same clip everywhere.
- **Safe box** (yellow): keep what matters inside it and it stays visible even with long captions, automatic subtitles and on tall phones (19.5:9, 20:9) that cut the sides of a 9:16 video. Above the side buttons it steps out to the right, so the top right corner is usable (for example for the target frame).
- **Grid**: rule-of-thirds lines and a center cross to place your character.
- **Move combat text**: the game's own floating combat text about you (damage taken, heals received) starts where you drag it — off your character, next to your unit frames, wherever it reads best in the clip — and is drawn above other frames. Font, colours and float mode stay the game's (its self combat text must be on in the game options); switched off, the game's own place comes back.
- **Recording mode**: one key hides everything inside the frame. Only the dark sides and a thin border stay — **outside** the frame, so cropping cuts them away. With a very dark outside a line beside the frame says for 10 seconds how to end it; the crop cuts it away too. Record with the frame on. The same key ends it with the overlay hidden: no zones flash at the end of a clip or a saved replay.
- **Crop values for OBS** in pixels (width, height, left, right; top and bottom when the screen is narrower than the format): enter them in the crop of the game capture item in OBS (*Edit Transform*, Ctrl+E) or in your video editor. `/vcrop px` prints them, plus the cut in percent and the scale factor for your video editor; the Copy button in the settings window (or a click on them) puts them into a box to copy (Ctrl+C).
- **Sharp at any UI scale**: lines are 1–2 screen pixels thick, the frame follows resolution and UI scale changes.
- **Off at every login**: a tool for setting up and recording, not for playing — `/vcrop` or your key binding switches it on, all other settings are kept.
- **Settings window** with one row Off / Layout / Recording, format and platform as buttons, and an explanation on every option: `/vcrop opt`, the game's *Options > AddOns*, or, on Retail and WoW Forever, the addon menu at the minimap (left click: settings, right click: overlay on/off).
- **Key bindings** (none set at first: *Options > Key Bindings*, entries starting with "VertiCrop:"): overlay on/off, recording mode on/off, settings; the settings window shows your keys.
- **Window size warning**: when the game window gets another size, VertiCrop says the new crop values in the chat, at once or the next time you show the overlay.
- Never moves your frames: it only draws on top of the screen and lets every mouse click through (only the game's combat text moves, if you tick *Move combat text*).
- 9 languages: English, Deutsch, Español, Français, Русский, 한국어, Português, 简体中文, 繁體中文.

## How to make WoW Shorts, TikToks and Reels with VertiCrop

1. `/vcrop opt` — choose the format and the platform.
2. Move your UI so that what matters is inside the yellow safe box and out of the red. Save a separate **Edit Mode layout just for recording** (Esc > Edit Mode); if your client has no Edit Mode, use your UI addon (for example MoveAny or Bartender).
3. Optional: tick **Move combat text**, click *Move...* and drag the box to where your own damage and heal numbers should start. Numbers over enemies are drawn by the game and cannot be moved.
4. `/vcrop rec` or the key you bound to it — record the full screen: in OBS a *Game Capture* source (or a *Window Capture* of the game, client area only).
5. Crop the recording with the values from `/vcrop px` (in your editor, or in OBS, see below) and scale it to 1080×1920. On a 1080p screen the 9:16 crop is only 608×1080; a 1440p screen gives a sharper clip, but only if OBS records at that size too (see *Recording size* below).

![Before: frames outside the crop. After: everything inside the safe box](https://raw.githubusercontent.com/KesaObscura/VertiCrop/main/docs/gallery/02_before_after.png)

## Tips: a WoW UI layout for Shorts and TikTok that reads on a phone

- **Out of the frame:** chat, minimap, quest tracker, bags, micro menu and every action bar you do not press in the clip.
- **In the safe box:** player and target frame (the target frame left of the button zone), a bigger cast bar, one small bar with the 4–6 spells the clip is about.
- **Bigger:** a phone shows the frame at about a third of your monitor's width — raise the scale of what you keep.
- **Camera** a bit closer than usual, the character slightly below the middle of the frame.

## OBS and your editor: record WoW in 9:16 (vertical canvas, Aitum Vertical)

- **Crop afterwards:** record the full screen in recording mode and crop in your editor with the values from `/vcrop px`. The crop is centered, so a 9:16 project with "fill" gives the same picture.
- **Recording size:** in *OBS > Settings > Video* set both *Base (Canvas)* and *Output (Scaled) Resolution* to the size of your game window (2560×1440 on a 1440p screen). A new OBS often starts with a 1920×1080 canvas and a smaller output: then only a part of a larger game is recorded, or the clip gets soft. If the game is larger than the canvas, right-click the game capture > *Transform > Fit to screen*. Use a separate OBS profile if you also stream.
- **Vertical canvas:** make a new OBS profile and scene collection (your 16:9 scenes would not fit) and set both the base and the output resolution to 1080×1920, or add a second, vertical canvas with a plugin such as Aitum Vertical. Add the game capture, right-click it in that canvas > *Transform > Edit Transform*, enter the values from `/vcrop px` in *Crop*, then *Transform > Stretch to screen*: OBS records a ready vertical file. With a second canvas start the recording in the plugin's own panel (*Start Recording* in OBS records the main canvas) and do not use Ctrl+E: the key always edits the main canvas. If *Edit Transform* does not open there, add any source to the scene of the main canvas first. **Not as a *Crop/Pad* filter**: a filter belongs to the source and crops it on every canvas, your 16:9 stream too.
- **Templates for your editor:** transparent 1080×1920 PNGs with the same dead zones and safe box, one per platform, on [GitHub](https://github.com/KesaObscura/VertiCrop/tree/main/docs/templates). Put one on top of your clip in CapCut, DaVinci Resolve or Premiere.
- **Streaming in 16:9 at the same time:** your viewers see the overlay too. Lay out your UI with it, then switch it off with `/vcrop`; the crop values stay the same.
- In OBS (Edit Transform) enter the values as they are: they count in pixels of the game capture, whatever size your canvas has. Only when you crop a recorded file that is smaller than the game window (for example a 1440p game recorded at 1080p) in an editor, use the percentages from `/vcrop px` instead; they stay the same, but ignore the scale factor and let the editor fill the project. On a 1366×768 laptop the 9:16 crop is only 432×768.

![Layout mode with the zones, recording mode with a clean frame](https://raw.githubusercontent.com/KesaObscura/VertiCrop/main/docs/gallery/03_layout_and_recording.png)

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

## Looking for a vertical video overlay for WoW?

VertiCrop is a **9:16 overlay** for World of Warcraft: a vertical crop guide and a **safe area / safe margin template** of YouTube Shorts, TikTok and Instagram Reels, right in the game. For streamers and content creators who cut WoW clips for phones: raid kills, PvP, dungeons, guides. Also **4:5** for the Instagram feed, **1:1** square and **16:9 on ultrawide monitors** (21:9, 32:9).

## About the safe zones (safe area) of Shorts, TikTok and Reels

The safe zones are rounded from measured 1080×1920 layouts of YouTube Shorts, TikTok and Instagram Reels. The apps change their layout from time to time, so treat them as a guide and check your video in the app before you post. Spotted a zone that is off? Tell us in the comments.

## Tested so far

- **WoW Forever 1.60.1 and PTR 1.60.2:** on 1.6.6: not marked out of date, the name in the AddOns list, the addon menu at the minimap with its tooltip, the chat line of `/vcrop`, the settings window and Options > AddOns, `/vcrop selftest` in and out of combat. On 1.6.8 (1.60.1): the crop values, the settings window, the recording key, the addon menu, `/vcrop selftest` in and out of combat. At the launch (1.60.1), on 1.5.2: combat text mover in combat, after Alt+Z and loading screens, the recording key, Reset.
- **Classic Era 1.15.9, TBC Anniversary 2.5.6, Mists of Pandaria Classic 5.5.4:** on 1.3: loads, recording mode, icon; on TBC and Mists also dead zones and safe box (one Classic client fully tested again on 1.5.0). On 1.6.8, one Classic client: `/vcrop`, the settings window, Options > AddOns, `/vcrop selftest`.
- **OBS crop** checked to the pixel on a 1920×1080 recording.
- **Not confirmed in game yet:** Retail (Midnight, 12.1.7 and 12.2.0), Wrath and Cataclysm Classic. Playing one? Tell us in the comments.

## FAQ

- **Does the frame end up in my video?** Not inside the crop: in recording mode everything VertiCrop draws sits outside the frame. Keeping the full 16:9 recording too, or streaming it? Switch the overlay off with `/vcrop` (at 0% darkening the thin border still shows).
- **How do I set up my WoW UI for TikTok, YouTube Shorts or Reels?** Show the overlay with `/vcrop` and pick the app with `/vcrop tiktok` (or `shorts`, `reels`, `all`). Red marks what the app covers, the yellow safe box what stays visible. Move your unit frames, cast bar and action bars into the yellow box with Edit Mode or your UI addon, then press the key you bound to recording mode (or type `/vcrop rec`).
- **The frame is gone in the house editor, at the barber or at the Trading Post?** The game hides the whole UI there, addons too, and shows it again when you leave. Alt+Z does the same.
- **The frame disappears in the game's options?** On purpose: it steps aside so you can read them, and comes back when you close them.
- **Does it move or hide my UI?** No. It only draws on top (it moves only the game's combat text, if you tick *Move combat text*).
- **Which game versions?** Retail, Classic Era, TBC Anniversary, Wrath and Cataclysm Classic, Mists of Pandaria Classic and WoW Forever, from one download (see *Tested so far*).
- **How do I record WoW for TikTok or YouTube Shorts?** Lay out your UI with VertiCrop's 9:16 frame and safe zones, start recording mode (`/vcrop rec` or the key you bound to it), record the full screen (OBS Game Capture), then crop it with the values from `/vcrop px` and scale it to 1080×1920.
- **What are the OBS crop values for 9:16 on a 1920×1080 screen?** 608×1080: crop 656 px left and 656 px right (34.2% each), then scale ×1.78 of the original size, or let your editor fill a 1080×1920 project (the crop is centered). `/vcrop px` gives the numbers for your own resolution and format.
- **Does VertiCrop record or control OBS?** No. It only draws on the game screen and tells you the crop values; you record and crop in OBS or your editor. It also cannot know whether you are recording: the recording key only switches the overlay.
- **Does it work with ElvUI, Bartender or my unit frames?** Yes: VertiCrop never moves your frames, it only draws on top, so you move them with your UI addon as usual.

## Bug reports

Please include your game version, your screen resolution, what you did and what you expected, and the lines of `/vcrop selftest` (about 18 seconds, it checks every setting and names any error; your settings come back). Lua errors are easiest to read with BugGrabber + BugSack.

Source code and issues: [GitHub](https://github.com/KesaObscura/VertiCrop).

Vollständig auf Deutsch · Totalmente en español · Entièrement en français · Полностью на русском · 한국어 완전 지원 · Totalmente em português · 完整简体中文 · 完整繁體中文 — the addon follows your game language.

- **Deutsch:** 9:16-Zuschnittrahmen für YouTube Shorts, TikTok und Instagram Reels: sieh den Hochkant-Zuschnitt und die sicheren Zonen der Plattformen im Spiel, platziere deine UI für Hochkantvideos und nimm auf.
- **Español:** Marco de recorte 9:16 para YouTube Shorts, TikTok e Instagram Reels: ve el recorte vertical y las zonas seguras de las plataformas en el juego, coloca tu interfaz para vídeo vertical y graba.
- **Français :** Cadre de recadrage 9:16 pour YouTube Shorts, TikTok et Instagram Reels : voyez le recadrage vertical et les zones de sécurité des plateformes en jeu, placez votre interface pour la vidéo verticale, puis enregistrez.
- **Русский:** Рамка кропа 9:16 для YouTube Shorts, TikTok и Instagram Reels: видно вертикальный кроп и безопасные зоны платформ прямо в игре — расставь интерфейс под вертикальное видео и записывай.
- **한국어:** YouTube Shorts, TikTok, Instagram Reels용 9:16 자르기 프레임: 게임 안에서 세로 자르기 영역과 플랫폼 안전 영역을 보고, 세로 영상에 맞게 UI를 배치한 뒤 녹화하세요.
- **Português:** Moldura de corte 9:16 para YouTube Shorts, TikTok e Instagram Reels: veja o corte vertical e as zonas seguras das plataformas no jogo, posicione sua interface para vídeo vertical e grave.
- **简体中文：** 适用于 YouTube Shorts、TikTok 和 Instagram Reels 的 9:16 裁剪框：在游戏中直接看到竖屏裁剪范围和各平台安全区，为竖屏视频摆好界面后再录制。
- **繁體中文：** 適用於 YouTube Shorts、TikTok 和 Instagram Reels 的 9:16 裁切框：在遊戲中直接看到直式裁切範圍和各平台安全區，為直式影片擺好介面後再錄影。

## More addons for WoW Forever

From the author, for WoW Forever only (client 1.60.1, PTR 1.60.2):

- [Last Breath Forever](https://www.curseforge.com/wow/addons/last-breath-forever) — time to die (TTD) for WoW Forever: about how many seconds your target, your focus and every enemy have left, live in combat, also beside their nameplates.
- [Full Mana Forever](https://www.curseforge.com/wow/addons/full-mana-forever) — never waste a mana potion in WoW Forever: the right potion, rune, mana gem or mana spell lights up when it fits your missing mana.
- [Mooncloth Forever](https://www.curseforge.com/wow/addons/mooncloth-forever) — never miss a Mooncloth cooldown in WoW Forever: whichever character you play, an icon with the tailor's name shows up when one of your tailors can make Mooncloth again.
