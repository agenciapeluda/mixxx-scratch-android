import Mixxx 1.0 as Mixxx
import QtQuick

// The Stems pads of a deck: VOICE · DRUMS · BASS · INST, the four stems
// the separation makes, no more. Two rows (Cutlab 1.33.6):
// - Top: tap turns the stem on or off; hold turns it off only while held.
// - Bottom: an echo only on that stem (its own quick effect chain) and
//   INST BREAK, which brakes drums, bass and inst but not the voice; tap
//   turns it on or off and it stays where it was left. The track keeps
//   running, so on coming back everything sits with the voice.
// Gray, with "Separar", when the track has no stems.
Item {
    id: root

    required property string group
    property real spacing: Style.padGap

    readonly property var player: Mixxx.PlayerManager.getPlayer(root.group)
    readonly property var track: root.player ? root.player.currentTrack : null
    readonly property bool hasStems: trackLoaded.value > 0 && stemRepeater.count > 0
    readonly property string prefix: root.group.substr(0, root.group.length - 1)
    // A hold longer than this turns it off only while held
    readonly property int holdMs: 300

    readonly property var pads: [
        {name: "VOICE", labels: ["Vocals"], color: Style.stemVocals},
        {name: "DRUMS", labels: ["Drums"], color: Style.stemDrums},
        {name: "BASS", labels: ["Bass"], color: Style.stemBassDrums},
        {name: "INST", labels: ["Other"], color: Style.stemMusic}
    ]
    // The color of a stem is the one it has in the waveform (the one in the
    // file); the fixed color is only for when the track has no stem there
    function stemColor(labels, fallback) {
        root.revision;
        stemRepeater.count;
        const stem = root.stemOf(labels.length > 1 ? "Other" : labels[0]);
        return stem ? stem.color : fallback;
    }
    // Bumped when a mute changes, so the pads read them again
    property int revision: 0

    function stemOf(label) {
        for (let i = 0; i < stemRepeater.count; ++i) {
            const stem = stemRepeater.itemAt(i);
            if (stem && stem.label === label) {
                return stem;
            }
        }
        return null;
    }
    // The stems of a pad the track has
    function stemsOf(labels) {
        const list = [];
        for (let i = 0; i < labels.length; ++i) {
            const stem = root.stemOf(labels[i]);
            if (stem) {
                list.push(stem);
            }
        }
        return list;
    }
    // On when all its stems play
    function padOn(labels) {
        root.revision;
        const stems = root.stemsOf(labels);
        return stems.length > 0 && stems.every(stem => !stem.muted);
    }

    Repeater {
        id: stemRepeater

        model: trackLoaded.value > 0 && root.track ? root.track.stemsModel : 0

        Item {
            id: stem

            required property int index
            required property string label
            required property color color
            readonly property bool muted: mute.value > 0

            function setMuted(value) {
                mute.value = value ? 1 : 0;
            }
            function setBraking(value) {
                brake.value = value ? 1 : 0;
            }
            property alias level: volume.value
            onMutedChanged: ++root.revision

            Mixxx.ControlProxy {
                id: mute

                group: `${root.prefix}_Stem${stem.index + 1}]`
                key: "mute"
            }
            Mixxx.ControlProxy {
                id: brake

                group: `${root.prefix}_Stem${stem.index + 1}]`
                key: "brake"
            }
            Mixxx.ControlProxy {
                id: volume

                group: `${root.prefix}_Stem${stem.index + 1}]`
                key: "volume"
            }
        }
    }

    // INST BREAK: drums, bass and inst brake like a platter stopped by hand
    // (the engine slows their read speed, so the pitch drops) while the voice
    // keeps playing; on letting go they come back where the track is, since
    // it never stopped. The brake itself lives in the engine (StemBrake).
    property bool breaking: false
    readonly property var breakLabels: ["Drums", "Bass", "Other"]
    function setBrake(on) {
        // 1.33.25 (Lui): the brake takes half a beat of the track (it was
        // 800 ms, about a beat and a quarter at 90) (AI-generated, Claude)
        if (on) {
            brakeMillis.value = 30000 / Math.max(40, bpmControl.value || 90);
        }
        root.stemsOf(root.breakLabels).forEach(stem => {
            stem.setBraking(on);
        });
    }
    function toggleBreak() {
        root.breaking = !root.breaking;
        root.setBrake(root.breaking);
    }
    function resetBreak() {
        root.setBrake(false);
        root.breaking = false;
    }
    onHasStemsChanged: {
        if (!root.hasStems) {
            root.resetBreak();
        } else {
            root.clearEchoesOnce();
        }
    }
    onRevisionChanged: root.clearEchoesOnce()
    // 1.33.25: the pads are made when STEMS opens, with the stems already
    // there, so hasStems never changed and the echoes stayed lit from the
    // last session: clear them on opening too (AI-generated, Claude)
    Component.onCompleted: Qt.callLater(root.clearEchoesNow)
    function clearEchoesNow() {
        for (let i = 0; i < fxRepeater.count; ++i) {
            const pad = fxRepeater.itemAt(i);
            if (pad && !pad.isBreak && pad.rack !== "") {
                pad.clearEcho();
            }
        }
    }
    // Cutlab 1.33.6: the echoes of the stems start off on every track: the
    // racks keep what the last session left (on, with the knob up)
    function clearEchoesOnce() {
        if (!root.hasStems || !root.track) {
            return;
        }
        const seen = root.group === "[Channel2]" ? Shots.stemFxTrack2 : Shots.stemFxTrack1;
        if (seen === root.track || fxRepeater.count === 0) {
            return;
        }
        let any = false;
        for (let i = 0; i < fxRepeater.count; ++i) {
            const pad = fxRepeater.itemAt(i);
            if (pad && !pad.isBreak && pad.rack !== "") {
                pad.clearEcho();
                any = true;
            }
        }
        if (any) {
            if (root.group === "[Channel2]") {
                Shots.stemFxTrack2 = root.track;
            } else {
                Shots.stemFxTrack1 = root.track;
            }
        }
    }
    // The bottom row: echo on a stem, and the brake of the instruments
    readonly property var fxPads: [
        {name: "ECO VOICE", labels: ["Vocals"], kind: "echo", color: Style.stemVocals},
        {name: "ECO DRUMS", labels: ["Drums"], kind: "echo", color: Style.stemDrums},
        {name: "INST BREAK", labels: ["Drums", "Bass", "Other"], kind: "break", color: Style.stemMusic},
        {name: "ECO INST", labels: ["Other"], kind: "echo", color: Style.stemMusic}
    ]
    readonly property real rowHeight: (height - spacing) / 2
    readonly property int echoPreset: {
        root.revision;
        const model = Mixxx.EffectsManager.quickChainPresetModel;
        return model ? model.indexOfEffect("org.mixxx.effects.echo") : -1;
    }

    Column {
        id: rows

        anchors.fill: parent
        spacing: root.spacing
        enabled: root.hasStems

        Row {
            id: row

            width: rows.width
            height: root.rowHeight
            spacing: root.spacing

            Repeater {
                model: root.pads

                Pad {
                    id: pad

                    required property var modelData
                    property var held: null
                    readonly property bool on: root.hasStems && root.padOn(modelData.labels)
                    readonly property bool present: root.hasStems && root.stemsOf(modelData.labels).length > 0

                    width: (row.width - 3 * row.spacing) / 4
                    height: row.height
                    text: modelData.name
                    large: true
                    padColor: root.stemColor(modelData.labels, modelData.color)
                    active: pad.on
                    dimmed: !pad.on
                    enabled: pad.present

                    // Answers on touch down; a long hold goes back on release
                    onPressedDown: {
                        const stems = root.stemsOf(modelData.labels);
                        if (stems.length === 0) {
                            return;
                        }
                        const was = stems.map(stem => stem.muted);
                        const mute = pad.on;
                        stems.forEach(stem => stem.setMuted(mute));
                        pad.held = {stems: stems, was: was, at: Date.now()};
                    }
                    onReleased: {
                        const held = pad.held;
                        pad.held = null;
                        if (held && Date.now() - held.at >= root.holdMs) {
                            held.stems.forEach((stem, i) => stem.setMuted(held.was[i]));
                        }
                    }
                }
            }
        }
        // Echo on one stem only
        Row {
            id: fxRow

            width: rows.width
            height: root.rowHeight
            spacing: root.spacing

            Repeater {
                id: fxRepeater

                model: root.fxPads

                Pad {
                    id: echoPad

                    required property var modelData
                    required property int index
                    // The rack of the stem this pad names, wherever the file puts it
                    readonly property bool isBreak: modelData.kind === "break"
                    readonly property var stemItem: {
                        root.revision;
                        root.hasStems;
                        const list = root.stemsOf(modelData.labels);
                        return list.length > 0 ? list[0] : null;
                    }
                    readonly property string rack: stemItem ? `[QuickEffectRack1_${root.prefix}_Stem${stemItem.index + 1}]]` : ""
                    readonly property bool on: isBreak ? root.breaking : (echoEnabled.value > 0 && echoSuper.value > 0)

                    width: (fxRow.width - 3 * fxRow.spacing) / 4
                    height: fxRow.height
                    text: modelData.name
                    large: true
                    padColor: root.stemColor(modelData.labels, modelData.color)
                    active: echoPad.on
                    dimmed: !echoPad.on
                    enabled: root.hasStems && root.stemsOf(modelData.labels).length > 0

                    onRackChanged: if (rack !== "" && !isBreak) Qt.callLater(root.clearEchoesOnce)
                    function clearEcho() {
                        echoSuper.value = 0;
                        echoEnabled.value = 0;
                    }
                    onPressedDown: {
                        if (echoPad.isBreak) {
                            root.toggleBreak();
                            return;
                        }
                        if (echoPad.on) {
                            echoSuper.value = 0;
                            echoEnabled.value = 0;
                            return;
                        }
                        if (root.echoPreset >= 0 && Math.round(echoPreset.value) !== root.echoPreset) {
                            echoPreset.value = root.echoPreset;
                        }
                        echoEnabled.value = 1;
                        echoSuper.value = 1;
                    }

                    Mixxx.ControlProxy {
                        id: echoPreset

                        group: echoPad.rack
                        key: "loaded_chain_preset"
                    }
                    Mixxx.ControlProxy {
                        id: echoEnabled

                        group: echoPad.rack
                        key: "enabled"
                    }
                    Mixxx.ControlProxy {
                        id: echoSuper

                        group: echoPad.rack
                        key: "super1"
                    }
                }
            }
        }
    }

    StemsMissing {
        anchors.fill: parent
        visible: !root.hasStems
        group: root.group
    }

    Mixxx.ControlProxy {
        id: brakeMillis

        group: root.group
        key: "stem_brake_ms"
    }
    Mixxx.ControlProxy {
        id: bpmControl

        group: root.group
        key: "bpm"
    }
    Mixxx.ControlProxy {
        id: trackLoaded

        group: root.group
        key: "track_loaded"
    }
}
