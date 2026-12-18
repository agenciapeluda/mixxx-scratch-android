import Mixxx 1.0 as Mixxx
import QtQml
import QtQuick

// A music record on the turntable of a deck (1.30), kept alive in the
// performance screen for the whole session (one per deck, see DJView.qml):
//  - passthrough ([ChannelN] passthrough): what the turntable plays sounds
//    live through the channel, with its fader, crossfader, EQ, filter and
//    effects. Meanwhile the DVS of the deck waits (a music record has no
//    timecode) and SYNC stays off; the screen shows "En vivo" and locks
//    hot cues, loops and pads.
//  - "Capturar": a tap keeps the last 1, 2, 4 or 8 beats (at the tempo of
//    the other deck, else 120), held it keeps what played while held. The
//    WAV goes to Music/Cutlab/Capturas and loops on a sampler at once;
//    turning passthrough off moves the last capture to the deck, looped,
//    where loops, cues, sync and stems work.
//  - no preamp: a turntable plugged straight in (no RIAA) comes in low and
//    thin; the screen says so.
Item {
    id: root

    required property string group
    readonly property string otherGroup: group === "[Channel2]" ? "[Channel1]" : "[Channel2]"
    readonly property string samplerGroup: group === "[Channel2]" ? "[Sampler16]" : "[Sampler15]"
    readonly property bool live: passthrough.value > 0
    readonly property bool inputReady: inputConfigured.value > 0
    // Beats of a tap capture, kept
    property int beats: {
        const stored = parseInt(Mixxx.Application.configValue("[Cutlab]", "capture_beats", "4"));
        return [1, 2, 4, 8].indexOf(stored) >= 0 ? stored : 4;
    }
    // The tempo the capture is cut to: the other deck's, if it has one
    readonly property real referenceBpm: otherLoaded.value > 0 && otherBpm.value > 0 ? otherBpm.value : 0
    property bool busy: false
    property bool playNow: false
    property string status: ""
    property bool statusError: false
    property string lastUrl: ""
    property bool lastMoved: true
    readonly property bool samplerPlaying: samplerPlay.value > 0
    property bool noPreamp: false
    property int lowLevelTicks: 0
    property real pressedAt: 0
    property bool dvsBefore: false
    // The capture going to the deck: where the sampler was and whether it
    // played
    property var pendingDeck: null

    function setBeats(n) {
        root.beats = n;
        Mixxx.Application.setConfigValue("[Cutlab]", "capture_beats", String(n));
    }
    // 1.33.1: no input chosen in Ajustes > Hardware > Entrada: Mixxx would
    // open its own (English) dialog, so say it here and do nothing
    property bool needsInput: false
    function toggle() {
        console.log("CUTLAB-EV live toggle asked by the screen:", root.group);
        if (!root.live && inputConfigured.value <= 0) {
            root.needsInput = true;
            needsInputTimer.restart();
            return;
        }
        passthrough.value = root.live ? 0 : 1;
    }
    Timer {
        id: needsInputTimer

        interval: 6000
        onTriggered: root.needsInput = false
    }
    function pressCapture() {
        root.pressedAt = Date.now();
    }
    // A tap: the last beats; held: what played while held
    function releaseCapture() {
        if (root.busy || root.pressedAt <= 0) {
            return;
        }
        const heldSeconds = (Date.now() - root.pressedAt) / 1000;
        root.pressedAt = 0;
        const bpm = root.referenceBpm;
        let beats = root.beats;
        let seconds;
        if (heldSeconds < 0.4) {
            seconds = beats * 60 / (bpm > 0 ? bpm : 120);
        } else if (bpm > 0) {
            // Whole beats, so the loop stays in time
            beats = Math.max(1, Math.round(heldSeconds * bpm / 60));
            seconds = beats * 60 / bpm;
        } else {
            beats = 0;
            seconds = heldSeconds;
        }
        root.busy = true;
        root.statusError = false;
        root.status = qsTr("Capturando…");
        Mixxx.Cutlab.captureInput(root.group, seconds, bpm, beats);
    }
    // Cutlab 1.32.11: "Capturar y tocar": a tap capture that leaves EN VIVO
    // by itself and goes to the deck, looped, with its waveform, playing
    function captureAndPlay() {
        if (root.busy) {
            return;
        }
        root.playNow = true;
        root.pressedAt = Date.now();
        root.releaseCapture();
    }
    // Cutlab 1.32.12: the capture bank. 4 slots per deck, on the samplers
    // 17-20 (deck 1) and 21-24 (deck 2); each remembers its beats
    property int slotTarget: 0
    property var slotBeats: [0, 0, 0, 0]
    function slotGroup(slot) {
        return `[Sampler${(root.group === "[Channel2]" ? 20 : 16) + slot}]`;
    }
    function clearSlot(slot) {
        const beats = root.slotBeats.slice();
        beats[slot - 1] = 0;
        root.slotBeats = beats;
    }
    // A tap capture of the beats chosen, into a slot that loops at once
    function captureToSlot(slot) {
        if (root.busy || !root.live) {
            return;
        }
        const bpm = root.referenceBpm;
        const beats = root.beats;
        root.slotTarget = slot;
        root.busy = true;
        root.statusError = false;
        root.status = qsTr("Capturando…");
        Mixxx.Cutlab.captureInput(root.group, beats * 60 / (bpm > 0 ? bpm : 120), bpm, beats);
    }
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.10: a capture of the input into any sampler (the 8 slots of
    // the samples panel); it loops at once
    property string slotTargetGroup: ""
    function captureToGroup(samplerGroup) {
        if (root.busy || !root.live) {
            return;
        }
        const bpm = root.referenceBpm;
        const beats = root.beats;
        root.slotTargetGroup = samplerGroup;
        root.busy = true;
        root.statusError = false;
        root.status = qsTr("Capturando…");
        Mixxx.Cutlab.captureInput(root.group, beats * 60 / (bpm > 0 ? bpm : 120), bpm, beats);
    }
    // [AI-generated text, Claude (Anthropic) — end]
    function stopSampler() {
        samplerPlay.value = 0;
    }
    function urlOf(path) {
        return "file://" + path;
    }

    Connections {
        target: Mixxx.Cutlab

        function onCaptureFinished(group, path, bpm, beats, seconds, error) {
            if (group !== root.group) {
                return;
            }
            root.busy = false;
            // [AI-generated text, Claude (Anthropic) — start]
            if (root.slotTargetGroup !== "") {
                const target = root.slotTargetGroup;
                root.slotTargetGroup = "";
                if (error !== "") {
                    root.statusError = true;
                    root.status = error;
                    return;
                }
                root.status = "";
                Mixxx.Application.setConfigValue("[Cutlab]", `cap_${target.replace(/[\[\]]/g, "")}`, qsTr("PLATO · %1T").arg(beats));
                const targetPlayer = Mixxx.PlayerManager.getPlayer(target);
                if (targetPlayer) {
                    targetPlayer.loadTrackFromLocationUrl(root.urlOf(path), true);
                }
                return;
            }
            // [AI-generated text, Claude (Anthropic) — end]
            if (root.slotTarget > 0) {
                const slot = root.slotTarget;
                root.slotTarget = 0;
                if (error !== "") {
                    root.statusError = true;
                    root.status = error;
                    return;
                }
                const beatsList = root.slotBeats.slice();
                beatsList[slot - 1] = beats;
                root.slotBeats = beatsList;
                root.status = qsTr("Captura %1 lista").arg(slot);
                const slotPlayer = Mixxx.PlayerManager.getPlayer(root.slotGroup(slot));
                if (slotPlayer) {
                    slotRepeats.objectAt(slot - 1).value = 1;
                    slotPlayer.loadTrackFromLocationUrl(root.urlOf(path), true);
                }
                return;
            }
            if (error !== "") {
                root.playNow = false;
                root.statusError = true;
                root.status = error;
                return;
            }
            root.lastUrl = root.urlOf(path);
            root.lastMoved = false;
            root.statusError = false;
            if (root.playNow) {
                // Straight to the deck: out of EN VIVO moves it there
                root.status = "";
                passthrough.value = 0;
                return;
            }
            root.status = beats > 0
                ? qsTr("Loop de %1 tiempos en el sampler · apagá EN VIVO y queda en el deck").arg(beats)
                : qsTr("Loop de %1 s en el sampler · apagá EN VIVO y queda en el deck").arg(seconds.toFixed(1));
            const sampler = Mixxx.PlayerManager.getPlayer(root.samplerGroup);
            if (sampler) {
                samplerRepeat.value = 1;
                sampler.loadTrackFromLocationUrl(root.lastUrl, true);
            }
        }
    }

    onLiveChanged: {
        console.log("Cutlab live:", root.group, root.live ? "on" : "off");
        if (root.live) {
            // The music record has no timecode: the DVS waits
            root.dvsBefore = vinylEnabled.value > 0;
            if (root.dvsBefore) {
                vinylEnabled.value = 0;
            }
            if (syncEnabled.value > 0) {
                syncEnabled.value = 0;
            }
            root.status = "";
            root.statusError = false;
            root.lowLevelTicks = 0;
            root.noPreamp = false;
            return;
        }
        root.noPreamp = false;
        if (root.lastUrl !== "" && !root.lastMoved) {
            // The last capture goes to the deck, looped, from where the
            // sampler was; the DVS stays off (the loop plays by itself)
            root.lastMoved = true;
            root.pendingDeck = {
                url: root.lastUrl,
                position: root.playNow ? 0 : samplerPosition.value,
                play: root.playNow || samplerPlay.value > 0
            };
            root.playNow = false;
            samplerPlay.value = 0;
            const player = Mixxx.PlayerManager.getPlayer(root.group);
            if (player) {
                player.loadTrackFromLocationUrl(root.lastUrl, false);
                deckLoopTimer.tries = 0;
                deckLoopTimer.start();
            }
            return;
        }
        if (root.dvsBefore) {
            vinylEnabled.value = 1;
        }
    }
    // Once the capture is on the deck: the loop over all of it
    Timer {
        id: deckLoopTimer

        property int tries: 0

        interval: 100
        repeat: true
        onTriggered: {
            const player = Mixxx.PlayerManager.getPlayer(root.group);
            const track = player ? player.currentTrack : null;
            const pending = root.pendingDeck;
            if (!pending || ++tries > 60) {
                stop();
                return;
            }
            if (!track || track.trackLocationUrl.toString() !== pending.url || deckSamples.value <= 0) {
                return;
            }
            stop();
            loopStart.value = 0;
            loopEnd.value = deckSamples.value;
            if (loopEnabled.value <= 0) {
                reloop.value = 1;
                reloop.value = 0;
            }
            deckPosition.value = Math.max(0, Math.min(0.999, pending.position));
            if (pending.play) {
                deckPlay.value = 1;
            }
            root.pendingDeck = null;
            root.status = "";
        }
    }
    // SYNC follows a track the deck doesn't play: off while live
    Connections {
        target: syncEnabled

        function onValueChanged() {
            if (root.live && syncEnabled.value > 0) {
                syncEnabled.value = 0;
            }
        }
    }
    // No preamp: under -30 dBFS for 3 s while something plays
    Timer {
        interval: 500
        repeat: true
        running: root.live
        onTriggered: {
            const level = inputLevel.value;
            if (level > -70 && level < -30) {
                root.lowLevelTicks += 1;
            } else {
                root.lowLevelTicks = 0;
                if (level >= -30) {
                    root.noPreamp = false;
                }
            }
            if (root.lowLevelTicks >= 6) {
                root.noPreamp = true;
            }
        }
    }

    Mixxx.ControlProxy {
        id: passthrough

        group: root.group
        key: "passthrough"
    }
    Mixxx.ControlProxy {
        id: inputConfigured

        group: root.group
        key: "input_configured"
    }
    Mixxx.ControlProxy {
        id: vinylEnabled

        group: root.group
        key: "vinylcontrol_enabled"
    }
    Mixxx.ControlProxy {
        id: inputLevel

        group: root.group
        key: "vinylcontrol_input_level"
    }
    Mixxx.ControlProxy {
        id: syncEnabled

        group: root.group
        key: "sync_enabled"
    }
    Mixxx.ControlProxy {
        id: otherLoaded

        group: root.otherGroup
        key: "track_loaded"
    }
    Mixxx.ControlProxy {
        id: otherBpm

        group: root.otherGroup
        key: "bpm"
    }
    Mixxx.ControlProxy {
        id: samplerPlay

        group: root.samplerGroup
        key: "play"
    }
    Mixxx.ControlProxy {
        id: samplerRepeat

        group: root.samplerGroup
        key: "repeat"
    }
    Mixxx.ControlProxy {
        id: samplerPosition

        group: root.samplerGroup
        key: "playposition"
    }
    Mixxx.ControlProxy {
        id: deckSamples

        group: root.group
        key: "track_samples"
    }
    Mixxx.ControlProxy {
        id: deckPosition

        group: root.group
        key: "playposition"
    }
    Mixxx.ControlProxy {
        id: deckPlay

        group: root.group
        key: "play"
    }
    Mixxx.ControlProxy {
        id: loopStart

        group: root.group
        key: "loop_start_position"
    }
    Mixxx.ControlProxy {
        id: loopEnd

        group: root.group
        key: "loop_end_position"
    }
    Mixxx.ControlProxy {
        id: loopEnabled

        group: root.group
        key: "loop_enabled"
    }
    Mixxx.ControlProxy {
        id: reloop

        group: root.group
        key: "reloop_toggle"
    }
    Instantiator {
        id: slotRepeats

        model: 4

        Mixxx.ControlProxy {
            required property int index

            group: root.slotGroup(index + 1)
            key: "repeat"
        }
    }
}
