// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.32.12: the capture bank of a deck, like the pads of a sampler:
//  - top row: 4 slots. While the turntable plays live (EN VIVO) an empty
//    slot takes the last beats of the input; a full slot loops that capture
//    on its sampler (tap again to stop, hold to empty it)
//  - bottom row: how many beats the next capture keeps (1, 2, 4, 8)
// The slots are the samplers 17-20 (deck 1) and 21-24 (deck 2).
// [AI-generated text, Claude (Anthropic) — end]
import Mixxx 1.0 as Mixxx
import QtQuick

Column {
    id: root

    required property string group

    readonly property var engine: Live.forGroup(root.group)
    readonly property color deckColor: Style.deckColor(root.group)

    readonly property int columns: 4
    readonly property int rows: 2
    readonly property real labelH: 16
    readonly property real padH: Math.max(20, (root.height - labelH - 2 * spacing) / 2)

    spacing: Style.padGap

    Grid {
        columns: root.columns
        spacing: root.spacing

        Repeater {
        model: 4

        Pad {
            id: slot

            required property int index
            readonly property int number: index + 1
            readonly property string samplerGroup: root.engine ? root.engine.slotGroup(number) : "[Sampler17]"
            readonly property bool loaded: trackLoaded.value > 0
            readonly property bool playing: loaded && play.value > 0

            width: (root.width - (root.columns - 1) * root.spacing) / root.columns
            height: root.padH
            text: loaded
                ? (root.engine && root.engine.slotBeats[index] > 0 ? qsTr("%1 tiempos").arg(root.engine.slotBeats[index]) : qsTr("Captura"))
                : (root.engine && root.engine.live ? qsTr("Capturar") : "")
            tag: String(number)
            padColor: loaded ? root.deckColor : "transparent"
            active: playing
            dimmed: !loaded && !(root.engine && root.engine.live)

            onClicked: {
                if (!root.engine) {
                    return;
                }
                if (loaded) {
                    if (play.value > 0) {
                        play.value = 0;
                    } else {
                        repeat.value = 1;
                        position.value = 0;
                        play.value = 1;
                    }
                } else if (root.engine.live) {
                    root.engine.captureToSlot(number);
                }
            }
            onPressAndHold: {
                if (loaded && root.engine) {
                    play.value = 0;
                    eject.value = 1;
                    eject.value = 0;
                    root.engine.clearSlot(number);
                }
            }

            Mixxx.ControlProxy {
                id: trackLoaded

                group: slot.samplerGroup
                key: "track_loaded"
            }
            Mixxx.ControlProxy {
                id: play

                group: slot.samplerGroup
                key: "play"
            }
            Mixxx.ControlProxy {
                id: repeat

                group: slot.samplerGroup
                key: "repeat"
            }
            Mixxx.ControlProxy {
                id: position

                group: slot.samplerGroup
                key: "playposition"
            }
            Mixxx.ControlProxy {
                id: eject

                group: slot.samplerGroup
                key: "eject"
            }
        }
        }
    }
    Text {
        width: root.width
        height: root.labelH
        verticalAlignment: Text.AlignVCenter
        color: Style.textDim
        font.family: Style.font
        font.pixelSize: Style.textLabel
        font.capitalization: Font.AllUppercase
        font.weight: Style.weightStrong
        font.letterSpacing: 0.6
        elide: Text.ElideRight
        text: qsTr("Tiempos por captura")
    }
    Grid {
        columns: root.columns
        spacing: root.spacing

    Repeater {
        model: [1, 2, 4, 8]

        Pad {
            required property int modelData
            readonly property bool chosen: root.engine && root.engine.beats === modelData

            width: (root.width - (root.columns - 1) * root.spacing) / root.columns
            height: root.padH
            text: qsTr("%1T").arg(modelData)
            tag: ""
            padColor: chosen ? root.deckColor : "transparent"
            active: chosen
            onClicked: if (root.engine) root.engine.setBeats(modelData)
        }
    }
    }
}
