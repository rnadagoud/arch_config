import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import SddmComponents 2.0

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: isLightMode ? "#eef2fa" : "#0b0d13"

    // Live theme tokens read from theme.conf (synced by scripts/install-sddm.sh)
    readonly property color cAccent: config.AccentColor || "#7ab8ff"
    readonly property color cSurface: config.SurfaceColor || "#cc141821"
    readonly property bool isLightMode: (0.2126 * cSurface.r + 0.7152 * cSurface.g + 0.0722 * cSurface.b) > 0.52
    readonly property color cElevated: config.SurfaceElevated || (isLightMode ? "#140b0d13" : "#16ffffff")
    readonly property color cBorder: config.SurfaceBorder || (isLightMode ? "#280b0d13" : "#24ffffff")
    readonly property color cVignette: config.VignetteColor || (isLightMode ? "#eef2fa" : "#080a12")
    readonly property color cTextPrimary: config.TextPrimary || (isLightMode ? "#131722" : "#f3f6fc")
    readonly property color cTextSecondary: config.TextSecondary || (isLightMode ? "#4b5568" : "#b8c2d4")
    readonly property color cTextMuted: config.TextMuted || (isLightMode ? "#7c879c" : "#7c879c")
    readonly property color cDanger: config.DangerColor || (isLightMode ? "#dc2626" : "#f87171")
    readonly property string fSans: config.FontSans || "Inter"
    readonly property string fMono: config.FontMono || "JetBrainsMono Nerd Font"
    readonly property string fIcon: config.FontIcon || "JetBrainsMono Nerd Font Propo"
    readonly property real dimOpacity: Number(config.DimOpacity || (isLightMode ? 0.45 : 0.38))
    readonly property real blurStrength: Number(config.BlurStrength || 0.72)

    readonly property color cTextOnAccent: (0.2126 * cAccent.r + 0.7152 * cAccent.g + 0.0722 * cAccent.b) > 0.50
        ? "#0b0d13" : "#ffffff"

    property int userIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property string selectedUser: userModel.lastUser || ""
    property string errorMessage: ""
    property bool loggingIn: false
    property date currentTime: new Date()

    function resolveUserName(idx) {
        if (userModel.count <= 0)
            return manualUserInput.text.trim() || selectedUser;
        const clamped = Math.max(0, Math.min(userModel.count - 1, idx));
        const modelIdx = userModel.index(clamped, 0);
        const nm = userModel.data(modelIdx, Qt.UserRole + 1); // NameRole in SDDM
        return nm ? String(nm) : (userModel.lastUser || "");
    }

    function resolveSessionName(idx) {
        if (sessionModel.count <= 0)
            return "Hyprland";
        const clamped = Math.max(0, Math.min(sessionModel.count - 1, idx));
        const modelIdx = sessionModel.index(clamped, 0);
        const nm = sessionModel.data(modelIdx, Qt.UserRole + 4) || sessionModel.data(modelIdx, Qt.DisplayRole);
        return nm ? String(nm) : "Session";
    }

    function attemptLogin() {
        if (loggingIn)
            return;
        const user = userModel.count <= 0
            ? manualUserInput.text.trim()
            : (selectedUser || resolveUserName(userIndex));
        if (!user) {
            errorMessage = userModel.count <= 0 ? "Enter a username" : "No user selected";
            if (userModel.count <= 0)
                manualUserInput.forceActiveFocus();
            return;
        }
        errorMessage = "";
        loggingIn = true;
        sddm.login(user, passwordInput.text, sessionIndex);
    }

    Component.onCompleted: {
        if (!selectedUser && userModel.count > 0)
            selectedUser = resolveUserName(userIndex);
        if (userModel.count <= 0 && !selectedUser)
            manualUserInput.forceActiveFocus();
        else
            passwordInput.forceActiveFocus();
    }

    Timer {
        interval: 1000
        repeat: true
        running: true
        onTriggered: root.currentTime = new Date()
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.loggingIn = false;
            root.errorMessage = "Authentication failed — try again";
            passwordInput.text = "";
            passwordInput.forceActiveFocus();
            shakeAnim.restart();
        }
        function onLoginSucceeded() {
            root.loggingIn = false;
            root.errorMessage = "";
        }
    }

    // Fallback ambient gradient backdrop (mode-aware)
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: root.isLightMode
                    ? Qt.rgba(root.cAccent.r * 0.14 + 0.84, root.cAccent.g * 0.14 + 0.86, root.cAccent.b * 0.14 + 0.90, 1.0)
                    : Qt.rgba(root.cAccent.r * 0.16 + 0.05, root.cAccent.g * 0.16 + 0.06, root.cAccent.b * 0.16 + 0.09, 1.0)
            }
            GradientStop {
                position: 1.0
                color: root.isLightMode ? "#e4e9f4" : "#090b10"
            }
        }
    }

    // Wallpaper + GPU MultiEffect Frosted Blur (decoded at display resolution asynchronously)
    Image {
        id: bgImage
        anchors.fill: parent
        source: config.Background ? config.Background : ""
        asynchronous: true
        sourceSize: Qt.size(Math.max(1, root.width), Math.max(1, root.height))
        fillMode: Image.PreserveAspectCrop
        smooth: true
        visible: false
    }

    MultiEffect {
        anchors.fill: bgImage
        source: bgImage
        visible: bgImage.status === Image.Ready
        blurEnabled: true
        blurMax: 48
        blur: root.blurStrength
        autoPaddingEnabled: false
    }

    // Mode-aware glass vignette (dark veil in Dark Glass, soft light veil in Light Frost)
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(root.cVignette.r, root.cVignette.g, root.cVignette.b, root.dimOpacity)
    }

    // TOP-RIGHT SESSION SELECTOR PILL
    Rectangle {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 24
        height: 38
        width: sessionRow.implicitWidth + 28
        radius: 19
        color: root.cSurface
        border.width: 1
        border.color: sessionMouse.containsMouse ? root.cAccent : root.cBorder

        Behavior on border.color { ColorAnimation { duration: 160 } }

        RowLayout {
            id: sessionRow
            anchors.centerIn: parent
            spacing: 8

            Text {
                text: "󰍹"
                font.family: root.fIcon
                font.pixelSize: 15
                color: root.cAccent
            }

            Text {
                text: root.resolveSessionName(root.sessionIndex)
                textFormat: Text.PlainText
                font.family: root.fSans
                font.pixelSize: 13
                font.weight: Font.Medium
                color: root.cTextPrimary
            }

            Text {
                visible: sessionModel.count > 1
                text: "▾"
                font.family: root.fSans
                font.pixelSize: 11
                color: root.cTextMuted
            }
        }

        MouseArea {
            id: sessionMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (sessionModel.count > 1)
                    root.sessionIndex = (root.sessionIndex + 1) % sessionModel.count;
            }
        }
    }

    // CENTER HERO CLOCK + FROSTED LOGIN CARD (matches Hyprlock geometry)
    ColumnLayout {
        anchors.centerIn: parent
        spacing: 28

        // Hero Clock + Date
        ColumnLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 4

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Qt.formatTime(root.currentTime, "HH:mm")
                font.family: root.fMono
                font.pixelSize: 88
                font.weight: Font.Light
                color: root.cTextPrimary
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Qt.formatDate(root.currentTime, "dddd, MMMM d")
                font.family: root.fSans
                font.pixelSize: 20
                font.weight: Font.Medium
                color: root.cTextSecondary
            }
        }

        // Frosted Login Container
        Rectangle {
            id: loginCard
            Layout.alignment: Qt.AlignHCenter
            width: 372
            implicitHeight: loginCol.implicitHeight + 40
            radius: 22
            color: root.cSurface
            border.width: 1
            border.color: root.errorMessage.length > 0 ? root.cDanger : root.cBorder

            property real shakeOffset: 0
            transform: Translate { x: loginCard.shakeOffset }

            SequentialAnimation {
                id: shakeAnim
                NumberAnimation { target: loginCard; property: "shakeOffset"; to: -10; duration: 55 }
                NumberAnimation { target: loginCard; property: "shakeOffset"; to: 10; duration: 55 }
                NumberAnimation { target: loginCard; property: "shakeOffset"; to: -6; duration: 50 }
                NumberAnimation { target: loginCard; property: "shakeOffset"; to: 6; duration: 50 }
                NumberAnimation { target: loginCard; property: "shakeOffset"; to: 0; duration: 45 }
            }

            ColumnLayout {
                id: loginCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 20
                spacing: 14

                // User Selector Row (bounded Flow when users are listed by SDDM)
                Flow {
                    visible: userModel.count > 0
                    Layout.fillWidth: true
                    spacing: 8

                    Repeater {
                        model: userModel

                        Rectangle {
                            required property int index
                            required property string name
                            readonly property bool isSel: index === root.userIndex

                            height: 34
                            width: Math.min(loginCol.width, userRow.implicitWidth + 24)
                            radius: 17
                            color: isSel ? Qt.rgba(root.cAccent.r, root.cAccent.g, root.cAccent.b, 0.22) : root.cElevated
                            border.width: 1
                            border.color: isSel ? root.cAccent : root.cBorder

                            RowLayout {
                                id: userRow
                                anchors.centerIn: parent
                                spacing: 6

                                Text {
                                    text: "󰀄"
                                    font.family: root.fIcon
                                    font.pixelSize: 15
                                    color: isSel ? root.cAccent : root.cTextMuted
                                }

                                Text {
                                    text: name
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    font.family: root.fSans
                                    font.pixelSize: 13
                                    font.weight: isSel ? Font.DemiBold : Font.Medium
                                    color: isSel ? root.cTextPrimary : root.cTextSecondary
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.userIndex = index;
                                    root.selectedUser = name;
                                    passwordInput.forceActiveFocus();
                                }
                            }
                        }
                    }
                }

                // Manual Username Input Fallback when SDDM hides user list (userModel.count === 0)
                Rectangle {
                    visible: userModel.count === 0
                    Layout.fillWidth: true
                    height: 44
                    radius: 22
                    color: root.cElevated
                    border.width: 2
                    border.color: manualUserInput.activeFocus ? root.cAccent : root.cBorder

                    Behavior on border.color { ColorAnimation { duration: 150 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        spacing: 10

                        Text {
                            text: "󰀄"
                            font.family: root.fIcon
                            font.pixelSize: 16
                            color: manualUserInput.activeFocus ? root.cAccent : root.cTextMuted
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                visible: manualUserInput.text.length === 0
                                text: "Username"
                                font.family: root.fSans
                                font.pixelSize: 14
                                color: root.cTextMuted
                            }

                            TextInput {
                                id: manualUserInput
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.right: parent.right
                                text: root.selectedUser
                                clip: true
                                font.family: root.fSans
                                font.pixelSize: 15
                                color: root.cTextPrimary
                                selectionColor: root.cAccent
                                selectedTextColor: root.cTextOnAccent
                                Keys.onReturnPressed: passwordInput.forceActiveFocus()
                                Keys.onEnterPressed: passwordInput.forceActiveFocus()
                                Keys.onTabPressed: passwordInput.forceActiveFocus()
                            }
                        }
                    }
                }

                // Capsule Password Field
                Rectangle {
                    Layout.fillWidth: true
                    height: 46
                    radius: 23
                    color: root.cElevated
                    border.width: 2
                    border.color: root.errorMessage.length > 0 ? root.cDanger
                                : passwordInput.activeFocus ? root.cAccent
                                : root.cBorder

                    Behavior on border.color { ColorAnimation { duration: 150 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 8
                        spacing: 10

                        Text {
                            text: "󰌾"
                            font.family: root.fIcon
                            font.pixelSize: 16
                            color: passwordInput.activeFocus ? root.cAccent : root.cTextMuted
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                visible: passwordInput.text.length === 0
                                text: "Password"
                                font.family: root.fSans
                                font.pixelSize: 14
                                color: root.cTextMuted
                            }

                            TextInput {
                                id: passwordInput
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.right: parent.right
                                echoMode: TextInput.Password
                                passwordCharacter: "•"
                                clip: true
                                font.family: root.fSans
                                font.pixelSize: 15
                                color: root.cTextPrimary
                                selectionColor: root.cAccent
                                selectedTextColor: root.cTextOnAccent
                                Keys.onReturnPressed: root.attemptLogin()
                                Keys.onEnterPressed: root.attemptLogin()
                            }
                        }

                        // Submit Arrow Pill
                        Rectangle {
                            width: 32
                            height: 32
                            radius: 16
                            color: root.cAccent
                            opacity: root.loggingIn ? 0.6 : 1.0

                            Text {
                                anchors.centerIn: parent
                                text: root.loggingIn ? "…" : "󰁔"
                                font.family: root.fIcon
                                font.pixelSize: 16
                                color: root.cTextOnAccent
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.attemptLogin()
                            }
                        }
                    }
                }

                // Error feedback line
                Text {
                    visible: root.errorMessage.length > 0
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: root.errorMessage
                    textFormat: Text.PlainText
                    font.family: root.fSans
                    font.pixelSize: 12
                    color: root.cDanger
                }
            }
        }
    }

    // BOTTOM POWER ACTIONS PILL (matches Quiet Glass Power Menu language)
    Rectangle {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin: 28
        height: 44
        width: powerRow.implicitWidth + 24
        radius: 22
        color: root.cSurface
        border.width: 1
        border.color: root.cBorder

        RowLayout {
            id: powerRow
            anchors.centerIn: parent
            spacing: 8

            Repeater {
                model: [
                    { icon: "󰤄", label: "Sleep",   enabled: sddm.canSuspend,  action: "suspend" },
                    { icon: "󰜉", label: "Reboot",  enabled: sddm.canReboot,   action: "reboot" },
                    { icon: "󰐥", label: "Power",   enabled: sddm.canPowerOff, action: "poweroff" }
                ]

                Rectangle {
                    required property var modelData
                    visible: modelData.enabled
                    height: 32
                    width: btnRow.implicitWidth + 20
                    radius: 16
                    color: pMouse.containsMouse ? root.cElevated : "transparent"
                    border.width: pMouse.containsMouse ? 1 : 0
                    border.color: modelData.action === "poweroff" ? root.cDanger : root.cBorder

                    RowLayout {
                        id: btnRow
                        anchors.centerIn: parent
                        spacing: 6

                        Text {
                            text: modelData.icon
                            font.family: root.fIcon
                            font.pixelSize: 15
                            color: modelData.action === "poweroff" && pMouse.containsMouse ? root.cDanger : root.cTextPrimary
                        }

                        Text {
                            text: modelData.label
                            font.family: root.fSans
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: root.cTextSecondary
                        }
                    }

                    MouseArea {
                        id: pMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (modelData.action === "suspend") sddm.suspend();
                            else if (modelData.action === "reboot") sddm.reboot();
                            else if (modelData.action === "poweroff") sddm.powerOff();
                        }
                    }
                }
            }
        }
    }
}
