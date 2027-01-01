-- split_workspaces.lua
-- Native per-monitor workspaces using only the hl.* API
-- Monitor 0 (eDP-1)   → workspaces  1-10
-- Monitor 1 (HDMI-A-1) → workspaces 11-20
-- Same SUPER+1..0 keybinds work independently on each monitor
-- Credit: https://forum.hypr.land/t/per-monitor-workspaces-in-lua/1579

local workspaces_per_monitor = 10
local wrap_around = true

-- Assign 10 workspace rules to a monitor, binding each workspace to that monitor
local function create_workspaces(monitor)
	for i = 1, workspaces_per_monitor do
		hl.workspace_rule({
			workspace = tostring(monitor.id * workspaces_per_monitor + i),
			monitor = monitor.name,
			persistent = true,
			default = (i == 1),
		})
	end
end

-- Create workspaces for all currently connected monitors at startup
for _, monitor in ipairs(hl.get_monitors()) do
	create_workspaces(monitor)
end

-- Automatically create workspaces when a new monitor is connected
hl.on("monitor.added", create_workspaces)

-- ── a monitor goes, or comes back ────────────────────────────────────────────
-- Its windows move to the same place on a screen that is left: 11 becomes 1, 12 becomes 2. Plugged in
-- again, each goes back, unless you moved it in the meantime. The shell's settings can turn this off.

local moved = {} -- by window: the workspace it came from, and where it was put

local function wanted()
	local file = io.open(os.getenv("HOME") .. "/.local/state/cyberacme/settings.json")
	if not file then
		return true
	end
	local text = file:read("a")
	file:close()
	return not text:find('"fold"%s*:%s*false')
end

local function send(window, id)
	hl.dispatch(hl.dsp.window.move({ workspace = tostring(id), follow = false, window = "address:" .. window.address }))
end

local function settle()
	local here, keep = {}, {}
	for _, monitor in ipairs(hl.get_monitors()) do
		here[monitor.id] = true
	end
	local function owner(id)
		return math.floor((id - 1) / workspaces_per_monitor)
	end
	local fold = wanted()
	for _, window in ipairs(hl.get_windows()) do
		local place, was = window.workspace, moved[window.address]
		if place and not place.special and place.id > 0 then
			if was and was.to == place.id and here[owner(was.from)] then
				send(window, was.from)
			elseif fold and place.monitor and not here[owner(place.id)] then
				local to = place.monitor.id * workspaces_per_monitor + (place.id - 1) % workspaces_per_monitor + 1
				keep[window.address] = { from = place.id, to = to }
				send(window, to)
			elseif was and was.to == place.id then
				keep[window.address] = was
			end
		end
	end
	moved = keep
	-- The number keys do not reach a workspace whose screen is gone, so do not stay on one.
	for _, monitor in ipairs(hl.get_monitors()) do
		local place = monitor.active_workspace
		if fold and place and place.id > 0 and not here[owner(place.id)] then
			hl.dispatch(hl.dsp.focus({ workspace = tostring(monitor.id * workspaces_per_monitor + (place.id - 1) % workspaces_per_monitor + 1) }))
		end
	end
end

-- Hyprland moves the workspaces first. Several changes at once count as one.
local changes = 0
local function soon()
	changes = changes + 1
	local mine = changes
	hl.timer(function()
		if mine == changes then
			settle()
		end
	end, { timeout = 500, type = "oneshot" })
end
hl.on("monitor.removed", soon)
hl.on("monitor.added", soon)

-- ── switching ────────────────────────────────────────────────────────────────
-- The CyberAcme shell takes a still of the old workspace, then switches (services/Switching.qml).
-- Without the shell, or if it does not answer in time, this switches by itself.

local pending = nil

hl.on("workspace.active", function()
	pending = nil
end)

local function switch_to(id)
	if #hl.get_layers({ namespace = "cyberacme:reserve" }) == 0 then
		hl.dispatch(hl.dsp.focus({ workspace = tostring(id) }))
		return
	end
	pending = id
	hl.dispatch(hl.dsp.event("cyberacme:workspace " .. id))
	hl.timer(function()
		if pending == id then
			pending = nil
			hl.dispatch(hl.dsp.focus({ workspace = tostring(id) }))
		end
	end, { timeout = 260, type = "oneshot" })
end

-- ── helpers ──────────────────────────────────────────────────────────────────

local function get_active_monitor_id()
	local monitor = hl.get_active_monitor()
	return monitor and monitor.id or 0
end

local function get_relative_workspace_index(forwards)
	local current_workspace = hl.get_active_workspace()
	if not current_workspace then
		return nil
	end
	-- Counts from the one it is already on its way to.
	local index = (pending or current_workspace.id) % workspaces_per_monitor
	if index == 0 then
		index = workspaces_per_monitor
	end
	if forwards then
		index = index + 1
		if index > workspaces_per_monitor then
			if wrap_around then
				index = 1
			else
				return nil
			end
		end
	else
		index = index - 1
		if index < 1 then
			if wrap_around then
				index = workspaces_per_monitor
			else
				return nil
			end
		end
	end
	return index
end

-- ── dispatch helpers ─────────────────────────────────────────────────────────

local function activate_workspace(number)
	return function()
		local id = get_active_monitor_id() * workspaces_per_monitor + number
		switch_to(id)
	end
end

local function move_to_workspace(number)
	return function()
		local id = get_active_monitor_id() * workspaces_per_monitor + number
		hl.dispatch(hl.dsp.window.move({ workspace = tostring(id), follow = true }))
	end
end

local function move_to_workspace_silent(number)
	return function()
		local id = get_active_monitor_id() * workspaces_per_monitor + number
		hl.dispatch(hl.dsp.window.move({ workspace = tostring(id), follow = false }))
	end
end

local function activate_workspace_relative(forwards)
	return function()
		local index = get_relative_workspace_index(forwards)
		if not index then
			return
		end
		local id = get_active_monitor_id() * workspaces_per_monitor + index
		switch_to(id)
	end
end

local function move_to_workspace_relative(forwards)
	return function()
		local index = get_relative_workspace_index(forwards)
		if not index then
			return
		end
		local id = get_active_monitor_id() * workspaces_per_monitor + index
		hl.dispatch(hl.dsp.window.move({ workspace = tostring(id), follow = true }))
	end
end

-- ── keybinds ─────────────────────────────────────────────────────────────────

for i = 1, workspaces_per_monitor do
	local key = tostring(i % 10) -- workspace 10 → key "0"
	hl.bind("SUPER + " .. key, activate_workspace(i), { description = "Go to " .. i .. ": Go to workspace " .. i })
	hl.bind("SUPER + SHIFT + " .. key, move_to_workspace_silent(i), { description = "Send to " .. i .. ": Send the window to workspace " .. i })
end

-- Scroll through workspaces on the focused monitor
hl.bind("SUPER + mouse_down", activate_workspace_relative(false), { description = "Previous: Go to the previous workspace" })
hl.bind("SUPER + mouse_up", activate_workspace_relative(true), { description = "Next: Go to the next workspace" })

-- Arrow key relative switching
hl.bind("SUPER + CTRL + right", activate_workspace_relative(true), { description = "Workspace: Go to the next workspace" })
hl.bind("SUPER + CTRL + left", activate_workspace_relative(false), { description = "Workspace: Go to the previous workspace" })
-- hl.bind("SUPER + ALT + right",  move_to_workspace_relative(true))
-- hl.bind("SUPER + ALT + left",   move_to_workspace_relative(false))
