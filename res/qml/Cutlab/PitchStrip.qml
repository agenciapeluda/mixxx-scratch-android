import Mixxx 1.0 as Mixxx
import QtQuick

// Cutlab 1.33.5: thin, next to the dial. Top: a chip that switches what the
// fader moves (BPM or VOL). Middle: the fader and, apart from it, the stereo
// level meter of the deck (left and right). The fader takes all the height
// that is left: a long throw to play with the thumb, no + / - buttons and no
// menus.
Item {
    id: root

    required property string group
    property bool mirrored: false
    // 0: tempo (BPM), 1: volume (VOL)
    property int mode: 0
    readonly property bool volumeMode: mode === 1
    readonly property var modeNames: ["BPM", "VOL"]
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.12 (grid): the side strip of the prototype exactly: a 4 px
    // track on the outer side (deck color fill in VOL), 6x1 ticks on both
    // sides, a round 20 px white knob with a 12x2 line, and on the inner side
    // a two column meter of 16 segments (green, amber from 12, red from 14)
    property bool proto: false
    readonly property real k: root.width / 48
    function px(x, w) {
        return root.mirrored ? root.width - (x + w) * root.k : x * root.k;
    }
    // [AI-generated text, Claude (Anthropic) — end]

    readonly property color accent: Style.deckColor(root.group)
    readonly property real vuWidth: Math.max(4, Math.round(root.width * 0.11))
    // The meter: two bars (left and right) a little apart
    readonly property real vuBlock: root.vuWidth * 2 + 2
    // Clear space between the fader and the meter
    readonly property real separation: Math.max(6, Math.round(root.width * 0.16))
    readonly property real faderWidth: root.width - root.vuBlock - root.separation

    Mixxx.ControlProxy {
        id: rate

        group: root.group
        key: "rate"
    }
    Mixxx.ControlProxy {
        id: volume

        group: root.group
        key: "volume"
    }

    // The chip: one tap passes from BPM to VOL and back
    Rectangle {
        id: modeChip

        width: root.width
        // Cutlab 1.33.12: .bpmchip of the prototype: 41 high, #14152a with a
        // #2a2c48 border; the name (11 px bold) over the dots, 6 apart
        height: 41
        radius: Style.radiusControl
        color: chipMouse.pressed ? Style.buttonPressed : "#14152a"
        border.width: 1
        border.color: "#2a2c48"

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: (parent.height - 11 - 6 - 4) / 2 - 2
            width: parent.width - 6
            horizontalAlignment: Text.AlignHCenter
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 8
            color: root.accent
            font.family: Style.font
            font.weight: Style.weightBold
            font.pixelSize: 11
            text: root.modeNames[root.mode]
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: (parent.height - 11 - 6 - 4) / 2
            spacing: 4

            Repeater {
                model: 2

                Rectangle {
                    required property int index

                    width: 4
                    height: 4
                    radius: 2
                    color: index === root.mode ? root.accent : "#5a5c70"
                }
            }
        }
        MouseArea {
            id: chipMouse

            anchors.fill: parent
            onClicked: root.mode = root.mode === 0 ? 1 : 0
        }
    }

    // The middle: fader and meter, with a clear gap between them
    Item {
        id: middle

        y: modeChip.height + (root.proto ? 7 : 8)
        visible: !root.proto
        width: root.width
        // The whole rest of the strip: a long throw for the finger
        height: root.height - y

        Loader {
            id: faderLoader

            x: root.mirrored ? root.vuBlock + root.separation : 0
            width: root.faderWidth
            height: parent.height
            sourceComponent: root.mode === 1 ? volumeFader : tempoFader
        }
        Row {
            x: root.mirrored ? 0 : root.width - root.vuBlock
            width: root.vuBlock
            height: parent.height
            spacing: 2

            VuBar {
                width: root.vuWidth
                height: parent.height
                group: root.group
                key: "vu_meter_left"
                segments: 14
            }
            VuBar {
                width: root.vuWidth
                height: parent.height
                group: root.group
                key: "vu_meter_right"
                segments: 14
            }
        }
    }

    // [AI-generated text, Claude (Anthropic) — start]
    Item {
        id: protoStrip

        readonly property real sh: height
        readonly property real v: root.volumeMode ? volume.parameter : rate.parameter
        readonly property real ky: 6 + (sh - 12) * (1 - v)

        visible: root.proto
        y: modeChip.height + 7
        width: root.width
        height: root.height - y

        Mixxx.ControlProxy {
            id: vuLeft

            group: root.group
            key: "vu_meter_left"
        }
        Mixxx.ControlProxy {
            id: vuRight

            group: root.group
            key: "vu_meter_right"
        }

        // Track and, in VOL, the level in the deck color from the bottom
        Rectangle {
            x: root.px(12, 4)
            width: 4 * root.k
            height: protoStrip.sh
            radius: 2
            color: "#1d1f33"
        }
        Rectangle {
            visible: root.volumeMode
            x: root.px(12, 4)
            y: protoStrip.sh * (1 - protoStrip.v)
            width: 4 * root.k
            height: protoStrip.sh * protoStrip.v
            radius: 2
            color: root.accent
        }
        Repeater {
            model: 5

            Item {
                required property int index

                Rectangle {
                    x: root.px(4, 6)
                    y: 6 + index * (protoStrip.sh - 12) / 4
                    width: 6 * root.k
                    height: 1
                    color: "#3b3e5a"
                }
                Rectangle {
                    x: root.px(18, 6)
                    y: 6 + index * (protoStrip.sh - 12) / 4
                    width: 6 * root.k
                    height: 1
                    color: "#3b3e5a"
                }
            }
        }
        // The knob
        Rectangle {
            x: root.px(4, 20)
            y: protoStrip.ky - 10 * root.k
            width: 20 * root.k
            height: width
            radius: width / 2
            color: "#e6e7ee"
            border.width: protoMouse.pressed ? 2 : 1
            border.color: "#ffffff"

            Rectangle {
                anchors.centerIn: parent
                width: 12 * root.k
                height: 2
                radius: 1
                color: "#8a8ca0"
            }
        }
        // The meter: 16 segments, 2 apart, two columns 5 wide, 7 apart
        Repeater {
            model: 32

            Rectangle {
                required property int index
                readonly property int col: index % 2
                readonly property int seg: Math.floor(index / 2)
                // 0 is the bottom segment
                readonly property int level: 15 - seg
                readonly property real segH: (protoStrip.sh - 15 * 2) / 16
                readonly property real lvl: (col === 0 ? vuLeft.parameter : vuRight.parameter) * 16
                readonly property bool lit: level < Math.round(lvl)

                x: root.px(48 - 18 + col * 7, 5)
                y: seg * (segH + 2)
                width: 5 * root.k
                height: segH
                radius: 1
                color: !lit ? "#1f2133" : (level >= 14 ? "#e0485c" : (level >= 12 ? "#e7a23c" : "#3cc36a"))
            }
        }
        MouseArea {
            id: protoMouse

            property real startParameter: 0
            property real startY: 0

            // The fader side only; the meter does not take touches
            x: root.px(0, 28)
            width: 28 * root.k
            height: parent.height
            preventStealing: true
            onPressed: m => {
                startParameter = root.volumeMode ? volume.parameter : rate.parameter;
                startY = m.y;
            }
            onPositionChanged: m => {
                if (!pressed) {
                    return;
                }
                const delta = -(m.y - startY) / Math.max(1, protoStrip.sh - 12) * (root.volumeMode ? 1 : 0.5);
                const value = Math.max(0, Math.min(1, startParameter + delta));
                if (root.volumeMode) {
                    volume.parameter = value;
                } else {
                    rate.parameter = value;
                }
            }
            onDoubleClicked: root.volumeMode ? volume.reset() : rate.reset()
        }
    }
    // [AI-generated text, Claude (Anthropic) — end]
    Component {
        id: tempoFader

        CLFader {
            group: root.group
            key: "rate"
            sensitivity: 0.5
            ticks: 5
            handleLength: width * 0.9
            handleThickness: Math.max(22, Math.min(32, faderLoader.height * 0.12))
        }
    }
    Component {
        id: volumeFader

        CLFader {
            group: root.group
            key: "volume"
            sensitivity: 1
            ticks: 5
            handleLength: width * 0.9
            handleThickness: Math.max(22, Math.min(32, faderLoader.height * 0.12))
        }
    }
}
