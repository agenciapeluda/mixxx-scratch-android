import Mixxx 1.0 as Mixxx
import QtQuick

// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.40 (Lui): GRILLA, to fix the beatgrid of a track when the
// analysis leaves it off (cues that do not land on it with quantize).
//  row 1: ◀ CORRER / CORRER ▶ move the grid 5 ms (held: repeats, faster
//         after a moment) · − BPM / + BPM by 0.01 (held: repeats, faster)
//  row 2: BEAT ACÁ puts the nearest beat at the needle · ½ BEAT moves it
//         half a beat · ÷2 | ×2 halve or double the tempo · DESHACER undoes
//         the last change of the grid
// The same as the prototype (mode GRILLA).
// [AI-generated text, Claude (Anthropic) — end]
Grid {
    id: root

    required property string group

    columns: 4
    rows: 2
    spacing: Style.padGap

    readonly property real padWidth: (root.width - (root.columns - 1) * root.spacing) / root.columns
    readonly property real padHeight: (root.height - (root.rows - 1) * root.spacing) / root.rows
    readonly property color gridColor: "#7f71f6"

    Mixxx.ControlProxy {
        id: undoPossible

        group: root.group
        key: "beats_undo_possible"
    }
    Mixxx.ControlProxy {
        id: bpm

        group: root.group
        key: "file_bpm"
    }
    Mixxx.ControlProxy {
        id: loaded

        group: root.group
        key: "track_loaded"
    }

    enabled: loaded.value > 0
    opacity: enabled ? 1 : 0.35

    // A pad that repeats while held: one step on the press, then every
    // 90 ms, four steps at a time after 1 s
    component RepeatPad: Pad {
        id: rpad

        property string key: ""
        property int held: 0

        width: root.padWidth
        height: root.padHeight
        padColor: root.gridColor
        active: pressed
        fontPx: 13

        function tap(times) {
            for (let i = 0; i < times; ++i) {
                rcontrol.value = 1;
                rcontrol.value = 0;
            }
        }
        Mixxx.ControlProxy {
            id: rcontrol

            group: root.group
            key: rpad.key
        }
        onPressedDown: {
            rpad.held = 0;
            rpad.tap(1);
            repeat.start();
        }
        onReleased: repeat.stop()

        Timer {
            id: repeat

            interval: 90
            repeat: true
            onTriggered: {
                rpad.held += 1;
                rpad.tap(rpad.held > 11 ? 4 : 1);
            }
        }
    }
    component TapPad: Pad {
        id: tpad

        property string key: ""

        Mixxx.ControlProxy {
            id: tcontrol

            group: root.group
            key: tpad.key
        }

        width: root.padWidth
        height: root.padHeight
        padColor: root.gridColor
        active: pressed
        fontPx: 13

        onPressedDown: {
            tcontrol.value = 1;
            tcontrol.value = 0;
        }
    }

    RepeatPad {
        text: "◀ " + qsTr("CORRER")
        key: "beats_translate_earlier"
    }
    RepeatPad {
        text: qsTr("CORRER") + " ▶"
        key: "beats_translate_later"
    }
    RepeatPad {
        text: "− BPM"
        key: "beats_adjust_slower"
        sub: bpm.value > 0 ? bpm.value.toFixed(2) : ""
    }
    RepeatPad {
        text: "+ BPM"
        key: "beats_adjust_faster"
        sub: bpm.value > 0 ? bpm.value.toFixed(2) : ""
    }
    TapPad {
        text: qsTr("BEAT ACÁ")
        key: "beats_translate_curpos"
    }
    TapPad {
        text: "½ BEAT"
        key: "beats_translate_half"
    }
    Item {
        width: root.padWidth
        height: root.padHeight

        TapPad {
            width: (parent.width - 4) / 2
            text: "÷2"
            key: "beats_set_halve"
        }
        TapPad {
            x: (parent.width + 4) / 2
            width: (parent.width - 4) / 2
            text: "×2"
            key: "beats_set_double"
        }
    }
    TapPad {
        text: qsTr("DESHACER")
        key: "beats_undo_adjustment"
        dimmed: undoPossible.value <= 0
    }
}
