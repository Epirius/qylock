import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Services.Pam

// What a theme gets as `lock`:
//   lock.unlock(password)  check a password; the session's user, always.
//                          One given during a check waits for it to end
//   lock.succeeded()       signal: the password was right; the lock ends
//                          100 ms later
//   lock.failed()          signal: wrong, or the check failed
//   lock.user              the login name, what themes show
//   lock.now               the time, a Date updated every second: clocks
//                          and dates bind to it, e.g.
//                          `Qt.formatTime(lock.now, "HH:mm")`
//   lock.background        the theme's bg.mp4, looped, cropped to fill:
//                          `Loader { sourceComponent: lock.background }`
// The shell gives the theme focus: a theme marks its password field
// `focus: true` and never takes focus itself, except on a click.
//
// For the shell, which shows what a fingerprint did over every theme:
// `fingerprint` (.enabled, .status: off, listening, failed, exhausted,
// unavailable; .failedRounds: see Fingerprint.qml). A match also emits
// succeeded().
Scope {
    id: root

    property string themePath: ""
    property bool preview: false

    readonly property string user: Quickshell.env("USER") || ""
    readonly property var fingerprint: fprint
    property date now: new Date()

    // Built here, the URL needs the theme's path: a relative one would
    // resolve against this file.
    readonly property Component background: Component {
        VideoOutput {
            id: video
            fillMode: VideoOutput.PreserveAspectCrop

            MediaPlayer {
                source: "file://" + root.themePath + "/bg.mp4"
                autoPlay: true
                loops: MediaPlayer.Infinite
                videoOutput: video
            }
        }
    }

    signal succeeded()
    signal failed()
    // For the shell: no password can unlock, so the lock has to give way to
    // another lock client.
    signal broken(string reason)

    // A check is never cut short for a newer password: its fail delay (2 s
    // in pam_unix) is all that slows down guessing. The newest password typed
    // meanwhile waits for it instead; an empty one is ignored.
    function unlock(password) {
        if (!password) return;
        if (pam.active) pam.nextPassword = password;
        else check(password);
    }

    function check(password) {
        pam.pendingPassword = password;
        pamWatchdog.restart();
        pam.start();
        // start() fails without a signal, e.g. when /etc/pam.d/qylock is missing.
        if (!pam.active) {
            pam.pendingPassword = "";
            pamWatchdog.stop();
            broken("PAM didn't start: is the qylock PAM service installed?");
        }
    }

    // A check ended without unlocking: say so, then check what was typed meanwhile.
    function checkFailed() {
        pamWatchdog.stop();
        pam.pendingPassword = "";
        failed();
        const next = pam.nextPassword;
        pam.nextPassword = "";
        if (next) check(next);
    }

    function checkSucceeded() {
        pamWatchdog.stop();
        pam.pendingPassword = "";
        pam.nextPassword = "";
        fprint.stop();
        succeeded();
    }

    // The user is the one we run as: PamContext's default when none is set.
    PamContext {
        id: pam
        config: "qylock"
        // The password for the check running, until PAM asks for it.
        property string pendingPassword: ""
        property string nextPassword: ""

        // On every message: responseRequiredChanged stays quiet when a prompt
        // follows a prompt.
        onPamMessage: {
            if (!responseRequired) return;
            if (pendingPassword === "") {
                // A prompt after the password, from another module in the
                // stack (a one-time code, say): nothing to answer it with.
                // An empty answer lets PAM fail by itself, fail delay
                // included; aborting would skip the delay.
                console.warn("PAM asked for more than the password:", message);
                respond("");
                return;
            }
            const password = pendingPassword;
            pendingPassword = "";
            respond(password);
        }

        // Errors also end here, as PamResult.Error.
        onCompleted: (result) => {
            if (result === PamResult.Success) root.checkSucceeded();
            else root.checkFailed();
        }
    }

    Fingerprint {
        id: fprint
        enabled: Quickshell.env("QYLOCK_FINGERPRINT") === "1" && !root.preview
        onSucceeded: {
            if (pam.active) pam.abort();
            root.checkSucceeded();
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    Timer {
        id: pamWatchdog
        interval: 30000
        onTriggered: {
            if (!pam.active) return;
            console.warn("PAM didn't answer within 30 s");
            pam.abort();
            root.checkFailed();
        }
    }
}
