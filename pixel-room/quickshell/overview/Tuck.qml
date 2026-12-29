import QtQuick

// something on the top bar that slides in and out of its window (CuteBar.qml)
Item {
    id: tk
    property bool want: false
    default property alias kids: sr.data
    // never hidden outright: a hidden part can't measure what's inside, so it would open halfway, then the rest
    width: want ? sr.implicitWidth : 0; height: 33; clip: true
    // only the opening/closing slides; once open it follows what's inside straight away (no chasing a moving target)
    property bool settled: false
    onWantChanged: { settled = false; settle.restart(); }
    Timer { id: settle; interval: 220; onTriggered: tk.settled = tk.want }
    Behavior on width { enabled: !tk.settled; NumberAnimation { duration: 190; easing.type: Easing.OutCubic } }
    Row { id: sr; height: 33; spacing: 6 }
}
