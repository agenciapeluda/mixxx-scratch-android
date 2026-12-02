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
        height: 46
        radius: Style.radiusControl
        color: chipMouse.pressed ? Style.buttonPressed : Style.raised
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 6
            width: parent.width - 6
            horizontalAlignment: Text.AlignHCenter
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 8
            color: root.accent
            font.family: Style.font
            font.weight: Style.weightBold
            font.pixelSize: Style.textSmall
            text: root.modeNames[root.mode]
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 7
            spacing: 5

            Repeater {
                model: 2

                Rectangle {
                    required property int index

                    width: 5
                    height: 5
                    radius: 2.5
                    color: index === root.mode ? root.accent : Style.textDim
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

        y: modeChip.height + 8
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
