// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.32.10: the "Tono" tool of the deck panel: Samples, Key Shift and
// Pitch Play with big pads, and a strip below with the tone of the deck:
// - / + one semitone, the resulting shift, Reset and Igualar (sync key).
// [AI-generated text, Claude (Anthropic) — end]
import Mixxx 1.0 as Mixxx
import QtQuick

Item {
    id: root

    required property string group
    signal loadRequested(string group)

    readonly property var engine: Shots.keyPlayFor(root.group)
    readonly property int semitones: root.engine ? root.engine.semitones : 0
    readonly property color deckColor: Style.deckColor(root.group)

    Mixxx.ControlProxy {
        id: syncKey

        group: root.group
        key: "sync_key"
    }
    Mixxx.ControlProxy {
        id: quantizeControl

        group: root.group
        key: "quantize"
    }

    // Cutlab 1.33.1: one page, no scroll and nothing behind a gear. The
    // capture bank lives in DVS now (it depends on the audio input).

    SampleModePads {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: bottomBlock.top
        anchors.margins: Style.spaceSm
        anchors.bottomMargin: Style.spaceSm
        group: root.group
        spacing: 6
        onLoadRequested: group => root.loadRequested(group)
    }

    // Under the pads: the semitones (Key Shift, Pitch Play) and one row with
    // the loop of the note and the options
    Column {
        id: bottomBlock

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Style.spaceSm
        spacing: 4

        Row {
            id: strip

            width: bottomBlock.width
            height: 28
            spacing: 6
            visible: !!root.engine && root.engine.mode !== 0

            readonly property real cell: (width - 4 * spacing) / 5.5

            CLButton {
                width: strip.cell * 0.75
                height: 28
                text: "−"
                fontSize: 18
                onClicked: root.engine.setShift(Math.max(-12, root.semitones - 1))
            }
            Rectangle {
                width: strip.cell * 1.25
                height: 28
                radius: Style.radiusControl
                color: Style.raised
                border.width: 1
                border.color: root.semitones !== 0 ? root.deckColor : Style.buttonBorder

                Text {
                    anchors.centerIn: parent
                    width: parent.width - 8
                    horizontalAlignment: Text.AlignHCenter
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 9
                    color: Style.text
                    font.family: Style.font
                    font.pixelSize: Style.textTitle
                    font.capitalization: Font.AllUppercase
                    font.weight: Style.weightBold
                    text: (root.semitones > 0 ? "+" : root.semitones < 0 ? "−" : "") + Math.abs(root.semitones) + " st"
                }
            }
            CLButton {
                width: strip.cell * 0.75
                height: 28
                text: "+"
                fontSize: 18
                onClicked: root.engine.setShift(Math.min(12, root.semitones + 1))
            }
            CLButton {
                width: strip.cell
                height: 28
                text: qsTr("RESET")
                fontSize: 12
                enabled: root.semitones !== 0
                onClicked: root.engine.setShift(0)
            }
            CLButton {
                width: strip.cell
                height: 28
                text: qsTr("IGUAL")
                fontSize: 12
                onClicked: {
                    syncKey.value = 1;
                    syncKey.value = 0;
                }
            }
        }

        // Loop of the note (off, or 1, 2, 4, 8 beats) and the options
        Row {
            id: loopRow

            width: bottomBlock.width
            height: 28
            spacing: 4

            readonly property bool withOptions: !!root.engine && root.engine.mode !== 0
            readonly property real optionWidth: (width - 40 - 4 * 28 - 7 * spacing) / 3

            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: 40
                color: Style.textDim
                font.family: Style.font
                font.pixelSize: Style.textLabel
                font.capitalization: Font.AllUppercase
                font.weight: Style.weightStrong
                text: qsTr("LOOP")
            }
            Repeater {
                model: [1, 2, 4, 8]

                Rectangle {
                    required property int modelData
                    readonly property bool on: !!root.engine && root.engine.loopBeats === modelData

                    width: 28
                    height: 28
                    radius: Style.radiusControl
                    color: on ? Qt.darker(root.deckColor, 1.5) : Style.raised
                    border.width: on ? 2 : 1
                    border.color: on ? root.deckColor : Style.buttonBorder

                    Text {
                        anchors.centerIn: parent
                        color: parent.on ? Style.white : Style.text
                        font.family: Style.font
                        font.pixelSize: Style.textBody
                        font.capitalization: Font.AllUppercase
                        font.weight: Style.weightBold
                        text: String(parent.modelData)
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: if (root.engine) root.engine.setLoop(parent.on ? 0 : parent.modelData)
                    }
                }
            }
            Repeater {
                model: loopRow.withOptions ? [
                    {label: root.engine && root.engine.holdKeys ? qsTr("HOLD") : qsTr("LATCH"), on: !!root.engine && root.engine.holdKeys, kind: 0},
                    {label: root.engine && root.engine.tempoChanges ? qsTr("TEMPO") : qsTr("TEMPO"), on: !!root.engine && root.engine.tempoChanges, kind: 1},
                    {label: qsTr("QUANT"), on: quantizeControl.value > 0, kind: 2}
                ] : []

                Rectangle {
                    required property var modelData

                    width: loopRow.optionWidth
                    height: 28
                    radius: Style.radiusControl
                    color: modelData.on ? Qt.darker(root.deckColor, 1.5) : Style.raised
                    border.width: modelData.on ? 2 : 1
                    border.color: modelData.on ? root.deckColor : Style.buttonBorder

                    Text {
                        anchors.centerIn: parent
                        width: parent.width - 6
                        horizontalAlignment: Text.AlignHCenter
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: 8
                        color: modelData.on ? Style.white : Style.text
                        font.family: Style.font
                        font.pixelSize: Style.textSmall
                        font.weight: Style.weightStrong
                        font.capitalization: Font.AllUppercase
                        text: modelData.label
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (!root.engine) {
                                return;
                            }
                            if (modelData.kind === 0) {
                                root.engine.setHold(!root.engine.holdKeys);
                            } else if (modelData.kind === 1) {
                                root.engine.setTempoChanges(!root.engine.tempoChanges);
                            } else {
                                quantizeControl.value = quantizeControl.value > 0 ? 0 : 1;
                            }
                        }
                    }
                }
            }
        }
    }
}
