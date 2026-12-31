-- Trackpad gestures. Pick them in super + , → mouse & keys → gestures; the choices live in ~/.config/cute/gestures.json, like
--   {"3left": "wsnext", "4up": "louder", "far": "normal", "speed": "normal"}     (fingers + left / right / up / down / tap)
-- What isn't in there does what it does below. The names of the actions are in quickshell/overview/Gestures.js.
local pick = {
	["3left"] = "wsnext", ["3right"] = "wsprev", ["3up"] = "away", ["3down"] = "island", ["3tap"] = "launcher",
	["4left"] = "next", ["4right"] = "prev", ["4up"] = "louder", ["4down"] = "quieter",
	far = "normal", speed = "normal",
}
local f = io.open(os.getenv("HOME") .. "/.config/cute/gestures.json", "r")
if f then
	for k, v in f:read("*a"):gmatch('"(%w+)"%s*:%s*"(%w*)"') do if pick[k] then pick[k] = v end end
	f:close()
end
local far = ({ short = 25, normal = 50, long = 100 })[pick.far] or 50          -- how far a swipe has to go before it counts
local every = ({ slow = 32, normal = 20, fast = 12 })[pick.speed] or 20        -- volume and light: one step for every so much finger

local bin, qs = "$HOME/.local/bin/", "qs -c overview ipc call "
local function vol(n)
	return (n > 0 and "wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; " or "") .. "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ " .. math.abs(n) * 4 .. "%" .. (n > 0 and "+" or "-") .. "; " .. qs .. "osd sound volume"
end
-- these follow the fingers: n = how many steps
local live = {
	louder = function(n) return vol(n) end, quieter = function(n) return vol(-n) end,
	brighter = function() return bin .. "cute-light up" end, darker = function() return bin .. "cute-light down" end,
}
-- everything else happens once, when the fingers let go: a command, or something Hyprland does itself
local function does(what) return "hyprctl eval 'hl.dispatch(" .. what .. ")' >/dev/null" end
local acts = {
	wsnext = does('hl.dsp.focus({ workspace = "e+1" })'), wsprev = does('hl.dsp.focus({ workspace = "e-1" })'),
	wsback = does('hl.dsp.focus({ workspace = "previous" })'),
	overview = qs .. "overview toggle", island = bin .. "cute-swipe down", away = bin .. "cute-swipe up",
	launcher = qs .. "launcher toggle", calendar = qs .. "panel toggle calendar", music = qs .. "panel toggle music", volume = qs .. "panel toggle volume",
	network = qs .. "panel toggle network", power = qs .. "panel toggle system", walls = bin .. "cute-wall pick", workshop = qs .. "workshop toggle ''",
	clip = bin .. "cute-clip toggle", note = qs .. "note toggle", emoji = qs .. "emoji toggle", files = bin .. "burrow", browser = "zen-browser", terminal = bin .. "dropterm",
	next = "playerctl next", prev = "playerctl previous", play = "playerctl play-pause", mute = "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle; " .. qs .. "osd sound volume",
	close = does('hl.dsp.window.close()'), float = does('hl.dsp.window.float({ action = "toggle" })'),
	full = does('hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" })'),
	big = does('hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })'),
	shot = bin .. "cute-cam photo", quiet = qs .. "bar quiet", focus = bin .. "focus-mode", theme = bin .. "theme-toggle", lock = bin .. "cute-lock",
}
-- Hyprland listens to swipes on the lock screen too (shortcuts it doesn't): there, only the music, volume and light ones count
local always = { next = true, prev = true, play = true, mute = true }
local function cmd(name)        -- the command for an action; nil = nothing
	if live[name] then return live[name](1) end
	local a = acts[name]
	return a and (always[name] and a or "hyprctl locked | grep -q true || { " .. a .. "; }")
end

local wsWay        -- Hyprland slides workspaces one way only: the first pair decides, a second pair the other way round just steps
local function swipe(fingers, axis, back, on)        -- back = the way that counts as minus (left, up), on = plus (right, down)
	local a, b = pick[fingers .. back], pick[fingers .. on]
	local sideways = axis == "horizontal"
	-- next and previous workspace on the two sides: Hyprland's own swipe, the workspace sticks to the fingers
	if sideways and ((a == "wsnext" and b == "wsprev") or (a == "wsprev" and b == "wsnext")) then
		if wsWay == nil or wsWay == a then
			wsWay = a
			hl.config({ gestures = { workspace_swipe_invert = a == "wsnext" } })
			hl.gesture({ fingers = fingers, direction = axis, action = "workspace" })
			return
		end
	end
	if not (acts[a] or live[a] or acts[b] or live[b]) then return end
	local gone, left, slid = 0, 0, false
	hl.gesture({ fingers = fingers, direction = axis, action = {
		start = function() gone, left, slid = 0, 0, false end,
		update = function(e)
			local d = sideways and e.delta.x or e.delta.y
			gone, left = gone + d, left + d
			local n = math.floor(math.abs(left) / every)
			if n == 0 then return end
			local go = live[left < 0 and a or b]
			left = left - (left < 0 and -n or n) * every
			if go then slid = true; hl.exec_cmd(go(math.min(3, n))) end
		end,
		finish = function(e)
			if e.cancelled or slid or math.abs(gone) < far then return end
			local name = gone < 0 and a or b
			local what = not live[name] and cmd(name)
			if what then hl.exec_cmd(what) end
		end,
	} })
end

for _, fingers in ipairs({ 3, 4 }) do
	swipe(fingers, "horizontal", "left", "right")
	swipe(fingers, "vertical", "up", "down")
end


-- A three-finger tap arrives as a middle click. Only the trackpad's own counts, so a mouse's wheel click still does what it always did.
-- Nothing picked for the tap: it stays a middle click.
local tap = cmd(pick["3tap"])
local pads = {}
local inputs = tap and io.open("/proc/bus/input/devices")
if inputs then
	for line in inputs:lines() do
		local name = line:match('^N: Name="(.*)"')
		name = name and name:lower():gsub(" ", "-")          -- the way Hyprland writes it
		if name and (name:find("touchpad", 1, true) or name:find("trackpad", 1, true)) then pads[#pads + 1] = name end
	end
	inputs:close()
end
if #pads > 0 then hl.bind("mouse:274", hl.dsp.exec_cmd(tap), { device = { inclusive = true, list = pads } }) end
