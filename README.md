# Bloosu

A small osu! client for Windows, Linux and Mac, written in [Blood](https://github.com/anomalyco/blood). It plays the
standard, taiko, catch and mania maps you already have in osu!, with your skins, and the `.osz`, `.osk` and `.osr` files you give it. It only
reads the osu! folder and never writes to it.

![The main menu of Bloosu](docs/menu.png)

![Bloosu playing a map with Autoplay](docs/play.png)

> [!NOTE]
> Bloosu is a fan project. It is not affiliated with osu! or ppy Pty Ltd, does not go online and does not submit scores.
> Blood itself is pre-alpha.

## Run

[Download Bloosu](https://github.com/blazee5/bloosu/releases/latest) for your system and unpack it.

**Windows** 10 or 11, 64-bit: open `bloosu.exe`. It is not signed, so Windows may say that it protected your PC: click
More info → Run anyway.

**Linux** on a 64-bit PC with glibc 2.35 or later: run `bloosu-linux-x64/bloosu`.

**NixOS** on a 64-bit PC: `nix run github:blazee5/bloosu`.

**Mac** with Apple silicon and macOS 15 or later: open the `.dmg` and drag Bloosu to Applications. It is not notarized
by Apple, so macOS blocks the first launch: open System Settings → Privacy & Security and click Open Anyway.

Windows and Linux need a graphics card with OpenGL 3.3. These two versions are new and were mostly tried on
virtual machines, so please open an issue if something is wrong.

### Maps

Bloosu finds the maps and skins of osu!lazer and osu!stable by itself. If you have both, a map is listed once. If your
osu! folder is not in the usual place, drop it on the window or choose it in Settings → Maps.

Without osu!, download a map from [osu.ppy.sh](https://osu.ppy.sh/beatmapsets) and drop the `.osz` file on the window,
press add map in the menu, or open the file with Bloosu. The map is unpacked into the `Songs` folder next to your settings.

Skins (`.osk`) and replays (`.osr`) are opened the same way. A skin is put on at once. A replay of osu!lazer, osu!stable or
Bloosu opens with its results; you need to have its map.

### Build

Every system needs [Blood](https://github.com/anomalyco/blood) 0.0.28.

- Mac: install Xcode Command Line Tools, run `tools/ffmpeg.sh` once, then `tools/bundle.sh`.
- Linux: install Clang 19 or later, git, nasm and SDL 3.4 in `/usr/local`, run `tools/ffmpeg.sh` once,
  then `tools/bundle-linux.sh`.
- Windows: install Clang, git and the MSVC build tools and unpack `SDL3-devel-3.4.12-VC.zip` into `build/sdl`. Run
  `tools/ffmpeg.sh windows` on Linux or in WSL with `gcc-mingw-w64-x86-64` and nasm, copy `build/ffmpeg` over, then run
  `tools/bundle-windows.sh` in Git Bash.

On older x64 processors without AVX2, build with `BLOOD_CPU=x86-64`, as the downloads are.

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
- `host`: the window, graphics, sound and video of each system in C and Objective-C, with fonts and sounds
- `tools`: scripts that build FFmpeg, the apps, the icon and the icon font

## What works

- a main menu, song select, mods, pause and results that look like osu!lazer and move to the music
- the whole interface in the layout of osu!stable, from the main menu and the options to the score and the pause during
  play, with the pictures of your skin or two flat colour sets: Settings → Menus
- an intro when the game starts, as in osu!: triangles in the lazer look, the welcome screen in the stable look; any key or
  click goes on to the menu, and Settings → Audio → Interface voices turns the voice off
- animations after those of osu!lazer: cards, scores, numbers and badges come in one after another, and after a fail the
  notes fall while the song slows down
- practice: play one part of a map in a loop, from the pause menu or from the place where you failed
- 83 settings with a search and a way back to the default for each one
- circles, sliders and spinners with the rules and the scoring of osu!lazer
- osu!mania from 1 to 10 keys, and up to 18 on two stages, with its own hit windows, long notes, health, stars, pp and scroll
  speed; notes can fall down or go up
- osu!taiko with big notes, drum rolls and swells, and osu!catch with hyperdashes, droplets and bananas; both with their own hit
  windows, health, stars, pp, sounds and results
- a drummer above the taiko lane, from your skin or the one of Bloosu: it keeps the beat, cheers at every 50 hits in a row and
  after a swell, and is sad after a miss
- the picture that runs behind the drummer, from your skin or the one of Bloosu: it changes after a miss and comes back with the
  next hit; as in osu!, maps with many pictures in the storyboard do not have it
- standard maps turned into taiko, catch and mania maps; this can be turned off in Settings → Maps
- all 46 mods of osu!lazer for standard with their settings, from Easy and Double Time to Relax, Classic, Target Practice and
  Barrel Roll, the mods of taiko and catch, such as Swap and Floating Fruits, and the mods of mania, such as Fade In, Cover,
  Invert, Hold Off and No Release; the settings are kept with each score
- standard maps in mania with 1 to 10 keys, or with Dual Stages on two stages of up to 10 keys each
- health and failing
- background videos, also in old `.avi`, `.flv`, `.wmv` and `.mpg` files
- storyboards with their animations, triggers and sounds
- maps from osu!lazer, osu!stable and `.osz` files
- skins from your osu! library: pictures, fonts, colours and sounds; in mania too, with the `[Mania]` part of `skin.ini`, and in
  taiko and catch
- a built-in skin, Blood, with a pool of blood under the mania lanes: hits make waves in it, and its level is your health
- skins from `.osk` files, and a list of skins with a search in the settings
- the skin that comes with a map, over yours; it can be turned off
- hit sounds from the map
- search with the filters of osu!lazer, sorting, a star range and a random song
- songs in groups: by artist, mapper, stars, BPM, length, rank, last play, collection and more
- your collections from osu!, and your own: make, rename and delete them, add and remove maps
- star rating and pp counted as in osu!lazer, with the mods you chose, in song select, in the game and in the results
- a count of plays for each map, from the moment it starts
- sounds for buttons, lists and switches, made for Bloosu, wood or water
- your osu!lazer scores next to each map, and replays you can watch
- your own scores with their replays, kept apart from osu!
- replays from `.osr` files, and any replay saved as one that osu!lazer opens
- pause, speed and going back in a replay
- a button to skip an intro or the rest of a storyboard, and the time that is left in a break
- an audio offset for each map, with advice after a play
- the visual settings beside a map that is loading or paused
- unstable rate, and frames per second with the delay from a press to the screen
- raw mouse input with sensitivity, taken from osu!lazer on the first start

## Keys

| In the menu | |
|---|---|
| click the circle, Enter, Space or P | open the menu, then play |
| O | settings |
| ← and → | previous and next song |
| Esc | close the menu, then ask to quit |

| In song select | |
|---|---|
| typing | search; `stars>4`, `ar<9`, `length>2m`, `artist=name` and the other filters of osu!lazer work too |
| arrows, Enter | choose a map and play |
| Tab or F1 | mods |
| F2, F3, F4 | random song, sorting, settings |
| F5 | standard, taiko, catch or mania maps |
| click + or − at a collection | add or remove the chosen difficulty |
| right click there | add or remove the whole song |
| click a score | see its results, and watch the replay from there |
| right click on Mods | turn all mods off |
| drag a list or its bar | scroll; a list let go in motion rolls on |
| hold the right button on the songs | go straight to that place of the list |
| F11, on Mac ⌃⌘F | full screen |

| On the mod screen | |
|---|---|
| Q W E R | Easy, No Fail, Half Time, Daycore; in mania T is No Release |
| A S D F G H J K L | from Hard Rock to Blinds, in order |
| Z X C V B | from Autoplay to Spun Out, in order |
| arrows, Enter | choose any mod |
| customise | the settings of the mods that are on |
| Backspace | turn all mods off |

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
| Esc | pause |
| ` | restart |
| Tab | show the interface always, in breaks or never |
| − and = | the audio offset of this map, by 1 ms; in the look of osu!stable by 5 ms, or by 1 ms with Alt |
| , and . | music volume |
| in a replay: ← and →, or drag the bar at the top | go back or forward |
| in a replay: Space, then , and . | pause, then one frame back or forward; the speed is in the panel on the right |
| in a replay, in the look of osu!stable: F, 5, 6 to 9 | next speed, pause, speed from 1x to 4x |
| on the results: F2 | save the replay as an `.osr` file |

The keys for hitting, the intro, pause, restart and the interface can be changed in the settings, and hitting can have
two keys on each side. Mania has its own keys for 4 to 10 lanes and for two stages of 4 to 10 lanes, in Settings → Mania, and the keys of taiko and catch are in Settings → Input. The mod screen can use the keys of osu!stable instead.

Settings, scores, replays, skins and maps you added, and the `exports` folder with saved replays are in `%APPDATA%\Bloosu` on Windows, `~/.local/share/Bloosu` on Linux and
`~/Library/Application Support/Bloosu` on Mac.

## Check

```sh
blood test
build/Bloosu.app/Contents/MacOS/bloosu --verify
```

`--verify` plays every replay in your library through Bloosu and compares hits, combo and score with what osu! recorded.
Then it plays every map with Autoplay and expects a perfect score.
On Linux run `bloosu --verify`, on Windows `.\bloosu.exe --verify 2>&1 | more`, or the text is not shown.

`--watch REPLAY` shows a replay, where REPLAY is the start of its file name in `osu/files`.
`--measure` prints frame time and delays when the game closes.
`--library DIR` uses only the osu! folder DIR this time.
`--shots DIR REPLAY SECOND...` saves pictures of every screen without opening a window.

## Decisions

- **Frames** come from `CADisplayLink` with display sync off in a window and on in full screen.
  `CAMetalDisplayLink` held each frame for 41 ms on an M5 Pro at 120 Hz, this way holds it for 16 to 23 ms.
- **MP3 without an encoder delay** gets 529 samples of silence in front. macOS cuts them off and osu! does not,
  so the music would run 12 ms ahead of the notes.
- **Slider ends** count from 36 ms before the end, as in osu!, but their sound waits for the end.
- **Collections** of osu! are only read. The first change to one in Bloosu makes a copy next to your settings, and from
  then on Bloosu shows the copy.
- **Presses** are judged by the time of the key event, not by the frame they were seen in.
- **Score** may differ from osu! on some replays. They store the cursor about 60 times a second, which is not enough
  to repeat every spinner turn and slider end. Hits always match.
- **Double Time and Half Time** cut and join the song between the drum hits, so none is lost. A hit can still move by
  up to 8 ms, 1 ms on average. Wind Up, Wind Down and Adaptive Speed do the same while the song plays. Nightcore and
  normal speed are exact.
- **Windows and Linux** draw with OpenGL 3.3 and get the window, input and sound from SDL. SDL gives raw mouse moves
  under X11 a wrong time, so Bloosu takes the time when it reads them.
- **Sound on Linux** may be asked for in bunches when the sound server uses a big buffer. The song clock follows only the
  first request of a bunch, or it would jump and hit sounds would come before the notes.
- **`flake.nix`** wraps the Linux download instead of building Bloosu, because Blood is not in nixpkgs.
- **Videos** are read by a small build of FFmpeg on every system, because the players in macOS and Windows cannot open
  the `.avi` and `.flv` files that many maps have. A frame is shown by its own time stamp, as in osu!lazer.
- **Storyboards** follow osu!lazer where it differs from osu!stable. All pictures are read on the loading screen, so
  none is late, and restarting a map does not read them again.
- **Going back in a replay** plays it again from the first note without showing it, so score, combo and health are
  always those of the replay. This takes about 15 ms.
- **Mods** follow the code of osu!lazer. Most of them were checked by playing the same maps with the same input in both.
- **Mania** was checked the same way: 81 plays with 13 sets of mods gave the same verdicts, score, combo and health in
  osu! 2026.1204 and in Bloosu. Standard maps turned into mania were checked against the code of osu! 2026.1231: 276 maps
  of one library gave the same notes, lanes and sounds with and without 1K to 10K, the same stars and pp with 6 sets of
  mods, and 40 of them the same verdicts, score, combo and health with the same input and 8 sets of mods. The mods that
  change the notes or their end, Invert, Hold Off, No Release and Dual Stages, gave the same notes, stars and pp on those
  maps and on 27 mania maps, and the same plays on 18 to 20 of them for each of 7 sets of mods.
  Maps for 11 to 18 keys were checked on 27 mania maps widened by a script, because the library had none: the same notes,
  stars and pp, and the same plays on 23. On the other 4 two notes stand in one place, and there osu! depends on the
  scroll speed and on how long the sounds of the skin are: with another speed or skin it agrees with itself on 21 to 23
  of the 27 maps. In Bloosu every press takes one note, whatever the settings, as in osu! without those sounds: 25 maps
  were the same there, as many as between two scroll speeds of osu!.
- **Hidden, Fade In, Cover and Flashlight in mania** hide what they hide in osu!: the numbers come from its code, and the
  pictures were not compared side by side.
- **Taiko and catch** were checked against the code of osu! 2026.1231: every taiko and catch map of one library and 48
  standard maps turned into each mode, with the same input and several mods, gave the same notes, verdicts, score, combo,
  stars and pp.
- **A map's skin** replaces your skin piece by piece, as in osu!lazer. A piece that neither has is drawn by Bloosu.
- **Star ratings** come from osu! first. Bloosu then counts them again by the rules of osu!lazer, with your mods, and
  does the same for maps from `.osz` files.
- **Practice** never saves a score and cannot be failed. It starts at a new combo at least four seconds before the chosen
  place, and notes keep the numbers, the colours and the Wind Up speed of the whole map.

## Not here

Playing online, the editor, and the list of scores that osu!stable keeps. Its replays open from `.osr` files.

## Credits

Videos are decoded by [FFmpeg](https://ffmpeg.org) under the LGPL 2.1. Its source is attached to every release, and
`tools/ffmpeg.sh` builds it.

The rules (hit windows, stacking, sliders, spinners, scoring) and curve maths follow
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
