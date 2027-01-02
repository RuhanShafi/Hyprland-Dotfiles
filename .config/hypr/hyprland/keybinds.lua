-- Keybind Configuration
local programs = require("hyprland.programs")
local mainMod = "SUPER"

-- Every shortcut has a name, as "Short: What it does". The shortcuts page (Super + /) shows them.
local function bind(keys, description, action, options)
	local all = { description = description }
	for name, value in pairs(options or {}) do
		all[name] = value
	end
	hl.bind(keys, action, all)
end

-- Application Launchers
bind(mainMod .. " + T", "Terminal: Open a terminal", hl.dsp.exec_cmd(programs.terminal))
bind(mainMod .. " + E", "Files: Open the file manager", hl.dsp.exec_cmd(programs.fileManager))
bind(mainMod .. " + SHIFT + R", "Launcher: Open Rofi, the old launcher", hl.dsp.exec_cmd(programs.menu))

-- Window Management
bind(mainMod .. " + Q", "Close: Close the window", hl.dsp.window.close())
bind(mainMod .. " + F", "Float: Float the window, or tile it again", hl.dsp.window.float({ action = "toggle" }))
bind(mainMod .. " + J", "Split: Split the other way", hl.dsp.layout("togglesplit"))
bind(mainMod .. " + L", "Lock: Lock the screen", hl.dsp.exec_cmd("~/.config/hypr/hyprlock/cyberacme/lock.sh"))
-- Closing the laptop locks it, also when a monitor keeps it awake. Without the effect, as nobody sees it.
bind("switch:on:Lid Switch", "Lid: Lock when the laptop is closed", hl.dsp.exec_cmd("CYBERACME_LOCK_QUICK=1 ~/.config/hypr/hyprlock/cyberacme/lock.sh"), { locked = true })
bind(mainMod .. " + P", "Displays: Arrange your screens", hl.dsp.exec_cmd("nwg-displays"))

-- Focus Movement
bind(mainMod .. " + left", "Focus: Focus the window on the left", hl.dsp.focus({ direction = "left" }))
bind(mainMod .. " + right", "Focus: Focus the window on the right", hl.dsp.focus({ direction = "right" }))
bind(mainMod .. " + up", "Focus: Focus the window above", hl.dsp.focus({ direction = "up" }))
bind(mainMod .. " + down", "Focus: Focus the window below", hl.dsp.focus({ direction = "down" }))

-- Window Resizing (repeating binds)
bind(mainMod .. " + SHIFT + RIGHT", "Resize: Make the window wider", hl.dsp.window.resize({ x = 30, y = 0, relative = true }), { repeating = true })
bind(mainMod .. " + SHIFT + LEFT", "Resize: Make the window narrower", hl.dsp.window.resize({ x = -30, y = 0, relative = true }), { repeating = true })
bind(mainMod .. " + SHIFT + UP", "Resize: Make the window shorter", hl.dsp.window.resize({ x = 0, y = -30, relative = true }), { repeating = true })
bind(mainMod .. " + SHIFT + DOWN", "Resize: Make the window taller", hl.dsp.window.resize({ x = 0, y = 30, relative = true }), { repeating = true })

-- How see-through the window is, in steps of 5%. A tag on the window remembers it, also when this file is read again.
local function opacity(by)
	return function()
		local window = hl.get_active_window()
		if not window then
			return
		end
		local usual = hl.get_config("decoration.active_opacity") * 100
		local dimmer = usual - hl.get_config("decoration.inactive_opacity") * 100
		local level, old = usual, nil
		for _, tag in ipairs(type(window.tags) == "table" and window.tags or {}) do
			local found = tag:match("^opacity_(%d+)")
			if found then
				level, old = tonumber(found), "opacity_" .. found
			end
		end
		level = math.floor(math.max(20, math.min(100, level + by)) + 0.5)
		local function set(prop, value)
			hl.dispatch(hl.dsp.window.set_prop({ prop = prop, value = tostring(value) }))
		end
		-- Exactly this, and not times what every window has. It still dims as usual when you leave it.
		set("opacity", level / 100)
		set("opacity_override", 1)
		set("opacity_inactive", math.max(10, level - dimmer) / 100)
		set("opacity_inactive_override", 1)
		if old then
			hl.dispatch(hl.dsp.window.tag({ tag = "-" .. old }))
		end
		hl.dispatch(hl.dsp.window.tag({ tag = "+opacity_" .. level }))
		-- The shell shows it on the screen. Only plain characters of the app's name, as this goes through a shell.
		local app = (window.class or ""):gsub("[^%w%._ -]", "")
		hl.dispatch(hl.dsp.exec_cmd(string.format("qs -c cyberacme ipc call osd opacity %d '%s'", level, app)))
	end
end
bind(mainMod .. " + ALT + minus", "Fainter: Make the window more see-through", opacity(-5), { repeating = true })
bind(mainMod .. " + ALT + equal", "Solid: Make the window less see-through", opacity(5), { repeating = true })

-- Special Workspace (Scratchpad)
bind(mainMod .. " + S", "Scratchpad: Show or hide the scratchpad", hl.dsp.workspace.toggle_special("magic"))
bind(mainMod .. " + SHIFT + S", "Stash: Move the window to the scratchpad", hl.dsp.window.move({ workspace = "special:magic" }))

-- Scroll through workspaces
-- hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
-- hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mouse
bind(mainMod .. " + mouse:272", "Move: Drag to move the window", hl.dsp.window.drag(), { mouse = true })
bind(mainMod .. " + mouse:273", "Resize: Right drag to resize the window", hl.dsp.window.resize(), { mouse = true })
-- On a bar there is no window to resize, so there it edits the widget instead.
bind(mainMod .. " + mouse:273", "Edit: Right click a widget on a bar to change it", hl.dsp.global("cyberacme:edit"))
-- The bars' presets. Which one has which key is set in the settings menu.
for n = 1, 6 do
    bind(mainMod .. " + F" .. n, "Preset " .. n .. ": Use the bars with this key", hl.dsp.global("cyberacme:preset" .. n))
end

-- Asks the CyberAcme shell. The part after || works without it.
local shell = "qs -c cyberacme ipc call "

-- Media Controls: the player shown on the bar
bind(mainMod .. " + ALT + SPACE", "Play or pause: Play or pause what is on the bar", hl.dsp.exec_cmd(shell .. "media toggle || playerctl play-pause"), { locked = true })
bind(mainMod .. " + ALT + down", "Previous: Previous track", hl.dsp.exec_cmd(shell .. "media previous || playerctl previous"), { locked = true, repeating = true })
bind(mainMod .. " + ALT + left", "Back 5 s: Go back 5 seconds", hl.dsp.exec_cmd(shell .. "media seek -5 || playerctl position 5-"), { locked = true, repeating = true })
bind(mainMod .. " + ALT + up", "Next: Next track", hl.dsp.exec_cmd(shell .. "media next || playerctl next"), { locked = true, repeating = true })
bind(mainMod .. " + ALT + right", "Skip 5 s: Skip ahead 5 seconds", hl.dsp.exec_cmd(shell .. "media seek 5 || playerctl position 5+"), { locked = true, repeating = true })

-- Media Keys
bind(
	"XF86AudioRaiseVolume",
	"Louder: Turn the sound up",
	hl.dsp.exec_cmd(shell .. "volume up || wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+"),
	{ locked = true, repeating = true }
)
bind(
	"XF86AudioLowerVolume",
	"Quieter: Turn the sound down",
	hl.dsp.exec_cmd(shell .. "volume down || wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),
	{ locked = true, repeating = true }
)
bind("XF86AudioMute", "Mute: Mute the sound", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
bind("XF86AudioNext", "Next: Next track", hl.dsp.exec_cmd(shell .. "media next || playerctl next"), { locked = true })
bind("XF86AudioPrev", "Previous: Previous track", hl.dsp.exec_cmd(shell .. "media previous || playerctl previous"), { locked = true })
bind("XF86AudioPlay", "Play: Play or pause what is on the bar", hl.dsp.exec_cmd(shell .. "media toggle || playerctl play-pause"), { locked = true })

-- Brightness, keyboard light and microphone
local held = { locked = true, repeating = true }
bind("XF86MonBrightnessUp", "Brighter: Make the screen brighter", hl.dsp.exec_cmd(shell .. "brightness up || brightnessctl set 5%+"), held)
bind("XF86MonBrightnessDown", "Dimmer: Make the screen dimmer", hl.dsp.exec_cmd(shell .. "brightness down || brightnessctl -n set 5%-"), held)
bind("XF86KbdBrightnessUp", "Keys up: Make the keyboard light brighter", hl.dsp.exec_cmd(shell .. "keylight up || brightnessctl -d asus::kbd_backlight set 1+"), { locked = true })
bind("XF86KbdBrightnessDown", "Keys down: Make the keyboard light dimmer", hl.dsp.exec_cmd(shell .. "keylight down || brightnessctl -d asus::kbd_backlight set 1-"), { locked = true })
bind("XF86AudioMicMute", "Mic mute: Mute the microphone", hl.dsp.exec_cmd(shell .. "microphone mute || wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })

-- Screenshots: whole screens, one screen, or an area
local function screenshot(area)
	return hl.dsp.exec_cmd(
		area
			.. "file=\"$(xdg-user-dir PICTURES)/Screenshots/$(date +%s_grim.png)\"; grim ${area:+-g \"$area\"} \"$file\" && "
			.. shell
			.. "osd screenshot \"$file\""
	)
end
bind("Print", "All screens: Take a picture of every screen", screenshot(""))
bind("CTRL + Print", "One screen: Take a picture of one screen", screenshot("area=$(slurp -o) || exit; "))
bind("CTRL + SHIFT + Print", "Area: Take a picture of an area", screenshot("area=$(slurp) || exit; "))

-- Wallpaper Controls for wpaperctl, need to rewrite for skwd-wall-v2
-- hl.bind("CTRL + ALT + left", hl.dsp.exec_cmd("wpaperctl previous-wallpaper"))
-- hl.bind("CTRL + ALT + right", hl.dsp.exec_cmd("wpaperctl next-wallpaper"))

-- Switch between the CyberAcme shell and Waybar
bind("CTRL + ALT + W", "Swap bars: Switch between this shell and Waybar", hl.dsp.exec_cmd("~/.config/quickshell/cyberacme/bar.sh swap"))
bind(mainMod .. " + W", "Wallpaper: Choose a wallpaper", hl.dsp.exec_cmd("skwd-wall-v2"))

-- Shell pages
bind(mainMod .. " + slash", "Shortcuts: Show every shortcut", hl.dsp.exec_cmd(shell .. "shortcuts toggle"))
bind(mainMod .. " + R", "Launcher: Open apps, windows, files and commands", hl.dsp.exec_cmd(shell .. "launcher toggle"))
bind(mainMod .. " + V", "Clipboard: Show everything you have copied", hl.dsp.exec_cmd(shell .. "clipboard toggle"))
bind(mainMod .. " + C", "Calendar: Show your events and add new ones", hl.dsp.exec_cmd(shell .. "calendar toggle"))
bind(mainMod .. " + I", "Settings: Change how the shell looks and works", hl.dsp.exec_cmd(shell .. "settings toggle"))
bind(mainMod .. " + SHIFT + L", "Standby: Show the lock screen without locking", hl.dsp.exec_cmd(shell .. "standby toggle"))
-- Straight to the shell, which also hears when the keys are let go (Settings, Overview, "Go when you let go").
bind(mainMod .. " + Tab", "Overview: Show every workspace", hl.dsp.global("cyberacme:overview"))
-- 133 is the left Super key. By its name this is not heard while Tab is still down.
hl.bind(mainMod .. " + code:133", hl.dsp.global("cyberacme:overview-super"), { release = true, transparent = true, non_consuming = true, ignore_mods = true })

-- Logout Menu
bind("CTRL + ALT + Delete", "Power: Lock, sleep, log out, restart or shut down", hl.dsp.exec_cmd(shell .. "session toggle || wlogout"))

-- Move window between monitors
bind(mainMod .. " + X", "Monitor: Move the window to the next screen", hl.dsp.window.move({ monitor = "+1" }))
