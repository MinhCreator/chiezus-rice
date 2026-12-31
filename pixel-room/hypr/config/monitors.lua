-- any screen: its full sharp size at the fastest rate that size can do, and Hyprland picks the scale
-- (not "highrr": that one goes for speed first, so a 1440p screen could end up blurry at 1080p)
hl.monitor({
	output = "",
	mode = "highres",
	position = "auto",
	scale = "auto",
})

-- my laptop's panel (2880 x 1800): everything twice as big. power-hz.sh switches it between 120 and 60 Hz on the charger
hl.monitor({
	output = "desc:Samsung Display Corp. ATNA40CU05-0",
	mode = "highres",
	position = "auto",
	scale = 2.0,
})

-- what u picked in the settings (super + , → screens) goes over the rules above
local picked = os.getenv("HOME") .. "/.config/hypr/config/screens.lua"
local there = io.open(picked)               -- it can be missing for a moment while pinxie updates
if there then
	there:close()
	dofile(picked)
end

hl.config({
	xwayland = {
		force_zero_scaling = true,
	},
})
