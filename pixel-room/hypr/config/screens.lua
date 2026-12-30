-- my screens, as picked in super + , → screen & sound → screens. They live in ~/.config/cute/screens.json:
-- { "<the screen's description>": { "mode": "2560x1440@144", "scale": 1.5 or "auto", "place": "auto-left" } }
-- Loaded at the end of monitors.lua, and again live by the workshop (hyprctl eval "dofile(...)").
-- Anything not picked keeps the rules in monitors.lua.
local f = io.open(os.getenv("HOME") .. "/.config/cute/screens.json", "r")
if f then
	local t = f:read("*a")
	f:close()
	for desc, body in t:gmatch('"([^"]+)"%s*:%s*(%b{})') do
		local mode = body:match('"mode"%s*:%s*"([^"]+)"') or "highres"
		local scale = body:match('"scale"%s*:%s*"(auto)"') or tonumber(body:match('"scale"%s*:%s*([%d%.]+)')) or "auto"
		local place = body:match('"place"%s*:%s*"([%w%-]+)"') or "auto"
		hl.monitor({ output = "desc:" .. desc, mode = mode, position = place, scale = scale })
	end
end
