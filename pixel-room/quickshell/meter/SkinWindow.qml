import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "pixelui" // PIXEL

// One desktop layer per skin. Drag with the left mouse button (unless locked),
// right-click for the menu.
PanelWindow {
    id: win
    required property string skin

    readonly property var pos: Store.get(win.skin)
    property real dragX: pos.x
    property real dragY: pos.y

    screen: Quickshell.screens[0]
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "meter"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    anchors { top: true; left: true }
    // things painted into the room (Art skins) always sit at their own spot in the picture; the rest go where they were dragged
    readonly property bool art: !!loader.item && loader.item.ax !== undefined && loader.item.aw !== undefined
    // they're painted into the pixel room wallpaper; on any other wallpaper they turn into free cards u can drag anywhere
    // (that spot is kept apart, as fx/fy, so the room spots never move)
    property string wallNow: ""
    FileView { path: Quickshell.env("HOME") + "/.cache/cute/wallpaper/current_" + (win.screen ? win.screen.name : ""); watchChanges: true; printErrors: false
        onFileChanged: reload(); onLoaded: win.wallNow = text().trim(); onLoadFailed: win.wallNow = "" }
    // a painted room (pink or blue, found by cute-scene): each skin has its own spot in each room
    readonly property bool inRoom: Room.scene !== ""
    readonly property bool painted: art && inRoom
    // a room made with cute-room-kit: each piece goes where it was marked (spots.json "place"), and one with no mark rests
    readonly property var place: Room.kit ? (Spots.j.place || {})[skin] : undefined
    Binding { target: loader.item; property: "ax"; value: win.place ? win.place[0] - 20 : 0; when: !!win.place && win.art; restoreMode: Binding.RestoreBindingOrValue }
    Binding { target: loader.item; property: "ay"; value: win.place ? win.place[1] : 0; when: !!win.place && win.art; restoreMode: Binding.RestoreBindingOrValue }
    readonly property bool freeArt: art && !inRoom
    property real freeX: pos.fx ?? (art ? Math.round(ox + (loader.item.ax + 20) * u) : 0)
    property real freeY: pos.fy ?? (art ? Math.round(oy + loader.item.ay * u) : 0)
    // the wallpaper is 400 x 225 art pixels and covers the screen (cut at the sides on a 16:10 screen, at the top and bottom
    // on a wider one); skins count art pixels from x = 20 of the picture (what a 16:10 screen shows), so work out where that lands
    readonly property real sw: screen ? screen.width : 1440
    readonly property real sh: screen ? screen.height : 900
    readonly property real u: Math.max(sw / 400, sh / 225)          // one art pixel in screen px (4 on 1440 x 900)
    readonly property real ox: (sw - 400 * u) / 2
    readonly property real oy: (sh - 225 * u) / 2
    margins { left: painted ? Math.round(ox + (loader.item.ax + 20) * u) : freeArt ? Math.round(win.freeX) : Math.round(win.dragX / 4) * 4
              top: painted ? Math.round(oy + loader.item.ay * u) : freeArt ? Math.round(win.freeY) : Math.round(win.dragY / 4) * 4 }      // stay on the wallpaper's pixel grid
    implicitWidth: loader.item ? (art ? Math.ceil(loader.item.aw * u) : loader.item.implicitWidth) : 10
    implicitHeight: loader.item ? (art ? Math.ceil(loader.item.ah * u) : loader.item.implicitHeight) : 10

    // hide/show-all: fade out, then unmap the layer; fade back in when shown
    property real shown: Store.hidden || (Sys.focus && !Sys.calm) ? 0 : 1
    Behavior on shown { NumberAnimation { duration: 260; easing.type: Easing.InOutQuad } }
    // a monitor turned off and on again: the screen list changes and the layer can be left on a screen that's gone,
    // so step away for a moment and come back on the new one
    property bool remap: false
    Connections { target: Quickshell; function onScreensChanged() { win.remap = true; remapT.restart(); } }
    Timer { id: remapT; interval: 400; onTriggered: win.remap = false }
    visible: shown > 0.001 && !remap && Quickshell.screens.length > 0 && !(painted && loader.item.here === false) && !(art && loader.item.roomOnly && !(painted && (loader.item.rooms.indexOf(Room.scene) >= 0 || !!place))) && !(painted && Room.kit && !place)      // no spot in this room: it rests

    Connections { target: Sys; function onGrabReqChanged() { let p = Sys.grabReq.split("|"); if (p[0] === win.skin && loader.item) loader.item.grabToImage(r => r.saveToFile(p[1])); } }
    // room pieces: a click does their thing
    readonly property var item: loader.item
    readonly property bool clickable: painted && !!item && typeof item.click === "function"
    Region { id: noInput }
    mask: painted && item && item.passThrough ? noInput : null
    Loader {
        id: loader
        source: "skins/" + win.skin + ".qml"
        opacity: win.shown
        scale: win.art ? win.u / 4 : 1          // painted skins are drawn at 4 px a pixel; grow or shrink them to this screen's grid
        transformOrigin: Item.TopLeft
    }

    MouseArea {
        id: dragArea
        anchors.fill: parent
        z: -1                                   // skins' own buttons stay on top
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: win.clickable ? Qt.PointingHandCursor : Store.locked ? Qt.ArrowCursor : (pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor)
        onClicked: mouse => { if (mouse.button === Qt.LeftButton && win.clickable) win.item.click(); }
        property point start
        property point origin
        onPressed: mouse => {
            if (mouse.button === Qt.RightButton) {
                menu.openAt(mouse.x, mouse.y);
                return;
            }
            start = mapToGlobal(mouse.x, mouse.y);
            origin = win.freeArt ? Qt.point(win.freeX, win.freeY) : Qt.point(win.dragX, win.dragY);
        }
        onPositionChanged: mouse => {
            if (Store.locked || !(pressedButtons & Qt.LeftButton)) return;
            let p = mapToGlobal(mouse.x, mouse.y);
            let sw = win.screen ? win.screen.width : 1440, sh = win.screen ? win.screen.height : 900;
            let x = Math.max(0, Math.min(sw - win.width, origin.x + p.x - start.x)), y = Math.max(0, Math.min(sh - win.height, origin.y + p.y - start.y));
            if (win.painted) return;                // painted into the room: stays on its spot
            if (win.freeArt) { win.freeX = x; win.freeY = y; } else { win.dragX = x; win.dragY = y; }
        }
        onReleased: mouse => {
            if (mouse.button === Qt.LeftButton && !Store.locked && !win.painted)
                Store.update(win.skin, win.freeArt ? { fx: Math.round(win.freeX), fy: Math.round(win.freeY) } : { x: Math.round(win.dragX), y: Math.round(win.dragY) });
        }
    }

    Connections {
        target: Store
        function onSkinsChanged() {
            if (!dragArea.pressed) { win.dragX = win.pos.x; win.dragY = win.pos.y; }
        }
    }

    // ---- right-click menu ----
    // A transparent full-screen overlay sits behind the menu while it's open:
    // clicking anywhere outside the menu (or pressing Esc) just closes it.
    PanelWindow {
        id: menu
        property real mx: 0
        property real my: 0
        function openAt(x, y) { mx = win.dragX + x; my = win.dragY + y; visible = true; }
        function close() { visible = false; }

        visible: false
        screen: win.screen
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "meter-menu"
        WlrLayershell.keyboardFocus: menu.visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"

        // click-catcher: any button, anywhere outside the menu → cancel
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onPressed: menu.close()
        }

        Item {
            anchors.fill: parent
            focus: menu.visible
            Keys.onEscapePressed: menu.close()
        }

        PxRect {
            id: menuBox
            width: 210
            height: col.implicitHeight + 16
            x: Math.max(4, Math.min(menu.width - width - 4, menu.mx))
            y: Math.max(4, Math.min(menu.height - height - 4, menu.my))
            radius: 16

            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }   // clicks on the menu's padding don't cancel
            color: Theme.base
            border.color: Qt.alpha(Theme.accent, 0.6)
            border.width: 1.5

            Column {
                id: col
                anchors.fill: parent
                anchors.margins: 8
                spacing: 2

                MenuItem { label: Store.locked ? "✧  Unlock positions" : "✦  Lock positions"; onClicked: Store.setLocked(!Store.locked) }
                MenuItem { label: "✕  Hide " + win.skin; onClicked: Store.toggle(win.skin) }
                Rectangle { width: parent.width; height: 1; color: Qt.alpha(Theme.accent, 0.25) }
                Text { text: "skins"; color: Theme.overlay0; font.family: Theme.font; font.pixelSize: 11; leftPadding: 10; topPadding: 4 }
                Repeater {
                    model: Store.allSkins
                    MenuItem {
                        required property string modelData
                        label: (Store.get(modelData).enabled ? "♥  " : "♡  ") + modelData
                        onClicked: Store.toggle(modelData)
                    }
                }
                Rectangle { width: parent.width; height: 1; color: Qt.alpha(Theme.accent, 0.25) }
                MenuItem { label: "↺  Reset positions"; onClicked: Store.resetPositions() }
                MenuItem { label: "⟳  Reload"; onClicked: Quickshell.reload(true) }
            }
        }
    }

    component MenuItem: PxRect {
        id: mi
        property string label
        signal clicked
        width: col.width
        height: 30
        radius: 10
        color: ma.containsMouse ? Qt.alpha(Theme.accent, 0.25) : "transparent"
        Text {
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: 10
            text: mi.label
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: 13
        }
        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            onClicked: { mi.clicked(); menu.close(); }
        }
    }
}
