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
    readonly property real knobWidth: Math.max(44, Math.min(72, (width - 4 * 8) / 3))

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
                    width: Math.max(48, Math.min(64, root.knobWidth))
                    height: 48
                    group: root.eqGroup
                    key: modelData.kill
                    mode: "toggle"
                    text: qsTr("KILL")
                    fontSize: 11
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
        spacing: Math.max(16, root.knobWidth * 0.6)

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
