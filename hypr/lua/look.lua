local c = require("lua.colors")

-- The NVIDIA driver stalls on hardware cursor planes; draw the cursor in
-- software when its module is loaded.
local nvidia = (function()
    local f = io.open("/proc/modules", "r")
    if not f then return false end
    for line in f:lines() do
        if line:match("^nvidia_drm") then f:close(); return true end
    end
    f:close()
    return false
end)()

hl.config({
    general = {
        gaps_in  = 4,
        gaps_out = 10,
        border_size = 1,
        col = {
            active_border   = c.rgba("bright"),
            inactive_border = c.rgba("subtle"),
        },
        resize_on_border = true,
        allow_tearing = true,   -- only for windows marked `immediate` (games)
        layout = "dwindle",
    },
    decoration = {
        -- Near-square, flat and opaque: the wallpaper is rough brushwork,
        -- and soft glassy windows would fight it.
        rounding = 2,
        active_opacity   = 1.0,
        inactive_opacity = 1.0,
        shadow = { enabled = false },
        blur   = { enabled = false },
    },
    animations = { enabled = true },
    dwindle = { preserve_split = true },
    misc = {
        force_default_wallpaper  = 0,
        disable_splash_rendering = true,
        disable_hyprland_logo    = true,
        background_color = "rgb(" .. c.bg .. ")",
        vrr = 1,
        -- A lock screen that crashed (e.g. on a monitor change) can be
        -- replaced by a fresh one instead of leaving a dead locked session.
        allow_session_lock_restore = true,
    },
    xwayland = { force_zero_scaling = true },
    cursor = {
        sync_gsettings_theme = true,
        no_hardware_cursors  = nvidia and true or 2,
    },
})

-- Short and quiet: things arrive, they do not perform.
hl.curve("settle", { type = "bezier", points = { { 0.2, 0.9 }, { 0.1, 1.0 } } })

hl.animation({ leaf = "windows",    enabled = true, speed = 3, bezier = "settle", style = "popin 92%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2, bezier = "settle", style = "popin 92%" })
hl.animation({ leaf = "layers",     enabled = true, speed = 2, bezier = "settle", style = "fade" })
hl.animation({ leaf = "fade",       enabled = true, speed = 3, bezier = "settle" })
hl.animation({ leaf = "border",     enabled = true, speed = 4, bezier = "settle" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "settle", style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3, bezier = "settle", style = "fade" })
