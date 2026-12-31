# ₊˚⊹ pinxie ⊹˚₊

**a desktop that looks like a little pixel room**, made from scratch for arch + hyprland <3

| pink mode | blue mode |
|---|---|
| <img src="pixel-room/shots/desktop-dec29.png" width="420" alt="pink room"> | <img src="pixel-room/shots/blue-room.png" width="420" alt="blue room"> |

▶ [**watch the 2 min video**](pixel-room/shots/showcase.mp4) (sound on!! ♪) · [more pictures](pixel-room/#peek-inside-) · [what's new](https://github.com/chiezuru/pinxie/releases)

## what u get

- **a room that's alive.** the light follows the real sun, and it rains in there when it rains outside
- **animals that do the work.** a bear bakes ur timers, a piggy does the math, a fox paints, a mole looks after ur files
- **colours that match the wallpaper.** put on the pink room and ur whole desktop is pink, put on the blue one and it's blue. there's a light mode too
- **everything else is pixel too.** the bar, music, wifi, calendar, lock screen, all of it
- **settings u can click.** no config files needed

## install

**u need:** hyprland 0.57 or newer and quickshell 0.3. on arch the installer gets them for u. not on arch? read [this](pixel-room/#other-distros) first

1. download it

   ```bash
   git clone https://github.com/chiezuru/pinxie
   cd pinxie
   ```

2. install it. ur old files get backed up first, so u can always go back

   ```bash
   ./install.sh
   ```

3. log out, pick **hyprland (uwsm)** and log in. a little bunny shows u around and helps u set it up <3

wanna see what it would do first? `./install.sh --dry-run` doesn't change anything

## keys to start with

super is the windows key

| press | to |
|---|---|
| **super /** | see all the shortcuts, start here!! |
| **super ,** | open settings |
| **super d** | find and open apps and files |
| **super enter** | open the terminal |
| **super q** | close a window |
| **super tab** | see all ur workspaces |
| **super w** | change the wallpaper |
| **super l** | lock |

stuck and nothing works? **super ctrl alt q** logs u out

## update or undo

| i want to | run this in the pinxie folder |
|---|---|
| get the new stuff | `git pull && ./install.sh` |
| go back to my old files | `./install.sh --restore` |

there's an update button too: super , → me. ur notes, clipboard and calendar stay where they are

## something's wrong?

run `pinxie-doctor`, it checks everything and tells u how to fix it. still stuck? [look here](pixel-room/#if-somethings-wrong) or [tell me about it](https://github.com/chiezuru/pinxie/issues/new/choose) ♡

## wanna know more?

the [pixel room page](pixel-room/) has all the pictures, what every part does, how to make ur own room, and who made the wallpapers

## license

my code, pixel art, sounds and shaders are [MIT](LICENSE), so go ahead and use them, just keep my name in there ♡ the [wallpapers](pixel-room/#wallpapers) and [some fonts](pixel-room/#not-in-here-other-peoples-art) belong to the people who made them
