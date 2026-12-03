import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Widgets
import Quickshell.Io

// Top bar: stack apps (left) | clock (center) | indicators (right).
PanelWindow {
    id: bar

    required property var modelData
    screen: modelData

    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight
    color: "transparent"
    WlrLayershell.namespace: "qs-bar"
    // Blur only under the solid background (maximized window). Otherwise the bar
    // floats over the wallpaper, and a blurred 28px strip there reads as a smudge.
    BackgroundEffect.blurRegion: Region {
        width: Niri.focusedMaximized ? bar.width : 0
        height: bar.height
    }

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property WifiDevice wifi: Networking.devices.values.find(device => device.type === DeviceType.Wifi) ?? null
    readonly property UPowerDevice battery: UPower.displayDevice

    PwObjectTracker { objects: [bar.sink, bar.source] }

    // `qs ipc call bar toggle stack|calendar|claude|docker|bridge|steel|wifi|power` — keybind-friendly popup toggles.
    IpcHandler {
        target: "bar"
        function toggle(name: string): void {
            const popup = { stack: stackPopup, calendar, claude: claudePopup, docker: dockerPopup, bridge: bridgePopup, steel: steelPopup, wifi: wifiPopup, power: powerPopup }[name];
            if (popup) popup.visible = !popup.visible;
        }
    }

    // Background only shows behind a maximized window; otherwise the bar floats over the wallpaper.
    Rectangle {
        anchors.fill: parent
        color: Theme.bgPanel
        opacity: Niri.focusedMaximized ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.dockSlideMs; easing.type: Easing.InOutCubic } }

        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 1
            color: Theme.border
        }
    }

    // Scrolling anywhere on the bar moves focus between columns. Declared before
    // the indicators so their own wheel handlers (volume, calendar) still win.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        // Touchpads emit many tiny deltas; only act once a full notch (120) accumulates.
        property int pendingDelta: 0
        onWheel: wheel => {
            pendingDelta += wheel.angleDelta.y;
            if (Math.abs(pendingDelta) < 120) return;
            Quickshell.execDetached(["niri", "msg", "action", pendingDelta < 0 ? "focus-column-right" : "focus-column-left"]);
            pendingDelta = 0;
        }
    }

    // The stack's web apps (exe.dev, Infisical, ...), off the dock into a drawer (JC 12-03 picked the layers icon).
    Indicator {
        id: stackIndicator
        anchors.left: parent.left
        anchors.leftMargin: 4
        icon: "\u{f0f59}" // md-layers_triple_outline
        iconSize: 15
        tooltip: "Stack apps"
        active: stackPopup.visible
        onClicked: stackPopup.visible = !stackPopup.visible

        StackApps {
            id: stackPopup
            anchorItem: stackIndicator
            glyph: stackIndicator.icon
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Indicator {
        id: clockIndicator
        anchors.centerIn: parent
        text: Qt.formatDateTime(clock.date, "ddd MMM dd   HH:mm")
        active: calendar.visible
        onClicked: calendar.visible = !calendar.visible
    }

    CalendarPopup {
        id: calendar
        anchorItem: clockIndicator
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 4
        height: parent.height

        Indicator {
            id: claudeIndicator
            icon: "\uec82" // cod-claude
            iconColor: Theme.claude
            text: ClaudeUsage.text
            color: ClaudeUsage.level === "critical" ? Theme.red
                 : ClaudeUsage.level === "warning" ? Theme.yellow
                 : ClaudeUsage.level === "unavailable" ? Theme.dim : Theme.barFg
            active: claudePopup.visible
            onClicked: claudePopup.visible = !claudePopup.visible

            ClaudePopup {
                id: claudePopup
                anchorItem: claudeIndicator
            }
        }

        Indicator {
            id: dockerIndicator
            icon: "󰡨"
            iconSize: 16
            iconColor: Theme.docker
            text: Docker.reachable ? String(Docker.containers.length) : "–"
            color: Docker.reachable ? Theme.barFg : Theme.dim
            active: dockerPopup.visible
            onClicked: dockerPopup.visible = !dockerPopup.visible

            DockerPopup {
                id: dockerPopup
                anchorItem: dockerIndicator
            }
        }

        // Flint, the captain's bridge: its view and theme, set from here.
        Indicator {
            id: bridgeIndicator
            icon: "󰠳" // md-ship_wheel
            iconSize: 15
            iconColor: Flint.reachable ? Theme.cyan : Theme.dim
            tooltip: (VoiceMode.on ? "Flint · voice " + VoiceMode.mode : VoiceMode.asleep ? "Flint · standby: say hey flint" : "Flint") + (VoiceMode.v2 ? " · right-click: live / mute all · middle-click: mute/unmute" : " · right-click: voice on/off · middle-click: mute")
            // The captain's voice mode (Mod+Shift+Space), VoiceMode.dot's rules. A Steel session shows on the anvil
            // only: JC read the wheel's amber blink next to the anvil as Flint recording (shipwright 11-30).
            dot: VoiceMode.dot("flint")
            dotBlink: VoiceMode.blink("flint")
            dotRipple: VoiceMode.ripple("flint")
            // Mute (JC 11-30): middle-click on the captain's own icon while the live is theirs; muted = an amber mic-off
            // mark right on the icon, nothing else on the bar. The popup's mute chip does the same.
            badge: VoiceMode.muted("flint") ? "\u{f0371}" : "" // md-microphone_variant_off
            active: bridgePopup.visible
            onClicked: bridgePopup.visible = !bridgePopup.visible
            onRightClicked: VoiceMode.rightClick("flint")
            onMiddleClicked: VoiceMode.muteFor("flint")

            FlintPopup {
                id: bridgePopup
                anchorItem: bridgeIndicator
            }
        }

        // Steel, JC's work captain (JC picked the anvil, 11-30). Dim = its waiter is down, bright + the voice dot =
        // JC's words go to Steel. Left-click: a popup; right-click: voice with Steel on/off. No keybind.
        Indicator {
            id: steelIndicator
            // Steel blue-grey, pinned like the brand colours so it reads as Steel in every theme family.
            readonly property color steel: Theme.light ? "#4f6b85" : "#9fb4c8"
            icon: "\u{f089b}" // md-anvil
            iconSize: 15
            iconColor: Steel.speaking || VoiceMode.live("steel") ? Theme.barFg : !Steel.up ? Theme.dim : steel
            tooltip: Steel.tooltip + (VoiceMode.v2 ? " · right-click: live / mute all · middle-click: mute/unmute" : " · right-click: talk to Steel · middle-click: mute")
            active: steelPopup.visible
            // A Steel voice session: the wheel's dot, same rules (VoiceMode.dot), and a lit icon. The dot means voice
            // only (JC 11-30 dropped the orange open-for-you dot); the open count is in the tooltip and popup header.
            dot: VoiceMode.dot("steel")
            dotBlink: VoiceMode.blink("steel")
            dotRipple: VoiceMode.ripple("steel")
            badge: VoiceMode.muted("steel") ? "\u{f0371}" : "" // the wheel's mute mark (md-microphone_variant_off)
            // Left-click: a popup like Flint's (the Steel desk app + Steel's thread). Right-click: live voice with Steel.
            // Middle-click: mute/unmute JC for Steel while Steel's live is on (VoiceMode.muteFor/rightClick).
            onClicked: steelPopup.visible = !steelPopup.visible
            onRightClicked: VoiceMode.rightClick("steel")
            onMiddleClicked: VoiceMode.muteFor("steel")

            BarPopup {
                id: steelPopup
                anchorItem: steelIndicator
                contentWidth: 260
                spacing: 2

                PopupHeader {
                    icon: "\u{f089b}" // md-anvil
                    iconColor: steelIndicator.iconColor
                    title: "Steel"
                    detail: !Steel.up ? "down" : Steel.open > 0 ? Steel.open + " open for you" : "woke " + Steel.lastWake
                }

                // The Steel desk, its own app window (steel/app.sh, JC 11-30 "Ship it").
                MenuRow {
                    text: "\u{f03cc}  Open Steel" // md-open_in_new
                    detail: "app window"
                    onClicked: {
                        Launch.cmd([Quickshell.env("HOME") + "/Projects/poormans-captain/steel/app.sh"], "steel", "");
                        steelPopup.visible = false;
                    }
                }

                MenuRow {
                    text: "\u{f0687}  Steel's thread" // md-inbox
                    detail: "inbox"
                    onClicked: {
                        Steel.openThread();
                        steelPopup.visible = false;
                    }
                }

                // Voice with Steel, the same two-sided switch as Flint's popup (JC 11-30: "it still needs a live
                // button in its quick shell thingy just like you have"). Live = JC's words go to Steel; amber while it
                // starts up or waits on Steel's answer, red when it listens.
                Item {
                    id: steelVoiceRow
                    width: parent.width
                    height: 38
                    readonly property bool live: VoiceMode.live("steel")
                    readonly property var options: [
                        { value: false, label: "off", glyph: "\u{f036d}" }, // md-microphone_off
                        { value: true, label: "live", glyph: "\u{f036c}" }   // md-microphone
                    ]

                    Label {
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Voice"
                        color: Theme.muted
                    }

                    Rectangle {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: steelVoiceChoices.implicitWidth + 4
                        height: 28
                        radius: 7
                        color: Theme.panelAlt

                        Row {
                            id: steelVoiceChoices
                            anchors.centerIn: parent
                            spacing: 2

                            Repeater {
                                model: steelVoiceRow.options

                                Rectangle {
                                    id: steelVoiceChip
                                    required property var modelData
                                    readonly property bool isCurrent: modelData.value === steelVoiceRow.live
                                    width: 74
                                    height: 24
                                    radius: 6
                                    color: isCurrent ? Theme.selection : steelVoiceMouse.containsMouse ? Theme.hover : "transparent"
                                    border.width: isCurrent ? 1 : 0
                                    border.color: Theme.border
                                    Behavior on color { ColorAnimation { duration: 80 } }

                                    Row {
                                        anchors.centerIn: parent
                                        spacing: 5

                                        Icon {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: steelVoiceChip.modelData.glyph
                                            font.pixelSize: 12
                                            color: !steelVoiceChip.isCurrent ? Theme.muted
                                                 : !steelVoiceChip.modelData.value ? Theme.cyan
                                                 : VoiceMode.busy ? Theme.yellow : Theme.red
                                        }

                                        Label {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: steelVoiceChip.modelData.label
                                            font.pixelSize: Theme.fontSizeSmall + 1
                                            color: steelVoiceChip.isCurrent ? Theme.fgStrong : steelVoiceMouse.containsMouse ? Theme.fg : Theme.muted
                                        }
                                    }

                                    MouseArea {
                                        id: steelVoiceMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: steelVoiceChip.isCurrent ? Qt.ArrowCursor : Qt.PointingHandCursor
                                        onClicked: if (!steelVoiceChip.isCurrent) VoiceMode.talk("steel", steelVoiceChip.modelData.value)
                                    }
                                }
                            }

                            // Mute (JC 11-30: "a mute button ... to mute myself only for you so I can keep talking on my laptop"): only while
                            // voice is live with steel. Lit = muted: the mic reaches no one, live stays on. voice.sh mute toggle.
                            Rectangle {
                                id: steelMuteChip
                                readonly property bool isMuted: VoiceMode.muted("steel")
                                visible: VoiceMode.live("steel")
                                width: 30
                                height: 24
                                radius: 6
                                color: isMuted ? Theme.selection : steelMuteMouse.containsMouse ? Theme.hover : "transparent"
                                border.width: isMuted ? 1 : 0
                                border.color: Theme.border
                                Behavior on color { ColorAnimation { duration: 80 } }

                                Icon {
                                    anchors.centerIn: parent
                                    text: "\u{f0371}" // md-microphone_variant_off
                                    font.pixelSize: 13
                                    color: steelMuteChip.isMuted ? Theme.yellow : steelMuteMouse.containsMouse ? Theme.fg : Theme.muted
                                }

                                MouseArea {
                                    id: steelMuteMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: VoiceMode.muteFor("steel")
                                }
                            }
                        }
                    }
                }
            }
        }

        // Only while the Jagex Launcher is open; click parks it / brings it back.
        Indicator {
            visible: Osrs.launcherId !== -1
            icon: "󰞇" // md-sword-cross
            iconColor: Theme.yellow
            tooltip: "Jagex Launcher"
            onClicked: Osrs.toggleLauncher()
        }

        Indicator { icon: "\uf4bc"; text: Stats.cpuPercent + "%" }
        Indicator { icon: "\uefc5"; text: Stats.memoryPercent + "%" }

        Indicator {
            icon: "󰔏"
            text: Stats.temperatureC + "°"
            color: Stats.temperatureC >= 85 ? Theme.red : Theme.barFg
        }

        Indicator {
            icon: "󰪛"
            visible: Stats.capsLock
            color: Theme.yellow
        }

        Indicator {
            readonly property real volume: bar.sink?.audio?.volume ?? 0
            readonly property bool muted: bar.sink?.audio?.muted ?? true
            icon: muted ? "󰖁" : volume < 0.34 ? "󰕿" : volume < 0.67 ? "󰖀" : "󰕾"
            text: muted ? "" : Math.round(volume * 100) + "%"
            color: muted ? Theme.dim : Theme.barFg
            tooltip: bar.sink?.description ?? ""
            onClicked: Launch.cmd(["io.elementary.settings", "settings://sound"], "settings", "")

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.NoButton
                onWheel: wheel => {
                    if (!bar.sink?.audio) return;
                    const step = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
                    bar.sink.audio.volume = Math.max(0, Math.min(1, bar.sink.audio.volume + step));
                }
            }
        }

        // The default mic, muted at the OS level (pipewire, same as `wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle`),
        // so voice mode stays live but hears nothing (JC 11-26: "so that i can mute while in live mode still").
        // Follows a mute from anywhere else too.
        Indicator {
            readonly property bool muted: bar.source?.audio?.muted ?? false
            visible: bar.source !== null
            icon: muted ? "󰍭" : "󰍬" // md-microphone-off / md-microphone
            color: muted ? Theme.red : Theme.barFg
            tooltip: (muted ? "Mic muted" : "Mic on") + (bar.source?.description ? " · " + bar.source.description : "") + " · click to " + (muted ? "unmute" : "mute")
            onClicked: if (bar.source?.audio) bar.source.audio.muted = !muted
        }

        Indicator {
            id: wifiIndicator
            readonly property WifiNetwork network: bar.wifi?.networks.values.find(candidate => candidate.connected) ?? null
            readonly property real strength: network?.signalStrength ?? 0
            icon: !bar.wifi ? "󰈀"
                : !network ? "󰤮"
                : strength < 0.2 ? "󰤯" : strength < 0.4 ? "󰤟" : strength < 0.6 ? "󰤢" : strength < 0.8 ? "󰤥" : "󰤨"
            color: network ? Theme.barFg : Theme.dim
            tooltip: network ? network.name + "  " + Math.round(strength * 100) + "%" : "not connected"
            active: wifiPopup.visible
            onClicked: wifiPopup.visible = !wifiPopup.visible

            WifiPopup {
                id: wifiPopup
                anchorItem: wifiIndicator
                device: bar.wifi
            }
        }

        Indicator {
            readonly property var connectedDevices: Bluetooth.devices.values.filter(device => device.connected)
            readonly property bool powered: Bluetooth.defaultAdapter?.enabled ?? false
            icon: !powered ? "󰂲" : connectedDevices.length > 0 ? "󰂱" : "󰂯"
            color: powered ? Theme.barFg : Theme.dim
            tooltip: connectedDevices.map(device => device.name).join("\n")
            onClicked: Launch.cmd(["io.elementary.settings", "settings://network/bluetooth"], "settings", "")
        }

        Indicator {
            id: powerIndicator
            icon: powerPopup.active.glyph
            tooltip: powerPopup.active.label
            active: powerPopup.visible
            onClicked: powerPopup.visible = !powerPopup.visible

            PowerProfilePopup {
                id: powerPopup
                anchorItem: powerIndicator
            }
        }

        Indicator {
            text: Niri.layoutLabel
            tooltip: Niri.layoutName
            onClicked: Quickshell.execDetached(["niri", "msg", "action", "switch-layout", "next"])
        }

        Indicator {
            icon: DoNotDisturb.enabled ? "󰂛" : "󰂚" // md-bell-off / md-bell
            color: DoNotDisturb.enabled ? Theme.red : Theme.barFg
            tooltip: DoNotDisturb.enabled ? "Do not disturb: on" : "Do not disturb: off"
            onClicked: DoNotDisturb.toggle()
        }

        // Flips the whole machine's theme; the circular reveal opens from this icon.
        Indicator {
            id: themeIndicator
            icon: Theme.light ? "󰖙" : "󰖔" // md-weather-sunny / md-weather-night
            tooltip: Theme.light ? "Light theme: click for dark" : "Dark theme: click for light"
            // Warm the reveal shell while the pointer is on its way to a click, so the
            // click skips quickshell's start (~150ms warm, up to ~1s cold). It waits
            // transparent and quits after 5s unclicked; -n never starts a second one.
            onHoveredChanged: if (hovered) Quickshell.execDetached(["qs", "-n", "-p", Quickshell.env("HOME") + "/.config/quickshell/reveal"])
            onClicked: {
                // The icon's centre in niri's global layout space.
                const centre = themeIndicator.mapToItem(null, width / 2, height / 2);
                Quickshell.execDetached({
                    command: [Quickshell.env("HOME") + "/.local/bin/theme", "toggle"],
                    environment: { THEME_REVEAL_ORIGIN: Math.round(bar.modelData.x + centre.x) + " " + Math.round(bar.modelData.y + centre.y) }
                });
            }
        }

        Indicator {
            readonly property int percent: Math.round(bar.battery.percentage * 100)
            readonly property bool charging: bar.battery.state === UPowerDeviceState.Charging
                                          || bar.battery.state === UPowerDeviceState.FullyCharged
            visible: bar.battery.isLaptopBattery
            icon: charging ? "󰂄" : percent < 20 ? "󰁺" : percent < 40 ? "󰁼" : percent < 60 ? "󰁾" : percent < 80 ? "󰂀" : "󰁹"
            text: percent + "%"
            // Only the icon carries the level colour; the value stays neutral unless critical.
            iconColor: charging || percent >= 80 ? Theme.green : percent >= 20 ? Theme.yellow : Theme.red
            color: iconColor === Theme.red ? Theme.red : Theme.barFg
            tooltip: charging
                ? (bar.battery.timeToFull > 0 ? Math.round(bar.battery.timeToFull / 60) + " min to full" : "charged")
                : (bar.battery.timeToEmpty > 0 ? Math.round(bar.battery.timeToEmpty / 60) + " min left" : "")
        }

        Row {
            height: parent.height
            spacing: 8
            leftPadding: 8
            rightPadding: 8
            // layer.enabled: true
            // layer.effect: BarShadow {}

            Repeater {
                model: SystemTray.items

                IconImage {
                    id: trayIcon
                    required property SystemTrayItem modelData
                    anchors.verticalCenter: parent.verticalCenter
                    implicitSize: 20
                    source: modelData.icon

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            // Apps that ship no Activate method (most libappindicator
                            // ones) only ever have their menu to offer.
                            const menuOnly = trayIcon.modelData.onlyMenu || mouse.button === Qt.RightButton;
                            if (menuOnly && trayIcon.modelData.hasMenu) {
                                trayMenu.visible = !trayMenu.visible;
                            } else if (mouse.button === Qt.MiddleButton) {
                                trayIcon.modelData.secondaryActivate();
                            } else if (mouse.button === Qt.LeftButton) {
                                trayIcon.modelData.activate();
                            }
                        }
                    }

                    TrayMenu {
                        id: trayMenu
                        anchorItem: trayIcon
                        item: trayIcon.modelData
                    }
                }
            }
        }
    }
}
