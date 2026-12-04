// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.32.0: the "LETRA" pad mode of a deck. The line that plays,
// bright and big, the one before dim above and the next ones below, like
// Spotify. It follows the position of the track (pitch, scratch, loops and
// jumps included), not a clock. The lyrics come from Mixxx.Cutlab.
// fetchLyrics: an .lrc next to the file, the ones saved before or LRCLIB.
// [AI-generated text, Claude (Anthropic) — end]
import Mixxx 1.0 as Mixxx
import QtQuick

Item {
    id: root

    required property string group
    property real spacing: 4
    readonly property color deckColor: Style.deckColor(root.group)

    readonly property var player: Mixxx.PlayerManager.getPlayer(root.group)
    readonly property string location: root.player && root.player.currentTrack ? root.player.currentTrack.trackLocationUrl.toString() : ""
    property var lines: []
    property bool synced: false
    property string source: ""
    // "loading", "none", "offline", "error", "" when there are lines
    property string status: "loading"

    // The playing line: the last whose time has passed
    readonly property real seconds: position.value * duration.value
    readonly property int current: {
        if (!root.synced) {
            return -1;
        }
        let lo = 0;
        let hi = root.lines.length - 1;
        let found = -1;
        while (lo <= hi) {
            const mid = (lo + hi) >> 1;
            if (root.lines[mid].time <= root.seconds + 0.15) {
                found = mid;
                lo = mid + 1;
            } else {
                hi = mid - 1;
            }
        }
        return found;
    }

    function load() {
        root.lines = [];
        root.synced = false;
        root.source = "";
        if (root.location === "") {
            root.status = "none";
            return;
        }
        root.status = "loading";
        const track = root.player.currentTrack;
        Mixxx.Cutlab.fetchLyricsFor(root.group, root.location, track.artist, track.title, track.duration);
    }
    onLocationChanged: root.load()
    Component.onCompleted: root.load()

    Connections {
        target: Mixxx.Cutlab

        function onLyricsReady(group, location, lines, synced, source, status) {
            // An answer for a track this deck no longer shows
            if (group !== root.group || location !== root.location) {
                return;
            }
            root.lines = lines;
            root.synced = synced;
            root.source = source;
            root.status = lines.length > 0 ? "" : status;
        }
    }

    Mixxx.ControlProxy {
        id: position

        group: root.group
        key: "playposition"
    }
    Mixxx.ControlProxy {
        id: duration

        group: root.group
        key: "duration"
    }

    Rectangle {
        anchors.fill: parent
        color: Style.panelDark
        radius: Style.radiusControl
        // Cutlab 1.33.12: as in the prototype, the color of the deck fading
        // into the dark from the top
        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.rgba(root.deckColor.r, root.deckColor.g, root.deckColor.b, 0.33)
            }
            GradientStop {
                position: 0.7
                color: "#14152a"
            }
        }
        border.width: 1
        border.color: Qt.rgba(root.deckColor.r, root.deckColor.g, root.deckColor.b, 0.4)
        clip: true

        // No lyrics: why
        Text {
            anchors.centerIn: parent
            width: parent.width - 24
            visible: root.lines.length === 0
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            color: Style.textSecondary
            font.family: Style.font
            font.pixelSize: Math.max(12, Math.min(18, parent.height * 0.12))
            text: root.status === "loading" ? qsTr("Buscando la letra…")
                : root.status === "offline" ? qsTr("Sin letra guardada (Modo show: no busca en internet)")
                : root.status === "error" ? qsTr("No se pudo buscar la letra (¿sin internet?)")
                : qsTr("Sin letra para este tema")
        }

        // Synced: the line that plays in the middle
        // [AI-generated text, Claude (Anthropic) — start]
        // Cutlab 1.33.12: the .ln of the prototype: every line 15 px bold,
        // line height 1.25 with 3 px above and below, left aligned 14 in,
        // one line each (ellipsis); the one playing white at 42 % of the
        // height, the ones before at 55 % white, the ones after at 38 %
        Column {
            id: syncedView

            readonly property real lineHeight: 15 * 1.25 + 6

            x: 14
            y: parent.height * 0.42 - lineHeight * 1.5
            width: parent.width - 28
            spacing: 0
            visible: root.synced && root.lines.length > 0

            Repeater {
                // One before, the one playing, then the ones after
                model: [-1, 0, 1, 2, 3]

                Text {
                    required property int modelData
                    readonly property int line: root.current + modelData

                    width: syncedView.width
                    height: syncedView.lineHeight
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignLeft
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    // 1.33.23: a long line shrinks to fit (down to 10) instead of
                    // being cut with "..." (AI-generated, Claude)
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 10
                    color: modelData === 0 ? "#ffffff" : (modelData < 0 ? Qt.rgba(1, 1, 1, 0.55) : Qt.rgba(1, 1, 1, 0.38))
                    font.family: Style.font
                    font.weight: Font.Bold
                    font.pixelSize: 15
                    text: line >= 0 && line < root.lines.length ? (root.lines[line].text !== "" ? root.lines[line].text : "♪")
                        : (modelData === 0 && root.current < 0 ? "♪" : " ")
                }
            }
        }
        // The fade at the foot (#14152a from 60 % down)
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            visible: syncedView.visible
            gradient: Gradient {
                GradientStop {
                    position: 0.6
                    color: "#0014152a"
                }
                GradientStop {
                    position: 1
                    color: "#cc14152a"
                }
            }
        }
        // [AI-generated text, Claude (Anthropic) — end]

        // Without times: the text to scroll
        Flickable {
            anchors.fill: parent
            anchors.margins: Style.spaceMd
            visible: !root.synced && root.lines.length > 0
            contentHeight: plainText.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Text {
                id: plainText

                width: parent.width
                wrapMode: Text.WordWrap
                color: Style.textSecondary
                font.family: Style.font
                font.pixelSize: Math.max(12, Math.min(16, root.height * 0.1))
                lineHeight: 1.2
                text: root.lines.map(line => line.text).join("\n")
            }
        }

        // Where they come from: a small tag over the lyrics, with its own
        // background so it never reads mixed with a line
        Rectangle {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Style.spaceXs
            visible: root.source === "lrclib" || root.source === "file"
            z: 2
            width: sourceText.implicitWidth + 10
            height: sourceText.implicitHeight + 4
            radius: 4
            color: Style.panelDark
            border.width: 1
            border.color: Style.divider

            Text {
                id: sourceText

                anchors.centerIn: parent
                color: Style.textDim
                font.family: Style.font
                font.pixelSize: Style.textLabel
                text: root.source === "lrclib" ? "LRCLIB" : (root.source === "file" ? ".lrc" : qsTr("guardada"))
            }
        }
    }
}
