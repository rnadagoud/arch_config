import QtQuick
import QtQuick.Layouts
import "../theme"

GlassSurface {
    id: root

    property alias text: input.text
    property string placeholder: ""
    property bool monospace: false

    signal edited(string value)
    signal submitted(string value)

    tier: "elevated"
    radius: Theme.radiusSm
    highlighted: input.activeFocus
    implicitHeight: 36

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.spaceMd
        anchors.rightMargin: Theme.spaceSm
        spacing: Theme.spaceSm

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            Text {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.right: parent.right
                visible: input.text.length === 0
                text: root.placeholder
                font.family: root.monospace ? Theme.fontMono : Theme.fontSans
                font.pixelSize: Theme.fontBody
                color: Theme.textMuted
                elide: Text.ElideRight
            }

            TextInput {
                id: input
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.right: parent.right
                clip: true
                font.family: root.monospace ? Theme.fontMono : Theme.fontSans
                font.pixelSize: Theme.fontBody
                color: Theme.textPrimary
                selectionColor: Theme.accent
                selectedTextColor: Theme.textOnAccent
                onTextEdited: root.edited(text)
                onAccepted: root.submitted(text)
            }
        }

        GlassButton {
            visible: input.text.length > 0
            compact: true
            iconText: "✕"
            onClicked: {
                input.text = "";
                root.edited("");
            }
        }
    }
}
