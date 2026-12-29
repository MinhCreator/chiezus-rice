import QtQuick
import qs

// One square of the top bar's island (Island.qml): a soft pixel box that hops when pressed.
Item {
    id: t
    property color hue: "transparent"       // filled when set (the workspace you're on, the play button...)
    property color tint: "transparent"      // a soft colour wash when it isn't filled (each island tile has its own)
    readonly property bool filled: hue !== Qt.color("transparent")
    signal hit()
    default property alias kids: inside.data
    transform: Hop { press: tm.pressed; high: 3 }
    PixBox {
        anchors.fill: parent; radius: 7; u: 2
        color: t.filled ? t.hue : tm.containsMouse ? Qt.alpha(t.tint.a > 0 ? t.tint : Cute.accent, 0.26) : t.tint.a > 0 ? Qt.alpha(t.tint, Cute.isLight ? 0.14 : 0.12) : Cute.isLight ? Qt.alpha(Cute.accent, 0.08) : Qt.alpha(Cute.surface1, 0.55)
        line: tm.containsMouse ? Qt.alpha(Cute.accent, 0.6) : "transparent"
    }
    signal rolled(int step)                 // the mouse wheel: +1 up, -1 down
    readonly property bool hovered: tm.containsMouse
    MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: t.hit()
        property int sum: 0
        onWheel: e => { sum += e.angleDelta.y; if (Math.abs(sum) >= 120) { t.rolled(sum > 0 ? 1 : -1); sum = 0; } } }
    Item { id: inside; anchors.fill: parent }
}
