-- Animation Configuration: quick and direct, with no bounce.
-- The CyberAcme shell adds the blocks when a window opens or closes (blocks.lua) and when you switch
-- workspace (split_workspaces.lua). Without the shell, these still work by themselves.

hl.config({
	animations = {
		enabled = true,
	},
})

-- Define bezier curves
hl.curve("direct", { type = "bezier", points = { { 0.2, 1 }, { 0.3, 1 } } })
hl.curve("hold", { type = "bezier", points = { { 0.9, 0 }, { 0.9, 0.4 } } }) -- waits for the blocks, then appears
hl.curve("liner", { type = "bezier", points = { { 1, 1 }, { 1, 1 } } })

-- Apply animations (enabled field is required). Windows open and close vertically, like the rest.
hl.animation({ leaf = "windowsIn", enabled = true, speed = 2, bezier = "direct", style = "gnomed" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.5, bezier = "direct", style = "gnomed" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 2.5, bezier = "direct", style = "slide" })

hl.animation({ leaf = "border", enabled = true, speed = 1, bezier = "liner" })
hl.animation({ leaf = "borderangle", enabled = false }) -- would redraw all the time

hl.animation({ leaf = "fade", enabled = true, speed = 1.5, bezier = "direct" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.2, bezier = "hold" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1, bezier = "direct" })

hl.animation({ leaf = "layersIn", enabled = true, speed = 2, bezier = "direct", style = "fade" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 1, bezier = "direct", style = "fade" })

hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 2, bezier = "direct" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1, bezier = "direct" })

-- The CyberAcme shell animates switching. Fading keeps windows from sliding under the bars.
hl.animation({ leaf = "workspaces", enabled = true, speed = 1, bezier = "direct", style = "fade" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 2, bezier = "direct", style = "fade" })
