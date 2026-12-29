-- my workshop's window + input choices (Super + , → look → windows, and mouse & keys).
-- They live in ~/.config/cute/windows.json; this file reads them and applies them.
-- Loaded at the end of settings.lua, and again live by the workshop (hyprctl eval "dofile(...)").
-- Anything not in the file keeps the value from settings.lua.

local mine = {}
do
	local f = io.open(os.getenv("HOME") .. "/.config/cute/windows.json", "r")
	if f then
		local t = f:read("*a")
		f:close()
		for k, v in t:gmatch('"([%w_]+)"%s*:%s*("?[^,}\n"]*"?)') do
			v = v:gsub('^%s+', ''):gsub('%s+$', '')
			if v == "true" then mine[k] = true
			elseif v == "false" then mine[k] = false
			elseif tonumber(v) then mine[k] = tonumber(v)
			else mine[k] = (v:gsub('"', '')) end
		end
	end
end

local lightMode = false
do
	local f = io.open(os.getenv("HOME") .. "/.config/cute/theme.json", "r")
	if f then
		lightMode = f:read("*a"):find('"mode"%s*:%s*"light"') ~= nil
		f:close()
	end
end

local function has(k) return mine[k] ~= nil end

-- windows
local general, decoration = {}, {}
if has("gapsIn") then general.gaps_in = mine.gapsIn end
if has("gapsOut") then general.gaps_out = mine.gapsOut; general.float_gaps = mine.gapsOut end
if has("border") then general.border_size = mine.border end
if has("rounding") then decoration.rounding = mine.rounding end
if has("blur") then decoration.blur = { enabled = mine.blur } end
if has("opacity") and not lightMode then decoration.active_opacity = mine.opacity; decoration.inactive_opacity = mine.opacity end
if has("dimSpecial") then decoration.dim_special = mine.dimSpecial end

-- mouse & keys
local input = {}
local touchpad = {}
if has("accel") then input.accel_profile = mine.accel end
if has("sensitivity") then input.sensitivity = mine.sensitivity end
if has("naturalScroll") then touchpad.natural_scroll = mine.naturalScroll end
if has("tapToClick") then touchpad.tap_to_click = mine.tapToClick end
if has("whileTyping") then touchpad.disable_while_typing = not mine.whileTyping end
if next(touchpad) then input.touchpad = touchpad end

local cfg = {}
if next(general) then cfg.general = general end
if next(decoration) then cfg.decoration = decoration end
if next(input) then cfg.input = input end
if next(cfg) then hl.config(cfg) end

-- animations: "bouncy" (my springs, settings.lua), "quick", "calm" or "off"
if has("anim") then
	local f = ({ quick = 1.8, calm = 0.6 })[mine.anim] or 1
	hl.config({ animations = { enabled = mine.anim ~= "off" } })
	if mine.anim ~= "off" then
		hl.animation({ leaf = "windowsIn", enabled = true, speed = 4 * f, spring = "pop", style = "popin 15%" })
		hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.4 * f, bezier = "drip", style = "popin 97%" })
		hl.animation({ leaf = "fadeIn", enabled = true, speed = 4.5 * f, bezier = "drip" })
		hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.4 * f, bezier = "drip" })
		hl.animation({ leaf = "windowsMove", enabled = true, speed = 4 * f, spring = "nudge" })
		hl.animation({ leaf = "layers", enabled = true, speed = 3.5 * f, bezier = "smooth", style = "fade" })
		hl.animation({ leaf = "fade", enabled = true, speed = 3.5 * f, bezier = "smooth" })
		hl.animation({ leaf = "workspaces", enabled = true, speed = 4 * f, bezier = "smooth", style = "slide" })
		hl.animation({ leaf = "specialWorkspaceIn", enabled = true, speed = 4 * f, bezier = "smooth", style = "slide bottom" })
		hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = 4 * f, bezier = "smooth", style = "slide bottom" })
	end
end
