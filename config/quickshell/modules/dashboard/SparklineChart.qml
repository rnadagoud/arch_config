import QtQuick
import "../../theme"

Item {
    id: root

    property var values: [0, 0]
    property real maxValue: 100
    property bool autoScale: false
    property color lineColor: Theme.accent
    property real fillAlpha: 0.22

    function schedulePaint(): void {
        if (visible && canvas.width > 4 && canvas.height > 4)
            canvas.requestPaint();
    }

    onVisibleChanged: schedulePaint()
    onValuesChanged: schedulePaint()
    onLineColorChanged: schedulePaint()
    onWidthChanged: schedulePaint()
    onHeightChanged: schedulePaint()

    Connections {
        target: Theme
        function onTextPrimaryChanged(): void { root.schedulePaint(); }
        function onIsDarkChanged(): void { root.schedulePaint(); }
    }

    Canvas {
        id: canvas
        anchors.fill: parent
        antialiasing: true

        onPaint: {
            const ctx = getContext("2d");
            const w = width;
            const h = height;
            ctx.clearRect(0, 0, w, h);

            if (w <= 4 || h <= 4)
                return;

            // Subtle reference gridlines
            ctx.strokeStyle = Qt.rgba(Theme.textPrimary.r, Theme.textPrimary.g, Theme.textPrimary.b, 0.06);
            ctx.lineWidth = 1;
            for (let g = 1; g <= 2; g++) {
                const gy = Math.round((h / 3) * g) + 0.5;
                ctx.beginPath();
                ctx.moveTo(0, gy);
                ctx.lineTo(w, gy);
                ctx.stroke();
            }

            const pts = root.values;
            if (!pts || pts.length < 2)
                return;

            let ceilVal = root.maxValue;
            if (root.autoScale) {
                let m = 1024;
                for (let i = 0; i < pts.length; i++)
                    if (pts[i] > m) m = pts[i];
                ceilVal = m * 1.15;
            }
            if (ceilVal <= 0)
                ceilVal = 100;

            const padY = 4;
            const drawH = h - padY * 2;
            const stepX = w / (pts.length - 1);

            const coords = [];
            for (let i = 0; i < pts.length; i++) {
                const norm = Math.max(0, Math.min(1, (pts[i] || 0) / ceilVal));
                coords.push({
                    x: i * stepX,
                    y: padY + drawH * (1.0 - norm)
                });
            }

            // Area fill gradient
            const grad = ctx.createLinearGradient(0, 0, 0, h);
            grad.addColorStop(0.0, Qt.rgba(root.lineColor.r, root.lineColor.g, root.lineColor.b, root.fillAlpha));
            grad.addColorStop(1.0, Qt.rgba(root.lineColor.r, root.lineColor.g, root.lineColor.b, 0.01));

            ctx.beginPath();
            ctx.moveTo(coords[0].x, h);
            ctx.lineTo(coords[0].x, coords[0].y);
            for (let i = 1; i < coords.length; i++) {
                const prev = coords[i - 1];
                const cur = coords[i];
                const cx = (prev.x + cur.x) * 0.5;
                ctx.bezierCurveTo(cx, prev.y, cx, cur.y, cur.x, cur.y);
            }
            ctx.lineTo(coords[coords.length - 1].x, h);
            ctx.closePath();
            ctx.fillStyle = grad;
            ctx.fill();

            // Crisp line stroke
            ctx.beginPath();
            ctx.moveTo(coords[0].x, coords[0].y);
            for (let i = 1; i < coords.length; i++) {
                const prev = coords[i - 1];
                const cur = coords[i];
                const cx = (prev.x + cur.x) * 0.5;
                ctx.bezierCurveTo(cx, prev.y, cx, cur.y, cur.x, cur.y);
            }
            ctx.strokeStyle = root.lineColor;
            ctx.lineWidth = 2;
            ctx.stroke();

            // Glowing live head dot
            const last = coords[coords.length - 1];
            ctx.beginPath();
            ctx.arc(last.x - 1, last.y, 3, 0, Math.PI * 2);
            ctx.fillStyle = root.lineColor;
            ctx.fill();
        }
    }
}
