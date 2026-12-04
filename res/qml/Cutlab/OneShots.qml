import Mixxx 1.0 as Mixxx
import QtQuick

// The one shot and rhythmic effects of a deck, fired from the FX pad or
// from a controller through [Cutlab] fx_deckN (the code on press, 0 on
// release):
//  1 backspin, 2 brake, 3 censor (held), 4 echo out,
//  5 trans 1/8, 6 trans 1/16, 7 gater, 8 glitch (held),
//  9 filter down, 10 filter up, 11 reverb (held; 1.33.28, AI-generated, Claude)
//  12 wash out, 13 riser (held) (1.33.44, AI-generated, Claude)
//  14 build & brake (held) (1.33.46, AI-generated, Claude)
// Backspin and brake drive the deck like a hand on the platter, so they do
// nothing while the deck follows a timecode record.
Item {
    id: root

    required property string group
    readonly property int deckNumber: parseInt(group.replace(/\D/g, "")) || 1
    readonly property int unitNumber: deckNumber === 2 || deckNumber === 4 ? 2 : 1
    readonly property string unitGroup: `[EffectRack1_EffectUnit${unitNumber}]`
    readonly property string slotGroup: `[EffectRack1_EffectUnit${unitNumber}_Effect1]`
    readonly property bool dvs: vinylEnabled.value > 0
    // What is running: "", "backspin", "brake", "censor", "echoout", "trans", "gater", "glitch"
    property string running: ""
    // Beats of a backspin and a brake
    property real spinBeats: 2
    property real brakeBeats: 1

    signal fired(string name)

    function beatSeconds() {
        return 60 / Math.max(40, bpm.value > 0 ? bpm.value : 120);
    }

    // ---- Backspin and brake: the deck as if a hand spun or stopped it ----
    property real rampFrom: 0
    property real rampTo: 0
    property real rampMs: 0
    property real rampElapsed: 0
    property bool rampStops: true

    function ramp(from, to, ms, name) {
        if (root.dvs) {
            return;
        }
        root.rampFrom = from;
        root.rampTo = to;
        root.rampMs = ms;
        root.rampElapsed = 0;
        root.running = name;
        scratch.value = from;
        scratchEnable.value = 1;
        rampTimer.restart();
        root.fired(name);
    }
    // Cutlab 1.33.10: an optional length in beats (PAD FX: 1 on top, 2 below)
    function backspin(beats) {
        // Fast backwards, slowing down to a stop
        root.ramp(-14 * Math.max(0.5, rateRatio.value), 0, (beats > 0 ? beats : root.spinBeats) * root.beatSeconds() * 1000, "backspin");
    }
    function brake(beats) {
        root.ramp(Math.max(0.1, rateRatio.value), 0, (beats > 0 ? beats : root.brakeBeats) * root.beatSeconds() * 1000, "brake");
    }

    Timer {
        id: rampTimer

        interval: 16
        repeat: true
        onTriggered: {
            root.rampElapsed += interval;
            const t = Math.min(1, root.rampElapsed / Math.max(1, root.rampMs));
            // Exponential-ish slow down, like a platter losing speed
            const eased = 1 - Math.pow(1 - t, 2.2);
            scratch.value = root.rampFrom + (root.rampTo - root.rampFrom) * eased;
            if (t >= 1) {
                stop();
                scratch.value = 0;
                play.value = 0;
                scratchEnable.value = 0;
                root.running = "";
            }
        }
    }

    // ---- Censor: backwards while held, back where it would be ----
    function censor(on) {
        reverseRoll.value = on ? 1 : 0;
        root.running = on ? "censor" : "";
        if (on) {
            root.fired("censor");
        }
    }

    // ---- Echo out: echo on, the deck fades out over 4 beats ----
    property real volumeBefore: 1
    function echoOut(beats) {
        root.volumeBefore = volume.value;
        root.loadEffect("org.mixxx.effects.echo");
        slotEnabled.value = 1;
        unitEnabled.value = 1;
        routing.value = 1;
        unitMix.value = 1;
        unitSuper.parameter = 1;
        root.running = "echoout";
        root.rampElapsed = 0;
        root.rampMs = (beats > 0 ? beats : 4) * root.beatSeconds() * 1000;
        fadeTimer.restart();
        root.fired("echoout");
    }
    Timer {
        id: fadeTimer

        interval: 16
        repeat: true
        onTriggered: {
            root.rampElapsed += interval;
            const t = Math.min(1, root.rampElapsed / Math.max(1, root.rampMs));
            volume.value = root.volumeBefore * (1 - t);
            if (t >= 1) {
                stop();
                play.value = 0;
                tailTimer.restart();
            }
        }
    }
    // Let the echoes ring, then put the deck back as it was
    Timer {
        id: tailTimer

        interval: 2600
        onTriggered: {
            slotEnabled.value = 0;
            unitSuper.parameter = 0;
            volume.value = root.volumeBefore;
            root.running = "";
        }
    }

    // [AI-generated text, Claude (Anthropic) — start]
    // ---- 1.33.28 Filter down / up: the deck's filter knob (quick effect)
    // goes from where it is to closed (down) or to the high pass (up) over
    // 2 beats while held, and springs back in 150 ms on release ----
    property real filterBefore: 0.5
    property real filterFrom: 0.5
    property real filterTarget: 0.5
    property real filterMs: 1
    property real filterElapsed: 0
    property bool filterHeld: false
    function filterSweep(on, target, beats) {
        if (on) {
            if (!root.filterHeld) {
                root.filterBefore = quickSuper.value;
            }
            root.filterHeld = true;
            root.filterFrom = quickSuper.value;
            root.filterTarget = target;
            root.filterMs = (beats > 0 ? beats : 2) * root.beatSeconds() * 1000;
            root.running = "filter";
            root.fired("filter");
        } else {
            root.filterHeld = false;
            root.filterFrom = quickSuper.value;
            root.filterTarget = root.filterBefore;
            root.filterMs = 150;
            root.running = "";
        }
        root.filterElapsed = 0;
        filterTimer.restart();
    }
    Timer {
        id: filterTimer

        interval: 16
        repeat: true
        onTriggered: {
            root.filterElapsed += interval;
            const t = Math.min(1, root.filterElapsed / Math.max(1, root.filterMs));
            quickSuper.value = root.filterFrom + (root.filterTarget - root.filterFrom) * t;
            if (t >= 1) {
                stop();
            }
        }
    }
    Mixxx.ControlProxy {
        id: quickSuper

        group: `[QuickEffectRack1_${root.group}]`
        key: "super1"
    }

    // ---- 1.33.28 Reverb: on while held; on release the tail rings 2 s ----
    function reverb(on) {
        if (on) {
            reverbTail.stop();
            root.loadEffect("org.mixxx.effects.reverb");
            // 1.33.44: the send of the reverb follows the meta knob, which
            // was at 0, so the pad made no sound (AI-generated, Claude)
            parameter1.value = 0.85;
            slotMeta.value = 1;
            unitEnabled.value = 1;
            routing.value = 1;
            unitMix.value = 1;
            slotEnabled.value = 1;
            root.running = "reverb";
            root.fired("reverb");
        } else {
            reverbTail.restart();
        }
    }
    Timer {
        id: reverbTail

        interval: 2000
        onTriggered: {
            slotEnabled.value = 0;
            root.running = "";
        }
    }
    // [AI-generated text, Claude (Anthropic) — end]

    // [AI-generated text, Claude (Anthropic) — start]
    // ---- 1.33.44 Wash out (transition): the reverb grows while the deck
    // fades out over 4 beats, then it stops and the tail rings; the deck is
    // put back as it was. Like the echo out, with a reverb ----
    property real washVolume: 1
    function washOut() {
        washTail.stop();
        root.washVolume = volume.value;
        root.loadEffect("org.mixxx.effects.reverb");
        parameter1.value = 0.92;
        slotMeta.value = 0;
        unitEnabled.value = 1;
        routing.value = 1;
        unitMix.value = 1;
        slotEnabled.value = 1;
        root.running = "wash";
        root.washElapsed = 0;
        root.washMs = 4 * root.beatSeconds() * 1000;
        washTimer.restart();
        root.fired("wash");
    }
    property real washElapsed: 0
    property real washMs: 1
    Timer {
        id: washTimer

        interval: 16
        repeat: true
        onTriggered: {
            root.washElapsed += interval;
            const t = Math.min(1, root.washElapsed / Math.max(1, root.washMs));
            // The reverb comes in fast, the deck goes slower
            slotMeta.value = Math.min(1, t * 2);
            volume.value = root.washVolume * (1 - t);
            if (t >= 1) {
                stop();
                play.value = 0;
                washTail.restart();
            }
        }
    }
    Timer {
        id: washTail

        interval: 3500
        onTriggered: {
            slotEnabled.value = 0;
            slotMeta.value = 0;
            volume.value = root.washVolume;
            root.running = "";
        }
    }

    // ---- 1.33.44 Riser (transition): held, white noise grows and the
    // deck's filter opens to the high pass over 8 beats, the build up; on
    // release both go back at once, the drop ----
    property real riserElapsed: 0
    property real riserMs: 1
    function riser(on) {
        if (on) {
            root.loadEffect("org.mixxx.effects.whitenoise");
            slotMeta.value = 0;
            unitEnabled.value = 1;
            routing.value = 1;
            unitMix.value = 1;
            slotEnabled.value = 1;
            root.riserElapsed = 0;
            root.riserMs = 8 * root.beatSeconds() * 1000;
            riserTimer.restart();
            root.filterSweep(true, 0.85, 8);
            root.running = "riser";
            root.fired("riser");
        } else {
            riserTimer.stop();
            slotMeta.value = 0;
            slotEnabled.value = 0;
            root.filterSweep(false, 0);
            root.running = "";
        }
    }
    Timer {
        id: riserTimer

        interval: 16
        repeat: true
        onTriggered: {
            root.riserElapsed += interval;
            const t = Math.min(1, root.riserElapsed / Math.max(1, root.riserMs));
            // The noise replaces the signal: at most a third, it is loud
            slotMeta.value = 0.32 * t * t;
            if (t >= 1) {
                stop();
            }
        }
    }
    // [AI-generated text, Claude (Anthropic) — end]

    // [AI-generated text, Claude (Anthropic) — start]
    // ---- 1.33.46 Build & brake (transition, Lui): held, a loop roll that
    // gets shorter, 4 beats for a bar, 2 for a bar, 1 for two beats, then
    // ½ and ¼ for a beat each, while the filter opens; at the end, or on
    // release, the roll lets go and the record brakes to a stop. The track
    // ran on under the roll (slip), so it stops where it would be. Under a
    // timecode record there is no brake: it just lets go. ----
    readonly property var buildSteps: [[4, 4], [2, 4], [1, 2], [0.5, 1], [0.25, 1]]
    property int buildStep: -1
    property bool building: false
    function rollKey(beats) {
        return `beatlooproll_${beats}_activate`;
    }
    function setRoll(beats, on) {
        rollControl.key = root.rollKey(beats);
        rollControl.value = on ? 1 : 0;
    }
    function buildBrake(on) {
        if (on) {
            if (root.building) {
                return;
            }
            root.building = true;
            root.buildStep = 0;
            root.setRoll(root.buildSteps[0][0], true);
            buildTimer.interval = root.buildSteps[0][1] * root.beatSeconds() * 1000;
            buildTimer.restart();
            // 12 beats in all: the filter reaches the high pass at the end
            root.filterSweep(true, 0.85, 12);
            root.running = "build";
            root.fired("build");
        } else if (root.building) {
            root.endBuild();
        }
    }
    function endBuild() {
        buildTimer.stop();
        if (root.buildStep >= 0) {
            root.setRoll(root.buildSteps[root.buildStep][0], false);
        }
        root.buildStep = -1;
        root.building = false;
        root.filterSweep(false, 0);
        if (root.dvs) {
            root.running = "";
        } else {
            root.brake(2);
        }
    }
    Timer {
        id: buildTimer

        onTriggered: {
            const next = root.buildStep + 1;
            if (next >= root.buildSteps.length) {
                root.endBuild();
                return;
            }
            root.setRoll(root.buildSteps[root.buildStep][0], false);
            root.buildStep = next;
            root.setRoll(root.buildSteps[next][0], true);
            interval = root.buildSteps[next][1] * root.beatSeconds() * 1000;
            restart();
        }
    }
    Mixxx.ControlProxy {
        id: rollControl

        group: root.group
        key: "beatlooproll_4_activate"
    }
    // [AI-generated text, Claude (Anthropic) — end]

    // ---- Trans, gater and glitch: tremolo or glitch on beat, held ----
    function loadEffect(effectId) {
        const slot = Mixxx.EffectsManager.getEffectSlot(root.unitNumber, 1);
        if (slot && slot.effectId !== effectId) {
            slot.effectId = effectId;
        }
    }
    function rhythm(name, on, perBeat) {
        if (!on) {
            slotEnabled.value = 0;
            root.running = "";
            return;
        }
        if (name === "glitch") {
            root.loadEffect("org.mixxx.effects.glitch");
            // delay_time in beats
            parameter1.value = 1 / Math.max(1, perBeat);
        } else {
            root.loadEffect("org.mixxx.effects.tremolo");
            // depth, rate (cycles per beat), width (open part), waveform
            parameter1.value = 1;
            parameter2.value = perBeat;
            parameter3.value = name === "gater" ? 0.25 : 0.5;
            parameter4.value = 0.005;
        }
        unitEnabled.value = 1;
        routing.value = 1;
        unitMix.value = 1;
        slotEnabled.value = 1;
        root.running = name;
        root.fired(name);
    }

    function trigger(code, on, beats) {
        switch (code) {
        case 1:
            if (on) {
                root.backspin(beats);
            }
            break;
        case 2:
            if (on) {
                root.brake(beats);
            }
            break;
        case 3:
            root.censor(on);
            break;
        case 4:
            if (on) {
                root.echoOut(beats);
            }
            break;
        case 5:
            root.rhythm("trans", on, 2);
            break;
        case 6:
            root.rhythm("trans", on, 4);
            break;
        case 7:
            root.rhythm("gater", on, 2);
            break;
        case 8:
            root.rhythm("glitch", on, 4);
            break;
        case 9:
            root.filterSweep(on, 0.12);
            break;
        case 10:
            root.filterSweep(on, 0.88);
            break;
        case 11:
            root.reverb(on);
            break;
        case 12:
            if (on) {
                root.washOut();
            }
            break;
        case 13:
            root.riser(on);
            break;
        case 14:
            root.buildBrake(on);
            break;
        }
    }

    // From the controllers
    property int lastCode: 0
    Mixxx.ControlProxy {
        group: "[Cutlab]"
        key: `fx_deck${root.deckNumber}`
        onValueChanged: {
            const code = Math.round(value);
            if (code > 0) {
                root.lastCode = code;
                root.trigger(code, true);
            } else if (root.lastCode > 0) {
                root.trigger(root.lastCode, false);
                root.lastCode = 0;
            }
        }
    }

    Mixxx.ControlProxy {
        id: scratch

        group: root.group
        key: "scratch2"
    }
    Mixxx.ControlProxy {
        id: scratchEnable

        group: root.group
        key: "scratch2_enable"
    }
    Mixxx.ControlProxy {
        id: play

        group: root.group
        key: "play"
    }
    Mixxx.ControlProxy {
        id: rateRatio

        group: root.group
        key: "rate_ratio"
    }
    Mixxx.ControlProxy {
        id: bpm

        group: root.group
        key: "bpm"
    }
    Mixxx.ControlProxy {
        id: reverseRoll

        group: root.group
        key: "reverseroll"
    }
    Mixxx.ControlProxy {
        id: volume

        group: root.group
        key: "volume"
    }
    Mixxx.ControlProxy {
        id: vinylEnabled

        group: root.group
        key: "vinylcontrol_enabled"
    }
    Mixxx.ControlProxy {
        id: routing

        group: root.unitGroup
        key: `group_${root.group}_enable`
    }
    Mixxx.ControlProxy {
        id: unitEnabled

        group: root.unitGroup
        key: "enabled"
    }
    Mixxx.ControlProxy {
        id: unitMix

        group: root.unitGroup
        key: "mix"
    }
    Mixxx.ControlProxy {
        id: unitSuper

        group: root.unitGroup
        key: "super1"
    }
    Mixxx.ControlProxy {
        id: slotEnabled

        group: root.slotGroup
        key: "enabled"
    }
    Mixxx.ControlProxy {
        id: slotMeta

        group: root.slotGroup
        key: "meta"
    }
    Mixxx.ControlProxy {
        id: parameter1

        group: root.slotGroup
        key: "parameter1"
    }
    Mixxx.ControlProxy {
        id: parameter2

        group: root.slotGroup
        key: "parameter2"
    }
    Mixxx.ControlProxy {
        id: parameter3

        group: root.slotGroup
        key: "parameter3"
    }
    Mixxx.ControlProxy {
        id: parameter4

        group: root.slotGroup
        key: "parameter4"
    }
}
