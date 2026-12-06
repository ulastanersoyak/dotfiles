hl.on("hyprland.start", function()
    hl.exec_cmd("swaybg -i " .. MERC_ROOT .. "/wallpaper/merc.png -m fill")
    -- Bar, panels, launcher, notifications.
    -- threaded: animations follow the monitor's refresh rate instead of a
    -- fixed 60 Hz timer (the NVIDIA driver otherwise makes Qt pick "basic").
    hl.exec_cmd("env QSG_RENDER_LOOP=threaded qs -p " .. MERC_ROOT .. "/shell")

    if MERC_NESTED then
        -- Preview window only. Everything below talks to the real session
        -- (D-Bus environment, clipboard, removable drives, idle locking) and
        -- must not be started a second time from inside it.
        hl.exec_cmd("foot -c " .. MERC_ROOT .. "/foot/foot.ini")
        return
    end

    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE")
    hl.exec_cmd("systemctl --user start hyprland-session.target")
    -- Password prompts for GUI apps. KDE's agent is already installed.
    hl.exec_cmd("/usr/libexec/kf6/polkit-kde-authentication-agent-1")
    -- Dim, lock and blank the screen when idle.
    hl.exec_cmd("hypridle -c " .. MERC_ROOT .. "/lock/hypridle.conf")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    hl.exec_cmd("udiskie --no-notify --no-tray")
end)
