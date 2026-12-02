// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.5: the lyrics as a footer line. With the extended waveforms
// (pads hidden) one slim line at the very bottom, under the footers of the
// decks, with the line that plays and the next one dim, of the deck that
// sounds (the one that plays; if both, the one with more level). It never
// goes over the waveforms. The big view stays the LETRA mode of the pads.
// [AI-generated text, Claude (Anthropic) — end]
import Mixxx 1.0 as Mixxx
import QtQuick

Item {
    id: root

    // Which deck the ribbon follows
    readonly property string group: {
        const one = play1.value > 0;
        const two = play2.value > 0;
        if (one && two) {
            return vol2.value > vol1.value ? "[Channel2]" : "[Channel1]";
        }
        return two ? "[Channel2]" : "[Channel1]";
    }
    readonly property color deckColor: Style.deckColor(root.group)
    readonly property var player: Mixxx.PlayerManager.getPlayer(root.group)
    readonly property string location: root.player && root.player.currentTrack ? root.player.currentTrack.trackLocationUrl.toString() : ""
    property var lines: []
    property bool synced: false
    readonly property real seconds: position.value * duration.value
    readonly property int current: {
        if (!root.synced || root.lines.length === 0) {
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
    function lineText(i) {
        return i >= 0 && i < root.lines.length ? root.lines[i].text : "";
    }

    // True when there is something to show; the layout makes room for it
    readonly property bool hasLyrics: root.synced && root.lines.length > 0
    visible: root.hasLyrics
    implicitHeight: 24

    function load() {
        root.lines = [];
        root.synced = false;
        if (root.location === "" || !root.player || !root.player.currentTrack) {
            return;
        }
        const track = root.player.currentTrack;
        Mixxx.Cutlab.fetchLyricsFor(root.group, root.location, track.artist, track.title, track.duration);
    }
    onLocationChanged: root.load()
    onGroupChanged: root.load()
    Component.onCompleted: root.load()

    Connections {
        target: Mixxx.Cutlab

        function onLyricsReady(group, location, lines, synced, source, status) {
            if (group !== root.group || location !== root.location) {
                return;
            }
            root.lines = lines;
            root.synced = synced;
        }
    }
    Mixxx.ControlProxy {
        id: play1

        group: "[Channel1]"
        key: "play"
    }
    Mixxx.ControlProxy {
        id: play2

        group: "[Channel2]"
        key: "play"
    }
    Mixxx.ControlProxy {
        id: vol1

        group: "[Channel1]"
        key: "volume"
    }
    Mixxx.ControlProxy {
        id: vol2

        group: "[Channel2]"
        key: "volume"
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

    // One slim line, like a footer: the line that plays and, dim, the next
    Rectangle {
        anchors.fill: parent
        radius: Style.radiusControl
        color: Style.panelDark
        border.width: Style.borderHair
        border.color: Style.divider
        clip: true

        Row {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: Style.spaceSm
            spacing: Style.spaceSm

            Text {
                id: nowLine

                width: Math.min(implicitWidth, parent.width * 0.66)
                elide: Text.ElideRight
                color: root.deckColor
                font.family: Style.font
                font.weight: Font.Bold
                font.pixelSize: Style.textSmall
                text: root.current >= 0 ? (root.lineText(root.current) !== "" ? root.lineText(root.current) : "♪") : "♪"
            }
            Text {
                width: Math.max(0, parent.width - nowLine.width - parent.spacing)
                elide: Text.ElideRight
                color: Style.textDim
                font.family: Style.font
                font.pixelSize: Style.textSmall
                text: root.lineText(root.current + 1)
            }
        }
    }
}
