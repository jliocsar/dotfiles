import QtQuick
import Quickshell
import Quickshell.Widgets

// The stack's web apps in a small drawer above the dock's stack button. They left the dock's pins (JC 12-03: "i
// don't use those _that_ often"), and the button came back to the dock from the top bar (JC 12-04). A tile focuses
// the app's window, cycling like the dock, or opens the app when none is.
PopupWindow {
    id: root

    required property Item anchorItem
    property string glyph: ""
    // Desktop entry ids (the Chrome app shortcuts the dock had pinned) with short names, in drawer order.
    property var apps: [
        { id: "chrome-ehdihijdgfghmenbhgldhpmibcgmhclc-Default", label: "exe.dev" },
        { id: "chrome-jhfaimpmnfkdmgpjnfhdancdcofhpchn-Default", label: "Infisical" },
        { id: "chrome-nomhllgmkmogdcjhfmobcphkpkfjngnb-Default", label: "Sidetone" },
        { id: "chrome-ejankpknldjldgbnohdllbnedpmnocam-Default", label: "Tigris" },
        { id: "chrome-lkedekakimjelhmafifopephobkjkpch-Default", label: "Executor" },
        { id: "chrome-kbdhpemeclgiggljbfcmlnmibnmolaih-Default", label: "Cloudflare" },
        { id: "chrome-jdjpcdiaaobkecnomhigffiaodjnlmib-Default", label: "TypeSafe" }
    ]
    readonly property int columns: 3
    readonly property int tileWidth: 84
    readonly property int padding: 10

    // Open windows by desktop entry id, the dock's matching (Chrome app windows carry the entry id as app id).
    readonly property var windowIdsByEntryId: {
        if (DesktopEntries.applications.values.length === 0) return {};
        const grouped = {};
        for (const [windowId, window] of Object.entries(Niri.windows)) {
            if (window.appId === "") continue;
            const entryId = DesktopEntries.heuristicLookup(window.appId)?.id ?? window.appId;
            if (grouped[entryId] === undefined) grouped[entryId] = [];
            grouped[entryId].push(Number(windowId));
        }
        return grouped;
    }

    anchor.item: anchorItem
    anchor.edges: Edges.Top
    anchor.gravity: Edges.Top
    // A negative top margin grows the anchor rect upward: a 10px gap over the dock pill, like its menu.
    anchor.margins.top: -16
    // Closes on a click outside.
    grabFocus: true
    color: "transparent"
    implicitWidth: content.implicitWidth + padding * 2
    implicitHeight: content.implicitHeight + padding * 2

    // Slides up out of the dock as it opens, so it reads as a drawer.
    onVisibleChanged: if (visible) openAnimation.restart()

    ParallelAnimation {
        id: openAnimation
        NumberAnimation { target: panel; property: "y"; from: 10; to: 0; duration: 160; easing.type: Easing.OutCubic }
        NumberAnimation { target: panel; property: "opacity"; from: 0; to: 1; duration: 120 }
    }

    Rectangle {
        id: panel
        width: parent.width
        height: parent.height
        radius: Theme.radius
        color: Theme.bgPopup
        border.color: Theme.border
        border.width: 1

        Column {
            id: content
            x: root.padding
            y: root.padding
            spacing: 6

            PopupHeader {
                width: grid.width
                icon: root.glyph
                title: "Stack"
                detail: root.apps.length + " apps"
            }

            Grid {
                id: grid
                columns: root.columns
                columnSpacing: 4
                rowSpacing: 4

                Repeater {
                    model: root.apps

                    Rectangle {
                        id: tile
                        required property var modelData
                        // Searching `applications` (not `byId`) keeps this live until the async scan lands.
                        readonly property var entry: DesktopEntries.applications.values.find(candidate => candidate.id === modelData.id) ?? null
                        readonly property var windowIds: root.windowIdsByEntryId[modelData.id] ?? []
                        readonly property bool focused: windowIds.includes(Niri.focusedId)
                        width: root.tileWidth
                        height: 76
                        radius: 8
                        color: tileMouse.containsMouse ? Theme.hover : "transparent"
                        Behavior on color { ColorAnimation { duration: 80 } }

                        function activate() {
                            if (windowIds.length === 0) {
                                Launch.app(entry);
                                return;
                            }
                            const nextIndex = (windowIds.indexOf(Niri.focusedId) + 1) % windowIds.length;
                            Quickshell.execDetached(["niri", "msg", "action", "focus-window", "--id", String(windowIds[nextIndex])]);
                        }

                        IconImage {
                            id: appIcon
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 10
                            implicitSize: 34
                            source: Quickshell.iconPath(tile.entry?.icon ?? tile.modelData.id, "application-x-executable")
                            scale: tileMouse.pressed ? 0.92 : 1
                            Behavior on scale { NumberAnimation { duration: 80 } }
                        }

                        // Running dot, as on the dock: wider for the app that owns the focused window.
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.top: appIcon.bottom
                            anchors.topMargin: 2
                            width: tile.focused ? 10 : 4
                            height: 3
                            radius: 1.5
                            color: tile.focused ? Theme.accent : Theme.fg
                            visible: tile.windowIds.length > 0
                        }

                        Label {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 6
                            width: parent.width - 8
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: tile.modelData.label
                            font.pixelSize: Theme.fontSizeSmall + 1
                            color: tileMouse.containsMouse ? Theme.fgStrong : Theme.fg
                        }

                        MouseArea {
                            id: tileMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                tile.activate();
                                root.visible = false;
                            }
                        }
                    }
                }
            }
        }
    }
}
