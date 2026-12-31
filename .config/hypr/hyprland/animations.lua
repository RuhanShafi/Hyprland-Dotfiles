-- Animation Configuration
-- Based on your FLUID Dusky configuration

hl.config({
	animations = {
		enabled = true,
	},
})

-- Define bezier curves
hl.curve("overshot", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.1 } } })
hl.curve("fluid", { type = "bezier", points = { { 0.25, 1 }, { 0, 1 } } })
hl.curve("snap", { type = "bezier", points = { { 0.5, 0.9 }, { 0.1, 1.05 } } })
hl.curve("menu_decel", { type = "bezier", points = { { 0.1, 1 }, { 0, 1 } } })
hl.curve("liner", { type = "bezier", points = { { 1, 1 }, { 1, 1 } } })

-- Apply animations (enabled field is required)
hl.animation({ leaf = "windowsIn", enabled = true, speed = 7, bezier = "overshot", style = "popin 80%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 5, bezier = "snap", style = "popin 80%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 7, bezier = "overshot", style = "slide" })

hl.animation({ leaf = "border", enabled = true, speed = 2, bezier = "liner" })
hl.animation({ leaf = "borderangle", enabled = true, speed = 40, bezier = "liner", loop = true })

hl.animation({ leaf = "fade", enabled = true, speed = 5, bezier = "fluid" })

hl.animation({ leaf = "layersIn", enabled = true, speed = 6, bezier = "overshot", style = "popin 70%" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 0.5, bezier = "menu_decel", style = "slide" })

hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 5, bezier = "menu_decel" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 4, bezier = "menu_decel" })

-- The CyberAcme shell animates switching. Fading keeps windows from sliding under the bars.
hl.animation({ leaf = "workspaces", enabled = true, speed = 1, bezier = "fluid", style = "fade" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3, bezier = "fluid", style = "fade" })
