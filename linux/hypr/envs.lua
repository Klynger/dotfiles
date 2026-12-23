---------------------------------
--- ENVIRONMENT VARIABLES     ---
---------------------------------

hl.env("XCURSOR_THEME", "Bibata-Modern-Ice")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

hl.env("ADW_DISABLE_PORTAL", "1")

-- Cedilla support (' + c = ç) for X11 and GTK3 apps. Wayland apps get it
-- from ibus and ~/.XCompose instead. See FIX_CEDILLA.md for details
hl.env("XCOMPOSEFILE", os.getenv("HOME") .. "/.XCompose")
hl.env("XMODIFIERS", "@im=none")
hl.env("GTK_IM_MODULE", "cedilla")
hl.env("QT_IM_MODULE", "cedilla")
