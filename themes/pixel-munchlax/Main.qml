import QtQuick
import QtQuick.Window
import Qt5Compat.GraphicalEffects
import Qt.labs.folderlistmodel

// Munchlax Layout
Rectangle {
    // Wayland Cursor Fix
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.ArrowCursor
        z: -1
    }
    readonly property real s: Screen.height / 768
    id: root; width: Screen.width; height: Screen.height; color: "#25787d"
    property real ui: 0

    // Theme Colors
    readonly property color mTeal: "#50dfd4"
    readonly property color mCream: "#fcf8eb"
    readonly property color mOrange: "#f4a261"

    FolderListModel { id: fontFolder; folder: Qt.resolvedUrl("font"); nameFilters: ["*.ttf", "*.otf"] }
    FontLoader { id: pf; source: fontFolder.count > 0 ? "font/" + fontFolder.get(0, "fileName") : "" }

    Component.onCompleted: { fadeAnim.start() }
    NumberAnimation { id: fadeAnim; target: root; property: "ui"; from: 0; to: 1; duration: 600; easing.type: Easing.OutSine }

    Loader { anchors.fill: parent; source: "BackgroundVideo.qml" }

    // Bottom Overlay
    Rectangle {
        anchors.bottom: parent.bottom; anchors.left: parent.left; anchors.right: parent.right
        height: 360 * s; opacity: root.ui
        gradient: Gradient { GradientStop { position: 0.0; color: "transparent" } GradientStop { position: 1.0; color: "#d0000000" } }
    }

    // Clock View
    Column {
        anchors.top: parent.top; anchors.right: parent.right; anchors.margins: 60 * s
        spacing: 4 * s; opacity: root.ui

        Item {
            anchors.right: parent.right
            width: cd.implicitWidth; height: cd.implicitHeight
            Text { text: cd.text; color: "#80000000"; font: cd.font; x: 2*s; y: 2*s }
            Text {
                id: cd
                text: Qt.formatDate(new Date(), "dddd, MMMM d").toUpperCase()
                color: root.mTeal; font.family: pf.name; font.pixelSize: 18 * s; font.letterSpacing: 6 * s
            }
        }

        Item {
            anchors.right: parent.right
            width: ct.implicitWidth; height: ct.implicitHeight
            Text { text: ct.text; color: "#80000000"; font: ct.font; x: 3*s; y: 3*s }
            Text {
                id: ct
                text: Qt.formatTime(new Date(), "HH:mm")
                color: root.mCream; font.family: pf.name; font.pixelSize: 96 * s
                Timer { interval: 1000; running: true; repeat: true; onTriggered: ct.text = Qt.formatTime(new Date(), "HH:mm") }
            }
        }
    }

    // Login View
    Item {
        anchors.bottom: parent.bottom; anchors.left: parent.left; anchors.margins: 60 * s
        width: 300 * s; height: 160 * s; opacity: root.ui

        Column {
            anchors.bottom: parent.bottom; anchors.left: parent.left; spacing: 20 * s; width: 280 * s

            Item {
                anchors.left: parent.left
                width: un.implicitWidth; height: un.implicitHeight
                Text { text: un.text; color: "#80000000"; font: un.font; x: 2*s; y: 2*s }
                Text {
                    id: un
                    text: lock.realName.toUpperCase()
                    color: root.mCream; font.family: pf.name; font.pixelSize: 22 * s; font.letterSpacing: 4 * s
                }
            }

            Item {
                width: parent.width; height: 36 * s
                Rectangle { anchors.bottom: parent.bottom; anchors.left: parent.left; width: parent.width; height: 1 * s; color: root.mTeal; opacity: pwd.activeFocus ? 1.0 : 0.3; Behavior on opacity { NumberAnimation {duration: 300} } }
                Rectangle { anchors.bottom: parent.bottom; anchors.left: parent.left; width: pwd.activeFocus ? parent.width : 0; height: 2 * s; color: root.mOrange; Behavior on width { NumberAnimation {duration: 300; easing.type: Easing.OutExpo} }
                    layer.enabled: true; layer.effect: Glow { color: root.mOrange; radius: 6; spread: 0.4 }
                }
                TextInput {
                    id: pwd; anchors.fill: parent; color: root.mCream; font.family: pf.name; font.pixelSize: 18 * s; font.letterSpacing: 4 * s
                    echoMode: TextInput.Password; onTextEdited: err.text = ""; passwordCharacter: "─"; focus: true; clip: true; horizontalAlignment: TextInput.AlignLeft; verticalAlignment: TextInput.AlignVCenter
                    cursorVisible: false; cursorDelegate: Item { width: 0; height: 0 }
                    selectionColor: root.mOrange
                    property bool wasClicked: false
                    onActiveFocusChanged: if (!activeFocus && text.length === 0) wasClicked = false
                    Keys.onReturnPressed: doLogin(); Keys.onEnterPressed: doLogin()
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter; anchors.left: parent.left; text: "password"; color: root.mTeal; font.family: pf.name; font.pixelSize: 14 * s; font.letterSpacing: 4 * s
                    opacity: pwd.text.length === 0 ? 0.4 : 0
                    Behavior on opacity { NumberAnimation { duration: 400; easing.type: Easing.InOutSine } }
                }
                Rectangle {
                    id: customCursor
                    width: 2 * s; height: 20 * s
                    color: root.mOrange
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

            Item {
                anchors.left: parent.left; width: 140 * s; height: 36 * s
                Rectangle { anchors.fill: parent; color: sbm.containsMouse ? root.mTeal : "transparent"; border.color: root.mTeal; border.width: 1; radius: 4 * s; Behavior on color { ColorAnimation { duration: 150 } } }
                Text { anchors.centerIn: parent; text: "LOGIN"; color: sbm.containsMouse ? "#000" : root.mCream; font.family: pf.name; font.pixelSize: 12 * s; font.letterSpacing: 4 * s; Behavior on color { ColorAnimation { duration: 150 } } }
                MouseArea { id: sbm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: doLogin() }
            }

            Text { id: err; text: ""; height: 12 * s; verticalAlignment: Text.AlignBottom; color: "#ff4444"; anchors.left: parent.left; font.family: pf.name; font.pixelSize: 12 * s }
        }
    }

    Connections {
        target: lock
        function onFailed() { err.text = "ACCESS DENIED" }
    }

    function doLogin() { lock.unlock(pwd.text); pwd.text = "" }
}
