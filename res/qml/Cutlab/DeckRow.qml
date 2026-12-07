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
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.9 (grid): with the panel of the deck open, PLAY, CUE and
    // SYNC turn into its tabs FADER · FX · samples (DVS has its own button)
    property int tool: 4
    readonly property bool tabsMode: root.toolsOpen && root.sideWidth > 0 && root.tool !== 6
    signal toolPicked(int tool)
    // [AI-generated text, Claude (Anthropic) — end]
    // The width of a button is a fifth of the row sideways (the last fifth
    // is left empty for the crossfader) and a fourth when upright
    property int slots: 4
    readonly property real buttonWidth: (width - spacing * (slots - 1)) / slots
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.9: the grid of the phone. The tools button takes the side
    // column (48 dp) and PLAY, CUE and SYNC a pad each (77 dp), so the row
    // lines up with the pads below. Left at -1, the old equal slots.
    // [AI-generated text, Claude (Anthropic) — end]
    property real sideWidth: -1
    property real padWidth: -1
    property real cornerRadius: -1
    readonly property real firstWidth: sideWidth > 0 ? sideWidth : buttonWidth
    readonly property real restWidth: padWidth > 0 ? padWidth : buttonWidth
    readonly property real buttonRadius: cornerRadius >= 0 ? cornerRadius : height / 2
    // Where the buttons end, on the side of the other deck
    readonly property real usedWidth: firstWidth + restWidth * 3 + spacing * 3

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
    // Stopping slows the deck down to a halt in stopMs, instead of cutting
    // the audio. Starting is immediate, with no ramp. A tap while it brakes
    // cancels the stop and the deck goes on at full speed.
    // Cutlab 1.33.51 (Lui): optional and settable, Ajustes > Interfaz y decks
    // ([Cutlab] play_brake: 0 none, 1 short, 2 medium, 3 long; play_ramp: the
    // start spins up too). Read on each press: it costs nothing between them.
    function brakeMs() {
        const idx = parseInt(Mixxx.Application.configValue("[Cutlab]", "play_brake", "1"));
        return [0, 350, 800, 1500][isNaN(idx) ? 1 : Math.max(0, Math.min(3, idx))];
    }
    function rampOnStart() {
        return Mixxx.Application.configValue("[Cutlab]", "play_ramp", "0") === "1";
    }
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
            // A tap in the middle of the brake: the deck was still playing,
            // so dropping the ramp puts it back at full speed
            rampTimer.stop();
            scratch.value = 0;
            scratchEnable.value = 0;
            return;
        }
        if (!root.loaded) {
            return;
        }
        if (root.playing) {
            const ms = root.brakeMs();
            if (ms > 0) {
                root.startRamp(Math.max(0.1, rateRatio.value), 0, ms, true);
            } else {
                play.value = 0;
            }
        } else {
            play.value = 1;
            if (root.rampOnStart()) {
                root.startRamp(0.05, Math.max(0.1, rateRatio.value), Math.max(250, root.brakeMs()), false);
            }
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

        // [AI-generated text, Claude (Anthropic) — start]
        // Grid: a 1 s blink, like the prototype; otherwise on the beat
        interval: root.sideWidth > 0 ? 500 : Math.round(30000 / Math.max(60, bpm.value > 0 ? bpm.value : 120))
        // [AI-generated text, Claude (Anthropic) — end]
        repeat: true
        running: root.loaded && !root.playing && cueIndicator.value <= 0
        onRunningChanged: on = false
        onTriggered: on = !on
    }

    // The tools of the deck
    CLButton {
        width: root.firstWidth
        height: root.height
        radius: root.buttonRadius
        // 1.33.20: DVS open is not "tools open" for this button (prototype) (AI-generated, Claude)
        icon: root.toolsOpen && root.tool !== 6 && root.sideWidth > 0 ? "close" : "mixer"
        iconSize: Math.min(22, height * 0.46)
        lit: root.toolsOpen && root.tool !== 6
        onClicked: root.toolsRequested()
    }
    // PLAY / PAUSE
    CLButton {
        visible: !root.tabsMode
        width: root.restWidth
        height: root.height
        radius: root.buttonRadius
        icon: root.showPlaying ? "pause" : "play"
        iconSize: Math.min(22, height * 0.46)
        // Cutlab 1.33.9: sounding, neutral grey with the pause (the deck
        // color is for the pads)
        fillColor: root.showPlaying ? (root.sideWidth > 0 ? "#3a3b4f" : Style.deckColor(root.group)) : Style.button
        highlighted: root.showPlaying && root.sideWidth <= 0
        // 1.33.12 (grid): the prototype border while sounding (AI-generated, Claude)
        borderColor: root.showPlaying && root.sideWidth > 0 ? "#50526a" : Style.buttonBorder
        onClicked: root.togglePlay()
    }
    // CUE, like a CDJ
    CLButton {
        visible: !root.tabsMode
        width: root.restWidth
        height: root.height
        radius: root.buttonRadius
        text: "CUE"
        fontSize: root.sideWidth > 0 ? 12 : Math.max(10, Math.min(14, height * 0.3, root.buttonWidth * 0.24))
        lit: root.cueLit
        // [AI-generated text, Claude (Anthropic) — start]
        // Grid: the orange of the prototype (steady on the cue, blinking
        // when stopped away from it)
        litColor: root.sideWidth > 0 ? "#f0a030" : Style.cue
        // [AI-generated text, Claude (Anthropic) — end]
        onPressedDown: cueDefault.value = 1
        onReleased: cueDefault.value = 0
    }
    // SYNC
    CLButton {
        visible: !root.tabsMode
        width: root.restWidth
        height: root.height
        radius: root.buttonRadius
        // On: filled in the deck color, bold (it says the beats are locked;
        // the leader carries a dot under the label)
        text: "SYNC"
        fontSize: root.sideWidth > 0 ? 12 : Math.max(10, Math.min(14, height * 0.3, root.buttonWidth * 0.24))
        fontWeight: sync.value > 0 ? Style.weightBold : Style.weightMedium
        // Cutlab 1.33.9 (grid): on, light neutral with dark text
        litColor: root.sideWidth > 0 ? "#c9cad8" : Style.deckColor(root.group)
        fillColor: sync.value > 0 && root.sideWidth > 0 ? "#c9cad8" : Style.button
        textColor: sync.value > 0 ? (root.sideWidth > 0 ? "#14152a" : Style.background) : Style.text
        borderColor: sync.value > 0 && root.sideWidth > 0 ? "#c9cad8" : Style.buttonBorder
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
            // 1.33.12 (grid): the 4 px dot of the prototype, in the text color
            anchors.bottomMargin: root.sideWidth > 0 ? parent.height / 2 - 12 : Math.max(3, parent.height * 0.12)
            width: root.sideWidth > 0 ? 4 : 5
            height: width
            radius: width / 2
            color: root.sideWidth > 0 ? "#14152a" : Style.background
            visible: sync.value > 0 && syncLeader.value > 0
        }
    }

    // [AI-generated text, Claude (Anthropic) — start]
    // The tabs of the open panel (grid): tint and border in the deck color
    Repeater {
        model: [
            {tool: 4, title: "EQ"},  // 1.33.24: EQ with two knobs (Lui, prototype)
            {tool: 3, title: "FX"},
            {tool: 1, title: "▦"}
        ]

        CLButton {
            required property var modelData

            // Any other tool (old Smart CFX, EQ) shows as FADER
            readonly property bool on: modelData.tool === 4 ? (root.tool !== 3 && root.tool !== 1) : root.tool === modelData.tool
            readonly property color deckColor: Style.deckColor(root.group)

            visible: root.tabsMode
            width: root.restWidth
            height: root.height
            radius: root.buttonRadius
            text: modelData.title
            icon: modelData.tool === 4 ? "knobs" : ""
            iconSize: 22
            fontSize: modelData.tool === 1 ? 18 : (modelData.tool === 4 ? 12 : 13)
            fontWeight: Font.Bold
            lit: on
            litColor: deckColor
            fillColor: on ? Qt.rgba(deckColor.r, deckColor.g, deckColor.b, 0.2) : Style.button
            onClicked: root.toolPicked(modelData.tool)
        }
    }
    // [AI-generated text, Claude (Anthropic) — end]
}
