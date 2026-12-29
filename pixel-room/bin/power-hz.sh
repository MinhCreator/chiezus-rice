#!/bin/sh
# My laptop screen: 120 Hz on the charger, 60 Hz on battery. Does nothing on a desktop, or on a laptop whose
# built-in screen doesn't have a 2880x1800 @ 120 mode (it only knows mine).
ac=/sys/class/power_supply/ACAD/online
[ -r "$ac" ] || exit 0
hyprctl -j monitors | grep -q '"2880x1800@120' || exit 0
# picked a refresh rate urself in the settings (screens.json)? then that one stays
grep -q '"mode"' ~/.config/cute/screens.json 2>/dev/null && grep -q "$(hyprctl -j monitors | jq -r '.[] | select(.name=="eDP-1") | .description')" ~/.config/cute/screens.json 2>/dev/null && exit 0
last=""
apply() {
  if [ "$(cat "$ac")" = "1" ]; then hz=120; else hz=60; fi
  if [ "$hz" != "$last" ]; then
    hyprctl eval "hl.monitor({ output = 'eDP-1', mode = '2880x1800@$hz', position = '0x0', scale = 2 })" >/dev/null
    last="$hz"
  fi
}
apply
udevadm monitor --udev --subsystem-match=power_supply | while read -r _; do apply; done
