# AI Engineering & Design System Rules (`~/.config/quickshell`)

Follow these strict rules whenever adding or modifying any module in this shell.

## 1. Architecture Boundaries
- `config/` — Typed, persisted JSON configuration (`Config.qml`). All user-tweakable design, motion, and module settings live here.
- `theme/` — Pure computed tokens (`Theme.qml`) and motion physics (`Animations.qml`). Zero UI widgets.
- `services/` — Singleton system-state wrappers (`HyprlandService`, `AudioService`, `MediaService`, `ShellState`). Prefer native Quickshell bindings (`Quickshell.Hyprland`, `Quickshell.Services.Pipewire`, `Quickshell.Services.Mpris`, `Quickshell.Services.SystemTray`, `Quickshell.Services.Notifications`, `Quickshell.Io.FileView`) over `Process` polling timers.
- `components/` — Pure reusable animated UI primitives (`GlassSurface`, `GlassButton`, `GlassPill`, `GlassSwitch`, `GlassSlider`, `GlassToggleTile`, `GlassTextField`, `GlassListRow`, `GlassSegmentedControl`, `ScrollArea`). **Never import `services/` inside `components/`.**
- `modules/` — Feature surfaces (`bar/`, `settings/`, and future modules). Compose exclusively from `components/*` and bind to `services/*`, `Config`, `Theme`, and `Animations`.

## 2. Design & Customization Rules
1. **Zero magic numbers:** Never hardcode hex colors, opacities, corner radii, font families/sizes, spacings, or animation durations inside `modules/`. Always bind to `Theme.*`, `Animations.*`, or `Config.*`.
2. **Every new feature must expose settings:** When adding a new module (e.g., notifications, control center, launcher), add a matching `JsonObject` section in `config/Config.qml` and a tab/section in `modules/settings/SettingsWindow.qml`.
3. **Expressive animation parity:** Use `Animations.activeEasingType`, `Animations.activeCurve`, `Animations.fast/normal/expressive`, and `SpringAnimation` (when appropriate) so new components inherit the exact same feel as the Top Bar.
4. **Hyprland blur contract:** Every blurred `PanelWindow` must set `WlrLayershell.namespace` to one of `"shell:bar"`, `"shell:panel"`, `"shell:osd"`, or `"shell:scrim"` matching `~/.config/hypr/layers.lua`.
5. **Bounded text everywhere:** Always set `elide: Text.ElideRight` (or `wrapMode` + `maximumLineCount`) on dynamic text. Use `Theme.fontMono` or fixed widths for live changing numbers (clocks, percentages).
6. **Multi-monitor safe:** Per-screen panels use `Variants { model: Quickshell.screens }`. Focus-triggered modals/OSDs target `HyprlandService.focusedMonitor`.
7. **Hyprland 0.57 Lua:** Remember Hyprland is configured in Lua (`~/.config/hypr/hyprland.lua`). Keep keybinds in `~/.config/hypr/keybinds.lua` and layer rules in `~/.config/hypr/layers.lua`.
