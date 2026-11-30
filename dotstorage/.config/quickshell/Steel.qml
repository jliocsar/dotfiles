pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Steel, JC's work captain (rex session steel, ~/Projects/poormans-captain-work). Read from its files, no daemon:
// up = its waiter beat in the last 40 min, open = lines in posted-open-steel.txt, speaking = the captain voice
// says it's Steel talking. JC picked the anvil, 11-30; Steel gets no keybind (Flint keeps Mod+Shift+Space).
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string work: home + "/Projects/poormans-captain-work"

    property real beatEpoch: 0
    property real now: Date.now() / 1000
    property int open: 0
    property string voiceState: "off"
    property string voiceSpeaker: ""
    property string voiceTo: ""
    property real voiceUntil: 0 // tmp/voice/to's 2nd word: after Steel answers, follow-ups go to Steel until then
    property real clock: Date.now() / 1000 // ticks every 1s while voice is on (the expiry needs it)

    readonly property bool up: beatEpoch > 0 && now - beatEpoch < 40 * 60
    readonly property bool speaking: voiceState === "speaking" && voiceSpeaker === "steel"
    // JC's words go to Steel right now (the anvil's right-click wrote tmp/voice/to): voice starting or listening.
    // voiced takes ~3s to come up, so the anvil lights at once and its dot blinks until it listens (shipwright 11-30).
    // voiced removes an expired 'steel <epoch>' only when JC speaks next, so past the epoch his words are Flint's.
    readonly property bool talking: voiceTo === "steel" && (voiceUntil === 0 || voiceUntil > clock) && voiceState !== "off" && voiceState !== ""
    // Blink like VoiceMode.busy: starting up, or waiting on Steel's answer.
    readonly property bool busy: talking && (voiceState === "starting" || voiceState === "loading")
    readonly property string lastWake: beatEpoch > 0 ? Qt.formatTime(new Date(beatEpoch * 1000), "HH:mm") : "never"
    readonly property string tooltip: "Steel · " + root.open + " open for you · last wake " + root.lastWake + " · right-click: talk to Steel"

    // Right-click on the anvil (JC 11-30: "right-clicking starts Steel, no 'hey steel' yet"): voice on, talking to
    // Steel. Already on for Flint: only switches who JC talks to, with a chime. Follow-ups in ~45s stay with Steel,
    // then Flint.
    // A right-click while JC's words go to Steel (starting up included) or Steel speaks ends it, like the wheel's
    // right-click: the same `voice.sh off`, which cancels a start-up too (JC 11-30: "it's not ending the voice thing
    // when I right click on it again"). voice.sh takes one on/off at a time (flock), so no debounce here any more.
    function talk() {
        const voice = root.home + "/Projects/poormans-captain/voice/voice.sh";
        Quickshell.execDetached(root.talking || root.speaking ? [voice, "off"] : [voice, "on", "--to", "steel"]);
    }

    // Steel's inbox thread is the one named "steel" (its CLAUDE.md). Its id isn't fixed until Steel posts there, so
    // look it up at click time; no thread yet opens the Inbox itself. The Inbox's port can change: inbox.json has it.
    function openThread() {
        Quickshell.execDetached(["sh", "-c", `
            dir="$HOME/.plannotator/inbox"
            url=$(jq -r '.url // empty' "$dir/inbox.json" 2>/dev/null)
            [ -n "$url" ] || url=http://localhost:38407/
            id=$(cat "$dir"/projects/*/messages.jsonl 2>/dev/null \\
                | jq -r 'select(.kind == "message" and .record.thread_name == "steel") | .record.thread_id' 2>/dev/null | tail -1)
            exec xdg-open "$url\${id:+#thread=$id}"
        `]);
    }

    Process {
        id: beat
        command: ["stat", "-c", "%Y", root.work + "/tmp/heartbeat/beat"]
        stdout: StdioCollector { onStreamFinished: root.beatEpoch = Number(text.trim()) || 0 }
        onExited: code => { if (code !== 0) root.beatEpoch = 0; }
    }
    FileView {
        id: openFile
        path: root.work + "/tmp/next/posted-open-steel.txt"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.open = text().split("\n").filter(l => l.trim().length > 0).length
        onLoadFailed: root.open = 0
    }
    FileView {
        id: stateFile
        path: root.home + "/Projects/poormans-captain/tmp/voice/state"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        // tmp/voice/to comes and goes (a watch can't see a missing file appear), and every change to it goes with a
        // change of state, so read it again with each state.
        onLoaded: {
            root.voiceState = text().trim();
            toFile.reload();
        }
        onLoadFailed: {
            root.voiceState = "off";
            toFile.reload();
        }
    }
    FileView {
        id: toFile
        path: root.home + "/Projects/poormans-captain/tmp/voice/to"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const w = text().trim().split(/\s+/);
            root.voiceTo = w[0] || "";
            root.voiceUntil = Number(w[1]) || 0;
        }
        onLoadFailed: {
            root.voiceTo = "";
            root.voiceUntil = 0;
        }
    }
    FileView {
        id: speakerFile
        path: root.home + "/Projects/poormans-captain/tmp/voice/speaker"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.voiceSpeaker = text().trim()
        onLoadFailed: root.voiceSpeaker = ""
    }
    // Voice already on: a right-click only writes tmp/voice/to (no state change), so poll it while voice is on.
    Timer {
        interval: 1000
        running: root.voiceState !== "off" && root.voiceState !== ""
        repeat: true
        onTriggered: {
            root.clock = Date.now() / 1000;
            toFile.reload();
        }
    }
    // The beat's age needs a clock; a watch can miss a file appearing. Both are cheap.
    Timer {
        interval: 30000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            root.now = Date.now() / 1000;
            beat.running = true;
            openFile.reload();
            stateFile.reload();
            speakerFile.reload();
            toFile.reload();
        }
    }
}
