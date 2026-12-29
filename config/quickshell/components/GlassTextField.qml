import QtQuick
import QtQuick.Layouts
import "../theme"

GlassSurface {
    id: root

    property string text: ""
    readonly property alias currentText: input.text
    property string placeholder: ""
    property bool monospace: false
    property bool passwordMode: false

    signal edited(string value)
    signal submitted(string value)
    signal editingFinished(string value)
    signal cleared()
    signal escapePressed()

    function setText(v: string): void {
        if (input.text !== v)
            input.text = v;
    }

    function clear(): void {
        input.text = "";
    }

    function focusInput(): void {
        input.forceActiveFocus();
    }

    onTextChanged: {
        if (input.text !== text)
            input.text = text;
    }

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
                textFormat: Text.PlainText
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
                text: root.text
                echoMode: root.passwordMode ? TextInput.Password : TextInput.Normal
                passwordCharacter: "•"
                font.family: root.monospace ? Theme.fontMono : Theme.fontSans
                font.pixelSize: Theme.fontBody
                color: Theme.textPrimary
                selectionColor: Theme.accent
                selectedTextColor: Theme.textOnAccent
                onTextEdited: root.edited(text)
                onAccepted: root.submitted(text)
                onEditingFinished: root.editingFinished(text)
                Keys.onEscapePressed: function(event) {
                    root.escapePressed();
                    event.accepted = false;
                }
            }
        }

        GlassButton {
            visible: input.text.length > 0
            compact: true
            iconText: "✕"
            onClicked: {
                input.text = "";
                root.edited("");
                root.cleared();
            }
        }
    }
}
