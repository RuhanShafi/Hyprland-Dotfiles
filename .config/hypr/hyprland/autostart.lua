-- Autostart Configuration
-- Programs to launch on Hyprland start

-- Starts hypridle or hyprsunset with the times from the shell's settings, or with their own files if
-- none were changed there.
local function timed(kind, program)
	local script = "~/.config/quickshell/cyberacme/scripts/timers.py"
	-- `test`, as Hyprland takes a [ at the start for window rules and drops it.
	hl.exec_cmd("test -x " .. script .. " && command -v python3 >/dev/null && exec " .. script .. " start " .. kind .. " ~/.local/state/cyberacme; exec " .. program)
end

hl.on("hyprland.start", function()
	-- Load plugins
	hl.exec_cmd("hyprpm reload -n")

	-- Status bar
	hl.exec_cmd("~/.config/quickshell/cyberacme/bar.sh start") -- falls back to Waybar if it cannot run

	-- Network manager applet
	hl.exec_cmd("nm-applet --indicator")

	-- Bluetooth applet
	hl.exec_cmd("blueman-applet")

	-- Wallpaper daemon
	hl.exec_cmd("skwd-wall-v2")

	-- Idle daemon
	timed("idle", "hypridle")

	-- Hyprlock slideshow
	hl.exec_cmd("~/dotfiles/.config/hypr/hyprlock/slideshow.sh &")

	-- KDE integrations
	hl.exec_cmd("/usr/lib/pam_kwallet_init")
	hl.exec_cmd("kwalletd6")
	hl.exec_cmd("/usr/bin/gnome-keyring-daemon --start --components=pkcs11,secrets,ssh,gpg")

	-- Blue light filter
	timed("night", "hyprsunset")

	hl.exec_cmd("firefox", { workspace = "1" })
	hl.exec_cmd("spotify-launcher ", { workspace = "10" })
end)
