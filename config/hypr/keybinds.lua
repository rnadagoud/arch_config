-- Custom Keybinds (Hyprland 0.57 Lua)
-- Ported from your end-4 keybinds.conf muscle memory for Zero-AUR Quickshell

local mod = "SUPER"

-- ============================================================================
-- SHELL CONTROLS (Quickshell IPC)
-- ============================================================================
-- Tap Super alone to toggle App Launcher & Live Workspace Overview
hl.bind("SUPER + Super_L", hl.dsp.exec_cmd("qs ipc call shell toggleOverview"), { release = true })
hl.bind("SUPER + Super_R", hl.dsp.exec_cmd("qs ipc call shell toggleOverview"), { release = true })

hl.bind(mod .. " + J",              hl.dsp.exec_cmd("qs ipc call shell toggleBar"))
hl.bind(mod .. " + N",              hl.dsp.exec_cmd("qs ipc call shell toggleControlCenter"))
hl.bind(mod .. " + V",              hl.dsp.exec_cmd("qs ipc call shell toggleClipboard"))
hl.bind("CTRL + ALT + Delete",      hl.dsp.exec_cmd("qs ipc call shell togglePowerMenu"))
hl.bind("CTRL + " .. mod .. " + T", hl.dsp.exec_cmd("qs ipc call shell toggleWallpaperPicker"))
hl.bind("CTRL + " .. mod .. " + ALT + T", hl.dsp.exec_cmd("qs ipc call shell randomWallpaper"))
hl.bind(mod .. " + I",              hl.dsp.exec_cmd("qs ipc call shell toggleSettings"))
hl.bind("CTRL + " .. mod .. " + R", hl.dsp.exec_cmd("systemctl --user restart quickshell.service 2>/dev/null || (pkill -x quickshell; sleep 0.15; quickshell &)"))

-- ============================================================================
-- AUDIO & MEDIA
-- ============================================================================
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 2%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 2%-"),        { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),       { locked = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),     { locked = true })
hl.bind("ALT + XF86AudioMute",  hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),     { locked = true })

hl.bind(mod .. " + SHIFT + M",  hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),       { locked = true })
hl.bind(mod .. " + ALT + M",    hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),     { locked = true })

hl.bind("XF86AudioNext",        hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPrev",        hl.dsp.exec_cmd("playerctl previous"),   { locked = true })
hl.bind("XF86AudioPlay",        hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause",       hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind(mod .. " + SHIFT + N",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind(mod .. " + SHIFT + B",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })
hl.bind(mod .. " + SHIFT + P",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })

-- ============================================================================
-- UTILITIES (Screenshots, Color Picker)
-- ============================================================================
hl.bind(mod .. " + SHIFT + S", hl.dsp.exec_cmd("grim -g \"$(slurp)\" - | (command -v satty >/dev/null && satty -f - || wl-copy)"))
hl.bind(mod .. " + SHIFT + C", hl.dsp.exec_cmd("hyprpicker -a"))
hl.bind("Print",               hl.dsp.exec_cmd("grim - | wl-copy"), { locked = true })
hl.bind("CTRL + Print",        hl.dsp.exec_cmd("mkdir -p ~/Pictures/Screenshots && grim ~/Pictures/Screenshots/Screenshot_$(date '+%Y-%m-%d_%H.%M.%S').png"), { locked = true })

-- ============================================================================
-- WINDOW MANAGEMENT
-- ============================================================================
hl.bind(mod .. " + Q",                  hl.dsp.window.close())
hl.bind("ALT + F4",                     hl.dsp.window.close())
hl.bind(mod .. " + SHIFT + ALT + Q",    hl.dsp.exec_cmd("hyprctl kill"))

-- Focus
hl.bind(mod .. " + left",         hl.dsp.focus({ direction = "left" }))
hl.bind(mod .. " + right",        hl.dsp.focus({ direction = "right" }))
hl.bind(mod .. " + up",           hl.dsp.focus({ direction = "up" }))
hl.bind(mod .. " + down",         hl.dsp.focus({ direction = "down" }))
hl.bind(mod .. " + bracketleft",  hl.dsp.focus({ direction = "left" }))
hl.bind(mod .. " + bracketright", hl.dsp.focus({ direction = "right" }))

-- Move window directionally
hl.bind(mod .. " + SHIFT + left",  hl.dsp.window.move({ direction = "left" }))
hl.bind(mod .. " + SHIFT + right", hl.dsp.window.move({ direction = "right" }))
hl.bind(mod .. " + SHIFT + up",    hl.dsp.window.move({ direction = "up" }))
hl.bind(mod .. " + SHIFT + down",  hl.dsp.window.move({ direction = "down" }))

-- Mouse move / resize
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mod .. " + mouse:274", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Positioning & state
hl.bind(mod .. " + ALT + space", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + D",           hl.dsp.window.fullscreen({ mode = 1, action = "toggle" }))
hl.bind(mod .. " + F",           hl.dsp.window.fullscreen({ action = "toggle" }))
hl.bind(mod .. " + P",           hl.dsp.window.pin({ action = "toggle" }))
hl.bind("CTRL + " .. mod .. " + backslash", hl.dsp.window.resize({ x = 640, y = 480, relative = false }))

-- ============================================================================
-- WORKSPACES (1..10, Silent Move, Relative, Scratchpad)
-- ============================================================================
for i = 1, 10 do
    local key = tostring(i % 10) -- 10 maps to key 0
    hl.bind(mod .. " + " .. key,          hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + ALT + " .. key,    hl.dsp.window.move({ workspace = i, follow = false }))
    hl.bind(mod .. " + SHIFT + " .. key,  hl.dsp.window.move({ workspace = i, follow = true }))
end

-- Relative workspace switching
hl.bind("CTRL + " .. mod .. " + right",       hl.dsp.focus({ workspace = "r+1" }))
hl.bind("CTRL + " .. mod .. " + left",        hl.dsp.focus({ workspace = "r-1" }))
hl.bind("CTRL + " .. mod .. " + ALT + right", hl.dsp.focus({ workspace = "m+1" }))
hl.bind("CTRL + " .. mod .. " + ALT + left",  hl.dsp.focus({ workspace = "m-1" }))
hl.bind(mod .. " + Page_Down",                hl.dsp.focus({ workspace = "+1" }))
hl.bind(mod .. " + Page_Up",                  hl.dsp.focus({ workspace = "-1" }))
hl.bind(mod .. " + mouse_down",               hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + mouse_up",                 hl.dsp.focus({ workspace = "e-1" }))

-- Move window to relative workspace
hl.bind("CTRL + " .. mod .. " + SHIFT + right", hl.dsp.window.move({ workspace = "r+1" }))
hl.bind("CTRL + " .. mod .. " + SHIFT + left",  hl.dsp.window.move({ workspace = "r-1" }))
hl.bind(mod .. " + SHIFT + Page_Down",          hl.dsp.window.move({ workspace = "r+1" }))
hl.bind(mod .. " + SHIFT + Page_Up",            hl.dsp.window.move({ workspace = "r-1" }))

-- Special scratchpad workspace
hl.bind(mod .. " + S",              hl.dsp.workspace.toggle_special("magic"))
hl.bind("CTRL + " .. mod .. " + S", hl.dsp.workspace.toggle_special("magic"))
hl.bind(mod .. " + ALT + S",        hl.dsp.window.move({ workspace = "special:magic", follow = false }))

-- ============================================================================
-- SESSION
-- ============================================================================
hl.bind(mod .. " + L",                       hl.dsp.exec_cmd("loginctl lock-session"))
hl.bind(mod .. " + SHIFT + L",               hl.dsp.exec_cmd("systemctl suspend"), { locked = true })
hl.bind("CTRL + SHIFT + ALT + " .. mod .. " + Delete", hl.dsp.exec_cmd("systemctl poweroff"))

-- ============================================================================
-- APPS
-- ============================================================================
hl.bind(mod .. " + Return", hl.dsp.exec_cmd("kitty"))
hl.bind(mod .. " + T",      hl.dsp.exec_cmd("kitty"))
hl.bind("CTRL + ALT + T",   hl.dsp.exec_cmd("kitty"))
hl.bind(mod .. " + E",      hl.dsp.exec_cmd("env QT_QPA_PLATFORMTHEME=qt6ct dolphin"))
hl.bind(mod .. " + W",      hl.dsp.exec_cmd("firefox"))
hl.bind("CTRL + SHIFT + Escape", hl.dsp.exec_cmd("kitty -e btop"))

-- ============================================================================
-- VIRTUAL MACHINE SUBMAP (Passthrough all keys until Super+Alt+F1)
-- ============================================================================
hl.bind(mod .. " + ALT + F1", hl.dsp.submap("virtual-machine"))
hl.define_submap("virtual-machine", function()
    hl.bind(mod .. " + ALT + F1", hl.dsp.submap("reset"))
end)
