import QtQuick
import Quickshell
import Quickshell.Io

// "meter" — Rainmeter-style desktop skins for quickshell.
// Run: qs -c meter      Drag skins to move them, right-click for the menu.
ShellRoot {
    Variants {
        model: Store.ready ? Store.enabledSkins : []
        delegate: Component {
            SkinWindow {
                required property var modelData
                skin: modelData
            }
        }
    }

    // qs -c meter ipc call meter toggle Clock | lock | unlock | reset
    IpcHandler {
        target: "meter"
        function toggle(name: string): void { Store.toggle(name); }
        function grab(skin: string, file: string): void { Sys.grabReq = ""; Sys.grabReq = skin + "|" + file; }      // a picture of one skin as drawn (for testing)
        function scene(): string { return Room.scene; }
        function buzz(): void { Sys.buzz++; }
        function bass(): real { return Sys.bass; }
        function away(on: bool): void { if (Sys.away && !on) Sys.wake++; Sys.away = on; }      // from the idle shell; coming back wakes the cat
        function wake(): void { Sys.wake++; }           // testing: the cat wakes as if you came back
        function flowers(n: int): void { Sys.flowers = n; }     // testing: the plant shows n flowers (-1: real)       // a notification arrived (sent by the overview shell): the phone on the bed buzzes
        function mediaTest(cover: string): void { Sys.mediaTest = cover; }      // test the desk computer's player without music (a picture path, or "" to stop)
        function lock(): void { Store.setLocked(true); }
        function unlock(): void { Store.setLocked(false); }
        function reset(): void { Store.resetPositions(); }
        function toggleAll(): void { Store.setHidden(!Store.hidden); }
        function focus(on: bool): void { Sys.focus = on; }      // focus mode: calm in a room, hidden elsewhere
        function isCalm(): bool { return Sys.calm; }
        function hide(): void { Store.setHidden(true); }
        function show(): void { Store.setHidden(false); }
        function isHidden(): bool { return Store.hidden; }
    }
}
