-- Entry point. Started with:  Hyprland --config <repo>/hypr/hyprland.lua
-- Nothing here reads or writes ~/.config/hypr, so the old setup stays intact.

-- The repository: from the environment (bin/merc-session sets it), else
-- worked out from where this file is.
local function here()
    local info = debug.getinfo(1, "S")
    local src = info and info.source or ""
    return src:gsub("^[@=]", ""):match("^(/.*)/hypr/[^/]*$")
end
MERC_ROOT = os.getenv("MERC_ROOT") or here()
-- True inside the `bin/merc test` window: session-wide side effects are skipped.
MERC_NESTED = os.getenv("MERC_NESTED") == "1"

package.path = MERC_ROOT .. "/hypr/?.lua;" .. package.path

require("lua.env")
require("lua.monitors")
require("lua.look")
require("lua.input")
require("lua.rules")
require("lua.binds")
require("lua.autostart")
