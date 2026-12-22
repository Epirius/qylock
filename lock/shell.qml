import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "./shim"

// Exit status: 0 once unlocked, by us or by another lock client, or when the
// compositor refused the lock. 1 when it failed, possibly while holding the
// lock, which then stays locked until another lock client takes over.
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

    function fail(reason) {
        console.error(reason);
        Qt.exit(1);
    }

    SddmShim {
        id: sddmShim
        themePath: shellRoot.themePath
    }

    Connections {
        target: sddmShim.sddm
        function onLoginSucceeded() {
            if (shellRoot.authenticated) return;
            shellRoot.authenticated = true;
            // Lets the theme play its unlock animation.
            unlockTimer.interval = parseInt(shellRoot.config.unlockDelay) || 100;
            unlockTimer.start();
        }
    }

    Timer {
        id: unlockTimer
        onTriggered: {
            lock.locked = false;
            quitTimer.start();
        }
    }

    // A lock client that disconnects before its unlock request reaches the
    // compositor leaves the session locked: give the event loop time to send it.
    Timer {
        id: quitTimer
        interval: 200
        onTriggered: Qt.exit(0)
    }

    // Hyprland (with misc:allow_session_lock_restore) neither refuses a second
    // lock client nor tells the first when a second takes the session over.
    // Once someone else has unlocked the session, exit instead of lingering
    // as a process that looks like a lock.
    Timer {
        running: lock.secure && !shellRoot.authenticated
        interval: 2000
        repeat: true
        onTriggered: lockedCheck.running = true
    }

    Process {
        id: lockedCheck
        command: ["hyprctl", "locked"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (this.text.trim() === "false" && !shellRoot.authenticated) {
                    console.warn("Another lock client unlocked the session");
                    Qt.exit(0);
                }
            }
        }
    }

    // Hyprland ignores a lock request while another is still being set up.
    Timer {
        running: !lock.secure && !shellRoot.authenticated
        interval: 10000
        onTriggered: shellRoot.fail("The compositor never confirmed the lock")
    }

    Component {
        id: themeComponent
        Loader {
            anchors.fill: parent
            source: "file://" + shellRoot.themePath + "/Main.qml"

            onLoaded: item.forceActiveFocus()
            onStatusChanged: {
                if (status === Loader.Error) shellRoot.fail("Failed to load theme: " + source);
            }
        }
    }

    WlSessionLock {
        id: lock
        locked: true

        // Without our unlock: the compositor refused the lock (another lock
        // client holds the session) or ended it. Staying would leave a process
        // that looks like a lock but covers nothing.
        onLockedChanged: {
            if (!locked && !shellRoot.authenticated) {
                console.warn("The compositor refused or ended the lock");
                Qt.exit(0);
            }
        }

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
