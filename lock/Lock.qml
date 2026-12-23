import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam

// What a theme gets as `lock`:
//   lock.unlock(password)  check a password; the session's user, always.
//                          One given during a check waits for it to end
//   lock.succeeded()       signal: the password was right; the lock ends
//                          100 ms later
//   lock.failed()          signal: wrong, or the check failed
//   lock.busy              a password is being checked
//   lock.user              the login name, what themes show
//   lock.config            theme.conf's keys, as strings
//   lock.background        the theme's bg.mp4, looped, cropped to fill:
//                          `Loader { sourceComponent: lock.background }`
//   lock.fingerprint       .enabled, .status (off, listening, failed,
//                          exhausted, unavailable), .failedRounds: see
//                          Fingerprint.qml; a match also emits succeeded()
// The shell gives the theme focus: a theme marks its password field
// `focus: true` and never takes focus itself, except on a click.
Scope {
    id: root

    property string themePath: ""
    property bool preview: false

    readonly property string user: Quickshell.env("USER") || ""
    readonly property var config: parse(themeConf.text())
    readonly property bool busy: pam.active
    readonly property var fingerprint: fprint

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

    // theme.conf: key=value lines; sections and comments are skipped.
    function parse(text) {
        const result = {};
        for (let line of text.split("\n")) {
            line = line.trim();
            if (line === "" || line.startsWith("[") || line.startsWith("#")) continue;
            const eq = line.indexOf("=");
            if (eq > 0) result[line.substring(0, eq).trim()] = line.substring(eq + 1).trim();
        }
        return result;
    }

    // Read before the theme loads: themes use config while they're created.
    FileView {
        id: themeConf
        path: root.themePath ? root.themePath + "/theme.conf" : ""
        blockLoading: true
        printErrors: false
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
