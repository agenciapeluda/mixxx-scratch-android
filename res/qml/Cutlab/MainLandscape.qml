import Mixxx 1.0 as Mixxx
import Qt5Compat.GraphicalEffects
import QtQuick

// The performance screen, sideways or upright, in one responsive layout:
//  - on top both tracks and the Cutlab mark (the menu)
//  - the stage: the dial (or turntable) of each deck with its level and a
//    thin pitch fader, the waveforms between them (upright side by side,
//    one above the other, or extended over the whole width) and the
//    crossfader
//  - below, for each deck: its buttons (tools, PLAY, CUE, SYNC, loop) and
//    its 8 pads; ▲ in the middle makes the pads big
// The tools of a deck (mixer, FX, stems, cues, loops, Scratch) open in
// the room of its dial and pads: the waveforms stay on screen. Upright they
// take the room of the pads. What is not on screen is not loaded.
Rectangle {
    id: root

    // The performance screen: tools, looks and pads
    required property var host
    required property var sections1
    required property var sections2
    property bool recording: false
    property bool portrait: false

    readonly property string waveMode: root.host.waveMode
    readonly property bool extended: root.waveMode === "extended"
    readonly property bool turntables: root.host.deckLook === "platter"
    // Cutlab 1.33.6: the same room for waveforms and dials in every view.
    // Under the buttons of a deck there is one fixed zone; the arrow in the
    // middle swaps what it shows: the info strip (hidden pads) or the pads.
    // Nothing grows over the waveforms.
    readonly property bool padsHidden: !root.portrait && (root.extended ? root.host.padsHiddenOnda : root.host.padsHiddenDial)
    function togglePadsFooter() {
        if (root.extended) {
            root.host.setPadsHiddenOnda(!root.host.padsHiddenOnda);
        } else {
            root.host.padsHiddenDial = !root.host.padsHiddenDial;
        }
    }
    readonly property bool tools1: root.host.tools1
    readonly property bool tools2: root.host.tools2
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.9: the grid of the phone sideways (designed on the S23
    // Ultra, 891 x 412 dp, scaled to the width of the screen): safe margin 30
    // on each side, side column 48, pads 77, gutter 7, center 49, header 56,
    // transport 40, pads 2 x 44, bottom margin 7. The tablet keeps its sizes.
    // [AI-generated text, Claude (Anthropic) — end]
    // 1.33.30: the tablet uses the grid too, scaled by DJView (AI-generated, Claude)
    readonly property bool grid: !root.portrait
    readonly property real dp: root.width / 891
    function gu(v) {
        return v * root.dp;
    }
    readonly property real gap: root.grid ? root.gu(7) : 8
    // Cutlab 1.33.6 (tablet): the waveforms run behind the dials and a dark
    // gradient, more closed at the dial, keeps the dial readable
    readonly property bool behindDial: !root.portrait && root.host.tablet && !root.extended && !root.grid
    readonly property real centerGap: root.portrait ? 0 : (root.grid ? root.gu(63) : 64)

    signal libraryRequested(string group)
    signal menuRequested
    // 1.33.23: white ring on the logo (menu or library open) (AI-generated, Claude)
    property bool markRing: false

    function sectionsOf(group) {
        return group === "[Channel2]" ? root.sections2 : root.sections1;
    }

    color: Style.background

    // ===== Top: the two tracks and the mark =====
    Rectangle {
        id: topBar

        width: parent.width
        height: root.portrait ? 104 : (root.grid ? Math.round(root.gu(56)) : Math.round(Math.max(54, Math.min(76, root.height * 0.14))))
        // Cutlab 1.33.9 (grid): each deck has its own panel
        color: root.grid ? Style.background : Style.topBar
        z: 2

        DeckHeader {
            x: root.grid ? root.gu(30) : 0
            y: 0
            width: root.portrait ? parent.width - markBox.width - 8 : (root.grid ? root.gu(384) : (parent.width - markBox.width) / 2 - 10)
            height: root.portrait ? parent.height / 2 : parent.height
            group: "[Channel1]"
            coverSize: root.grid ? root.gu(48) : -1
            gutter: root.grid ? root.gap : 8
            panelRadius: root.grid ? root.gu(9) : 0
            onBrowseRequested: root.libraryRequested("[Channel1]")
        }
        Item {
            id: markBox

            x: root.portrait ? parent.width - width - 4 : (parent.width - width) / 2
            y: root.portrait ? 0 : 0
            width: root.portrait ? parent.height / 2 : (root.grid ? root.gu(49) : parent.height * 0.84)
            height: root.portrait ? parent.height / 2 : parent.height

            Image {
                anchors.centerIn: parent
                // 1.33.12 (grid): the 36 dp logo of the prototype
                width: root.grid ? root.gu(36) : Math.min(parent.width, parent.height) * 0.84
                height: width
                scale: markMouse.pressed ? 0.92 : 1
                source: root.recording ? "icons/cutlab_mark_rec.svg" : "icons/cutlab_mark.svg"
                sourceSize.width: 192
                sourceSize.height: 192
            }
            // 1.33.25 (Lui): a white dot under the logo, like an open tab,
            // instead of the white ring (AI-generated, Claude)
            Rectangle {
                visible: root.markRing
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height / 2 + (root.grid ? root.gu(36) : Math.min(parent.width, parent.height) * 0.84) / 2 + (root.grid ? root.gu(3) : 2)
                width: root.grid ? root.gu(5) : 5
                height: width
                radius: width / 2
                color: "#ffffff"
            }
            MouseArea {
                id: markMouse

                anchors.fill: parent
                onClicked: root.menuRequested()
            }
        }
        DeckHeader {
            x: root.portrait ? 0 : (root.grid ? parent.width - root.gu(30 + 384) : markBox.x + markBox.width + 10)
            y: root.portrait ? parent.height / 2 : 0
            width: root.portrait ? parent.width : (root.grid ? root.gu(384) : parent.width - x)
            height: root.portrait ? parent.height / 2 : parent.height
            group: "[Channel2]"
            coverOnRight: true
            coverSize: root.grid ? root.gu(48) : -1
            gutter: root.grid ? root.gap : 8
            panelRadius: root.grid ? root.gu(9) : 0
            onBrowseRequested: root.libraryRequested("[Channel2]")
        }
    }

    // ===== The zones =====
    Item {
        id: area

        anchors.top: topBar.bottom
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: root.gap
        anchors.leftMargin: root.grid ? root.gu(30) : root.gap
        anchors.rightMargin: root.grid ? root.gu(30) : root.gap

        readonly property real xfaderHeight: root.portrait ? 48 : Math.round(Math.max(36, Math.min(48, height * 0.12)))
        // The buttons of a deck
        readonly property real deckRowHeight: root.grid ? root.gu(40) : Math.round(Math.max(38, Math.min(52, height * 0.12)))
        readonly property real infoHeight: Math.round(Math.max(54, Math.min(72, height * 0.16)))
        // What goes under the stage: the buttons, then two rows of pads at
        // the least a finger needs (or the info strip, in the same room)
        readonly property real padAreaHeight: root.grid ? root.gu(2 * 44 + 7) : Math.max(infoHeight, 2 * Style.touchMin + 6)
        readonly property real controlsHeight: deckRowHeight + root.gap + padAreaHeight
        readonly property real stageHeight: height - controlsHeight - root.gap - (root.portrait ? xfaderHeight + root.gap : 0)
        readonly property real controlsY: height - controlsHeight
        // Where the buttons of a deck end (4 of 5 slots of its half)
        readonly property real deckUsed: {
            if (root.grid) {
                return root.gu(48 + 3 * (77 + 7));
            }
            const slot = (halfWidth - 6 * 4) / 5;
            return slot * 4 + 6 * 3;
        }
        // Each half below the stage
        readonly property real halfWidth: (width - root.centerGap) / 2
        // The block of a deck on the stage: pitch strip and dial
        readonly property real pitchWidth: root.portrait ? 0 : root.grid ? root.gu(48) : Math.round(Math.max(46, Math.min(56, width * 0.05)))
        // [AI-generated text, Claude (Anthropic) — start]
        // Cutlab 1.33.10 (grid): the dial is the height of the waveforms
        // less 8 on each side, 8 from the side column; in the horizontal
        // view the waveforms run behind it (blurred there)
        readonly property real dialPad: root.grid ? root.gu(8) : 0
        // 1.33.42 (Lui, Tab A9): on a tablet the stage is taller than on the
        // phone; the dial stays the phone's size (177) and centered, the
        // extra height goes to the waves (no giant dials, wide vertical
        // waves) (AI-generated, Claude)
        readonly property real dialSize: root.extended ? 0 : (root.grid ? Math.min(stageHeight - 2 * dialPad, root.gu(180)) : Math.min(stageHeight, Math.round(width * (root.portrait ? 0.27 : 0.25))))
        readonly property real deckBlock: root.grid ? pitchWidth + root.gap + (root.extended ? 0 : dialPad + dialSize + root.gap) : pitchWidth + (root.extended ? 0 : dialSize + root.gap)
        readonly property bool wavesBehind: root.grid && root.waveMode === "horizontal"
        readonly property real wavesInner: wavesBehind ? pitchWidth + root.gap : deckBlock
        // [AI-generated text, Claude (Anthropic) — end]
        // Where the waveforms go, between what is on each side
        // 1.33.32: the free side's dial slides out, so its waves go to the strip (AI-generated, Claude)
        property real wavesLeft: root.tools1 && !root.portrait ? halfWidth + root.gap : (root.tools2 && root.grid && !root.portrait && !root.extended ? pitchWidth + root.gap : wavesInner)
        property real wavesRight: root.tools2 && !root.portrait ? halfWidth + root.gap : (root.tools1 && root.grid && !root.portrait && !root.extended ? pitchWidth + root.gap : wavesInner)
        // 1.33.32 (Lui): the waves settle animated, with the dial (AI-generated, Claude)
        Behavior on wavesLeft {
            enabled: root.grid
            NumberAnimation {
                duration: 260
                easing.type: Easing.InOutCubic
            }
        }
        Behavior on wavesRight {
            enabled: root.grid
            NumberAnimation {
                duration: 260
                easing.type: Easing.InOutCubic
            }
        }
        readonly property real wavesHeight: stageHeight

        // ----- The stage: each deck -----
        Repeater {
            model: ["[Channel1]", "[Channel2]"]

            Item {
                id: deckStage

                required property string modelData
                required property int index
                readonly property bool mirrored: index === 1
                // [AI-generated text, Claude (Anthropic) — start]
                // 1.33.32 (Lui): with the side panel of the other deck open
                // the dial (and its blur) slides out to its edge, so the
                // waves and the needle are free; it slides back on close
                readonly property bool slideAway: root.grid && !root.portrait && !root.extended && (mirrored ? root.tools1 && !root.tools2 : root.tools2 && !root.tools1)
                property real slide: slideAway ? 1 : 0
                Behavior on slide {
                    NumberAnimation {
                        duration: 260
                        easing.type: Easing.InOutCubic
                    }
                }
                readonly property real slideX: (mirrored ? 1 : -1) * slide * (area.dialPad + area.dialSize + root.gu(40))
                // [AI-generated text, Claude (Anthropic) — end]

                x: mirrored ? area.width - width : 0
                width: area.deckBlock
                height: area.stageHeight
                z: 2
                visible: (root.portrait || !(mirrored ? root.tools2 : root.tools1))

                Rectangle {
                    // A layer of opacity, not a blur (a blur costs GPU)
                    visible: root.behindDial
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    x: deckStage.mirrored ? -Style.spaceSm : 0
                    width: parent.width + Style.spaceSm + root.gap
                    z: -1
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop {
                            position: 0
                            color: deckStage.mirrored ? Qt.alpha(Style.background, 0) : Qt.alpha(Style.background, 0.9)
                        }
                        GradientStop {
                            position: 0.55
                            color: Qt.alpha(Style.background, 0.8)
                        }
                        GradientStop {
                            position: 1
                            color: deckStage.mirrored ? Qt.alpha(Style.background, 0.9) : Qt.alpha(Style.background, 0)
                        }
                    }
                }

                PitchStrip {
                    visible: area.pitchWidth > 0
                    x: deckStage.mirrored ? deckStage.width - width : 0
                    width: area.pitchWidth
                    height: parent.height
                    group: deckStage.modelData
                    mirrored: deckStage.mirrored
                    proto: root.grid
                }
                // [AI-generated text, Claude (Anthropic) — start]
                // Grid, horizontal view: the waveform behind the dial,
                // blurred and darker, fading into the sharp one (24)
                Item {
                    id: blurBox

                    readonly property real fade: root.gu(24)

                    visible: area.wavesBehind && deckStage.visible && deckStage.slide < 1
                    opacity: 1 - deckStage.slide
                    transform: Translate {
                        x: deckStage.slideX
                    }
                    x: deckStage.mirrored ? deckStage.width - area.pitchWidth - root.gap - width : area.pitchWidth + root.gap
                    width: area.dialPad + area.dialSize + fade
                    height: parent.height
                    layer.enabled: visible
                    // 1.33.48: the blur is soft, half the pixels are enough (AI-generated, Claude)
                    layer.textureSize: Qt.size(Math.ceil(width / 2), Math.ceil(height / 2))
                    layer.smooth: true
                    layer.effect: OpacityMask {
                        maskSource: blurMask
                    }

                    ShaderEffectSource {
                        id: blurSource

                        anchors.fill: parent
                        visible: false
                        live: true
                        sourceItem: blurBox.visible ? waves : null
                        // 1.33.46 (Lui): taken a bit inside the waves: their
                        // very edge is dark, and the blur spread it as a dark
                        // band along the outer side (AI-generated, Claude)
                        sourceRect: Qt.rect(deckStage.x + blurBox.x - waves.x + (deckStage.mirrored ? -root.gu(16) : root.gu(16)), 0, blurBox.width, blurBox.height)
                        // 1.33.48 (AI-generated, Claude): the waves are taken
                        // at a quarter of the size and blurred there, then
                        // drawn 4x bigger: the same blur (radius 10 at 1/4 is
                        // 40 at full size) with 16 times fewer pixels per
                        // frame. It went over the whole dial on every frame,
                        // in three passes, which weighed on the tablet most.
                        textureSize: Qt.size(blurSmall.width, blurSmall.height)
                        smooth: true
                    }
                    Item {
                        id: blurSmall

                        width: Math.max(1, Math.ceil(blurBox.width / 4))
                        height: Math.max(1, Math.ceil(blurBox.height / 4))
                        scale: blurBox.width / width
                        transformOrigin: Item.TopLeft

                        FastBlur {
                            anchors.fill: parent
                            source: blurSource
                            // 1.33.26 (Lui): much stronger (was 10 and 0.38);
                            // 10 here is 40 at full size
                            radius: 10
                            transparentBorder: false
                        }
                    }
                    // 1.33.32 (Lui): only blur, no black layer on top (AI-generated, Claude)
                }
                Rectangle {
                    id: blurMask

                    visible: false
                    width: blurBox.width
                    height: blurBox.height
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop {
                            position: deckStage.mirrored ? 0 : 1 - blurBox.fade / Math.max(1, blurBox.width)
                            color: deckStage.mirrored ? "transparent" : "#ff000000"
                        }
                        GradientStop {
                            position: deckStage.mirrored ? blurBox.fade / Math.max(1, blurBox.width) : 1
                            color: deckStage.mirrored ? "#ff000000" : "transparent"
                        }
                    }
                }
                // [AI-generated text, Claude (Anthropic) — end]
                Loader {
                    x: root.grid ? (deckStage.mirrored ? deckStage.width - area.pitchWidth - root.gap - area.dialPad - width : area.pitchWidth + root.gap + area.dialPad) : (deckStage.mirrored ? 0 : area.pitchWidth + root.gap)
                    y: root.grid ? (area.stageHeight - area.dialSize) / 2 : area.dialPad
                    width: area.dialSize
                    height: root.grid ? area.dialSize : parent.height
                    active: area.dialSize > 0 && deckStage.visible
                    visible: deckStage.slide < 1
                    opacity: 1 - deckStage.slide
                    transform: Translate {
                        x: deckStage.slideX
                    }
                    sourceComponent: root.turntables ? platterComponent : dialComponent

                    Component {
                        id: dialComponent

                        DeckDial {
                            group: deckStage.modelData
                            onLibraryRequested: root.libraryRequested(deckStage.modelData)
                            mirrored: deckStage.mirrored
                            trackSections: root.sectionsOf(deckStage.modelData)
                        }
                    }
                    Component {
                        id: platterComponent

                        Platter {
                            group: deckStage.modelData
                            onLibraryRequested: root.libraryRequested(deckStage.modelData)
                            mirrored: deckStage.mirrored
                            trackSections: root.sectionsOf(deckStage.modelData)
                        }
                    }
                }
            }
        }

        // [AI-generated text, Claude (Anthropic) — start]
        // Cutlab 1.33.12 (grid): the deck chip of the prototype, A at the
        // top left of the waves and B at the top right, over the dial (and
        // its blur). Hidden on the side whose panel is open.
        Repeater {
            model: ["[Channel1]", "[Channel2]"]

            Rectangle {
                required property string modelData
                required property int index

                visible: root.grid && root.waveMode !== "vertical" && !(index === 0 ? root.tools1 : root.tools2)
                x: index === 0 ? waves.x + root.gu(7) : waves.x + waves.width - root.gu(7) - width
                y: root.gu(7)
                z: 3
                width: root.gu(22)
                height: root.gu(18)
                radius: root.gu(5)
                color: index === 0 ? "#8f84f5" : "#45bfd4"
                opacity: 0.75

                Text {
                    anchors.centerIn: parent
                    color: "#1a1640"
                    font.family: Style.font
                    font.pixelSize: 11
                    font.weight: Font.ExtraBold
                    text: Style.deckLetter(parent.modelData)
                }
            }
        }
        // [AI-generated text, Claude (Anthropic) — end]

        // ----- The stage: the waveforms -----
        Item {
            id: waves

            x: root.behindDial ? 0 : area.wavesLeft
            width: root.behindDial ? area.width : area.width - area.wavesLeft - area.wavesRight
            height: area.wavesHeight
            z: 1

            Loader {
                anchors.fill: parent
                active: waves.visible && root.waveMode === "vertical"
                sourceComponent: UprightWaves {
                    sections1: root.sections1
                    sections2: root.sections2
                }
            }
            Loader {
                anchors.fill: parent
                active: waves.visible && root.waveMode !== "vertical"
                sourceComponent: HorizontalWaves {
                    sections1: root.sections1
                    sections2: root.sections2
                    showDvs: root.extended
                    // 1.33.12: on the grid the deck chips sit over the dials
                    deckChips: !root.grid
                    // 1.33.39 (Lui): the stem lane names right after the dial
                    // of deck A, not under it (AI-generated, Claude)
                    laneNameX: area.wavesBehind && area.dialSize > 0 && !root.portrait && !root.tools1 && !root.tools2 ? area.dialPad + area.dialSize + 6 : 4
                }
            }

            // [AI-generated text, Claude (Anthropic) — start]
            // Grid only: Q (quantize, both decks) and the view chip
            // (HOR → VERT → EXT), symmetric around the playhead, above the
            // waveform (below it in the upright view)
            Mixxx.ControlProxy {
                id: quant1

                group: "[Channel1]"
                key: "quantize"
            }
            Mixxx.ControlProxy {
                id: quant2

                group: "[Channel2]"
                key: "quantize"
            }
            Item {
                id: waveChips

                readonly property real ph: waves.width / 2
                readonly property real cy: root.waveMode === "vertical" ? waves.height - root.gu(26) : root.gu(6)
                visible: root.grid
                anchors.fill: parent
                z: 5

                CLButton {
                    x: waveChips.ph - root.gu(14) - width
                    y: waveChips.cy
                    width: root.gu(40)
                    height: root.gu(20)
                    radius: root.gu(6)
                    text: "Q"
                    fontSize: 10
                    fontWeight: Font.ExtraBold
                    lit: quant1.value > 0 && quant2.value > 0
                    // lit = white chip: the label (litColor) goes dark
            litColor: "#14152a"
            litBorder: false
                    fillColor: lit ? "#e8e9f2" : Style.raised
                    textColor: lit ? "#14152a" : Style.textDim
                    onClicked: {
                        const on = !(quant1.value > 0 && quant2.value > 0);
                        quant1.value = on ? 1 : 0;
                        quant2.value = on ? 1 : 0;
                    }
                }
                CLButton {
                    x: waveChips.ph + root.gu(14)
                    y: waveChips.cy
                    width: root.gu(40)
                    height: root.gu(20)
                    radius: root.gu(6)
                    text: root.waveMode === "vertical" ? "VERT" : (root.extended ? "EXT" : "HOR")
                    fontSize: 9
                    fontWeight: Font.ExtraBold
                    fillColor: Style.raised
                    textColor: Style.text
                    onClicked: {
                        const order = ["horizontal", "vertical", "extended"];
                        root.host.setWaveMode(order[(order.indexOf(root.waveMode) + 1) % 3]);
                    }
                }
            }
            // [AI-generated text, Claude (Anthropic) — end]

        }
        // [AI-generated text, Claude (Anthropic) — start]
        // 1.33.46 (Lui): the Letsktch chip was inside the waves, under the
        // dial and its blur, and behind the B chip. Now over all of them:
        // on the grid between the dial of its deck and its play button; elsewhere at the top right of the waves, as before.
        LetsktchChip {
            id: letsktchChip

            readonly property bool deckA: group === "[Channel1]" || group === "[Channel3]"
            // 1.33.47 (Lui): between the dial and the play/pause button,
            // centered under the dial (it covered the dial a bit)
            readonly property bool underDial: root.grid && root.waveMode !== "vertical" && area.dialSize > 0
            readonly property real dialCenterX: area.pitchWidth + root.gap + area.dialPad + area.dialSize / 2
            readonly property real dialBottom: (area.stageHeight + area.dialSize) / 2
            x: underDial
                ? (deckA ? dialCenterX : area.width - dialCenterX) - width / 2
                : waves.x + waves.width - Style.spaceSm - width
            y: underDial ? dialBottom + (area.controlsY - dialBottom - height) / 2 : Style.spaceXs
            z: 7
            group: root.host.letsktchGroup
            onStopRequested: root.host.letsktchEngine.stop(group)
        }
        // [AI-generated text, Claude (Anthropic) — end]

        // ----- The crossfader: under the waveforms, or its own row
        // upright (with ▲ for the big pads) -----
        Item {
            id: xfaderRow

            // Sideways it sits in the row of the buttons, between the two
            // SYNC (where the loop used to be); with a tool panel open it
            // keeps the same room (the panel bar only takes the buttons width)
            readonly property real freeLeft: area.deckUsed + root.gap
            readonly property real freeRight: area.deckUsed + root.gap

            x: root.portrait ? 0 : freeLeft
            y: root.portrait ? area.stageHeight + root.gap : area.controlsY
            z: 6
            width: root.portrait ? area.width : area.width - freeLeft - freeRight
            height: root.portrait ? area.xfaderHeight : area.deckRowHeight
            visible: root.portrait || width >= 140

            CLButton {
                id: bigPadsUpright

                visible: root.portrait
                anchors.verticalCenter: parent.verticalCenter
                width: visible ? 48 : 0
                height: 40
                radius: Style.radiusSheet
                text: root.padsHidden ? "▲" : "▼"
                fontSize: 14
                onClicked: root.togglePadsFooter()
            }
            // The crossfader has its own background and sits above the open
            // tools panel, so the two don't run into each other
            Rectangle {
                anchors.fill: parent
                anchors.leftMargin: root.portrait ? bigPadsUpright.width + root.gap : 0
                radius: Style.radiusControl
                color: Style.background
            }
            CLFader {
                anchors.left: bigPadsUpright.right
                anchors.leftMargin: root.portrait ? root.gap : 0
                anchors.right: parent.right
                height: parent.height
                vertical: false
                group: "[Master]"
                key: "crossfader"
                ticks: 7
                proto: root.grid
                handleThickness: root.grid ? height : Math.min(height * 0.95, 40)
            }
        }

        // ----- Below: the buttons and pads of each deck -----
        Repeater {
            model: ["[Channel1]", "[Channel2]"]

            Item {
                id: deckControls

                required property string modelData
                required property int index
                readonly property bool mirrored: index === 1
                readonly property bool toolsOpen: mirrored ? root.tools2 : root.tools1

                x: mirrored ? area.width - width : 0
                y: area.controlsY
                width: root.portrait ? (area.width - root.gap) / 2 : area.halfWidth
                height: area.controlsHeight
                // Cutlab 1.33.6: sideways the tools panel stops at the row of
                // the buttons: the footer or the pads of the deck stay below it
                visible: root.portrait ? !(toolsOpen || root.tools1 || root.tools2) : true

                DeckRow {
                    id: deckRow

                    // Cutlab 1.33.9 (grid): it stays, with the tabs of the panel
                    visible: !deckControls.toolsOpen || root.grid

                    width: parent.width
                    height: area.deckRowHeight
                    slots: root.portrait ? 4 : 5
                    spacing: root.grid ? root.gap : 6
                    sideWidth: root.grid ? root.gu(48) : -1
                    padWidth: root.grid ? root.gu(77) : -1
                    cornerRadius: root.grid ? root.gu(9) : -1
                    group: deckControls.modelData
                    mirrored: deckControls.mirrored
                    toolsOpen: deckControls.toolsOpen
                    tool: deckControls.index === 0 ? root.host.tool1 : root.host.tool2
                    onToolPicked: tool => root.host.setTool(deckControls.modelData, tool)
                    onToolsRequested: root.host.toggleTools(deckControls.modelData)
                }
                DeckInfoStrip {
                    id: infoStrip

                    anchors.top: deckRow.bottom
                    anchors.topMargin: root.gap
                    // [AI-generated text, Claude (Anthropic) — start]
                    // Cutlab 1.33.12 (grid): two rows as in the prototype,
                    // the info on top and the controls below
                    height: root.grid ? root.gu(44) : parent.height - deckRow.height - root.gap
                    radius: root.grid ? root.gu(9) : Style.radiusControl
                    grid: root.grid
                    gridSide: root.gu(48)
                    gridPad: root.gu(77)
                    gridGap: root.gap
                    // [AI-generated text, Claude (Anthropic) — end]
                    width: parent.width
                    visible: root.padsHidden
                    group: deckControls.modelData
                    mirrored: deckControls.mirrored
                }
                // [AI-generated text, Claude (Anthropic) — start]
                GridFooterControls {
                    visible: root.grid && root.padsHidden
                    anchors.top: infoStrip.bottom
                    anchors.topMargin: root.gap
                    width: parent.width
                    height: root.gu(44)
                    side: root.gu(48)
                    pad: root.gu(77)
                    gap: root.gap
                    radius: root.gu(9)
                    group: deckControls.modelData
                    mirrored: deckControls.mirrored
                }
                // [AI-generated text, Claude (Anthropic) — end]
                DeckPadArea {
                    visible: !root.padsHidden
                    anchors.top: deckRow.bottom
                    anchors.topMargin: root.gap
                    anchors.bottom: parent.bottom
                    width: parent.width
                    group: deckControls.modelData
                    mirrored: deckControls.mirrored
                    compact: root.portrait
                    pickerWidth: root.grid ? root.gu(48) : -1
                    gutter: root.grid ? root.gap : -1
                    dvsOpen: deckControls.toolsOpen && (deckControls.index === 0 ? root.host.tool1 : root.host.tool2) === 6
                    onDvsRequested: {
                        if (dvsOpen) {
                            root.host.closeTools(deckControls.modelData);
                        } else {
                            root.host.openTool(deckControls.modelData, 6);
                        }
                    }
                    mode: deckControls.index === 0 ? root.host.padMode1 : root.host.padMode2
                    onModeChanged: {
                        if (deckControls.index === 0) {
                            root.host.padMode1 = mode;
                        } else {
                            root.host.padMode2 = mode;
                        }
                    }
                    letsktch: root.host.letsktchEngine
                    onLoadSampleRequested: group => root.libraryRequested(group)
                }
            }
        }

        // ▲ between the pads, sideways: swaps the info strip and the pads
        CLButton {
            visible: !root.portrait
            x: (area.width - width) / 2
            // 1.33.1: with the pads hidden it goes in the strip below the
            // row of buttons (the crossfader is in that row now)
            // A tall handle, not a circle: 48 wide and up to 72 high
            // [AI-generated text, Claude (Anthropic) — start]
            // Grid: the lower pad row only (AUTO DJ takes the upper one)
            y: root.grid ? area.controlsY + area.deckRowHeight + root.gap + (area.padAreaHeight + root.gap) / 2 : area.controlsY + area.deckRowHeight + root.gap + (area.padAreaHeight - height) / 2
            // [AI-generated text, Claude (Anthropic) — end]
            width: root.grid ? root.gu(49) : root.centerGap - 16
            height: root.grid ? (area.padAreaHeight - root.gap) / 2 : Math.min(72, area.padAreaHeight - 8)
            radius: root.grid ? root.gu(9) : Style.radiusPanel
            text: root.padsHidden ? "▲" : "▼"
            fontSize: 16
            onClicked: root.togglePadsFooter()
        }

        // [AI-generated text, Claude (Anthropic) — start]
        // Grid: AUTO DJ in the upper pad row of the center column (white
        // when on, like the other global switches); hold opens the Auto DJ panel
        Mixxx.ControlProxy {
            id: autoDjOn

            group: "[AutoDJ]"
            key: "enabled"
        }
        CLButton {
            visible: root.grid
            x: (area.width - width) / 2
            y: area.controlsY + area.deckRowHeight + root.gap
            width: root.gu(49)
            height: (area.padAreaHeight - root.gap) / 2
            radius: root.gu(9)
            text: "AUTO\nDJ"
            fontSize: 10
            fontWeight: Font.Bold
            lit: autoDjOn.value > 0
            // lit = white chip: the label (litColor) goes dark
            litColor: "#14152a"
            litBorder: false
            fillColor: lit ? "#e8e9f2" : Style.button
            textColor: lit ? "#14152a" : Style.text
            onClicked: autoDjOn.value = autoDjOn.value > 0 ? 0 : 1
            onPressAndHold: root.host.autoDJRequested()
        }
        // [AI-generated text, Claude (Anthropic) — end]

        // ----- The tools of a deck, in its room -----
        Repeater {
            model: ["[Channel1]", "[Channel2]"]

            Loader {
                id: toolsArea

                required property string modelData
                required property int index
                readonly property bool open: index === 0 ? root.tools1 : root.tools2
                // Upright only one: the last one opened
                readonly property bool shown: open && (!root.portrait || (index === 0 ? !root.tools2 || root.host.lastTools === "[Channel1]" : !root.tools1 || root.host.lastTools === "[Channel2]"))

                // Cutlab 1.33.5: the tools slide in sideways. Over the whole
                // half, as before: a panel only as tall as the footer left
                // an empty black hole where the waveform of the deck was.
                property real amount: shown ? 1 : 0

                Behavior on amount {
                    NumberAnimation {
                        duration: 180
                        easing.type: Easing.OutCubic
                    }
                }

                x: (root.portrait ? 0 : (index === 0 ? 0 : area.width - width)) + (root.portrait ? 0 : (1 - amount) * (index === 0 ? -width : width))
                y: root.portrait ? area.controlsY : 0
                width: root.portrait ? area.width : area.halfWidth
                // [AI-generated text, Claude (Anthropic) — start]
                // Cutlab 1.33.9 (grid): the panel takes the row of the
                // waveforms in the width of its deck; the row of buttons
                // below stays (its tabs pick the tool)
                height: root.portrait ? area.controlsHeight : (root.grid ? area.wavesHeight : area.controlsY + area.deckRowHeight)
                // [AI-generated text, Claude (Anthropic) — end]
                z: 3
                active: shown || amount > 0
                sourceComponent: ToolPanel {
                    radius: root.grid ? root.gu(9) : Style.radiusPanel
                    grid: root.grid
                    dp: root.dp
                    group: toolsArea.modelData
                    mirrored: toolsArea.index === 1
                    barWidth: root.portrait ? width : area.deckUsed
                    barHeight: root.portrait ? 0 : area.deckRowHeight
                    tool: toolsArea.index === 0 ? root.host.tool1 : root.host.tool2
                    onToolChanged: root.host.setTool(toolsArea.modelData, tool)
                    onCloseRequested: root.host.closeTools(toolsArea.modelData)
                    onLoadSampleRequested: group => root.libraryRequested(group)
                }
            }
        }
    }
}
