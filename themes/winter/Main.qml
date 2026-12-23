import QtQuick
import Qt5Compat.GraphicalEffects
import QtMultimedia
import Qt.labs.folderlistmodel

Item {
    // Wayland Cursor Fix
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.ArrowCursor
        z: -1
    }
    id: root
    width: 1920; height: 1080
    readonly property real s: width / 1920

    // Colors
    readonly property color textPrimary:   "#ffffff"
    readonly property color textSecondary: "#99aab5"
    readonly property color accent:        "#cde4ef"

    // State
    property bool loginError:   false

    FolderListModel { id: fontFolder; folder: Qt.resolvedUrl("font"); nameFilters: ["*.ttf", "*.otf"] }
    FontLoader      { id: mainFont;  source: fontFolder.count > 0 ? "font/" + fontFolder.get(0, "fileName") : "" }

    function login() {
        lock.unlock(passInput.text)
        passInput.text = ""
    }

    Connections {
        target: lock
        function onFailed() {
            root.loginError = true
            errText.text = "ACCESS DENIED"
            errorShake.start()
        }
    }

    // Background
    Rectangle { anchors.fill: parent; color: "#05080c"; z: -1000 }
    MediaPlayer {
        id: player; source: lock.config.background || "bg.mp4"; autoPlay: true
        videoOutput: bgVideo; loops: MediaPlayer.Infinite
        Component.onCompleted: player.play()
    }
    VideoOutput { id: bgVideo; anchors.fill: parent; fillMode: VideoOutput.PreserveAspectCrop; z: -500 }

    // Overlay
    Rectangle {
        anchors.fill: parent; z: -300
        gradient: Gradient {
            GradientStop { position: 0.0;  color: "#00000000" }
            GradientStop { position: 0.5;  color: "#00000000" }
            GradientStop { position: 1.0;  color: "#aa05080c" }
        }
    }

    Item {
        anchors.fill: parent

        // Clock
        Column {
            anchors.top: parent.top; anchors.topMargin: 120 * s
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 15 * s

            Text {
                id: clockText
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatTime(new Date(), "HH:mm")
                font.family: mainFont.name
                font.pixelSize: 180 * s
                font.weight: Font.Thin
                color: root.textPrimary
                style: Text.Normal
                layer.enabled: true
                layer.effect: DropShadow { color: "#50000000"; radius: 25 * s; samples: 31; verticalOffset: 6 * s; transparentBorder: true }
                Timer { interval: 1000; running: true; repeat: true; onTriggered: clockText.text = Qt.formatTime(new Date(), "HH:mm") }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDate(new Date(), "dddd, MMMM d").toUpperCase()
                font.family: mainFont.name; font.pixelSize: 18 * s
                font.letterSpacing: 12 * s
                font.weight: Font.DemiBold
                color: "#1a252c"
                opacity: 0.85
                layer.enabled: true
                layer.effect: DropShadow { color: "#55ffffff"; radius: 12 * s; samples: 25; verticalOffset: 0; transparentBorder: true }
            }
        }

        // Login
        Item {
            id: loginArea
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 160 * s 
            width: 400 * s
            height: 120 * s

            Column {
                anchors.centerIn: parent
                spacing: 25 * s
                width: parent.width

                // Users
                Item {
                    width: parent.width; height: 30 * s
                    Item {
                        anchors.centerIn: parent; width: parent.width; height: parent.height
                        Column {
                            anchors.centerIn: parent; spacing: 2 * s
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "USER"; font.family: mainFont.name; font.pixelSize: 10 * s; font.letterSpacing: 4 * s; color: root.textSecondary; opacity: 0.8 }
                            Text {
                                text: lock.realName.toUpperCase()
                                font.family: mainFont.name; font.pixelSize: 18 * s; font.letterSpacing: 3 * s; font.weight: Font.Bold; color: root.textPrimary; anchors.horizontalCenter: parent.horizontalCenter
                            }
                        }
                    }
                }

                // Password
                Item {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 320 * s; height: 50 * s

                    TextInput {
                        id: passInput
                        anchors.fill: parent
                        horizontalAlignment: TextInput.AlignHCenter
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password; passwordCharacter: "·"
                        font.family: mainFont.name; font.pixelSize: 32 * s; font.letterSpacing: 10 * s
                        color: root.textPrimary; clip: true; focus: true
                        cursorVisible: false; cursorDelegate: Item { width: 0; height: 0 }
                        selectionColor: root.accent
                        onAccepted: root.login()
                        onTextEdited: {
                            root.loginError = false
                            errText.text = ""
                        }
                        property bool wasClicked: false
                        onActiveFocusChanged: if (!activeFocus && text.length === 0) wasClicked = false

                        Text {
                            anchors.centerIn: parent
                            text: "PASSWORD"; font.family: mainFont.name
                            font.pixelSize: 14 * s; font.letterSpacing: 6 * s
                            color: root.textSecondary; opacity: passInput.text.length === 0 ? 0.6 : 0.0
                            Behavior on opacity { NumberAnimation { duration: 400; easing.type: Easing.InOutSine } }
                        }
                        Rectangle {
                            id: customCursor
                            width: 2.2 * s; height: 32 * s
                            color: root.textPrimary
                            anchors.verticalCenter: parent.verticalCenter
                            x: passInput.cursorRectangle.x - (width / 2)
                            visible: passInput.focus && (passInput.text.length > 0 || passInput.wasClicked)
                            SequentialAnimation {
                                loops: Animation.Infinite; running: customCursor.visible
                                NumberAnimation { target: customCursor; property: "opacity"; from: 1; to: 0.05; duration: 450 }
                                NumberAnimation { target: customCursor; property: "opacity"; from: 0.05; to: 1; duration: 450 }
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                passInput.forceActiveFocus()
                                passInput.wasClicked = true
                            }
                        }

                        SequentialAnimation {
                            id: errorShake
                            NumberAnimation { target: passInput; property: "x"; to: -10 * s; duration: 50 }
                            NumberAnimation { target: passInput; property: "x"; to:  10 * s; duration: 50 }
                            NumberAnimation { target: passInput; property: "x"; to: -10 * s; duration: 50 }
                            NumberAnimation { target: passInput; property: "x"; to:  10 * s; duration: 50 }
                            NumberAnimation { target: passInput; property: "x"; to:  0;      duration: 50 }
                        }
                    }

                    // Focus
                    Rectangle {
                        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter
                        height: 1; width: passInput.activeFocus ? parent.width : parent.width * 0.3
                        color: root.loginError ? "#ff4444" : root.textPrimary
                        opacity: passInput.activeFocus ? 0.8 : 0.2
                        Behavior on width { NumberAnimation { duration: 350; easing.type: Easing.OutQuart } }
                        Behavior on opacity { NumberAnimation { duration: 350 } }
                        Behavior on color { ColorAnimation { duration: 200 } }
                    }
                } // closes Password Input Item

                Text {
                    id: errText
                    width: parent.width
                    height: 15 * s
                    verticalAlignment: Text.AlignTop
                    horizontalAlignment: Text.AlignHCenter
                    text: ""
                    color: "#ff4444"
                    font.family: mainFont.name
                    font.pixelSize: 10 * s
                    font.letterSpacing: 2 * s
                }
            } // closes Column
        } // closes login Area
    }
}
