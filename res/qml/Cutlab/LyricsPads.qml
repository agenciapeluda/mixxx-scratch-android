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
    component DimLine: Text {
        width: parent ? parent.width : 0
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        maximumLineCount: 2
        elide: Text.ElideRight
        lineHeight: 1.15
        color: Qt.rgba(1, 1, 1, 0.34)
        font.family: Style.font
        font.weight: Font.DemiBold
        font.pixelSize: 13
    }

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
        // [AI-generated text, Claude (Anthropic) — start]
        // Cutlab 1.33.27 (Lui): a flat dark panel, no gradient, with the
        // color of the deck only in a thin bar at the left
        color: "#12131f"
        radius: Style.radiusControl
        border.width: 1
        border.color: "#26284a"
        clip: true

        Rectangle {
            x: 0
            y: 10
            width: 3
            height: parent.height - 20
            radius: 1.5
            color: root.deckColor
        }
        // [AI-generated text, Claude (Anthropic) — end]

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

        // [AI-generated text, Claude (Anthropic) — start]
        // Cutlab 1.33.27 (Lui): centered lines that wrap instead of
        // shrinking. The one playing: 17 px in up to 2 rows; if it does not
        // fit, 15 px in 2; if still not, 15 px in 3 (then "…"). The ones
        // around it 13 px, dim, up to 2 rows. The playing one sits in the
        // middle; the top and bottom fade into the panel.
        function lineText(i) {
            if (i < 0 || i >= root.lines.length) {
                return "";
            }
            return root.lines[i].text !== "" ? root.lines[i].text : "♪";
        }
        readonly property string nowText: root.current >= 0 ? lineText(root.current) : "♪"

        Text {
            id: probe17

            visible: false
            width: syncedView.width
            wrapMode: Text.WordWrap
            font.family: Style.font
            font.weight: Font.ExtraBold
            font.pixelSize: 17
            text: parent.nowText
        }
        Text {
            id: probe15

            visible: false
            width: syncedView.width
            wrapMode: Text.WordWrap
            font.family: Style.font
            font.weight: Font.ExtraBold
            font.pixelSize: 15
            text: parent.nowText
        }

        Column {
            id: syncedView

            x: 18
            width: parent.width - 36
            y: parent.height / 2 - prevLine.height - spacing - nowLine.height / 2
            spacing: 8
            visible: root.synced && root.lines.length > 0

            Behavior on y {
                NumberAnimation {
                    duration: 300
                    easing.type: Easing.OutCubic
                }
            }

            // 1.33.39 (Lui): a line around the playing one shows only if it
            // fits whole in the panel; it used to just peek in, cut at the
            // top and the foot (AI-generated, Claude)
            readonly property real room: (syncedView.parent.height - nowLine.height) / 2 - 6
            DimLine {
                id: prevLine

                text: root.current > 0 ? parent.parent.lineText(root.current - 1) : " "
                opacity: syncedView.room >= syncedView.spacing + height ? 1 : 0
            }
            Text {
                id: nowLine

                width: syncedView.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                elide: Text.ElideRight
                lineHeight: 1.15
                readonly property bool small: probe17.lineCount > 2
                maximumLineCount: small && probe15.lineCount > 2 ? 3 : 2
                color: "#ffffff"
                font.family: Style.font
                font.weight: Font.ExtraBold
                font.pixelSize: small ? 15 : 17
                text: parent.parent.nowText
            }
            DimLine {
                id: nextLine

                text: parent.parent.lineText(root.current + 1)
                opacity: syncedView.room >= syncedView.spacing + height ? 1 : 0
            }
            DimLine {
                text: parent.parent.lineText(root.current + 2)
                opacity: syncedView.room >= 2 * syncedView.spacing + nextLine.height + height ? 1 : 0
            }
        }
        // The fades at the top and at the foot
        Rectangle {
            visible: syncedView.visible
            x: 1
            y: 1
            width: parent.width - 2
            height: parent.height * 0.08
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: "#ff12131f"
                }
                GradientStop {
                    position: 1
                    color: "#0012131f"
                }
            }
        }
        Rectangle {
            visible: syncedView.visible
            x: 1
            width: parent.width - 2
            height: parent.height * 0.08
            y: parent.height - 1 - height
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: "#0012131f"
                }
                GradientStop {
                    position: 1
                    color: "#ff12131f"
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
