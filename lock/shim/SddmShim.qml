import QtQuick
import Quickshell

// SDDM's API for themes not yet ported to `lock` (Lock.qml), on top of it.
Item {
    id: shim

    required property var lock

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

        function login(user, password, sessionIndex) { shim.lock.unlock(password); }
        function reboot() { Quickshell.execDetached(["systemctl", "reboot"]); }
        function suspend() { Quickshell.execDetached(["systemctl", "suspend"]); }
        function powerOff() { Quickshell.execDetached(["systemctl", "poweroff"]); }
    }

    Connections {
        target: shim.lock
        function onSucceeded() { shim.sddm.loginSucceeded(); }
        function onFailed() { shim.sddm.loginFailed(); }
    }
}
