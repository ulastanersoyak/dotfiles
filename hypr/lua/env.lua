-- 24-hour clocks while the interface language stays English.
hl.env("LC_TIME", "en_GB.UTF-8")

hl.env("XCURSOR_THEME", "Bibata-Modern-Classic")
hl.env("HYPRCURSOR_THEME", "Bibata-Modern-Classic")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- Wrappers that start zathura, btop and fastfetch with this setup's colours
-- come first on PATH, so the launcher and "open with" use them too.
hl.env("PATH", MERC_ROOT .. "/apps/bin:" .. (os.getenv("PATH") or "/usr/local/bin:/usr/bin"))
-- Neovim for everything that opens a text editor: yazi, git, sudoedit.
-- Fedora sets nano by default.
hl.env("EDITOR", "nvim")
hl.env("VISUAL", "nvim")
-- yazi (the file manager on Super+E) reads its theme from here.
hl.env("YAZI_CONFIG_HOME", MERC_ROOT .. "/apps/yazi")

-- Qt and KDE applications take their colours and widget style from the KDE
-- settings (see `merc apps`). Without this they fall back to a bare default.
hl.env("QT_QPA_PLATFORMTHEME", "kde")

-- Which GPUs the compositor opens.
--
-- Intel only by default, so the NVIDIA card stays asleep. NVIDIA is added
-- when the chosen mode is "nvidia" AND the laptop is on AC at login, or
-- once when the display panel asked for HDMI; the HDMI port is wired to
-- the NVIDIA card and needs it.
--
-- The mode is picked in the bar (gpu panel) or with `gpumode` in a
-- terminal; both write ~/.local/state/merc/gpu-mode. A compositor can only
-- choose its GPUs when it starts, hence "from next login".
--
-- The paths are symlinks because /dev/dri/by-path names contain ':', which
-- is the list separator of AQ_DRM_DEVICES. `merc build` makes them for the
-- cards of this machine and lists what it found in hypr/gpu/cards; on a
-- machine without a built-in card the compositor is left to choose.
local cards = ""
do
    local f = io.open(MERC_ROOT .. "/hypr/gpu/cards", "r")
    if f then cards = f:read("*l") or ""; f:close() end
end
local has_nvidia = cards:find("nvidia", 1, true) ~= nil

if not MERC_NESTED and cards:find("intel", 1, true) then
    local home = os.getenv("HOME")
    local gpu = MERC_ROOT .. "/hypr/gpu/"

    local function first_line(path)
        local f = io.open(path, "r")
        if not f then return nil end
        local v = f:read("*l")
        f:close()
        return v
    end

    local function exists(path)
        local f = io.open(path, "r")
        if f then f:close() end
        return f ~= nil
    end

    local state = (os.getenv("XDG_STATE_HOME") or (home .. "/.local/state")) .. "/merc/gpu-mode"
    local mode = first_line(state)
    if mode ~= "intel" and mode ~= "nvidia" then
        -- No choice made in this setup yet: follow the existing setup's flag.
        mode = exists(home .. "/.config/hypr/nvidia-mode") and "nvidia" or "intel"
    end

    local on_ac = first_line("/sys/class/power_supply/AC/online") ~= "0"

    -- "HDMI at the next login", asked for in the display panel: a one-time
    -- pass to use NVIDIA even on battery, for a projector in a room with
    -- no socket. The request is used up by the login that honours it.
    local once = (os.getenv("XDG_STATE_HOME") or (home .. "/.local/state")) .. "/merc/gpu-once"

    -- This file is read again on every config reload, but the cards were
    -- chosen when the session started; MERC_GPUS set back then is the truth.
    local decided = os.getenv("MERC_GPUS")
    local hybrid
    if decided == "hybrid" or decided == "intel" then
        hybrid = decided == "hybrid"
    else
        hybrid = has_nvidia and ((mode == "nvidia" and on_ac) or exists(once))
        os.remove(once)
    end

    if hybrid then
        hl.env("AQ_DRM_DEVICES", gpu .. "intel:" .. gpu .. "nvidia")
        hl.env("MERC_GPUS", "hybrid")   -- read by the bar
        MERC_HYBRID = true              -- read by monitors.lua
    else
        hl.env("AQ_DRM_DEVICES", gpu .. "intel")
        hl.env("MERC_GPUS", "intel")
    end
end
