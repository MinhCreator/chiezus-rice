//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// The room kit's marking window (cute-room-kit new / mark opens it, with CUTE_ROOM=name):
// the room's picture, big, and the things you can mark on it. Marks save as you go to
// ~/.config/cute/daynight/scenes/NAME/marks.json; "make my room" builds the room from them.
// Drag to mark an area, click to put a piece down (drag it to move it), right click a mark to take it off. Esc closes.
ShellRoot {
    id: root
    readonly property string room: Quickshell.env("CUTE_ROOM") || ""
    readonly property string dir: Quickshell.env("HOME") + "/.config/cute/daynight/scenes/" + room + "/"
    readonly property int k: 3                       // screen px per room pixel
    property var marks: ({})
    property string tool: "sky"
    property string status: ""

    // what you can mark. area: drag a box (many for sky / window / screen); piece: a desktop piece of its own size
    readonly property var tools: [
        { key: "sky", name: "sky", area: true, many: true, col: Theme.mint },
        { key: "window", name: "window (all of it)", area: true, many: true, col: Theme.pink },
        { key: "screen", name: "glowing screens", area: true, many: true, col: Theme.butter },
        { key: "Clock", name: "calendar", w: 37, h: 58, col: Theme.accent },
        { key: "Homework", name: "due-soon note", w: 32, h: 19, col: Theme.peach },
        { key: "Quests", name: "quest note", w: 30, h: 34, col: Theme.mauve },
        { key: "Meters", name: "pc stats", w: 51, h: 27, col: Theme.mint },
        { key: "Media", name: "music", w: 40, h: 24, col: Theme.pink },
        { key: "Network", name: "internet", w: 32, h: 31, col: Theme.butter },
        { key: "Visualizer", name: "music bars", w: 15, h: 9, col: Theme.accent },
        { key: "Aircon", name: "little display", area: true, col: Theme.peach },
        { key: "Plant", name: "plant", area: true, col: Theme.mint },
        { key: "Desk", name: "lights", area: true, col: Theme.mauve }
    ]
    function info(key) { for (let t of tools) if (t.key === key) return t; return tools[0]; }
    function boxes(key) { let v = marks[key]; if (!v) return []; return info(key).area ? v : [[v[0], v[1], info(key).w, info(key).h]]; }

    function save() { store.setText(JSON.stringify(marks, null, 1)); }
    function setMark(key, val) { let m = Object.assign({}, marks); if (val === null) delete m[key]; else m[key] = val; marks = m; save(); }

    FileView {
        id: store; path: root.dir + "marks.json"; printErrors: false; atomicWrites: true
        onLoaded: { try { root.marks = JSON.parse(text()) || {}; } catch (e) { root.marks = {}; } }
    }
    Process {
        id: build; command: ["cute-room-kit", "build", root.room]
        stdout: StdioCollector { onStreamFinished: root.status = text.trim() ? "done! it's on your desktop now" : "" }
        stderr: StdioCollector { onStreamFinished: if (text.trim()) root.status = "that didn't work: " + text.trim().split("\n").pop() }
    }

    PanelWindow {
        id: win
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "roomkit"
        WlrLayershell.keyboardFocus: Quickshell.env("CUTE_ROOM_PEEK") ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive      // PEEK: for test shots, keys stay where they are
        color: Qt.rgba(0, 0, 0, 0.55)

        Item {
            anchors.fill: parent; focus: true
            Keys.onEscapePressed: Qt.quit()
        }

        // a pixel box: a plus of two rectangles, so the corners stay notched, and a hard shadow
        component PxBox: Item {
            property color edge: Theme.overlay0
            property color fill: Theme.base
            Rectangle { x: 4; y: 4; width: parent.width - 4; height: parent.height - 4; color: Theme.shade }
            Rectangle { x: 2; y: 0; width: parent.width - 8; height: parent.height - 4; color: edge }
            Rectangle { x: 0; y: 2; width: parent.width - 4; height: parent.height - 8; color: edge }
            Rectangle { x: 2; y: 2; width: parent.width - 8; height: parent.height - 8; color: fill }
        }

        Row {
            anchors.centerIn: parent
            spacing: 12

            // ---- the room ----
            PxBox {
                width: pic.width + 16; height: pic.height + 16
                Image {
                    id: pic
                    x: 6; y: 6
                    source: root.room ? "file://" + root.dir + "still.png" : ""
                    width: 400 * root.k; height: 225 * root.k
                    smooth: false; cache: false

                    Repeater {
                        model: root.tools
                        delegate: Repeater {
                            required property var modelData
                            readonly property var t: modelData
                            model: root.boxes(t.key)
                            delegate: Rectangle {
                                required property var modelData
                                required property int index
                                x: modelData[0] * root.k; y: modelData[1] * root.k
                                width: modelData[2] * root.k; height: modelData[3] * root.k
                                color: Qt.rgba(t.col.r, t.col.g, t.col.b, root.tool === t.key ? 0.28 : 0.14)
                                border.color: t.col; border.width: 2
                                Rectangle {
                                    x: 0; y: -tag.height - 2; width: tag.implicitWidth + 8; height: tag.implicitHeight + 2; color: t.col
                                    Text { id: tag; x: 4; y: 1; text: t.name; color: Theme.crust; font { family: Theme.font; pixelSize: 11 } }
                                }
                            }
                        }
                    }
                    Rectangle {                          // the box you're dragging
                        visible: drag.drawing
                        x: Math.min(drag.sx, drag.ex) * root.k; y: Math.min(drag.sy, drag.ey) * root.k
                        width: (Math.abs(drag.ex - drag.sx) + 1) * root.k; height: (Math.abs(drag.ey - drag.sy) + 1) * root.k
                        color: "transparent"; border.color: root.info(root.tool).col; border.width: 2
                    }

                    MouseArea {
                        id: drag
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.CrossCursor
                        property int sx: 0; property int sy: 0; property int ex: 0; property int ey: 0
                        property bool drawing: false
                        function px(v, max) { return Math.max(0, Math.min(max - 1, Math.floor(v / root.k))); }
                        function hit(x, y) {                // the mark under the pointer (the current tool's first)
                            let order = [root.info(root.tool)].concat(root.tools);
                            for (let t of order) { let b = root.boxes(t.key); for (let i = b.length - 1; i >= 0; i--) { let q = b[i]; if (x >= q[0] && y >= q[1] && x < q[0] + q[2] && y < q[1] + q[3]) return { key: t.key, i: i }; } }
                            return null;
                        }
                        onPressed: m => {
                            let x = px(m.x, 400), y = px(m.y, 225), t = root.info(root.tool);
                            if (m.button === Qt.RightButton) {
                                let h = hit(x, y); if (!h) return;
                                if (root.info(h.key).area && root.info(h.key).many) { let l = root.marks[h.key].slice(); l.splice(h.i, 1); root.setMark(h.key, l.length ? l : null); }
                                else root.setMark(h.key, null);
                                return;
                            }
                            sx = ex = x; sy = ey = y;
                            if (t.area) drawing = true;
                            else root.setMark(t.key, [Math.max(0, Math.min(400 - t.w, x - (t.w >> 1))), Math.max(0, Math.min(225 - t.h, y - (t.h >> 1)))]);
                        }
                        onPositionChanged: m => {
                            if (!(pressedButtons & Qt.LeftButton)) return;
                            ex = px(m.x, 400); ey = px(m.y, 225);
                            let t = root.info(root.tool);
                            if (!t.area) root.setMark(t.key, [Math.max(0, Math.min(400 - t.w, ex - (t.w >> 1))), Math.max(0, Math.min(225 - t.h, ey - (t.h >> 1)))]);
                        }
                        onReleased: m => {
                            if (!drawing) return;
                            drawing = false;
                            let t = root.info(root.tool), b = [Math.min(sx, ex), Math.min(sy, ey), Math.abs(ex - sx) + 1, Math.abs(ey - sy) + 1];
                            if (b[2] < 2 || b[3] < 2) return;
                            root.setMark(t.key, t.many ? (root.marks[t.key] || []).concat([b]) : b);
                        }
                    }
                }
            }

            // ---- the things to mark ----
            PxBox {
                width: 200; height: pic.height + 16
                Column {
                    x: 12; y: 12; width: 172; spacing: 3
                    Text { text: root.room; color: Theme.text; font { family: Theme.display; pixelSize: 16 } elide: Text.ElideRight; width: parent.width }
                    Item { width: 1; height: 6 }
                    Repeater {
                        model: root.tools
                        delegate: Rectangle {
                            required property var modelData
                            width: 172; height: 24
                            color: root.tool === modelData.key ? Qt.rgba(modelData.col.r, modelData.col.g, modelData.col.b, 0.3) : (row.containsMouse ? Theme.surface0 : "transparent")
                            Rectangle { x: 6; y: 8; width: 8; height: 8; color: modelData.col
                                Rectangle { anchors.centerIn: parent; width: 4; height: 4; color: Theme.base; visible: !root.marks[modelData.key] } }
                            Text { x: 22; anchors.verticalCenter: parent.verticalCenter; text: modelData.name; color: Theme.text; font { family: Theme.font; pixelSize: 13 } }
                            MouseArea { id: row; anchors.fill: parent; hoverEnabled: true; onClicked: root.tool = modelData.key }
                        }
                    }
                }
                Column {
                    x: 12; anchors.bottom: parent.bottom; anchors.bottomMargin: 16; width: 172; spacing: 8
                    Text { width: parent.width; wrapMode: Text.Wrap; text: root.status; visible: text !== ""; color: Theme.subtext; font { family: Theme.font; pixelSize: 12 } }
                    PxBox {
                        width: 172; height: 34; edge: Theme.accent; fill: go.containsMouse ? Theme.accent : Theme.surface0
                        Text { anchors.centerIn: parent; anchors.verticalCenterOffset: -2; anchors.horizontalCenterOffset: -2; text: build.running ? "making..." : "make my room"
                            color: go.containsMouse ? Theme.crust : Theme.text; font { family: Theme.font; pixelSize: 13 } }
                        MouseArea { id: go; anchors.fill: parent; hoverEnabled: true; onClicked: if (!build.running) { root.status = ""; build.running = true; } }
                    }
                    PxBox {
                        width: 172; height: 34; fill: bye.containsMouse ? Theme.surface1 : Theme.surface0
                        Text { anchors.centerIn: parent; anchors.verticalCenterOffset: -2; anchors.horizontalCenterOffset: -2; text: "close"; color: Theme.text; font { family: Theme.font; pixelSize: 13 } }
                        MouseArea { id: bye; anchors.fill: parent; hoverEnabled: true; onClicked: Qt.quit() }
                    }
                }
            }
        }
    }
}
