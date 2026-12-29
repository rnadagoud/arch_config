import QtQuick
import QtQuick.Layouts
import "../theme"

GlassSurface {
    id: root

    property string title: ""
    property string subtitle: ""
    property bool checked: false
    signal toggled(bool value)

    tier: "elevated"
    radius: Theme.radiusMd
    implicitHeight: row.implicitHeight + Theme.spaceMd * 2

    RowLayout {
        id: row
        anchors.fill: parent
        anchors.margins: Theme.spaceMd
        spacing: Theme.spaceMd

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Text {
                text: root.title
                font.family: Theme.fontSans
                font.pixelSize: Theme.fontBody
                font.weight: Font.Medium
                color: Theme.textPrimary
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Text {
                visible: root.subtitle.length > 0
                text: root.subtitle
                font.family: Theme.fontSans
                font.pixelSize: Theme.fontCaption
                color: Theme.textSecondary
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
        }

        GlassSwitch {
            checked: root.checked
            onToggled: function(val) {
                root.checked = val;
                root.toggled(val);
            }
        }
    }
}
