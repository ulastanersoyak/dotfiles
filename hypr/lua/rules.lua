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

-- The terminal is see-through, and a shadow is painted behind the whole
-- window, so it would fill the terminal with the shadow's colour.
hl.window_rule({
    name = "see-through-terminal",
    match = { class = "^(foot|footclient|shot)$" },
    no_shadow = true,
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

-- Games: anything started by Steam, or that says it is a game. No
-- animation, blur or rounded corners to pay for, no screen lock in the
-- middle of a cutscene, and frames go straight to the screen when fullscreen.
for name, match in pairs({
    ["games-steam"] = { class = "^(steam_app_.*|gamescope)$" },
    ["games-content"] = { content = "game" },
}) do
    hl.window_rule({
        name = name,
        match = match,
        no_anim = true, no_blur = true, no_shadow = true,
        idle_inhibit = "focus",
        immediate = true,
    })
end

-- Any fullscreen window (a film, a game without the hints above) keeps the
-- screen awake while it is showing.
hl.window_rule({
    name = "fullscreen-stays-awake",
    match = { fullscreen = true },
    idle_inhibit = "fullscreen",
})
