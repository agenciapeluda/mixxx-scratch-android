import Mixxx 1.0 as Mixxx
import QtQuick

// Thin, next to the dial: the level of the deck and one control that the chip
// on top passes through, one tap each: BPM (fader of the tempo), VOL (fader
// of the channel), RANGO (8, 16, 50 or 100 percent, big buttons) and KEY
// (key lock). Below it always - and + (nudge of the tempo, or the volume).
Item {
    id: root

    required property string group
    property bool mirrored: false
    // 0: tempo (BPM), 1: volume (VOL), 2: range of the tempo, 3: key lock
    property int mode: 0
    readonly property bool volumeMode: mode === 1
    readonly property var modeNames: ["BPM", "VOL", qsTr("RANGO"), "KEY"]

    readonly property real cell: Math.max(36, Math.min(48, root.width * 0.8))
    readonly property var ranges: [0.08, 0.16, 0.5, 1.0]
    readonly property color accent: Style.deckColor(root.group)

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

    // The chip: passes through BPM, VOL, RANGO and KEY with each tap
    Rectangle {
        id: modeChip

        x: root.bodyX
        y: 0
        width: root.bodyWidth
        height: 46
        radius: 10
        color: Style.raised
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 6
            color: root.accent
            font.family: Style.font
            font.weight: Font.Bold
            font.pixelSize: 12
            text: root.modeNames[root.mode]
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 6
            spacing: 4

            Repeater {
                model: 4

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
            anchors.fill: parent
            onClicked: root.mode = (root.mode + 1) % 4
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
        sourceComponent: root.mode === 0 ? tempoFader : (root.mode === 1 ? volumeFader : (root.mode === 2 ? rangePage : keyPage))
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

    Component {
        id: rangePage

        Column {
            spacing: 6

            Repeater {
                model: root.ranges

                Rectangle {
                    required property real modelData
                    readonly property bool on: Math.abs(rateRange.value - modelData) < 0.001

                    width: parent.width
                    height: Math.max(36, (faderLoader.height - 3 * 6) / 4)
                    radius: 10
                    color: on ? Style.activeFill : Style.raised
                    border.width: on ? 2 : 1
                    border.color: on ? Style.activeBorder : Qt.rgba(1, 1, 1, 0.14)

                    Text {
                        anchors.centerIn: parent
                        color: Style.text
                        font.family: Style.mono
                        font.weight: Font.Bold
                        font.pixelSize: 13
                        text: "±" + Math.round(parent.modelData * 100)
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: rateRange.value = parent.modelData
                    }
                }
            }
        }
    }
    Component {
        id: keyPage

        Rectangle {
            radius: 12
            color: keylock.value > 0 ? root.accent : Style.raised
            border.width: 2
            border.color: keylock.value > 0 ? root.accent : Qt.rgba(1, 1, 1, 0.14)

            Column {
                anchors.centerIn: parent
                spacing: 4

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    color: keylock.value > 0 ? Style.background : Style.text
                    font.family: Style.font
                    font.weight: Font.Bold
                    font.pixelSize: 26
                    text: "♪"
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    color: keylock.value > 0 ? Style.background : Style.textSecondary
                    font.family: Style.font
                    font.weight: Font.Bold
                    font.pixelSize: 10
                    text: keylock.value > 0 ? qsTr("LOCK") : qsTr("libre")
                }
            }
            MouseArea {
                anchors.fill: parent
                onClicked: keylock.value = keylock.value > 0 ? 0 : 1
            }
        }
    }

    // + and - under every page, one over the other: wide to hit
    Column {
        id: buttons

        x: root.bodyX
        width: root.bodyWidth
        anchors.bottom: parent.bottom
        spacing: 4

        Repeater {
            model: [1, -1]

            Rectangle {
                required property int modelData

                width: buttons.width
                height: Math.max(34, Math.min(42, root.cell))
                radius: 10
                color: nudgeMouse.pressed ? Style.buttonPressed : Style.raised
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.14)

                Text {
                    anchors.centerIn: parent
                    color: Style.text
                    font.family: Style.font
                    font.weight: Font.Bold
                    font.pixelSize: 22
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
}
