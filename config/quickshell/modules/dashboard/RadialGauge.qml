import QtQuick
import "../../theme"

Item {
    id: root

    property real value: 0        // 0..100
    property string label: ""
    property string sublabel: ""
    property color ringColor: Theme.accent
    property int ringSize: 74

    property real animatedValue: Math.max(0, Math.min(100, value))

    function schedulePaint(): void {
        if (visible && arcCanvas.width > 12 && arcCanvas.height > 12)
            arcCanvas.requestPaint();
    }

    Behavior on animatedValue {
        NumberAnimation {
            duration: Animations.expressive
            easing.type: Animations.activeEasingType
            easing.bezierCurve: Animations.activeCurve
        }
    }

    onVisibleChanged: schedulePaint()
    onAnimatedValueChanged: schedulePaint()
    onRingColorChanged: schedulePaint()
    onRingSizeChanged: schedulePaint()

    Connections {
        target: Theme
        function onTextPrimaryChanged(): void { root.schedulePaint(); }
        function onIsDarkChanged(): void { root.schedulePaint(); }
    }

    implicitWidth: ringSize
    implicitHeight: ringSize + 22

    Item {
        id: ringBox
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.ringSize
        height: root.ringSize

        Canvas {
            id: arcCanvas
            anchors.fill: parent
            antialiasing: true

            onWidthChanged: root.schedulePaint()
            onHeightChanged: root.schedulePaint()

            onPaint: {
                const ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);

                const cx = width / 2;
                const cy = height / 2;
                const strokeW = 6;
                const radius = Math.min(cx, cy) - strokeW;
                if (radius <= 2)
                    return;

                const startA = Math.PI * 0.75;
                const sweepFull = Math.PI * 1.5;

                // Track
                ctx.beginPath();
                ctx.arc(cx, cy, radius, startA, startA + sweepFull, false);
                ctx.strokeStyle = Qt.rgba(Theme.textPrimary.r, Theme.textPrimary.g, Theme.textPrimary.b, 0.11);
                ctx.lineWidth = strokeW;
                ctx.lineCap = "round";
                ctx.stroke();

                // Active arc
                const frac = Math.max(0.01, Math.min(1.0, root.animatedValue / 100.0));
                ctx.beginPath();
                ctx.arc(cx, cy, radius, startA, startA + sweepFull * frac, false);
                ctx.strokeStyle = root.ringColor;
                ctx.lineWidth = strokeW;
                ctx.lineCap = "round";
                ctx.stroke();
            }
        }

        Column {
            anchors.centerIn: parent
            spacing: 0

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: `${Math.round(root.value)}%`
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontBody
                font.weight: Font.Bold
                color: Theme.textPrimary
            }

            Text {
                visible: root.sublabel.length > 0
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.sublabel
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontMicro - 1
                color: Theme.textMuted
            }
        }
    }

    Text {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.label
        font.family: Theme.fontSans
        font.pixelSize: Theme.fontCaption
        font.weight: Font.Medium
        color: Theme.textSecondary
    }
}
