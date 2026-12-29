hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
-- the cursor: set here only (autostart.lua passes it on to hyprctl and GTK). pinxie can't ship RedLoto2, so when it isn't
-- installed nothing is set and the system's own cursor stays. put any cursor theme's name here to use it
CURSOR, CURSOR_SIZE = "RedLoto2", 24
local function has_cursor(t)
  for _, d in ipairs({ os.getenv("HOME") .. "/.local/share/icons/", os.getenv("HOME") .. "/.icons/", "/usr/share/icons/" }) do
    local f = io.open(d .. t .. "/index.theme", "r")
    if f then f:close(); return true end
  end
  return false
end
if not has_cursor(CURSOR) then CURSOR = nil end
if CURSOR then
  hl.env("XCURSOR_THEME", CURSOR)
  hl.env("XCURSOR_SIZE", tostring(CURSOR_SIZE))
end
