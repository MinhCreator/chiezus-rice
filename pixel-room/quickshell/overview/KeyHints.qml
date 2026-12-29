// A row of little keycaps, each with one short word: [["Ctrl N", "new"], ["Tab", "next"]]. "_" keeps words on one cap ("right_click").
import QtQuick

Row {
    id: kh
    property var hints: []
    property var theme
    property string extra: ""           // a short note at the end, if any
    readonly property color ink: theme ? theme.cText : Cute.text
    spacing: 14
    Repeater {
        model: kh.hints
        Row {
            required property var modelData
            spacing: 3
            anchors.verticalCenter: parent ? parent.verticalCenter : undefined
            Repeater {
                model: modelData[0].split(" ")
                Item {
                    required property string modelData
                    width: Math.max(20, kt.implicitWidth + 10); height: 20
                    Rectangle { width: parent.width; height: 20; radius: 3; color: Qt.alpha(kh.ink, 0.06); border { width: 1; color: Qt.alpha(kh.ink, 0.4) } }
                    Rectangle { x: 2; y: 18; width: parent.width - 4; height: 2; color: Qt.alpha(kh.ink, 0.3) }
                    Text { id: kt; anchors.horizontalCenter: parent.horizontalCenter; y: 2; text: modelData.replace(/_/g, " "); color: Qt.alpha(kh.ink, 0.8); font { family: kh.theme ? kh.theme.font : "monospace"; pixelSize: 11 } }
                }
            }
            Text { leftPadding: 4; y: 2; text: modelData[1]; color: Qt.alpha(kh.ink, 0.65); font { family: kh.theme ? kh.theme.font : "monospace"; pixelSize: 13 } }
        }
    }
    Text { visible: kh.extra !== ""; y: 2; text: kh.extra; color: Qt.alpha(kh.ink, 0.5); font { family: kh.theme ? kh.theme.font : "monospace"; pixelSize: 12 } }
}
