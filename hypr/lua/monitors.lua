-- Screens.
--
-- Defaults: the laptop panel, the desk monitor on HDMI to its left, and
-- anything else (a projector, a meeting-room screen) extended to the right
-- at its preferred resolution.
--
-- A different arrangement chosen in the bar's display panel is saved to
-- ~/.local/state/merc/displays.lua and applied below, so it survives config
-- reloads. Super+Shift+P deletes that file and returns to these defaults.
--
-- No per-monitor vrr field: it would override misc.vrr in look.lua.

local laptop = MERC_NESTED and "WAYLAND-1" or "eDP-1"

local function first_line(path)
    local f = io.open(path, "r")
    if not f then return nil end
    local v = f:read("*l")
    f:close()
    return v
end

-- 165 Hz when plugged in, 60 Hz on battery. The bar reloads this config
-- when the charger is plugged or unplugged (shell/PowerPolicy.qml).
local on_ac = first_line("/sys/class/power_supply/AC/online") ~= "0"

-- Is this output plugged in AND driven by a card the session opened?
-- A saved "this screen only" must never switch the laptop panel off for a
-- screen that is not there, or that sits on the sleeping NVIDIA card.
local function usable(name)
    if MERC_NESTED then
        -- The preview has no real connectors; ask the compositor instead.
        local ok, list = pcall(function() return hl.get_monitors() end)
        if ok and type(list) == "table" then
            for _, m in pairs(list) do
                if m.name == name then return true end
            end
        end
        return false
    end
    for card = 0, 3 do
        local base = "/sys/class/drm/card" .. card .. "-" .. name
        if first_line(base .. "/status") == "connected" then
            local nvidia = first_line(base .. "/device/device/vendor") == "0x10de"
            return not nvidia or MERC_HYBRID == true
        end
    end
    return false
end

local saved = {}
do
    local state = (os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/merc/displays.lua"
    local chunk = loadfile(state)
    if chunk then
        local ok, value = pcall(chunk)
        if ok and type(value) == "table" then saved = value end
    end
end

if not MERC_NESTED then
    hl.monitor({ output = laptop, mode = "1920x1200@" .. (on_ac and 165 or 60), position = "0x0", scale = 1.0 })
end
if saved["HDMI-A-3"] == nil then
    hl.monitor({ output = "HDMI-A-3", mode = "1920x1080@144", position = "-1920x0", scale = 1.0 })
end
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1.0 })

for name, layout in pairs(saved) do
    if name ~= laptop and usable(name) then
        if layout == "right" then
            hl.monitor({ output = name, mode = "preferred", position = "auto-right", scale = 1.0 })
        elseif layout == "left" then
            hl.monitor({ output = name, mode = "preferred", position = "auto-left", scale = 1.0 })
        elseif layout == "mirror" then
            hl.monitor({ output = name, mode = "preferred", position = "auto", scale = 1.0, mirror = laptop })
        elseif layout == "only" then
            hl.monitor({ output = name, mode = "preferred", position = "0x0", scale = 1.0 })
            hl.monitor({ output = laptop, disabled = true })
        elseif layout == "off" then
            hl.monitor({ output = name, disabled = true })
        end
    end
end
