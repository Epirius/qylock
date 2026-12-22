import QtQuick
import Quickshell
import Quickshell.Services.Pam

Item {
    id: shim

    property string themePath: ""
    property var config: ({})
    property bool configReady: false

    function loadConfig(path) {
        if (!path) {
            config = {};
            configReady = true;
            return;
        }
        var url = "file://" + path + "/theme.conf";
        var xhr = new XMLHttpRequest();
        xhr.onreadystatechange = function() {
            if (xhr.readyState === XMLHttpRequest.DONE) {
                var newConfig = {};
                if ((xhr.status === 200 || xhr.status === 0) && xhr.responseText) {
                    var lines = xhr.responseText.split("\n");
                    for (var i = 0; i < lines.length; i++) {
                        var line = lines[i].trim();
                        if (line.startsWith("[") || line === "" || line.startsWith("#")) continue;
                        var eq = line.indexOf("=");
                        if (eq > 0) {
                            newConfig[line.substring(0, eq).trim()] = line.substring(eq + 1).trim();
                        }
                    }
                }
                config = newConfig;
                configReady = true;
            }
        };
        try {
            xhr.open("GET", url, true);
            xhr.send();
        } catch (e) {
            console.warn("SddmShim: failed to load theme.conf:", e);
            config = {};
            configReady = true;
        }
    }

    property var userModel: ListModel {
        id: internalUserModel
        property string lastUser: Quickshell.env("USER") || "traveler"
        property int lastIndex: 0
        function rowCount() { return count; }

        function index(row, col) {
            return row;
        }

        function data(row, role) {
            var item = get(row);
            if (!item) return "";
            if (role === (Qt.UserRole + 1)) return item.name;
            if (role === (Qt.UserRole + 2)) return item.realName;
            return item.name;
        }

        Component.onCompleted: {
            append({
                name: Quickshell.env("USER") || "traveler",
                realName: Quickshell.env("USER") || "Traveler",
                icon: "",
                homeDir: "/home/" + (Quickshell.env("USER") || "traveler")
            })
        }
    }

    property var sessionModel: ListModel {
        id: internalSessionModel
        property int lastIndex: 0
        function rowCount() { return count; }
        function index(row, col) { return row; }
        function data(row, role) {
            var item = get(row);
            if (!item) return "";
            return item.name;
        }
        // Themes show a session picker; a lock screen only has this one.
        Component.onCompleted: append({ name: "Hyprland", file: "hyprland.desktop" })
    }

    property var keyboard: QtObject {
        property bool numLock: false
        property bool capsLock: false
    }

    property var sddm: QtObject {
        signal loginFailed()
        signal loginSucceeded()

        // The user argument is ignored: a lock screen only ever unlocks for the
        // user it runs as (PamContext's default when no user is set).
        function login(user, password, sessionIndex) {
            if (!password) return;
            // A new password replaces one still being checked.
            if (pam.active) pam.abort();
            pam.pendingPassword = password;
            pamWatchdog.restart();
            pam.start();
            // start() fails without a signal, e.g. when /etc/pam.d/qylock is missing.
            if (!pam.active) {
                pam.pendingPassword = "";
                pamWatchdog.stop();
                console.error("PAM didn't start: is the qylock PAM service installed?");
                loginFailed();
            }
        }

        function reboot() { Quickshell.execDetached(["systemctl", "reboot"]); }
        function suspend() { Quickshell.execDetached(["systemctl", "suspend"]); }
        function powerOff() { Quickshell.execDetached(["systemctl", "poweroff"]); }
    }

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
                shim.sddm.loginFailed();
                return;
            }
            var password = pendingPassword;
            pendingPassword = "";
            respond(password);
        }

        // Errors also end here, as PamResult.Error.
        onCompleted: (result) => {
            pamWatchdog.stop();
            pendingPassword = "";
            if (result === PamResult.Success) shim.sddm.loginSucceeded();
            else shim.sddm.loginFailed();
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
            shim.sddm.loginFailed();
        }
    }

    onThemePathChanged: loadConfig(themePath)
}
