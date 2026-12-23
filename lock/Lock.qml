import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam

// What a theme gets as `lock`:
//   lock.unlock(password)  check a password; the session's user, always
//   lock.succeeded()       signal: the password was right; the lock ends
//                          after `unlockDelay` ms (theme.conf), for an
//                          animation
//   lock.failed()          signal: wrong, or the check failed
//   lock.busy              a password is being checked
//   lock.user              the login name; lock.realName: the user's name
//   lock.config            theme.conf's keys, as strings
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
    readonly property string realName: {
        for (const line of passwd.text().split("\n")) {
            const fields = line.split(":");
            if (fields[0] === user) return fields[4].split(",")[0] || user;
        }
        return user;
    }
    readonly property var config: parse(themeConf.text())
    readonly property bool busy: pam.active
    readonly property var fingerprint: fprint

    signal succeeded()
    signal failed()

    // A new password replaces one still being checked; an empty one is ignored.
    function unlock(password) {
        if (!password) return;
        if (pam.active) pam.abort();
        pam.pendingPassword = password;
        pamWatchdog.restart();
        pam.start();
        // start() fails without a signal, e.g. when /etc/pam.d/qylock is missing.
        if (!pam.active) {
            pam.pendingPassword = "";
            pamWatchdog.stop();
            console.error("PAM didn't start: is the qylock PAM service installed?");
            failed();
        }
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

    FileView {
        id: passwd
        path: "/etc/passwd"
        blockLoading: true
    }

    // The user is the one we run as: PamContext's default when none is set.
    PamContext {
        id: pam
        config: "qylock"
        property string pendingPassword: ""

        onResponseRequiredChanged: {
            if (!responseRequired) return;
            if (pendingPassword === "") {
                // A second prompt (e.g. an expired password asking for a new
                // one): nothing to answer it with.
                console.warn("PAM asked for more than the password:", message);
                abort();
                pamWatchdog.stop();
                root.failed();
                return;
            }
            const password = pendingPassword;
            pendingPassword = "";
            respond(password);
        }

        // Errors also end here, as PamResult.Error.
        onCompleted: (result) => {
            pamWatchdog.stop();
            pendingPassword = "";
            if (result === PamResult.Success) {
                fprint.stop();
                root.succeeded();
            } else {
                root.failed();
            }
        }
    }

    Fingerprint {
        id: fprint
        enabled: Quickshell.env("QYLOCK_FINGERPRINT") === "1" && !root.preview
        onSucceeded: {
            if (pam.active) pam.abort();
            pam.pendingPassword = "";
            pamWatchdog.stop();
            root.succeeded();
        }
    }

    Timer {
        id: pamWatchdog
        interval: 30000
        onTriggered: {
            if (!pam.active) return;
            console.warn("PAM didn't answer within 30 s");
            pam.abort();
            pam.pendingPassword = "";
            root.failed();
        }
    }
}
