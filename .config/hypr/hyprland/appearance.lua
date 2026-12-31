-- Appearance: the CyberAcme look. See-through windows with cut corners, and acid only on the one in use.
-- The old Catppuccin colours are still in colors.lua.
local c = require("hyprland.cyberacme")

hl.config({
	general = {
		gaps_in = 3,
		gaps_out = 8,
		border_size = 2,

		col = {
			active_border = c.acid,
			inactive_border = c.line,
			nogroup_border = c.line,
			nogroup_border_active = c.signal,
		},

		resize_on_border = false,
		allow_tearing = false,
		layout = "dwindle",
	},

	decoration = {
		-- A power of 1 makes a straight cut instead of a curve, as on the shell's blocks.
		rounding = 14,
		rounding_power = 1.0,

		-- The others are fainter, so they need no dimming as well.
		active_opacity = 0.9,
		inactive_opacity = 0.8,
		dim_special = 0.5,

		-- A hard offset, for floating windows only (windowrules.lua).
		shadow = {
			enabled = true,
			sharp = true,
			range = 1,
			offset = { 10, 10 },
			color = c.shade,
			color_inactive = c.shade,
		},

		blur = {
			enabled = true,
			size = 5,
			passes = 1,
			vibrancy = 0.5,
		},
	},

	group = {
		col = {
			border_active = c.acid,
			border_inactive = c.line,
			border_locked_active = c.bone,
			border_locked_inactive = c.line,
		},
		groupbar = {
			height = 24,
			font_family = "KH Interference TRIAL",
			font_size = 13,
			gradients = true,
			gradient_rounding = 0,
			rounding = 0,
			indicator_height = 0,
			gaps_in = 3,
			gaps_out = 3,
			text_color = c.ink,
			text_color_inactive = c.bone,
			text_color_locked_active = c.ink,
			text_color_locked_inactive = c.bone,
			col = {
				active = c.acid,
				inactive = c.line,
				locked_active = c.bone,
				locked_inactive = c.line,
			},
		},
	},

	misc = {
		force_default_wallpaper = 0,
		disable_hyprland_logo = true,
		disable_splash_rendering = true,
		background_color = c.ink,
		font_family = "PP Fraktion Mono",
		-- vfr = true, -- Variable frame rate for battery saving
	},
})

-- Dwindle Layout Settings
hl.config({
	dwindle = {
		-- pseudotile = true,
		preserve_split = true,
	},
})

-- Master Layout Settings
hl.config({
	master = {
		new_status = "master",
	},
})

-- A window that is alone needs no acid: there is nothing to tell it apart from. The shell calls this
-- with a tint of the wallpaper whenever that changes.
function _G.CYBERACME_LINE(line)
	hl.config({
		general = { col = { inactive_border = line, nogroup_border = line } },
		group = { col = { border_inactive = line, border_locked_inactive = line }, groupbar = { col = { inactive = line, locked_inactive = line } } },
	})
	hl.window_rule({ name = "alone", match = { workspace = "w[tv1]", float = false }, border_color = line })
end
CYBERACME_LINE(c.line)

-- Load custom animations
require("hyprland.animations")
