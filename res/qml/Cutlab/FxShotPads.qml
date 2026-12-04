// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.10: PAD FX, the one shots as a page of pads (they left the FX
// panel). Held while pressed, like the Pad FX mode of the controllers. Top
// row SPIN, CENSOR, ECHO, STOP; bottom row FILTRO down and up, REVERB and
// TRANS (1.33.28). Backspin and brake need the deck free (not under DVS).
// [AI-generated text, Claude (Anthropic) — end]
import Mixxx 1.0 as Mixxx
import QtQuick

Grid {
    id: root

    required property string group
    readonly property var shots: Shots.forGroup(root.group)
    readonly property bool dvs: vinylEnabled.value > 0
    // code: the one shot (OneShots.trigger), beats: its length
    // 1.33.28 (Lui): one word each, so every label is the same size. Top:
    // SPIN 2 beats (was 1, too short), CENSOR, ECHO, STOP. Bottom (was the
    // same ones longer and STUTTER): FILTRO down, FILTRO up, REVERB, TRANS
    // (AI-generated, Claude)
    // 1.33.46: BUILD (build & brake) in place of RISER (AI-generated, Claude)
    // 1.33.44 (Lui): the transitions on top, FILTRO ↓, FILTRO ↑, WASH
    // (reverb out, it did not sound) and RISER (noise build up, in place
    // of TRANS); the one shots below (AI-generated, Claude)
    readonly property var pads: [
        {code: 9, beats: 0, name: "FILTRO ↓", hand: false},
        {code: 10, beats: 0, name: "FILTRO ↑", hand: false},
        {code: 12, beats: 0, name: "WASH", hand: false},
        {code: 14, beats: 0, name: "BUILD", hand: false},
        {code: 1, beats: 2, name: "SPIN", hand: true},
        {code: 3, beats: 0, name: "CENSOR", hand: false},
        {code: 4, beats: 1, name: "ECHO", hand: false},
        {code: 2, beats: 1, name: "STOP", hand: true}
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
            // 1.33.28: and the filters, the reverb and trans (AI-generated, Claude)
            readonly property bool held: [3, 5, 8, 9, 10, 11, 13, 14].indexOf(modelData.code) >= 0

            width: (root.width - (root.columns - 1) * root.spacing) / root.columns
            height: (root.height - (root.rows - 1) * root.spacing) / root.rows
            text: modelData.name
            fontPx: 14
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
