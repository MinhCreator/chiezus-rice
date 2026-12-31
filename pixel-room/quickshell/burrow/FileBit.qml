import QtQuick

// A tiny sheet of paper (what flies about in the mole's scenes). `tint` colours its line of writing.
Item {
    id: p
    property int c: 2
    property color tint: Cute.pink
    width: 7 * c; height: 9 * c
    Rectangle { anchors.fill: parent; color: Qt.darker(Cute.crust, 1.25) }
    Rectangle { x: p.c; y: p.c; width: 5 * p.c; height: 7 * p.c; color: "#fff6fa" }
    Rectangle { x: 2 * p.c; y: 2 * p.c; width: 3 * p.c; height: p.c; color: p.tint }
    Rectangle { x: 2 * p.c; y: 4 * p.c; width: 3 * p.c; height: p.c; color: "#e8cdd8" }
    Rectangle { x: 2 * p.c; y: 6 * p.c; width: 2 * p.c; height: p.c; color: "#e8cdd8" }
}
