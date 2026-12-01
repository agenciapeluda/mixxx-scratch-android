import Mixxx 1.0 as Mixxx
import QtQuick

// Thin, next to the dial: the level of the deck and one fader that is the
// tempo (BPM) or the volume of the channel (VOL), chosen with the chip on
// top (Cutlab 1.33.1, like the pitch fader of Serato). Below it: - and +
// (nudge of the tempo, or of the volume), the range of the pitch fader
// (the +-16 button goes round 8, 16, 50 and 100 percent) and the key lock.
Item {
    id: root

    required property string group
    property bool mirrored: false
    // false: the fader is the tempo, true: the volume of the channel
    property bool volumeMode: false

    readonly property real cell: Math.max(22, Math.min(30, root.width * 0.62))
    readonly property var ranges: [0.08, 0.16, 0.5, 1.0]
    readonly property color accent: Style.deckColor(root.group)

    function stepRange() {
        let next = 0;
        for (let i = 0; i < ranges.length; ++i) {
            if (Math.abs(ranges[i] - rateRange.value) < 0.001) {
                next = (i + 1) % ranges.length;
            }
        }
        rateRange.value = ranges[next];
    }
    function nudge(direction) {
        if (root.volumeMode) {
            volume.parameter = Math.max(0, Math.min(1, volume.parameter + direction * 0.05));
        } else {
            rate.parameter = Math.max(0, Math.min(1, rate.parameter + direction * 0.01));
        }
    }

    Mixxx.ControlProxy {
        id: rate

        group: root.group
        key: "rate"
    }
    Mixxx.ControlProxy {
        id: rateRange

        group: root.group
        key: "rateRange"
    }
    Mixxx.ControlProxy {
        id: keylock

        group: root.group
        key: "keylock"
    }
    Mixxx.ControlProxy {
        id: volume

        group: root.group
        key: "volume"
    }

    VuBar {
        id: vu

        x: root.mirrored ? 0 : root.width - width
        width: Math.max(4, Math.round(root.width * 0.14))
        height: root.height - 8
        anchors.verticalCenter: parent.verticalCenter
        group: root.group
        segments: 14
    }

    readonly property real bodyX: root.mirrored ? vu.width + 2 : 0
    readonly property real bodyWidth: root.width - vu.width - 2

    // VOL | BPM
    Rectangle {
        id: modeChip

        x: root.bodyX
        y: 0
        width: root.bodyWidth
        height: 34
        radius: 10
        color: Style.raised
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)

        Column {
            anchors.centerIn: parent

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                color: root.volumeMode ? root.accent : Style.textSecondary
                font.family: Style.font
                font.weight: Font.Bold
                font.pixelSize: 10
                text: "VOL"
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                color: root.volumeMode ? Style.textSecondary : root.accent
                font.family: Style.font
                font.weight: Font.Bold
                font.pixelSize: 10
                text: "BPM"
            }
        }
        MouseArea {
            anchors.fill: parent
            onClicked: root.volumeMode = !root.volumeMode
        }
    }

    // The fader: tempo or volume
    Loader {
        id: faderLoader

        x: root.bodyX
        y: modeChip.height + 6
        width: root.bodyWidth
        height: buttons.y - y - 6
        // The control is chosen when it loads
        sourceComponent: root.volumeMode ? volumeFader : tempoFader
    }
    Component {
        id: tempoFader

        CLFader {
            group: root.group
            key: "rate"
            sensitivity: 0.5
            ticks: 5
            handleLength: width * 0.9
            handleThickness: Math.max(18, Math.min(26, faderLoader.height * 0.12))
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
            handleThickness: Math.max(18, Math.min(26, faderLoader.height * 0.12))
        }
    }

    // - + / +-16 and key lock
    Column {
        id: buttons

        x: root.bodyX
        width: root.bodyWidth
        anchors.bottom: parent.bottom
        spacing: 4

        Row {
            spacing: 2
            width: parent.width

            Repeater {
                model: [-1, 1]

                Rectangle {
                    required property int modelData

                    width: (buttons.width - 2) / 2
                    height: root.cell
                    radius: 8
                    color: nudgeMouse.pressed ? Style.buttonPressed : Style.raised
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.14)

                    Text {
                        anchors.centerIn: parent
                        color: Style.text
                        font.family: Style.font
                        font.weight: Font.Bold
                        font.pixelSize: 15
                        text: parent.modelData < 0 ? "−" : "+"
                    }
                    MouseArea {
                        id: nudgeMouse

                        anchors.fill: parent
                        onClicked: root.nudge(parent.modelData)
                    }
                }
            }
        }
        Row {
            spacing: 2
            width: parent.width

            Rectangle {
                width: (buttons.width - 2) * 0.6
                height: root.cell
                radius: 8
                color: rangeMouse.pressed ? Style.buttonPressed : Style.raised
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.14)
                opacity: root.volumeMode ? 0.4 : 1

                Text {
                    anchors.centerIn: parent
                    color: Style.text
                    font.family: Style.mono
                    font.weight: Font.Bold
                    font.pixelSize: 9
                    text: "±" + Math.round(rateRange.value * 100)
                }
                MouseArea {
                    id: rangeMouse

                    anchors.fill: parent
                    enabled: !root.volumeMode
                    onClicked: root.stepRange()
                }
            }
            Rectangle {
                width: (buttons.width - 2) * 0.4
                height: root.cell
                radius: 8
                color: keylock.value > 0 ? root.accent : Style.raised
                border.width: 1
                border.color: keylock.value > 0 ? root.accent : Qt.rgba(1, 1, 1, 0.14)

                Text {
                    anchors.centerIn: parent
                    color: keylock.value > 0 ? Style.background : Style.text
                    font.family: Style.font
                    font.weight: Font.Bold
                    font.pixelSize: 13
                    text: "♪"
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: keylock.value = keylock.value > 0 ? 0 : 1
                }
            }
        }
    }
}
