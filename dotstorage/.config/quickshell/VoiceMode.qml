pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The captain's voice mode (Mod+Shift+Space, ~/Projects/poormans-captain/voice). voiced.py and voice.sh
// write off | starting | listening | loading | speaking to tmp/voice/state; a missing file is off.
// The bar shows it as a dot on the bridge wheel (JC picked the plain red dot, 11-25).
Singleton {
    id: root

    property string mode: "off"
    // tmp/voice/muted: the captain JC muted himself for (voice.sh mute), absent when unmuted (shipwright 11-30).
    property string mutedFor: ""
    // the hey-flint standby, asleep: not live, but the keyword works (JC 11-27: "so I know that I can trigger via
    // the keyword"). voiced writes asleep while the standby waits for "hey flint"
    readonly property bool asleep: mode === "asleep"
    readonly property bool on: mode !== "" && mode !== "off" && mode !== "asleep"
    // Starting up, or transcribing + waiting on the captain's answer.
    readonly property bool busy: mode === "starting" || mode === "loading"
    readonly property bool speaking: mode === "speaking"

    // One dot for every captain's indicator (JC 11-30: Steel's "should follow the same dot-logic as" Flint's): red =
    // live and ready, amber blinking = starting up or waiting on the answer, red ripple = speaking, green = the
    // hey-flint standby, none = off. Only the captain the session is for shows it: Steel while JC's words go to
    // Steel or Steel speaks (Steel.qml), else Flint.
    readonly property string owner: Steel.talking || Steel.speaking ? "steel" : "flint"
    function dot(who) {
        return root.owner !== who ? "transparent" : root.busy ? Theme.yellow : root.on ? Theme.red : root.asleep ? Theme.green : "transparent";
    }
    function blink(who) {
        return root.owner === who && root.busy;
    }
    function ripple(who) {
        return root.owner === who && root.speaking;
    }

    readonly property string script: Quickshell.env("HOME") + "/Projects/poormans-captain/voice/voice.sh"

    // Turn it on or off (the bridge popup's Voice switch, a right-click on the wheel). Mod+Shift+Space runs
    // `voice.sh key` instead, which also stops the captain mid-sentence.
    function setOn(value) {
        Quickshell.execDetached([root.script, value ? "on" : "off"]);
    }
    // Voice with one captain on or off (the popups' Voice switches): on talks to that captain, starting voice if it's
    // off and only switching who JC talks to if it's on; off ends voice.
    function talk(who, value) {
        Quickshell.execDetached(value ? [root.script, "on", "--to", who] : [root.script, "off"]);
    }
    // Mute: the mic reaches no captain while live stays on, answers still play. Only while voice is on; it acts on
    // the live's owner. muted(who): the file names who, and who owns the live.
    function muted(who) {
        return root.on && root.owner === who && root.mutedFor === who;
    }
    // The middle-click on a captain's own bar icon (JC 11-30): mutes only while the live is that captain's.
    function muteFor(who) {
        if (root.on && root.owner === who) root.toggleMute();
    }
    function toggleMute() {
        Quickshell.execDetached([root.script, "mute", "toggle"]);
        muteCheck.left = 8;
        muteCheck.restart();
    }
    // tmp/voice/muted comes and goes without a state change (a watch can't see it appear): look a few times after a click.
    Timer {
        id: muteCheck
        property int left: 0
        interval: 250
        repeat: true
        onTriggered: {
            mutedFile.reload();
            if (--left <= 0) stop();
        }
    }
    function toggle() {
        setOn(!root.on);
    }

    FileView {
        id: file
        path: Quickshell.env("HOME") + "/Projects/poormans-captain/tmp/voice/state"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            root.mode = text().trim() || "off";
            mutedFile.reload();
        }
        onLoadFailed: {
            root.mode = "off";
            mutedFile.reload();
        }
    }
    FileView {
        id: mutedFile
        path: Quickshell.env("HOME") + "/Projects/poormans-captain/tmp/voice/muted"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.mutedFor = text().trim()
        onLoadFailed: root.mutedFor = ""
    }

    // A watch can miss the file appearing; a cheap poll is the safety net.
    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: file.reload()
    }
}
