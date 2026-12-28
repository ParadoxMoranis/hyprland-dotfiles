-- hyprland.lua  –  Hyprland 0.55+ Lua configuration
-- Ported from hyprland.conf (backup: hyprland.conf.backup.*)
-- https://wiki.hypr.land/Configuring/

-- ── Theme ────────────────────────────────────────────────────────────────────
-- apply-theme.sh copies the active theme to themes/current.lua on switch
local theme = dofile(os.getenv("HOME") .. "/.config/hypr/themes/current.lua")

-- ── Programs ─────────────────────────────────────────────────────────────────
local terminal    = "kitty"
local fileManager = "kitty -e yazi"
local menu        = "rofi -show drun"
local mainMod     = "SUPER"

-- ── Monitors ─────────────────────────────────────────────────────────────────
-- https://wiki.hypr.land/Configuring/Basics/Monitors/
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

-- ── Autostart ────────────────────────────────────────────────────────────────
-- https://wiki.hypr.land/Configuring/Basics/Autostart/
hl.on("hyprland.start", function()
    hl.exec_cmd("fcitx5 -d -r")
    -- -- Optional applications can be started from the launcher.
    hl.exec_cmd("hyprpaper -c ~/.config/hypr/hyprpaper.conf")
    hl.exec_cmd("sleep 1 && ~/.config/hypr/scripts/monitor-switch.sh && ~/.config/hypr/scripts/apply-theme.sh --startup")
    hl.exec_cmd("~/.config/hypr/scripts/monitor-watch.sh")
    hl.exec_cmd("~/.config/hypr/scripts/bar-switch.sh restore")
    hl.exec_cmd("cc-switch")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    -- hl.exec_cmd("~/.config/hypr/scripts/start-waylyrics.sh")  -- 改用 DMS 状态栏歌词
end)

hl.on("hyprland.shutdown", function()
    hl.exec_cmd("systemctl --user stop hypr-external-only-lid.service")
end)

-- ── Environment variables ────────────────────────────────────────────────────
-- https://wiki.hypr.land/Configuring/Advanced-and-Cool/Environment-variables/
hl.env("XCURSOR_SIZE",    "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("GTK_IM_MODULE",   "fcitx")
hl.env("QT_IM_MODULE",    "fcitx")
hl.env("XMODIFIERS",      "@im=fcitx")
hl.env("SDL_IM_MODULE",   "fcitx")
hl.env("INPUT_METHOD",    "fcitx")

-- ── Permissions ──────────────────────────────────────────────────────────────
-- https://wiki.hypr.land/Configuring/Advanced-and-Cool/Permissions/
hl.config({ ecosystem = { enforce_permissions = true } })

hl.permission("/usr/(bin|local/bin)/grim",                          "screencopy", "allow")
hl.permission("/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland","screencopy", "allow")
hl.permission("/usr/(bin|local/bin)/hyprpm",                        "plugin",     "allow")
hl.permission("/usr/(bin|local/bin)/hyprlock",                      "screencopy", "allow")

-- ── Look and feel ─────────────────────────────────────────────────────────────
-- https://wiki.hypr.land/Configuring/Basics/Variables/
hl.config({
    general = {
        gaps_in  = 5,
        gaps_out = 20,

        border_size = 2,

        col = {
            active_border   = theme.active_border,
            inactive_border = theme.inactive_border,
        },

        resize_on_border = false,
        allow_tearing    = false,
        layout           = "dwindle",
    },

    decoration = {
        rounding       = 10,
        rounding_power = 2,

        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        shadow = {
            enabled      = true,
            range        = 4,
            render_power = 3,
            color        = theme.shadow,
        },

        blur = {
            enabled  = true,
            size     = 6,
            passes   = 2,
            vibrancy = 0.12,
        },
    },

    animations = { enabled = true },
})

-- Bezier curves
-- https://wiki.hypr.land/Configuring/Advanced-and-Cool/Animations/
hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1}    } })
hl.curve("easeOutCubic",   { type = "bezier", points = { {0.33, 1},    {0.68, 1}    } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}       } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1}    } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}     } })

hl.animation({ leaf = "global",        enabled = true, speed = 8,   bezier = "default"       })
hl.animation({ leaf = "border",        enabled = true, speed = 6,   bezier = "easeOutCubic"  })
hl.animation({ leaf = "windows",       enabled = true, speed = 6,   bezier = "easeOutCubic"  })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 6,   bezier = "easeOutCubic",   style = "popin 90%"  })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 5,   bezier = "easeInOutCubic", style = "popin 90%"  })
hl.animation({ leaf = "fadeIn",        enabled = true, speed = 3,   bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true, speed = 3,   bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true, speed = 5,   bezier = "quick"        })
hl.animation({ leaf = "layers",        enabled = true, speed = 5,   bezier = "easeOutCubic" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 6,   bezier = "easeOutCubic",   style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 5,   bezier = "easeInOutCubic", style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true, speed = 3,   bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 3,   bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 3,   bezier = "easeInOutCubic", style = "slide" })
hl.animation({ leaf = "workspacesIn",  enabled = true, speed = 3,   bezier = "easeInOutCubic", style = "slide" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 3,   bezier = "easeInOutCubic", style = "slide" })
hl.animation({ leaf = "zoomFactor",    enabled = true, speed = 6,   bezier = "quick"        })

-- Layout, misc
hl.config({
    dwindle = { preserve_split = true },
    master  = { new_status = "master" },
    misc    = {
        force_default_wallpaper = -1,
        disable_hyprland_logo   = false,
    },
})

-- ── Input ────────────────────────────────────────────────────────────────────
-- https://wiki.hypr.land/Configuring/Basics/Variables/#input
hl.config({
    input = {
        kb_layout  = "us",
        kb_variant = "",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        follow_mouse = 1,
        sensitivity  = 0, -- -1.0 – 1.0, 0 = no modification

        touchpad = {
            natural_scroll       = false,
            disable_while_typing = true,
            clickfinger_behavior = false,
            tap_to_click         = true,
            drag_lock            = false,
            tap_and_drag         = false,
        },
    },
})

-- 内置触摸板禁用三指切工作区（频繁误手势）
-- hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- Per-device overrides
-- https://wiki.hypr.land/Configuring/Advanced-and-Cool/Devices/
hl.device({
    name        = "epic-mouse-v1",
    sensitivity = -0.5,
})

-- 禁用触摸板 tap-and-drag，防止手掌误触导致鼠标跳动和工作区切换
hl.device({
    name                 = "msft0001:00-06cb:ce44-touchpad",
    tap_to_click         = true,
    tap_and_drag         = false,
    clickfinger_behavior = false,
    drag_lock            = false,
    -- enabled = false  -- 打游戏时如需完全禁用触摸板，取消此注释
})

-- ── Keybindings ──────────────────────────────────────────────────────────────
-- https://wiki.hypr.land/Configuring/Basics/Binds/

-- Applications
hl.bind(mainMod .. " + RETURN", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + D",      hl.dsp.exec_cmd("rofi -show drun"))
hl.bind(mainMod .. " + Q",      hl.dsp.window.close())
hl.bind(mainMod .. " + M",      hl.dsp.exit())
hl.bind(mainMod .. " + E",      hl.dsp.exec_cmd(fileManager))

-- 锁屏 / 休眠
hl.bind(mainMod .. " + L",              hl.dsp.exec_cmd("hyprlock"))
hl.bind(mainMod .. " + SHIFT + Z",      hl.dsp.exec_cmd("systemctl hibernate"))
hl.bind(mainMod .. " + V",      hl.dsp.exec_cmd(
    "cliphist list | rofi -dmenu -p '剪贴板' -theme ~/.config/rofi/themes/monochrome.rasi | cliphist decode | wl-copy"))
hl.bind(mainMod .. " + N",      hl.dsp.exec_cmd("~/.config/hypr/scripts/pinned-clipboard.sh"))
hl.bind(mainMod .. " + R",      hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + U",      hl.dsp.exec_cmd("~/.config/hypr/scripts/monitor-menu.py --backend hypr"))
hl.bind(mainMod .. " + A",      hl.dsp.exec_cmd("~/.config/hypr/scripts/audio-device-menu.sh"))
hl.bind(mainMod .. " + P",      hl.dsp.window.pseudo())
hl.bind(mainMod .. " + J",      hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + F",      hl.dsp.window.fullscreen())
hl.bind(mainMod .. " + H",      hl.dsp.exec_cmd("~/.config/hypr/show_keybinds.sh"))
hl.bind(mainMod .. " + B",      hl.dsp.exec_cmd("~/.config/hypr/scripts/bar-switch.sh toggle"))

-- Move focus
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left"  }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up"    }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down"  }))

-- Workspaces
for i = 1, 10 do
    local key = i % 10  -- 10 → key "0"
    hl.bind(mainMod            .. " + " .. key, hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Special workspace (scratchpad)
hl.bind(mainMod            .. " + minus", hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + minus",     hl.dsp.window.move({ workspace = "special:magic" }))

-- Scroll through workspaces
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Move / resize with mouse
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Volume / brightness (repeat while held, fire on locked screen)
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                  { locked = true, repeating = true })

-- Media keys
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),        { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"),  { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"),  { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),    { locked = true })

-- Screenshot (Satty 注释工具)
hl.bind(mainMod .. " + SHIFT + S",          hl.dsp.exec_cmd("~/.config/hypr/screenshot.sh area-satty"))
hl.bind("PRINT",                                hl.dsp.exec_cmd("~/.config/hypr/screenshot.sh full-copy"))
hl.bind("SHIFT + PRINT",                        hl.dsp.exec_cmd("~/.config/hypr/screenshot.sh full-satty"))
hl.bind(mainMod            .. " + PRINT",       hl.dsp.exec_cmd("~/.config/hypr/screenshot.sh area-copy"))
hl.bind(mainMod .. " + SHIFT + PRINT",       hl.dsp.exec_cmd("~/.config/hypr/screenshot.sh area-save"))
hl.bind("CTRL + PRINT",                         hl.dsp.exec_cmd("~/.config/hypr/screenshot.sh area-satty"))

-- ── Window rules ─────────────────────────────────────────────────────────────
-- https://wiki.hypr.land/Configuring/Basics/Window-Rules/

hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    -- Fix some dragging issues with XWayland
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})

hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },
    move  = "20 monitor_h-120",
    float = true,
})

hl.window_rule({
    name  = "waylyrics-overlay",
    match = {
        class = "io.github.waylyrics.Waylyrics",
        title = "^Waylyrics$",
    },
    float       = true,
    pin         = true,
    size        = "1400 140",
    move        = "monitor_w/2-700 monitor_h-220",
    border_size = 0,
})

-- Linux WeChat: 忽略 XWayland 的最大尺寸限制，保持平铺
hl.window_rule({
    name  = "wechat-workspace",
    match = { class = "^(wechat|WeChat|微信|com%.tencent%.wechat|com%.tencent%.weixin|wechat%.exe)$" },
    no_max_size = true,
    float       = false,
})
