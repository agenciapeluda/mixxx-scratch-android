// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.31: Key Shift and Pitch Play of a deck, for the pads in samples
// mode of the screen, the SAMPLER pads of the DDJ-REV1 and the KEY SHIFT
// and KEYBOARD pads of the DDJ-FLX4. All of them write [Cutlab] key_padN
// (counter * 100 + pad, 1-8, 11-18 with SHIFT); this plays it, so the
// screen and the controllers do exactly the same. One per deck, alive all
// the session (see DJView.qml).
//  - Key Shift: top row +1 to +4 semitones, bottom row -1 to -4, the key
//    of the track without changing the tempo; the pad already on goes
//    back to 0.
//  - Pitch Play: each pad plays the base hot cue (pitch_play_cueN) at
//    another semitone, like a keyboard: top row +1 to +4, bottom row -3
//    to 0. An empty base hot cue is set where the track is. SHIFT + pad
//    picks the base hot cue (pad 1-8 = hot cue 1-8).
// [AI-generated text, Claude (Anthropic) — end]
import Mixxx 1.0 as Mixxx
import QtQuick

QtObject {
    id: root

    required property string group
    readonly property int deck: group === "[Channel2]" ? 2 : 1
    // 0 samples, 1 Key Shift, 2 Pitch Play
    readonly property int mode: Math.round(sampleMode.value)
    readonly property int baseCue: Math.max(1, Math.min(8, Math.round(baseCueControl.value)))
    // Cutlab 1.32.11: Pitch Play options of the Tono tool
    // - holdKeys ("Mantener"): the note sounds while the pad is held and
    //   stops when it is released; off ("Enganchar") it keeps playing
    // - tempoChanges ("Tempo cambia"): the shift moves the speed too, like a
    //   record, instead of only the key
    property bool holdKeys: Mixxx.Application.configValue("[Cutlab]", "pitch_hold", "0") === "1"
    property bool tempoChanges: Mixxx.Application.configValue("[Cutlab]", "pitch_tempo", "0") === "1"
    // Semitones of the deck as shifted by the speed (tempoChanges)
    property int rateSteps: 0
    property real baseRatio: 1
    readonly property int semitones: root.tempoChanges ? root.rateSteps : Math.round(pitchAdjust.value)

    // Cutlab 1.33: Loop of Pitch Play: 0 off, or the beats of the loop that
    // starts with the note (1, 2, 4, 8)
    property int loopBeats: parseInt(Mixxx.Application.configValue("[Cutlab]", "pitch_loop", "0"))
    function setLoop(beats) {
        root.loopBeats = beats;
        Mixxx.Application.setConfigValue("[Cutlab]", "pitch_loop", String(beats));
        if (beats === 0) {
            // Off: the loop that is running stops too
            root.stopLoop();
        } else {
            // Cutlab 1.33.1: it starts now, in Key Shift as well as in Pitch
            // Play, whichever was set first
            loopControl.key = `beatloop_${beats}_activate`;
            loopControl.value = 1;
            loopControl.value = 0;
        }
    }
    function stopLoop() {
        if (loopEnabled.value > 0) {
            reloop.value = 1;
            reloop.value = 0;
        }
    }
    readonly property var keyShiftSteps: [1, 2, 3, 4, -1, -2, -3, -4]
    readonly property var pitchPlaySteps: [1, 2, 3, 4, -3, -2, -1, 0]

    function setHold(on) {
        root.holdKeys = on;
        Mixxx.Application.setConfigValue("[Cutlab]", "pitch_hold", on ? "1" : "0");
    }
    function setTempoChanges(on) {
        if (on === root.tempoChanges) {
            return;
        }
        root.setShift(0);
        root.tempoChanges = on;
        Mixxx.Application.setConfigValue("[Cutlab]", "pitch_tempo", on ? "1" : "0");
    }
    // The one place a shift is made: the key (pitch_adjust) or, with
    // tempoChanges, the speed of the deck
    function setShift(steps) {
        if (!root.tempoChanges) {
            pitchAdjust.value = steps;
            return;
        }
        if (root.rateSteps === 0) {
            root.baseRatio = rateRatio.value > 0 ? rateRatio.value : 1;
        }
        if (steps !== 0 && rateRange.value < 0.5) {
            rateRange.value = 0.5;
        }
        root.rateSteps = steps;
        rateRatio.value = steps === 0 ? root.baseRatio : root.baseRatio * Math.pow(2, steps / 12);
    }
    // The pad was let go (from the screen): Mantener stops the note
    function release(pad) {
        if (root.mode === 2 && root.holdKeys) {
            deckPlay.value = 0;
        }
    }
    // pad 0-7, top row first
    function keyShift(pad) {
        const step = root.keyShiftSteps[pad];
        root.setShift(root.semitones === step ? 0 : step);
    }
    function pitchPlay(pad) {
        const cue = root.baseCue;
        if (cueStatus.value <= 0) {
            cueSet.value = 1;
            cueSet.value = 0;
        }
        root.setShift(root.pitchPlaySteps[pad]);
        cuePlay.value = 1;
        cuePlay.value = 0;
        if (root.loopBeats > 0) {
            loopControl.key = `beatloop_${root.loopBeats}_activate`;
            loopControl.value = 1;
            loopControl.value = 0;
        }
    }
    function pickBaseCue(pad) {
        baseCueControl.value = pad + 1;
    }
    // From the screen: the same path as the controllers
    function press(pad, shift) {
        const counter = (Math.floor(keyPad.value / 100) + 1) % 1000;
        keyPad.value = counter * 100 + pad + 1 + (shift ? 10 : 0);
    }
    function setMode(mode) {
        sampleMode.value = mode;
    }
    // 1.32.6: leaving Key Shift / Pitch Play for samples brings the key of
    // the track back
    onModeChanged: {
        if (root.mode === 0 && root.semitones !== 0) {
            root.setShift(0);
        }
        // Leaving the tool: the loop of the note goes too
        if (root.mode === 0 && root.loopBeats > 0) {
            root.setLoop(0);
        }
    }

    property Mixxx.ControlProxy keyPad: Mixxx.ControlProxy {
        group: "[Cutlab]"
        key: `key_pad${root.deck}`
        onValueChanged: {
            const code = Math.round(value) % 100;
            if (value <= 0 || code < 1) {
                return;
            }
            const shift = code > 10;
            const pad = (shift ? code - 10 : code) - 1;
            if (pad < 0 || pad > 7) {
                return;
            }
            if (root.mode === 2) {
                if (shift) {
                    root.pickBaseCue(pad);
                } else {
                    root.pitchPlay(pad);
                }
            } else {
                // Key Shift, also when a controller sends it with the
                // screen in samples (the KEY SHIFT pads of the FLX4 set
                // the mode first)
                root.keyShift(pad);
            }
        }
    }
    property Mixxx.ControlProxy sampleMode: Mixxx.ControlProxy {
        group: "[Cutlab]"
        key: `sample_mode${root.deck}`
    }
    property Mixxx.ControlProxy baseCueControl: Mixxx.ControlProxy {
        group: "[Cutlab]"
        key: `pitch_play_cue${root.deck}`
    }
    property Mixxx.ControlProxy pitchAdjust: Mixxx.ControlProxy {
        group: root.group
        key: "pitch_adjust"
    }
    property Mixxx.ControlProxy cueStatus: Mixxx.ControlProxy {
        group: root.group
        key: `hotcue_${root.baseCue}_status`
    }
    property Mixxx.ControlProxy cueSet: Mixxx.ControlProxy {
        group: root.group
        key: `hotcue_${root.baseCue}_set`
    }
    property Mixxx.ControlProxy cuePlay: Mixxx.ControlProxy {
        group: root.group
        key: `hotcue_${root.baseCue}_gotoandplay`
    }
    property Mixxx.ControlProxy rateRatio: Mixxx.ControlProxy {
        group: root.group
        key: "rate_ratio"
    }
    property Mixxx.ControlProxy rateRange: Mixxx.ControlProxy {
        group: root.group
        key: "rateRange"
    }
    property Mixxx.ControlProxy deckPlay: Mixxx.ControlProxy {
        group: root.group
        key: "play"
    }
    property Mixxx.ControlProxy loopControl: Mixxx.ControlProxy {
        group: root.group
        key: "beatloop_4_activate"
    }
    property Mixxx.ControlProxy loopEnabled: Mixxx.ControlProxy {
        group: root.group
        key: "loop_enabled"
    }
    property Mixxx.ControlProxy reloop: Mixxx.ControlProxy {
        group: root.group
        key: "reloop_toggle"
    }
}
