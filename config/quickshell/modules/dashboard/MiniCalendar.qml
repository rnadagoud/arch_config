import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../theme"
import "../../services"
import "../../components"

GlassSurface {
    id: root

    tier: "elevated"
    radius: Theme.radiusMd
    clip: true

    // Updates at hour/midnight rollover while Dashboard is open (zero idle cost when closed)
    SystemClock {
        id: dayClock
        precision: SystemClock.Hours
        enabled: ShellState.dashboardOpen
    }

    readonly property date todayObj: dayClock.date
    readonly property int todayYear: todayObj.getFullYear()
    readonly property int todayMonth: todayObj.getMonth()
    readonly property int todayDay: todayObj.getDate()

    property int viewYear: new Date().getFullYear()
    property int viewMonth: new Date().getMonth() // 0..11

    readonly property var monthNames: [
        "Jan", "Feb", "Mar", "Apr", "May", "Jun",
        "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
    ]
    readonly property var dayHeaders: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

    readonly property bool isCurrentMonth: viewYear === todayYear && viewMonth === todayMonth

    function stepMonth(delta: int): void {
        let m = viewMonth + delta;
        let y = viewYear;
        if (m < 0) {
            m = 11;
            y -= 1;
        } else if (m > 11) {
            m = 0;
            y += 1;
        }
        viewYear = y;
        viewMonth = m;
    }

    function goToday(): void {
        const now = new Date();
        viewYear = now.getFullYear();
        viewMonth = now.getMonth();
    }

    readonly property var calendarCells: {
        const y = viewYear;
        const m = viewMonth;
        const todayY = todayYear;
        const todayM = todayMonth;
        const todayD = todayDay;

        const firstDayJs = new Date(y, m, 1).getDay(); // 0=Sun..6=Sat
        const offset = (firstDayJs + 6) % 7;           // Monday-first 0..6
        const daysInMonth = new Date(y, m + 1, 0).getDate();
        const daysInPrev = new Date(y, m, 0).getDate();

        const cells = [];
        for (let i = 0; i < 42; i++) {
            let dayNum = 0;
            let inMonth = false;
            let isToday = false;

            if (i < offset) {
                dayNum = daysInPrev - offset + i + 1;
            } else if (i < offset + daysInMonth) {
                dayNum = i - offset + 1;
                inMonth = true;
                isToday = (y === todayY && m === todayM && dayNum === todayD);
            } else {
                dayNum = i - offset - daysInMonth + 1;
            }

            cells.push({ day: dayNum, inMonth: inMonth, isToday: isToday });
        }
        return cells;
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.spaceMd
        spacing: Theme.spaceSm

        // Month Header
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 28
            spacing: Theme.spaceXs

            Text {
                text: `${root.monthNames[root.viewMonth]} ${root.viewYear}`
                font.family: Theme.fontSans
                font.pixelSize: Theme.fontTitle
                font.weight: Font.DemiBold
                color: Theme.textPrimary
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideRight
            }

            GlassButton {
                visible: !root.isCurrentMonth
                compact: true
                text: "Now"
                onClicked: root.goToday()
            }

            GlassButton {
                compact: true
                iconText: "‹"
                onClicked: root.stepMonth(-1)
            }

            GlassButton {
                compact: true
                iconText: "›"
                onClicked: root.stepMonth(1)
            }
        }

        // Subtle divider
        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Theme.borderSubtle
        }

        // Exact-width 7-column weekday header
        Item {
            id: headerStrip
            Layout.fillWidth: true
            Layout.preferredHeight: 20

            readonly property real colW: width / 7.0

            Repeater {
                model: root.dayHeaders

                Text {
                    required property string modelData
                    required property int index

                    x: Math.floor(index * headerStrip.colW)
                    width: Math.floor(headerStrip.colW)
                    height: parent.height
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: modelData
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontMicro
                    font.weight: Font.DemiBold
                    color: (index >= 5) ? Theme.accent : Theme.textMuted
                    opacity: (index >= 5) ? 0.75 : 1.0
                }
            }
        }

        // Exact-width 7x6 day cells (zero GridLayout drift or overlap)
        Item {
            id: dayGrid
            Layout.fillWidth: true
            Layout.fillHeight: true

            readonly property real colW: width / 7.0
            readonly property real rowH: height / 6.0

            Repeater {
                model: root.calendarCells

                Item {
                    id: cellSlot
                    required property var modelData
                    required property int index

                    readonly property int col: index % 7
                    readonly property int row: Math.floor(index / 7)

                    x: Math.floor(col * dayGrid.colW)
                    y: Math.floor(row * dayGrid.rowH)
                    width: Math.floor(dayGrid.colW)
                    height: Math.floor(dayGrid.rowH)

                    Rectangle {
                        readonly property real pillSize: Math.min(parent.width - 3, parent.height - 3, 30)
                        anchors.centerIn: parent
                        width: pillSize
                        height: pillSize
                        radius: cellSlot.modelData.isToday ? pillSize / 2 : Theme.radiusSm
                        color: cellSlot.modelData.isToday ? Theme.accent
                             : cellMouse.containsMouse && cellSlot.modelData.inMonth ? Theme.surfaceHover
                             : "transparent"

                        Behavior on color {
                            ColorAnimation { duration: Animations.instant }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: String(cellSlot.modelData.day)
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontCaption
                            font.weight: cellSlot.modelData.isToday ? Font.Bold : Font.Medium
                            color: cellSlot.modelData.isToday ? Theme.textOnAccent
                                 : cellSlot.modelData.inMonth ? Theme.textPrimary
                                 : Theme.textMuted
                            opacity: cellSlot.modelData.inMonth ? 1.0 : 0.42
                        }
                    }

                    MouseArea {
                        id: cellMouse
                        anchors.fill: parent
                        hoverEnabled: true
                    }
                }
            }
        }
    }
}
