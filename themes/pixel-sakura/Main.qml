import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Window

Rectangle {
    id: root

    readonly property real s: Screen.height / 768
    property real ui: 0

    // Colors
    readonly property color sakuraPink: "#df7a8c"
    readonly property color slateDark: "#32354c"
    readonly property color slateMid: "#506275"
    readonly property color sunRed: "#e26b67"

    function doLogin() {
        lock.unlock(pwdInput.text);
        pwdInput.text = "";
    }

    width: Screen.width
    height: Screen.height
    color: "#ebf0f5"

    Component.onCompleted: {
        entryAnim.start();
    }

    // Cursor Fix
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.ArrowCursor
        z: -1
    }

    FontLoader {
        id: pf
        source: "font/PixelifySans-Bold.ttf"
    }

    // Anim
    NumberAnimation {
        id: entryAnim
        target: root
        property: "ui"
        from: 0
        to: 1
        duration: 1600
        easing.type: Easing.OutCubic
    }

    // Background
    Rectangle {
        anchors.fill: parent
        color: "#ebf0f5"
        z: -3
    }

    Loader {
        anchors.fill: parent
        source: "BackgroundVideo.qml"
    }

    // Clock
    Item {
        id: clockZone
        width: 300 * s
        height: 120 * s
        anchors.left: parent.left
        anchors.leftMargin: 40 * s
        anchors.top: parent.top
        anchors.topMargin: 40 * s
        opacity: root.ui

        Text {
            id: clockText
            text: Qt.formatTime(new Date(), "HH:mm")
            color: root.slateDark
            font.family: pf.name
            font.pixelSize: 64 * s
            font.bold: true
            anchors.left: parent.left
            anchors.top: parent.top

            Timer {
                interval: 1000
                running: true
                repeat: true
                onTriggered: clockText.text = Qt.formatTime(new Date(), "HH:mm")
            }
        }

        Text {
            id: dateText
            text: Qt.formatDate(new Date(), "dddd, MMMM d").toUpperCase()
            color: root.sakuraPink
            font.family: pf.name
            font.pixelSize: 11 * s
            font.letterSpacing: 2 * s
            font.bold: true
            anchors.left: parent.left
            anchors.top: clockText.bottom
            anchors.topMargin: -4 * s
        }

        // Track
        Item {
            width: 120 * s
            height: 8 * s
            anchors.top: dateText.bottom
            anchors.topMargin: 12 * s
            anchors.left: parent.left

            Rectangle {
                width: parent.width
                height: 1.5 * s
                color: root.slateMid
                opacity: 0.25
                anchors.verticalCenter: parent.verticalCenter
            }

            Row {
                anchors.fill: parent
                spacing: 10 * s

                Repeater {
                    model: 11
                    Rectangle {
                        width: 2 * s
                        height: 6 * s
                        color: root.slateMid
                        opacity: 0.35
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }
        }
    }

    // Login
    Item {
        id: loginZone
        width: 240 * s
        height: 120 * s
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 60 * s
        opacity: root.ui

        // Username
        Item {
            id: userPill
            width: parent.width
            height: 28 * s
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter

            Text {
                text: lock.realName.toUpperCase()
                width: Math.min(implicitWidth, parent.width); elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
                color: root.slateDark
                font.family: pf.name
                font.pixelSize: 18 * s
                font.bold: true
                font.letterSpacing: 4 * s
                anchors.centerIn: parent
            }
        }

        // Password
        Item {
            id: pwdContainer
            width: 180 * s
            height: 30 * s
            anchors.top: userPill.bottom
            anchors.topMargin: 8 * s
            anchors.horizontalCenter: parent.horizontalCenter

            // Underline
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 1 * s
                color: pwdInput.activeFocus ? root.sakuraPink : root.slateMid
                opacity: pwdInput.activeFocus ? 0.8 : 0.35
                Behavior on color { ColorAnimation { duration: 150 } }
                Behavior on opacity { NumberAnimation { duration: 150 } }
            }

            TextInput {
                id: pwdInput
                property bool wasClicked: false
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: TextInput.AlignHCenter
                verticalAlignment: TextInput.AlignVCenter
                color: root.slateDark
                font.family: pf.name
                font.pixelSize: 15 * s
                font.letterSpacing: 4 * s
                echoMode: TextInput.Password
                passwordCharacter: "■"
                onTextEdited: errText.text = ""
                focus: true
                clip: true
                cursorVisible: false
                selectionColor: root.sakuraPink
                Keys.onReturnPressed: doLogin()
                Keys.onEnterPressed: doLogin()

                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        pwdInput.forceActiveFocus();
                        pwdInput.wasClicked = true;
                    }
                }

                cursorDelegate: Item {
                    width: 0
                    height: 0
                }
            }

            Text {
                anchors.centerIn: parent
                text: "PASSWORD"
                color: root.slateMid
                font.family: pf.name
                font.pixelSize: 10 * s
                font.letterSpacing: 2 * s
                opacity: pwdInput.text.length === 0 ? 0.6 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: 150
                    }
                }
            }

            // Cursor
            Rectangle {
                id: customCursor
                width: 6 * s
                height: pwdInput.cursorRectangle.height
                color: root.sakuraPink
                y: pwdInput.y + pwdInput.cursorRectangle.y
                x: pwdInput.x + pwdInput.cursorRectangle.x
                visible: pwdInput.focus && (pwdInput.text.length > 0 || pwdInput.wasClicked)

                SequentialAnimation {
                    loops: Animation.Infinite
                    running: customCursor.visible
                    NumberAnimation { target: customCursor; property: "opacity"; from: 1; to: 0.1; duration: 400 }
                    NumberAnimation { target: customCursor; property: "opacity"; from: 0.1; to: 1; duration: 400 }
                }
            }
        }

        // Error
        Text {
            id: errText
            text: ""
            color: root.sunRed
            font.family: pf.name
            font.pixelSize: 9 * s
            font.bold: true
            font.letterSpacing: 2 * s
            anchors.top: pwdContainer.bottom
            anchors.topMargin: 8 * s
            anchors.horizontalCenter: parent.horizontalCenter
        }

        transform: Translate {
            id: shakeTranslate
            x: 0
        }
    }

    // Shake
    SequentialAnimation {
        id: shakeAnim

        NumberAnimation {
            target: shakeTranslate
            property: "x"
            to: 8 * s
            duration: 50
        }

        NumberAnimation {
            target: shakeTranslate
            property: "x"
            to: -6 * s
            duration: 50
        }

        NumberAnimation {
            target: shakeTranslate
            property: "x"
            to: 4 * s
            duration: 50
        }

        NumberAnimation {
            target: shakeTranslate
            property: "x"
            to: -2 * s
            duration: 50
        }

        NumberAnimation {
            target: shakeTranslate
            property: "x"
            to: 0
            duration: 50
        }
    }

    Connections {
        function onFailed() {
            errText.text = "ACCESS DENIED";
            shakeAnim.start();
        }

        target: lock
    }
}
