// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33: the Smart CFX tab of a deck's panel. Four big pads: the
// filter alone or the effect that goes with the filter knob (echo, reverb
// or flanger). The choice is shared by both decks (see SmartCfx.qml).
// [AI-generated text, Claude (Anthropic) — end]
import Mixxx 1.0 as Mixxx
import QtQuick

Item {
    id: root

    required property string group
    readonly property color deckColor: Style.deckColor(root.group)
    readonly property int choice: Math.round(smartCfx.value)

    Mixxx.ControlProxy {
        id: smartCfx

        group: "[Cutlab]"
        key: "smart_cfx"
    }

    Grid {
        id: grid

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: hint.top
        anchors.margins: Style.spaceSm
        columns: 2
        rows: 2
        spacing: 8

        Repeater {
            model: [qsTr("Solo filtro"), qsTr("Eco"), qsTr("Reverb"), qsTr("Flanger")]

            Pad {
                required property int index
                required property string modelData

                width: (grid.width - grid.spacing) / 2
                height: (grid.height - grid.spacing) / 2
                text: modelData
                tag: ""
                padColor: root.choice === index ? root.deckColor : "transparent"
                active: root.choice === index
                onClicked: smartCfx.value = index
            }
        }
    }
    Text {
        id: hint
        visible: false

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Style.spaceSm
        height: 36
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        wrapMode: Text.WordWrap
        color: Style.textSecondary
        font.family: Style.font
        font.pixelSize: Style.textSmall
        text: qsTr("La perilla de filtro suma el efecto cuanto más se aleja del centro.")
    }
}
