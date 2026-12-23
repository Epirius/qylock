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
    width: 1920
    height: 1080
    readonly property real s: Screen.height / 1080

    // Colors
    readonly property color textPrimary:   "#f8f1e5"
    readonly property color textSecondary: "#8b949e"
    readonly property color accent:        "#ffb7c5"
    readonly property color accentGlow:    Qt.rgba(1, 0.72, 0.77, 0.4)
    readonly property color glassBg:       Qt.rgba(0.04, 0.05, 0.06, 0.8)

    // State
    property bool loginError:   false
    property bool isLoaded:     false

    // Fonts
    FolderListModel {
        id: fontFolder
        folder: Qt.resolvedUrl("font")
        nameFilters: ["*.ttf", "*.otf"] 
    }
    FontLoader {
        id: mainFont
        source: fontFolder.count > 0 ? "font/" + fontFolder.get(0, "fileName") : "" 
    }

    // Login
    function login() {
        lock.unlock(passInput.text)
        passInput.text = ""
    }

    Connections {
        target: lock
        function onFailed() {
            root.loginError = true
            errorShake.start()
        }
    }

    Timer {
        interval: 300
        running: true
        onTriggered: root.isLoaded = true
    }

    // Background
    Rectangle {
        anchors.fill: parent
        color: "#0d1117"
        z: -2000
    }
    MediaPlayer {
        id: player
        source: lock.config.background || "bg.mp4"; autoPlay: true
        videoOutput: bgVideo
        loops: MediaPlayer.Infinite
        Component.onCompleted: player.play() 
    }
    VideoOutput {
        id: bgVideo
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
        z: -1000
    }

    // Overlay
    Rectangle {
        anchors.fill: parent
        z: -800
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "#cc0a0a09" }
            GradientStop { position: 0.45; color: "transparent" }
            GradientStop { position: 1; color: "#550a0a09" }
        }
    }

    // UI
    Item {
        id: uiContainer
        anchors.fill: parent
        z: 10
        readonly property real sideMargin: 100 * s

        // Clock
        Item {
            anchors.left: parent.left
            anchors.leftMargin: uiContainer.sideMargin
            anchors.top: parent.top
            anchors.topMargin: 110 * s
            width: 400 * s
            height: 150 * s
            opacity: root.isLoaded ? 1 : 0
            transform: Translate { y: root.isLoaded ? 0 : -30 * s }
            Behavior on opacity {
                NumberAnimation { duration: 1000; easing.type: Easing.OutQuart }
            }
            Behavior on y {
                NumberAnimation { duration: 1000; easing.type: Easing.OutQuart }
            }
            
            Text {
                id: clockText
                text: Qt.formatTime(new Date(), "HH:mm")
                font {
                    family: mainFont.name
                    pixelSize: 102 * s
                    weight: Font.ExtraLight
                    letterSpacing: 6 * s
                }
                color: root.textPrimary
                layer.enabled: true
                layer.effect: DropShadow {
                    color: root.accent
                    radius: 12
                    samples: 24
                }
                Timer {
                    interval: 60000
                    running: true
                    repeat: true
                    onTriggered: clockText.text = Qt.formatTime(new Date(), "HH:mm")
                }
            }
            Text {
                anchors.top: clockText.bottom
                anchors.topMargin: -5 * s
                text: Qt.formatDate(new Date(), "dddd // MMMM d").toUpperCase()
                font {
                    family: mainFont.name
                    pixelSize: 15 * s
                    letterSpacing: 10 * s
                    weight: Font.Light
                }
                color: root.accent
                opacity: 0.8
            }
        }

        // Panel
        Item {
            id: loginWrapper
            anchors.left: parent.left
            anchors.leftMargin: uiContainer.sideMargin
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 100 * s
            width: 420 * s
            height: 240 * s

            opacity: root.isLoaded ? 1 : 0
            transform: Translate { x: root.isLoaded ? 0 : -40 * s }
            Behavior on opacity {
                NumberAnimation { duration: 800; easing.type: Easing.OutQuart }
            }
            Behavior on x {
                NumberAnimation { duration: 800; easing.type: Easing.OutQuart }
            }

            SequentialAnimation {
                id: errorShake
                NumberAnimation { target: loginWrapper; property: "anchors.leftMargin"; to: uiContainer.sideMargin - 15 * s; duration: 50; easing.type: Easing.InOutSine }
                NumberAnimation { target: loginWrapper; property: "anchors.leftMargin"; to: uiContainer.sideMargin + 15 * s; duration: 50; easing.type: Easing.InOutSine }
                NumberAnimation { target: loginWrapper; property: "anchors.leftMargin"; to: uiContainer.sideMargin; duration: 50; easing.type: Easing.InOutSine }
                onStopped: root.loginError = false
            }

            // Outline
            Item {
                anchors.fill: parent
                Rectangle {
                    anchors.fill: parent
                    color: root.glassBg
                    radius: 2 * s
                    border.color: Qt.rgba(1, 1, 1, 0.06)
                    border.width: 1 
                }
                Rectangle {
                    width: 4 * s
                    height: parent.height
                    color: root.accent
                    anchors.left: parent.left
                    anchors.leftMargin: -2 * s
                    layer.enabled: true
                    layer.effect: DropShadow {
                        color: root.accent
                        radius: 15
                        samples: 24
                    }
                }
            }

            // Elements
            Column {
                anchors.fill: parent
                anchors.margins: 40 * s
                spacing: 35 * s
                
                // User
                Column {
                    width: parent.width
                    spacing: 10 * s
                    Text {
                        text: "USER"
                        font {
                            family: mainFont.name
                            pixelSize: 11 * s
                            letterSpacing: 6 * s
                            weight: Font.DemiBold
                        }
                        color: root.accent
                        opacity: 0.8
                    }
                    Row {
                        spacing: 20 * s
                        width: parent.width
                        Text {
                            id: userNameDisplay
                            width: Math.min(implicitWidth, parent.width - 60 * s); elide: Text.ElideRight
                            text: lock.realName.toUpperCase()
                            font {
                                family: mainFont.name
                                pixelSize: 34 * s
                                letterSpacing: 2 * s
                                weight: Font.ExtraLight
                            }
                            color: root.textPrimary
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }

                // Input
                Column {
                    width: parent.width
                    spacing: 12 * s
                    Item {
                        width: parent.width
                        height: 54 * s
                        Rectangle {
                            anchors.fill: parent
                            color: Qt.rgba(1, 1, 1, 0.04)
                            radius: 2 * s
                        }
                        TextInput {
                            id: passInput
                            anchors.fill: parent
                            anchors.leftMargin: 22 * s
                            anchors.rightMargin: 100 * s
                            clip: true
                            verticalAlignment: TextInput.AlignVCenter
                            echoMode: TextInput.Password
                            passwordCharacter: "✦"
                            font {
                                family: mainFont.name
                                pixelSize: 22 * s
                                letterSpacing: 12 * s
                            }
                            color: root.textPrimary
                            focus: true
                            cursorVisible: false
                            onAccepted: root.login()
                            property bool wasClicked: false
                            Text { 
                                anchors.verticalCenter: parent.verticalCenter
                                text: "PASSCODE"
                                font {
                                    family: mainFont.name
                                    pixelSize: 13 * s
                                    letterSpacing: 6 * s
                                }
                                color: root.loginError ? "#ff4444" : root.textSecondary
                                opacity: (passInput.text.length === 0 && !passInput.wasClicked) ? 0.8 : 0.0
                                Behavior on opacity {
                                    NumberAnimation { duration: 300 }
                                } 
                                Behavior on color {
                                    ColorAnimation { duration: 200 }
                                }
                            }
                            Rectangle {
                                id: cur
                                width: 2 * s
                                height: 20 * s
                                color: root.loginError ? "#ff4444" : root.accent
                                anchors.verticalCenter: parent.verticalCenter
                                x: Math.max(0, passInput.cursorRectangle.x)
                                visible: passInput.focus && passInput.wasClicked
                                SequentialAnimation on opacity {
                                    loops: Animation.Infinite
                                    NumberAnimation { from: 1; to: 0; duration: 600 }
                                }
                                Behavior on color {
                                    ColorAnimation { duration: 200 }
                                }
                            }
                        }
                        Text {
                            id: enterBtn
                            anchors.right: parent.right
                            anchors.rightMargin: 20 * s
                            anchors.verticalCenter: parent.verticalCenter
                            text: "GO"
                            font {
                                family: mainFont.name
                                pixelSize: 16 * s
                                weight: Font.Medium
                                letterSpacing: 3 * s
                            }
                            color: root.accent
                            opacity: passInput.text.length > 0 ? 1 : 0
                            scale: passInput.text.length > 0 ? 1 : 0.85
                            Behavior on opacity {
                                NumberAnimation { duration: 300 }
                            }
                            Behavior on scale {
                                NumberAnimation { duration: 450; easing.type: Easing.OutBack }
                            }
                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.login()
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            enabled: passInput.text.length === 0
                            onClicked: {
                                passInput.forceActiveFocus()
                                passInput.wasClicked = true
                            }
                        }
                    }
                }
            }
        }
    }
}
