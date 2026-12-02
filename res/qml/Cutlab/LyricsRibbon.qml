// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.5: the lyrics, always on screen. A slim ribbon on the lower
// edge of the waveforms with the line that plays (and the next one dim) of
// the deck that sounds: the one that plays, and if both play, the one with
// more level. It takes no room of the pads (LETRA there is the big view).
// It only shows when the track has lyrics with times.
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

    visible: root.synced && root.lines.length > 0
    implicitHeight: Math.round(Math.max(30, Math.min(42, parent ? parent.height * 0.22 : 36)))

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

    Rectangle {
        anchors.fill: parent
        radius: Style.radiusPanel
        color: Qt.rgba(0.043, 0.039, 0.086, 0.88)
        border.width: 1
        border.color: Style.divider

        Column {
            anchors.centerIn: parent
            width: parent.width - 20
            spacing: 0

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                color: root.deckColor
                font.family: Style.font
                font.weight: Font.Bold
                font.pixelSize: Style.textBody
                text: root.current >= 0 ? (root.lineText(root.current) !== "" ? root.lineText(root.current) : "♪") : "♪"
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                color: Style.textDim
                font.family: Style.font
                font.pixelSize: Style.textSmall
                text: root.lineText(root.current + 1)
                visible: text !== "" && root.height >= 38
            }
        }
    }
}
