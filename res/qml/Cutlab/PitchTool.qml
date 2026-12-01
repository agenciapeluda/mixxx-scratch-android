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

    // Cutlab 1.33.1: two pages, the tone (samples, Key Shift, Pitch Play) and
    // the capture bank. When the panel is short it scrolls, so the pads keep
    // a size to touch (1.33.0 squashed them to thin bars).
    property bool captureView: false
    property bool showOptions: false

    Flickable {
        id: scroller

        anchors.fill: parent
        contentWidth: width
        contentHeight: page.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        interactive: contentHeight > height + 12

        Item {
            id: page

            width: scroller.width
            height: Math.max(root.height, root.captureView ? 0 : (root.engine && root.engine.mode !== 0 ? 268 : 232))

    // Cutlab 1.33: two pages, the tone (samples, Key Shift, Pitch Play) and
    // the capture bank

    Row {
        id: pageSwitch

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 8
        height: 40
        spacing: 6

        Repeater {
            model: [qsTr("Tono"), qsTr("Captura")]

            Rectangle {
                required property int index
                required property string modelData
                readonly property bool on: root.captureView === (index === 1)

                width: (pageSwitch.width - 2 * pageSwitch.spacing - gear.width) / 2
                height: 40
                radius: 10
                color: on ? Qt.darker(root.deckColor, 1.5) : Style.raised
                border.width: on ? 2 : 1
                border.color: on ? root.deckColor : Style.buttonBorder

                Text {
                    anchors.centerIn: parent
                    color: parent.on ? "#ffffff" : Style.text
                    font.family: Style.font
                    font.pixelSize: 14
                    font.weight: Font.Bold
                    text: parent.modelData
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: root.captureView = parent.index === 1
                }
            }
        }
        // Mantener / Enganchar, Tempo fijo, Cuantizar: behind this button
        Rectangle {
            id: gear

            width: 48
            height: 40
            radius: 10
            visible: !root.captureView && !!root.engine && root.engine.mode !== 0
            color: root.showOptions ? Qt.darker(root.deckColor, 1.5) : Style.raised
            border.width: root.showOptions ? 2 : 1
            border.color: root.showOptions ? root.deckColor : Style.buttonBorder

            Text {
                anchors.centerIn: parent
                color: Style.text
                font.pixelSize: 18
                text: "⚙"
            }
            MouseArea {
                anchors.fill: parent
                onClicked: root.showOptions = !root.showOptions
            }
        }
    }
    CapturePads {
        anchors.top: pageSwitch.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 8
        group: root.group
        visible: root.captureView
    }

    SampleModePads {
        anchors.top: pageSwitch.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: bottomBlock.top
        anchors.margins: 8
        anchors.bottomMargin: 6
        visible: !root.captureView
        group: root.group
        spacing: 6
        onLoadRequested: group => root.loadRequested(group)
    }

    // The controls under the pads: the loop of the note, the options (behind
    // the gear) and, for Key Shift and Pitch Play, the semitones
    Column {
        id: bottomBlock

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 8
        spacing: 6

    // Loop of the note: off, or 1, 2, 4, 8 beats
    Row {
        id: loopRow

        width: bottomBlock.width

        height: 34
        spacing: 6
        visible: !root.captureView

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: 52
            color: Style.textDim
            font.family: Style.font
            font.pixelSize: 12
            font.weight: Font.DemiBold
            text: qsTr("LOOP")
        }
        Repeater {
            model: [1, 2, 4, 8]

            Rectangle {
                required property int modelData
                readonly property bool on: !!root.engine && root.engine.loopBeats === modelData

                width: (loopRow.width - 52 - 4 * loopRow.spacing) / 4
                height: 34
                radius: 10
                color: on ? Qt.darker(root.deckColor, 1.5) : Style.raised
                border.width: on ? 2 : 1
                border.color: on ? root.deckColor : Style.buttonBorder

                Text {
                    anchors.centerIn: parent
                    color: parent.on ? "#ffffff" : Style.text
                    font.family: Style.font
                    font.pixelSize: 14
                    font.weight: Font.Bold
                    text: String(parent.modelData)
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: if (root.engine) root.engine.setLoop(parent.on ? 0 : parent.modelData)
                }
            }
        }
    }
    // Mantener / Enganchar, Tempo fijo / cambia, Cuantizar
    Row {
        id: options

        width: bottomBlock.width

        height: 34
        spacing: 6
        visible: !root.captureView && root.showOptions && !!root.engine && root.engine.mode !== 0

        Repeater {
            model: [
                {label: root.engine && root.engine.holdKeys ? qsTr("Mantener") : qsTr("Enganchar"), on: !!root.engine && root.engine.holdKeys, kind: 0},
                {label: root.engine && root.engine.tempoChanges ? qsTr("Tempo cambia") : qsTr("Tempo fijo"), on: !!root.engine && root.engine.tempoChanges, kind: 1},
                {label: qsTr("Cuantizar"), on: quantizeControl.value > 0, kind: 2}
            ]

            Rectangle {
                required property var modelData

                width: (options.width - 2 * options.spacing) / 3
                height: 34
                radius: 10
                color: modelData.on ? Qt.darker(root.deckColor, 1.5) : Style.raised
                border.width: modelData.on ? 2 : 1
                border.color: modelData.on ? root.deckColor : Style.buttonBorder

                Text {
                    anchors.centerIn: parent
                    width: parent.width - 8
                    horizontalAlignment: Text.AlignHCenter
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 9
                    color: modelData.on ? "#ffffff" : Style.text
                    font.family: Style.font
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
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

    Row {
        id: strip

        width: bottomBlock.width

        height: 34
        spacing: 6
        visible: !root.captureView && !!root.engine && root.engine.mode !== 0

        readonly property real cell: (width - 4 * spacing) / 5.5

        CLButton {
            width: strip.cell * 0.75
            height: 34
            text: "−"
            fontSize: 20
            onClicked: root.engine.setShift(Math.max(-12, root.semitones - 1))
        }
        Rectangle {
            width: strip.cell * 1.25
            height: 34
            radius: 10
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
                font.pixelSize: 16
                font.weight: Font.Bold
                text: (root.semitones > 0 ? "+" : root.semitones < 0 ? "−" : "") + Math.abs(root.semitones) + " st"
            }
        }
        CLButton {
            width: strip.cell * 0.75
            height: 34
            text: "+"
            fontSize: 20
            onClicked: root.engine.setShift(Math.min(12, root.semitones + 1))
        }
        CLButton {
            width: strip.cell
            height: 34
            text: qsTr("Reset")
            fontSize: 13
            enabled: root.semitones !== 0
            onClicked: root.engine.setShift(0)
        }
        CLButton {
            width: strip.cell
            height: 34
            text: qsTr("Igualar")
            fontSize: 13
            onClicked: {
                syncKey.value = 1;
                syncKey.value = 0;
            }
        }
    }
    }
        }
    }
}
