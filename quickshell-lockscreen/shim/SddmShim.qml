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

        function login(user, password, sessionIndex) {
            pam.user = user;
            pam.pendingPassword = password;
            if (!pam.active) {
                pam.start();
            } else if (pam.responseRequired) {
                pam.deliver();
            }
        }

        function reboot() { Quickshell.execDetached(["bash", "-c", "if [ -d /run/systemd/system ]; then systemctl reboot; else loginctl reboot; fi"]); }
        function suspend() { Quickshell.execDetached(["bash", "-c", "if [ -d /run/systemd/system ]; then systemctl suspend; else loginctl suspend; fi"]); }
        function powerOff() { Quickshell.execDetached(["bash", "-c", "if [ -d /run/systemd/system ]; then systemctl poweroff; else loginctl poweroff; fi"]); }
    }

    PamContext {
        id: pam
        property string pendingPassword: ""

        function deliver() {
            if (pendingPassword !== "") {
                var password = pendingPassword;
                pendingPassword = "";
                respond(password);
            }
        }

        onResponseRequiredChanged: {
            if (responseRequired) deliver();
        }

        onCompleted: (result) => {
            if (result === PamResult.Success) {
                shim.sddm.loginSucceeded();
                Quickshell.execDetached(["loginctl", "unlock-session"]);
                // Notify success handlers
            } else {
                shim.sddm.loginFailed();
            }
        }
    }

    onThemePathChanged: loadConfig(themePath)
}
