// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.10: PAD FX, the one shots as a page of pads (they left the FX
// panel). Held while pressed, like the Pad FX mode of the controllers. Top
// row the short ones (1 beat), bottom row the long ones (2 beats) and
// STUTTER. Backspin and brake need the deck free (not under DVS).
// [AI-generated text, Claude (Anthropic) — end]
import Mixxx 1.0 as Mixxx
import QtQuick

Grid {
    id: root

    required property string group
    readonly property var shots: Shots.forGroup(root.group)
    readonly property bool dvs: vinylEnabled.value > 0
    // code: the one shot (OneShots.trigger), beats: its length
    readonly property var pads: [
        {code: 1, beats: 1, name: "BACKSPIN", hand: true},
        {code: 3, beats: 0, name: "CENSOR", hand: false},
        {code: 4, beats: 1, name: "ECHO OUT", hand: false},
        {code: 2, beats: 1, name: "VINYL STOP", hand: true},
        {code: 1, beats: 2, name: "BACKSPIN", hand: true},
        {code: 8, beats: 0, name: "STUTTER", hand: false},
        {code: 4, beats: 2, name: "ECHO OUT", hand: false},
        {code: 2, beats: 2, name: "STOP", hand: true}
    ]

    columns: 4
    rows: 2
    spacing: Style.padGap

    Mixxx.ControlProxy {
        id: vinylEnabled

        group: root.group
        key: "vinylcontrol_enabled"
    }

    Repeater {
        model: root.pads

        Pad {
            id: pad

            required property var modelData
            readonly property bool blocked: modelData.hand && root.dvs
            // Held ones end when let go (censor, stutter)
            readonly property bool held: modelData.code === 3 || modelData.code === 8

            width: (root.width - (root.columns - 1) * root.spacing) / root.columns
            height: (root.height - (root.rows - 1) * root.spacing) / root.rows
            text: modelData.name
            tag: ""
            active: pressed
            dimmed: blocked
            padColor: "#e0485c"
            onPressedDown: {
                if (!pad.blocked && root.shots) {
                    root.shots.trigger(pad.modelData.code, true, pad.modelData.beats);
                }
            }
            onReleased: {
                if (pad.held && root.shots) {
                    root.shots.trigger(pad.modelData.code, false, 0);
                }
            }
        }
    }
}
