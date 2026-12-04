pragma Singleton
import QtQuick
import Quickshell

// Opens the stack drawer from outside the dock (`qs ipc call bar toggle stack`). Each screen's dock
// listens and only the one on the focused output toggles its drawer.
Singleton {
    signal toggleRequested()

    function toggle(): void {
        toggleRequested();
    }
}
