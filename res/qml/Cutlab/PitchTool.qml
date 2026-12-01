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
        id: shiftControl

        group: root.group
        key: "pitch_adjust"
    }

    SampleModePads {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: strip.top
        anchors.margins: 8
        anchors.bottomMargin: 6
        group: root.group
        spacing: 6
        onLoadRequested: group => root.loadRequested(group)
    }

    Row {
        id: strip

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 8
        height: 48
        spacing: 6

        readonly property real cell: (width - 4 * spacing) / 5.5

        CLButton {
            width: strip.cell * 0.75
            height: 48
            text: "−"
            fontSize: 20
            onClicked: shiftControl.value = Math.max(-12, root.semitones - 1)
        }
        Rectangle {
            width: strip.cell * 1.25
            height: 48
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
            height: 48
            text: "+"
            fontSize: 20
            onClicked: shiftControl.value = Math.min(12, root.semitones + 1)
        }
        CLButton {
            width: strip.cell
            height: 48
            text: qsTr("Reset")
            fontSize: 13
            enabled: root.semitones !== 0
            onClicked: shiftControl.value = 0
        }
        CLButton {
            width: strip.cell
            height: 48
            text: qsTr("Igualar")
            fontSize: 13
            onClicked: {
                syncKey.value = 1;
                syncKey.value = 0;
            }
        }
    }
}
