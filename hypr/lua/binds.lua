-- Super in the real session. Inside the preview window the surrounding
-- session swallows Super, so the same shortcuts sit on Alt there.
local mod = MERC_NESTED and "ALT" or "SUPER"
local sh = hl.dsp.exec_cmd

local term  = "foot -c " .. MERC_ROOT .. "/foot/foot.ini"
local shell = "qs -p " .. MERC_ROOT .. "/shell ipc call shell "
local lock  = "sh -c 'pidof hyprlock || hyprlock -c " .. MERC_ROOT .. "/lock/hyprlock.conf'"

-- Binds given a description show up in the shortcut list (Super + /).
local function bind(keys, description, action, opts)
    opts = opts or {}
    opts.description = description
    hl.bind(keys, action, opts)
end

-- Apps
bind(mod .. " + Return", "terminal", sh(term))
hl.bind(mod .. " + T", sh(term))
bind(mod .. " + F",      "browser", sh("firefox"))
bind(mod .. " + E",      "file manager", sh(term .. " yazi"))

-- Drop-down terminal: started on first use, toggled afterwards.
bind(mod .. " + grave", "drop-down terminal", function()
    for _, w in pairs(hl.get_windows() or {}) do
        if w.class == "scratch" then
            hl.dispatch(hl.dsp.workspace.toggle_special("scratch"))
            return
        end
    end
    hl.exec_cmd(term .. " --app-id=scratch")
end)

-- Shell: launcher and the bar's panels
bind(mod .. " + A",         "launcher", sh(shell .. "launcher apps"))
bind(mod .. " + SHIFT + Tab", "overview of all windows", sh(shell .. "overview"))
bind(mod .. " + V",         "clipboard history", sh(shell .. "launcher clipboard"))
bind(mod .. " + slash",     "this list of shortcuts", sh(shell .. "launcher keys"))
bind(mod .. " + SHIFT + W", "wi-fi", sh(shell .. "panel wifi"))
bind(mod .. " + SHIFT + B", "bluetooth", sh(shell .. "panel bluetooth"))
bind(mod .. " + SHIFT + G", "graphics card", sh(shell .. "panel gpu"))
bind(mod .. " + Z",         "sound", sh(shell .. "panel audio"))
bind(mod .. " + M",         "music and video controls", sh(shell .. "panel media"))
bind(mod .. " + N",         "notifications", sh(shell .. "panel notifications"))
bind(mod .. " + SHIFT + N", "do not disturb on/off", sh(shell .. "dnd"))
bind("CTRL + ALT + Delete", "power menu", sh(shell .. "panel power"))
bind(mod .. " + P",         "screens and projectors", sh(shell .. "panel display"))
-- Plain shell on purpose: this must work even if the bar is not running,
-- e.g. to get the laptop screen back.
bind(mod .. " + SHIFT + P", "reset screens to default",
    sh("sh -c 'rm -f \"${XDG_STATE_HOME:-$HOME/.local/state}/merc/displays.lua\"; hyprctl reload'"))

-- Windows
bind(mod .. " + SHIFT + Q", "close window", hl.dsp.window.close())
bind(mod .. " + SHIFT + F", "fullscreen", hl.dsp.window.fullscreen())
bind(mod .. " + W",         "float / tile window", hl.dsp.window.float({ action = "toggle" }))
bind(mod .. " + J",         "flip split direction", hl.dsp.layout("togglesplit"))

bind(mod .. " + left",  "focus window (arrow keys)", hl.dsp.focus({ direction = "left" }))
hl.bind(mod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mod .. " + down",  hl.dsp.focus({ direction = "down" }))

bind(mod .. " + SHIFT + left",  "move window (arrow keys)", hl.dsp.window.move({ direction = "left" }))
hl.bind(mod .. " + SHIFT + right", hl.dsp.window.move({ direction = "right" }))
hl.bind(mod .. " + SHIFT + up",    hl.dsp.window.move({ direction = "up" }))
hl.bind(mod .. " + SHIFT + down",  hl.dsp.window.move({ direction = "down" }))

-- Resize on Super+Ctrl, so plain Alt+arrows reach the applications
-- (browser back/forward, word movement in terminals).
local step = 30
bind(mod .. " + CTRL + left", "resize window (arrow keys)", hl.dsp.window.resize({ x = -step, y = 0, relative = true }), { repeating = true })
hl.bind(mod .. " + CTRL + right", hl.dsp.window.resize({ x =  step, y = 0, relative = true }), { repeating = true })
hl.bind(mod .. " + CTRL + up",    hl.dsp.window.resize({ x = 0, y = -step, relative = true }), { repeating = true })
hl.bind(mod .. " + CTRL + down",  hl.dsp.window.resize({ x = 0, y =  step, relative = true }), { repeating = true })

hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Workspaces
for i = 1, 10 do
    local key = i % 10
    if i == 1 then
        bind(mod .. " + 1", "go to workspace (1-0)", hl.dsp.focus({ workspace = 1 }))
        bind(mod .. " + SHIFT + 1", "send window to workspace (1-0)", hl.dsp.window.move({ workspace = 1 }))
    else
        hl.bind(mod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
        hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
    end
end
bind(mod .. " + Space", "first empty workspace", hl.dsp.focus({ workspace = "empty" }))
bind(mod .. " + S",     "hidden workspace", hl.dsp.workspace.toggle_special("magic"))
hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Screenshot of a region, straight to the clipboard.
bind(mod .. " + SHIFT + S", "screenshot a region", sh([[sh -c 'grim -g "$(slurp)" - | wl-copy']]))

-- Session
bind(mod .. " + L", "lock", sh(lock))
-- Three keys held on purpose; no accidental logouts.
bind(mod .. " + CTRL + SHIFT + M", "log out", hl.dsp.exit())

-- Volume, brightness, media. The bar shows the level by itself when the
-- volume changes; brightness has no change signal, so the key tells it.
local locked = { locked = true }
local held   = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume", sh("wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+"), held)
hl.bind("XF86AudioLowerVolume", sh("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), held)
hl.bind("XF86AudioMute",        sh("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), locked)
hl.bind("XF86AudioMicMute",     sh("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), locked)
hl.bind("XF86MonBrightnessUp",   sh("sh -c 'brightnessctl -q set 5%+; " .. shell .. "brightness'"), held)
hl.bind("XF86MonBrightnessDown", sh("sh -c 'brightnessctl -q set 5%-; " .. shell .. "brightness'"), held)
hl.bind("XF86AudioPlay",  sh("playerctl play-pause"), locked)
hl.bind("XF86AudioPause", sh("playerctl play-pause"), locked)
hl.bind("XF86AudioNext",  sh("playerctl next"), locked)
hl.bind("XF86AudioPrev",  sh("playerctl previous"), locked)

-- Lid: logind is set to ignore it, so the compositor locks and blanks the
-- laptop panel itself. On reopen the lock is re-run in case it died while
-- the outputs were changing.
hl.bind("switch:on:Lid Switch",  sh(lock), locked)
hl.bind("switch:on:Lid Switch",  hl.dsp.dpms({ action = "off", monitor = "eDP-1" }), locked)
hl.bind("switch:off:Lid Switch", hl.dsp.dpms({ action = "on",  monitor = "eDP-1" }), locked)
hl.bind("switch:off:Lid Switch", sh("sh -c 'sleep 2; pidof hyprlock || hyprlock -c " .. MERC_ROOT .. "/lock/hyprlock.conf'"), locked)
