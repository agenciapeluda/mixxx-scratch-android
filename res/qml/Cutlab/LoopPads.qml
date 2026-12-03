// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33: the LOOP pad mode of a deck. 8 big pads: top row loops of 1,
// 2, 4 and 8 beats (tap to start, tap again to leave); bottom row IN / OUT
// (one pad: the first tap sets the start, the next the end), halve, double
// and the LOOP pad: it shows the size now (even 16 or 32) and leaves or
// re-enters the loop, so a loop of a size without its own pad can be cut. Locked while letsktch! plays on the deck (its roll is
// a loop). Rolls have their own pad mode.
// [AI-generated text, Claude (Anthropic) — end]
import Mixxx 1.0 as Mixxx
import QtQuick

Grid {
    id: root

    required property string group
    readonly property color deckColor: Style.deckColor(root.group)
    readonly property bool locked: scratchActive.value > 0
    readonly property bool looping: loopEnabled.value > 0
    readonly property real size: beatloopSize.value

    columns: 4
    spacing: Style.padGap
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
    // The start is set, the next tap of IN / OUT sets the end
    property bool inSet: false
    onLoopingChanged: root.inSet = false
    Mixxx.ControlProxy {
        id: reloop

        group: root.group
        key: "reloop_toggle"
    }
    Mixxx.ControlProxy {
        id: loopActivate

        group: root.group
        key: "beatloop_activate"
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
            {kind: "inout"},
            {label: "½", kind: "halve"},
            {label: "×2", kind: "double"},
            {kind: "exit"}
        ]

        Pad {
            required property var modelData
            readonly property bool sized: modelData.beats !== undefined
            readonly property bool isExit: modelData.kind === "exit"
            readonly property bool isInOut: modelData.kind === "inout"

            width: (root.width - (root.columns - 1) * root.spacing) / root.columns
            height: (root.height - (root.rows - 1) * root.spacing) / root.rows
            text: isExit ? "LOOP " + Style.beatsText(root.size) : (isInOut ? (root.inSet ? "OUT" : "IN") : modelData.label)
            tag: ""
            // Cutlab 1.33.12: as in the prototype, the sizes and LOOP carry the
            // yellow bar at the foot when they are off
            padColor: (sized && root.looping && Math.abs(root.size - modelData.beats) < 0.001) || (isExit && root.looping) || (isInOut && root.inSet) ? (isExit ? Style.ok : root.deckColor) : (sized || isExit ? "#e7d36a" : "transparent")
            active: (sized && root.looping && Math.abs(root.size - modelData.beats) < 0.001) || (isExit && root.looping) || (isInOut && root.inSet)

            onPressedDown: {
                if (sized) {
                    beatloopToggle.key = `beatloop_${modelData.beats}_toggle`;
                    beatloopToggle.value = 1;
                    beatloopToggle.value = 0;
                } else if (isInOut) {
                    if (!root.inSet) {
                        loopIn.value = 1;
                        loopIn.value = 0;
                        root.inSet = true;
                    } else {
                        loopOut.value = 1;
                        loopOut.value = 0;
                        root.inSet = false;
                    }
                } else if (isExit) {
                    if (root.looping) {
                        reloop.value = 1;
                        reloop.value = 0;
                    } else {
                        loopActivate.value = 1;
                        loopActivate.value = 0;
                    }
                } else if (modelData.kind === "halve") {
                    loopHalve.value = 1;
                    loopHalve.value = 0;
                } else {
                    loopDouble.value = 1;
                    loopDouble.value = 0;
                }
            }
        }
    }
}
