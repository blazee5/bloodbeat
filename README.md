# Bloodbeat

A small rhythm game for Windows, Linux and Mac, written in [Blood](https://github.com/anomalyco/blood). It plays
standard, taiko, catch and mania maps: `.osz` files, and the maps and skins you already have in osu!. It only reads the osu!
folder and never writes to it.

![The main menu of Bloodbeat](docs/menu.png)

![Bloodbeat playing a map with Autoplay](docs/play.png)

> [!NOTE]
> Bloodbeat is a fan project. It is not affiliated with osu! or ppy Pty Ltd and does not submit scores. It goes online only
> to browse maps, to look for a new version and, if you sign in, to read your profile and the rankings of maps. Blood
> itself is pre-alpha.

> [!WARNING]
> The whole project is made with AI, so there may be bugs. If you find one, please
> [open an issue](https://github.com/blazee5/bloodbeat/issues).

## Run

[Download Bloodbeat](https://github.com/blazee5/bloodbeat/releases/latest) for your system and unpack it.

**Windows** 10 or 11, 64-bit: open `bloodbeat.exe`. It is not signed, so Windows may say that it protected your PC: click
More info → Run anyway.

**Linux** on a 64-bit PC with glibc 2.35 or later: run `bloodbeat-linux-x64/bloodbeat`.

**NixOS** on a 64-bit PC: `nix run github:blazee5/bloodbeat`.

**Mac** with Apple silicon and macOS 15 or later: open the `.dmg` and drag Bloodbeat to Applications. It is not notarized
by Apple, so macOS blocks the first launch: open System Settings → Privacy & Security and click Open Anyway.

Windows and Linux need a graphics card with OpenGL 3.3. These two versions are new and were mostly tried on
virtual machines, so please open an issue if something is wrong.

### Maps

Bloodbeat finds the maps and skins of osu!lazer and osu!stable by itself. If you have both, a map is listed once. If your
osu! folder is not in the usual place, drop it on the window or choose it in Settings → Maps.

Press browse in the menu to search for maps, listen to them and download them. The maps come from
[osu.direct](https://osu.direct), a mirror that needs no account, and from [Mino](https://catboy.best) when the first one
does not answer. You can also drop an `.osz` file on the window, press
open a file in the same place, or open the file with Bloodbeat. Maps are unpacked into the `Songs` folder next to your settings.

On Linux this needs `curl`, which Windows and macOS already have.

### Editor

Bloodbeat makes and changes maps of all four modes. Press edit in the menu and choose a map, or right click a map in song select
and choose Edit. For a new map, drop an `.mp3`, `.ogg` or `.wav` file on the menu or on song select.

1. **Setup**: the names, the mode, the difficulty numbers, the combo colours and the preview point. New difficulties start empty
   or as a copy, and a difficulty of your own map can be deleted. Drop a picture or another song on the editor to change the
   background or the song.
2. **Timing**: play the song and tap T to the beat, then correct the BPM and the time of the first beat by ear with the
   metronome, or by eye with the wave of the song. The notes follow the beat unless you turn off "Carry the notes". Speed
   points change the slider speed, the volume, the sounds and kiai.
3. **Compose**: place the notes, and drag them on the field or on the timeline at the top. Taiko and mania have a field that
   scrolls. Catch is placed on the field of osu!, and its fruits fall beside it as in the game. Test plays the map from the
   place where you are.
4. **Design**: change the storyboard. Drop a picture on the window to add it where the song is, then give it commands: fade,
   move, size, stretch, turn, colour, effect, and a loop around a command. Drag a picture on the screen with its whole way,
   or the two ends of a move. Each picture has its layer and its place in the order, and is seen in all difficulties or only
   in this one. With nothing chosen, Wide screen lets the storyboard use the sides of the screen.

Choose the mode before the first note: a difficulty with notes can only go from osu! to catch and back.

Your maps are kept in the `Songs` folder next to your settings. A map of osu! is never changed: the first save makes a
copy of it there, with the difficulty you edited. Export packs a map into an `.osz` file in the `exports` folder, for
osu! and for other players.

### Account

Signing in is optional. It shows your name, avatar, rank and pp, and opens the online rankings in song select. Click Guest at
the top right of the menu, press sign in and then Authorize in the browser. Bloodbeat never sees your password.

osu! lets a program in only with an OAuth application, and its secret cannot be shipped with an open program. So a small
server keeps it: [`server/login.js`](server/login.js) adds the secret when a token is given out or renewed, about once a
day, and stores nothing. Your other requests go straight to osu!.

To sign in without that server, make an application of your own:

1. Press use an OAuth application of my own and open the osu! settings from there.
2. Under OAuth press New OAuth Application. Any name will do. The Application Callback URL has to be
   `http://localhost:42870`.
3. Copy the Client ID and the Client Secret into Bloodbeat, press sign in and then Authorize in the browser.

The tokens, and the secret of your own application, are kept in `account.json` next to your settings, not encrypted and
readable only by you, so do not share that file. Signing out revokes the token and deletes the file.

Skins (`.osk`) and replays (`.osr`) are opened the same way. A skin is put on at once. A replay of osu!lazer, osu!stable or
Bloodbeat opens with its results; you need to have its map.

### The Blood skin in osu!

[Bloodbeat-Blood.osk](https://github.com/blazee5/bloodbeat/releases/latest/download/Bloodbeat-Blood.osk) is the skin of Bloodbeat made for
osu! itself: open the file with osu!. It has all four modes, mania from 1 to 10 keys. Menus, ranks and sounds stay as they
are in osu!. A skin is only pictures, so there the sliders do not fill up, the pool in mania and the drum in taiko do not
follow your health, and the dish in catch is always full. The red and the blue of taiko are the ones of osu!.

### Build

Every system needs [Blood](https://github.com/anomalyco/blood) 0.0.28.

- Mac: install Xcode Command Line Tools, run `tools/ffmpeg.sh` once, then `tools/bundle.sh`.
- Linux: install Clang 19 or later, git, nasm and SDL 3.4 in `/usr/local`, run `tools/ffmpeg.sh` once,
  then `tools/bundle-linux.sh`.
- Windows: install Clang, git and the MSVC build tools and unpack `SDL3-devel-3.4.12-VC.zip` into `build/sdl`. Run
  `tools/ffmpeg.sh windows` on Linux or in WSL with `gcc-mingw-w64-x86-64` and nasm, copy `build/ffmpeg` over, then run
  `tools/bundle-windows.sh` in Git Bash.

On older x64 processors without AVX2, build with `BLOOD_CPU=x86-64`, as the downloads are.

`tools/blood-skin.sh` draws the Blood skin for osu!, `build/Bloodbeat-Blood.osk`, which is attached to every release. It needs a
Mac and takes the blood from `host/host_mac.m`.

### Files

- `src/app`: the window loop, settings, input, sounds of the interface and what is kept on the disk
- `src/screens`: the menu, song select, mods, settings, pause and results
- `src/stable`: the same screens in the look of osu!stable
- `src/play`: a map being played, breaks, practice and going through replays
- `src/draw`: shapes, colours, skins and storyboards
- `src/rules`: maps, judgement, score, health, mods, star rating and pp
- `src/mania`: the mania mode and its skins
- `src/taiko`: the taiko mode: its maps, rules, stars and drawing
- `src/catch`: the catch mode: its maps, rules, stars and drawing
- `src/files`: reading the libraries of osu!, `.osz` files and replays
- `src/edit`: the editor: reading and writing `.osu` and `.osb` files, the field, the timeline, timing, setup and storyboards
- `src/net`: the map mirror, signing in to osu!, downloads and the status in Discord
- `host`: the window, graphics, sound and video of each system in C and Objective-C, with fonts and sounds
- `server`: the Cloudflare Worker that keeps the secret of the shared OAuth application
- `tools`: scripts that build FFmpeg, the apps, the icon, the icon font and the Blood skin for osu!

## What works

- a main menu, song select, mods, pause and results that look like osu!lazer and move to the music
- the whole interface in the layout of osu!stable, from the main menu and the options to the score and the pause during
  play, with the pictures of your skin or two flat colour sets: Settings → Menus
- the bar of osu!lazer at the top of its look: settings, the main menu, the mode, now playing and a clock with four faces that
  a click changes; it hides while you play, and Ctrl+T hides it everywhere
- an intro when the game starts, as in osu!: triangles in the lazer look, the welcome screen in the stable look; any key or
  click goes on to the menu, Settings → Menus → Intro picks one of them for both looks, and Settings → Audio → Interface
  voices turns the voice off
- a farewell when you leave, as in osu!: the music fades, a voice says goodbye and the circle goes out; hold the exit button,
  or Esc, to leave without a question, and close the window twice to leave at once
- star fountains in the menu where the chorus of a song begins, and snow if you turn it on
- now playing, as in osu!: the song, its place, the list of songs with a search, and shuffle; in the look of osu!stable it is
  the Jump to list
- animations after those of osu!lazer: cards, scores, numbers and badges come in one after another, and after a fail the
  notes fall while the song slows down; the screens of a play melt into each other
- practice: play one part of a map in a loop, from song select, from the pause menu, from the place where you failed or from any place
  of a replay; at its own speed, with checkpoints, from the start again after a miss if you want, and with red marks where you
  missed last time
- 124 settings with a search and a way back to the default for each one
- circles, sliders and spinners with the rules and the scoring of osu!lazer
- mania from 1 to 10 keys, and up to 18 on two stages, with its own hit windows, long notes, health, stars, pp and scroll
  speed; notes can fall down or go up
- taiko with big notes, drum rolls and swells, and catch with hyperdashes, droplets and bananas; both with their own hit
  windows, health, stars, pp, sounds and results
- a drummer above the taiko lane, from your skin or the one of Bloodbeat: it keeps the beat, cheers at every 50 hits in a row and
  after a swell, and is sad after a miss
- the picture that runs behind the drummer, from your skin or the one of Bloodbeat: it changes after a miss and comes back with the
  next hit; as in osu!, maps with many pictures in the storyboard do not have it
- standard maps turned into taiko, catch and mania maps; this can be turned off in Settings → Maps
- all 46 mods of osu!lazer for standard with their settings, from Easy and Double Time to Relax, Classic, Target Practice and
  Barrel Roll, the mods of taiko and catch, such as Swap and Floating Fruits, and the mods of mania, such as Fade In, Cover,
  Invert, Hold Off and No Release; the settings are kept with each score
- standard maps in mania with 1 to 10 keys, or with Dual Stages on two stages of up to 10 keys each
- presets of mods with a name and a description: yours, and the ones you have in osu!lazer
- a search of mods and presets by name in the lazer look
- mods as badges with a picture in both looks, and in the lazer look with the speed beside them when you changed it
- the interface in play of osu!lazer: a leaderboard, and counters of hits, clicks per second, BPM, longest combo, rank and aim;
  every part of it can be moved, resized, shown and hidden, in both looks
- the score of osu!lazer, or its classic kind for standard maps
- health and failing
- a pause that needs the key to be held, and no second pause within a second of the last one
- in the look of osu!stable, the countdown before a map and the combo bursts of your skin
- hit lighting, smoke, star fountains, and the spinner with its speed and bonus
- background videos, also in old `.avi`, `.flv`, `.wmv` and `.mpg` files
- storyboards with their animations, triggers and sounds
- maps from osu!lazer, osu!stable and `.osz` files; maps you get in osu! while Bloodbeat is open appear by themselves
- an editor of maps for all four modes: circles, sliders of lines, arcs and Bézier curves, spinners, hits, drum rolls, swells,
  mania notes and holds, breaks, hit sounds for each edge of a slider, timing, difficulties, combo colours, bookmarks,
  storyboards, undo, a test from any place, and export to `.osz`
- delete maps you added, hide any map or difficulty, and clear the scores made in Bloodbeat
- a search for maps online, with previews and downloads; in the look of osu!stable it is Browse maps on the right
- your osu! profile in the menu, and in song select in the look of osu!stable
- online rankings of a map in song select: global, global with the chosen mods, country and friends, with your best score
  under them; they are also the scoreboard in play. osu! gives the country and friends rankings
  only to osu!supporters. Replays of these scores cannot be watched yet
- skins from your osu! library: pictures, fonts, colours and sounds; in mania too, with the `[Mania]` part of `skin.ini`, and in
  taiko and catch
- a skin of its own to start with, Blood: the notes are drops of blood that burst when you hit them, and the sliders fill up with it; in mania
  there is a pool of it under the lanes: hits make waves in it, and its level is your health. In taiko the drops are red and
  blue, and the drum holds as much blood as you have health. In catch you hold a dish: drops splash into it, it fills up during a
  combo and pours out at the end
- skins from `.osk` files, and a list of skins with a search in the settings.
  With "Own skin for each mode" each mode remembers the skin chosen in it
- slider bodies of a skin's own, which osu! does not have: `sliderbody.png`, a strip 1 pixel wide with the middle of the slider at
  the top and its edge at the bottom. It takes the combo colour or `SliderTrackOverride`, and keeps its transparency. In a skin
  with this file the fourth number of `SliderBorder` and `SliderTrackOverride` is their opacity, from 0 to 255
- the skin that comes with a map, over yours; it can be turned off
- hit sounds from the map
- search with the filters of osu!lazer, all its ways to sort, sorts and groups by your accuracy, a star range, and a random song that does not repeat
- songs in groups: by artist, mapper, stars, BPM, length, rank, last play, source, ranked status, collection and more
- advice on what to play, in the group "Advice": maps where your best play was 1, 2 or 3 misses from a full combo, maps less than 1%
  from the next rank, and new maps at your level. A broken slider counts as a miss. Plays made in Bloodbeat before this version do not
  have their misses saved, so they count only by accuracy
- your progress in song select, in the look of osu!lazer: graphs of your accuracy on the map and in the last 100 plays of the mode
- the source, the dates and the tags of a map, a mark on the difficulties you have played, and titles in the original language
  if you want them
- your collections from osu!, and your own: make, rename and delete them, add and remove maps
- star rating and pp counted as in osu!lazer, with the mods you chose, in song select, in the game and in the results
- a count of plays for each map, from the moment it starts
- sounds for buttons, lists and switches, made for Bloodbeat, wood or water
- your scores of osu!lazer and osu!stable next to each map, in every mode, and replays you can watch; scores of osu!stable
  are counted again by the rules of osu!lazer
- your own scores with their replays, kept apart from osu!
- replays from `.osr` files, and any replay saved as one that osu!lazer opens
- pause, speed and going back in a replay, and its analysis: clicks, frames, the way of the cursor, or no cursor at all
- misses of a replay marked on its bar, with a button to go from one to the next, and notes hidden by Hidden, Flashlight
  and other mods shown when you want to see them
- blood and a word for a full combo or a perfect play, in gold for the perfect one
- the same volume of hit sounds on every map, if you turn it on; sounds that the mapper muted stay quiet
- statistics of a play: the parts of its pp, where the hits landed, the average error and the unstable rate
- the pp the same play would be worth with a full combo, next to its own pp in the results
- a button to skip an intro or the rest of a storyboard, and the time that is left in a break
- an audio offset for each map, with advice after a play, or set by itself
- the visual settings beside a map that is loading or paused
- unstable rate, and frames per second with the delay from a press to the screen
- volume with the mouse wheel, in the look of osu!stable on its three circles; it goes down while the window is not active
- a cursor in the menus as in osu!, or the one of your system, and the mouse kept in the window while you play
- your status in Discord, as in osu!lazer: what you do, which map you play and for how long Bloodbeat is open
- tips in the menu
- screenshots with F12, in JPG or PNG
- updates by a click: a new version is downloaded in the background, and a click at the bottom of the menu restarts the game with it
- raw mouse input with sensitivity, taken from osu!lazer on the first start

## Keys

| In the menu | |
|---|---|
| click the circle, Enter, Space or P | open the menu, then play |
| O | settings |
| ← and →, or F1 and F5 | previous and next song |
| F3 | stop the music or let it go on |
| F6 | now playing and the list of songs |
| B | browse maps; in the look of osu!stable it is the next song |
| in the look of osu!stable: Z X C V B, J | the buttons of the player at the top right, Jump to |
| mouse wheel | volume |
| Esc | close the menu, then ask to quit; hold it to quit without a question |
| hold the exit button, or Q while the menu is open | quit without a question |

| In song select | |
|---|---|
| typing | search; `stars>4`, `ar<9`, `length>2m`, `artist=name` and the other filters of osu!lazer work too |
| arrows, Enter | choose a map and play |
| Ctrl+Enter | watch the map played by Autoplay |
| Ctrl+P | practice the map |
| Ctrl+↑ and Ctrl+↓ | faster or slower by 0.05x, with the mods that do it |
| Shift+← and Shift+→, Shift+Enter | previous and next group, open or close the group |
| Tab or F1 | mods |
| F2, or Shift+F2 | random song, or back to the one before it |
| F3 | what to do with the map: collections, hide or delete it, clear its scores |
| F4 | settings |
| F5 | standard, taiko, catch or mania maps |
| Ctrl+1 to Ctrl+4 | standard, taiko, catch and mania; also in the menu of the lazer look |
| F6 | now playing and the list of songs |
| click + or − at a collection | add or remove the chosen difficulty |
| right click there | add or remove the whole song |
| click a score | see its results, and watch the replay from there |
| right click on a map or a score | what can be done with it |
| right click on Mods, on Random | turn all mods off, go back to the song before |
| drag a list or its bar | scroll; a list let go in motion rolls on |
| hold the right button on the songs | go straight to that place of the list |
| F11, on Mac ⌃⌘F | full screen |

| Everywhere | |
|---|---|
| Alt and the mouse wheel | volume, also over a list |
| F12 | save a screenshot |
| Ctrl+O | settings |
| in the lazer look: Ctrl+T | hide or show the bar at the top |
| Ctrl+Shift+R | a random skin |
| Ctrl+Shift+E and Ctrl+Shift+T | previous and next skin |
| Ctrl+F4 | no sound, and back |
| F10 | mouse buttons hit notes or not |
| Alt+Home | the main menu |
| back and forward buttons of the mouse | Esc, and skip in play |

| In a search | |
|---|---|
| Ctrl+A | select the whole text; the next letter takes its place |
| Shift+← and Shift+→ | select by letters; with Ctrl or Alt by words |
| Shift+Home and Shift+End | select to the beginning or to the end |
| Ctrl+C, Ctrl+X, Ctrl+V | copy, cut and paste |
| ← and →, Home and End | move the cursor in the text you are typing |
| Ctrl+Backspace, Ctrl+Delete | erase a word |

On a Mac ⌘ does the same as Ctrl, and ⌘ with ← → or Backspace goes to the edge of the text, as everywhere on a Mac. In song
select ← and → without Ctrl or Alt still choose maps.

| On the mod screen | |
|---|---|
| letters, then Enter | find a mod and turn it on or off (lazer look) |
| Tab | leave the search or go back to it (lazer look); without it the keys below choose mods |
| Q W E R | Easy, No Fail, Half Time, Daycore; in mania T is No Release |
| A S D F G H J K L | from Hard Rock to Blinds, in order |
| Z X C V B | from Autoplay to Spun Out, in order |
| arrows, Enter | choose any mod |
| 1 to 9 and 0 | your presets; right click on one changes it (lazer look) |
| customise | the settings of the mods that are on |
| Backspace | turn all mods off |
| F1 or Esc | close the mod screen |

| In the game | |
|---|---|
| Z, X, mouse buttons | hit |
| D F J K | hit in mania with 4 keys; with 7 keys it is S D F Space J K L |
| F J, left mouse button | hit the centre of the drum in taiko |
| D K, right mouse button | hit the rim of the drum |
| ← and → | move the catcher in catch |
| left Shift, left mouse button | dash |
| F3 and F4 | slower or faster notes in mania |
| Space | skip the intro, or the rest of a storyboard after the last note |
| C | smoke |
| Esc or the middle mouse button | pause |
| ` or Ctrl+R | restart |
| Ctrl+` | leave the map |
| in practice: B | a checkpoint: the part starts again from the last new combo |
| in practice: Shift+B | take the last checkpoint back |
| in practice: Ctrl+↑ and Ctrl+↓ | the part again, faster or slower by 0.05x |
| Tab | show or hide the leaderboard |
| Shift+Tab | show the interface always, in breaks or never |
| Ctrl, held | look at a hidden interface |
| Ctrl+Shift+S | move and resize the interface: drag, wheel, right click to hide, R to put back |
| − and = | the audio offset of this map, by 1 ms; in the look of osu!stable by 5 ms, or by 1 ms with Alt |
| mouse wheel | volume; Settings → Input turns it off while you play |
| , and . | music volume |
| in a replay: ← and →, or drag the bar at the top | go back or forward |
| in a replay: Space, then , and . | pause, then one frame back or forward; the speed is in the panel on the right |
| in a replay, in the look of osu!stable: F, 5, 6 to 9 | next speed, pause, speed from 1x to 4x |
| in a replay: Shift, held | twice as fast |
| in a replay: M, Shift+M | to the next miss, to the one before |
| in a replay: H | show or hide again the notes that Hidden, Flashlight and other mods hide |
| in a replay: Ctrl+H | show or hide the panel on the right |
| on the results: Enter, or a click on the card | the statistics of the play, in the lazer look |
| on the results: ` or Space | play again |
| on the results: F2 | save the replay as an `.osr` file |

| In the editor | |
|---|---|
| F1, F2, F3, F4 | setup, compose, design, timing |
| F5 | test the map from here; Esc, then Back to the editor, ends the test |
| Space or C | play and pause |
| Z, X, V | go to the start, play from the start, go to the end |
| ← and →, or the mouse wheel | one step of the beat divisor back or forward |
| ↑ and ↓ | one beat back or forward |
| Ctrl and the mouse wheel | the beat divisor |
| − and = | a longer or shorter part of the timeline |
| Ctrl+S | save |
| Ctrl+Z, and Ctrl+Y or Ctrl+Shift+Z | undo, and redo |
| Ctrl+B | put a bookmark here or take it away |
| Ctrl+← and Ctrl+→ with nothing chosen | the bookmark before or after |
| 1, 2, 3, 4 | choose, circle, slider, spinner; in taiko choose, hit, drum roll, swell; in mania choose, note, hold |
| slider: click, click the same place again, right click or Enter | add a point, make it a corner, end the slider |
| spinner: click, go forward in time, click again | its start and its end |
| drum roll, swell, hold: press and drag | its start and its end |
| drag, or Ctrl+click | choose several notes, or one more |
| right click | delete a note, or a point of the chosen slider |
| Ctrl+click a chosen slider | add a point there, or turn a point into a corner and back |
| drag the end of a slider on the timeline | repeats; the end of a spinner changes its length |
| Ctrl+A, Ctrl+C, Ctrl+X, Ctrl+V, Delete | choose all, copy, cut, paste, delete |
| J and K | move the chosen notes one step back or forward in time |
| Ctrl+arrows | move them by one pixel; in mania Ctrl+← and Ctrl+→ move them by one lane |
| Ctrl+H and Ctrl+J, Ctrl+, and Ctrl+. | mirror them, turn them by 90° |
| Q | new combo |
| W, E, R | whistle, finish, clap; for one edge after a click on it in the timeline |
| taiko: W, E | the rim, a big note |
| Shift or Alt with Q, W, E, R | the sound set of the hits or of the additions: auto, normal, soft, drum |
| Y, G | snap to the distance, snap to the grid |
| T, in timing | tap to the beat |
| design: click the same place again | choose the picture behind |
| design: Delete; Ctrl+C, Ctrl+X, Ctrl+V | delete the chosen command, or the picture; copy, cut and paste the picture |
| design: J and K, Ctrl+arrows | move it one step in time, or by one pixel |
| Esc | let go of the tool and of the notes, then leave |

The keys for hitting, smoke, the intro, pause, restart, checkpoints and the leaderboard can be changed in the settings, and hitting can have
two keys on each side. Mania has its own keys for 4 to 10 lanes and for two stages of 4 to 10 lanes, in Settings → Mania, and the keys of taiko and catch are in Settings → Input. The mod screen can use the keys of osu!stable instead.

Settings, scores, replays, skins and maps you added, and the `exports` and `screenshots` folders are in `%APPDATA%\Bloodbeat` on Windows, `~/.local/share/Bloodbeat` on Linux and
`~/Library/Application Support/Bloodbeat` on Mac.

## Check

```sh
blood test
build/Bloodbeat.app/Contents/MacOS/bloodbeat --verify
```

`--verify` plays every replay in your library through Bloodbeat and compares hits, combo and score with what osu! recorded.
Then it plays every map with Autoplay and expects a perfect score.
On Linux run `bloodbeat --verify`, on Windows `.\bloodbeat.exe --verify 2>&1 | more`, or the text is not shown.

`--watch REPLAY` shows a replay, where REPLAY is the start of its file name in `osu/files`.
`--measure` prints frame time and delays when the game closes.
`--library DIR` uses only the osu! folder DIR this time.
`--shots DIR REPLAY SECOND...` saves pictures of every screen without opening a window.

## Decisions

- **New versions**: when Bloodbeat starts, it asks GitHub once which release is the latest and downloads a newer one in
  the background. Nothing is replaced until you click, and your scores and settings stay. Nothing about you or your maps
  is sent, but GitHub sees your IP address, as with any page. Settings → Menus → Download new versions of Bloodbeat turns
  it off. Besides that, Bloodbeat goes online only to browse maps and, if you sign in, to ask osu!.
- **Discord** gets your status from Bloodbeat only if its app runs on the same computer: that you are in the menu, choose a map,
  play one or watch a replay, with the artist, the title and the difficulty of the map, the name of the player of the replay
  and the time Bloodbeat was started. In the editor it says only that you edit or test a map, not which one. Discord shows it
  to others by its own privacy settings. Your name and rank in osu! are not sent. Settings → Menus → Show in Discord what
  you play turns it off.
- **Trust in updates**: every release has `update.txt`, made by `tools/sign.blood`, with the size and SHA-256 of each
  download and an Ed25519 signature. The game knows only the public half of the key, so a file that was not signed by
  the author is refused even if it lies on the release page. The new version has to start once before it takes the place
  of the old one, and if anything fails, the old files come back. A copy from Nix or a package manager only says that
  there is a new version.
- **Frames** come from `CADisplayLink` with display sync off in a window and on in full screen.
  `CAMetalDisplayLink` held each frame for 41 ms on an M5 Pro at 120 Hz, this way holds it for 16 to 23 ms.
- **The frame limiter** has the choices of osu!lazer: VSync, the refresh rate and 2, 4 or 8 times as much. "unlimited"
  means 10,000, and "own limit" is any number from 30 to 10,000, by the slider or typed in. Linux and Windows start with
  twice the refresh rate, as osu!lazer does. A Mac starts with the refresh rate: in a window macOS hands out new
  frames not much faster than that, and not evenly. A window that is not active draws 60 times a second at most.
- **Shapes** are all drawn by one shader, so a frame needs few draw calls. A shape that covers more than 1/256 of the
  window gets a short shader made only for its kind, and so do the drops of blood: with the long one every pixel of the
  background paid for all the kinds. On a software renderer at 1366x768 the menu went from 125 ms a frame to 17.
- **MP3 without an encoder delay** gets 529 samples of silence in front. macOS cuts them off and osu! does not,
  so the music would run 12 ms ahead of the notes.
- **Slider ends** count from 36 ms before the end, as in osu!, but their sound waits for the end.
- **Collections** of osu! are only read. The first change to one in Bloodbeat makes a copy next to your settings, and from
  then on Bloodbeat shows the copy.
- **Presses** are judged by the time of the key event, not by the frame they were seen in.
- **Score** may differ from osu! on some replays. They store the cursor about 60 times a second, which is not enough
  to repeat every spinner turn and slider end. Hits always match.
- **Double Time and Half Time** cut and join the song between the drum hits, so none is lost. A hit can still move by
  up to 8 ms, 1 ms on average. Wind Up, Wind Down and Adaptive Speed do the same while the song plays. Nightcore and
  normal speed are exact.
- **Windows and Linux** draw with OpenGL 3.3 and get the window, input and sound from SDL. SDL gives raw mouse moves
  under X11 a wrong time, so Bloodbeat takes the time when it reads them.
- **Sound on Linux** may be asked for in bunches when the sound server uses a big buffer. The song clock follows only the
  first request of a bunch, or it would jump and hit sounds would come before the notes.
- **Requests** are made by `curl` in the background, because the TLS of Blood is not audited yet. Addresses, tokens and
  the secret go to it through its input, so other programs cannot see them in the list of processes.
- **Maps** come from a mirror, because osu! gives downloads only to its own client. A search waits until you stop typing,
  and at most two maps download at once.
- **`flake.nix`** wraps the Linux download instead of building Bloodbeat, because Blood is not in nixpkgs.
- **Videos** are read by a small build of FFmpeg on every system, because the players in macOS and Windows cannot open
  the `.avi` and `.flv` files that many maps have. A frame is shown by its own time stamp, as in osu!lazer.
- **Storyboards** follow osu!lazer where it differs from osu!stable. All pictures are read on the loading screen, so
  none is late, and restarting a map does not read them again.
- **Going back in a replay** plays it again from the first note without showing it, so score, combo and health are
  always those of the replay. This takes about 15 ms.
- **Mods** follow the code of osu!lazer. Most of them were checked by playing the same maps with the same input in both.
- **Mania** was checked the same way: 352 plays with many sets of mods gave the same verdicts, score and combo in
  osu! 2026.1204 and in Bloodbeat. Standard maps turned into mania were checked against the code of osu! 2026.1231: 276 maps
  of one library gave the same notes, lanes and sounds with and without 1K to 10K, the same stars and pp with 6 sets of
  mods, and 40 of them the same verdicts, score, combo and health with the same input and 8 sets of mods. The mods that
  change the notes or their end, Invert, Hold Off, No Release and Dual Stages, gave the same notes, stars and pp on those
  maps and on 27 mania maps, and the same plays on 18 to 20 of them for each of 7 sets of mods.
  Maps for 11 to 18 keys were checked on 27 mania maps widened by a script, because the library had none: the same notes,
  stars and pp, and the same plays on 23. On the other 4 two notes stand in one place, and there osu! depends on the
  scroll speed and on how long the sounds of the skin are: with another speed or skin it agrees with itself on 21 to 23
  of the 27 maps. In Bloodbeat every press takes one note, whatever the settings, as in osu! without those sounds: 25 maps
  were the same there, as many as between two scroll speeds of osu!.
- **Hidden, Fade In, Cover and Flashlight in mania** hide what they hide in osu!: the numbers come from its code, and the
  pictures were not compared side by side.
- **Taiko and catch** were checked against the code of osu! 2026.1231: every taiko and catch map of one library and 48
  standard maps turned into each mode, with the same input and several mods, gave the same notes, verdicts, score, combo,
  stars and pp.
- **A map's skin** replaces your skin piece by piece, as in osu!lazer. A piece that neither has is taken from Blood, the skin of Bloodbeat.
- **Star ratings** come from osu! first. Bloodbeat then counts them again by the rules of osu!lazer, with your mods, and
  does the same for maps from `.osz` files.
- **Online rankings** are found by the checksum of the map, so a map that was changed has none. Bloodbeat asks only after
  you stop on a map, keeps an answer for ten minutes and asks for at most 25 rankings a minute, because osu! wants
  programs to stay under 60 requests a minute.
- **The editor** keeps every line of a file that it does not show, such as the sounds of a storyboard and the colour of the
  slider border. A note or a command you did not touch is written back as it was. A map with a line that it does not understand is not opened, so nothing
  can get lost. A new BPM or a new first beat carries everything up to the next timing point along, so each note stays on its
  beat.
- **Storyboards in the editor**: a new picture is copied into the `sb` folder of your map and goes into the `.osb` file, which
  all difficulties share, until you choose "this one". Animations and triggers of a map stay as they are and can be moved or
  deleted.
- **Practice** never saves a score and cannot be failed. It starts at a new combo at least four seconds before the chosen
  place, and notes keep the numbers, the colours and the Wind Up speed of the whole map.

## Not here

Playing online. The editor does not add animations, triggers or sounds to a storyboard, does not check a map against the
ranking rules and does not upload it to osu!.

## Credits

Videos are decoded by [FFmpeg](https://ffmpeg.org) under the LGPL 2.1. Its source is attached to every release, and
`tools/ffmpeg.sh` builds it.

The pictures of the mods are [Material Design Icons](https://pictogrammers.com/library/mdi) under the Apache License 2.0.

The rules (hit windows, stacking, sliders, spinners, scoring), curve maths and the words about the mods follow
[osu!](https://github.com/ppy/osu) and [osu!framework](https://github.com/ppy/osu-framework), used under the MIT licence:

> Copyright (c) ppy Pty Ltd <contact@ppy.sh>
>
> Permission is hereby granted, free of charge, to any person obtaining a copy
> of this software and associated documentation files (the "Software"), to deal
> in the Software without restriction, including without limitation the rights
> to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
> copies of the Software, and to permit persons to whom the Software is
> furnished to do so, subject to the following conditions:
>
> The above copyright notice and this permission notice shall be included in all
> copies or substantial portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
> IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
> FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
> AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
> LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
> OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
> SOFTWARE.
