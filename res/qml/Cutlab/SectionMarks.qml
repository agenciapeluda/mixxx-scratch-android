import QtQuick

// Breaks and pauses as shaded bands over the overview of the track, drops
// as a red line with a mark on top. Nothing here moves with the beat: the
// countdown to the drop pulses in the platter.
Item {
    id: root

    property var sections: []
    property int barsToDrop: -1
    property real nextDropStart: -1
    property bool beat: false

    Repeater {
        model: root.sections

        Item {
            id: mark

            required property var modelData
            readonly property bool band: modelData.type === "break" || modelData.type === "pause"
            readonly property bool drop: modelData.type === "drop"

            x: modelData.start * root.width
            width: Math.max(2, (modelData.end - modelData.start) * root.width)
            height: root.height

            Rectangle {
                anchors.fill: parent
                visible: mark.band
                color: mark.modelData.type === "pause" ? Qt.rgba(0.61, 0.63, 0.72, 0.2) : Qt.rgba(1, 0.71, 0.28, 0.18)

                Rectangle {
                    width: parent.width
                    height: 3
                    color: mark.modelData.type === "pause" ? Style.sectionPause : Style.sectionBreak
                }
            }
            // [AI-generated text, Claude (Anthropic) — start]
            // Cutlab 1.33.25: as djay and the prototype, everything inside
            // the strip: the drop is its zone tinted plus the same small red
            // flag (7x5) as the DROP cue; no lines over the waveform (the
            // intro and outro are their cues' flags)
            // [AI-generated text, Claude (Anthropic) — end]
            Rectangle {
                visible: mark.drop
                anchors.fill: parent
                color: Style.sectionDrop
                opacity: 0.18
            }
            Canvas {
                visible: mark.drop
                x: -3.5
                y: 0
                width: 7
                height: 5
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset();
                    ctx.fillStyle = Style.sectionDrop;
                    ctx.beginPath();
                    ctx.moveTo(0, 0);
                    ctx.lineTo(7, 0);
                    ctx.lineTo(3.5, 5);
                    ctx.closePath();
                    ctx.fill();
                }
            }
        }
    }
}
