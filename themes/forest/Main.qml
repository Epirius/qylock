import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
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
    readonly property color fgColor: "#ffffff"
    readonly property color accentColor: "#d3eaad" 
    
    // State
    property real uiOpacity: 0
    property bool loginError: false

    // Fonts
    FolderListModel { id: fontFolder; folder: Qt.resolvedUrl("font"); nameFilters: ["*.ttf", "*.otf"] }
    FontLoader { id: mainFont; source: fontFolder.count > 0 ? "font/" + fontFolder.get(0, "fileName") : "" }

    function capitalize(str) { if (!str) return ""; return str.charAt(0).toUpperCase() + str.slice(1); }
    
    // Login
    function login() {
        lock.unlock(passInput.text)
        passInput.text = ""
    }
    
    Connections { 
        target: lock
        function onFailed() { 
            errText.text = "ACCESS DENIED"
        } 
    }

    // Background
    Rectangle { anchors.fill: parent; color: "#010801"; z: -1000 }
    
    MediaPlayer {
        id: player; source: lock.config.background || "bg.mp4"; autoPlay: true
        videoOutput: bgVideo; loops: MediaPlayer.Infinite
        Component.onCompleted: player.play()
    }
    VideoOutput { id: bgVideo; anchors.fill: parent; fillMode: VideoOutput.PreserveAspectCrop; z: -500 }


    // Glass
    ShaderEffectSource { id: baseVideoSource; sourceItem: bgVideo; visible: false; live: true; recursive: false }
    FastBlur { id: globalGlassBlur; anchors.fill: parent; source: baseVideoSource; radius: 96; z: -1000; visible: true }

    component LiquidGlass: Item {
        id: lg
        property real glassRadius: 22 * s
        property color glassTint: "#55101a10"
        property real borderWidth: 1.0 * s
        property real blurBrightness: -0.10
        property color topRimColor: "#ccffffff"
        
        Behavior on blurBrightness { NumberAnimation { duration: 300 } }
        anchors.fill: parent
        
        Rectangle { id: maskRect; anchors.fill: parent; radius: lg.glassRadius; visible: false }

        ShaderEffectSource {
            id: localBlur; sourceItem: globalGlassBlur; visible: false
            sourceRect: {
                var pos = lg.mapToItem(root, 0, 0);
                return Qt.rect(pos.x, pos.y, lg.width, lg.height);
            }
        }

        BrightnessContrast {
            id: darkenEffect; anchors.fill: parent; source: localBlur; visible: false
            brightness: lg.blurBrightness
            contrast: 0.10
        }

        OpacityMask { anchors.fill: parent; source: darkenEffect; maskSource: maskRect }

        Rectangle { anchors.fill: parent; radius: lg.glassRadius; color: lg.glassTint }

        Rectangle {
            id: topRimSrc
            anchors.fill: parent
            radius: lg.glassRadius
            color: "transparent"
            border.color: lg.topRimColor
            border.width: lg.borderWidth
            visible: false
        }
        Rectangle {
            id: topRimMask
            anchors.fill: parent
            visible: false
            gradient: Gradient {
                GradientStop { position: 0.0;  color: "white" }
                GradientStop { position: 0.08; color: "transparent" }
            }
        }
        OpacityMask { anchors.fill: parent; source: topRimSrc; maskSource: topRimMask }

        Rectangle {
            id: bottomRimSrc
            anchors.fill: parent
            radius: lg.glassRadius
            color: "transparent"
            border.color: "#40ffffff"
            border.width: lg.borderWidth
            visible: false
        }
        Rectangle {
            id: bottomRimMask
            anchors.fill: parent
            visible: false
            gradient: Gradient {
                GradientStop { position: 0.92; color: "transparent" }
                GradientStop { position: 1.0;  color: "white" }
            }
        }
        OpacityMask { anchors.fill: parent; source: bottomRimSrc; maskSource: bottomRimMask }
    }

    // Clock
    Item {
        id: clockPebble
        x: 100 * s; y: 100 * s
        width: 360 * s; height: 180 * s
        opacity: root.uiOpacity
        scale: 1.0
        
        layer.enabled: true; layer.effect: DropShadow { transparentBorder: true; color: "#35000000"; radius: 30*s; samples: 81; verticalOffset: 10 * s }
        
        LiquidGlass { glassRadius: 25 * s }
    
        Column {
            anchors.centerIn: parent; anchors.verticalCenterOffset: -8 * s; spacing: 5 * s
            Text {
                id: clockText; text: Qt.formatTime(new Date(), "HH:mm")
                font.family: mainFont.name; font.pixelSize: 90 * s; font.weight: Font.Medium; color: "white"; font.letterSpacing: -2 * s; opacity: 0.95; anchors.horizontalCenter: parent.horizontalCenter
                Timer { interval: 1000; running: true; repeat: true; onTriggered: clockText.text = Qt.formatTime(new Date(), "HH:mm") }
            }
            Text {
                text: Qt.formatDate(new Date(), "dddd, MMMM d").toUpperCase(); font.family: mainFont.name; font.pixelSize: 15 * s; color: root.accentColor
                font.letterSpacing: 4 * s; horizontalAlignment: Text.AlignHCenter; opacity: 0.7; anchors.horizontalCenter: parent.horizontalCenter
            }
        }
    }

    // Widget
    Item {
        id: mainPanelStack
        anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 100 * s
        width: 440 * s; height: 170 * s
        opacity: root.uiOpacity

        // Users
        Item {
            width: parent.width; height: 75 * s; y: 0
            layer.enabled: true; layer.effect: DropShadow { transparentBorder: true; color: "#35000000"; radius: 30*s; verticalOffset: 10 * s }
            
            LiquidGlass { glassRadius: 22 * s }

            Row {
                anchors.left: parent.left; anchors.top: parent.top; anchors.leftMargin: 20 * s; anchors.topMargin: 15 * s; height: 45 * s; spacing: 15 * s
                Rectangle {
                    width: 45 * s; height: 45 * s; radius: 22.5 * s; color: root.accentColor; anchors.verticalCenter: parent.verticalCenter
                    Text { anchors.centerIn: parent; text: lock.realName.charAt(0).toUpperCase(); font.pixelSize: 18 * s; font.weight: Font.Black; color: "#0d1b0d" }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text { text: "WELCOME BACK"; font.family: mainFont.name; font.pixelSize: 12 * s; color: "white"; opacity: 0.5; font.letterSpacing: 2 * s }
                    Text { text: lock.realName.toUpperCase(); font.family: mainFont.name; font.pixelSize: 22 * s; font.weight: Font.Bold; color: "white"; font.letterSpacing: 1 * s }
                }
            }
        }

        // Target
        Item {
            id: passwordCard; width: parent.width; height: 75 * s; y: 95 * s
            layer.enabled: true; layer.effect: DropShadow { transparentBorder: true; color: passInput.activeFocus ? "#33d3eaad" : "#35000000"; radius: 30*s; verticalOffset: 8 * s }
            LiquidGlass {
                glassRadius: 22 * s
                blurBrightness: passInput.activeFocus ? -0.05 : -0.10
                topRimColor: passInput.activeFocus ? root.accentColor : "#ccffffff"
                borderWidth: passInput.activeFocus ? 1.5 * s : 1.0 * s
            }
            TextInput {
                id: passInput; anchors.fill: parent; anchors.leftMargin: 25 * s; anchors.rightMargin: 25 * s
                anchors.verticalCenterOffset: 2 * s
                verticalAlignment: TextInput.AlignVCenter; echoMode: TextInput.Password; passwordCharacter: "●"
                font.family: mainFont.name; font.pixelSize: 22 * s; color: root.accentColor; clip: true; focus: true; selectionColor: "white"
                font.letterSpacing: 4 * s; onAccepted: root.login()
                onTextEdited: errText.text = ""
                property bool wasClicked: false
                onActiveFocusChanged: if (!activeFocus && text.length === 0) wasClicked = false
                cursorVisible: false; cursorDelegate: Item { width: 0; height: 0 }
                Text { 
                    text: "Enter Passcode"; anchors.fill: parent; verticalAlignment: Text.AlignVCenter; color: "white"; font.italic: true; font.pixelSize: 18 * s
                    opacity: (passInput.text.length === 0 && errText.text === "") ? 0.3 : 0
                    Behavior on opacity { NumberAnimation { duration: 400; easing.type: Easing.InOutSine } }
                }
                Text {
                    id: errText
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 25 * s
                    text: ""
                    color: "#ff6666"
                    font.family: mainFont.name
                    font.pixelSize: 9 * s
                    font.letterSpacing: 2 * s
                }
                Rectangle {
                    id: customCursor
                    width: 2.2 * s; height: 26 * s
                    color: root.accentColor
                    anchors.verticalCenter: parent.verticalCenter
                    x: passInput.cursorRectangle.x - width/2 + 2 * s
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
            }
        }

        // Enter
        Item {
            anchors.right: parent.right; anchors.rightMargin: 15 * s; y: 95 * s + 15 * s
            width: 44 * s; height: 1.0 * width; z: 50
            opacity: passInput.text.length > 0 ? 1.0 : 0.0
            scale: innerLoginMouse.containsMouse ? 1.15 : 1.0; Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutBack } }
            Behavior on opacity { NumberAnimation { duration: 300 } }
            
            layer.enabled: true; layer.effect: DropShadow { transparentBorder: true; color: "#45000000"; radius: 20*s; verticalOffset: 5 * s }

            LiquidGlass { glassRadius: width/2; blurBrightness: innerLoginMouse.containsMouse ? -0.05 : -0.10; topRimColor: innerLoginMouse.containsMouse ? root.accentColor : "#ccffffff" }
            Text { anchors.centerIn: parent; text: "→"; font.pixelSize: 22 * s; color: "white"; opacity: innerLoginMouse.containsMouse ? 1.0 : 0.7 }
            MouseArea { id: innerLoginMouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.login(); cursorShape: Qt.PointingHandCursor }
        }
    }

    // Boot
    NumberAnimation { id: fadeIn; target: root; property: "uiOpacity"; to: 1; duration: 2500; easing.type: Easing.OutCubic }
    Component.onCompleted: { fadeIn.start() }
}
