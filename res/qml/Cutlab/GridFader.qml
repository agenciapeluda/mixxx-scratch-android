// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.9: the FADER panel on the grid (phone, sideways). Side
// column: the same BPM/VOL strip as the main screen. Rows 1-2: AGUDOS ·
// MEDIOS · GRAVES · FILTRO. Rows 3-4: TRIM, SMART CFX (one 2x2 button that
// cycles) and the headphones CUE.
// [AI-generated text, Claude (Anthropic) — end]
import Mixxx 1.0 as Mixxx
import QtQuick

GridPanel {
    id: root

    readonly property string eqGroup: `[EqualizerRack1_${root.group}_Effect1]`
    readonly property var cfxNames: ["OFF", "ECO", "REVERB", "FLANGER"]
    readonly property int cfx: Math.round(smartCfx.value)

    Mixxx.ControlProxy {
        id: smartCfx

        group: "[Cutlab]"
        key: "smart_cfx"
    }
    Mixxx.ControlProxy {
        id: pfl

        group: root.group
        key: "pfl"
    }

    component KnobCell: Rectangle {
        id: knobCell

        property int col: 1
        property int row: 0
        property string knobGroup: ""
        property string knobKey: ""
        property string label: ""

        x: root.colX(col)
        y: root.rowY(row)
        width: root.colW(col, 1)
        height: root.rowH(2)
        radius: root.radius
        color: Style.button
        border.width: 1
        border.color: Style.buttonBorder

        CLKnob {
            anchors.fill: parent
            anchors.margins: 6
            proto: true
            group: knobCell.knobGroup
            key: knobCell.knobKey
            label: knobCell.label
            arcColor: root.deckColor
        }
    }

    // The side column: BPM / VOL and the level
    PitchStrip {
        x: root.colX(0)
        y: 0
        width: root.side
        height: root.height
        group: root.group
        mirrored: root.mirrored
        proto: true
    }

    KnobCell {
        col: 1
        knobGroup: root.eqGroup
        knobKey: "parameter3"
        label: qsTr("AGUDOS")
    }
    KnobCell {
        col: 2
        knobGroup: root.eqGroup
        knobKey: "parameter2"
        label: qsTr("MEDIOS")
    }
    KnobCell {
        col: 3
        knobGroup: root.eqGroup
        knobKey: "parameter1"
        label: qsTr("GRAVES")
    }
    KnobCell {
        col: 4
        knobGroup: `[QuickEffectRack1_${root.group}]`
        knobKey: "super1"
        label: qsTr("FILTRO")
    }
    KnobCell {
        col: 1
        row: 2
        knobGroup: root.group
        knobKey: "pregain"
        label: qsTr("TRIM")
    }

    // SMART CFX: one tap, the next effect of the filter knob (both decks)
    GridCell {
        panel: root
        col: 2
        row: 2
        colSpan: 2
        rowSpan: 2
        text: root.cfxNames[Math.max(0, Math.min(3, root.cfx))]
        sub: qsTr("SMART CFX")
        fontSize: 20
        // 1.33.12: the prototype: the value 20 bold, white on / grey off;
        // on, the border and a 3 px bar inside the foot in the deck color
        fontWeight: Font.Bold
        textColor: root.cfx > 0 ? "#ffffff" : "#8b8fa8"
        border.color: root.cfx > 0 ? root.deckColor : Style.buttonBorder

        Rectangle {
            visible: root.cfx > 0
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 1
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - 2 * parent.radius
            height: 3
            color: root.deckColor
        }
        onClicked: smartCfx.value = (root.cfx + 1) % root.cfxNames.length

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 12
            spacing: 2

            Repeater {
                model: root.cfxNames.length

                Rectangle {
                    required property int index

                    width: 3
                    height: 3
                    radius: 1.5
                    color: index === root.cfx ? root.deckColor : "#4a4c60"
                }
            }
        }
    }

    // CUE: the deck in the headphones
    GridCell {
        panel: root
        col: 4
        row: 2
        rowSpan: 2
        look: pfl.value > 0 ? "on" : ""
        // 1.33.12: the prototype: headphones 26x24 over "CUE" 12
        text: ""
        fontSize: 12

        Column {
            anchors.centerIn: parent
            spacing: 6

            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 26
                height: 24
                source: "icons/headphones.svg"
                sourceSize.width: 52
                sourceSize.height: 48
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                color: pfl.value > 0 ? "#ffffff" : Style.text
                font.family: Style.font
                font.pixelSize: 12
                font.weight: Font.Medium
                font.letterSpacing: 0.24
                text: "CUE"
            }
        }
        onClicked: pfl.value = pfl.value > 0 ? 0 : 1
    }
}
