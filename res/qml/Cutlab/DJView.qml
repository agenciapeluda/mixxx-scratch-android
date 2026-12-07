import "../Library" as LibraryComponent
import Mixxx 1.0 as Mixxx
import QtQuick
import QtQuick.Controls

// The Cutlab performance screen: both tracks at the top, the decks with
// their tempo columns on the sides, three views in the middle (turntables
// and mixer, upright waveforms, pads) and play, cue and crossfader at the
// bottom. The library opens over everything.
Rectangle {
    id: root

    // 0 turntables and mixer, 1 waveforms, 2 pads
    // The waveforms by default, like djay; the last one picked is kept
    property bool tools1: false
    property bool tools2: false
    // The mixer first: the tools button of a deck opens it
    property int tool1: 4
    property int tool2: 4
    // [AI-generated text, Claude (Anthropic)] 1.33.24: the last tool of the side button (FADER, FX, samples; never DVS), to come back to it
    property int sideTool1: 4
    property int sideTool2: 4
    // The deck whose tools opened last (upright only one is shown)
    property string lastTools: ""
    // What the 8 pads of each deck do: 0 hot cues, 1 rolls, 2 samples,
    // 3 Scratch (letsktch!), 4 Stems, 5 DVS (1.31)
    property int padMode1: 0
    property int padMode2: 0
    // The pads big, over the stage
    // Portrait: the pads on show. Landscape: the pads hidden under the
    // dials (the info strip shows), the same arrow as the extended waves
    property bool padsBig: false
    property bool padsHiddenDial: false
    // With the extended waveforms the pads are hidden by default (▲ shows
    // them); the choice is kept
    property bool padsHiddenOnda: Mixxx.Application.configValue("[Cutlab]", "pads_hidden_onda", "1") === "1"
    function setPadsHiddenOnda(hidden) {
        root.padsHiddenOnda = hidden;
        Mixxx.Application.setConfigValue("[Cutlab]", "pads_hidden_onda", hidden ? "1" : "0");
    }
    readonly property bool libraryOpen: library.visible
    // Cutlab 1.33.6: on a tablet (sideways, big enough) the library stays
    // docked under the decks, like Serato on a tablet, and doesn't cover
    // them. "[Cutlab] tablet_layout" = 0 turns it off. The phone keeps the
    // library that opens over everything.
    // 1.33.30 (Lui): from 560 high, so 8" tablets like the Galaxy Tab A9
    // (about 1005 x 600 dp) get it too (AI-generated, Claude)
    // 1.33.42 (Lui): a tablet is the phone in big, with the library opening
    // over everything like on the phone; the library docked under the
    // decks stays for a desktop version, only with "[Cutlab] tablet_layout"
    // = 1. (1.33.41 counted the keyboard in the height: on the S23 the
    // keyboard switched this on and the search vanished.) (AI-generated, Claude)
    readonly property bool tablet: !root.portrait && root.height >= 500 && root.width >= 800 &&
            Mixxx.Application.configValue("[Cutlab]", "tablet_layout", "0") === "1"
    readonly property real tabletLibraryHeight: Math.round(root.height * 0.38)
    onTabletChanged: {
        if (root.tablet) {
            if (Mixxx.Application.configValue("[Cutlab]", "folders_done", "0") === "1") {
                library.open("");
            }
        } else {
            library.visible = false;
            root.releaseFocus();
        }
    }
    // The screen on show, for the frame times per screen of the
    // diagnostics (1.30)
    readonly property string screenName: {
        if (folderSetup.visible) {
            return qsTr("Carpetas");
        }
        if (library.visible && !root.tablet) {
            return qsTr("Biblioteca");
        }
        const toolNames = [qsTr("Stems"), qsTr("Cues"), qsTr("Loop"), qsTr("FX"), qsTr("Mezcla")];
        if (root.tools1 || root.tools2) {
            const tool = root.tools1 ? root.tool1 : root.tool2;
            return qsTr("Herramienta %1").arg(toolNames[Math.max(0, Math.min(4, tool))]);
        }
        if (root.padsBig) {
            return qsTr("Pads");
        }
        if (root.waveMode === "extended") {
            return root.padsHiddenOnda ? qsTr("Onda") : qsTr("Onda + pads");
        }
        return qsTr("Dial + pads");
    }
    onScreenNameChanged: Mixxx.Cutlab.setScreen(root.screenName)
    // Held upright, the screen switches to the one hand layout. Turning the
    // phone, Android reports the new size in steps (width first, height
    // later): the layout follows once the size has stayed the same for a
    // moment, so it is never built for half a screen.
    readonly property bool portraitNow: height > width * 1.05
    property bool portrait: portraitNow
    onPortraitNowChanged: rotationSettle.restart()
    onWidthChanged: if (rotationSettle.running) rotationSettle.restart()
    onHeightChanged: if (rotationSettle.running) rotationSettle.restart()
    Timer {
        id: rotationSettle

        interval: 220
        onTriggered: root.portrait = root.portraitNow
    }

    signal settingsRequested
    signal autoDJRequested
    signal classicLayoutRequested
    signal xyPadRequested

    color: Style.background

    // Where the focus goes back when a menu, a sheet or the library closes.
    // Without it Qt gives it back to the last field that had it, the hidden
    // search of the library, and Android opens the keyboard.
    Item {
        id: focusSink

        focus: true
    }
    function releaseFocus() {
        focusSink.forceActiveFocus();
        Qt.inputMethod.hide();
    }

    // Effect unit 1 plays on deck 1 and unit 2 on deck 2, like the FX of
    // djay: an effect is heard as soon as it is on, from the screen or from
    // a controller
    Component.onCompleted: {
        // 1.33.48 (Lui): the waves follow the screen (120 fps on the S23, 60
        // on the Tab A9: the display draws them at most at its own rate).
        // Once: the old default (60) goes to the new one, and a rate
        // picked later in Ajustes stays (AI-generated, Claude)
        if (Mixxx.Application.configValue("[Cutlab]", "fps_follow_screen", "") === "") {
            if (Mixxx.Config.waveformFrameRate <= 60) {
                Mixxx.Config.waveformFrameRate = 120;
            }
            Mixxx.Application.setConfigValue("[Cutlab]", "fps_follow_screen", "1");
        }
        // Cutlab 1.32.0: in show mode the analysis waits from the start
        Mixxx.Cutlab.setAnalysisHeld(root.holdAnalysis);
        // From here on the layout turns only through rotationSettle
        root.portrait = root.portraitNow;
        Mixxx.Cutlab.setScreen(root.screenName);
        if (root.tablet && Mixxx.Application.configValue("[Cutlab]", "folders_done", "0") === "1") {
            library.open("");
        }
        // RGB waveforms once, as the new default (after that, what you pick
        // in the settings stays)
        if (Mixxx.Application.configValue("[Cutlab]", "rgb_default", "0") !== "1") {
            Mixxx.Config.waveformType = Mixxx.WaveformDisplay.Type.RGB;
            Mixxx.Application.setConfigValue("[Cutlab]", "rgb_default", "1");
        }
        // 1.25: the waveforms at 60 fps (smooth on any phone, two
        // waveforms and two dials at 120 fps can't keep up) and one zoom
        // for both, once; later choices in the settings stay
        if (Mixxx.Application.configValue("[Cutlab]", "fps60_default", "0") !== "1") {
            Mixxx.Config.waveformFrameRate = 60;
            Mixxx.Config.waveformZoomSynchronization = true;
            Mixxx.Application.setConfigValue("[Cutlab]", "fps60_default", "1");
        }
        fxRoute1.value = 1;
        fxRoute2.value = 1;
        fxMix1.value = 1;
        fxMix2.value = 1;
        Shots.deck1 = shots1;
        Shots.deck2 = shots2;
        Shots.engine1 = fxEngine1;
        Shots.engine2 = fxEngine2;
        Live.deck1 = live1;
        Live.deck2 = live2;
        if (Mixxx.Application.configValue("[Cutlab]", "folders_done", "0") !== "1") {
            firstRun.start();
        }
    }

    // The one shot effects of each deck, fired from the FX pad or from the
    // pads of a controller
    OneShots {
        id: shots1

        group: "[Channel1]"
    }
    OneShots {
        id: shots2

        group: "[Channel2]"
    }
    // What the FX pad of each deck plays, also with the pad closed: the FX
    // button of the Mixtour and the BEAT FX lever of the REV1 turn it on
    // and off at the first press
    FxEngine {
        id: fxEngine1

        group: "[Channel1]"
        onPlayingChanged: fxIdle1.restart()
        onEffectChanged: fxIdle1.restart()
    }
    FxEngine {
        id: fxEngine2

        group: "[Channel2]"
        onPlayingChanged: fxIdle2.restart()
        onEffectChanged: fxIdle2.restart()
    }
    // [AI-generated text, Claude (Anthropic) — start]
    // 1.31: what the controllers ask of Cutlab, Key Shift / Pitch Play,
    // Smart CFX and Smart Fader
    CutlabBridge {
        host: root
    }

    // 1.33.45: the player notification with the track that sounds
    // (AI-generated, Claude)
    NowPlaying {
    }
    // [AI-generated text, Claude (Anthropic) — end]
    // A music record on the turntable: EN VIVO (passthrough) and Capturar
    LiveCapture {
        id: live1

        group: "[Channel1]"
    }
    LiveCapture {
        id: live2

        group: "[Channel2]"
    }

    // BPM, key and waveform of the tracks never played, in the background a
    // while after the start, so the library shows them without playing them
    // Never while a deck plays: it waits until both are stopped
    Timer {
        interval: 60000
        repeat: true
        running: Mixxx.Application.configValue("[Cutlab]", "auto_analyze", "1") === "1"
        onTriggered: {
            if (playing1.value <= 0 && playing2.value <= 0) {
                Mixxx.Cutlab.analyzeMissing();
                stop();
            }
        }
    }
    // The analysis waits while a deck plays (it would take the CPU of the
    // screen and the audio) and goes on once both stop
    readonly property bool anyPlaying: playing1.value > 0 || playing2.value > 0
    // Cutlab 1.32.0: and all the time in show mode
    readonly property bool holdAnalysis: root.anyPlaying || Mixxx.Cutlab.showMode
    onHoldAnalysisChanged: Mixxx.Cutlab.setAnalysisHeld(root.holdAnalysis)
    Mixxx.ControlProxy {
        id: playing1

        group: "[Channel1]"
        key: "play_latched"
    }
    Mixxx.ControlProxy {
        id: playing2

        group: "[Channel2]"
        key: "play_latched"
    }

    // ---- Stems by themselves: every track loaded on a deck is separated in
    // the background (on the phone, without internet) when it has no stems
    property bool stemsAuto: Mixxx.Application.configValue("[Cutlab]", "stems_auto", "0") === "1"
    function setStemsAuto(on) {
        root.stemsAuto = on;
        Mixxx.Application.setConfigValue("[Cutlab]", "stems_auto", on ? "1" : "0");
    }
    function stemModel() {
        return Mixxx.Stems.defaultModel === "htdemucs" && Mixxx.Stems.htdemucsInstalled ? "htdemucs" : "spleeter";
    }
    function separateLoaded(group) {
        const player = Mixxx.PlayerManager.getPlayer(group);
        const track = player ? player.currentTrack : null;
        if (!root.stemsAuto || !track || !Mixxx.Stems.spleeterInstalled && root.stemModel() === "spleeter") {
            return;
        }
        const url = track.trackLocationUrl;
        if (url.toString() !== "" && !Mixxx.Stems.hasStems(url)) {
            Mixxx.Stems.separateTrack(url, root.stemModel(), false);
        }
    }
    Repeater {
        model: ["[Channel1]", "[Channel2]"]

        Item {
            id: autoStems

            required property string modelData

            Mixxx.ControlProxy {
                group: autoStems.modelData
                key: "track_loaded"
                onValueChanged: {
                    if (value > 0) {
                        // Once the deck has its track
                        Qt.callLater(root.separateLoaded, autoStems.modelData);
                    }
                }
            }
        }
    }

    // ---- Keylock on by default: changing the tempo keeps the key
    // (time-stretching), like djay and Serato. KEY next to the hot cues
    // turns it off
    Repeater {
        model: Mixxx.Application.configValue("[Cutlab]", "keylock_default", "1") === "1" ? ["[Channel1]", "[Channel2]"] : []

        Item {
            id: keylockDefault

            required property string modelData

            Mixxx.ControlProxy {
                id: keylock

                group: keylockDefault.modelData
                key: "keylock"
            }
            Component.onCompleted: keylock.value = 1
        }
    }

    // ---- The light screen, for phones that lag: no scrolling waveforms,
    // bigger platters, fewer animations
    // The look of the main screen: "onda" like djay (the waveforms upright
    // in the middle) or "dial" like Serato (big dials, the waveforms one
    // above the other). Only the one on screen is loaded. Upright, Dial is
    // the light screen (platters, no scrolling waveforms).
    // The waveforms: "vertical" (upright, side by side), "horizontal" (one
    // above the other) or "extended" (the whole width, no dials)
    property string waveMode: {
        const stored = Mixxx.Application.configValue("[Cutlab]", "wave_mode", "vertical");
        return ["vertical", "horizontal", "extended"].indexOf(stored) >= 0 ? stored : "vertical";
    }
    function setWaveMode(mode) {
        root.waveMode = mode;
        Mixxx.Application.setConfigValue("[Cutlab]", "wave_mode", mode);
    }
    // The decks as dials (tempo and time) or as turntables
    property string deckLook: Mixxx.Application.configValue("[Cutlab]", "deck_look", "dial") === "platter" ? "platter" : "dial"
    function setDeckLook(look) {
        root.deckLook = look;
        Mixxx.Application.setConfigValue("[Cutlab]", "deck_look", look);
    }

    // The tools of a deck open in its half (FX too): the waveforms stay
    function toggleTools(group) {
        // [AI-generated text, Claude (Anthropic) — start]
        // Cutlab 1.33.20: as in the prototype, the side button is its own
        // thing and DVS is another: with DVS open the button opens FADER over
        // it (it used to reopen the last tool, DVS, so both buttons did the
        // same); with FADER, FX or samples open it closes them.
        const open = group === "[Channel2]" ? root.tools2 : root.tools1;
        const tool = group === "[Channel2]" ? root.tool2 : root.tool1;
        if (open && tool !== 6) {
            root.closeTools(group);
        } else {
            // 1.33.24: back where it was left (FX stays FX), not always FADER
            root.openTool(group, group === "[Channel2]" ? root.sideTool2 : root.sideTool1);
        }
        // [AI-generated text, Claude (Anthropic) — end]
    }
    function setTool(group, tool) {
        root.rememberSideTool(group, tool);
        if (group === "[Channel2]") {
            root.tool2 = tool;
        } else {
            root.tool1 = tool;
        }
        if (tool === 3) {
            (group === "[Channel2]" ? fxIdle2 : fxIdle1).restart();
        }
    }
    function closeTools(group) {
        if (group === "[Channel2]") {
            root.tools2 = false;
            root.fxAuto2 = false;
        } else {
            root.tools1 = false;
            root.fxAuto1 = false;
        }
    }

    // On the first start, pick the music folders
    Timer {
        id: firstRun

        interval: 1500
        onTriggered: folderSetup.open()
    }

    // Turning the browse knob of a controller opens the library; LOAD
    // loads and closes it
    // The browse knob with the library closed: in the menu it moves and
    // picks, in the music folders it moves and LOAD builds the library,
    // elsewhere it opens the library. The settings handle it themselves.
    Mixxx.ControlProxy {
        id: modalOpen

        group: "[Cutlab]"
        key: "modal_open"
    }
    LibraryComponent.Control {
        enabled: !library.visible && modalOpen.value <= 0

        onMoveVertical: offset => {
            if (mainMenu.opened) {
                mainMenu.move(offset > 0 ? 1 : -1);
            } else if (folderSetup.visible) {
                folderSetup.knobMove(offset);
            } else if (root.knobMayOpenLibrary()) {
                root.openLibrary("");
                // [AI-generated text, Claude (Anthropic) — start]
                // 1.31: the same turn already moves the pick
                if (library.visible) {
                    library.knobMoveAfterOpen(offset);
                }
                // [AI-generated text, Claude (Anthropic) — end]
            }
        }
        onLoadSelectedTrack: (group, play) => {
            console.info("CUTLAB-LOAD deck view", group, "library visible", library.visible, "may open", root.knobMayOpenLibrary());
            if (mainMenu.opened) {
                mainMenu.close();
            } else if (folderSetup.visible) {
                folderSetup.apply();
            } else if (group && group.startsWith("[Channel") && !library.visible && root.knobMayOpenLibrary()) {
                // [AI-generated text, Claude (Anthropic) — start]
                // 1.33.42 (Lui): LOAD with the library closed opens it for
                // that deck (1.31 loaded the last pick straight away, so the
                // library never showed up); with it open, the library loads
                // the picked track
                root.openLibrary(group);
                // [AI-generated text, Claude (Anthropic) — end]
            }
        }
        onLoadSelectedTrackIntoNextAvailableDeck: play => {
            if (folderSetup.visible) {
                folderSetup.apply();
            }
        }
    }

    // An effect turned on from a controller opens the FX pad of its deck,
    // and it closes again a moment after all its effects are off
    // Effects switched on while the app starts don't open the pad
    property bool fxArmed: false
    Timer {
        interval: 4000
        running: true
        onTriggered: root.fxArmed = true
    }
    property bool fxAuto1: false
    property bool fxAuto2: false
    function fxStateChanged(deck) {
        // 1.30: an effect turned on no longer opens the pad (the FX button
        // and the lever play it with the pad closed); a pad opened before
        // by a controller still closes once its effects are off
        if (!root.fxArmed) {
            return;
        }
        const on = deck === 1
            ? [fxSlot11, fxSlot12, fxSlot13].some(c => c.value > 0)
            : [fxSlot21, fxSlot22, fxSlot23].some(c => c.value > 0);
        (deck === 1 ? fxIdle1 : fxIdle2).restart();
        if (on) {
            (deck === 1 ? fxClose1 : fxClose2).stop();
        } else if (deck === 1 ? root.fxAuto1 : root.fxAuto2) {
            (deck === 1 ? fxClose1 : fxClose2).restart();
        }
    }
    // 1.32.10: the FX panel opened by hand also closes itself when no
    // effect is playing for a while (it used to stay open for good)
    Timer {
        id: fxIdle1

        interval: 7000
        onTriggered: {
            if (root.tools1 && root.tool1 === 3 && !fxEngine1.playing && ![fxSlot11, fxSlot12, fxSlot13].some(c => c.value > 0)) {
                root.tools1 = false;
                root.fxAuto1 = false;
            }
        }
    }
    Timer {
        id: fxIdle2

        interval: 7000
        onTriggered: {
            if (root.tools2 && root.tool2 === 3 && !fxEngine2.playing && ![fxSlot21, fxSlot22, fxSlot23].some(c => c.value > 0)) {
                root.tools2 = false;
                root.fxAuto2 = false;
            }
        }
    }
    Timer {
        id: fxClose1

        interval: 2500
        onTriggered: {
            if (root.fxAuto1) {
                root.tools1 = false;
                root.fxAuto1 = false;
            }
        }
    }
    Timer {
        id: fxClose2

        interval: 2500
        onTriggered: {
            if (root.fxAuto2) {
                root.tools2 = false;
                root.fxAuto2 = false;
            }
        }
    }
    Mixxx.ControlProxy {
        id: fxSlot11

        group: "[EffectRack1_EffectUnit1_Effect1]"
        key: "enabled"
        onValueChanged: root.fxStateChanged(1)
    }
    Mixxx.ControlProxy {
        id: fxSlot12

        group: "[EffectRack1_EffectUnit1_Effect2]"
        key: "enabled"
        onValueChanged: root.fxStateChanged(1)
    }
    Mixxx.ControlProxy {
        id: fxSlot13

        group: "[EffectRack1_EffectUnit1_Effect3]"
        key: "enabled"
        onValueChanged: root.fxStateChanged(1)
    }
    Mixxx.ControlProxy {
        id: fxSlot21

        group: "[EffectRack1_EffectUnit2_Effect1]"
        key: "enabled"
        onValueChanged: root.fxStateChanged(2)
    }
    Mixxx.ControlProxy {
        id: fxSlot22

        group: "[EffectRack1_EffectUnit2_Effect2]"
        key: "enabled"
        onValueChanged: root.fxStateChanged(2)
    }
    Mixxx.ControlProxy {
        id: fxSlot23

        group: "[EffectRack1_EffectUnit2_Effect3]"
        key: "enabled"
        onValueChanged: root.fxStateChanged(2)
    }
    // The FX button of the Mixtour turns the quick effect of its channel on
    function quickFxChanged(deck, on) {
        if (!root.fxArmed) {
            return;
        }
        if (!on) {
            root.fxStateChanged(deck);
        }
    }
    Mixxx.ControlProxy {
        group: "[QuickEffectRack1_[Channel1]]"
        key: "enabled"
        onValueChanged: root.quickFxChanged(1, value > 0)
    }
    Mixxx.ControlProxy {
        group: "[QuickEffectRack1_[Channel2]]"
        key: "enabled"
        onValueChanged: root.quickFxChanged(2, value > 0)
    }
    // A mapping can also ask for the pad directly
    Mixxx.ControlProxy {
        group: "[Cutlab]"
        key: "fx_open1"
        onValueChanged: {
            if (value > 0) {
                root.openTool("[Channel1]", 3);
            }
        }
    }
    Mixxx.ControlProxy {
        group: "[Cutlab]"
        key: "fx_open2"
        onValueChanged: {
            if (value > 0) {
                root.openTool("[Channel2]", 3);
            }
        }
    }
    property bool showDiagnostics: Mixxx.Application.configValue("[Cutlab]", "diagnostics", "0") === "1"
    Mixxx.ControlProxy {
        id: fxRoute1

        group: "[EffectRack1_EffectUnit1]"
        key: "group_[Channel1]_enable"
    }
    Mixxx.ControlProxy {
        id: fxRoute2

        group: "[EffectRack1_EffectUnit2]"
        key: "group_[Channel2]_enable"
    }
    Mixxx.ControlProxy {
        id: fxMix1

        group: "[EffectRack1_EffectUnit1]"
        key: "mix"
    }
    Mixxx.ControlProxy {
        id: fxMix2

        group: "[EffectRack1_EffectUnit2]"
        key: "mix"
    }

    // When the library last closed. A controller sends more after LOAD (the
    // release, a nudge of the knob): for a moment the knob and BROWSE don't
    // open the library again
    property real libraryClosedAt: 0
    function knobMayOpenLibrary() {
        return Date.now() - root.libraryClosedAt > 800;
    }
    function openLibrary(group) {
        if (folderSetup.visible) {
            return;
        }
        if (Mixxx.Application.configValue("[Cutlab]", "folders_done", "0") !== "1") {
            folderSetup.open();
            return;
        }
        if (library.visible) {
            library.targetGroup = group || "";
            return;
        }
        // 1.33.23: the menu and the library never on top of each other (AI-generated, Claude)
        if (mainMenu.opened) {
            mainMenu.close();
        }
        library.open(group);
    }
    // FX SLOT 1, 2, 3 of a controller pick the effect of the FX pad and the
    // BEAT FX lever plays it; both open the pad of the deck
    Repeater {
        model: 2

        Item {
            id: fxControls

            required property int index
            readonly property string group: index === 0 ? "[Channel1]" : "[Channel2]"

            Mixxx.ControlProxy {
                group: "[Cutlab]"
                key: `fx_select${fxControls.index + 1}`
                onValueChanged: {
                    if (value <= 0) {
                        return;
                    }
                    Shots.selectBank(fxControls.group, Math.floor(value / 1000) - 1);
                    root.showFxPad(fxControls.group);
                }
            }
            // SHIFT + FX of the Mixtour: the next (or previous) effect of
            // the FX pad, through all the banks
            Mixxx.ControlProxy {
                group: "[Cutlab]"
                key: `fx_next${fxControls.index + 1}`
                onValueChanged: if (value > 0) Shots.step(fxControls.group, 1)
            }
            Mixxx.ControlProxy {
                group: "[Cutlab]"
                key: `fx_prev${fxControls.index + 1}`
                onValueChanged: if (value > 0) Shots.step(fxControls.group, -1)
            }
            // A button of a controller mapped to letsktch!
            Mixxx.ControlProxy {
                group: "[Cutlab]"
                key: `letsktch${fxControls.index + 1}`
                onValueChanged: if (value > 0) letsktch.toggle(fxControls.group)
            }
            Mixxx.ControlProxy {
                group: "[Cutlab]"
                key: `fx_on${fxControls.index + 1}`
                // Plays at once in the FxEngine of the deck; 1.32.9: and
                // opens the FX pad, so the effect that sounds is on screen
                // (it closes by itself a while after, as with FX SLOT)
                onValueChanged: {
                    const on = value > 0;
                    if (on) {
                        root.showFxPad(fxControls.group);
                    }
                    if (fxControls.index === 0) {
                        Shots.engaged1 = on;
                    } else {
                        Shots.engaged2 = on;
                    }
                }
            }
        }
    }
    function showFxPad(group) {
        const deck = group === "[Channel2]" ? 2 : 1;
        (deck === 1 ? fxClose1 : fxClose2).stop();
        const open = deck === 1 ? (root.tools1 && root.tool1 === 3) : (root.tools2 && root.tool2 === 3);
        if (!open) {
            root.openTool(group, 3);
            if (deck === 1) {
                root.fxAuto1 = true;
            } else {
                root.fxAuto2 = true;
            }
        }
    }

    // The browse knob of a controller was pressed
    Mixxx.ControlProxy {
        group: "[Cutlab]"
        key: "browse_press"
        onValueChanged: {
            if (modalOpen.value > 0) {
                return;
            }
            if (mainMenu.opened) {
                mainMenu.activate();
            } else if (folderSetup.visible) {
                folderSetup.knobPress();
            } else if (library.visible) {
                library.browsePress();
            } else if (root.knobMayOpenLibrary()) {
                root.openLibrary("");
            }
        }
    }
    function openQueue() {
        library.open("");
        library.showSection(3);
    }
    function toggleLibrary() {
        if (library.visible) {
            library.close();
        } else {
            root.openLibrary("");
        }
    }
    // letsktch!: the deck it plays on ("" off), and its engine for the
    // Scratch pads
    readonly property string letsktchGroup: letsktch.group
    readonly property var letsktchEngine: letsktch
    function rememberSideTool(group, tool) {
        if (tool === 6) {
            return;
        }
        if (group === "[Channel2]") {
            root.sideTool2 = tool;
        } else {
            root.sideTool1 = tool;
        }
    }
    function openTool(group, tool) {
        root.rememberSideTool(group, tool);
        // Upright, the tools come up from below
        root.lastTools = group;
        root.padsBig = false;
        if (group === "[Channel1]") {
            root.tool1 = tool;
            root.tools1 = true;
        } else {
            root.tool2 = tool;
            root.tools2 = true;
        }
        if (tool === 3) {
            (group === "[Channel1]" ? fxIdle1 : fxIdle2).restart();
        }
    }

    Mixxx.ControlProxy {
        id: recording

        group: "[Recording]"
        key: "status"
    }
    Mixxx.ControlProxy {
        id: toggleRecording

        group: "[Recording]"
        key: "toggle_recording"
    }

    // ---- The structure of the track on each deck (drops, breaks), read
    // once per track and shared by the top bar, the platters and the beat
    // lights
    TrackSections {
        id: sectionsA

        group: "[Channel1]"
    }
    TrackSections {
        id: sectionsB

        group: "[Channel2]"
    }

    // ---- Hot cues in the Cutlab colors, one per number
    HotcueColors {
        group: "[Channel1]"
    }
    HotcueColors {
        group: "[Channel2]"
    }

    // ---- Recientes: a track that sounds for 30 seconds goes to the history
    // (and its play count goes up), once per load
    Repeater {
        model: ["[Channel1]", "[Channel2]"]

        Item {
            id: playedLog

            required property string modelData
            property int seconds: 0
            property bool logged: false

            Mixxx.ControlProxy {
                id: logLoaded

                group: playedLog.modelData
                key: "track_loaded"
                onValueChanged: {
                    playedLog.seconds = 0;
                    playedLog.logged = false;
                }
            }
            Mixxx.ControlProxy {
                id: logPlay

                group: playedLog.modelData
                key: "play"
            }
            Mixxx.ControlProxy {
                id: logVolume

                group: playedLog.modelData
                key: "volume"
            }
            Timer {
                interval: 1000
                repeat: true
                running: !playedLog.logged && logLoaded.value > 0 && logPlay.value > 0 && logVolume.value > 0.05
                onTriggered: {
                    playedLog.seconds += 1;
                    if (playedLog.seconds >= 30) {
                        playedLog.logged = Mixxx.Cutlab.markPlayed(playedLog.modelData);
                        if (!playedLog.logged) {
                            playedLog.seconds = 0;
                        }
                    }
                }
            }
        }
    }

    // ===== The main screen: sideways or upright =====
    Loader {
        id: mainLandscape

        // The phone keeps exactly what it had (anchors.fill); only the tablet
        // leaves room under the decks for the docked library
        // [AI-generated text, Claude (Anthropic) — start]
        // 1.33.30: on a tablet the decks are the phone's grid (891 x 412)
        // scaled to fit the 62 % on top, centered; the library takes the
        // rest of the height, full width
        readonly property real tabletScale: Math.min(parent.width / 891, (parent.height - root.tabletLibraryHeight) / 412)
        anchors.fill: root.tablet ? undefined : parent
        anchors.horizontalCenter: root.tablet ? parent.horizontalCenter : undefined
        anchors.top: root.tablet ? parent.top : undefined
        width: root.tablet ? Math.floor(891 * tabletScale) : parent.width
        height: root.tablet ? Math.floor(412 * tabletScale) : parent.height
        // [AI-generated text, Claude (Anthropic) — end]
        sourceComponent: root.portrait ? portraitScreen : landscapeScreen
    }
    Component {
        id: landscapeScreen

        MainLandscape {
            host: root
            // 1.33.23: the logo is ringed in white while the menu or the
            // library is open: tapping it goes back (prototype) (AI-generated, Claude)
            markRing: mainMenu.opened || library.visible
            recording: recording.value > 0
            sections1: sectionsA
            sections2: sectionsB
            onLibraryRequested: group => root.openLibrary(group)
            onMenuRequested: {
                // 1.33.13: with the library open (phone), the logo goes back
                // to the decks (prototype; AI-generated, Claude)
                if (library.visible && !root.tablet) {
                    library.close();
                    return;
                }
                mainMenu.opened ? mainMenu.close() : mainMenu.open();
            }
        }
    }
    Component {
        id: portraitScreen

        MainPortrait {
            host: root
            recording: recording.value > 0
            sections1: sectionsA
            sections2: sectionsB
            onLibraryRequested: group => root.openLibrary(group)
            onMenuRequested: {
                // 1.33.13: with the library open (phone), the logo goes back
                // to the decks (prototype; AI-generated, Claude)
                if (library.visible && !root.tablet) {
                    library.close();
                    return;
                }
                mainMenu.opened ? mainMenu.close() : mainMenu.open();
            }
        }
    }

    // Waveform zoom and quantize of both decks, for the menu
    Mixxx.ControlProxy {
        id: zoomIn1

        group: "[Channel1]"
        key: "waveform_zoom_down"
    }
    Mixxx.ControlProxy {
        id: zoomIn2

        group: "[Channel2]"
        key: "waveform_zoom_down"
    }
    Mixxx.ControlProxy {
        id: zoomOut1

        group: "[Channel1]"
        key: "waveform_zoom_up"
    }
    Mixxx.ControlProxy {
        id: zoomOut2

        group: "[Channel2]"
        key: "waveform_zoom_up"
    }
    Mixxx.ControlProxy {
        id: quantize1

        group: "[Channel1]"
        key: "quantize"
    }
    Mixxx.ControlProxy {
        id: quantize2

        group: "[Channel2]"
        key: "quantize"
    }

    // letsktch!: the voice on the deck, its beat looping on a hidden deck
    Letsktch {
        id: letsktch

        onFailed: text => root.showScratchMessage(text)
    }
    function showScratchMessage(text) {
        letsktchToast.text = text;
        letsktchToast.opacity = 1;
        letsktchToastTimer.restart();
    }
    // 1.33.50: a controller that drops or comes back (prototype)
    ControllerNotice {
    }
    Rectangle {
        id: letsktchToast

        property alias text: letsktchToastText.text

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 72
        width: Math.min(parent.width - 32, 440)
        height: letsktchToastText.implicitHeight + 24
        radius: Style.radiusPanel
        z: 50
        color: Style.panel
        border.width: 1
        border.color: Style.stemVocals
        opacity: 0
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation {
                duration: 200
            }
        }

        Text {
            id: letsktchToastText

            anchors.centerIn: parent
            width: parent.width - 32
            color: Style.text
            font.family: Style.font
            font.pixelSize: Style.textBody
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }
        Timer {
            id: letsktchToastTimer

            interval: 4000
            onTriggered: letsktchToast.opacity = 0
        }
    }

    // The menu of the mark: quick toggles, the look of the screen, the rest
    MainMenu {
        id: mainMenu

        // [AI-generated text, Claude (Anthropic) — start]
        // Cutlab 1.33.9: sideways on the phone, the grid menu under the header
        grid: !root.portrait
        dp: root.width / 891
        // 1.33.30: on a tablet it covers the whole screen, docked library
        // included; the rows stretch down (AI-generated, Claude)
        headerHeight: root.tablet ? mainLandscape.height / 412 * 56 : root.width / 891 * 56
        vdp: root.tablet ? (root.height - headerHeight - 16) / 345 : dp
        // [AI-generated text, Claude (Anthropic) — end]

        recording: recording.value > 0
        waveMode: root.waveMode
        portrait: root.portrait
        deckLook: root.deckLook
        padsHidden: root.portrait ? !root.padsBig : (root.waveMode === "extended" ? root.padsHiddenOnda : root.padsHiddenDial)
        quantize: quantize1.value > 0 && quantize2.value > 0
        stemsAuto: root.stemsAuto
        diagnostics: root.showDiagnostics
        onClosed: root.releaseFocus()
        onPicked: key => {
            if (key.startsWith("wave_")) {
                root.setWaveMode(key.substring(5));
            } else if (key.startsWith("look_")) {
                root.setDeckLook(key.substring(5));
            } else if (key === "zoom_in" || key === "zoom_out") {
                // Both decks: in = more detail
                for (const control of key === "zoom_in" ? [zoomIn1, zoomIn2] : [zoomOut1, zoomOut2]) {
                    control.value = 1;
                    control.value = 0;
                }
            } else if (key === "quantize") {
                const on = quantize1.value > 0 && quantize2.value > 0 ? 0 : 1;
                quantize1.value = on;
                quantize2.value = on;
            } else if (key === "autodj") {
                root.autoDJRequested();
            } else if (key === "record") {
                toggleRecording.value = 1;
                toggleRecording.value = 0;
            } else if (key === "pads") {
                if (root.portrait) {
                    root.padsBig = !root.padsBig;
                } else if (root.waveMode === "extended") {
                    root.setPadsHiddenOnda(!root.padsHiddenOnda);
                } else {
                    root.padsHiddenDial = !root.padsHiddenDial;
                }
            } else if (key === "library") {
                root.openLibrary("");
            } else if (key === "stems") {
                root.setStemsAuto(!root.stemsAuto);
            } else if (key === "folders") {
                folderSetup.open();
            } else if (key === "diagnostics") {
                root.showDiagnostics = !root.showDiagnostics;
                Mixxx.Application.setConfigValue("[Cutlab]", "diagnostics", root.showDiagnostics ? "1" : "0");
            } else if (key === "settings") {
                root.settingsRequested();
            } else if (key === "sharelog") {
                // Cutlab 1.32.2: the logs from the menu too
                if (!Mixxx.Cutlab.shareLog()) {
                    crashBanner.message = qsTr("No hay log para compartir");
                    crashBanner.visible = true;
                }
            } else if (key === "showmode") {
                // Cutlab 1.32.0: on at once, the panel shows what else to do
                if (!Mixxx.Cutlab.showMode) {
                    Mixxx.Cutlab.showMode = true;
                }
                showModePanel.visible = true;
            }
        }
    }

    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.32.2: the app closed by itself last time: offer the log
    // (the folder of the logs can't be opened from the phone)
    // [AI-generated text, Claude (Anthropic) — end]
    Rectangle {
        id: crashBanner

        property string message: qsTr("Cutlab se cerró sola la última vez. Mandá el log para encontrar por qué.")

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: Style.spaceMd
        width: Math.min(parent.width - 24, 640)
        height: 56
        radius: Style.radiusPanel
        z: 45
        visible: false
        color: Style.panel
        border.width: 1
        border.color: Style.danger

        Text {
            anchors.left: parent.left
            anchors.leftMargin: Style.spaceLg
            anchors.right: bannerButtons.left
            anchors.rightMargin: Style.spaceMd
            anchors.verticalCenter: parent.verticalCenter
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
            color: Style.text
            font.family: Style.font
            font.pixelSize: Style.textBody
            text: crashBanner.message
        }
        Row {
            id: bannerButtons

            anchors.right: parent.right
            anchors.rightMargin: Style.spaceSm
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            CLButton {
                width: 130
                height: 40
                text: qsTr("Compartir log")
                onClicked: {
                    Mixxx.Cutlab.shareLog();
                    Mixxx.Cutlab.markCrashSeen();
                    crashBanner.visible = false;
                }
            }
            CLButton {
                width: 40
                height: 40
                icon: "close"
                onClicked: {
                    Mixxx.Cutlab.markCrashSeen();
                    crashBanner.visible = false;
                }
            }
        }
        Component.onCompleted: {
            if (Mixxx.Cutlab.hasNewCrash()) {
                crashBanner.visible = true;
            }
        }
    }

    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.32.2: headphones plugged in or out while the app runs. The
    // outputs are read when Cutlab starts (PortAudio with Oboe doesn't see
    // new ones), so it offers to restart; at the start the main output
    // goes to the headphones if there are.
    // [AI-generated text, Claude (Anthropic) — end]
    property string headphonesAtStart: ""
    Timer {
        interval: 2000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: {
            const now = Mixxx.Cutlab.headphoneOutputs();
            if (root.headphonesAtStart === "" && !headphonesBanner.seen) {
                headphonesBanner.seen = true;
                root.headphonesAtStart = now === "" ? "-" : now;
                return;
            }
            const before = root.headphonesAtStart === "-" ? "" : root.headphonesAtStart;
            headphonesBanner.visible = now !== before;
            headphonesBanner.plugged = now !== "";
        }
    }
    Rectangle {
        id: headphonesBanner

        property bool seen: false
        property bool plugged: true

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Style.spaceLg
        width: Math.min(parent.width - 24, 640)
        height: 56
        radius: Style.radiusPanel
        z: 45
        visible: false
        color: Style.panel
        border.width: 1
        border.color: Style.buttonBorder

        Text {
            anchors.left: parent.left
            anchors.leftMargin: Style.spaceLg
            anchors.right: headphonesButtons.left
            anchors.rightMargin: Style.spaceMd
            anchors.verticalCenter: parent.verticalCenter
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
            color: Style.text
            font.family: Style.font
            font.pixelSize: Style.textBody
            text: headphonesBanner.plugged
                ? qsTr("Conectaste auriculares. Reiniciá Cutlab para que el sonido salga por ahí.")
                : qsTr("Desconectaste los auriculares. Reiniciá Cutlab para volver al parlante.")
        }
        Row {
            id: headphonesButtons

            anchors.right: parent.right
            anchors.rightMargin: Style.spaceSm
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            CLButton {
                width: 120
                height: 40
                text: qsTr("Reiniciar")
                onClicked: Mixxx.Cutlab.restartApp()
            }
            CLButton {
                width: 40
                height: 40
                icon: "close"
                onClicked: {
                    // Until the headphones change again
                    root.headphonesAtStart = Mixxx.Cutlab.headphoneOutputs() || "-";
                    headphonesBanner.visible = false;
                }
            }
        }
    }

    ShowModePanel {
        id: showModePanel

        anchors.fill: parent
        z: 40
        onCloseRequested: visible = false
    }

    LibraryBrowser {
        id: library

        gridAllowed: !root.tablet

        anchors.fill: root.tablet ? undefined : parent
        anchors.left: root.tablet ? parent.left : undefined
        anchors.right: root.tablet ? parent.right : undefined
        anchors.bottom: root.tablet ? parent.bottom : undefined
        // 1.33.30: right under the decks, all the rest of the height (AI-generated, Claude)
        // 1.33.41 (Lui): typing a search on the tablet the keyboard would
        // cover the docked library, search box included; while typing it
        // takes the whole screen (search on top, results above the keyboard,
        // like the phone) and goes back under the decks after (AI-generated, Claude)
        height: root.tablet ? (library.typing ? root.height : root.height - mainLandscape.height) : parent.height
        visible: false
        z: root.tablet && !library.typing ? 1 : 10
        onCloseRequested: {
            if (root.tablet) {
                // Docked: it stays, loading a track doesn't close it
                root.libraryClosedAt = Date.now();
                root.releaseFocus();
                return;
            }
            visible = false;
            root.libraryClosedAt = Date.now();
            root.releaseFocus();
        }
        onFoldersRequested: folderSetup.open()
        onSettingsRequested: {
            // 1.33.30: on a tablet the docked library stays for when the
            // settings close (AI-generated, Claude)
            if (!root.tablet)
                visible = false;
            root.settingsRequested();
        }
        onAutoDJRequested: root.autoDJRequested()
    }

    FolderSetup {
        id: folderSetup

        anchors.fill: parent
        visible: false
        z: 20
        onDone: library.showSection(0)
    }

    Diagnostics {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: Style.spaceSm
        visible: root.showDiagnostics
        z: 30
        onCloseRequested: {
            root.showDiagnostics = false;
            Mixxx.Application.setConfigValue("[Cutlab]", "diagnostics", "0");
        }
    }
}
