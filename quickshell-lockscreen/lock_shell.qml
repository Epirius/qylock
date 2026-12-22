import QtQuick
import Quickshell
import Quickshell.Wayland
import QtMultimedia
import "./shim"


ShellRoot {
    id: shellRoot

    property string activeTheme: Quickshell.env("QS_THEME") || "nier-automata"
    property string themePath: Quickshell.env("QS_THEME_PATH") || (Quickshell.shellDir + "/themes_link/" + activeTheme)

    readonly property var sddm: sddmShim.sddm
    readonly property var config: sddmShim.config
    readonly property var userModel: sddmShim.userModel
    readonly property var sessionModel: sddmShim.sessionModel
    readonly property var keyboard: sddmShim.keyboard
    property bool authenticated: false
    property bool sessionLocked: true
    readonly property string exitOverlay: sddmShim.config.exitOverlay || ""
    property bool exiting: false
    signal playExit()

    SddmShim {
        id: sddmShim
        themePath: shellRoot.themePath
    }

    Connections {
        target: sddmShim.sddm
        function onLoginSucceeded() {
            shellRoot.authenticated = true

            // Hyprland session lock fix
            if (Quickshell.env("XDG_CURRENT_DESKTOP") === "Hyprland" || !!Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")) {
                Quickshell.execDetached(["hyprctl", "keyword", "misc:allow_session_lock_restore", "1"]);
            }
            Quickshell.execDetached(["loginctl", "unlock-session"]);

            // Dynamic exit delay
            if (shellRoot.exitOverlay !== "") {
                shellRoot.exiting = true;
                unlockTimer.start();
                quitTimer.interval = 4000;
                quitTimer.start();
                return;
            }
            let delay = 100;
            if (activeTheme.includes("clockwork") && sddmShim.config.enableWindup === "true") {
                delay = 500;
            } else if (activeTheme.includes("bioshock-infinite")) {
                delay = 900;
            }
            quitTimer.interval = delay;
            quitTimer.start()
        }
    }

    Timer {
        id: quitTimer
        interval: 3000
        onTriggered: {
            shellRoot.sessionLocked = false
            Qt.quit()
        }
    }

    Timer {
        id: unlockTimer
        interval: 520
        onTriggered: {
            shellRoot.sessionLocked = false
            shellRoot.playExit()
        }
    }

    Variants {
        model: shellRoot.exiting ? Quickshell.screens : []
        delegate: PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            mask: Region {}
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            Loader {
                id: exitLoader
                anchors.fill: parent
                source: "file://" + shellRoot.themePath + "/" + shellRoot.exitOverlay
                onStatusChanged: if (status === Loader.Error) Qt.quit()
            }
            Connections {
                target: shellRoot
                function onPlayExit() { if (exitLoader.item) exitLoader.item.start() }
            }
            Connections {
                target: exitLoader.item
                function onFinished() { Qt.quit() }
            }
        }
    }

    Component {
        id: themeComponent
        Loader {
            anchors.fill: parent
            source: "file://" + shellRoot.themePath + "/Main.qml"
            
            onLoaded: {
                item.forceActiveFocus()
            }
            onStatusChanged: {
                if (status === Loader.Error) {
                    console.error("FAILED to load theme:", source)
                }
            }
        }
    }

    WlSessionLock {
        id: lock
        locked: shellRoot.sessionLocked
        surface: Component {
            WlSessionLockSurface {
                color: "black"
                
                // Absorb unhandled gestures
                PinchHandler { target: null }
                WheelHandler { target: null }
                
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                    hoverEnabled: true
                    onWheel: (wheel) => { wheel.accepted = true }
                }

                Loader {
                    anchors.fill: parent
                    sourceComponent: themeComponent
                }
            }
        }
    }
}
