import QtQuick

// Effects of a deck (Cutlab 1.33): one screen, one list of effects without
// repeats (rhythm and ambience, the ones that were in Manual too), the big
// XY surface to play the picked one, HOLD and the one shots. No more tabs
// Pad / Instant / Manual: every effect loads in the unit of the deck the
// same way (FxEngine), so all of them sound.
Item {
    id: root

    required property string group

    FxPad {
        anchors.fill: parent
        group: root.group
    }
}
