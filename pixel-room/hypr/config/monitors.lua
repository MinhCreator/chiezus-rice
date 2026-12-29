-- any screen: its fastest refresh rate and a size that fits it (Hyprland picks the scale)
hl.monitor({
	output = "",
	mode = "highrr",
	position = "auto",
	scale = "auto",
})

-- my laptop's panel (2880 x 1800): everything twice as big. power-hz.sh switches it between 120 and 60 Hz on the charger
hl.monitor({
	output = "desc:Samsung Display Corp. ATNA40CU05-0",
	mode = "highrr",
	position = "auto",
	scale = 2.0,
})

-- what u picked in the settings (super + , → screens) goes over the rules above
dofile(os.getenv("HOME") .. "/.config/hypr/config/screens.lua")

hl.config({
	xwayland = {
		force_zero_scaling = true,
	},
})
