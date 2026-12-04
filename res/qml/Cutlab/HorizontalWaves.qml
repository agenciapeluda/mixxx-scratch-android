import ".." as Skin
import QtQuick

// Both scrolling waveforms one above the other, Serato style: the beats of
// the two decks line up under the playhead, and the four beat lights of
// each deck say on which beat of the bar it is.
Item {
    id: root

    property var sections1: null
    property var sections2: null
    // The DVS badge of each deck on its lane (the extended view has no dials)
    property bool showDvs: false
    // Cutlab 1.33.12: off on the grid (the chips go over the dials there)
    property bool deckChips: true
    // 1.33.39: the x of the stem lane names (past the dial) (AI-generated, Claude)
    property real laneNameX: 4

    // No beat bar between the lanes: the beats line up on the waveforms
    readonly property real barHeight: 0

    Column {
        anchors.fill: parent
        anchors.margins: Style.spaceSm
        spacing: 4

        Repeater {
            model: ["[Channel1]", "[Channel2]"]

            Column {
                id: laneBlock

                required property string modelData
                required property int index

                width: parent.width
                spacing: 4

            Rectangle {
                id: lane

                readonly property string modelData: laneBlock.modelData
                readonly property int index: laneBlock.index

                width: parent.width
                height: (root.height - 12 - 4) / 2
                radius: Style.radiusControl
                // 1.33.12: the ground of the waves of the prototype
                color: "#0b0b14"
                clip: true

                CutlabWave {
                    anchors.fill: parent
                    group: lane.modelData
                    isTouchMode: true
                    showHud: false
                    laneNameX: root.laneNameX
                }
                LiveOverlay {
                    anchors.fill: parent
                    group: lane.modelData
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 2
                    height: parent.height
                    color: Style.playhead
                }
                // [AI-generated text, Claude (Anthropic) — start]
                // 1.33.12: the 10x6 triangle of the prototype on top of the
                // playhead of each lane
                Canvas {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 10
                    height: 6
                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.reset();
                        ctx.fillStyle = Style.playhead;
                        ctx.beginPath();
                        ctx.moveTo(0, 0);
                        ctx.lineTo(10, 0);
                        ctx.lineTo(5, 6);
                        ctx.closePath();
                        ctx.fill();
                    }
                }
                // [AI-generated text, Claude (Anthropic) — end]
                Rectangle {
                    visible: root.deckChips
                    x: 10
                    y: 8
                    width: 24
                    height: 20
                    radius: 4
                    color: Style.deckColor(lane.modelData)

                    Text {
                        anchors.centerIn: parent
                        color: Style.background
                        font.family: Style.mono
                        font.weight: Style.weightBold
                        font.pixelSize: Style.textSmall
                        text: Style.deckLetter(lane.modelData)
                    }
                }
                Row {
                    x: 42
                    y: 4
                    z: 45
                    spacing: 6
                    visible: root.showDvs

                    DvsBadge {
                        group: lane.modelData
                    }
                    PassthroughButton {
                        group: lane.modelData
                    }
                }
            }
            }
        }
    }
}
