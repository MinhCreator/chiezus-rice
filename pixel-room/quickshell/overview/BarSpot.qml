import QtQuick

// a box in the workshop's "bar layout" page (left / middle / right / not on the bar): drop pieces here
Item {
    id: sp
    property string spot
    property color tint: Cute.mint
    property var host
    property var shop
    PixBox { anchors.fill: parent; radius: 8; u: 3
        color: da.containsDrag ? Qt.alpha(sp.tint, 0.35) : sp.shop.well(0.1)
        line: da.containsDrag ? sp.tint : Qt.alpha(sp.tint, 0.55) }
    Text { x: 10; y: 6; text: sp.host.names[sp.spot]; color: Qt.alpha(sp.shop.ink, 0.65); font { family: sp.shop.theme.font; pixelSize: 12 } }
    Flow {
        x: 8; y: 26; width: parent.width - 16; spacing: 6
        Repeater { model: sp.host.order.map(k => sp.host.parts.find(p => p[0] === k)).filter(p => sp.host.spots[p[0]] === sp.spot); BarPiece { host: sp.host; shop: sp.shop } }
    }
    Text { visible: !sp.host.parts.some(p => sp.host.spots[p[0]] === sp.spot); anchors.centerIn: parent; text: sp.host.dragging ? "drop here!" : "empty"; color: Qt.alpha(sp.shop.ink, 0.3); font { family: sp.shop.theme.font; pixelSize: 12 } }
    DropArea { id: da; anchors.fill: parent; keys: ["barpiece"] }      // the piece does the move itself when you let go
}
