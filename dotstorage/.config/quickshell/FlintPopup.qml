import QtQuick
import Quickshell

// Flint: Flint's inbox thread, then voice with Flint (off | live).
BarPopup {
    id: root

    // md-ship_wheel: the captain's bridge.
    readonly property string glyph: "󰠳"

    contentWidth: 260
    spacing: 2

    PopupHeader {
        icon: root.glyph
        iconColor: Theme.cyan
        title: "Flint"
    }

    // Flint's inbox thread ("captain"), like Steel's row (JC 11-30).
    MenuRow {
        text: "\u{f0687}  Flint's thread" // md-inbox
        detail: "inbox"
        onClicked: {
            Launch.inboxThread("captain");
            root.visible = false;
        }
    }

    // Voice with Flint: the same two-sided switch. While it starts up or waits on an answer the live side shows
    // amber; live and ready, red. Live only while the session is Flint's (a Steel one shows on Steel's popup);
    // clicking live then switches JC's words to Flint (`voice.sh on --to flint`), off ends voice.
    Item {
        id: voiceRow
        width: parent.width
        height: 38
        readonly property var options: [
            { value: false, label: "off", glyph: "󰍭" }, // md-microphone_off
            { value: true, label: "live", glyph: "󰍬" }   // md-microphone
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
            width: voiceChoices.implicitWidth + 4
            height: 28
            radius: 7
            color: Theme.panelAlt

            Row {
                id: voiceChoices
                anchors.centerIn: parent
                spacing: 2

                Repeater {
                    model: voiceRow.options

                    Rectangle {
                        id: voiceChip
                        required property var modelData
                        readonly property bool isCurrent: modelData.value === VoiceMode.live("flint")
                        width: 74
                        height: 24
                        radius: 6
                        color: isCurrent ? Theme.selection : voiceMouse.containsMouse ? Theme.hover : "transparent"
                        border.width: isCurrent ? 1 : 0
                        border.color: Theme.border
                        Behavior on color { ColorAnimation { duration: 80 } }

                        Row {
                            anchors.centerIn: parent
                            spacing: 5

                            Icon {
                                anchors.verticalCenter: parent.verticalCenter
                                text: voiceChip.modelData.glyph
                                font.pixelSize: 12
                                color: !voiceChip.isCurrent ? Theme.muted
                                     : !voiceChip.modelData.value ? Theme.cyan
                                     : VoiceMode.busy ? Theme.yellow : Theme.red
                            }

                            Label {
                                anchors.verticalCenter: parent.verticalCenter
                                text: voiceChip.modelData.label
                                font.pixelSize: Theme.fontSizeSmall + 1
                                color: voiceChip.isCurrent ? Theme.fgStrong : voiceMouse.containsMouse ? Theme.fg : Theme.muted
                            }
                        }

                        MouseArea {
                            id: voiceMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: voiceChip.isCurrent ? Qt.ArrowCursor : Qt.PointingHandCursor
                            onClicked: if (!voiceChip.isCurrent) VoiceMode.talk("flint", voiceChip.modelData.value)
                        }
                    }
                }

                // Mute (JC 11-30: "a mute button ... to mute myself only for you so I can keep talking on my laptop"): only while
                // voice is live with flint. Lit = muted: the mic reaches no one, live stays on. voice.sh mute toggle.
                Rectangle {
                    id: flintMuteChip
                    readonly property bool isMuted: VoiceMode.muted("flint")
                    visible: VoiceMode.live("flint")
                    width: 30
                    height: 24
                    radius: 6
                    color: isMuted ? Theme.selection : flintMuteMouse.containsMouse ? Theme.hover : "transparent"
                    border.width: isMuted ? 1 : 0
                    border.color: Theme.border
                    Behavior on color { ColorAnimation { duration: 80 } }

                    Icon {
                        anchors.centerIn: parent
                        text: "\u{f0371}" // md-microphone_variant_off
                        font.pixelSize: 13
                        color: flintMuteChip.isMuted ? Theme.yellow : flintMuteMouse.containsMouse ? Theme.fg : Theme.muted
                    }

                    MouseArea {
                        id: flintMuteMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: VoiceMode.muteFor("flint")
                    }
                }
            }
        }
    }
}
