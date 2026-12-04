import Mixxx 1.0 as Mixxx
import QtQuick

// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.40 (Lui): GRILLA, to fix the beatgrid of a track when the
// analysis leaves it off (cues that do not land on it with quantize).
// 1.33.41 (Lui): clean, as the prototype: plain pads (no color bar), icons
// of the same stroke and size (‹ › − + with BPM under, the needle, ½, ↶);
// a pad lights in the color of the deck while pressed.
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
    readonly property color deckColor: Style.deckColor(root.group)

    Mixxx.ControlProxy {
        id: undoPossible

        group: root.group
        key: "beats_undo_possible"
    }
    Mixxx.ControlProxy {
        id: loaded

        group: root.group
        key: "track_loaded"
    }

    enabled: loaded.value > 0
    opacity: enabled ? 1 : 0.35

    // The icons, 22 px with a 2.4 stroke, like the prototype
    component GridIcon: Canvas {
        property string kind: ""

        anchors.centerIn: parent
        anchors.verticalCenterOffset: kind === "minus" || kind === "plus" ? -5 : 0
        width: 22
        height: 22
        onKindChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            ctx.scale(22 / 24, 22 / 24);
            ctx.strokeStyle = "#ececf4";
            ctx.fillStyle = "#ececf4";
            ctx.lineWidth = 2.4;
            ctx.lineCap = "round";
            ctx.lineJoin = "round";
            ctx.beginPath();
            if (kind === "left") {
                ctx.moveTo(15, 5); ctx.lineTo(8, 12); ctx.lineTo(15, 19);
                ctx.stroke();
            } else if (kind === "right") {
                ctx.moveTo(9, 5); ctx.lineTo(16, 12); ctx.lineTo(9, 19);
                ctx.stroke();
            } else if (kind === "minus") {
                ctx.moveTo(6, 12); ctx.lineTo(18, 12);
                ctx.stroke();
            } else if (kind === "plus") {
                ctx.moveTo(6, 12); ctx.lineTo(18, 12);
                ctx.moveTo(12, 6); ctx.lineTo(12, 18);
                ctx.stroke();
            } else if (kind === "needle") {
                ctx.moveTo(5, 3); ctx.lineTo(19, 3); ctx.lineTo(12, 10);
                ctx.closePath();
                ctx.fill();
                ctx.fillRect(11, 9, 2, 13);
            } else if (kind === "undo") {
                ctx.moveTo(9, 14); ctx.lineTo(4, 9); ctx.lineTo(9, 4);
                ctx.moveTo(4, 9); ctx.lineTo(14.5, 9);
                ctx.arc(14.5, 14.5, 5.5, -Math.PI / 2, Math.PI / 2, false);
                ctx.lineTo(11, 20);
                ctx.stroke();
            }
        }
    }
    component BpmLabel: Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 11
        color: "#8b8da6"
        font.family: Style.font
        font.pixelSize: 8
        font.weight: Font.Bold
        font.letterSpacing: 0.8
        text: "BPM"
    }

    // A pad that repeats while held: one step on the press, then every
    // 90 ms, four steps at a time after 1 s
    component RepeatPad: Pad {
        id: rpad

        property string key: ""
        property int held: 0

        width: root.padWidth
        height: root.padHeight
        padColor: pressed ? root.deckColor : "transparent"
        active: pressed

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
        padColor: pressed ? root.deckColor : "transparent"
        active: pressed

        onPressedDown: {
            tcontrol.value = 1;
            tcontrol.value = 0;
        }
    }

    RepeatPad {
        key: "beats_translate_earlier"
        GridIcon { kind: "left" }
    }
    RepeatPad {
        key: "beats_translate_later"
        GridIcon { kind: "right" }
    }
    RepeatPad {
        key: "beats_adjust_slower"
        GridIcon { kind: "minus" }
        BpmLabel {}
    }
    RepeatPad {
        key: "beats_adjust_faster"
        GridIcon { kind: "plus" }
        BpmLabel {}
    }
    TapPad {
        key: "beats_translate_curpos"
        GridIcon { kind: "needle" }
    }
    TapPad {
        text: "½"
        fontPx: 19
        keepCase: true
        key: "beats_translate_half"
    }
    Item {
        width: root.padWidth
        height: root.padHeight

        TapPad {
            width: (parent.width - 4) / 2
            text: "÷2"
            fontPx: 15
            key: "beats_set_halve"
        }
        TapPad {
            x: (parent.width + 4) / 2
            width: (parent.width - 4) / 2
            text: "×2"
            fontPx: 15
            key: "beats_set_double"
        }
    }
    TapPad {
        key: "beats_undo_adjustment"
        GridIcon {
            kind: "undo"
            opacity: undoPossible.value > 0 ? 1 : 0.4
        }
    }
}
