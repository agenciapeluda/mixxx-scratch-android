import Mixxx 1.0 as Mixxx
import QtQuick

// The buttons of a deck over its pads: its tools (mixer, FX, stems...),
// PLAY, CUE and SYNC. Deck B is mirrored. CUE blinks with the
// tempo: on every beat while playing, at half beats while stopped away from
// the cue, steady on the cue. Hold SYNC to go back to the original tempo.
Row {
    id: root

    required property string group
    property bool mirrored: false
    property bool toolsOpen: false
    // The width of a button is a fifth of the row sideways (the last fifth
    // is left empty for the crossfader) and a fourth when upright
    property int slots: 4
    readonly property real buttonWidth: (width - spacing * (slots - 1)) / slots
    // Where the buttons end, on the side of the other deck
    readonly property real usedWidth: buttonWidth * 4 + spacing * 3

    readonly property bool loaded: trackLoaded.value > 0
    readonly property bool playing: play.value > 0
    readonly property bool cueLit: {
        if (!root.loaded) {
            return false;
        }
        if (root.playing) {
            return root.beatLit;
        }
        return cueIndicator.value > 0 || blink.on;
    }

    // The light of the beat is drawn a few ms after the sound reaches the
    // ear, so it is lit this much earlier (Cutlab 1.33.5; slightly late
    // before). Taken from the distance to the beat, not from beat_active.
    readonly property real visualLeadMs: 40
    readonly property bool beatLit: {
        if (bpm.value <= 0) {
            return beatActive.value > 0;
        }
        const lead = root.visualLeadMs / (60000 / bpm.value);
        return (beatDistance.value + lead) % 1 < 0.2;
    }

    signal toolsRequested

    layoutDirection: mirrored ? Qt.RightToLeft : Qt.LeftToRight
    spacing: 6

    Mixxx.ControlProxy {
        id: play

        group: root.group
        key: "play"
    }
    Mixxx.ControlProxy {
        id: trackLoaded

        group: root.group
        key: "track_loaded"
    }
    Mixxx.ControlProxy {
        id: cueIndicator

        group: root.group
        key: "cue_indicator"
    }
    Mixxx.ControlProxy {
        id: cueDefault

        group: root.group
        key: "cue_default"
    }
    Mixxx.ControlProxy {
        id: beatDistance

        group: root.group
        key: "beat_distance"
    }
    Mixxx.ControlProxy {
        id: beatActive

        group: root.group
        key: "beat_active"
    }
    Mixxx.ControlProxy {
        id: bpm

        group: root.group
        key: "bpm"
    }
    Mixxx.ControlProxy {
        id: syncLeader

        group: root.group
        key: "sync_leader"
    }
    Mixxx.ControlProxy {
        id: sync

        group: root.group
        key: "sync_enabled"
    }
    Mixxx.ControlProxy {
        id: rate

        group: root.group
        key: "rate"
    }

    // ---- Vinyl stop and start: the platter loses and gains speed ----
    // Stopping slows the deck down to a halt in stopMs and starting spins it
    // up in startMs, instead of cutting the audio. Tapping again while it
    // ramps jumps straight to the new state.
    readonly property int stopMs: 350
    readonly property int startMs: 180
    property real rampElapsed: 0
    property real rampMs: 0
    property real rampFrom: 0
    property real rampTo: 0
    property bool rampStopping: false

    // What the button shows: the state it is going to (a stop that is
    // braking already shows PLAY, a start that is spinning up shows PAUSE)
    readonly property bool showPlaying: rampTimer.running ? !root.rampStopping : root.playing
    property real rampNow: 0

    function togglePlay() {
        if (rampTimer.running) {
            // Cutlab 1.33.6: a tap in the middle of the ramp turns it around
            // from the speed it has now (before, a tap while stopping
            // finished the stop, and the button kept showing the old state)
            const from = Math.max(0, root.rampNow);
            const wasStopping = root.rampStopping;
            if (wasStopping) {
                play.value = 1;
                root.startRamp(from, Math.max(0.1, rateRatio.value), root.startMs, false);
            } else {
                root.startRamp(from, 0, root.stopMs, true);
            }
            return;
        }
        if (!root.loaded) {
            return;
        }
        if (root.playing) {
            root.startRamp(Math.max(0.1, rateRatio.value), 0, root.stopMs, true);
        } else {
            play.value = 1;
            root.startRamp(0, Math.max(0.1, rateRatio.value), root.startMs, false);
        }
    }
    function startRamp(from, to, ms, stopping) {
        root.rampFrom = from;
        root.rampTo = to;
        root.rampMs = ms;
        root.rampElapsed = 0;
        root.rampNow = from;
        root.rampStopping = stopping;
        scratch.value = from;
        scratchEnable.value = 1;
        rampTimer.restart();
    }
    Timer {
        id: rampTimer

        interval: 16
        repeat: true
        onTriggered: {
            root.rampElapsed += interval;
            const t = Math.min(1, root.rampElapsed / Math.max(1, root.rampMs));
            const eased = root.rampStopping ? 1 - Math.pow(1 - t, 2) : t * t;
            root.rampNow = root.rampFrom + (root.rampTo - root.rampFrom) * eased;
            scratch.value = root.rampNow;
            if (t >= 1) {
                stop();
                scratch.value = 0;
                scratchEnable.value = 0;
                if (root.rampStopping) {
                    play.value = 0;
                }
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
        id: rateRatio

        group: root.group
        key: "rate_ratio"
    }
    Timer {
        id: blink

        property bool on: false

        interval: Math.round(30000 / Math.max(60, bpm.value > 0 ? bpm.value : 120))
        repeat: true
        running: root.loaded && !root.playing && cueIndicator.value <= 0
        onRunningChanged: on = false
        onTriggered: on = !on
    }

    // The tools of the deck
    CLButton {
        width: root.buttonWidth
        height: root.height
        radius: height / 2
        icon: "mixer"
        iconSize: Math.min(22, height * 0.46)
        lit: root.toolsOpen
        onClicked: root.toolsRequested()
    }
    // PLAY / PAUSE
    CLButton {
        width: root.buttonWidth
        height: root.height
        radius: height / 2
        icon: root.showPlaying ? "pause" : "play"
        iconSize: Math.min(22, height * 0.46)
        fillColor: root.showPlaying ? Style.deckColor(root.group) : "#1d1b33"
        highlighted: root.showPlaying
        onClicked: root.togglePlay()
    }
    // CUE, like a CDJ
    CLButton {
        width: root.buttonWidth
        height: root.height
        radius: height / 2
        text: "CUE"
        fontSize: Math.max(10, Math.min(14, height * 0.3, root.buttonWidth * 0.24))
        lit: root.cueLit
        litColor: Style.cue
        onPressedDown: cueDefault.value = 1
        onReleased: cueDefault.value = 0
    }
    // SYNC
    CLButton {
        width: root.buttonWidth
        height: root.height
        radius: height / 2
        // On: filled in the deck color, bold (it says the beats are locked;
        // the leader carries a dot under the label)
        text: "SYNC"
        fontSize: Math.max(10, Math.min(14, height * 0.3, root.buttonWidth * 0.24))
        fontWeight: sync.value > 0 ? Style.weightBold : Style.weightMedium
        litColor: Style.deckColor(root.group)
        textColor: sync.value > 0 ? Style.background : Style.text
        highlighted: sync.value > 0
        onClicked: sync.value = sync.value > 0 ? 0 : 1
        onPressAndHold: {
            sync.value = 0;
            rate.value = 0;
        }

        // The leader: a dot inside the button, not in the label, so the
        // label never grows past the button
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Math.max(3, parent.height * 0.12)
            width: 5
            height: 5
            radius: 2.5
            color: Style.background
            visible: sync.value > 0 && syncLeader.value > 0
        }
    }
}
