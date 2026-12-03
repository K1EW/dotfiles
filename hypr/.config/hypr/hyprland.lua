local mainMod = "SUPER"
local terminal = "kitty"

-------------------------------
---- INPUT METHOD (fcitx5) ----
-------------------------------
-- Set IM env vars at the compositor level so apps launched by Hyprland
-- (exec-once, rofi, keybinds) get them, not just terminal-launched apps.
-- Following https://fcitx-im.org/wiki/Using_Fcitx_5_on_Wayland
--   XMODIFIERS      : X11/XWayland apps (XIM)
--   QT_IM_MODULE    : Qt5 needs fcitx; Hyprland has no text-input-v2
--   QT_IM_MODULES   : Qt >= 6.7 fallback order, prefers text-input-v3
--   SDL_IM_MODULE   : SDL2 apps that stay on XWayland
--   GLFW_IM_MODULE  : GLFW only speaks the ibus protocol
-- Deliberately NOT set: GTK_IM_MODULE. Native Wayland GTK uses
-- text-input-v3; GTK X11/XWayland apps get gtk-im-module=fcitx from
-- ~/.config/gtk-{3,4}.0/settings.ini and ~/.gtkrc-2.0 instead.
hl.env("XMODIFIERS", "@im=fcitx")
hl.env("QT_IM_MODULE", "fcitx")
hl.env("QT_IM_MODULES", "wayland;fcitx;ibus")
hl.env("SDL_IM_MODULE", "fcitx")
hl.env("GLFW_IM_MODULE", "ibus")

-------------------------------
---- AUTOSTART ----
-------------------------------
hl.on("hyprland.start", function()
    hl.exec_cmd("nm-applet --indicator")
    -- Bridge Wine's XEmbed tray icons (e.g. LINE) to StatusNotifierItem,
    -- which is the protocol Waybar's tray module understands.
    hl.exec_cmd("xembedsniproxy")
    hl.exec_cmd("waybar")
    hl.exec_cmd("hyprpaper")
    hl.exec_cmd("dunst")
    hl.exec_cmd("fcitx5")
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XMODIFIERS QT_IM_MODULE QT_IM_MODULES SDL_IM_MODULE GLFW_IM_MODULE")
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XMODIFIERS QT_IM_MODULE QT_IM_MODULES SDL_IM_MODULE GLFW_IM_MODULE")
end)

-------------------------------
---- INCLUDES ----
-------------------------------
pcall(require, "monitors")

-------------------------------
---- GENERAL CONFIGURATION ----
-------------------------------
hl.config({
    input = {
        touchpad = {
            natural_scroll = true,
        },
        kb_layout = "us",
    },
    cursor = {
        no_warps = true,
    },
    general = {
        gaps_in = 1,
        gaps_out = 1,
        allow_tearing = true,
    },
    decoration = {
        rounding = 5,
    },
    group = {
        groupbar = {
            font_family = "sans",
            font_size = 14,
            font_weight_active = "bold",
            height = 16,
            gaps_in = 2,
            gradients = true,
            gradient_rounding = 3,
            indicator_height = 0,
            text_color = "rgb(3c3836)",
            text_color_inactive = "rgba(3c3836aa)",
            ["col.active"] = "rgb(ebdbb2)",
            ["col.inactive"] = "rgb(ebdbb2)",
        },
    },
})

-------------------------------
---- DEVICES ----
-------------------------------
hl.device({
    name = "PLACEHOLDER",
    sensitivity = -0.4,
})

-------------------------------
---- ANIMATIONS ----
-------------------------------
hl.curve("snappy", { type = "bezier", points = { { 0.1, 1 }, { 0.1, 1 } } })

hl.animation({ leaf = "global", enabled = true, speed = 1, bezier = "default" })
hl.animation({ leaf = "windows", enabled = true, speed = 2, bezier = "snappy", style = "slide" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2, bezier = "snappy", style = "slide" })
hl.animation({ leaf = "border", enabled = true, speed = 2, bezier = "default" })
hl.animation({ leaf = "fade", enabled = true, speed = 2, bezier = "default" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 2, bezier = "snappy", style = "slide" })

-------------------------------
---- BINDINGS ----
-------------------------------
-- Application Launchers & Core Actions
hl.bind(mainMod .. " + RETURN", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd("rofi -show drun"))
hl.bind(mainMod .. " + W", hl.dsp.exec_cmd("killall waybar && waybar"))
hl.bind("Print", hl.dsp.exec_cmd("hyprcap shot -s region -c"))
-- Close the focused window. LINE's image viewer (Wine/XWayland) ignores
-- Hyprland's graceful close request, so force-kill that one window class;
-- every other window closes gracefully.
hl.bind(mainMod .. " + SHIFT + Q", function()
    local w = hl.get_active_window()
    if w and w.class == "linemediaplayer.exe" then
        hl.dispatch(hl.dsp.window.kill())
    else
        hl.dispatch(hl.dsp.window.close())
    end
end)
hl.bind(mainMod .. " + BACKSPACE", hl.dsp.exec_cmd("hyprlock"))

-- Workspaces
for i = 1, 10 do
    local key = i % 10
    -- Switch/Focus to workspace (e.g., SUPER + 1)
    hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }))
    -- Move active window to workspace (e.g., SUPER + SHIFT + 1)
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Focus Navigation
hl.bind(mainMod .. " + H", hl.dsp.focus({ direction = "l" }))
hl.bind(mainMod .. " + J", hl.dsp.focus({ direction = "d" }))
hl.bind(mainMod .. " + K", hl.dsp.focus({ direction = "u" }))
hl.bind(mainMod .. " + L", hl.dsp.focus({ direction = "r" }))

-- Window Management
-- Toggle floating. LINE's main window becomes huge (fills the screen) when
-- floated, so give it a sensible default floating size and center it.
hl.bind(mainMod .. " + SHIFT + F", function()
    local w = hl.get_active_window()
    local was_floating = w and w.floating
    hl.dispatch(hl.dsp.window.float({ action = "toggle" }))
    if w and w.class == "line.exe" and not was_floating then
        hl.dispatch(hl.dsp.window.resize({ x = 900, y = 700, window = w }))
        hl.dispatch(hl.dsp.window.center({ window = w }))
    end
end)
hl.bind(mainMod .. " + T", hl.dsp.group.toggle())
hl.bind(mainMod .. " + SHIFT + H", hl.dsp.window.move({ direction = "l", group_aware = true}))
hl.bind(mainMod .. " + SHIFT + L", hl.dsp.window.move({ direction = "r", group_aware = true}))
hl.bind(mainMod .. " + SHIFT + J", hl.dsp.window.move({ direction = "d", group_aware = true}))
hl.bind(mainMod .. " + SHIFT + K", hl.dsp.window.move({ direction = "u", group_aware = true}))

-- Group Navigation
hl.bind(mainMod .. " + CTRL + H", hl.dsp.group.prev())
hl.bind(mainMod .. " + CTRL + L", hl.dsp.group.next())

-- Group Window Reordering (tab mode)
hl.bind(mainMod .. " + CTRL + SHIFT + H", hl.dsp.group.move_window({ forward = false }))
hl.bind(mainMod .. " + CTRL + SHIFT + L", hl.dsp.group.move_window({ forward = true }))

-- Mouse Binds
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize())
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag())

-- Media & Hardware Keys
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+"), { repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })

hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl set 5%+"), { repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 5%-"), { repeating = true })

-- Switches
hl.bind("switch:on:Lid Switch", hl.dsp.exec_cmd("pidof hyprlock && systemctl suspend"), { locked = true })

-------------------------------
---- LINE (Windows app via Wine) ----
-------------------------------
-- LINE opens extra empty-title helper windows around the main window (its own
-- shadow/frame). They render as a blurred border on Wayland, so make them
-- fully transparent, floating, and unfocusable. The main window tiles by
-- default (float = false); keep it opaque + RGBX so its edges aren't blurred.
hl.window_rule({
    name = "line-main",
    match = { class = "line\\.exe", title = "LINE" },
    float = false,
    force_rgbx = true,
    opaque = true,
    render_unfocused = true,
    no_blur = true,
})

hl.window_rule({
    name = "line-helper-windows",
    match = { class = "line\\.exe", title = "^$" },
    float = true,
    opacity = "0 override 0 override",
    no_focus = true,
    no_blur = true,
})

-- Wine's explorer.exe draws LINE's system-tray icon as a stray little window
-- (there is no Windows taskbar). Hide it so it does not float on screen.
hl.window_rule({
    name = "line-wine-explorer-window",
    match = { class = "explorer\\.exe" },
    opacity = "0 override 0 override",
    move = { 20000, 20000 },
    no_focus = true,
    no_blur = true,
})

-- xembedsniproxy keeps its own XEmbed host window around; the actual icon is
-- republished to Waybar as a StatusNotifierItem. Hide the helper window.
-- (Since KDE 6.7 its window class is set to "xembedsniproxy".)
hl.window_rule({
    name = "xembedsniproxy-helper",
    match = { class = "xembedsniproxy" },
    opacity = "0 override 0 override",
    no_focus = true,
    no_blur = true,
})

-- LINE's image/media viewer is a separate LineMediaPlayer.exe process. Its main
-- window should float; it also spawns thin empty-title "shadow" helper windows
-- around the edges that render as a blurred border, so hide those.
hl.window_rule({
    name = "line-media-viewer",
    match = { class = "linemediaplayer\\.exe", title = ".+" },
    float = true,
    force_rgbx = true,
    opaque = true,
    render_unfocused = true,
    no_blur = true,
})

hl.window_rule({
    name = "line-media-viewer-helper",
    match = { class = "linemediaplayer\\.exe", title = "^$" },
    opacity = "0 override 0 override",
    move = { 20000, 20000 },
    no_focus = true,
    no_blur = true,
})
