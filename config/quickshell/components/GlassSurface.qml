import QtQuick
import "../theme"

Rectangle {
    id: root

    // "bar" | "panel" | "elevated" | "pill" | "solid" | "accent"
    property string tier: "panel"
    property bool highlighted: false
    property bool interactive: false
    property bool hovered: false
    property bool pressed: false

    radius: tier === "pill" ? Theme.radiusFull
          : tier === "elevated" ? Theme.radiusMd
          : Theme.radiusLg

    color: {
        if (tier === "accent")
            return pressed ? Theme.mix(Theme.accent, Theme.textPrimary, 0.12)
                 : hovered ? Theme.mix(Theme.accent, Theme.textPrimary, 0.06)
                 : Theme.accent;
        if (pressed && interactive)
            return Theme.surfacePressed;
        if (highlighted)
            return Theme.accentSoft;
        if (hovered && interactive)
            return Theme.surfaceHover;
        if (tier === "bar")
            return Theme.surfaceBar;
        if (tier === "solid")
            return Theme.surfaceSolid;
        if (tier === "elevated" || tier === "pill")
            return Theme.surfaceElevated;
        return Theme.surfacePanel;
    }

    border.width: Theme.borderWidth
    border.color: {
        if (tier === "accent")
            return Theme.withAlpha(Theme.accent, 0.85);
        if (highlighted)
            return Theme.accentBorder;
        if (hovered && interactive)
            return Theme.borderStrong;
        return Theme.borderSubtle;
    }

    Behavior on color {
        ColorAnimation {
            duration: Animations.fast
            easing.type: Animations.activeEasingType
            easing.bezierCurve: Animations.activeCurve
        }
    }

    Behavior on border.color {
        ColorAnimation {
            duration: Animations.fast
            easing.type: Animations.activeEasingType
            easing.bezierCurve: Animations.activeCurve
        }
    }

    Behavior on radius {
        NumberAnimation {
            duration: Animations.normal
            easing.type: Animations.activeEasingType
            easing.bezierCurve: Animations.spatialCurve
        }
    }
}
