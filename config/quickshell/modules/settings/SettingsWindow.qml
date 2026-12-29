import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../config"
import "../../theme"
import "../../services"
import "../../components"

Scope {
    id: settingsScope

    LazyLoader {
        id: settingsLoader
        active: ShellState.settingsOpen

        component: FloatingWindow {
        id: win
        title: "Shell Settings"
        visible: true
        color: "transparent"

        implicitWidth: 880
        implicitHeight: 620
        minimumSize: Qt.size(720, 480)

        onVisibleChanged: {
            if (!visible && ShellState.settingsOpen)
                ShellState.settingsOpen = false;
        }

        Connections {
            target: ShellState
            function onSettingsTabChanged(): void {
                scrollPane.contentY = 0;
            }
        }

        readonly property int safeTab: Math.max(0, Math.min(tabs.length - 1, ShellState.settingsTab))

        readonly property var tabs: [
            { icon: "◈", label: "Presets & Theme" },
            { icon: "▢", label: "Glass & Geometry" },
            { icon: "✦", label: "Animations" },
            { icon: "▬", label: "Top Bar" },
            { icon: "◫", label: "Overview & Sidebar" },
            { icon: "Aa", label: "Typography & Config" }
        ]

        readonly property var accentSwatches: [
            "#7AB8FF", "#C6A0F6", "#F472B6", "#FB7185",
            "#FBBF24", "#34D399", "#2DD4BF", "#60A5FA",
            "#818CF8", "#A78BFA", "#E2E8F0"
        ]

        GlassSurface {
            anchors.fill: parent
            tier: "panel"
            radius: Theme.radiusLg

            RowLayout {
                anchors.fill: parent
                spacing: 0

                // LEFT SIDEBAR
                Item {
                    Layout.preferredWidth: 224
                    Layout.fillHeight: true

                    Rectangle {
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: Theme.borderWidth
                        color: Theme.borderSubtle
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Theme.spaceMd
                        spacing: Theme.spaceSm

                        // Brand header
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.bottomMargin: Theme.spaceSm
                            spacing: 2

                            Text {
                                text: "Quiet Glass"
                                font.family: Theme.fontSans
                                font.pixelSize: Theme.fontTitleLg
                                font.weight: Font.Bold
                                color: Theme.textPrimary
                            }

                            Text {
                                text: "Live Shell Customizer"
                                font.family: Theme.fontSans
                                font.pixelSize: Theme.fontCaption
                                color: Theme.textSecondary
                            }
                        }

                        Repeater {
                            model: win.tabs

                            GlassListRow {
                                required property var modelData
                                required property int index

                                Layout.fillWidth: true
                                iconText: modelData.icon
                                label: modelData.label
                                active: win.safeTab === index
                                onClicked: ShellState.settingsTab = index
                            }
                        }

                        Item { Layout.fillHeight: true }

                        // Quick Dark/Light toggle in sidebar footer
                        GlassToggleTile {
                            Layout.fillWidth: true
                            title: Theme.isDark ? "Dark Glass" : "Light Frost"
                            checked: Config.appearance.darkMode
                            onToggled: function(val) {
                                Config.appearance.darkMode = val;
                                Config.save();
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.spaceXs + 2

                            GlassButton {
                                Layout.fillWidth: true
                                compact: true
                                text: "Reset"
                                danger: true
                                onClicked: Config.resetAll()
                            }

                            GlassButton {
                                Layout.fillWidth: true
                                compact: true
                                primary: true
                                text: "Save"
                                onClicked: Config.saveNow()
                            }
                        }
                    }
                }

                // RIGHT CONTENT PANE
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 0

                    // Top section titlebar
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 56

                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: Theme.borderWidth
                            color: Theme.borderSubtle
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.spaceLg
                            anchors.rightMargin: Theme.spaceLg

                            Text {
                                text: win.tabs[win.safeTab].label
                                font.family: Theme.fontSans
                                font.pixelSize: Theme.fontTitle + 2
                                font.weight: Font.DemiBold
                                color: Theme.textPrimary
                                Layout.fillWidth: true
                            }

                            GlassButton {
                                compact: true
                                text: ShellState.barVisible ? "Hide Bar" : "Show Bar"
                                onClicked: ShellState.toggleBar()
                            }

                            GlassButton {
                                compact: true
                                iconText: "✕"
                                onClicked: ShellState.settingsOpen = false
                            }
                        }
                    }

                    // Scrollable tab body
                    ScrollArea {
                        id: scrollPane
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentWidth: width
                        contentHeight: tabStack.implicitHeight + Theme.spaceLg * 2

                        Item {
                            id: tabStack
                            x: Theme.spaceLg
                            y: Theme.spaceLg
                            width: scrollPane.width - Theme.spaceLg * 2
                            implicitHeight: {
                                if (win.safeTab === 0) return tabTheme.implicitHeight;
                                if (win.safeTab === 1) return tabGlass.implicitHeight;
                                if (win.safeTab === 2) return tabAnim.implicitHeight;
                                if (win.safeTab === 3) return tabBar.implicitHeight;
                                if (win.safeTab === 4) return tabDash.implicitHeight;
                                return tabTypo.implicitHeight;
                            }

                            // =============================================
                            // TAB 0: PRESETS & THEME
                            // =============================================
                            ColumnLayout {
                                id: tabTheme
                                anchors.left: parent.left
                                anchors.right: parent.right
                                visible: ShellState.settingsTab === 0
                                spacing: Theme.spaceMd

                                Text {
                                    text: "QUICK PRESETS"
                                    font.family: Theme.fontMono
                                    font.pixelSize: Theme.fontMicro
                                    font.weight: Font.DemiBold
                                    color: Theme.textMuted
                                }

                                Flow {
                                    Layout.fillWidth: true
                                    spacing: Theme.spaceSm

                                    Repeater {
                                        model: [
                                            { id: "quiet-glass", label: "Quiet Glass" },
                                            { id: "caelestia-expressive", label: "Caelestia Expressive" },
                                            { id: "macos-docked", label: "macOS Docked" },
                                            { id: "light-frost", label: "Light Frost" },
                                            { id: "minimal-snappy", label: "Minimal Snappy" }
                                        ]

                                        GlassButton {
                                            required property var modelData
                                            text: modelData.label
                                            active: Config.appearance.preset === modelData.id
                                            onClicked: Config.applyPreset(modelData.id)
                                        }
                                    }
                                }

                                GlassSurface {
                                    Layout.fillWidth: true
                                    tier: "elevated"
                                    radius: Theme.radiusMd
                                    implicitHeight: accentCol.implicitHeight + Theme.spaceMd * 2

                                    ColumnLayout {
                                        id: accentCol
                                        anchors.fill: parent
                                        anchors.margins: Theme.spaceMd
                                        spacing: Theme.spaceMd

                                        Text {
                                            text: "Accent Color"
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontTitle
                                            font.weight: Font.DemiBold
                                            color: Theme.textPrimary
                                        }

                                        Flow {
                                            Layout.fillWidth: true
                                            spacing: Theme.spaceSm

                                            Repeater {
                                                model: win.accentSwatches

                                                Item {
                                                    id: swatch
                                                    required property string modelData
                                                    readonly property bool selected: Config.appearance.accentColor.toLowerCase() === modelData.toLowerCase()

                                                    width: 32
                                                    height: 32
                                                    scale: swatchMouse.containsMouse ? Animations.hoverScale : 1.0
                                                    Behavior on scale {
                                                        NumberAnimation {
                                                            duration: Animations.instant
                                                            easing.type: Animations.activeEasingType
                                                            easing.bezierCurve: Animations.curveOvershoot
                                                        }
                                                    }

                                                    Rectangle {
                                                        anchors.fill: parent
                                                        radius: Theme.radiusFull
                                                        color: swatch.modelData
                                                        border.width: swatch.selected ? 3 : 1
                                                        border.color: swatch.selected ? Theme.textPrimary : Theme.borderSubtle
                                                    }

                                                    MouseArea {
                                                        id: swatchMouse
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: {
                                                            Config.appearance.useDynamicPalette = false;
                                                            Config.appearance.accentColor = swatch.modelData;
                                                            Config.save();
                                                        }
                                                    }
                                                }
                                            }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: Theme.spaceSm

                                            Text {
                                                text: "Custom Hex"
                                                font.family: Theme.fontSans
                                                font.pixelSize: Theme.fontBody
                                                color: Theme.textSecondary
                                            }

                                            GlassTextField {
                                                Layout.preferredWidth: 160
                                                monospace: true
                                                text: Config.appearance.accentColor
                                                placeholder: "#7AB8FF"
                                                onSubmitted: function(val) {
                                                    const hex = val.trim();
                                                    if (/^#[0-9a-fA-F]{6}$/.test(hex)) {
                                                        Config.appearance.useDynamicPalette = false;
                                                        Config.appearance.accentColor = hex;
                                                        Config.save();
                                                    }
                                                }
                                                onEditingFinished: function(val) {
                                                    const hex = val.trim();
                                                    if (/^#[0-9a-fA-F]{6}$/.test(hex) && hex.toLowerCase() !== Config.appearance.accentColor.toLowerCase()) {
                                                        Config.appearance.useDynamicPalette = false;
                                                        Config.appearance.accentColor = hex;
                                                        Config.save();
                                                    }
                                                }
                                            }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Surface Accent Tint Strength"
                                            from: 0.0
                                            to: 0.35
                                            stepSize: 0.01
                                            decimals: 2
                                            value: Config.appearance.tintStrength
                                            onMoved: function(v) {
                                                Config.appearance.tintStrength = v;
                                                Config.save();
                                            }
                                        }
                                    }
                                }

                                GlassToggleTile {
                                    Layout.fillWidth: true
                                    title: "Dynamic Matugen Palette"
                                    subtitle: "Watch ~/.cache/shell/palette.json and sync accent automatically with wallpaper"
                                    checked: Config.appearance.useDynamicPalette
                                    onToggled: function(v) {
                                        Config.appearance.useDynamicPalette = v;
                                        Config.save();
                                    }
                                }

                                GlassSurface {
                                    Layout.fillWidth: true
                                    tier: "elevated"
                                    radius: Theme.radiusMd
                                    implicitHeight: wpCfgCol.implicitHeight + Theme.spaceMd * 2

                                    ColumnLayout {
                                        id: wpCfgCol
                                        anchors.fill: parent
                                        anchors.margins: Theme.spaceMd
                                        spacing: Theme.spaceMd

                                        Text {
                                            text: "Wallpaper & System Color Sync"
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontTitle
                                            font.weight: Font.DemiBold
                                            color: Theme.textPrimary
                                        }

                                        GlassToggleTile {
                                            Layout.fillWidth: true
                                            title: "Auto-Sync Matugen on Wallpaper Change"
                                            subtitle: "Updates Quickshell, Hyprland borders, GTK3/4, Qt6, Firefox & Kitty live"
                                            checked: Config.wallpaper.autoSyncTheme
                                            onToggled: function(v) { Config.wallpaper.autoSyncTheme = v; Config.save(); }
                                        }

                                        GlassToggleTile {
                                            Layout.fillWidth: true
                                            title: "Smooth Wallpaper Crossfade"
                                            checked: Config.wallpaper.crossfade
                                            onToggled: function(v) { Config.wallpaper.crossfade = v; Config.save(); }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: Theme.spaceSm

                                            GlassButton {
                                                Layout.fillWidth: true
                                                compact: true
                                                primary: true
                                                iconText: "󰸉"
                                                text: "Open Wallpaper Picker"
                                                onClicked: ShellState.openWallpaperPicker(null)
                                            }

                                            GlassButton {
                                                Layout.fillWidth: true
                                                compact: true
                                                iconText: "󰏘"
                                                text: "Re-Sync All Apps"
                                                enabled: WallpaperService.currentPath.length > 0
                                                onClicked: WallpaperService.resyncTheme()
                                            }
                                        }
                                    }
                                }
                            }

                            // =============================================
                            // TAB 1: GLASS & GEOMETRY
                            // =============================================
                            ColumnLayout {
                                id: tabGlass
                                anchors.left: parent.left
                                anchors.right: parent.right
                                visible: ShellState.settingsTab === 1
                                spacing: Theme.spaceMd

                                GlassSurface {
                                    Layout.fillWidth: true
                                    tier: "elevated"
                                    radius: Theme.radiusMd
                                    implicitHeight: glassSliders.implicitHeight + Theme.spaceMd * 2

                                    ColumnLayout {
                                        id: glassSliders
                                        anchors.fill: parent
                                        anchors.margins: Theme.spaceMd
                                        spacing: Theme.spaceMd

                                        Text {
                                            text: "Glass Translucency & Borders"
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontTitle
                                            font.weight: Font.DemiBold
                                            color: Theme.textPrimary
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Top Bar Opacity"
                                            from: 0.20; to: 1.0; stepSize: 0.02; decimals: 2
                                            value: Config.glass.barOpacity
                                            onMoved: function(v) { Config.glass.barOpacity = v; Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Panel / Settings Opacity"
                                            from: 0.35; to: 1.0; stepSize: 0.02; decimals: 2
                                            value: Config.glass.panelOpacity
                                            onMoved: function(v) { Config.glass.panelOpacity = v; Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Elevated Card Tint Opacity"
                                            from: 0.02; to: 0.25; stepSize: 0.01; decimals: 2
                                            value: Config.glass.elevatedOpacity
                                            onMoved: function(v) { Config.glass.elevatedOpacity = v; Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Hairline Border Opacity"
                                            from: 0.0; to: 0.40; stepSize: 0.01; decimals: 2
                                            value: Config.glass.borderOpacity
                                            onMoved: function(v) { Config.glass.borderOpacity = v; Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Border Width"
                                            from: 0; to: 3; stepSize: 1; decimals: 0; suffix: "px"
                                            value: Config.glass.borderWidth
                                            onMoved: function(v) { Config.glass.borderWidth = Math.round(v); Config.save(); }
                                        }
                                    }
                                }

                                GlassSurface {
                                    Layout.fillWidth: true
                                    tier: "elevated"
                                    radius: Theme.radiusMd
                                    implicitHeight: geomSliders.implicitHeight + Theme.spaceMd * 2

                                    ColumnLayout {
                                        id: geomSliders
                                        anchors.fill: parent
                                        anchors.margins: Theme.spaceMd
                                        spacing: Theme.spaceMd

                                        Text {
                                            text: "Corner Radii & Spacing"
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontTitle
                                            font.weight: Font.DemiBold
                                            color: Theme.textPrimary
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Small Radius (Pills / Rows)"
                                            from: 0; to: 18; stepSize: 1; decimals: 0; suffix: "px"
                                            value: Config.geometry.radiusSm
                                            onMoved: function(v) { Config.geometry.radiusSm = Math.round(v); Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Medium Radius (Bar / Cards)"
                                            from: 0; to: 24; stepSize: 1; decimals: 0; suffix: "px"
                                            value: Config.geometry.radiusMd
                                            onMoved: function(v) { Config.geometry.radiusMd = Math.round(v); Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Large Radius (Panels / Modals)"
                                            from: 0; to: 32; stepSize: 1; decimals: 0; suffix: "px"
                                            value: Config.geometry.radiusLg
                                            onMoved: function(v) { Config.geometry.radiusLg = Math.round(v); Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Spacing Scale"
                                            from: 0.75; to: 1.40; stepSize: 0.05; decimals: 2; suffix: "x"
                                            value: Config.geometry.spacingScale
                                            onMoved: function(v) { Config.geometry.spacingScale = v; Config.save(); }
                                        }
                                    }
                                }
                            }

                            // =============================================
                            // TAB 2: ANIMATIONS & PLAYGROUND
                            // =============================================
                            ColumnLayout {
                                id: tabAnim
                                anchors.left: parent.left
                                anchors.right: parent.right
                                visible: ShellState.settingsTab === 2
                                spacing: Theme.spaceMd

                                GlassToggleTile {
                                    Layout.fillWidth: true
                                    title: "Enable Shell Animations"
                                    subtitle: "Master toggle for all Bezier, spring, glide, and hover animations"
                                    checked: Config.animations.enabled
                                    onToggled: function(v) { Config.animations.enabled = v; Config.save(); }
                                }

                                GlassSurface {
                                    Layout.fillWidth: true
                                    tier: "elevated"
                                    radius: Theme.radiusMd
                                    implicitHeight: animControls.implicitHeight + Theme.spaceMd * 2

                                    ColumnLayout {
                                        id: animControls
                                        anchors.fill: parent
                                        anchors.margins: Theme.spaceMd
                                        spacing: Theme.spaceMd

                                        Text {
                                            text: "Motion Curve Preset (Caelestia / M3 Expressive)"
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontTitle
                                            font.weight: Font.DemiBold
                                            color: Theme.textPrimary
                                        }

                                        GlassSegmentedControl {
                                            Layout.fillWidth: true
                                            currentValue: Config.animations.preset
                                            options: [
                                                { value: "expressive", label: "Expressive" },
                                                { value: "springy", label: "Springy" },
                                                { value: "snappy", label: "Snappy" },
                                                { value: "smooth", label: "Smooth" },
                                                { value: "instant", label: "Instant" }
                                            ]
                                            onSelected: function(v) {
                                                Config.animations.preset = v;
                                                Config.save();
                                            }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Animation Speed Multiplier"
                                            from: 0.40; to: 2.00; stepSize: 0.05; decimals: 2; suffix: "x"
                                            value: Config.animations.speedMultiplier
                                            onMoved: function(v) { Config.animations.speedMultiplier = v; Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Hover Pop Scale"
                                            from: 1.00; to: 1.10; stepSize: 0.005; decimals: 3; suffix: "x"
                                            value: Config.animations.hoverScaleFactor
                                            onMoved: function(v) { Config.animations.hoverScaleFactor = v; Config.save(); }
                                        }
                                    }
                                }

                                GlassToggleTile {
                                    Layout.fillWidth: true
                                    title: "Gliding Active Workspace Pill"
                                    subtitle: "Continuously morph and glide the workspace highlight when switching"
                                    checked: Config.animations.workspacePillGlide
                                    onToggled: function(v) { Config.animations.workspacePillGlide = v; Config.save(); }
                                }

                                GlassToggleTile {
                                    Layout.fillWidth: true
                                    title: "Interactive Hover & Press Scale"
                                    subtitle: "Subtle tactile pop on buttons, pills, and tray icons"
                                    checked: Config.animations.hoverScale
                                    onToggled: function(v) { Config.animations.hoverScale = v; Config.save(); }
                                }

                                GlassToggleTile {
                                    Layout.fillWidth: true
                                    title: "Fluid Island & Width Transitions"
                                    subtitle: "Animate width smoothly when active window titles or media pills appear"
                                    checked: Config.animations.layoutTransitions
                                    onToggled: function(v) { Config.animations.layoutTransitions = v; Config.save(); }
                                }

                                // Interactive Animation Playground
                                GlassSurface {
                                    Layout.fillWidth: true
                                    tier: "elevated"
                                    radius: Theme.radiusMd
                                    implicitHeight: playgroundCol.implicitHeight + Theme.spaceMd * 2

                                    ColumnLayout {
                                        id: playgroundCol
                                        anchors.fill: parent
                                        anchors.margins: Theme.spaceMd
                                        spacing: Theme.spaceMd

                                        Text {
                                            text: "Animation Playground — Test Your Curve Live"
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontTitle
                                            font.weight: Font.DemiBold
                                            color: Theme.textPrimary
                                        }

                                        GlassSegmentedControl {
                                            id: playgroundSeg
                                            Layout.fillWidth: true
                                            currentValue: "1"
                                            options: [
                                                { value: "1", label: "Slot 1" },
                                                { value: "2", label: "Slot 2" },
                                                { value: "3", label: "Slot 3" },
                                                { value: "4", label: "Slot 4" },
                                                { value: "5", label: "Slot 5" }
                                            ]
                                            onSelected: function(v) { currentValue = v; }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: Theme.spaceMd

                                            GlassButton {
                                                text: "Bounce Pill"
                                                primary: true
                                                onClicked: {
                                                    const cur = parseInt(playgroundSeg.currentValue, 10);
                                                    playgroundSeg.currentValue = String(cur >= 5 ? 1 : cur + 2 > 5 ? 5 : cur + 2);
                                                }
                                            }

                                            GlassButton {
                                                text: "Test Bar Slide"
                                                onClicked: ShellState.toggleBar()
                                            }

                                            Item { Layout.fillWidth: true }

                                            GlassSwitch {
                                                id: demoSwitch
                                                checked: true
                                                onToggled: function(v) { checked = v; }
                                            }
                                        }
                                    }
                                }
                            }

                            // =============================================
                            // TAB 3: TOP BAR
                            // =============================================
                            ColumnLayout {
                                id: tabBar
                                anchors.left: parent.left
                                anchors.right: parent.right
                                visible: ShellState.settingsTab === 3
                                spacing: Theme.spaceMd

                                GlassSurface {
                                    Layout.fillWidth: true
                                    tier: "elevated"
                                    radius: Theme.radiusMd
                                    implicitHeight: barLayoutCol.implicitHeight + Theme.spaceMd * 2

                                    ColumnLayout {
                                        id: barLayoutCol
                                        anchors.fill: parent
                                        anchors.margins: Theme.spaceMd
                                        spacing: Theme.spaceMd

                                        Text {
                                            text: "Bar Layout & Dimensions"
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontTitle
                                            font.weight: Font.DemiBold
                                            color: Theme.textPrimary
                                        }

                                        GlassSegmentedControl {
                                            Layout.fillWidth: true
                                            currentValue: Config.bar.style
                                            options: [
                                                { value: "islands", label: "Islands" },
                                                { value: "floating", label: "Floating" },
                                                { value: "docked", label: "Docked" }
                                            ]
                                            onSelected: function(v) { Config.bar.style = v; Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Bar Height"
                                            from: 28; to: 52; stepSize: 1; decimals: 0; suffix: "px"
                                            value: Config.bar.height
                                            onMoved: function(v) { Config.bar.height = Math.round(v); Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Top Margin (Floating / Islands)"
                                            from: 0; to: 24; stepSize: 1; decimals: 0; suffix: "px"
                                            value: Config.bar.marginTop
                                            onMoved: function(v) { Config.bar.marginTop = Math.round(v); Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Horizontal Margin"
                                            from: 0; to: 32; stepSize: 1; decimals: 0; suffix: "px"
                                            value: Config.bar.marginHorizontal
                                            onMoved: function(v) { Config.bar.marginHorizontal = Math.round(v); Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Inner Horizontal Padding"
                                            from: 4; to: 22; stepSize: 1; decimals: 0; suffix: "px"
                                            value: Config.bar.paddingHorizontal
                                            onMoved: function(v) { Config.bar.paddingHorizontal = Math.round(v); Config.save(); }
                                        }
                                    }
                                }

                                GlassSurface {
                                    Layout.fillWidth: true
                                    tier: "elevated"
                                    radius: Theme.radiusMd
                                    implicitHeight: wsCol.implicitHeight + Theme.spaceMd * 2

                                    ColumnLayout {
                                        id: wsCol
                                        anchors.fill: parent
                                        anchors.margins: Theme.spaceMd
                                        spacing: Theme.spaceMd

                                        Text {
                                            text: "Workspaces"
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontTitle
                                            font.weight: Font.DemiBold
                                            color: Theme.textPrimary
                                        }

                                        GlassSegmentedControl {
                                            Layout.fillWidth: true
                                            currentValue: Config.bar.workspaceStyle
                                            options: [
                                                { value: "pills", label: "Pills" },
                                                { value: "numbers", label: "Numbers" },
                                                { value: "dots", label: "Dots" },
                                                { value: "roman", label: "Roman" }
                                            ]
                                            onSelected: function(v) { Config.bar.workspaceStyle = v; Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Visible Workspace Count"
                                            from: 4; to: 10; stepSize: 1; decimals: 0
                                            value: Config.bar.workspaceCount
                                            onMoved: function(v) { Config.bar.workspaceCount = Math.round(v); Config.save(); }
                                        }
                                    }
                                }

                                GlassToggleTile {
                                    Layout.fillWidth: true
                                    title: "Show Empty Workspaces"
                                    checked: Config.bar.showEmptyWorkspaces
                                    onToggled: function(v) { Config.bar.showEmptyWorkspaces = v; Config.save(); }
                                }

                                GlassToggleTile {
                                    Layout.fillWidth: true
                                    title: "Show Active Window Title"
                                    checked: Config.bar.showActiveWindow
                                    onToggled: function(v) { Config.bar.showActiveWindow = v; Config.save(); }
                                }

                                GlassToggleTile {
                                    Layout.fillWidth: true
                                    title: "Show Clock"
                                    checked: Config.bar.showClock
                                    onToggled: function(v) { Config.bar.showClock = v; Config.save(); }
                                }

                                GlassToggleTile {
                                    Layout.fillWidth: true
                                    title: "24-Hour Clock Format"
                                    checked: Config.bar.clock24h
                                    onToggled: function(v) { Config.bar.clock24h = v; Config.save(); }
                                }

                                GlassToggleTile {
                                    Layout.fillWidth: true
                                    title: "Show Seconds in Clock"
                                    checked: Config.bar.clockShowSeconds
                                    onToggled: function(v) { Config.bar.clockShowSeconds = v; Config.save(); }
                                }

                                GlassToggleTile {
                                    Layout.fillWidth: true
                                    title: "Show Date Beside Clock"
                                    checked: Config.bar.clockShowDate
                                    onToggled: function(v) { Config.bar.clockShowDate = v; Config.save(); }
                                }

                                GlassToggleTile {
                                    Layout.fillWidth: true
                                    title: "Show Active Media Pill (MPRIS)"
                                    checked: Config.bar.showMedia
                                    onToggled: function(v) { Config.bar.showMedia = v; Config.save(); }
                                }

                                GlassToggleTile {
                                    Layout.fillWidth: true
                                    title: "Show System Tray"
                                    checked: Config.bar.showTray
                                    onToggled: function(v) { Config.bar.showTray = v; Config.save(); }
                                }

                                GlassToggleTile {
                                    Layout.fillWidth: true
                                    title: "Show Audio & Mic Status Icons (PipeWire)"
                                    checked: Config.bar.showAudio
                                    onToggled: function(v) { Config.bar.showAudio = v; Config.save(); }
                                }
                            }

                            // =============================================
                            // TAB 4: OVERVIEW HUB (CLOCK DROPDOWN)
                            // =============================================
                            ColumnLayout {
                                id: tabDash
                                anchors.left: parent.left
                                anchors.right: parent.right
                                visible: ShellState.settingsTab === 4
                                spacing: Theme.spaceMd

                                GlassToggleTile {
                                    Layout.fillWidth: true
                                    title: "Enable Clock Overview Hub"
                                    subtitle: "Drop down the multi-tab Dashboard, Media, Performance, Weather & Quick Hub panel"
                                    checked: Config.dashboard.enabled
                                    onToggled: function(v) { Config.dashboard.enabled = v; Config.save(); }
                                }

                                GlassToggleTile {
                                    Layout.fillWidth: true
                                    title: "Open on Clock Hover"
                                    subtitle: "Hover over the date/clock to peek; click clock to pin open"
                                    checked: Config.dashboard.openOnHover
                                    onToggled: function(v) { Config.dashboard.openOnHover = v; Config.save(); }
                                }

                                GlassToggleTile {
                                    Layout.fillWidth: true
                                    title: "Attached Bar Connector"
                                    subtitle: "Nestle tightly under the bar with a top accent lip"
                                    checked: Config.dashboard.attachedStyle
                                    onToggled: function(v) { Config.dashboard.attachedStyle = v; Config.save(); }
                                }

                                GlassSurface {
                                    Layout.fillWidth: true
                                    tier: "elevated"
                                    radius: Theme.radiusMd
                                    implicitHeight: dashSizeCol.implicitHeight + Theme.spaceMd * 2

                                    ColumnLayout {
                                        id: dashSizeCol
                                        anchors.fill: parent
                                        anchors.margins: Theme.spaceMd
                                        spacing: Theme.spaceMd

                                        Text {
                                            text: "Dimensions & Hover Timing"
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontTitle
                                            font.weight: Font.DemiBold
                                            color: Theme.textPrimary
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Overview Width"
                                            from: 680; to: 1120; stepSize: 10; decimals: 0; suffix: "px"
                                            value: Config.dashboard.width
                                            onMoved: function(v) { Config.dashboard.width = Math.round(v); Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Overview Height"
                                            from: 380; to: 620; stepSize: 10; decimals: 0; suffix: "px"
                                            value: Config.dashboard.height
                                            onMoved: function(v) { Config.dashboard.height = Math.round(v); Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Gap Below Top Bar"
                                            from: 0; to: 20; stepSize: 1; decimals: 0; suffix: "px"
                                            value: Config.dashboard.topGap
                                            onMoved: function(v) { Config.dashboard.topGap = Math.round(v); Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Hover Open Delay"
                                            from: 20; to: 400; stepSize: 10; decimals: 0; suffix: "ms"
                                            value: Config.dashboard.hoverOpenDelay
                                            onMoved: function(v) { Config.dashboard.hoverOpenDelay = Math.round(v); Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Hover Close Grace Delay"
                                            from: 100; to: 800; stepSize: 20; decimals: 0; suffix: "ms"
                                            value: Config.dashboard.hoverCloseDelay
                                            onMoved: function(v) { Config.dashboard.hoverCloseDelay = Math.round(v); Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Performance Telemetry Poll Rate"
                                            from: 800; to: 5000; stepSize: 100; decimals: 0; suffix: "ms"
                                            value: Config.dashboard.pollIntervalMs
                                            onMoved: function(v) { Config.dashboard.pollIntervalMs = Math.round(v); Config.save(); }
                                        }
                                    }
                                }

                                GlassSurface {
                                    Layout.fillWidth: true
                                    tier: "elevated"
                                    radius: Theme.radiusMd
                                    implicitHeight: dashWeatherCol.implicitHeight + Theme.spaceMd * 2

                                    ColumnLayout {
                                        id: dashWeatherCol
                                        anchors.fill: parent
                                        anchors.margins: Theme.spaceMd
                                        spacing: Theme.spaceMd

                                        Text {
                                            text: "Weather Preferences"
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontTitle
                                            font.weight: Font.DemiBold
                                            color: Theme.textPrimary
                                        }

                                        GlassTextField {
                                            Layout.fillWidth: true
                                            text: Config.dashboard.weatherLocation
                                            placeholder: "City name (leave empty for automatic IP location)"
                                            onSubmitted: function(v) {
                                                Config.dashboard.weatherLocation = v.trim();
                                                Config.save();
                                            }
                                            onEditingFinished: function(v) {
                                                const clean = v.trim();
                                                if (clean !== Config.dashboard.weatherLocation) {
                                                    Config.dashboard.weatherLocation = clean;
                                                    Config.save();
                                                }
                                            }
                                            onCleared: {
                                                Config.dashboard.weatherLocation = "";
                                                Config.save();
                                            }
                                        }

                                        GlassSegmentedControl {
                                            Layout.fillWidth: true
                                            currentValue: Config.dashboard.weatherUnit
                                            options: [
                                                { value: "C", label: "Celsius (°C)" },
                                                { value: "F", label: "Fahrenheit (°F)" }
                                            ]
                                            onSelected: function(v) {
                                                Config.dashboard.weatherUnit = v;
                                                Config.save();
                                            }
                                        }
                                    }
                                }

                                GlassSurface {
                                    Layout.fillWidth: true
                                    tier: "elevated"
                                    radius: Theme.radiusMd
                                    implicitHeight: ccSizeCol.implicitHeight + Theme.spaceMd * 2

                                    ColumnLayout {
                                        id: ccSizeCol
                                        anchors.fill: parent
                                        anchors.margins: Theme.spaceMd
                                        spacing: Theme.spaceMd

                                        Text {
                                            text: "Right Control Center Sidebar"
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontTitle
                                            font.weight: Font.DemiBold
                                            color: Theme.textPrimary
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Sidebar Width"
                                            from: 340; to: 520; stepSize: 8; decimals: 0; suffix: "px"
                                            value: Config.controlCenter.width
                                            onMoved: function(v) { Config.controlCenter.width = Math.round(v); Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Sidebar Height"
                                            from: 520; to: 900; stepSize: 10; decimals: 0; suffix: "px"
                                            value: Config.controlCenter.height
                                            onMoved: function(v) { Config.controlCenter.height = Math.round(v); Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Top Gap Below Bar"
                                            from: 0; to: 20; stepSize: 1; decimals: 0; suffix: "px"
                                            value: Config.controlCenter.topGap
                                            onMoved: function(v) { Config.controlCenter.topGap = Math.round(v); Config.save(); }
                                        }
                                    }
                                }

                                GlassSurface {
                                    Layout.fillWidth: true
                                    tier: "elevated"
                                    radius: Theme.radiusMd
                                    implicitHeight: notifCfgCol.implicitHeight + Theme.spaceMd * 2

                                    ColumnLayout {
                                        id: notifCfgCol
                                        anchors.fill: parent
                                        anchors.margins: Theme.spaceMd
                                        spacing: Theme.spaceMd

                                        Text {
                                            text: "Floating Notification Toasts"
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontTitle
                                            font.weight: Font.DemiBold
                                            color: Theme.textPrimary
                                        }

                                        GlassToggleTile {
                                            Layout.fillWidth: true
                                            title: "Enable Floating Popups"
                                            subtitle: "Show frosted notification toasts on the focused monitor (always saved to Control Center)"
                                            checked: Config.notifications.enabled
                                            onToggled: function(v) { Config.notifications.enabled = v; Config.save(); }
                                        }

                                        GlassToggleTile {
                                            Layout.fillWidth: true
                                            title: "Show Timeout Progress Bar"
                                            checked: Config.notifications.showProgressBar
                                            onToggled: function(v) { Config.notifications.showProgressBar = v; Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Toast Width"
                                            from: 280; to: 480; stepSize: 8; decimals: 0; suffix: "px"
                                            value: Config.notifications.toastWidth
                                            onMoved: function(v) { Config.notifications.toastWidth = Math.round(v); Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Default Auto-Hide Timeout"
                                            from: 2000; to: 12000; stepSize: 500; decimals: 0; suffix: "ms"
                                            value: Config.notifications.defaultTimeoutMs
                                            onMoved: function(v) { Config.notifications.defaultTimeoutMs = Math.round(v); Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Max Simultaneous Toasts"
                                            from: 1; to: 6; stepSize: 1; decimals: 0
                                            value: Config.notifications.maxVisibleToasts
                                            onMoved: function(v) { Config.notifications.maxVisibleToasts = Math.round(v); Config.save(); }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: Theme.spaceSm

                                            GlassButton {
                                                Layout.fillWidth: true
                                                compact: true
                                                primary: true
                                                text: "Send Test Toast"
                                                onClicked: NotifService.sendTest(false)
                                            }

                                            GlassButton {
                                                Layout.fillWidth: true
                                                compact: true
                                                danger: true
                                                text: "Send Critical Alert"
                                                onClicked: NotifService.sendTest(true)
                                            }
                                        }
                                    }
                                }

                                GlassSurface {
                                    Layout.fillWidth: true
                                    tier: "elevated"
                                    radius: Theme.radiusMd
                                    implicitHeight: ovCfgCol.implicitHeight + Theme.spaceMd * 2

                                    ColumnLayout {
                                        id: ovCfgCol
                                        anchors.fill: parent
                                        anchors.margins: Theme.spaceMd
                                        spacing: Theme.spaceMd

                                        Text {
                                            text: "App Launcher & Live Workspace Overview"
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontTitle
                                            font.weight: Font.DemiBold
                                            color: Theme.textPrimary
                                        }

                                        GlassToggleTile {
                                            Layout.fillWidth: true
                                            title: "Real-Time Live Window Previews"
                                            subtitle: "Stream live Screencopy frames of every window across workspaces"
                                            checked: Config.overview.livePreview
                                            onToggled: function(v) { Config.overview.livePreview = v; Config.save(); }
                                        }

                                        GlassToggleTile {
                                            Layout.fillWidth: true
                                            title: "Centered App Icons on Previews"
                                            checked: Config.overview.showAppIcons
                                            onToggled: function(v) { Config.overview.showAppIcons = v; Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Workspace Grid Columns"
                                            from: 3; to: 6; stepSize: 1; decimals: 0
                                            value: Config.overview.columns
                                            onMoved: function(v) { Config.overview.columns = Math.round(v); Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Workspace Grid Rows"
                                            from: 1; to: 3; stepSize: 1; decimals: 0
                                            value: Config.overview.rows
                                            onMoved: function(v) { Config.overview.rows = Math.round(v); Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Overview Grid Width"
                                            from: 0.55; to: 0.96; stepSize: 0.02; decimals: 2
                                            value: Config.overview.widthFraction
                                            onMoved: function(v) { Config.overview.widthFraction = v; Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Search Pill Width"
                                            from: 380; to: 760; stepSize: 10; decimals: 0; suffix: "px"
                                            value: Config.overview.searchWidth
                                            onMoved: function(v) { Config.overview.searchWidth = Math.round(v); Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Backdrop Scrim Dimming"
                                            from: 0.0; to: 0.65; stepSize: 0.02; decimals: 2
                                            value: Config.overview.scrimOpacity
                                            onMoved: function(v) { Config.overview.scrimOpacity = v; Config.save(); }
                                        }
                                    }
                                }

                                GlassSurface {
                                    Layout.fillWidth: true
                                    tier: "elevated"
                                    radius: Theme.radiusMd
                                    implicitHeight: pmCfgCol.implicitHeight + Theme.spaceMd * 2

                                    ColumnLayout {
                                        id: pmCfgCol
                                        anchors.fill: parent
                                        anchors.margins: Theme.spaceMd
                                        spacing: Theme.spaceMd

                                        Text {
                                            text: "Fullscreen Power Menu"
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontTitle
                                            font.weight: Font.DemiBold
                                            color: Theme.textPrimary
                                        }

                                        GlassToggleTile {
                                            Layout.fillWidth: true
                                            title: "Confirm Destructive Actions"
                                            subtitle: "Require a second click / Enter for Power Off, Reboot, BIOS, Hibernate & Logout"
                                            checked: Config.powerMenu.confirmDestructive
                                            onToggled: function(v) { Config.powerMenu.confirmDestructive = v; Config.save(); }
                                        }

                                        GlassToggleTile {
                                            Layout.fillWidth: true
                                            title: "Show Hero Clock Above Tiles"
                                            checked: Config.powerMenu.showClock
                                            onToggled: function(v) { Config.powerMenu.showClock = v; Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Power Tile Width"
                                            from: 140; to: 250; stepSize: 4; decimals: 0; suffix: "px"
                                            value: Config.powerMenu.tileWidth
                                            onMoved: function(v) { Config.powerMenu.tileWidth = Math.round(v); Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Power Tile Height"
                                            from: 120; to: 220; stepSize: 4; decimals: 0; suffix: "px"
                                            value: Config.powerMenu.tileHeight
                                            onMoved: function(v) { Config.powerMenu.tileHeight = Math.round(v); Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Fullscreen Blur Scrim Opacity"
                                            from: 0.15; to: 0.85; stepSize: 0.02; decimals: 2
                                            value: Config.powerMenu.scrimOpacity
                                            onMoved: function(v) { Config.powerMenu.scrimOpacity = v; Config.save(); }
                                        }

                                        GlassButton {
                                            Layout.fillWidth: true
                                            compact: true
                                            primary: true
                                            text: "Preview Power Menu"
                                            onClicked: ShellState.openPowerMenu(null)
                                        }
                                    }
                                }

                                GlassSurface {
                                    Layout.fillWidth: true
                                    tier: "elevated"
                                    radius: Theme.radiusMd
                                    implicitHeight: osdCfgCol.implicitHeight + Theme.spaceMd * 2

                                    ColumnLayout {
                                        id: osdCfgCol
                                        anchors.fill: parent
                                        anchors.margins: Theme.spaceMd
                                        spacing: Theme.spaceMd

                                        Text {
                                            text: "On-Screen Display (Volume & Mic OSD)"
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontTitle
                                            font.weight: Font.DemiBold
                                            color: Theme.textPrimary
                                        }

                                        GlassToggleTile {
                                            Layout.fillWidth: true
                                            title: "Enable Floating Volume / Mic OSD"
                                            checked: Config.osd.enabled
                                            onToggled: function(v) { Config.osd.enabled = v; Config.save(); }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "OSD Auto-Hide Duration"
                                            from: 600; to: 4000; stepSize: 100; decimals: 0; suffix: "ms"
                                            value: Config.osd.timeoutMs
                                            onMoved: function(v) { Config.osd.timeoutMs = Math.round(v); Config.save(); }
                                        }
                                    }
                                }
                            }

                            // =============================================
                            // TAB 5: TYPOGRAPHY & CONFIG
                            // =============================================
                            ColumnLayout {
                                id: tabTypo
                                anchors.left: parent.left
                                anchors.right: parent.right
                                visible: ShellState.settingsTab === 5
                                spacing: Theme.spaceMd

                                GlassSurface {
                                    Layout.fillWidth: true
                                    tier: "elevated"
                                    radius: Theme.radiusMd
                                    implicitHeight: typoCol.implicitHeight + Theme.spaceMd * 2

                                    ColumnLayout {
                                        id: typoCol
                                        anchors.fill: parent
                                        anchors.margins: Theme.spaceMd
                                        spacing: Theme.spaceMd

                                        Text {
                                            text: "Font Families & Scale"
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontTitle
                                            font.weight: Font.DemiBold
                                            color: Theme.textPrimary
                                        }

                                        Text {
                                            text: "UI Sans Font"
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontCaption
                                            color: Theme.textSecondary
                                        }

                                        Flow {
                                            Layout.fillWidth: true
                                            spacing: Theme.spaceSm

                                            Repeater {
                                                model: ["Adwaita Sans", "Inter", "DejaVu Sans", "Liberation Sans"]
                                                GlassButton {
                                                    required property string modelData
                                                    compact: true
                                                    text: modelData
                                                    active: Config.typography.fontSans === modelData
                                                    onClicked: {
                                                        Config.typography.fontSans = modelData;
                                                        Config.save();
                                                    }
                                                }
                                            }
                                        }

                                        GlassTextField {
                                            Layout.fillWidth: true
                                            text: Config.typography.fontSans
                                            placeholder: "Any installed font family..."
                                            onSubmitted: function(v) {
                                                const clean = v.trim();
                                                if (clean.length > 0) {
                                                    Config.typography.fontSans = clean;
                                                    Config.save();
                                                }
                                            }
                                            onEditingFinished: function(v) {
                                                const clean = v.trim();
                                                if (clean.length > 0 && clean !== Config.typography.fontSans) {
                                                    Config.typography.fontSans = clean;
                                                    Config.save();
                                                }
                                            }
                                        }

                                        Text {
                                            text: "Monospace Font (Clock / Numbers)"
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontCaption
                                            color: Theme.textSecondary
                                        }

                                        Flow {
                                            Layout.fillWidth: true
                                            spacing: Theme.spaceSm

                                            Repeater {
                                                model: ["Adwaita Mono", "JetBrainsMono Nerd Font", "DejaVu Sans Mono", "Liberation Mono"]
                                                GlassButton {
                                                    required property string modelData
                                                    compact: true
                                                    text: modelData
                                                    active: Config.typography.fontMono === modelData
                                                    onClicked: {
                                                        Config.typography.fontMono = modelData;
                                                        Config.save();
                                                    }
                                                }
                                            }
                                        }

                                        GlassTextField {
                                            Layout.fillWidth: true
                                            monospace: true
                                            text: Config.typography.fontMono
                                            placeholder: "Any installed monospace font..."
                                            onSubmitted: function(v) {
                                                const clean = v.trim();
                                                if (clean.length > 0) {
                                                    Config.typography.fontMono = clean;
                                                    Config.save();
                                                }
                                            }
                                            onEditingFinished: function(v) {
                                                const clean = v.trim();
                                                if (clean.length > 0 && clean !== Config.typography.fontMono) {
                                                    Config.typography.fontMono = clean;
                                                    Config.save();
                                                }
                                            }
                                        }

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            label: "Global Font Scale"
                                            from: 0.85; to: 1.35; stepSize: 0.05; decimals: 2; suffix: "x"
                                            value: Config.typography.fontScale
                                            onMoved: function(v) { Config.typography.fontScale = v; Config.save(); }
                                        }
                                    }
                                }

                                GlassSurface {
                                    Layout.fillWidth: true
                                    tier: "elevated"
                                    radius: Theme.radiusMd
                                    implicitHeight: cfgInfo.implicitHeight + Theme.spaceMd * 2

                                    ColumnLayout {
                                        id: cfgInfo
                                        anchors.fill: parent
                                        anchors.margins: Theme.spaceMd
                                        spacing: Theme.spaceSm

                                        Text {
                                            text: "Live Configuration File"
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontTitle
                                            font.weight: Font.DemiBold
                                            color: Theme.textPrimary
                                        }

                                        Text {
                                            text: Config.configPath
                                            font.family: Theme.fontMono
                                            font.pixelSize: Theme.fontCaption
                                            color: Theme.accent
                                            elide: Text.ElideMiddle
                                            Layout.fillWidth: true
                                        }

                                        Text {
                                            text: "Changes auto-save atomically and hot-reload if edited directly on disk."
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontCaption
                                            color: Theme.textSecondary
                                            wrapMode: Text.WordWrap
                                            Layout.fillWidth: true
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    }
}
