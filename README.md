# ₊˚⊹ pinxie ⊹˚₊

my arch + hyprland rices, all pink and made from scratch <3

- [**pixel room**](pixel-room/) ← the one i use now! a little pixel room with animal helpers: a bear that bakes your timers, a piggy calculator, a fox that paints, burrow the mole's file manager, and mochi the capybara in the bar. the wallpaper follows the real sun, the lock screen melts, and windows drip when you close them

## install

```bash
gh repo clone chiezuru/pinxie && cd pinxie
./install.sh --dry-run   # peek first
./install.sh
```

**not on arch?** it works on other distros too!! install the packages urself (the full list is at the top of `install.sh`, names are a bit different per distro), then run `./install.sh --no-packages` and it does the rest. the big ones are **hyprland 0.57+** (the lua config one) and **quickshell 0.3.x**. more in [other distros](pixel-room/#other-distros) :3

## updating

this is my daily drive, so i keep fixing and adding stuff ♡ to get the new things:

```bash
cd pinxie
git pull
./install.sh   # or ./install.sh --no-packages if u're not on arch
```

anything it replaces gets backed up to `~/.local/state/pinxie-backup/` first, so ur own tweaks aren't lost. ur notes, clipboard and calendar aren't in the repo, so they stay put. log out and back in after so everything reloads <3

what's new? see the [update log](CHANGELOG.md) ♡

![pixel room](pixel-room/shots/desktop.png)

▶ [watch me click through everything!!](pixel-room/shots/showcase.mp4) (2 min, sound on!! ♪)

what's in it:

- **0:00** my room! it rains when it rains outside and the light follows the real sun
- **0:04** the lock screen, a kirby room title screen. type ur password and it says "yay, it's u!"
- **0:08** see all ur workspaces (super tab), drag windows between them
- **0:24** music panel (super m): a cassette player, lyrics with romaji, and an equalizer
- **0:32** wifi + bluetooth (super n): ur networks are planets around a ufo
- **0:36** calendar (super s) with a frog and the weather
- **0:48** quick note, a little typewriter
- **0:52** the toolbox: a bear bakes ur timers (plus a stopwatch and pomodoro)
- **1:00** wallpaper picker (super w), u can pick the time of day for the room too
- **1:04** emoji picker, it's a claw machine :3
- **1:16** clipboard history (super c) (blurred bc it's my real one hehe)
- **1:20** screenshot, drag over just the part u want
- **1:24** the mood check-in at night (super shift e)
- **1:32** burrow, the mole's file manager (super e) with its right click menu
- **1:44** focus mode (super z): the blinds come down and a bunny timer shows up in the bar
