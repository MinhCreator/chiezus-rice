// The lock screen, but only pretend: super + , → lock screen → try it (cute-lock try). Nothing is locked and no password is checked:
// the first enter shows "that's not it", the second lets you in. Esc leaves, and it goes away by itself after a minute and a half.
// (Its own file and command, so a real lock always works, also while this is up.)
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.UPower
import "LockLook.js" as Look

ShellRoot {
    id: r
    readonly property var look: Look.read(lookFile.text())
    FileView { id: lookFile; path: Quickshell.env("HOME") + "/.config/cute/lock.json"; printErrors: false; blockLoading: true }
    QtObject {
        id: ui
        property bool inputActive: false
        property bool authenticating: false
        property bool failed: false
        property bool lockedOut: false
        property bool unlocking: false
        property string fpState: ""
        property int tries: 0
        function submit(text) { if (authenticating || unlocking || text === "") return; failed = false; authenticating = true; think.start(); }
        function leave() { Qt.quit(); }
        function done() { Qt.quit(); }
    }
    Timer { id: think; interval: 600; onTriggered: { ui.authenticating = false; if (++ui.tries > 1) ui.unlocking = true; else ui.failed = true; } }
    Timer { running: true; interval: 90000; onTriggered: Qt.quit() }
    QtObject {
        id: facts
        readonly property var bat: UPower.displayDevice
        readonly property int batCap: bat && bat.isLaptopBattery ? Math.round(bat.percentage * 100) : 0
        readonly property string batPercent: batCap + "%"
        readonly property bool isCharging: !bat || !bat.isLaptopBattery || UPower.onBattery === false
        readonly property bool fingerprintAvailable: false
    }
    PanelWindow {
        id: w
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "cute-lock-try"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        LockBody { lockUI: ui; root: facts; look: r.look; backgroundPath: Quickshell.env("CUTE_LOCK_BG") || ""; shotPath: Quickshell.env("CUTE_LOCK_SHOTS") && w.screen ? Quickshell.env("CUTE_LOCK_SHOTS") + "/cute-try-" + w.screen.name + ".ppm" : "" }
        Item {                                  // so nobody mistakes it for the real one
            anchors { top: parent.top; right: parent.right; margins: 16 }
            width: tag.implicitWidth + 28; height: 34
            PixBox { anchors.fill: parent; radius: 8; color: Cute.butter }
            Text { id: tag; anchors.centerIn: parent; text: "just trying it. esc to leave"; color: Cute.crust; font { family: Cute.font; pixelSize: 16 } }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Qt.quit() }
        }
    }
}
