import QtQuick
import QtQuick.Window
import Qt5Compat.GraphicalEffects

// Night City
Rectangle {
    // Wayland Cursor Fix
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.ArrowCursor
        z: -1
    }
    readonly property real s: Screen.height / 768
    id: root; width: Screen.width; height: Screen.height; color: "#060810"
    
    property real ui: 0

    readonly property color signTeal: "#50c8d8"
    readonly property color signPink: "#d06880"
    readonly property color winAmber: "#c8804a"
    readonly property color textWhite: "#e8e4f0"

    FontLoader { id: pf; source: "font/PixelifySans-Bold.ttf" }

    Component.onCompleted: { fadeAnim.start() }
    NumberAnimation { id: fadeAnim; target: root; property: "ui"; from: 0; to: 1; duration: 1500; easing.type: Easing.OutSine }

    Loader { anchors.fill: parent; source: "BackgroundVideo.qml" }

    // Dark Overlay
    Rectangle { anchors.fill: parent; color: "black"; opacity: 0.3 }

    // Rain FX
    Repeater {
        model: 40
        delegate: Item {
            id: drop
            property real sx:  Math.random() * root.width
            property real dur: 800 + Math.random() * 1200
            property real dl:  Math.random() * 3000
            property real len: (20 + Math.random() * 30) * s
            x: sx; y: -drop.len; width: 1 * s; height: drop.len; opacity: 0
            Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0.0; color: "transparent" } GradientStop { position: 1.0; color: "#8050c8d8" } } }
            SequentialAnimation {
                running: true; loops: Animation.Infinite
                PauseAnimation { duration: drop.dl }
                ParallelAnimation {
                    NumberAnimation { target: drop; property: "y"; from: -drop.len; to: root.height + drop.len; duration: drop.dur; easing.type: Easing.Linear }
                    SequentialAnimation {
                        NumberAnimation { target: drop; property: "opacity"; to: 0.6; duration: drop.dur * 0.1 }
                        PauseAnimation  { duration: drop.dur * 0.8 }
                        NumberAnimation { target: drop; property: "opacity"; to: 0; duration: drop.dur * 0.1 }
                    }
                }
            }
        }
    }

    // HUD Units

    // Clock Section
    Column {
        anchors.left: parent.left; anchors.top: parent.top; anchors.margins: 60 * s
        spacing: 10 * s; opacity: root.ui
        
        Row {
            spacing: 20 * s
            Text {
                id: hT; text: Qt.formatTime(new Date(), "HH")
                color: "white"; font.family: pf.name; font.pixelSize: 100 * s; font.letterSpacing: -5 * s
                Timer { interval: 60000; running: true; repeat: true; onTriggered: hT.text = Qt.formatTime(new Date(), "HH") }
                layer.enabled: true; layer.effect: DropShadow { color: "#80000000"; radius: 6; samples: 8; horizontalOffset: 2 * s; verticalOffset: 2 * s }
            }
            
            // Neon Needle
            Rectangle { width: 4 * s; height: 80 * s; color: root.signPink; anchors.verticalCenter: parent.verticalCenter; radius: 2 * s }
            
            Text {
                id: mT; text: Qt.formatTime(new Date(), "mm")
                color: root.signTeal; font.family: pf.name; font.pixelSize: 100 * s; font.letterSpacing: -5 * s
                Timer { interval: 1000; running: true; repeat: true; onTriggered: mT.text = Qt.formatTime(new Date(), "mm") }
                layer.enabled: true; layer.effect: DropShadow { color: "#80000000"; radius: 6; samples: 8; horizontalOffset: 2 * s; verticalOffset: 2 * s }
            }
        }
        
        Text {
            text: Qt.formatDate(new Date(), "dddd, MMMM d").toUpperCase()
            color: "white"; font.family: pf.name; font.pixelSize: 12 * s; font.letterSpacing: 8 * s
            opacity: 0.8
            layer.enabled: true; layer.effect: DropShadow { color: "#80000000"; radius: 4; samples: 8; horizontalOffset: 1; verticalOffset: 1 }
        }
    }

    // Login Area
    Column {
        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottomMargin: 80 * s
        width: 360 * s; spacing: 30 * s; opacity: root.ui

        // User Field
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: unt.implicitWidth; height: unt.implicitHeight
            Text {
                id: unt
                text: lock.realName.toUpperCase()
                color: root.textWhite; font.family: pf.name; font.pixelSize: 22 * s; font.letterSpacing: 6 * s
                layer.enabled: true; layer.effect: DropShadow { color: "#80000000"; radius: 4; samples: 8; horizontalOffset: 1; verticalOffset: 1 }
            }
        }

        // Pass Field
        Item {
            width: parent.width; height: 40 * s
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1 * s; color: root.signPink; opacity: pwd.activeFocus ? 1.0 : 0.3 }
            Rectangle { id: activeBar; anchors.bottom: parent.bottom; width: pwd.activeFocus ? parent.width : 0; height: 2 * s; color: root.signPink; Behavior on width { NumberAnimation {duration: 400; easing.type: Easing.OutExpo} } }
            TextInput {
                id: pwd; anchors.fill: parent; color: root.signPink; font.family: pf.name; font.pixelSize: 18 * s; font.letterSpacing: 6 * s
                echoMode: TextInput.Password; onTextEdited: err.text = ""; passwordCharacter: "─"; focus: true; clip: true; horizontalAlignment: TextInput.AlignHCenter; verticalAlignment: TextInput.AlignVCenter
                cursorVisible: false; cursorDelegate: Item { width: 0; height: 0 }
                selectionColor: root.signPink
                property bool wasClicked: false
                onActiveFocusChanged: if (!activeFocus && text.length === 0) wasClicked = false
                Keys.onReturnPressed: doLogin(); Keys.onEnterPressed: doLogin()
            }
            Text { 
                anchors.centerIn: parent; text: "CONNECTING..."; color: root.signTeal; font.family: pf.name; font.pixelSize: 12 * s; font.letterSpacing: 4 * s
                opacity: pwd.text.length === 0 ? 0.3 : 0
                Behavior on opacity { NumberAnimation { duration: 400; easing.type: Easing.InOutSine } }
            }
            Rectangle {
                id: customCursor
                width: 2 * s; height: 20 * s
                color: root.signPink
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

        Text { id: err; text: ""; height: 12 * s; verticalAlignment: Text.AlignBottom; color: "#ff4444"; anchors.horizontalCenter: parent.horizontalCenter; font.family: pf.name; font.pixelSize: 12 * s }
    }

    Connections {
        target: lock
        function onFailed() { err.text = "ACCESS DENIED" }
    }
    function doLogin() { lock.unlock(pwd.text); pwd.text = "" }
}
