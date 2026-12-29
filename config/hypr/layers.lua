-- Quiet Glass: Hyprland 0.57 blur tuning & Quickshell layer/window rules

hl.config({
    decoration = {
        rounding = 12,
        rounding_power = 2,

        blur = {
            enabled    = true,
            size       = 6,
            passes     = 3,
            noise      = 0.015,
            contrast   = 0.92,
            brightness = 0.85,
            vibrancy   = 0.18,
            new_optimizations = true,
        },
    },
})

-- Frosted glass blur for Quickshell layer-shell namespaces
-- ignore_alpha = 0.2 keeps transparent gaps between bar islands unblurred
hl.layer_rule({
    name         = "shell-bar-blur",
    match        = { namespace = "^shell:bar$" },
    blur         = true,
    blur_popups  = true,
    ignore_alpha = 0.2,
})

hl.layer_rule({
    name         = "shell-panel-blur",
    match        = { namespace = "^shell:panel$" },
    blur         = true,
    blur_popups  = true,
    ignore_alpha = 0.2,
})

hl.layer_rule({
    name         = "shell-osd-blur",
    match        = { namespace = "^shell:osd$" },
    blur         = true,
    ignore_alpha = 0.2,
})

hl.layer_rule({
    name         = "shell-scrim-blur",
    match        = { namespace = "^shell:scrim$" },
    blur         = true,
    ignore_alpha = 0.0,
})

-- Float the built-in Live Settings window cleanly
hl.window_rule({
    name  = "shell-settings-float",
    match = { title = "^Shell Settings$" },
    float = true,
})
