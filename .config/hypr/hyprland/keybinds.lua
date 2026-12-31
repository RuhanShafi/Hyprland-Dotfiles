-- Keybind Configuration
local programs = require("hyprland.programs")
local mainMod = "SUPER"

-- Application Launchers
hl.bind(mainMod .. " + T", hl.dsp.exec_cmd(programs.terminal))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(programs.fileManager))
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd(programs.menu))

-- Window Management
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("~/.config/hypr/hyprlock/cyberacme/lock.sh"))
hl.bind(mainMod .. " + P", hl.dsp.exec_cmd("nwg-displays"))

-- Focus Movement
hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }))

-- Window Resizing (repeating binds)
hl.bind(mainMod .. " + SHIFT + RIGHT", hl.dsp.window.resize({ x = 30, y = 0, relative = true }), { repeating = true })
hl.bind(mainMod .. " + SHIFT + LEFT", hl.dsp.window.resize({ x = -30, y = 0, relative = true }), { repeating = true })
hl.bind(mainMod .. " + SHIFT + UP", hl.dsp.window.resize({ x = 0, y = -30, relative = true }), { repeating = true })
hl.bind(mainMod .. " + SHIFT + DOWN", hl.dsp.window.resize({ x = 0, y = 30, relative = true }), { repeating = true })

-- Special Workspace (Scratchpad)
hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Scroll through workspaces
-- hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
-- hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mouse
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Asks the CyberAcme shell. The part after || works without it.
local shell = "qs -c cyberacme ipc call "

-- Media Controls: the player shown on the bar
hl.bind(mainMod .. " + ALT + SPACE", hl.dsp.exec_cmd(shell .. "media toggle || playerctl play-pause"), { locked = true })
hl.bind(mainMod .. " + ALT + down", hl.dsp.exec_cmd(shell .. "media previous || playerctl previous"), { locked = true, repeating = true })
hl.bind(mainMod .. " + ALT + left", hl.dsp.exec_cmd(shell .. "media seek -5 || playerctl position 5-"), { locked = true, repeating = true })
hl.bind(mainMod .. " + ALT + up", hl.dsp.exec_cmd(shell .. "media next || playerctl next"), { locked = true, repeating = true })
hl.bind(mainMod .. " + ALT + right", hl.dsp.exec_cmd(shell .. "media seek 5 || playerctl position 5+"), { locked = true, repeating = true })

-- Media Keys
hl.bind(
	"XF86AudioRaiseVolume",
	hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioLowerVolume",
	hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),
	{ locked = true, repeating = true }
)
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd(shell .. "media next || playerctl next"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd(shell .. "media previous || playerctl previous"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd(shell .. "media toggle || playerctl play-pause"), { locked = true })

-- Brightness, keyboard light and microphone
local held = { locked = true, repeating = true }
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd(shell .. "brightness up || brightnessctl set 5%+"), held)
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(shell .. "brightness down || brightnessctl -n set 5%-"), held)
hl.bind("XF86KbdBrightnessUp", hl.dsp.exec_cmd(shell .. "keylight up || brightnessctl -d asus::kbd_backlight set 1+"), { locked = true })
hl.bind("XF86KbdBrightnessDown", hl.dsp.exec_cmd(shell .. "keylight down || brightnessctl -d asus::kbd_backlight set 1-"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd(shell .. "microphone mute || wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })

-- Screenshots: whole screens, one screen, or an area
local function screenshot(area)
	return hl.dsp.exec_cmd(
		area
			.. "file=\"$(xdg-user-dir PICTURES)/Screenshots/$(date +%s_grim.png)\"; grim ${area:+-g \"$area\"} \"$file\" && "
			.. shell
			.. "osd screenshot \"$file\""
	)
end
hl.bind("Print", screenshot(""))
hl.bind("CTRL + Print", screenshot("area=$(slurp -o) || exit; "))
hl.bind("CTRL + SHIFT + Print", screenshot("area=$(slurp) || exit; "))

-- Wallpaper Controls for wpaperctl, need to rewrite for skwd-wall-v2
-- hl.bind("CTRL + ALT + left", hl.dsp.exec_cmd("wpaperctl previous-wallpaper"))
-- hl.bind("CTRL + ALT + right", hl.dsp.exec_cmd("wpaperctl next-wallpaper"))

-- Switch between the CyberAcme shell and Waybar
hl.bind("CTRL + ALT + W", hl.dsp.exec_cmd("~/.config/quickshell/cyberacme/bar.sh swap"))
hl.bind(mainMod .. " + W", hl.dsp.exec_cmd("skwd-wall-v2"))

-- Logout Menu
hl.bind("CTRL + ALT + Delete", hl.dsp.exec_cmd("wlogout"))

-- Move window between monitors
hl.bind(mainMod .. " + X", hl.dsp.window.move({ monitor = "+1" }))
