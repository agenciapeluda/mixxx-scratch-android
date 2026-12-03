import Mixxx 1.0 as Mixxx
import QtQuick

// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.12 (grid): the second row of the deck footer of the
// prototype (the one that swaps with the pads, ▼/▲). One control per
// column: KEY lock on the side column, then PITCH − / + (fine tempo),
// KEY − / + (semitones), JUMP ‹ size › (beat jump; tap the size to change
// it) and SLIP (on = deck color). Deck B is mirrored: the side column on
// the right, the pads still read left to right.
Item {
    id: root

    required property string group
    property bool mirrored: false
    property real side: 48
    property real pad: 77
    property real gap: 7
    property real radius: 9

    readonly property color deckColor: Style.deckColor(root.group)

    function colX(col) {
        // col 0 = side column, 1-4 = the pads
        const left = col === 0 ? 0 : root.side + root.gap + (col - 1) * (root.pad + root.gap);
        const w = col === 0 ? root.side : root.pad;
        return root.mirrored ? root.width - left - w : left;
    }
    function colXm(col) {
        // the pads read left to right on both decks
        if (col === 0) {
            return root.colX(0);
        }
        if (!root.mirrored) {
            return root.colX(col);
        }
        return (col - 1) * (root.pad + root.gap);
    }
    function pulse(proxy) {
        proxy.value = 1;
        proxy.value = 0;
    }

    Mixxx.ControlProxy {
        id: keylock

        group: root.group
        key: "keylock"
    }
    Mixxx.ControlProxy {
        id: rate

        group: root.group
        key: "rate"
    }
    Mixxx.ControlProxy {
        id: rateRatio

        group: root.group
        key: "rate_ratio"
    }
    Mixxx.ControlProxy {
        id: rateDown

        group: root.group
        key: "rate_perm_down_small"
    }
    Mixxx.ControlProxy {
        id: rateUp

        group: root.group
        key: "rate_perm_up_small"
    }
    Mixxx.ControlProxy {
        id: pitchAdjust

        group: root.group
        key: "pitch_adjust"
    }
    Mixxx.ControlProxy {
        id: pitchDown

        group: root.group
        key: "pitch_down"
    }
    Mixxx.ControlProxy {
        id: pitchUp

        group: root.group
        key: "pitch_up"
    }
    Mixxx.ControlProxy {
        id: jumpSize

        group: root.group
        key: "beatjump_size"
    }
    Mixxx.ControlProxy {
        id: jumpBack

        group: root.group
        key: "beatjump_backward"
    }
    Mixxx.ControlProxy {
        id: jumpForward

        group: root.group
        key: "beatjump_forward"
    }
    Mixxx.ControlProxy {
        id: slip

        group: root.group
        key: "slip_enabled"
    }

    // KEY lock (side column)
    Rectangle {
        readonly property bool on: keylock.value > 0

        x: root.colXm(0)
        width: root.side
        height: root.height
        radius: root.radius
        color: lockMouse.pressed ? Style.buttonPressed : Style.button
        border.width: on ? 2 : 1
        border.color: on ? root.deckColor : Style.buttonBorder
        scale: lockMouse.pressed ? 0.96 : 1

        Column {
            anchors.centerIn: parent
            spacing: 2

            Canvas {
                id: lockIcon

                readonly property color stroke: parent.parent.on ? root.deckColor : "#e8e9f2"

                anchors.horizontalCenter: parent.horizontalCenter
                width: 12
                height: 14
                onStrokeChanged: requestPaint()
                onPaint: {
                    const c = getContext("2d");
                    c.reset();
                    c.strokeStyle = stroke;
                    c.lineWidth = 1.6;
                    c.beginPath();
                    c.roundedRect(1, 6, 10, 7, 1.5, 1.5);
                    c.stroke();
                    c.beginPath();
                    c.moveTo(3.5, 6);
                    c.lineTo(3.5, 4);
                    c.arc(6, 4, 2.5, Math.PI, 0, false);
                    c.lineTo(8.5, 6);
                    c.stroke();
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                color: parent.parent.on ? root.deckColor : Style.text
                font.family: Style.font
                font.pixelSize: 8
                font.weight: Font.Bold
                text: "KEY"
            }
        }
        MouseArea {
            id: lockMouse

            anchors.fill: parent
            onClicked: keylock.value = keylock.value > 0 ? 0 : 1
        }
    }

    // A split button: − / label over value / + (two touch zones)
    component Split: Rectangle {
        id: split

        property string label
        property string value
        property string minus: "−"
        property string plus: "+"
        property bool warn: false
        signal down
        signal up
        signal middle

        width: root.pad
        height: root.height
        radius: root.radius
        color: Style.button
        border.width: 1
        border.color: split.warn ? "#e7a23c88" : Style.buttonBorder

        Rectangle {
            visible: minusMouse.pressed
            width: 22
            height: parent.height
            radius: root.radius
            color: Style.buttonPressed
        }
        Rectangle {
            visible: plusMouse.pressed
            anchors.right: parent.right
            width: 22
            height: parent.height
            radius: root.radius
            color: Style.buttonPressed
        }
        Text {
            x: 0
            width: 22
            height: parent.height
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: Style.text
            font.family: Style.font
            font.pixelSize: 16
            font.weight: Font.Medium
            text: split.minus
        }
        Column {
            anchors.centerIn: parent

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                color: "#8b8fa8"
                font.family: Style.font
                font.pixelSize: 8
                font.weight: Font.Medium
                font.letterSpacing: 0.3
                text: split.label
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                color: Style.text
                font.family: Style.font
                font.pixelSize: 12
                font.weight: Font.Bold
                text: split.value
            }
        }
        Text {
            anchors.right: parent.right
            width: 22
            height: parent.height
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: Style.text
            font.family: Style.font
            font.pixelSize: 16
            font.weight: Font.Medium
            text: split.plus
        }
        MouseArea {
            id: minusMouse

            width: parent.width / 2 - 10
            height: parent.height
            onClicked: split.down()
            onPressAndHold: repeatTimer.start()
            onReleased: repeatTimer.stop()
        }
        MouseArea {
            x: parent.width / 2 - 10
            width: 20
            height: parent.height
            onClicked: split.middle()
        }
        MouseArea {
            id: plusMouse

            x: parent.width / 2 + 10
            width: parent.width / 2 - 10
            height: parent.height
            onClicked: split.up()
            onPressAndHold: repeatTimer.start()
            onReleased: repeatTimer.stop()
        }
        // Holding − or + repeats it
        Timer {
            id: repeatTimer

            interval: 120
            repeat: true
            onTriggered: minusMouse.pressed ? split.down() : (plusMouse.pressed ? split.up() : stop())
        }
    }

    Split {
        readonly property real pct: (rateRatio.value - 1) * 100

        x: root.colXm(1)
        label: "PITCH"
        value: Math.abs(pct) < 0.05 ? "±0" : (pct > 0 ? "+" : "") + pct.toFixed(1)
        onDown: root.pulse(rateDown)
        onUp: root.pulse(rateUp)
        // tap the value: back to the track's own tempo
        onMiddle: rate.value = 0
    }
    Split {
        readonly property int steps: Math.round(pitchAdjust.value)

        x: root.colXm(2)
        label: "KEY"
        value: steps === 0 ? "0" : (steps > 0 ? "+" : "") + steps
        warn: steps !== 0
        onDown: root.pulse(pitchDown)
        onUp: root.pulse(pitchUp)
        onMiddle: pitchAdjust.value = 0
    }
    Split {
        readonly property var sizes: [0.25, 0.5, 1, 2, 4, 8, 16, 32]

        x: root.colXm(3)
        label: "JUMP"
        value: Style.beatsText(jumpSize.value)
        minus: "‹"
        plus: "›"
        onDown: root.pulse(jumpBack)
        onUp: root.pulse(jumpForward)
        // tap the size: the next one (1/4 … 32)
        onMiddle: {
            let i = sizes.findIndex(v => Math.abs(v - jumpSize.value) < 0.001);
            jumpSize.value = sizes[(i + 1) % sizes.length];
        }
    }

    // SLIP: on = deck color. Letting go of a loop, roll or scratch goes back
    // to where the track would be.
    Rectangle {
        readonly property bool on: slip.value > 0

        x: root.colXm(4)
        width: root.pad
        height: root.height
        radius: root.radius
        color: on ? Qt.rgba(root.deckColor.r, root.deckColor.g, root.deckColor.b, 0.67) : (slipMouse.pressed ? Style.buttonPressed : Style.button)
        border.width: on ? 2 : 1
        border.color: on ? root.deckColor : Style.buttonBorder
        scale: slipMouse.pressed ? 0.96 : 1

        Text {
            anchors.centerIn: parent
            color: Style.text
            font.family: Style.font
            font.pixelSize: 12
            font.weight: Font.Bold
            text: "SLIP"
        }
        MouseArea {
            id: slipMouse

            anchors.fill: parent
            onClicked: slip.value = slip.value > 0 ? 0 : 1
        }
    }
}
// [AI-generated text, Claude (Anthropic) — end]
