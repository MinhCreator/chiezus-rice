# ₊˚⊹ pinxie ⊹˚₊

my pink pixel desktop on arch + hyprland <3

i wanted my laptop to feel like a little room, so i made almost every part myself in
[quickshell](https://quickshell.outfoxxed.me/). there's a bear that bakes your timers, a piggy calculator,
a fox that paints, a mole that looks after your files, and mochi the capybara lives in the bar (naps
when you're away and panics when the battery's low)

![desktop](shots/desktop-dec29.png)

![blue room](shots/blue-room.png)

## peek inside ♡

| | |
|---|---|
| ![launcher](shots/launcher.png) | ![music](shots/music.png) |
| ![calculator](shots/calculator.png) | ![oven](shots/oven.png) |
| ![aquarium](shots/aquarium.png) | ![shortcuts](shots/shortcuts.png) |
| ![wallpapers](shots/wallpapers.png) | ![emoji](shots/emoji.png) |
| ![burrow](shots/burrow.png) | ![lock](shots/lock.png) |
| ![quick settings](shots/panel.png) | ![volume](shots/volume.png) |
| ![draw](shots/draw.png) | ![workshop](shots/workshop.png) |
| ![notes](shots/notes.png) | |

## what's what

- `quickshell/overview`: the main thing! the bar, the launcher (super d), the panels on super b / n / m / s / v,
  the toolbox (notes fridge, piggy calculator, bear oven, computer aquarium, fox studio), the workshop
  for settings (super ,), the book of shortcuts, emoji + wallpaper pickers, clipboard history, the puppy
  screenshot camera with its paint desk, the chameleon colour picker, the quick note typewriter, a little
  mood check-in at night with kitty mochis (super shift e, it has a pixel calendar of your month + your
  days written out), and the drip when you close a window
- showcase mode (super r): for recording! my notes, clipboard, calendar and letters swap to make-believe
  cute stuff and the keys i press show up as little keycaps at the bottom. it turns on by itself while obs
  records :3 the fake stuff lives in `cute/showcase.json`, change it however you like
- `quickshell/wall`: the room wallpaper. the light follows the real sun and weather (yes it rains in
  there), it gets dim at bedtime, she stretches when you've been on the laptop too long, and the blinds
  come down in focus mode. there's a pink room and a blue one
- `quickshell/meter`: tiny widgets drawn right into the room (clock, calendar, pc stats, a sticky note, a napping cat,
  a plant, the air con)
- `quickshell/roomkit`: for turning ur own wallpaper into a room, see [make ur own room](#make-ur-own-room)
- `quickshell/focus`: super z focus mode. a bunny timer in the bar, do not disturb on, widgets hide,
  and rain sounds if you want them
- `quickshell/burrow`: burrow, the mole's file manager (super e). it's the file picker for other apps too
- `quickshell/cutelock`: the lock screen, a kirby room title screen with a bunny. the desktop melts away
  in pixel columns when you lock hehe
- `cute-keys`: the helper that shows your keys in showcase mode. it's extra and it reads your keyboard, so
  it needs `sudo cute-keys/install.sh` (it only listens while showcase mode is on, and hides on password boxes)
- `plymouth`: the boot splash! a little bunny hops while it wakes up, says brb when you restart, and falls
  asleep with "good night..." when you shut down. it's extra, run `sudo plymouth/install.sh` if you want it
  (it adds plymouth + `quiet splash` to grub)
- `quickshell/idle`, `askpass`: idle stuff, and a little dragon that asks for your sudo password
- `hypr`: hyprland config (lua, hyprland 0.57)
- `bin`: the scripts everything calls (`cute-*`, `focus-mode`, `theme-toggle`, `cute-lock`, `burrow`, ...)
- `cute`: colours (dark + a strawberry milk light mode), sounds, and the day/night shaders
- `systemd`, `kitty`: services for the keyboard colour and lyrics romaji, and the terminal

## you need

arch (or any distro, see "other distros" below), hyprland 0.57+ (the lua config one), quickshell 0.3.x, kitty, grim, slurp, wl-clipboard, jq,
python-gobject, pipewire (+ rtkit), ffmpeg / qt multimedia

optional: asusctl (keyboard colours), localsend (send stuff to your phone), spotify, obsidian (study
quests + focus log)

## install

from the top of the repo:

```bash
./install.sh --dry-run   # peek first, it doesn't change anything
./install.sh             # packages, files, fonts, burrow's usb helper, lyrics romaji, services
./install.sh --extras    # + the themed apps: spotify w/ spicetify, zen, obsidian, localsend
```

anything it replaces gets backed up to `~/.local/state/pinxie-backup/<date-time>/` first, and it
swaps my username and paths in the files for yours. where everything goes:

```
quickshell/*  -> ~/.config/quickshell/        fonts/*  -> ~/.local/share/fonts/
hypr/*        -> ~/.config/hypr/
bin/*         -> ~/.local/bin/                share/*  -> ~/.local/share/
cute/*        -> ~/.config/cute/              systemd/* -> ~/.config/systemd/user/
kitty/*       -> ~/.config/kitty/
```

### other distros

the installer only installs packages on arch, but the rice itself works anywhere! install the packages
yourself, then run `./install.sh --no-packages` and it does the rest. the big ones are **hyprland 0.57+**
(the lua config one, a lot of distros still ship older) and **quickshell 0.3.x**. the full list is at the
top of `install.sh`, names are a bit different per distro. someone already got it running on fedora :3

then it's your turn:

- want the real sun + weather? super , → wallpaper → where i live, type ur lat + lon (until then it guesses from ur timezone)
- check `~/.config/hypr/config/monitors.lua` fits your screen
- log out and pick hyprland (uwsm)

notes, clipboard, calendar and screen time fill up on their own as you use it

## if something's wrong

- **first, run `pinxie-doctor`:** it checks everything and says how to fix what isn't working. it only looks, it never changes anything
- **the bar or panels don't show up:** run `qs -c overview` in a terminal, it says what's wrong. most of the time hyprland is older than 0.57 or quickshell older than 0.3
- **can't find a setting:** in super , press `/` (or ctrl f) and type what u want, like "font" or "refresh". enter takes u right to it
- **changed something and don't like it:** in super , click **undo changes** (or ctrl z). it puts everything back to how it was when u opened settings
- **no music bars in the island:** install `cava`, the bars dance to it
- **the island pops up too much:** super , → top bar → style → island extras, turn off **news pop-ups**
- **something's stuck:** super ctrl alt r restarts the shell. super ctrl alt q logs u out of hyprland
- **the desk widgets or lock screen sit in the wrong spot:** i made pinxie on a 16:10 screen (1440x900). other screen shapes are worked out by themselves now, but if something still lands wrong pls open an issue with ur screen size
- **the cursor is the plain one:** mine isn't in here, put any cursor theme's name in `CURSOR` at the top of `hypr/config/env.lua`
- **kitty / apps aren't pink:** run `cute-apptheme`, it colours kitty, gtk and qt apps
- **the letters look like a normal font:** that's the pixel font, it's not in here (see below). the soft letters are fredoka, it's free on google fonts
- **icons look like boxes:** run `fc-cache -f` and log out and back in (maple mono nf has the icons, it comes with the installer)
- **the dance floor doesn't dance to the music:** install `cava`
- **the sun or weather is wrong:** set where u live in super , → wallpaper
- **an update broke something:** `./install.sh --restore` puts ur files from before the last install back
- **still broken?** [open an issue](https://github.com/chiezuru/pinxie/issues/new/choose), the form tells u what to send <3. logs are in `qs log -c overview`

## colours follow the wallpaper

pick the blue room in super w and everything turns night blue, pick any other one and it's pink. don't want that? super , → look → colours → turn off **match my wallpaper**. spotify, zapzap and zen show the new colours after u restart them

the blue is in `cute/modes/rooms.json`, u can change it or add colours for ur own room there

## make ur own room

got another pixel art video wallpaper? run `cute-room-kit new ur-video.mp4 myroom`. a window opens where u draw boxes on the picture (the window, the sky, the lights, and where each widget goes), then it makes the day/night light for it. `cute-room-kit mark myroom` opens it again, `cute-room-kit remove myroom` takes it away

## wallpapers

they come with pinxie and the installer puts them in `~/Pictures/Wallpapers/` for u. they're not mine, all credit goes to the artists ♡

- the pixel room with the girl at her desk (`wallpaper-wallsflow-com.mp4`, from wallsflow)
- the blue night room (`cat girl blue.mp4`, from wallsflow)
- the kirby room for the lock screen (`kirby-1-wallsflow-com.mp4`, art by pixel jeff, from wallsflow)

i couldn't find who drew the two girl rooms, so if u know (or it's u!!) pls tell me and i'll put ur name here

the day/night light masks are traced from them so they're in here too

## not in here (other people's art)

these aren't mine so i didn't upload them. it still works without them, it just looks way better with them :3

- **pixelon font**: the shells want "Pixelon UI", which is my edited pixelon. install pixelon and rename
  its family to "Pixelon UI" (fontforge works). without it you just get a normal font
- **redloto2 cursor**: ur system's own cursor shows instead. put any cursor u have in `CURSOR` at the
  top of `hypr/config/env.lua`

included and free to share: maple mono nf (sil open font license, see `fonts/MapleMono-NF/LICENSE.txt`),
plus all the sounds, pixel art and shaders, i made those for this rice

---

thanks for looking!! if you use any of it, show me <3
