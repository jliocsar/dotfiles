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

    // Live for both (shipwright's contract, JC 11-30): `voice.sh status --json` -> {on, live: [..], to, muted: [..]}: who's
    // live, who hears JC, who's muted. v2 = that answered; a voice.sh without it falls back to one live, one owner.
    property bool v2: false
    property bool sOn: false
    property var sLive: []
    property string sTo: ""
    property var sMuted: []
    // hey flint's standby runs (voice.sh status --json .standby; JC 12-01: "from a bar toggle")
    property bool sStandby: false

    // The captain who hears JC: the status's listener, else Steel while JC's words go to Steel or Steel speaks.
    readonly property string owner: root.v2 ? (root.sTo || "flint") : (Steel.talking || Steel.speaking ? "steel" : "flint")
    // who's live is on: both can be at once (v2)
    function live(who) {
        return root.v2 ? root.sOn && root.sLive.indexOf(who) >= 0 : root.on && root.owner === who;
    }
    // Muted: JC's words don't reach who (another captain listens, or nobody does).
    function muted(who) {
        return root.v2 ? root.sOn && root.sMuted.indexOf(who) >= 0 : root.on && root.owner === who && root.mutedFor === who;
    }

    // One dot for every captain's indicator (JC 11-30: Steel's "should follow the same dot-logic as" Flint's): red =
    // live, amber blinking = starting up or waiting on that captain's answer, red ripple = that captain speaking, green =
    // the hey-flint standby, none = off. Each live captain shows its own; a muted one adds the mic-off mark (Bar.qml).
    function blink(who) {
        return root.live(who) && (root.mode === "starting" || (root.mode === "loading" && root.owner === who));
    }
    function dot(who) {
        if (root.live(who)) return root.blink(who) ? Theme.yellow : Theme.red;
        return root.asleep && who === "flint" ? Theme.green : "transparent";
    }
    function ripple(who) {
        return root.live(who) && root.speaking && (Steel.voiceSpeaker === "steel") === (who === "steel");
    }

    readonly property string script: Quickshell.env("HOME") + "/Projects/poormans-captain/voice/voice.sh"

    // Turn it on or off (Mod+Shift+Space runs `voice.sh key` instead, which also stops the captain mid-sentence).
    function setOn(value) {
        Quickshell.execDetached([root.script, value ? "on" : "off"]);
    }
    // The popups' Voice switches: on = who's live on and who hears JC (starting voice if it's off); off = who's live off
    // (v2: the other stays live), else voice off.
    function talk(who, value) {
        Quickshell.execDetached(value ? [root.script, "on", "--to", who] : root.v2 ? [root.script, "off", "--to", who] : [root.script, "off"]);
        root.settle();
    }
    // Middle-click on a captain's bar icon, the popups' mute chips (JC 11-30): v2: unmute who = who hears JC, the other
    // is muted; mute who = nobody hears him. Only while who's live is on.
    function muteFor(who) {
        if (!root.live(who)) return;
        Quickshell.execDetached(root.v2 ? [root.script, "mute", who, "toggle"] : [root.script, "mute", "toggle"]);
        root.settle();
    }
    // Right-click on a captain's bar icon (JC 11-30: "I can mute both of you just by right-clicking, like whoever is not
    // muted"): v2: who live = nobody hears JC (`mute all`); who not live = who's live on, who hears him. Before v2: the
    // old toggle, voice on/off (Steel: Steel.talk).
    function rightClick(who) {
        if (!root.v2) {
            if (who === "steel") Steel.talk();
            else root.toggle();
            return;
        }
        Quickshell.execDetached(root.sOn && root.live(who) ? [root.script, "mute", "all"] : [root.script, "on", "--to", who]);
        root.settle();
    }
    // The popup's Hey Flint switch: start or end the standby (`voice.sh wake on|off`)
    function wake(value) {
        Quickshell.execDetached([root.script, "wake", value ? "on" : "off"]);
        root.settle();
    }
    function toggleMute() {
        Quickshell.execDetached([root.script, "mute", "toggle"]);
        root.settle();
    }
    function toggle() {
        setOn(!root.on);
    }
    // A click changes live/to/muted without a state change (a watch can't see a file appear): look a few times after.
    function settle() {
        muteCheck.left = 8;
        muteCheck.restart();
    }
    Timer {
        id: muteCheck
        property int left: 0
        interval: 250
        repeat: true
        onTriggered: {
            mutedFile.reload();
            root.refreshStatus();
            if (--left <= 0) stop();
        }
    }

    function refreshStatus() {
        if (status.running) status.again = true;
        else status.running = true;
    }
    function readStatus(t) {
        try {
            const j = JSON.parse(t);
            if (!Array.isArray(j.live) || !Array.isArray(j.muted)) throw "old";
            root.sOn = !!j.on;
            root.sLive = j.live;
            root.sTo = j.to || "";
            root.sMuted = j.muted;
            root.sStandby = !!j.standby;
            root.v2 = true;
        } catch (e) {
            root.v2 = false;
        }
    }
    Process {
        id: status
        property bool again: false
        command: [root.script, "status", "--json"]
        stdout: StdioCollector { onStreamFinished: root.readStatus(text) }
        onExited: code => {
            if (code !== 0) root.v2 = false;
            if (again) {
                again = false;
                running = true;
            }
        }
    }
    // live / to / muted change without a state change: poll while voice is on.
    Timer {
        interval: 1000
        running: root.on || root.sOn
        repeat: true
        onTriggered: root.refreshStatus()
    }

    FileView {
        id: file
        path: Quickshell.env("HOME") + "/Projects/poormans-captain/tmp/voice/state"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            root.mode = text().trim() || "off";
            mutedFile.reload();
            root.refreshStatus();
        }
        onLoadFailed: {
            root.mode = "off";
            mutedFile.reload();
            root.refreshStatus();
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
