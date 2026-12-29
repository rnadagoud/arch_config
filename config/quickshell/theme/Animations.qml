pragma Singleton

import QtQuick
import Quickshell
import "../config"

Singleton {
    id: anim

    readonly property bool enabled: Config.animations.enabled && !Config.animationsSuppressed && Config.animations.preset !== "instant"
    readonly property real speed: Math.max(0.25, Config.animations.speedMultiplier)

    function ms(baseMs: int): int {
        if (!enabled)
            return 0;
        return Math.max(16, Math.round(baseMs / speed));
    }

    // Scaled duration tiers
    readonly property int instant: ms(95)
    readonly property int fast: ms(175)
    readonly property int normal: ms(290)
    readonly property int expressive: ms(410)
    readonly property int slow: ms(520)

    // Expressive Bezier Splines (Qt6 Easing.BezierSpline format: [x1, y1, x2, y2, 1, 1])
    // Inspired by Material 3 Expressive, Caelestia, and end-4 fluid motion
    readonly property var curveEmphasizedDecel: [0.05, 0.70, 0.10, 1.00, 1.0, 1.0]
    readonly property var curveEmphasizedStd:   [0.20, 0.00, 0.00, 1.00, 1.0, 1.0]
    readonly property var curveOvershoot:       [0.34, 1.38, 0.64, 1.00, 1.0, 1.0]
    readonly property var curveSnappy:          [0.16, 1.00, 0.30, 1.00, 1.0, 1.0]
    readonly property var curveSmooth:          [0.40, 0.00, 0.20, 1.00, 1.0, 1.0]

    readonly property int activeEasingType: {
        if (!enabled)
            return Easing.Linear;
        return Easing.BezierSpline;
    }

    readonly property var activeCurve: {
        const p = Config.animations.preset;
        if (p === "springy")
            return curveOvershoot;
        if (p === "snappy")
            return curveSnappy;
        if (p === "smooth")
            return curveSmooth;
        return curveEmphasizedDecel;
    }

    readonly property var spatialCurve: {
        const p = Config.animations.preset;
        if (p === "springy")
            return curveOvershoot;
        if (p === "snappy")
            return curveSnappy;
        if (p === "smooth")
            return curveSmooth;
        return curveEmphasizedStd;
    }

    // Spring parameters for QML SpringAnimation
    readonly property real springStrength: Config.animations.springStrength * speed
    readonly property real springDamping: Config.animations.springDamping

    // Hover scale helpers
    readonly property bool hoverScaleEnabled: enabled && Config.animations.hoverScale
    readonly property real hoverScale: hoverScaleEnabled ? Config.animations.hoverScaleFactor : 1.0
    readonly property real pressScale: hoverScaleEnabled ? 0.96 : 1.0
}
