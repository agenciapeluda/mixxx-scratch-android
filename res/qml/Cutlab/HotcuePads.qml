import Mixxx 1.0 as Mixxx
import QtQuick

// Hot cues of a deck (Cutlab 1.33.1): 8 pads per bank, A (1-8) and B
// (9-16). An empty pad shows "+" and sets the cue where the deck is; a set
// pad is filled with its color and shows its time; a tap jumps to it (and
// plays while held when stopped). Holding a set pad opens a row of colors
// and the button to clear it.
Item {
    id: root

    required property string group
    property int count: 8
    property real spacing: 6
    // Size of a color swatch: two rows of five that always fit the pads area
    readonly property real swatch: Math.max(22, Math.min(56, (grid.height - 3 * Math.max(4, Math.round(grid.height * 0.06))) / 2, (width - 6 * Math.max(4, Math.round(grid.height * 0.06))) / 5))
    property int columns: 4
    readonly property int rows: Math.ceil(count / columns)
    // 0: bank A, 1: bank B
    property int bank: 0
    // The cue whose colors are open, 0 if none
    property int picking: 0
    readonly property real barHeight: Math.max(30, Math.min(38, height * 0.16))
    readonly property real sampleRate: Math.max(8000, rate.value)
    readonly property var palette: ["#ffb547", "#ff4d5e", "#ff6fb5", "#2bd67b", "#00c2d8", "#4d8bff", "#8b85ff", "#ffe066"]

    function timeText(position) {
        // The position is in samples (two channels)
        const seconds = Math.max(0, position / 2 / root.sampleRate);
        const m = Math.floor(seconds / 60);
        const s = Math.floor(seconds % 60);
        return m + ":" + (s < 10 ? "0" : "") + s;
    }

    Mixxx.ControlProxy {
        id: rate

        group: root.group
        key: "track_samplerate"
    }

    // The bank: A and B
    Row {
        id: bankBar

        width: parent.width
        height: root.barHeight - 4
        spacing: root.spacing

        Repeater {
            model: [qsTr("BANCO A"), qsTr("BANCO B")]

            CLButton {
                required property int index
                required property string modelData

                width: (bankBar.width - bankBar.spacing) / 2
                height: bankBar.height
                radius: 8
                text: modelData
                fontSize: Math.max(10, Math.round(height * 0.38))
                highlighted: root.bank === index
                onClicked: {
                    root.bank = index;
                    root.picking = 0;
                }
            }
        }
    }

    Grid {
        id: grid

        y: root.barHeight
        width: parent.width
        height: parent.height - root.barHeight
        columns: root.columns
        rows: root.rows
        spacing: root.spacing

        Repeater {
            model: root.count

            Pad {
                id: pad

                required property int index
                readonly property int number: index + 1 + root.bank * 8
                readonly property bool isSet: status.value !== 0
                readonly property color cueColor: Style.cueColor(pad.number, colorControl.value)

                width: (grid.width - (root.columns - 1) * root.spacing) / root.columns
                height: (grid.height - (root.rows - 1) * root.spacing) / root.rows
                text: isSet ? root.timeText(position.value) : ""
                tag: isSet ? "" : "+"
                padColor: isSet ? cueColor : "transparent"
                color: isSet ? (pressed ? Qt.lighter(cueColor, 1.25) : Qt.darker(cueColor, 1.35)) : (pressed ? Style.buttonPressed : "#1f1e36")
                border.color: isSet ? cueColor : "#34344e"
                border.width: isSet ? 2 : 1

                onPressedDown: activate.value = 1
                onReleased: activate.value = 0
                onPressAndHold: {
                    activate.value = 0;
                    if (isSet) {
                        root.picking = number;
                    }
                }

                Mixxx.ControlProxy {
                    id: status

                    group: root.group
                    key: `hotcue_${pad.number}_status`
                }
                Mixxx.ControlProxy {
                    id: position

                    group: root.group
                    key: `hotcue_${pad.number}_position`
                }
                Mixxx.ControlProxy {
                    id: colorControl

                    group: root.group
                    key: `hotcue_${pad.number}_color`
                }
                Mixxx.ControlProxy {
                    id: activate

                    group: root.group
                    key: `hotcue_${pad.number}_activate`
                }
            }
        }
    }

    // The colors of a cue, and clear it
    Rectangle {
        id: picker

        anchors.fill: grid
        visible: root.picking > 0
        z: 5
        radius: 8
        color: "#f00b0a16"

        MouseArea {
            anchors.fill: parent
            onClicked: root.picking = 0
        }
        Mixxx.ControlProxy {
            id: pickColor

            group: root.group
            key: `hotcue_${Math.max(1, root.picking)}_color`
        }
        Mixxx.ControlProxy {
            id: pickClear

            group: root.group
            key: `hotcue_${Math.max(1, root.picking)}_clear`
        }
        Grid {
            anchors.centerIn: parent
            columns: 5
            spacing: Math.max(4, Math.round(picker.height * 0.06))

            Repeater {
                model: root.palette

                Rectangle {
                    required property string modelData

                    width: root.swatch
                    height: width
                    radius: width / 2
                    color: modelData
                    border.width: 2
                    border.color: "#ffffff"

                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            pickColor.value = Style.hexToRgb(parent.modelData);
                            root.picking = 0;
                        }
                    }
                }
            }
            // Clear
            Rectangle {
                width: root.swatch
                height: width
                radius: width / 2
                color: "#3a1c20"
                border.width: 2
                border.color: Style.danger

                Text {
                    anchors.centerIn: parent
                    color: Style.danger
                    font.pixelSize: parent.width * 0.5
                    font.weight: Font.Bold
                    text: "✕"
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        pickClear.value = 1;
                        pickClear.value = 0;
                        root.picking = 0;
                    }
                }
            }
        }
    }
}
