-- Environment Variables

-- Cursor
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- Qt/GTK Theming: the CyberAcme shell writes the colours (scripts/apps.py), and KDE's plugin gives them to Qt apps.
-- GTK_THEME and QT_STYLE_OVERRIDE would win over that, so they stay unset.
hl.env("QT_QPA_PLATFORMTHEME", "kde")

-- File associations
hl.env("XDG_MENU_PREFIX", "arch-")

-- Additional environment variables
-- hl.env("EDITOR", "nvim")
-- hl.env("VISUAL", "nvim")
