import QtQuick

// The 8 pads of a deck (2 rows of 4) with the button that picks what they
// do, on the outer side: hot cues, loop rolls, samples, Scratch (letsktch!)
// or Stems. It shows the current mode; a tap goes to the next one. Narrow
// (upright), the same box is a tab over the pads.
Item {
    id: root

    required property string group
    property bool mirrored: false
    property bool compact: false
    // letsktch! of the main screen (Letsktch)
    property var letsktch: null
    // 0 hot cues, 1 loop rolls, 2 samples, 3 Scratch, 4 Stems, 5 DVS
    // [AI-generated text, Claude (Anthropic) — start]
    // (1.31: DVS added; samples have Key Shift and Pitch Play)
    // [AI-generated text, Claude (Anthropic) — end]
    property int mode: 0
    // Cutlab 1.32.0: 6 LETRA, the lyrics of the track
    // Cutlab 1.33.10: 8 PAD FX, the one shots (they left the FX panel)
    readonly property var modes: [qsTr("HOT CUE"), qsTr("ROLL"), qsTr("LOOP"), qsTr("SCRATCH"), qsTr("STEMS"), qsTr("DVS"), qsTr("LETRA"), qsTr("CAPTURA"), qsTr("PAD FX")]
    // Cutlab 1.33: the pages the button cycles: HOT CUE, ROLL, LOOP, SCRATCH,
    // STEMS and LETRA. DVS lives in the tools panel and the capture bank in
    // its Samples tab (a controller can still ask for them)
    // 1.33.10: PAD FX after LOOP, as in the prototype
    readonly property var order: [0, 1, 2, 8, 3, 4, 6]

    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.9: the grid of the phone: the mode button is the side
    // column (48 dp) and the pads are 77 dp with a 7 dp gutter. Left at -1,
    // the old sizes.
    // [AI-generated text, Claude (Anthropic) — end]
    property real pickerWidth: -1
    property real gutter: -1
    readonly property real gap: gutter > 0 ? gutter : 6
    // Cutlab 1.33.9 (grid): the side column carries two buttons, DVS over
    // the row of pads above and the mode of the pads beside the row below
    readonly property bool split: !compact && pickerWidth > 0
    property bool dvsOpen: false

    signal loadSampleRequested(string group)
    signal dvsRequested

    Rectangle {
        id: picker

        x: root.compact ? 0 : (root.mirrored ? root.width - width : 0)
        width: root.compact ? root.width : (root.pickerWidth > 0 ? root.pickerWidth : Math.round(Math.max(54, Math.min(84, root.width * 0.16))))
        y: root.split ? root.height - height : 0
        height: root.compact ? 26 : (root.split ? (root.height - root.gap) / 2 : root.height)
        radius: Style.radiusControl
        color: pickerMouse.pressed ? Style.buttonPressed : Style.raised

        // Sideways, like upright: a box with the current mode; a tap goes
        // to the next one
        Column {
            anchors.centerIn: parent
            width: picker.width - 8
            spacing: root.gutter > 0 ? root.gutter : Style.padGap
            visible: !root.compact

            Text {
                width: parent.width
                height: 18
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: Style.text
                font.family: Style.font
                font.pixelSize: Style.textSmall
                font.weight: Style.weightMedium
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 7
                elide: Text.ElideNone
                text: root.modes[root.mode]
            }
            // Where the mode is in the cycle
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 4

                Repeater {
                    model: root.order.length

                    Rectangle {
                        required property int index

                        width: 5
                        height: 5
                        radius: 2.5
                        color: root.order[index] === root.mode ? Style.text : Style.textDim
                        opacity: root.order[index] === root.mode ? 1 : 0.5
                    }
                }
            }
        }
        Text {
            anchors.centerIn: parent
            visible: root.compact
            color: Style.text
            font.family: Style.font
            font.pixelSize: Style.textLabel
            font.weight: Style.weightBold
            font.letterSpacing: 0.6
            text: root.modes[root.mode]
        }
        MouseArea {
            id: pickerMouse

            anchors.fill: parent
            onClicked: root.mode = root.order[(root.order.indexOf(root.mode) + 1) % root.order.length]
        }
    }

    CLButton {
        visible: root.split
        x: picker.x
        width: picker.width
        height: picker.height
        radius: Style.radiusControl
        icon: "scratch"
        iconSize: Math.min(22, height * 0.46)
        lit: root.dvsOpen
        onClicked: root.dvsRequested()
    }

    Item {
        id: pads

        x: root.compact ? 0 : (root.mirrored ? 0 : picker.width + root.gap)
        y: root.compact ? picker.height + 4 : 0
        width: root.compact ? root.width : root.width - picker.width - root.gap
        height: root.compact ? root.height - picker.height - 4 : root.height

        // No explanatory bar: the pads take the whole block
        readonly property bool framed: false
        Loader {
            anchors.fill: parent
            anchors.topMargin: pads.framed ? Style.padBar(parent.height) : 0
            sourceComponent: [cues, rolls, samples, scratch, stems, dvs, lyrics, capture, fxShots][Math.max(0, Math.min(8, root.mode))]
        }
        Component {
            id: cues

            HotcuePads {
                group: root.group
                spacing: root.gutter > 0 ? root.gutter : Style.padGap
            }
        }
        Component {
            id: rolls

            RollPads {
                group: root.group
                spacing: root.gutter > 0 ? root.gutter : Style.padGap
            }
        }
        Component {
            id: samples

            LoopPads {
                group: root.group
                spacing: root.gutter > 0 ? root.gutter : Style.padGap
            }
        }
        Component {
            id: scratch

            ScratchPads {
                group: root.group
                engine: root.letsktch ? root.letsktch.deckOf(root.group) : null
                spacing: root.gutter > 0 ? root.gutter : Style.padGap
            }
        }
        Component {
            id: fxShots

            FxShotPads {
                group: root.group
                spacing: root.gutter > 0 ? root.gutter : Style.padGap
            }
        }
        Component {
            id: capture

            CapturePads {
                group: root.group
            }
        }
        Component {
            id: lyrics

            LyricsPads {
                group: root.group
                spacing: root.gutter > 0 ? root.gutter : Style.padGap
            }
        }
        Component {
            id: dvs

            DvsPads {
                group: root.group
                spacing: root.gutter > 0 ? root.gutter : Style.padGap
            }
        }
        Component {
            id: stems

            StemPads {
                group: root.group
                spacing: root.gutter > 0 ? root.gutter : Style.padGap
            }
        }
    }
    // Live (passthrough): the pads would act on a track nobody hears
    // [AI-generated text, Claude (Anthropic) — start]
    // Only over the pads, never over the mode picker, and not in DVS mode:
    // THRU is turned off there
    // [AI-generated text, Claude (Anthropic) — end]
    LiveBlock {
        anchors.fill: pads
        group: root.group
        visible: live && root.mode !== 5 && root.mode !== 7
    }
}
