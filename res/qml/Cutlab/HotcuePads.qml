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
    property real spacing: Style.padGap
    // Size of a color swatch: two rows of five that always fit the pads area
    readonly property real swatch: Math.max(22, Math.min(56, (grid.height - 3 * Math.max(4, Math.round(grid.height * 0.06))) / 2, (width - 6 * Math.max(4, Math.round(grid.height * 0.06))) / 5.8))
    property int columns: 4
    readonly property int rows: Math.ceil(count / columns)
    // 0: bank A, 1: bank B
    property int bank: 0
    // The cue whose colors are open, 0 if none
    property int picking: 0
    readonly property real barHeight: Style.padBar(height)
    readonly property real sampleRate: Math.max(8000, rate.value)
    readonly property var swatchColors: [Style.warning, Style.danger, Style.huePink, Style.ok, Style.deck2, Style.hueBlue, Style.deck1, Style.hueYellow]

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

    property bool editing: false
    property string autoLabel: qsTr("AUTO")
    onEditingChanged: root.picking = 0

    Mixxx.ControlProxy {
        id: duration

        group: root.group
        key: "duration"
    }
    Timer {
        id: autoReset

        interval: 1600
        onTriggered: root.autoLabel = qsTr("AUTO")
    }

    // Cues from the structure of the track (intro, breaks, drops, outro),
    // into the empty pads of this bank
    function autoCues() {
        const sections = Mixxx.Cutlab.sections(root.group);
        const first = Mixxx.Cutlab.firstBeat(root.group);
        const marks = [];
        for (let i = 0; i < sections.length; ++i) {
            const type = sections[i].type;
            if (type === "pause") {
                continue;
            }
            let seconds = sections[i].start * duration.value;
            if (type === "intro" && first >= 0) {
                seconds = first;
            }
            marks.push({seconds: seconds, color: type === "intro" ? Style.deck2 : (type === "drop" ? Style.danger : (type === "outro" ? Style.deck1 : Style.hueYellow))});
        }
        marks.sort((a, b) => a.seconds - b.seconds);
        if (marks.length === 0 || duration.value <= 0) {
            root.autoLabel = qsTr("SIN DATOS");
            autoReset.restart();
            return;
        }
        let used = 0;
        for (let k = 0; k < root.count && used < marks.length; ++k) {
            const pad = repeater.itemAt(k);
            if (pad && !pad.isSet) {
                pad.assign(Math.round(marks[used].seconds * root.sampleRate * 2), marks[used].color);
                used += 1;
            }
        }
        root.autoLabel = used + " ✓";
        autoReset.restart();
    }

    // Bank A / B, automatic cues and the edit mode (color, clear)
    Row {
        id: bankBar

        readonly property real unit: (width - 3 * spacing) / 5

        width: parent.width
        height: root.barHeight - 4
        spacing: root.spacing

        Repeater {
            model: ["A", "B"]

            CLButton {
                required property int index
                required property string modelData

                width: bankBar.unit
                height: bankBar.height
                radius: Style.radiusControl
                text: modelData
                highlighted: root.bank === index
                onClicked: {
                    root.bank = index;
                    root.picking = 0;
                }
            }
        }
        CLButton {
            width: bankBar.unit * 2
            height: bankBar.height
            radius: Style.radiusControl
            text: root.autoLabel
            fontSize: 12
            onClicked: root.autoCues()
        }
        CLButton {
            width: bankBar.unit
            height: bankBar.height
            radius: Style.radiusControl
            icon: "pencil"
            iconSize: Math.min(20, bankBar.height * 0.5)
            lit: root.editing
            litColor: Style.neutral
            onClicked: root.editing = !root.editing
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
            id: repeater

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
                padColor: isSet ? cueColor : "transparent"
                color: isSet ? (pressed ? Qt.lighter(cueColor, 1.25) : Qt.darker(cueColor, 1.35)) : (pressed ? Style.buttonPressed : "#1f1e36")
                border.color: isSet ? cueColor : "#34344e"
                border.width: isSet ? 2 : 1

                tag: isSet ? (root.editing ? qsTr("editar") : "") : "+"
                // While editing a set pad does not jump: a tap opens its
                // colors and the clear button
                onPressedDown: {
                    if (!(root.editing && isSet)) {
                        activate.value = 1;
                    }
                }
                onReleased: activate.value = 0
                onClicked: {
                    if (root.editing && isSet) {
                        root.picking = number;
                    }
                }
                onPressAndHold: {
                    activate.value = 0;
                    if (isSet) {
                        root.picking = number;
                    }
                }

                function assign(samples, hex) {
                    position.value = samples;
                    colorControl.value = Style.hexToRgb(hex);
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
        radius: Style.radiusControl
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
        // Squares, not circles; clearing is its own big red button on the
        // side, easy to hit with a finger
        Row {
            anchors.centerIn: parent
            spacing: Math.max(6, Math.round(picker.height * 0.08))

            Grid {
                columns: 4
                spacing: Math.max(4, Math.round(picker.height * 0.06))

                Repeater {
                    model: root.swatchColors

                    Rectangle {
                        required property string modelData

                        width: root.swatch
                        height: width
                        radius: Style.radiusControl
                        color: modelData
                        border.width: 2
                        border.color: Style.white

                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                pickColor.value = Style.hexToRgb(parent.modelData);
                                root.picking = 0;
                            }
                        }
                    }
                }
            }
            // Clear
            Rectangle {
                width: Math.round(root.swatch * 1.8)
                height: root.swatch * 2 + Math.max(4, Math.round(picker.height * 0.06))
                radius: Style.radiusControl
                color: Style.danger
                border.width: 2
                border.color: Style.white

                Column {
                    anchors.centerIn: parent
                    spacing: 4

                    Image {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.max(18, root.swatch * 0.6)
                        height: width
                        source: "icons/close.svg"
                        sourceSize.width: 96
                        sourceSize.height: 96
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: Style.white
                        font.family: Style.font
                        font.pixelSize: Math.max(11, root.swatch * 0.3)
                        font.weight: Style.weightBold
                        text: qsTr("Borrar")
                    }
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
