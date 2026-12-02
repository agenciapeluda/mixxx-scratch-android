import Mixxx 1.0 as Mixxx
import QtQuick

// EQ of one deck. Cutlab 1.33: high, mid and low with their kills on top;
// trim (gain) and filter at the bottom.
Item {
    id: root

    required property string group
    readonly property string eqGroup: `[EqualizerRack1_${group}_Effect1]`
    readonly property var bands: [
        {key: "parameter3", kill: "button_parameter3", label: qsTr("AGUDOS")},
        {key: "parameter2", kill: "button_parameter2", label: qsTr("MEDIOS")},
        {key: "parameter1", kill: "button_parameter1", label: qsTr("GRAVES")}
    ]
    // Cutlab 1.33.6: bigger knobs that fill the panel (as many as the
    // width and the two rows allow): 3 on top with their cut, 2 below
    readonly property real knobWidth: Math.max(44, Math.min(120, (width - 4 * 8) / 3 * 0.8, (height - 100 - Style.spaceSm) / 2))

    // High, mid and low
    Row {
        id: topRow

        anchors.top: parent.top
        anchors.topMargin: Style.spaceSm
        anchors.horizontalCenter: parent.horizontalCenter
        height: Math.min(root.height * 0.58, root.knobWidth + 18 + 8 + 48)
        spacing: Math.max(8, (root.width - 3 * root.knobWidth) / 4)

        Repeater {
            model: root.bands

            Column {
                required property var modelData

                spacing: 8

                CLKnob {
                    width: root.knobWidth
                    height: root.knobWidth + 18
                    group: root.eqGroup
                    key: modelData.key
                    label: modelData.label
                }
                CLControlButton {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.max(56, Math.min(96, root.knobWidth * 0.9))
                    height: 48
                    group: root.eqGroup
                    key: modelData.kill
                    mode: "toggle"
                    text: qsTr("Corte")
                    fontSize: 12
                    litColor: Style.danger
                }
            }
        }
    }
    // Trim and filter
    Row {
        anchors.top: topRow.bottom
        anchors.topMargin: Style.spaceSm
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Math.max(16, root.knobWidth * 0.9)

        CLKnob {
            width: root.knobWidth
            height: root.knobWidth + 18
            group: root.group
            key: "pregain"
            label: qsTr("TRIM")
            arcColor: "#8e8e93"
        }
        CLKnob {
            width: root.knobWidth
            height: root.knobWidth + 18
            group: `[QuickEffectRack1_${root.group}]`
            key: "super1"
            label: qsTr("FILTRO")
        }
    }
}
