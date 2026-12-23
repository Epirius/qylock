import QtQuick
import Quickshell
import Quickshell.Services.Pam

// Fingerprint unlock beside the password: a second PAM conversation on the
// `qylock-fprint` service (/etc/pam.d/qylock-fprint, pam_fprintd only).
// pam_fprintd takes a few scans per round; a round that ends without a match
// counts, and after `maxRounds` of them only the password unlocks. Anything
// else ending a round (no finger before pam_fprintd's timeout, no reader, a
// reader gone with suspend) starts another one, sooner after a long round
// than after a quick failure.
// Lock.qml turns it on (QYLOCK_FINGERPRINT=1, not in preview).
Scope {
    id: root

    property bool enabled: false
    readonly property int maxRounds: 3

    // off, listening, failed (no match, listening again), exhausted
    // (only the password now), unavailable (no reader, retrying)
    property string status: "off"
    property int failedRounds: 0
    property int errors: 0
    property bool stopped: false
    property real roundStart: 0

    signal succeeded()

    function start() {
        if (!enabled || stopped || pam.active || failedRounds >= maxRounds) return;
        roundStart = Date.now();
        pam.start();
        if (!pam.active) {
            console.warn("Fingerprint: PAM didn't start: is the qylock-fprint PAM service installed?");
            status = "unavailable";
            retryLater();
        } else {
            status = "listening";
        }
    }

    function stop() {
        stopped = true;
        retryTimer.stop();
        if (pam.active) pam.abort();
    }

    function retryLater() {
        // A round that ran a while timed out waiting for a finger: listen
        // again now. Quick errors back off, up to a minute.
        if (Date.now() - roundStart > 10000) errors = 0;
        else errors++;
        retryTimer.interval = errors === 0 ? 100 : Math.min(1000 * Math.pow(2, errors - 1), 60000);
        retryTimer.restart();
    }

    PamContext {
        id: pam
        config: "qylock-fprint"

        // pam_fprintd only informs; should anything ask, there's no answer.
        // On every message: responseRequiredChanged stays quiet when a prompt
        // follows a prompt, and the round would wait forever.
        onPamMessage: if (responseRequired) respond("")

        // Errors also end here, as PamResult.Error.
        onCompleted: (result) => {
            if (root.stopped) return;
            if (result === PamResult.Success) {
                root.status = "off";
                root.succeeded();
            } else if (result === PamResult.Failed || result === PamResult.MaxTries) {
                root.failedRounds++;
                root.errors = 0;
                if (root.failedRounds >= root.maxRounds) {
                    root.status = "exhausted";
                } else {
                    root.status = "failed";
                    retryTimer.interval = 800;
                    retryTimer.restart();
                }
            } else {
                root.status = "unavailable";
                root.retryLater();
            }
        }
    }

    Timer {
        id: retryTimer
        onTriggered: root.start()
    }

    Component.onCompleted: start()
}
