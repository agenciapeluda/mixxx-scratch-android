import Mixxx 1.0 as Mixxx
import QtQuick

// The structure of the track loaded on a deck (intro, breaks, pauses,
// drops, outro), worked out from its waveform and beat grid once the
// analysis is done, how many bars are left to the next drop, and where the
// beat grid starts (for the beat lights).
// One per deck, made by the performance screen and shared by everything
// that shows it. It reads the track again when the analysis ends or the
// tempo changes, plus at most three late tries (2, 5 and 12 s): no polling
// while the deck plays or is scratched.
Item {
    id: root

    required property string group
    // What the analysis found
    property var detected: []
    // What the screen shows: the same, but if the DROP hot cue (pad 3) is
    // set, that is the drop. The hot cue and the detected drop are the same
    // thing for the countdown, the marks and the platter.
    readonly property var sections: {
        if (root.userDrop < 0) {
            return root.detected;
        }
        const list = root.detected.filter(section => section.type !== "drop");
        list.push({type: "drop", start: root.userDrop, end: Math.min(1, root.userDrop + 0.004)});
        list.sort((a, b) => a.start - b.start);
        return list;
    }
    // Where the DROP hot cue is, from 0 to 1, -1 when it is not set
    readonly property real userDrop: dropCueStatus.value > 0 && dropCueSamples.value > 0 && trackSamples.value > 0 ? Math.min(1, dropCueSamples.value / trackSamples.value) : -1
    // Seconds to the first beat of the grid, -1 without a grid
    property real firstBeat: -1
    readonly property bool loaded: loadedControl.value > 0
    readonly property real duration: durationControl.value
    readonly property real bpm: bpmControl.value
    // Bars to the start of the next drop, -1 without one ahead
    readonly property int barsToDrop: {
        if (!root.loaded || root.bpm <= 0 || root.duration <= 0 || root.nextDropStart < 0) {
            return -1;
        }
        const seconds = (root.nextDropStart - playPosition.value) * root.duration;
        return Math.ceil(seconds / (240 / root.bpm));
    }
    // Where the next drop starts, from 0 to 1, -1 without one ahead
    readonly property real nextDropStart: {
        const position = playPosition.value;
        for (let i = 0; i < root.sections.length; ++i) {
            if (root.sections[i].type === "drop" && root.sections[i].start > position) {
                return root.sections[i].start;
            }
        }
        return -1;
    }
    readonly property var player: Mixxx.PlayerManager.getPlayer(root.group)
    property int tries: 0
    readonly property var retryDelays: [2000, 5000, 12000]

    function refresh() {
        if (!root.loaded) {
            root.detected = [];
            root.firstBeat = -1;
            return;
        }
        root.detected = Mixxx.Cutlab.sections(root.group);
        root.firstBeat = Mixxx.Cutlab.firstBeat(root.group);
        if (root.detected.length === 0 && root.tries < root.retryDelays.length) {
            retry.interval = root.retryDelays[root.tries];
            root.tries += 1;
            retry.restart();
        }
    }
    // Once the burst of changes of a load or an analysis is over
    function refreshSoon() {
        settle.restart();
    }

    Mixxx.ControlProxy {
        id: loadedControl

        group: root.group
        key: "track_loaded"
        onValueChanged: {
            root.detected = [];
            root.firstBeat = -1;
            root.tries = 0;
            retry.stop();
            if (value > 0) {
                root.refreshSoon();
            }
        }
    }
    // The shared position reader (15 times a second)
    QtObject {
        id: playPosition

        readonly property real value: Clock.position(root.group)
    }
    Mixxx.ControlProxy {
        id: dropCueStatus

        group: root.group
        key: "hotcue_3_status"
    }
    Mixxx.ControlProxy {
        id: dropCueSamples

        group: root.group
        key: "hotcue_3_position"
    }
    Mixxx.ControlProxy {
        id: trackSamples

        group: root.group
        key: "track_samples"
    }
    Mixxx.ControlProxy {
        id: durationControl

        group: root.group
        key: "duration"
    }
    Mixxx.ControlProxy {
        id: bpmControl

        group: root.group
        key: "file_bpm"
        onValueChanged: {
            if (root.loaded) {
                root.tries = 0;
                root.refreshSoon();
            }
        }
    }
    // The analysis of the loaded track is over: its waveform and grid are in
    Connections {
        target: root.player

        function onAnalyzerProgressChanged() {
            if (root.player && root.player.analyzerProgress >= 1) {
                root.tries = 0;
                root.refreshSoon();
            }
        }
    }
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.34 (Lui): a track with no hot cue at all gets INTRO,
    // VERSO, DROP and OUTRO on pads 1-4 as soon as its structure is known
    // (the first analysis of a new track). Once per track: the tracks
    // done are kept (the last 500), so cues deleted on purpose stay gone.
    onDetectedChanged: root.autoCue()
    function autoCue() {
        if (!root.loaded || root.detected.length === 0 || root.duration <= 0 || trackRate.value <= 0) {
            return;
        }
        const track = root.player ? root.player.currentTrack : null;
        const location = track ? String(track.trackLocationUrl) : "";
        if (location === "") {
            return;
        }
        for (let n = 0; n < cueStatus.count; ++n) {
            const proxy = cueStatus.objectAt(n);
            if (!proxy || proxy.value > 0) {
                return;
            }
        }
        const tag = Qt.md5(location).substring(0, 10);
        const done = Mixxx.Application.configValue("[Cutlab]", "autocued", "");
        if (done.indexOf(tag) >= 0) {
            return;
        }
        // Same picks as holding an empty pad (HotcuePads.autoCues)
        const slotOf = {intro: 1, drop: 3, outro: 4};
        const placed = {};
        for (let i = 0; i < root.detected.length; ++i) {
            const section = root.detected[i];
            if (section.type === "pause") {
                continue;
            }
            let seconds = section.start * root.duration;
            if (section.type === "intro" && root.firstBeat >= 0) {
                seconds = root.firstBeat;
            }
            const slot = slotOf[section.type] || 2;
            if (placed[slot] === undefined) {
                placed[slot] = seconds;
            }
        }
        for (let slot = 1; slot <= 4; ++slot) {
            if (placed[slot] === undefined) {
                continue;
            }
            const set = cueSet.objectAt(slot - 1);
            const position = cuePosition.objectAt(slot - 1);
            if (!set || !position) {
                continue; // 1.33.37: not created yet (AI-generated, Claude)
            }
            set.value = 1;
            set.value = 0;
            position.value = Math.round(placed[slot] * trackRate.value * 2);
        }
        Mixxx.Application.setConfigValue("[Cutlab]", "autocued", (tag + "," + done).substring(0, 11 * 500));
    }
    Mixxx.ControlProxy {
        id: trackRate

        group: root.group
        key: "track_samplerate"
    }
    Instantiator {
        id: cueStatus

        model: 8
        delegate: Mixxx.ControlProxy {
            required property int index

            group: root.group
            key: `hotcue_${index + 1}_status`
        }
    }
    Instantiator {
        id: cueSet

        model: 4
        delegate: Mixxx.ControlProxy {
            required property int index

            group: root.group
            key: `hotcue_${index + 1}_set`
        }
    }
    Instantiator {
        id: cuePosition

        model: 4
        delegate: Mixxx.ControlProxy {
            required property int index

            group: root.group
            key: `hotcue_${index + 1}_position`
        }
    }
    // [AI-generated text, Claude (Anthropic) — end]
    Timer {
        id: settle

        interval: 400
        onTriggered: root.refresh()
    }
    Timer {
        id: retry

        onTriggered: root.refresh()
    }
    Component.onCompleted: {
        if (root.loaded) {
            root.refreshSoon();
        }
    }
}
