-- Tells the CyberAcme shell where a window opens or closes, and it draws the blocks there
-- (services/Blocks.qml). Nothing happens if the shell is not running.

local function tell(what)
	return function(window)
		local at, size, place = window.at, window.size, window.workspace
		-- Not for menus and other small things, full screen, or what you cannot see.
		if window.class == "" or not at or not size or size.x < 240 or size.y < 140 then
			return
		end
		if not window.monitor or not place or not (place.visible or place.special) or (window.fullscreen or 0) > 1 then
			return
		end
		if #hl.get_layers({ namespace = "cyberacme:reserve" }) == 0 then
			return
		end
		hl.dispatch(hl.dsp.event(string.format("cyberacme:window %s %d %d %d %d %s", what, at.x, at.y, size.x, size.y, window.monitor.name)))
	end
end

hl.on("window.open", tell("open"))
hl.on("window.close", tell("close"))
