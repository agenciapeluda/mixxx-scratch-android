import "." as Skin
import Mixxx 1.0 as Mixxx
import Mixxx.Controls 1.0 as MixxxControls
import QtQuick 2.12
import QtQuick.Layouts
import "Theme"

Item {
    id: root

    required property string group
    property bool splitStemTracks: false
    property bool isTouchMode: false
    // The deck, key and title badges over the waveform; skins that show
    // them elsewhere turn them off
    property bool showHud: true
    // The colors of the bands, the beat grid and the marks; the Cutlab
    // screens set their own (same properties as the desktop file)
    property color lowColor: '#2a21d7'
    property color midColor: '#97632D'
    property color highColor: '#D5C2A2'
    property color simpleColor: '#D5C2A2'
    property color axesColor: '#a1a1a1a1'
    property color beatColor: Qt.rgba(161 / 255, 161 / 255, 161 / 255, Mixxx.Config.waveformBeatGridAlpha / 100)
    property color playMarkerColor: '#d9d9d9'
    property color cueColor: 'red'
    property color loopColor: '#00b400'
    property color loopRangeColor: '#312c9a'
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.37: the same Cutlab properties as the desktop file (1.33.35
    // only added them there, and on the phone this file is the one used, so
    // CutlabWave failed to load and the app did not open)
    property int cutlabStyle: -1
    property int cutlabColor: 0
    property int stemLanes: 0
    property real stemGain: 1
    // [AI-generated text, Claude (Anthropic) — end]
    readonly property int activeWaveformType: root.cutlabStyle >= 0 ? Mixxx.WaveformDisplay.Type.RGB : Mixxx.Config.waveformType === Mixxx.WaveformDisplay.Type.Simple || Mixxx.Config.waveformType === Mixxx.WaveformDisplay.Type.Filtered || Mixxx.Config.waveformType === Mixxx.WaveformDisplay.Type.HSV || Mixxx.Config.waveformType === Mixxx.WaveformDisplay.Type.RGB || Mixxx.Config.waveformType === Mixxx.WaveformDisplay.Type.Stacked ? Mixxx.Config.waveformType : Mixxx.WaveformDisplay.Type.RGB
    // Renderer factories are created once by QmlWaveformDisplay. Keep track
    // of the type that was used for the scene-graph stack so a change from
    // the legacy preferences dialog can recreate that stack explicitly.
    property int renderedWaveformType: -1
    readonly property string zoomGroup: Mixxx.Config.waveformZoomSynchronization ? "[Channel1]" : group
    readonly property var deckPlayer: Mixxx.PlayerManager.getPlayer(group)
    readonly property var currentTrack: deckPlayer?.currentTrack
    readonly property bool isDeck1: group === "[Channel1]"
    readonly property bool isDeck2: group === "[Channel2]"
    property color deckColor: isDeck1 ? "#837cff" : (isDeck2 ? "#ff7a3d" : (group === "[Channel3]" ? "#2bd67b" : "#e040fb"))
    readonly property color deckBgColor: isDeck1 ? "#332cb8" : (isDeck2 ? "#bf360c" : "#212121")
    readonly property string deckName: isDeck1 ? "Deck 1" : (isDeck2 ? "Deck 2" : (group === "[Channel3]" ? "Deck 3" : "Deck 4"))

    onEnabledChanged: {
        if (!enabled) {
            scratchPositionEnableControl.value = 0;
            scratchPositionControl.value = 0;
            wheelControl.parameter = 0.5;
        }
    }

    Mixxx.ControlProxy {
        id: bpmControl
        group: root.group
        key: "bpm"
    }
    Mixxx.ControlProxy {
        id: rateControl
        group: root.group
        key: "rate"
    }
    Mixxx.ControlProxy {
        id: durationControl
        group: root.group
        key: "duration"
    }
    Mixxx.ControlProxy {
        id: playPositionControl
        group: root.group
        key: "playposition"
    }
    Mixxx.ControlProxy {
        id: keyControl
        group: root.group
        key: "visual_key"
    }

    Connections {
        target: Mixxx.Config

        function onWaveformTypeChanged() {
            // Defer until activeWaveformType has been reevaluated, then
            // rebuild the renderer list on the scene-graph thread.
            Qt.callLater(function() {
                if (root.activeWaveformType === root.renderedWaveformType) {
                    return;
                }
                root.renderedWaveformType = root.activeWaveformType;
                waveformDisplay.refreshRenderers();
            });
        }

        function onWaveformDefaultZoomChanged() {
            if (zoomControl.group === root.group) {
                zoomControl.value = Mixxx.Config.waveformDefaultZoom;
            }
        }
    }

    // Rebuilds the renderers, after a change of their colors
    function rebuild() {
        waveformDisplay.refreshRenderers();
    }

    // Cutlab: while the deck is scratched (by touch, with the jog or with the
    // control record) the waveform draws at most 60 frames a second. It goes back a moment
    // after the hand leaves, not on every stroke.
    readonly property bool scratchNow: scratchPositionEnableControl.value > 0 || scratch2EnableControl.value > 0 || vinylScratchingControl.value > 0
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.32.10: slip while the hand scratches by touch. The track keeps
    // running underneath, so on letting go it falls where it would have been.
    // Cutlab 1.33.5: OFF by default. The track must stay where the hand let go.
    // On only with [Cutlab] slip_scratch = 1.
    readonly property bool touchScratch: scratchPositionEnableControl.value > 0 || scratch2EnableControl.value > 0
    property bool slipByScratch: false
    onTouchScratchChanged: {
        if (touchScratch) {
            if (slipControl.value <= 0 && vinylScratchingControl.value <= 0 && Mixxx.Application.configValue("[Cutlab]", "slip_scratch", "0") === "1") {
                slipControl.value = 1;
                slipByScratch = true;
            }
        } else if (slipByScratch) {
            slipControl.value = 0;
            slipByScratch = false;
        }
    }
    Mixxx.ControlProxy {
        id: slipControl

        group: root.group
        key: "slip_enabled"
    }
    // [AI-generated text, Claude (Anthropic) — end]
    property bool lowDetail: false
    readonly property int effectiveFrameRate: lowDetail ? Math.min(60, Mixxx.Config.waveformFrameRate) : Mixxx.Config.waveformFrameRate
    // The options stay the same while scratching: changing them rebuilds
    // all the renderers, a hitch right when the hand lands on the record
    // Cutlab 1.26: no high detail on the phone (with two waveforms moving
    // it costs the most and shows the least)
    readonly property int effectiveOptions: Mixxx.Config.waveformOptions & ~Mixxx.WaveformDisplay.Option.HighDetail

    onScratchNowChanged: {
        if (scratchNow) {
            lowDetailRelease.stop();
            lowDetail = true;
        } else {
            lowDetailRelease.restart();
        }
    }
    Timer {
        id: lowDetailRelease

        interval: 1500
        onTriggered: root.lowDetail = false
    }
    Mixxx.ControlProxy {
        id: scratch2EnableControl

        group: root.group
        key: "scratch2_enable"
    }
    Mixxx.ControlProxy {
        id: vinylScratchingControl

        group: root.group
        key: "vinylcontrol_scratching"
    }

    MixxxControls.WaveformDisplay {
        id: waveformDisplay

        anchors.fill: parent
        backgroundColor: "transparent"
        frameRate: root.effectiveFrameRate
        group: root.group
        options: root.effectiveOptions
        visible: Mixxx.Config.waveformEnabled
        zoom: zoomControl.value

        Behavior on zoom {
            SmoothedAnimation {
                duration: 500
                velocity: -1
            }
        }

        Mixxx.WaveformRendererEndOfTrack {
            color: '#ff8872'
            endOfTrackWarningTime: Mixxx.Config.waveformEndOfTrackWarningTime
        }
        Mixxx.WaveformRendererPreroll {
            color: '#ff8872'
        }
        Mixxx.WaveformRendererMarkRange {
            // Loop
            Mixxx.WaveformMarkRange {
                color: root.loopColor
                disabledColor: '#ffffff'
                disabledOpacity: 0.6
                enabledControl: "loop_enabled"
                endControl: "loop_end_position"
                opacity: 0.7
                startControl: "loop_start_position"
            }
            // Intro
            Mixxx.WaveformMarkRange {
                color: root.loopRangeColor
                durationTextColor: '#ffffff'
                durationTextLocation: 'after'
                endControl: "intro_end_position"
                opacity: 0.6
                startControl: "intro_start_position"
            }
            // Outro
            Mixxx.WaveformMarkRange {
                color: root.loopRangeColor
                durationTextColor: '#ffffff'
                durationTextLocation: 'before'
                endControl: "outro_end_position"
                opacity: 0.6
                startControl: "outro_start_position"
            }
        }
        Mixxx.WaveformRendererFiltered {
            axesColor: root.axesColor
            enabled: root.activeWaveformType === Mixxx.WaveformDisplay.Type.Filtered
            gainAll: Mixxx.Config.waveformVisualGainAll
            gainHigh: Mixxx.Config.waveformVisualGainHigh
            gainLow: Mixxx.Config.waveformVisualGainLow
            gainMid: Mixxx.Config.waveformVisualGainMedium
            highColor: root.highColor
            lowColor: root.lowColor
            midColor: root.midColor
        }
        Mixxx.WaveformRendererFiltered {
            axesColor: root.axesColor
            enabled: root.activeWaveformType === Mixxx.WaveformDisplay.Type.Stacked
            gainAll: Mixxx.Config.waveformVisualGainAll
            gainHigh: Mixxx.Config.waveformVisualGainHigh
            gainLow: Mixxx.Config.waveformVisualGainLow
            gainMid: Mixxx.Config.waveformVisualGainMedium
            highColor: root.highColor
            lowColor: root.lowColor
            midColor: root.midColor
            stacked: true
        }
        Mixxx.WaveformRendererSimple {
            axesColor: root.axesColor
            color: root.simpleColor
            enabled: root.activeWaveformType === Mixxx.WaveformDisplay.Type.Simple
            gain: Mixxx.Config.waveformVisualGainAll
        }
        Mixxx.WaveformRendererHSV {
            axesColor: root.axesColor
            color: root.simpleColor
            enabled: root.activeWaveformType === Mixxx.WaveformDisplay.Type.HSV
            gainAll: Mixxx.Config.waveformVisualGainAll
            gainHigh: Mixxx.Config.waveformVisualGainHigh
            gainLow: Mixxx.Config.waveformVisualGainLow
            gainMid: Mixxx.Config.waveformVisualGainMedium
        }
        Mixxx.WaveformRendererRGB {
            axesColor: root.axesColor
            cutlabStyle: root.cutlabStyle
            cutlabColor: root.cutlabColor
            enabled: root.activeWaveformType === Mixxx.WaveformDisplay.Type.RGB
            // 1.33.43 (Lui): the trim grows only the signal, like Mixxx does
            // with total_gain; stemGain carries the trim (CutlabWave)
            gainAll: Mixxx.Config.waveformVisualGainAll * root.stemGain
            gainHigh: Mixxx.Config.waveformVisualGainHigh
            gainLow: Mixxx.Config.waveformVisualGainLow
            gainMid: Mixxx.Config.waveformVisualGainMedium
            highColor: root.highColor
            lowColor: root.lowColor
            midColor: root.midColor
        }
        Mixxx.WaveformRendererStem {
            cutlabLanes: root.stemLanes
            cutlabStyle: Math.max(0, root.cutlabStyle)
            cutlabColor: root.cutlabColor
            deckColor: root.deckColor
            gainAll: root.stemLanes > 0 ? root.stemGain : (root.splitStemTracks ? 2.0 : 1.0) * root.stemGain
            opacity: Mixxx.Config.waveformStemOpacity
            outlineOpacity: Mixxx.Config.waveformStemOutlineOpacity
            reorderOnChange: Mixxx.Config.waveformStemReorderOnChange
            splitStemTracks: root.splitStemTracks || Mixxx.Config.waveformStemSplitTracks
        }
        Mixxx.WaveformRendererBeat {
            color: root.beatColor
        }
        Mixxx.WaveformRendererMark {
            playMarkerBackground: root.playMarkerColor
            playMarkerColor: root.playMarkerColor
            playMarkerPosition: Mixxx.Config.waveformPlayMarkerPosition
            untilMark.align: Mixxx.Config.waveformUntilMarkAlign === 0 ? Qt.AlignTop : Mixxx.Config.waveformUntilMarkAlign === 2 ? Qt.AlignBottom : Qt.AlignVCenter
            untilMark.showBeats: Mixxx.Config.waveformUntilMarkShowBeats
            untilMark.showTime: Mixxx.Config.waveformUntilMarkShowTime
            untilMark.textHeightLimit: Mixxx.Config.waveformUntilMarkTextHeightLimit
            untilMark.textSize: Mixxx.Config.waveformUntilMarkTextPointSize

            defaultMark: Mixxx.WaveformMark {
                align: "bottom|right"
                color: "#0d00ff"
                endIcon: Qt.resolvedUrl("images/jump_%1.svg")
                text: " %1 "
                textColor: "#1a1a1a"
            }

            Mixxx.WaveformMark {
                align: 'top|right'
                color: root.cueColor
                control: "cue_point"
                // 1.33.13: no flag, the line only (prototype; AI-generated, Claude)
                text: ''
                textColor: '#1a1a1a'
            }
            Mixxx.WaveformMark {
                align: 'top|left'
                color: 'green'
                control: "loop_start_position"
                text: '↻'
                textColor: '#ffffff'
            }
            Mixxx.WaveformMark {
                align: 'bottom|right'
                color: 'green'
                control: "loop_end_position"
                textColor: '#ffffff'
            }
            Mixxx.WaveformMark {
                align: 'top|right'
                color: 'blue'
                control: "intro_start_position"
                text: '◢'
                textColor: '#ffffff'
            }
            Mixxx.WaveformMark {
                align: 'top|left'
                color: 'blue'
                control: "intro_end_position"
                text: '◢'
                textColor: '#ffffff'
            }
            Mixxx.WaveformMark {
                align: 'top|right'
                color: 'blue'
                control: "outro_start_position"
                text: '◣'
                textColor: '#ffffff'
            }
            Mixxx.WaveformMark {
                align: 'top|left'
                color: 'blue'
                control: "outro_end_position"
                text: '◣'
                textColor: '#ffffff'
            }
        }
    }
    Mixxx.ControlProxy {
        id: scratchPositionEnableControl

        group: root.group
        key: "scratch_position_enable"
    }
    Mixxx.ControlProxy {
        id: scratchPositionControl

        group: root.group
        key: "scratch_position"
    }
    Mixxx.ControlProxy {
        id: wheelControl

        group: root.group
        key: "wheel"
    }
    Mixxx.ControlProxy {
        id: rateRatioControl

        group: root.group
        key: "rate_ratio"
    }
    Mixxx.ControlProxy {
        id: zoomControl

        group: root.zoomGroup
        key: "waveform_zoom"

        Component.onCompleted: {
            if (group == root.group) {
                value = Mixxx.Config.waveformDefaultZoom
            }
        }
    }
    // Scratching is driven by a PointHandler so that both waveforms can be
    // touched at the same time. A MouseArea only ever receives the single
    // mouse pointer that Qt synthesizes from the first touch point, which
    // makes two handed scratching impossible on a touchscreen.
    PointHandler {
        id: scratchHandler

        property real anchorX: 0
        // Cutlab 1.33.5: the song is only held once the finger really drags.
        // Resting a finger to pinch or just touching no longer stops it.
        property bool engaged: false
        readonly property real dragThreshold: 10

        acceptedButtons: Qt.LeftButton
        // Do not scratch while the user is pinching to zoom.
        enabled: !zoomPinchHandler.active

        function release() {
            if (scratchHandler.engaged) {
                scratchPositionEnableControl.value = 0;
                scratchPositionControl.value = 0;
            }
            scratchHandler.engaged = false;
        }

        onActiveChanged: {
            if (scratchHandler.active) {
                scratchHandler.anchorX = scratchHandler.point.position.x;
                scratchHandler.engaged = false;
            } else {
                scratchHandler.release();
            }
        }

        onEnabledChanged: {
            if (!scratchHandler.enabled) {
                scratchHandler.release();
            }
        }

        onPointChanged: {
            if (!scratchHandler.active) {
                return;
            }
            const diff = scratchHandler.point.position.x - scratchHandler.anchorX;
            if (!scratchHandler.engaged) {
                if (Math.abs(diff) < scratchHandler.dragThreshold) {
                    return;
                }
                scratchHandler.engaged = true;
                scratchHandler.anchorX = scratchHandler.point.position.x;
                scratchPositionControl.value = 0;
                scratchPositionEnableControl.value = 1;
                return;
            }
            // TODO: Calculate position properly
            scratchPositionControl.value = -diff * zoomControl.value * 200;
        }
    }

    // Pinch to zoom, the touch equivalent of the mouse wheel below.
    PinchHandler {
        id: zoomPinchHandler

        // Tracks activeScale through a plain binding, which works no matter
        // which notify signal the underlying property uses.
        property real currentScale: zoomPinchHandler.activeScale
        property real zoomOnActivation: 1

        target: null

        onActiveChanged: {
            if (zoomPinchHandler.active) {
                zoomPinchHandler.zoomOnActivation = zoomControl.value;
            }
        }

        onCurrentScaleChanged: {
            if (!zoomPinchHandler.active) {
                return;
            }
            // Spreading the fingers shows more detail, i.e. a higher zoom
            // factor, which is what the waveform_zoom control counts.
            const zoom = zoomPinchHandler.zoomOnActivation * zoomPinchHandler.currentScale;
            zoomControl.value = Math.max(1, Math.min(10, zoom));
        }
    }

    // Pitch bending is bound to the right mouse button and therefore mouse
    // only. Touch points never reach this MouseArea because Qt synthesizes
    // left button presses from them.
    MouseArea {
        id: bendArea

        property real mouseAnchorX: 0

        acceptedButtons: Qt.RightButton
        anchors.fill: parent

        onDoubleClicked: root.splitStemTracks = !root.splitStemTracks
        onPositionChanged: mouse => {
            // Start at the middle of [0.0, 1.0], and emit values based on how far
            // the mouse has traveled horizontally. Note, for legacy (MIDI) reasons,
            // this is tuned to 127.
            const v = 0.5 + ((mouse.x - bendArea.mouseAnchorX) / root.width);
            // clamp to [0.0, 1.0]
            wheelControl.parameter = Math.max(Math.min(v, 1), 0);
        }
        onPressed: mouse => {
            bendArea.mouseAnchorX = mouse.x;
            wheelControl.parameter = 0.5;
        }
        onReleased: wheelControl.parameter = 0.5
        onWheel: mouse => {
            if (mouse.angleDelta.y < 0 && zoomControl.value > 1) {
                zoomControl.value -= 1;
            } else if (mouse.angleDelta.y > 0 && zoomControl.value < 10.0) {
                zoomControl.value += 1;
            }
        }
    }

    // ================= WAVEFORM HEADS-UP DISPLAY (HUD) =================
    // Modern Floating Glass HUD Badges (non-intrusive, leaves center waveform completely unobstructed)
    Item {
        id: waveformHud
        anchors.fill: parent
        visible: root.showHud
        z: 30

        // Clean, minimal Deck badge (only DECK 1 / DECK 2)
        Rectangle {
            id: deckBadge
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.top: parent.top
            anchors.topMargin: 6
            height: 22
            width: 66
            radius: 11
            color: root.deckBgColor
            border.color: root.deckColor
            border.width: 1

            Text {
                anchors.centerIn: parent
                text: root.deckName
                color: "#ffffff"
                font.weight: Font.DemiBold
                font.pixelSize: 10
                font.letterSpacing: 0.2
            }
        }

        // Musical Key pill (Pioneer RX3 style)
        Rectangle {
            id: keyPill
            visible: !root.isTouchMode && !!keyControl.value && keyBadgeText.text.length > 0
            anchors.left: deckBadge.right
            anchors.leftMargin: 5
            anchors.verticalCenter: deckBadge.verticalCenter
            height: 22
            width: keyBadgeText.implicitWidth + 12
            radius: 4
            color: "#d01a1a1a"
            border.color: root.deckColor
            border.width: 1

            Text {
                id: keyBadgeText
                anchors.centerIn: parent
                text: keyControl.value ? keyControl.value.toString() : ""
                color: "#ffffff"
                font.weight: Font.DemiBold
                font.pixelSize: 10
            }
        }

        // Track title & artist pill (visible in all views EXCEPT tactile view)
        Rectangle {
            id: trackInfoPill
            visible: !root.isTouchMode && !!root.currentTrack && (root.currentTrack.title.length > 0)
            anchors.left: keyPill.visible ? keyPill.right : deckBadge.right
            anchors.leftMargin: 6
            anchors.verticalCenter: deckBadge.verticalCenter
            height: 22
            width: Math.min(320, trackInfoText.implicitWidth + 18)
            radius: 11
            color: "#d01a1a1a"
            border.color: "#383838"
            border.width: 1

            Text {
                id: trackInfoText
                anchors.centerIn: parent
                width: parent.width - 16
                elide: Text.ElideRight
                text: (root.currentTrack ? (root.currentTrack.artist ? root.currentTrack.artist + " - " : "") + root.currentTrack.title : "")
                color: "#e6e6e6"
                font.weight: Font.DemiBold
                font.pixelSize: 10
            }
        }
    }
}

