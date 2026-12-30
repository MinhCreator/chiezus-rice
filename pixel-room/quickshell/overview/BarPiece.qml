import QtQuick

// one piece of the top bar in the workshop's "bar layout" page: drag it to a box, or click to move it along
Item {
    id: pc
    required property var modelData        // [key, name, art]
    property var host                      // the bar layout page (spots, put, dragging)
    property var shop                      // the workshop (fonts, colours)
    width: 92; height: 30
    DropArea {                             // drop another piece on me = it goes in front of me
        id: here
        property string before: pc.modelData[0]
        anchors.fill: parent; keys: ["barpiece"]
    }
    Rectangle { visible: here.containsDrag; x: -5; y: 2; width: 3; height: pc.height - 4; color: Cute.accent }      // "it goes here"
    Item {
        id: tile
        property string key: pc.modelData[0]
        width: pc.width; height: pc.height
        Drag.active: pm.drag.active
        Drag.hotSpot.x: width / 2; Drag.hotSpot.y: height / 2
        Drag.keys: ["barpiece"]
        z: pm.drag.active ? 50 : 0
        scale: pm.drag.active ? 1.08 : 1
        transform: Hop { press: pm.pressed && !pm.drag.active; high: 3 }
        PixBox { anchors.fill: parent; radius: 6; u: 2; color: pm.containsMouse || pm.drag.active ? "#fff6fa" : Qt.alpha("#fff6fa", 0.75); line: pm.drag.active ? Cute.accent : Qt.alpha(Cute.k("#5a3d4e"), 0.3) }
        PixSprite { x: 7; anchors.verticalCenter: parent.verticalCenter; art: pc.modelData[2]; c: 1; body: Cute.mauve; accent: Cute.accent }
        Text { x: 28; anchors.verticalCenter: parent.verticalCenter; text: pc.modelData[1]; color: Cute.k("#5a3d4e"); font { family: pc.shop.theme.font; pixelSize: 13 } }
        MouseArea {
            id: pm
            anchors.fill: parent; hoverEnabled: true; cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            drag.target: tile
            preventStealing: true          // the page scrolls; dragging a piece must not scroll it
            onPressed: { let p = tile.mapToItem(pc.host, 0, 0); tile.parent = pc.host; tile.x = p.x; tile.y = p.y; pc.host.dragging = tile.key; }
            // the boxes rebuild when a piece moves, so the move happens just after letting go (not while this piece is still busy)
            onReleased: {
                let t = tile.Drag.target, k = tile.key, h = pc.host;
                tile.parent = pc; tile.x = 0; tile.y = 0; h.dragging = "";
                if (t && t.before !== undefined) { let bf = t.before, to = h.spots[bf]; Qt.callLater(() => h.put(k, to, bf)); }      // on a piece: in front of it
                else if (t && t.parent && t.parent.spot !== undefined) { let to = t.parent.spot; Qt.callLater(() => h.put(k, to)); }      // on a box: at its end
            }
            onClicked: { let order = ["left", "middle", "right", "off"], k = tile.key, h = pc.host, to = order[(order.indexOf(h.spots[k]) + 1) % 4]; Qt.callLater(() => h.put(k, to)); }
        }
    }
}
