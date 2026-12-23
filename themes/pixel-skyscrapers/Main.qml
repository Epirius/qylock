import QtQuick
import QtQuick.Window
import Qt5Compat.GraphicalEffects

// Skyscrapers Layout
Rectangle {
    // Wayland Cursor Fix
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.ArrowCursor
        z: -1
    }
    readonly property real s: Screen.height / 768
    id: root; width: Screen.width; height: Screen.height; color: "#14101a"
    
    property real ui: 0

    readonly property color roseUI: "#d05870"
    readonly property color peachSky: "#f0a060"
    readonly property color sunCream: "#fae8d0"
    readonly property color silhouettes: "#303c44"

    FontLoader { id: pf; source: "font/PixelifySans-Bold.ttf" }

    Component.onCompleted: { fadeAnim.start() }
    NumberAnimation { id: fadeAnim; target: root; property: "ui"; from: 0; to: 1; duration: 2000; easing.type: Easing.OutSine }

    Loader { anchors.fill: parent; source: "BackgroundVideo.qml" }

    // View Overlays
    Rectangle { anchors.top: parent.top; width: parent.width; height: 160 * s; gradient: Gradient { GradientStop { position: 0.0; color: "#60000000" } GradientStop { position: 1.0; color: "transparent" } } }
    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 240 * s; gradient: Gradient { GradientStop { position: 0.0; color: "transparent" } GradientStop { position: 1.0; color: "#90000000" } } }

    // HUD Section

    // Clock Unit
    Column {
        anchors.top: parent.top; anchors.left: parent.left; anchors.margins: 60 * s
        spacing: 4 * s; opacity: root.ui
        
        Text {
            id: clk; text: Qt.formatTime(new Date(), "HH:mm")
            color: root.sunCream; font.family: pf.name; font.pixelSize: 84 * s; font.letterSpacing: -2 * s
            Timer { interval: 1000; running: true; repeat: true; onTriggered: clk.text = Qt.formatTime(new Date(), "HH:mm") }
            layer.enabled: true; layer.effect: DropShadow { color: "#aa000000"; radius: 6; samples: 8; horizontalOffset: 2 * s; verticalOffset: 2 * s }
        }
        Text {
            text: Qt.formatDate(new Date(), "dddd, MMMM d").toUpperCase()
            color: root.roseUI; font.family: pf.name; font.pixelSize: 12 * s; font.letterSpacing: 4 * s
        }
    }

    // Login Unit
    Column {
        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; anchors.margins: 60 * s
        width: 320 * s; spacing: 20 * s; opacity: root.ui

        // User Select
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: unt.implicitWidth; height: unt.implicitHeight
            Text {
                id: unt
                text: lock.realName.toUpperCase()
                color: root.sunCream; font.family: pf.name; font.pixelSize: 22 * s; font.letterSpacing: 4 * s
                layer.enabled: true; layer.effect: DropShadow { color: "#80000000"; radius: 4; samples: 8; horizontalOffset: 1; verticalOffset: 1 }
            }
        }

        // Pass Input
        Item {
            width: parent.width; height: 36 * s
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1 * s; color: root.roseUI; opacity: pwd.activeFocus ? 1.0 : 0.4 }
            Rectangle { anchors.bottom: parent.bottom; width: pwd.activeFocus ? parent.width : 0; height: 2 * s; color: root.peachSky; anchors.horizontalCenter: parent.horizontalCenter; Behavior on width { NumberAnimation {duration: 300; easing.type: Easing.OutExpo} } }
            TextInput {
                id: pwd; anchors.fill: parent; color: root.peachSky; font.family: pf.name; font.pixelSize: 18 * s; font.letterSpacing: 4 * s
                echoMode: TextInput.Password; onTextEdited: err.text = ""; passwordCharacter: "─"; focus: true; clip: true; horizontalAlignment: TextInput.AlignHCenter; verticalAlignment: TextInput.AlignVCenter
                cursorVisible: false; cursorDelegate: Item { width: 0; height: 0 }
                selectionColor: root.roseUI
                property bool wasClicked: false
                onActiveFocusChanged: if (!activeFocus && text.length === 0) wasClicked = false
                Keys.onReturnPressed: doLogin(); Keys.onEnterPressed: doLogin()
            }
            Text { 
                anchors.centerIn: parent; text: "password..."; color: root.roseUI; font.family: pf.name; font.pixelSize: 14 * s; font.letterSpacing: 4 * s
                opacity: pwd.text.length === 0 ? 0.5 : 0
                Behavior on opacity { NumberAnimation { duration: 400; easing.type: Easing.InOutSine } }
            }
            Rectangle {
                id: customCursor
                width: 2 * s; height: 20 * s
                color: root.roseUI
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

        // Login Button
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 140 * s; height: 36 * s
            Rectangle { anchors.fill: parent; color: sbm.containsMouse ? root.roseUI : "transparent"; border.color: root.roseUI; border.width: 1; radius: 4 * s; Behavior on color { ColorAnimation { duration: 150 } } }
            Text { anchors.centerIn: parent; text: "LOG IN"; color: sbm.containsMouse ? "#000" : root.sunCream; font.family: pf.name; font.pixelSize: 12 * s; font.letterSpacing: 4 * s; Behavior on color { ColorAnimation { duration: 150 } } }
            MouseArea { id: sbm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: doLogin() }
        }
        Text { id: err; text: ""; height: 12 * s; verticalAlignment: Text.AlignBottom; color: "#ff5555"; anchors.horizontalCenter: parent.horizontalCenter; font.family: pf.name; font.pixelSize: 12 * s }
    }

    Connections {
        target: lock
        function onFailed() { err.text = "ACCESS DENIED" }
    }
    function doLogin() { lock.unlock(pwd.text); pwd.text = "" }
}
