import QtQuick
import QtQuick.Window
import Qt5Compat.GraphicalEffects
import Qt.labs.folderlistmodel

// Theme
Rectangle {
    // Wayland Cursor Fix
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.ArrowCursor
        z: -1
    }
    id: root
    width: Screen.width; height: Screen.height
    readonly property real s: height / 768
    color: "#f0eee9"

    // Palette
    readonly property color cInk:    "#4b4b4b"
    readonly property color cSub:    "#8b8b8b"
    readonly property color cPink:   "#d37785"
    readonly property color cGlass:  "#20000000"

    // State
    property real ui: 0

    // Assets
    FolderListModel { id: fontFolder; folder: Qt.resolvedUrl("font"); nameFilters: ["*.ttf", "*.otf"] }
    FontLoader { id: mainFont; source: fontFolder.count > 0 ? "font/" + fontFolder.get(0, "fileName") : "" }

    // Logic
    Component.onCompleted: { fadeAnim.start() }
    NumberAnimation { id: fadeAnim; target: root; property: "ui"; from: 0; to: 1; duration: 1500; easing.type: Easing.OutCubic }

    // Background
    Image {
        anchors.fill: parent
        source: "bg.png"
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        opacity: root.ui
    }

    // Shadow
    Rectangle {
        anchors.fill: parent; visible: root.ui < 1.0; opacity: 1.0 - root.ui; color: "#f0eee9"; z: 100
    }

    // Header
    Item {
        anchors.top: parent.top; anchors.left: parent.left
        anchors.margins: 60 * s; height: 120 * s; opacity: root.ui
        
        Column {
            anchors.left: parent.left; spacing: -10 * s
            Text {
                id: clockText; text: Qt.formatTime(new Date(), "HH:mm")
                color: root.cInk; font.family: mainFont.name; font.pixelSize: 84 * s
                Timer { interval: 1000; running: true; repeat: true; onTriggered: clockText.text = Qt.formatTime(new Date(), "HH:mm") }
            }
            Text {
                text: Qt.formatDate(new Date(), "dddd, MMMM d").toLowerCase()
                color: root.cSub; font.family: mainFont.name; font.pixelSize: 18 * s; font.letterSpacing: 1 * s
            }
        }
    }

    // Login
    Item {
        id: bellyArea
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: root.width * 0.20
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: root.height * 0.20
        width: 250 * s; height: loginCol.height
        opacity: root.ui

        Column {
            id: loginCol; width: parent.width; spacing: 18 * s

            // User
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: lock.realName.toUpperCase()
                color: root.cInk; font.family: mainFont.name; font.pixelSize: 18 * s; font.letterSpacing: 4 * s
            }

            // Input
            Rectangle {
                width: parent.width; height: 42 * s; radius: 10 * s; color: root.cGlass
                border.color: pwd.activeFocus ? root.cInk : "transparent"; border.width: 1 * s
                Behavior on border.color { ColorAnimation { duration: 300 } }

                TextInput {
                    id: pwd; anchors.fill: parent; anchors.leftMargin: 15*s; anchors.rightMargin: 15*s
                    horizontalAlignment: TextInput.AlignHCenter; verticalAlignment: TextInput.AlignVCenter
                    echoMode: TextInput.Password; passwordCharacter: "•"; color: root.cInk
                    font.family: mainFont.name; font.pixelSize: 18 * s; font.letterSpacing: 8 * s
                    focus: true; clip: true; cursorVisible: false; cursorDelegate: Item { width: 0; height: 0 }
                    onAccepted: doLogin()
                    
                    Text {
                        anchors.centerIn: parent; text: "password"; color: root.cSub; opacity: pwd.text.length === 0 ? 0.6 : 0
                        font.family: mainFont.name; font.pixelSize: 14 * s; font.letterSpacing: 2 * s
                        Behavior on opacity { NumberAnimation { duration: 200 } }
                    }

                    // Cursor
                    Rectangle {
                        id: cursor; width: 2 * s; height: 18 * s; color: root.cInk; anchors.verticalCenter: parent.verticalCenter
                        x: pwd.cursorRectangle.x; visible: pwd.focus && pwd.text.length > 0
                        SequentialAnimation { loops: Animation.Infinite; running: cursor.visible; NumberAnimation { target: cursor; property: "opacity"; from: 1.0; to: 0.1; duration: 450 } NumberAnimation { target: cursor; property: "opacity"; from: 0.1; to: 1.0; duration: 450 } }
                    }
                }
                
                MouseArea { anchors.fill: parent; cursorShape: Qt.ArrowCursor; onClicked: pwd.forceActiveFocus() }
            }

            // Error
            Text {
                id: errorMsg; anchors.horizontalCenter: parent.horizontalCenter
                text: ""; color: root.cPink; font.family: mainFont.name; font.pixelSize: 12 * s; font.letterSpacing: 1 * s
                visible: text !== ""
            }
        }
    }

    // Wiring
    Connections {
        target: lock
        function onFailed() { errorMsg.text = "try again" }
    }

    function doLogin() {
        lock.unlock(pwd.text)
        pwd.text = ""
    }
}
