import QtQuick

// The Scratch pads of a deck (letsktch!): 4 slots of the track (1.33).
// - empty: keeps the place (from the beat before) and the beats, and plays
// - kept: jumps to its phrase and plays
// - playing: tap to leave (the track carries on from where it is)
// - hold to clear (SHIFT + pad on a controller)
// On top: the beats of a new slot and the stem to scratch, in one row or,
// narrow, in two. Without stems the header hides and the pads go gray with
// "Separar" (only the progress while it separates).
Item {
    id: root

    required property string group
    // LetsktchDeck of the deck
    required property var engine
    property real spacing: Style.padGap

    readonly property real headerHeight: Math.max(26, Math.min(32, root.height * 0.18))
    // The blink of the playing slot
    property bool blink: true

    Timer {
        interval: 260
        repeat: true
        running: root.visible && !!root.engine && root.engine.active
        onRunningChanged: root.blink = true
        onTriggered: root.blink = !root.blink
    }

    // ---- Tiempos [1 2 4 8] · Scratchear: Voz ▾ ----
    // One row when it fits the width of the deck, else two (Tiempos on top,
    // the stem below). Hidden when the track has no stems.
    readonly property bool hasStems: !!root.engine && root.engine.hasStems
    // 1.32.6: always one row, so the pads keep the height; narrow, without
    // the "Tiempos" label and with the short name of the stem
    readonly property bool twoRows: false
    readonly property bool narrow: root.width < 340
    readonly property real rowHeight: root.headerHeight

    Item {
        id: header

        width: parent.width
        height: !root.hasStems ? 0 : (root.twoRows ? root.rowHeight * 2 + 4 : root.rowHeight)
        visible: root.hasStems
        clip: true

        Row {
            id: beatsRow

            width: Math.min(header.width * 0.6, (beatsLabel.visible ? beatsLabel.implicitWidth + 6 : 0) + 4 * (Math.round(root.rowHeight * 1.2) + 6))
            height: root.rowHeight
            spacing: 6

            Text {
                id: beatsLabel

                visible: !root.narrow
                anchors.verticalCenter: parent.verticalCenter
                color: Style.textSecondary
                font.family: Style.font
                font.pixelSize: Style.textSmall
                text: qsTr("Tiempos")
            }
            Repeater {
                model: [1, 2, 4, 8]

                CLButton {
                    required property int modelData

                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(26, Math.min(Math.round(root.rowHeight * 1.4), (beatsRow.width - (beatsLabel.visible ? beatsLabel.implicitWidth + 6 : 0) - 6 * 4) / 4))
                    height: root.rowHeight - 4
                    radius: Style.radiusControl
                    text: String(modelData)
                    fontSize: 12
                    fontWeight: Style.weightBold
                    highlighted: root.engine && root.engine.beats === modelData
                    litColor: Style.deckColor(root.group)
                    onClicked: root.engine.setBeats(modelData)
                }
            }
        }
        CLButton {
            id: stemButton

            x: root.twoRows ? 0 : beatsRow.width + 8
            y: root.twoRows ? root.rowHeight + 4 + 2 : 2
            width: root.twoRows ? header.width : header.width - x
            height: root.rowHeight - 4
            radius: Style.radiusControl
            text: (root.narrow ? "%1 ▾" : qsTr("Scratchear: %1 ▾")).arg(root.engine ? root.engine.stemName(root.engine.scratchStem || root.engine.stem) : qsTr("Voz"))
            fontSize: 12
            fontWeight: Style.weightStrong
            onClicked: stemMenu.popup(stemButton, 0, stemButton.height)
        }
    }
    CLMenu {
        id: stemMenu

        Repeater {
            model: root.engine ? root.engine.stemLabels : []

            CLMenuItem {
                required property string modelData

                text: (root.engine.scratchStem === modelData ? "✓  " : "    ") + root.engine.stemName(modelData)
                onTriggered: root.engine.setStem(modelData)
            }
        }
    }

    // ---- The 8 slots ----
    Grid {
        id: pads

        y: header.height > 0 ? header.height + root.spacing : 0
        width: parent.width
        height: parent.height - y
        columns: 4
        rows: 1
        spacing: root.spacing
        enabled: !!root.engine && root.engine.hasStems

        Repeater {
            // Cutlab 1.33: 4 big slots
            model: 4

            Pad {
                id: pad

                required property int index
                readonly property var slot: root.engine ? root.engine.slots[index] : null
                readonly property int slotState: root.engine ? root.engine.slotState(index) : 0

                width: (pads.width - (pads.columns - 1) * pads.spacing) / pads.columns
                height: (pads.height - (pads.rows - 1) * pads.spacing) / pads.rows
                tag: String(index + 1)
                large: true
                text: pad.slot ? (pad.slot.b === 1 ? qsTr("1 tiempo") : qsTr("%1 tiempos").arg(pad.slot.b)) : ""
                detail: pad.slotState === 2 && root.engine.beatPending ? qsTr("cargando…") : ""
                padColor: pad.slotState > 0 ? Style.deckColor(root.group) : "transparent"
                active: pad.slotState === 2 && root.blink
                dimmed: !pads.enabled

                onClicked: root.engine.press(index)
                onPressAndHold: root.engine.clear(index)
            }
        }
    }

    StemsMissing {
        anchors.fill: pads
        visible: !!root.engine && !root.engine.hasStems
        group: root.group
    }
}
