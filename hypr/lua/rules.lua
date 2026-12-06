hl.window_rule({
    name = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

-- Empty XWayland helper windows must not steal focus during drags.
hl.window_rule({
    name = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

hl.window_rule({
    name = "share-picker",
    match = { class = "hyprland-share-picker" },
    float = true, center = true, pin = true,
})

hl.window_rule({
    name = "file-dialogs",
    match = { title = "^(Open File|Open Folder|Save As|Save File|Library)$" },
    float = true, size = "900 600", center = true,
})

hl.window_rule({
    name = "portal-gtk",
    match = { class = "xdg-desktop-portal-gtk" },
    float = true, size = "900 600", center = true,
})

-- A YouTube video popped out of Firefox stays on top in a corner of every
-- workspace.
hl.window_rule({
    name = "picture-in-picture",
    match = { title = "^Picture-in-Picture$" },
    float = true, pin = true,
    size = "480 270",
    move = "(monitor_w-500) (monitor_h-290)",
})

-- The drop-down terminal (Super+grave) lives on its own special workspace.
hl.window_rule({
    name = "scratch-terminal",
    match = { class = "^scratch$" },
    float = true, size = "1100 640", center = true,
    workspace = "special:scratch",
})
