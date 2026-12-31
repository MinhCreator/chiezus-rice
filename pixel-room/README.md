# ₊˚⊹ inside the pixel room ⊹˚₊

this is the longer page about pinxie: every part, how to make it urs, and what to do when something breaks. just wanna install it? go [here](../README.md#install) <3

**jump to:** [pictures](#peek-inside-) · [what's in it](#whats-in-it) · [make it urs](#make-it-urs) · [make ur own room](#make-ur-own-room) · [something's wrong](#if-somethings-wrong) · [other distros](#other-distros) · [for tinkerers](#for-tinkerers) · [wallpapers](#wallpapers)

## peek inside ♡

![pink room](shots/desktop-dec29.png)

![blue room](shots/blue-room.png)

| | |
|---|---|
| ![launcher](shots/launcher.png) | ![music](shots/music.png) |
| ![calculator](shots/calculator.png) | ![oven](shots/oven.png) |
| ![aquarium](shots/aquarium.png) | ![shortcuts](shots/shortcuts.png) |
| ![wallpapers](shots/wallpapers.png) | ![emoji](shots/emoji.png) |
| ![burrow](shots/burrow.png) | ![lock](shots/lock.png) |
| ![quick settings](shots/panel.png) | ![volume](shots/volume.png) |
| ![draw](shots/draw.png) | ![workshop](shots/workshop.png) |
| ![notes](shots/notes.png) | ![mood check-in](shots/mood.png) |

![obsidian](shots/obsidian.png)

## what's in it

super is the windows key

**panels**

| press | what opens |
|---|---|
| **super m** | music: a cassette player, lyrics with romaji, an equalizer |
| **super s** | calendar, with a frog and the weather |
| **super n** | wifi + bluetooth, ur networks are planets around a ufo |
| **super v** | volume, with a bunny on tv |
| **super b** | quick settings: battery, brightness and little switches |

the speed race in super n needs `ookla-speedtest-bin` from the aur, and starting a race says yes to [ookla's terms](https://www.speedtest.net/about/eula) for u

**little helpers**

| press | what opens |
|---|---|
| **super k** | a piggy calculator |
| **super shift z** | the timer, a bear bakes it (plus a stopwatch and pomodoro) |
| **super shift d** | draw with a fox |
| **super shift m** | an aquarium that shows how busy ur computer is |
| **super shift j** | all ur notes, on a fridge |
| **super e** | burrow, the mole that looks after ur files |
| **super c** | everything u copied, enter pastes it (it starts off, click the board to turn it on) |
| **super shift s** | screenshot, a puppy takes it for u |
| **super shift c** | a chameleon that copies any colour on the screen |
| **super .** | emoji, it's a claw machine :3 |
| **super j** | a quick note on a typewriter |
| **super shift e** | how was today? a little mood check-in with kitty mochis |

**modes**

| press | what it does |
|---|---|
| **super z** | focus mode: a bunny timer, no notifications, and the blinds come down in the pink room |
| **super t** | light mode or dark mode |
| **super o** | do not disturb |
| **super r** | showcase mode for recording: ur notes, clipboard and calendar turn into make-believe ones |
| **super l** | the lock screen, a kirby room that looks like a game title. make it urs in super + , → lock screen |

**in the room:** a clock, a calendar, pc stats, a cat that naps, a plant, and an air con that shows the real temperature. it gets dim at bedtime, and mochi the capybara lives in the bar. it naps when u're away and panics when the battery's low

## make it urs

it's all in settings (**super ,**). press **/** in there to search for anything

| i want to | go to |
|---|---|
| set where i live, for the real sun + weather | wallpaper → where i live |
| change the colours | look → colours |
| keep my colours when the wallpaper changes | look → colours → turn off **match my wallpaper** |
| change the font | look → fonts |
| build my own top bar | top bar |
| change a shortcut | mouse & keys → keys |
| fix the size or smoothness of my screen | screen & sound → screens |
| save my whole setup | me → help & backup |

changed something and don't like it? click **undo changes**. spotify, zapzap and zen show new colours after u restart them

## obsidian

there's a matching theme for ur notes, dark and light. the installer puts it in ur vaults, then pick **pinxie** in obsidian's settings → appearance → themes

want everything? there's a whole starter vault in `obsidian/vault`:

- **a home page** with little doors to all ur rooms
- **a diary** that makes a page for today, with hearts for the things u did
- **a feelings logbook**: tap the kitty that fits and write. it has a calm down kit, thinking traps and some philosophers too
- **a study room** with quests, u collect a heart for every part
- **a quiz game** (alt q) with points and combos. it uses any note tagged `flashcards/something` with `question::answer` lines

copy the folder somewhere, then in obsidian: **open folder as vault**. it asks if u trust it, that's for the quiz (the code is in `.obsidian/plugins/pinxie-quiz`)

only want the theme and no pinxie desktop? copy `obsidian/vault/.obsidian/themes/Pinxie` into `.obsidian/themes/` in ur own vault

## make ur own room

got another pixel art video wallpaper? turn it into a room like mine:

1. run `cute-room-kit new ur-video.mp4 myroom`
2. a window opens. draw boxes on the picture: the window, the sky, the lights, and where each widget goes
3. done! it makes the day and night light for u

| i want to | run |
|---|---|
| change my boxes | `cute-room-kit mark myroom` |
| take the room away | `cute-room-kit remove myroom` |

wanna give it its own colours too? add them to `~/.config/cute/modes/rooms.json`

## if something's wrong

**run `pinxie-doctor` first.** it checks everything and says how to fix what isn't working. it only looks, it never changes anything

| what's wrong | try this |
|---|---|
| the bar or panels don't show up | run `qs -c overview` in a terminal and it says why. most of the time hyprland is older than 0.57 or quickshell is older than 0.3 |
| something's stuck | **super ctrl alt r** restarts my shell, **super ctrl alt q** logs u out |
| the letters look like a normal font | that's the pixel font, it's [not in here](#not-in-here-other-peoples-art) |
| icons look like boxes | run `fc-cache -f`, then log out and back in |
| kitty or other apps have no colours | run `cute-apptheme` |
| the sun or weather is wrong | set where u live in settings → wallpaper |
| nothing dances to the music | install `cava` |
| the island pops up too much | settings → top bar → style → island extras, turn off **news pop-ups** |
| super c is empty | the clipboard starts off. click the note on the board, or run `cute-clip on` |
| the cursor is the plain one | put ur cursor theme's name in `CURSOR` at the top of `~/.config/hypr/config/env.lua` |
| widgets or the lock screen sit in the wrong spot | open an issue with ur screen size pls, i made it on 1440x900 |
| an update broke something | `./install.sh --restore` puts ur old files back |

still broken? [open an issue](https://github.com/chiezuru/pinxie/issues/new/choose) and the form tells u what to send <3

## other distros

the installer only gets packages on arch, but pinxie works anywhere! someone already has it on fedora :3

1. install the packages urself. the full list is at the top of `install.sh`, the names are a bit different on each distro
2. make sure u have **hyprland 0.57+** (a lot of distros still have an older one) and **quickshell 0.3**
3. run `./install.sh --no-packages`

## for tinkerers

wanna look inside or change things? here's where everything lives

<details>
<summary><b>what each folder is</b></summary>

| folder | what it is | goes to |
|---|---|---|
| `quickshell/overview` | the main thing: bar, panels, launcher, tools, settings | `~/.config/quickshell/` |
| `quickshell/wall` | the room wallpaper and its light | same |
| `quickshell/meter` | the widgets in the room | same |
| `quickshell/burrow` | the file manager, it's the file picker for other apps too | same |
| `quickshell/cutelock` | the lock screen | same |
| `quickshell/focus` | focus mode | same |
| `quickshell/roomkit` | the window where u mark ur own room | same |
| `quickshell/idle`, `askpass` | idle stuff, and a little dragon that asks for ur password | same |
| `hypr` | hyprland's settings, in lua | `~/.config/hypr/` |
| `cute` | colours, sounds and the day/night light | `~/.config/cute/` |
| `kitty` | the terminal | `~/.config/kitty/` |
| `obsidian` | the theme for ur notes, and a starter vault | the theme goes in ur vaults, the starter vault stays here |
| `bin` | the scripts everything calls | `~/.local/bin/` |
| `fonts`, `share` | fonts, and the screenshot + drawing helpers | `~/.local/share/` |
| `systemd` | keyboard lights and lyrics romaji | `~/.config/systemd/user/` |

</details>

<details>
<summary><b>more ways to install</b></summary>

| run | what it does |
|---|---|
| `./install.sh --dry-run` | shows what it would do, changes nothing |
| `./install.sh --no-packages` | skips the packages |
| `./install.sh --extras` | also gets the apps i themed: spotify, zen, obsidian, localsend |
| `./install.sh --restore` | puts ur old files back |

backups are in `~/.local/state/pinxie-backup/`

</details>

<details>
<summary><b>two extras that need sudo</b></summary>

- **a bunny when ur laptop starts:** `sudo plymouth/install.sh`. it hops while it wakes up and falls asleep when u shut down. it adds plymouth + `quiet splash` to grub
- **ur keys on screen while recording:** `sudo cute-keys/install.sh`. it reads ur keyboard, but only while showcase mode is on, and it hides on password boxes

run them from the `pixel-room` folder

</details>

## wallpapers

they come with pinxie and the installer puts them in `~/Pictures/Wallpapers/` for u. they're not mine, all credit goes to the artists ♡

- the pixel room with the girl at her desk (`wallpaper-wallsflow-com.mp4`, from wallsflow)
- the blue night room (`cat girl blue.mp4`, from wallsflow)
- the kirby room for the lock screen (`kirby-1-wallsflow-com.mp4`, art by pixel jeff, from wallsflow)

i couldn't find who drew the two girl rooms, so if u know (or it's u!!) pls tell me and i'll put ur name here

the day/night light masks are traced from them so they're in here too

## not in here (other people's art)

these aren't mine so i didn't upload them. it still works without them, it just looks way better with them :3

- **pixelon font** by StudioAKTYPE: the installer gets it for u from [their dafont page](https://www.dafont.com/pixelon.font)
  and sets it up. it's free for personal use, pls buy a license from them if u make money with it. if the download
  didn't work, run `pinxie-font`
- **redloto2 cursor**: it's [red loto from vsthemes](https://vsthemes.org/en/cursors/animated/76157-red-loto.html), all credit goes to whoever made it ♡
  it's not in here, so ur system's own cursor shows instead. put any cursor u have in `CURSOR` at the
  top of `hypr/config/env.lua`

included and free to share: maple mono nf (sil open font license, see `fonts/MapleMono-NF/LICENSE.txt`),
fredoka by milena brandão and ben nathan (same license, see `fonts/Fredoka/OFL.txt`),
plus all the sounds, pixel art and shaders, i made those for this rice

---

thanks for looking!! if you use any of it, show me <3
