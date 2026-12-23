import QtQuick
import QtQuick.Window
import Qt5Compat.GraphicalEffects
import Qt.labs.folderlistmodel

Rectangle {
    // Wayland Cursor Fix
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.ArrowCursor
        z: -1
    }
    readonly property real s: Screen.height / 768
    id: root; width: Screen.width; height: Screen.height; color: "#050505"
    property real ui: 0

    readonly property color lantern: "#f5aa5b"
    readonly property color lore: "#8498ab"

    FolderListModel { id: fontFolder; folder: Qt.resolvedUrl("font"); nameFilters: ["*.ttf", "*.otf"] }
    FontLoader { id: pf; source: fontFolder.count > 0 ? "font/" + fontFolder.get(0, "fileName") : "" }

    Component.onCompleted: { fadeAnim.start() }
    NumberAnimation { id: fadeAnim; target: root; property: "ui"; from: 0; to: 1; duration: 3000; easing.type: Easing.InOutQuad }

    Loader { anchors.fill: parent; source: "BackgroundVideo.qml" }

    Repeater {
        model: 60
        delegate: Rectangle {
            id: ash; width: (1 + Math.random() * 3) * s; height: width/2; color: root.lore; opacity: 0; rotation: Math.random() * 360
            x: Math.random() * root.width; y: -20 * s
            SequentialAnimation {
                running: true; loops: Animation.Infinite
                PauseAnimation { duration: Math.random() * 8000 }
                ParallelAnimation {
                    NumberAnimation { target: ash; property: "opacity"; to: 0.8; duration: 2000 }
                    NumberAnimation { target: ash; property: "y"; to: root.height + 20 * s; duration: 8000 + Math.random() * 4000 }
                    NumberAnimation { target: ash; property: "x"; to: ash.x + (Math.random()-0.5)*200*s; duration: 8000 }
                    RotationAnimation { target: ash; to: ash.rotation + 360; duration: 8000 }
                }
            }
        }
    }

    Item {
        anchors.bottom: parent.bottom; anchors.bottomMargin: 40 * s
        anchors.horizontalCenter: parent.horizontalCenter; opacity: root.ui * 0.9
        Row {
            anchors.centerIn: parent; spacing: 40 * s
            Text { text: Qt.formatDate(new Date(), "ddd, MMM d").toUpperCase(); color: root.lore; font.family: pf.name; font.pixelSize: 14 * s; font.letterSpacing: 12 * s; anchors.verticalCenter: parent.verticalCenter }
            Rectangle { width: 1; height: 40 * s; color: root.lantern; opacity: 0.3; anchors.verticalCenter: parent.verticalCenter }
            Text { id: ctxt; text: Qt.formatTime(new Date(), "HH:mm"); color: "white"; font.family: pf.name; font.pixelSize: 48 * s; font.letterSpacing: 8 * s; anchors.verticalCenter: parent.verticalCenter
                Timer { interval: 1000; running: true; repeat: true; onTriggered: ctxt.text = Qt.formatTime(new Date(), "HH:mm") }
            }
        }
    }

    Item {
        anchors.top: parent.top; anchors.horizontalCenter: parent.horizontalCenter
        width: 320 * s; height: 180 * s; opacity: root.ui
        
        Rectangle { anchors.top: parent.top; anchors.horizontalCenter: parent.horizontalCenter; width: 2 * s; height: 40 * s; color: root.lantern; opacity: 0.4 }
        
        Rectangle {
            anchors.top: parent.top; anchors.topMargin: 40 * s; anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width; height: 120 * s; color: "#d0050403"; border.color: root.lantern; border.width: 1 * s; radius: 4 * s
            
            Column {
                anchors.centerIn: parent; spacing: 16 * s; width: 260 * s
                Text { text: lock.realName.toUpperCase(); color: "white"; width: Math.min(implicitWidth, parent.width); elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter; font.family: pf.name; font.pixelSize: 16 * s; font.letterSpacing: 6 * s; anchors.horizontalCenter: parent.horizontalCenter }
                
                Item {
                    width: parent.width; height: 36 * s
                    Rectangle { anchors.fill: parent; color: "#20000000"; border.color: root.lore; border.width: 1 * s }
                    Rectangle { anchors.fill: parent; color: "transparent"; border.color: root.lantern; border.width: 1 * s; opacity: pwd.activeFocus ? 1.0 : 0.0; Behavior on opacity { NumberAnimation { duration: 300 } } }
                    TextInput {
                        id: pwd; anchors.fill: parent; color: root.lantern; font.family: pf.name; font.pixelSize: 14 * s; font.letterSpacing: 4 * s
                        echoMode: TextInput.Password; onTextEdited: err.text = ""; passwordCharacter: "x"; focus: true; clip: true; horizontalAlignment: TextInput.AlignHCenter; verticalAlignment: TextInput.AlignVCenter
                        cursorVisible: false; cursorDelegate: Item { width: 0; height: 0 }
                        selectionColor: root.lore
                        property bool wasClicked: false
                        onActiveFocusChanged: if (!activeFocus && text.length === 0) wasClicked = false
                        Keys.onReturnPressed: doLogin(); Keys.onEnterPressed: doLogin()
                    }
                    Text { 
                        anchors.centerIn: parent; text: "password..."; color: root.lore; font.family: pf.name; font.pixelSize: 12 * s; font.letterSpacing: 4 * s
                        opacity: pwd.text.length === 0 ? 0.5 : 0
                        Behavior on opacity { NumberAnimation { duration: 400; easing.type: Easing.InOutSine } }
                    }
                    Rectangle {
                        id: customCursor
                        width: 2 * s; height: 16 * s
                        color: root.lore
                        anchors.verticalCenter: parent.verticalCenter
                        x: pwd.cursorRectangle.x
                        visible: pwd.focus && (pwd.text.length > 0 || pwd.wasClicked)
                        SequentialAnimation {
                            loops: Animation.Infinite; running: customCursor.visible
                            NumberAnimation { target: customCursor; property: "opacity"; from: 1; to: 0.05; duration: 450 }
                            NumberAnimation { target: customCursor; property: "opacity"; from: 0.05; to: 1; duration: 450 }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            pwd.forceActiveFocus()
                            pwd.wasClicked = true
                        }
                    }
                }
                Text { id: err; text: ""; height: 12 * s; verticalAlignment: Text.AlignBottom; color: "#cc2222"; anchors.horizontalCenter: parent.horizontalCenter; font.family: pf.name; font.pixelSize: 10 * s }
            }
        }
    }

    Connections {
        target: lock
        function onFailed() { err.text = "ACCESS DENIED" }
    }
    function doLogin() { lock.unlock(pwd.text); pwd.text = "" }
}
