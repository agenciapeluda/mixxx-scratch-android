import Mixxx 1.0 as Mixxx
import QtQuick
import QtQuick.Controls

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
    readonly property var modeNames: ["BPM", "VOL"]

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

    // The chip: shows what the fader moves and opens the menu (VOL, range, key lock, reset)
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
            width: parent.width - 6
            horizontalAlignment: Text.AlignHCenter
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 8
            color: root.accent
            font.family: Style.font
            font.weight: Font.Bold
            font.pixelSize: 12
            text: root.modeNames[root.mode]
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 7
            spacing: 4

            Repeater {
                model: 3

                Rectangle {
                    width: 4
                    height: 4
                    radius: 2
                    color: Style.textDim
                }
            }
        }
        MouseArea {
            anchors.fill: parent
            onClicked: menu.opened ? menu.close() : menu.open()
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
        sourceComponent: root.mode === 1 ? volumeFader : tempoFader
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

    // The menu of the chip: what moves the fader, the range, the key lock and reset
    Popup {
        id: menu

        parent: Overlay.overlay
        // Placed when it opens, next to the chip: toward the waveforms
        onAboutToShow: {
            const p = root.mapToItem(parent, modeChip.x + (root.mirrored ? -menu.width - 8 : modeChip.width + 8), 0);
            menu.x = Math.round(Math.max(8, Math.min(parent.width - menu.width - 8, p.x)));
            menu.y = Math.round(Math.max(8, Math.min(parent.height - menu.height - 8, p.y)));
        }
        width: 260
        padding: 12
        modal: false
        closePolicy: Popup.CloseOnPressOutside | Popup.CloseOnEscape
        background: Rectangle {
            color: Style.panel
            radius: 12
            border.width: 1
            border.color: Style.buttonBorder
        }

        Column {
            spacing: Style.padGap
            width: menu.availableWidth

            // The fader: BPM or VOL
            Row {
                spacing: Style.padGap
                width: parent.width

                Repeater {
                    model: root.modeNames

                    CLButton {
                        required property int index
                        required property string modelData

                        width: (parent.width - Style.padGap) / 2
                        height: 48
                        radius: 10
                        text: modelData
                        highlighted: root.mode === index
                        onClicked: root.mode = index
                    }
                }
            }
            Text {
                color: Style.textDim
                font.family: Style.font
                font.pixelSize: 11
                text: qsTr("RANGO")
            }
            Grid {
                columns: 2
                spacing: Style.padGap
                width: parent.width

                Repeater {
                    model: root.ranges

                    CLButton {
                        required property real modelData

                        width: (parent.width - Style.padGap) / 2
                        height: 48
                        radius: 10
                        text: "±" + Math.round(modelData * 100)
                        highlighted: Math.abs(rateRange.value - modelData) < 0.001
                        onClicked: rateRange.value = modelData
                    }
                }
            }
            Row {
                spacing: Style.padGap
                width: parent.width

                CLButton {
                    width: (parent.width - Style.padGap) / 2
                    height: 48
                    radius: 10
                    text: keylock.value > 0 ? qsTr("♪ Key lock") : qsTr("♪ libre")
                    highlighted: keylock.value > 0
                    onClicked: keylock.value = keylock.value > 0 ? 0 : 1
                }
                CLButton {
                    width: (parent.width - Style.padGap) / 2
                    height: 48
                    radius: 10
                    text: qsTr("Reset")
                    onClicked: rate.parameter = 0.5
                }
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
        // RANGO and KEY use the whole column: nothing to nudge there
        visible: true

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
