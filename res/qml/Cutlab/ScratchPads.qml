import QtQuick

// The Scratch pads of a deck (letsktch!): 4 slots of the track (1.33).
// - empty: keeps the place (from the beat before) and the beats, and plays
// - kept: jumps to its phrase and plays
// - playing: tap to leave (the track carries on from where it is)
// - hold to clear (SHIFT + pad on a controller)
// Cutlab 1.33.6: two equal rows, all of them a finger big. On top the beats
// of a new slot (1 2 4 8); below the four slots; on the right one tall key
// with the stem to scratch. Without stems the pads go gray with "Separar"
// (only the progress while it separates).
Item {
    id: root

    required property string group
    // LetsktchDeck of the deck
    required property var engine
    property real spacing: Style.padGap

    // The blink of the playing slot
    property bool blink: true

    Timer {
        interval: 260
        repeat: true
        running: root.visible && !!root.engine && root.engine.active
        onRunningChanged: root.blink = true
        onTriggered: root.blink = !root.blink
    }

    readonly property bool hasStems: !!root.engine && root.engine.hasStems
    // Cutlab 1.33.12: the 4 columns of the prototype. Top: the beats in 4
    // half keys over pads 1-2 and SCRATCHEAR <stem> over pads 3-4; below,
    // the 4 slots.
    readonly property real cellWidth: (width - 3 * spacing) / 4
    readonly property real halfWidth: (cellWidth - spacing) / 2
    readonly property real rowHeight: (height - spacing) / 2

    Item {
        id: pads

        anchors.fill: parent
        enabled: !!root.engine && root.engine.hasStems

        // ---- Beats of a new slot ----
        Repeater {
            model: [1, 2, 4, 8]

            Pad {
                required property int modelData
                required property int index

                x: Math.floor(index / 2) * (root.cellWidth + root.spacing) + (index % 2) * (root.halfWidth + root.spacing)
                y: 0
                width: root.halfWidth
                height: root.rowHeight
                large: true
                text: String(modelData)
                active: !!root.engine && root.engine.beats === modelData
                padColor: Style.deckColor(root.group)
                dimmed: !pads.enabled
                onClicked: root.engine.setBeats(modelData)
            }
        }
        // ---- The stem to scratch: one tall key ----
        Pad {
            id: stemKey

            x: 2 * (root.cellWidth + root.spacing)
            y: 0
            width: 2 * root.cellWidth + root.spacing
            height: root.rowHeight
            large: true
            tag: qsTr("Scratchear")
            text: (root.engine ? root.engine.stemName(root.engine.scratchStem || root.engine.stem) : "VOICE") + " ▾"
            padColor: Style.deckColor(root.group)
            dimmed: !pads.enabled
            onClicked: stemMenu.popup(stemKey, 0, stemKey.height)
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
        // ---- The 4 slots ----
        Repeater {
            model: 4

            Pad {
                id: pad

                required property int index
                readonly property var slot: root.engine ? root.engine.slots[index] : null
                readonly property int slotState: root.engine ? root.engine.slotState(index) : 0

                x: index * (root.cellWidth + root.spacing)
                y: root.rowHeight + root.spacing
                width: root.cellWidth
                height: root.rowHeight
                tag: String(index + 1)
                large: true
                text: pad.slot ? (pad.slot.b === 1 ? qsTr("1 tiempo") : qsTr("%1 tiempos").arg(pad.slot.b)) : "+"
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
