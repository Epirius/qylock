import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Started by qylock, which passes the theme and options in QYLOCK_*.
//
// Exit status: 0 once unlocked, by us or by another lock client, or when the
// compositor refused the lock. 1 when it failed (the theme didn't load, PAM
// can't run, the lock wasn't confirmed), possibly while holding the lock,
// which then stays locked until another lock client takes over.
ShellRoot {
    id: shellRoot
    // A reload would start over: `authenticated` reset, grace again.
    settings.watchFiles: false

    readonly property string activeTheme: Quickshell.env("QYLOCK_THEME") || ""
    readonly property string themePath: Quickshell.env("QYLOCK_THEME_PATH") || ""
    // The theme in a window, without locking.
    readonly property bool preview: Quickshell.env("QYLOCK_PREVIEW") === "1"
    // --grace: for this many seconds after locking, any key, click or pointer
    // movement unlocks without a password.
    readonly property int grace: parseInt(Quickshell.env("QYLOCK_GRACE")) || 0
    property bool inGrace: grace > 0
    // Set once, at start. Timers stop while suspended (grace would go on
    // after resume), the wall clock doesn't: input is checked against it.
    readonly property real graceStart: Date.now()

    property bool authenticated: false

    function fail(reason) {
        console.error(reason);
        Qt.exit(1);
    }

    // What themes use: see Lock.qml.
    Lock {
        id: lock
        themePath: shellRoot.themePath
        preview: shellRoot.preview
        onBroken: (reason) => shellRoot.fail(reason)
        // A moment for the theme to show it took the password.
        onSucceeded: shellRoot.unlock(100)
    }

    // Input during grace. Before graceStart: the clock was set back.
    function graceUnlock() {
        const now = Date.now();
        if (inGrace && now >= graceStart && now < graceStart + grace * 1000) unlock(0);
        else inGrace = false;
    }

    function unlock(delay) {
        if (authenticated) return;
        authenticated = true;
        inGrace = false;
        unlockTimer.interval = delay;
        unlockTimer.start();
    }

    // Ends grace without input; graceUnlock() checks the time itself.
    Timer {
        running: shellRoot.inGrace
        interval: shellRoot.grace * 1000
        onTriggered: shellRoot.inGrace = false
    }

    Timer {
        id: unlockTimer
        onTriggered: {
            if (shellRoot.preview) Qt.exit(0);
            sessionLock.locked = false;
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
        running: sessionLock.secure && !shellRoot.authenticated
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
        running: !shellRoot.preview && !sessionLock.secure && !shellRoot.authenticated
        interval: 10000
        onTriggered: shellRoot.fail("The compositor never confirmed the lock")
    }

    // What every lock surface (and the preview window) shows.
    Component {
        id: content

        Item {
            id: contentRoot
            anchors.fill: parent

            // Absorbs clicks and gestures the theme doesn't handle. Its cursor
            // is the one wherever the theme's items set none.
            PinchHandler { target: null }
            WheelHandler { target: null }
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                hoverEnabled: true
                cursorShape: Qt.ArrowCursor
                onWheel: (wheel) => { wheel.accepted = true }
            }

            Loader {
                id: theme
                anchors.fill: parent
                source: "file://" + shellRoot.themePath + "/Main.qml"
                // Loaders are focus scopes: with focus down the chain (here and
                // in the surface), the theme's `focus: true` item, its password
                // field, gets the keys once the surface has them.
                focus: true
                onStatusChanged: {
                    if (status === Loader.Error) shellRoot.fail("Failed to load theme: " + source);
                }
            }

            // Over the theme during grace, with the keys: the theme's password
            // field gets them back when grace ends (it keeps its focus within
            // the theme, so this is all it takes).
            Item {
                id: graceInput
                anchors.fill: parent
                visible: shellRoot.inGrace
                Keys.onPressed: (event) => {
                    event.accepted = true;
                    shellRoot.graceUnlock();
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                    hoverEnabled: true
                    // The first position comes from the surface appearing
                    // under the pointer, not from it moving.
                    property point start: Qt.point(-1, -1)
                    onPositionChanged: (mouse) => {
                        if (start.x < 0) start = Qt.point(mouse.x, mouse.y);
                        else if (Math.hypot(mouse.x - start.x, mouse.y - start.y) > 10) shellRoot.graceUnlock();
                    }
                    onPressed: shellRoot.graceUnlock()
                    onWheel: shellRoot.graceUnlock()
                }
            }

            // Over every theme: what a fingerprint did, when it didn't unlock.
            Rectangle {
                id: fingerprintHint
                property bool recent: false
                readonly property bool exhausted: lock.fingerprint.status === "exhausted"
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 28
                width: hintText.implicitWidth + 36
                height: hintText.implicitHeight + 18
                radius: height / 2
                color: "#a6000000"
                border.color: "#33ffffff"
                opacity: recent || exhausted ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 250 } }

                Text {
                    id: hintText
                    anchors.centerIn: parent
                    color: "#ffb4ab"
                    font.pixelSize: 14
                    text: fingerprintHint.exhausted
                        ? "Too many fingerprint tries: use your password"
                        : "Fingerprint not recognised"
                }

                Timer {
                    id: hintTimer
                    interval: 3000
                    onTriggered: fingerprintHint.recent = false
                }
                Connections {
                    target: lock.fingerprint
                    function onFailedRoundsChanged() {
                        fingerprintHint.recent = true;
                        hintTimer.restart();
                    }
                }
            }

            Component.onCompleted: if (shellRoot.inGrace) graceInput.focus = true
            Connections {
                target: shellRoot
                function onInGraceChanged() {
                    if (!shellRoot.inGrace) theme.focus = true;
                }
            }
        }
    }

    WlSessionLock {
        id: sessionLock
        locked: !shellRoot.preview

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

                Loader {
                    anchors.fill: parent
                    sourceComponent: content
                    focus: true
                }
            }
        }
    }

    LazyLoader {
        active: shellRoot.preview

        FloatingWindow {
            title: "qylock: " + shellRoot.activeTheme
            implicitWidth: 1280
            implicitHeight: 800
            color: "black"
            onClosed: Qt.exit(0)

            Loader {
                anchors.fill: parent
                sourceComponent: content
                focus: true
            }
        }
    }
}
