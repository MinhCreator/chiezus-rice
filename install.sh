#!/usr/bin/env bash
# pinxie installer: puts the Pixel Room rice on an Arch Linux machine.
#
#   ./install.sh               install everything
#   ./install.sh --dry-run     only show what it would do (changes nothing)
#   ./install.sh --no-packages skip installing packages
#   ./install.sh --extras      also install the apps the rice themes (Spotify + spicetify, Zen, Obsidian, LocalSend)
#   ./install.sh --restore     put back the files from the last backup (undo the last install or update)
#
# Any file it would replace is copied first to ~/.local/state/pinxie-backup/<date-time>/,
# so you can always go back.
set -euo pipefail

DRY=0 PKGS=1 EXTRAS=0 RESTORE=0
for a in "$@"; do
    case $a in
        --dry-run) DRY=1 ;;
        --no-packages) PKGS=0 ;;
        --extras) EXTRAS=1 ;;
        --restore) RESTORE=1 ;;
        -h|--help) sed -n '2,11p' "$0"; exit 0 ;;
        *) echo "unknown option: $a (try --help)"; exit 1 ;;
    esac
done

SRC="$(cd "$(dirname "$0")" && pwd)/pixel-room"
BACKUP="$HOME/.local/state/pinxie-backup/$(date +%Y%m%d-%H%M%S)"
COPIED=()                                   # every file put in place, so their paths can be fixed for this user

pink() { printf '\e[38;2;255;143;177m%s\e[0m\n' "$*"; }
say()  { printf '  %s\n' "$*"; }
run()  { if (( DRY )); then printf '  [dry run] %s\n' "$*"; else "$@"; fi; }

# Hyprland reloads the moment one of its files changes, so halfway through copying it would look for files that aren't there yet
HELD=0
hold()    { if (( ! DRY )) && hyprctl version >/dev/null 2>&1; then HELD=1; hyprctl eval 'hl.config({ misc = { disable_autoreload = true } })' >/dev/null 2>&1 || true; fi; }
release() { if (( HELD )); then HELD=0; hyprctl reload >/dev/null 2>&1 || true; fi; }     # everything is in place: read it once
trap release EXIT                           # also when something goes wrong halfway

# ---------- undo: put the last backup back ----------
if (( RESTORE )); then
    root="$HOME/.local/state/pinxie-backup"
    last=$(find "$root" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort | tail -1)
    [ -n "$last" ] || { echo "no backups in $root yet, so there's nothing to put back"; exit 0; }
    pink "✿ putting back the files from $(basename "$last")$( (( DRY )) && echo ' (dry run: nothing will change)')"
    n=$(find "$last" \( -type f -o -type l \) | wc -l)
    hold
    run cp -a "$last/." "$HOME/"
    release
    say "$n files put back where they were."
    say "files pinxie added that you didn't have before are still there. log out and back in so everything reloads <3"
    exit 0
fi

[ -d "$SRC" ] || { echo "can't find $SRC: run this from the pinxie folder"; exit 1; }
(( !PKGS )) || command -v pacman >/dev/null || { echo "no pacman here! install the packages yourself (see \"other distros\" in the README), then run: ./install.sh --no-packages"; exit 1; }
(( EUID != 0 )) || { echo "run it as your normal user, not with sudo (it asks for your password when needed)"; exit 1; }

pink "✿ pinxie installer$( (( DRY )) && echo ' (dry run: nothing will change)')"

# ---------- 1. packages ----------
OFFICIAL=(
    hyprland uwsm xdg-desktop-portal-hyprland quickshell
    qt6-multimedia-ffmpeg qt6-shadertools qt6-5compat qt6-svg qt6-wayland
    kitty fuzzel fastfetch grim slurp satty wl-clipboard cliphist wf-recorder
    jq fd poppler imagemagick ffmpeg zbar qrencode tesseract tesseract-data-eng zenity
    libnotify playerctl brightnessctl cava rclone xdg-utils
    pipewire pipewire-pulse wireplumber rtkit
    networkmanager power-profiles-daemon bluez-utils upower
    python python-gobject python-pykakasi python-pip python-numpy python-pillow
    noto-fonts noto-fonts-cjk matugen
)
AUR=(ttf-twemoji)
(( EXTRAS )) && { OFFICIAL+=(obsidian); AUR+=(spotify spicetify-cli zen-browser-bin localsend-bin); }
if grep -qi asus /sys/class/dmi/id/sys_vendor 2>/dev/null; then OFFICIAL+=(asusctl); ASUS=1; else ASUS=0; fi

if (( PKGS )); then
    pink "1. packages"
    run sudo pacman -S --needed --noconfirm "${OFFICIAL[@]}"
    if ! command -v yay >/dev/null; then
        say "installing yay (for the AUR packages)"
        run sudo pacman -S --needed --noconfirm git base-devel
        if (( ! DRY )); then
            t=$(mktemp -d); git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$t/yay-bin"
            (cd "$t/yay-bin" && makepkg -si --noconfirm); rm -rf "$t"
        else say "[dry run] build yay-bin from the AUR"; fi
    fi
    run yay -S --needed --noconfirm "${AUR[@]}"
else
    pink "1. packages: skipped"
fi

# ---------- 2. files ----------
pink "2. files (anything replaced is backed up to $BACKUP)"
put() {   # put SRC_DIR DEST_DIR: copy a folder's files into place, backing up what they replace
    local from=$1 to=$2 f rel n=0 r=0
    while IFS= read -r -d '' f; do            # files and links (the cursor theme is mostly links)
        rel=${f#"$from"/}; n=$((n + 1))
        if [ -e "$to/$rel" ] && ! cmp -s "$f" "$to/$rel"; then
            r=$((r + 1))
            if (( ! DRY )); then
                mkdir -p "$BACKUP/${to#"$HOME"/}/$(dirname "$rel")"
                cp -a "$to/$rel" "$BACKUP/${to#"$HOME"/}/$rel"
            fi
        fi
        if (( ! DRY )); then mkdir -p "$to/$(dirname "$rel")"; cp -af "$f" "$to/$rel"; fi
        COPIED+=("$to/$rel")
    done < <(find "$from" \( -type f -o -type l \) -print0)
    say "$(basename "$from") → ${to/#$HOME/\~}  ($n files$( (( r )) && echo ", $r replaced and backed up"))$( (( DRY )) && echo '  [dry run]')"
}
hold
put "$SRC/quickshell" "$HOME/.config/quickshell"
put "$SRC/hypr"       "$HOME/.config/hypr"
put "$SRC/bin"        "$HOME/.local/bin"
put "$SRC/cute"       "$HOME/.config/cute"
put "$SRC/systemd"    "$HOME/.config/systemd/user"
put "$SRC/kitty"      "$HOME/.config/kitty"
put "$SRC/fonts"      "$HOME/.local/share/fonts"
put "$SRC/share"      "$HOME/.local/share"
put "$SRC/wallpapers" "$HOME/Pictures/Wallpapers"   # the two pixel rooms + the kirby room (credits in the README)
# obsidian: the theme goes into every vault obsidian knows (it only shows once it's picked in obsidian's settings)
if [ -f "$HOME/.config/obsidian/obsidian.json" ] && command -v jq >/dev/null; then
    while IFS= read -r v; do
        [ -d "$v/.obsidian" ] && [[ $v == "$HOME"/* ]] || continue
        grep -qs 'pinxie: keep mine' "$v/.obsidian/themes/Pinxie/theme.css" && continue      # someone's own edited copy
        put "$SRC/obsidian/vault/.obsidian/themes/Pinxie" "$v/.obsidian/themes/Pinxie"
    done < <(jq -r '.vaults[]?.path // empty' "$HOME/.config/obsidian/obsidian.json" 2>/dev/null)
fi
# rooms made with cute-room-kit stay in the list, and the colours start from the new originals
if (( ! DRY )); then
    S=.config/cute/daynight/scenes/scenes.json
    if [ -f "$BACKUP/$S" ] && jq -s '.[0] * .[1]' "$BACKUP/$S" "$HOME/$S" > "$HOME/$S.new" 2>/dev/null; then mv "$HOME/$S.new" "$HOME/$S"; else rm -f "$HOME/$S.new"; fi
    # what u picked yourself stays too: colours and saved sets, light or dark, the equalizer, the showcase words
    for S in .config/cute/modes/custom.json .config/cute/theme.json .config/cute/eq.json .config/cute/showcase.json; do
        if [ -f "$BACKUP/$S" ] && jq -s '.[0] * .[1]' "$HOME/$S" "$BACKUP/$S" > "$HOME/$S.new" 2>/dev/null; then mv "$HOME/$S.new" "$HOME/$S"; else rm -f "$HOME/$S.new"; fi
    done
    for m in dark light; do
        [ -d "$HOME/.config/cute/modes/$m.orig" ] && cp "$SRC/cute/modes/$m/"* "$HOME/.config/cute/modes/$m.orig/"
    done
fi
# the shells watch files in these folders, and that only works when the folder is there before they start
run mkdir -p "$HOME/.cache/cute/wallpaper" "$HOME/.cache/cute/recording" "$HOME/.local/state/cute" "$HOME/.local/share/cute-calendar" "$HOME/.config/burrow"
for f in "$SRC"/bin/*; do run chmod +x "$HOME/.local/bin/$(basename "$f")"; done
run chmod +x "$HOME/.local/share/cute-cam/shot.sh" "$HOME/.local/share/cute-paint/satty"
# whatsapp (zapzap): the app menu opens it through bin/zapzap, so it wears pinxie's colours
ZZ=com.rtosta.zapzap.desktop
if [ -d /usr/lib/zapzap ] && [ -f "/usr/share/applications/$ZZ" ] && [ ! -e "$HOME/.local/share/applications/$ZZ" ]; then
    if (( DRY )); then say "[dry run] open zapzap in pinxie's colours"
    else mkdir -p "$HOME/.local/share/applications"; sed "s|^Exec=zapzap|Exec=$HOME/.local/bin/zapzap|" "/usr/share/applications/$ZZ" > "$HOME/.local/share/applications/$ZZ"; fi
fi

# the files were written for the user "chiezu": point them at this user instead
if [ "$HOME" != /home/chiezu ] || [ "$USER" != chiezu ]; then
    for f in "${COPIED[@]}"; do
        if (( DRY )); then grep -qsI /home/chiezu "$f" && say "[dry run] fix the home folder in ${f/#$HOME/\~}"
        else grep -qsI /home/chiezu "$f" && sed -i "s|/home/chiezu|$HOME|g" "$f"; fi
    done
fi
release
run fc-cache -f >/dev/null
# the pixel font isn't ours to share, so it comes from its maker's page
if (( DRY )); then say "[dry run] get the pixelon font from dafont (if it isn't there yet)"
else python3 "$HOME/.local/bin/pinxie-font" || say "no pixel font for now, letters just look normal. try again any time with: pinxie-font"; fi

# remember where pinxie lives, for the update button (super + , → me → pinxie updates)
if (( DRY )); then say "[dry run] remember this folder for updates"
else mkdir -p "$HOME/.config/cute"; printf '{"repo": "%s"}\n' "$(dirname "$SRC")" > "$HOME/.config/cute/pinxie.json"; fi

# ---------- 3. system bits (asks for your password) ----------
pink "3. system bits"
say "Burrow's drive helper: open USB sticks without a password"
run sudo install -Dm755 "$SRC/quickshell/burrow/system/burrow-drive" /usr/local/bin/burrow-drive
if (( DRY )); then say "[dry run] install the polkit rule for $USER"
else sed "s/\"chiezu\"/\"$USER\"/; s/only for chiezu/only for $USER/" "$SRC/quickshell/burrow/system/49-burrow-drives.rules" |
        sudo install -Dm644 /dev/stdin /etc/polkit-1/rules.d/49-burrow-drives.rules; fi

# ---------- 4. lyrics romaji (Python libraries) ----------
pink "4. lyrics romaji"
# checks that the libraries really load (a half-done install used to count as "set up" and the lyrics service kept crashing)
VPY="$HOME/.config/quickshell/.venv/bin/python"
if [ -x "$VPY" ] && "$VPY" -c "import pykakasi, cutlet, unidic_lite" 2>/dev/null; then say "already set up"
else
    run python -m venv "$HOME/.config/quickshell/.venv"
    if run "$VPY" -m pip install -q pykakasi cutlet unidic-lite && { (( DRY )) || "$VPY" -c "import pykakasi, cutlet, unidic_lite"; }; then say "lyrics romaji ready"
    else say "couldn't install the romaji libraries :( lyrics still work, just no romaji. try again later with ./install.sh"; ROMAJI_BAD=1; fi
fi

# ---------- 5. services ----------
pink "5. services"
run systemctl --user daemon-reload
if (( ${ROMAJI_BAD:-0} )); then say "skipping the romaji service (its libraries aren't there)"
else run systemctl --user enable --now cute-romaji.service; fi
run "$HOME/.local/bin/cute-apptheme" || say "couldn't colour the apps yet, run cute-apptheme later"     # kitty, GTK and Qt in pinxie's colours
run "$HOME/.local/bin/cute-colors" refresh >/dev/null || say "couldn't match the colours to your wallpaper, pick it again in super + w"
run systemctl --user enable --now cute-showcase.service
if (( ASUS )); then run systemctl --user enable --now kbd-palette.service
else say "not an ASUS laptop: skipping the keyboard colour service"; fi

# ---------- 6. what's left for you ----------
pink "6. almost done! a few things only you can do:"
[ -f "$HOME/.config/cute/place.json" ] || say "• for the real sun and weather: echo '{\"lat\": YOUR_LAT, \"lon\": YOUR_LON}' > ~/.config/cute/place.json"
[ -n "$(fc-list "Pixelon UI")" ] || say "• get the pixel font: run pinxie-font"
say "• check ~/.config/hypr/config/monitors.lua matches your screen (it's set up for a 2880x1800 laptop at scale 2)"
say "• want your keys on screen in showcase mode (super r)? run: sudo $SRC/cute-keys/install.sh"
say "• log out and pick Hyprland (uwsm) at the login screen"
(( DRY )) && pink "dry run finished: nothing was changed." || pink "✿ done! welcome to the pixel room."
