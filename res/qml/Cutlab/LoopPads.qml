// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33: the LOOP pad mode of a deck. 8 big pads: top row loops of 1,
// 2, 4 and 8 beats (tap to start, tap again to leave); bottom row IN, OUT,
// halve and double. Locked while letsktch! plays on the deck (its roll is
// a loop). Rolls have their own pad mode.
// [AI-generated text, Claude (Anthropic) — end]
import Mixxx 1.0 as Mixxx
import QtQuick

Grid {
    id: root

    required property string group
    property real spacing: 4
    readonly property color deckColor: Style.deckColor(root.group)
    readonly property bool locked: scratchActive.value > 0
    readonly property bool looping: loopEnabled.value > 0
    readonly property real size: beatloopSize.value

    columns: 4
    rows: 2
    enabled: !root.locked
    opacity: enabled ? 1 : 0.35

    Mixxx.ControlProxy {
        id: scratchActive

        group: "[Cutlab]"
        key: `scratch_active${root.group === "[Channel2]" ? 2 : 1}`
    }
    Mixxx.ControlProxy {
        id: loopEnabled

        group: root.group
        key: "loop_enabled"
    }
    Mixxx.ControlProxy {
        id: beatloopSize

        group: root.group
        key: "beatloop_size"
    }
    Mixxx.ControlProxy {
        id: loopIn

        group: root.group
        key: "loop_in"
    }
    Mixxx.ControlProxy {
        id: loopOut

        group: root.group
        key: "loop_out"
    }
    Mixxx.ControlProxy {
        id: loopHalve

        group: root.group
        key: "loop_halve"
    }
    Mixxx.ControlProxy {
        id: loopDouble

        group: root.group
        key: "loop_double"
    }
    Mixxx.ControlProxy {
        id: beatloopToggle

        group: root.group
        key: "beatloop_4_toggle"
    }

    Repeater {
        model: [
            {label: "1", beats: 1},
            {label: "2", beats: 2},
            {label: "4", beats: 4},
            {label: "8", beats: 8},
            {label: "IN", kind: "in"},
            {label: "OUT", kind: "out"},
            {label: "½", kind: "halve"},
            {label: "×2", kind: "double"}
        ]

        Pad {
            required property var modelData
            readonly property bool sized: modelData.beats !== undefined

            width: (root.width - (root.columns - 1) * root.spacing) / root.columns
            height: (root.height - (root.rows - 1) * root.spacing) / root.rows
            text: modelData.label
            tag: ""
            padColor: sized && root.looping && Math.abs(root.size - modelData.beats) < 0.001 ? root.deckColor : "transparent"
            active: sized && root.looping && Math.abs(root.size - modelData.beats) < 0.001

            onPressedDown: {
                if (sized) {
                    beatloopToggle.key = `beatloop_${modelData.beats}_toggle`;
                    beatloopToggle.value = 1;
                    beatloopToggle.value = 0;
                } else if (modelData.kind === "in") {
                    loopIn.value = 1;
                } else if (modelData.kind === "out") {
                    loopOut.value = 1;
                } else if (modelData.kind === "halve") {
                    loopHalve.value = 1;
                    loopHalve.value = 0;
                } else {
                    loopDouble.value = 1;
                    loopDouble.value = 0;
                }
            }
            onReleased: {
                if (modelData.kind === "in") {
                    loopIn.value = 0;
                } else if (modelData.kind === "out") {
                    loopOut.value = 0;
                }
            }
        }
    }
}
