// The music panel's poster: what you played most in the last 7 days (MusicPanel counts it, only on this computer).
import QtQuick

Item {
    id: t
    property color tint: Cute.mauve
    property var songs: []              // [{ title, artist, n }], most played first
    signal back()
    PixBox { anchors.fill: parent; radius: 20; color: Qt.tint(Cute.base, Qt.alpha(Cute.surface0, 0.45)) }
    Text { x: 22; y: 16; text: "my week"; color: Cute.text; font { family: Cute.font; pixelSize: 21 } }
    CuteChip { anchors { right: parent.right; rightMargin: 16 } y: 14; text: "lyrics"; tint: t.tint; onTapped: t.back() }
    // the poster, taped to the wall
    PixBox { id: paper; x: 22; y: 60; width: parent.width - 44; height: parent.height - 84; radius: 8; u: 4; color: Cute.isLight ? "#fff6fa" : Cute.crust; line: Qt.alpha(t.tint, 0.6) }
    Repeater { model: 2; Rectangle { required property int index; x: index ? paper.x + paper.width - 56 : paper.x + 20; y: paper.y - 8; width: 36; height: 14; color: Cute.butter; opacity: 0.85 } }
    Text { anchors.horizontalCenter: paper.horizontalCenter; y: paper.y + 18; text: "most played"; color: t.tint; font { family: Cute.font; pixelSize: 25 } }
    Repeater { model: 2; PixSprite { required property int index; art: "heart"; c: 3; accent: Cute.accent; body: Cute.accent; x: index ? paper.x + paper.width - 64 : paper.x + 42; y: paper.y + 24 } }
    Text {
        visible: !t.songs.length
        anchors.centerIn: paper; width: paper.width - 60; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; lineHeight: 1.2
        text: "nothing here yet! play some songs and they'll show up on this poster"; color: Cute.subtext; font { family: Cute.font; pixelSize: 16 }
    }
    Column {
        x: paper.x + 18; y: paper.y + 64; width: paper.width - 36; spacing: 8
        Repeater {
            model: t.songs.slice(0, 5)
            Item {
                id: row
                required property var modelData
                required property int index
                readonly property color hue: [Cute.butter, Cute.pink, Cute.mint, Cute.mauve, Cute.peach][index]
                width: parent.width; height: 52
                PixBox { width: 36; height: 36; y: 6; radius: 8; u: 4; color: row.hue
                    Text { anchors.centerIn: parent; text: row.index + 1; color: Cute.crust; font { family: Cute.font; pixelSize: 19 } } }
                Text { x: 48; y: 0; width: parent.width - 48; elide: Text.ElideRight; textFormat: Text.PlainText; text: row.modelData.title; color: Cute.text; font { family: Cute.soft; pixelSize: 16; weight: Font.DemiBold } }
                Text { x: 48; y: 20; width: parent.width - 48; elide: Text.ElideRight; textFormat: Text.PlainText; text: row.modelData.artist; color: Cute.subtext; font { family: Cute.soft; pixelSize: 12 } }
                Repeater {                  // one block for every play, up to 20, and the number after them
                    model: Math.min(20, row.modelData.n)
                    Rectangle { required property int index; x: 48 + index * 10; y: 40; width: 8; height: 8; color: row.hue }
                }
                Text { x: 48 + Math.min(20, row.modelData.n) * 10 + 4; y: 36; text: row.modelData.n; color: row.hue; font { family: Cute.font; pixelSize: 13 } }
            }
        }
    }
}
