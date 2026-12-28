-----------------------
--- WINDOW RULES    ---
-----------------------

-- With a single tiled window the 2px border makes the screen edge a dead
-- strip (e.g. a browser scrollbar can't be hit by flicking the cursor to the
-- edge), so drop border and rounding when one window is tiled
hl.workspace_rule({
    workspace = "w[tv1]",
    border_size = 0,
    no_rounding = true,
})

-- Global rules
hl.window_rule({
    name = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})

hl.window_rule({
    name = "fix-xwayland-drags",
    match = {
        class = "^$",
        title = "^$",
        xwayland = true,
        float = true,
        fullscreen = false,
        pin = false,
    },

    no_focus = true,
})

hl.window_rule({
    name = "move-hyprland-run",
    match = { class = "hyprland-run" },

    move = { 20, "monitor_h-120" },
    float = true,
})

-- Web apps — workspace 3 (Social)
hl.window_rule({
    name = "force-tile-whatsapp",
    match = { title = ".*[Ww]hats[Aa]pp.*" },

    tile = true,
    workspace = "3",
})

hl.window_rule({
    name = "force-tile-discord",
    match = { class = "^(discord)$" },

    tile = true,
    workspace = "3",
})

hl.window_rule({
    name = "pavucontrol",
    match = { class = "^(org\\.pulseaudio\\.pavucontrol|pavucontrol)$" },

    workspace = "3",
})

hl.window_rule({
    name = "gnome-calculator",
    match = { class = "^(org\\.gnome\\.Calculator)$" },

    float = true,
})

-- The shell's own calendar window
hl.window_rule({
    name = "float-shell-calendar",
    match = { class = "^(org\\.quickshell)$", title = "^(Calendar)$" },

    float = true,
})

-- yazi as the file manager (SUPER+E and the Files launcher entry), in its
-- own floating terminal
hl.window_rule({
    name = "float-files",
    match = { class = "^(com\\.klynger\\.yazi)$" },

    float = true,
    size = { 1500, 880 },
})

-- The keybindings cheatsheet (show-keybindings), in its own floating terminal
hl.window_rule({
    name = "float-keys",
    match = { class = "^(com\\.klynger\\.keys)$" },

    float = true,
    size = { 1000, 700 },
})

-- Workspace 4 (Media/Entertainment)
hl.window_rule({
    name = "force-tile-youtube-music",
    match = {
        class = "^(Google-chrome)$",
        title = ".*music\\.youtube\\.com.*",
    },

    tile = true,
    workspace = "4",
})

hl.window_rule({
    name = "steam",
    match = { class = "^(steam)$" },

    tile = false,
    workspace = "4",
})

-- Workspace 5 (Games)
hl.window_rule({
    name = "counter-strike-window",
    match = { class = "cs2" },

    workspace = "5",
})

hl.window_rule({
    name = "age-of-empires-window",
    match = { title = ".*Age of Empires III.*" },

    workspace = "5",
})

hl.window_rule({
    name = "dota-2-window",
    match = { class = "dota2" },

    workspace = "5",
})

-- Workspace 6 (Recording)
hl.window_rule({
    name = "obs",
    match = { class = "^(com\\.obsproject\\.Studio)$" },

    workspace = "6",
})

hl.window_rule({
    name = "claude",
    match = {
        class = "^(Google-chrome)$",
        title = ".*claude.*",
    },

    tile = true,
    workspace = "3",
})

-----------------------
--- LAYER RULES     ---
-----------------------

-- The glass skin: Hyprland blurs what is behind the shell's translucent
-- surfaces; ignore_alpha keeps fully transparent window regions unblurred
hl.layer_rule({
    name = "quickshell",
    match = { namespace = "quickshell" },
    blur = true,
    ignore_alpha = 0.28,
})
