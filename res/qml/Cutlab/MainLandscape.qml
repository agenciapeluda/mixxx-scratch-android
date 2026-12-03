import Mixxx 1.0 as Mixxx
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
    readonly property real gap: 8
    // Cutlab 1.33.6 (tablet): the waveforms run behind the dials and a dark
    // gradient, more closed at the dial, keeps the dial readable
    readonly property bool behindDial: !root.portrait && root.host.tablet && !root.extended
    readonly property real centerGap: root.portrait ? 0 : 64

    signal libraryRequested(string group)
    signal menuRequested

    function sectionsOf(group) {
        return group === "[Channel2]" ? root.sections2 : root.sections1;
    }

    color: Style.background

    // ===== Top: the two tracks and the mark =====
    Rectangle {
        id: topBar

        width: parent.width
        height: root.portrait ? 104 : Math.round(Math.max(54, Math.min(76, root.height * 0.14)))
        color: Style.topBar
        z: 2

        DeckHeader {
            x: 0
            y: 0
            width: root.portrait ? parent.width - markBox.width - 8 : (parent.width - markBox.width) / 2 - 10
            height: root.portrait ? parent.height / 2 : parent.height
            group: "[Channel1]"
            onBrowseRequested: root.libraryRequested("[Channel1]")
        }
        Item {
            id: markBox

            x: root.portrait ? parent.width - width - 4 : (parent.width - width) / 2
            y: root.portrait ? 0 : 0
            width: root.portrait ? parent.height / 2 : parent.height * 0.84
            height: root.portrait ? parent.height / 2 : parent.height

            Image {
                anchors.centerIn: parent
                width: Math.min(parent.width, parent.height) * 0.84
                height: width
                scale: markMouse.pressed ? 0.92 : 1
                source: root.recording ? "icons/cutlab_mark_rec.svg" : "icons/cutlab_mark.svg"
                sourceSize.width: 192
                sourceSize.height: 192
            }
            MouseArea {
                id: markMouse

                anchors.fill: parent
                onClicked: root.menuRequested()
            }
        }
        DeckHeader {
            x: root.portrait ? 0 : markBox.x + markBox.width + 10
            y: root.portrait ? parent.height / 2 : 0
            width: root.portrait ? parent.width : parent.width - x
            height: root.portrait ? parent.height / 2 : parent.height
            group: "[Channel2]"
            coverOnRight: true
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

        readonly property real xfaderHeight: root.portrait ? 48 : Math.round(Math.max(36, Math.min(48, height * 0.12)))
        // The buttons of a deck
        readonly property real deckRowHeight: Math.round(Math.max(38, Math.min(52, height * 0.12)))
        readonly property real infoHeight: Math.round(Math.max(54, Math.min(72, height * 0.16)))
        // What goes under the stage: the buttons, then two rows of pads at
        // the least a finger needs (or the info strip, in the same room)
        readonly property real padAreaHeight: Math.max(infoHeight, 2 * Style.touchMin + 6)
        readonly property real controlsHeight: deckRowHeight + root.gap + padAreaHeight
        readonly property real stageHeight: height - controlsHeight - root.gap - (root.portrait ? xfaderHeight + root.gap : 0)
        readonly property real controlsY: height - controlsHeight
        // Where the buttons of a deck end (4 of 5 slots of its half)
        readonly property real deckUsed: {
            const slot = (halfWidth - 6 * 4) / 5;
            return slot * 4 + 6 * 3;
        }
        // Each half below the stage
        readonly property real halfWidth: (width - root.centerGap) / 2
        // The block of a deck on the stage: pitch strip and dial
        readonly property real pitchWidth: root.portrait ? 0 : Math.round(Math.max(46, Math.min(56, width * 0.05)))
        readonly property real dialSize: root.extended ? 0 : Math.min(stageHeight, Math.round(width * (root.portrait ? 0.27 : 0.25)))
        readonly property real deckBlock: pitchWidth + (root.extended ? 0 : dialSize + root.gap)
        // Where the waveforms go, between what is on each side
        readonly property real wavesLeft: root.tools1 && !root.portrait ? halfWidth + root.gap : deckBlock
        readonly property real wavesRight: root.tools2 && !root.portrait ? halfWidth + root.gap : deckBlock
        readonly property real wavesHeight: stageHeight

        // ----- The stage: each deck -----
        Repeater {
            model: ["[Channel1]", "[Channel2]"]

            Item {
                id: deckStage

                required property string modelData
                required property int index
                readonly property bool mirrored: index === 1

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
                }
                Loader {
                    x: deckStage.mirrored ? 0 : area.pitchWidth + root.gap
                    width: area.dialSize
                    height: parent.height
                    active: area.dialSize > 0 && deckStage.visible
                    sourceComponent: root.turntables ? platterComponent : dialComponent

                    Component {
                        id: dialComponent

                        DeckDial {
                            group: deckStage.modelData
                            mirrored: deckStage.mirrored
                            trackSections: root.sectionsOf(deckStage.modelData)
                        }
                    }
                    Component {
                        id: platterComponent

                        Platter {
                            group: deckStage.modelData
                            mirrored: deckStage.mirrored
                            trackSections: root.sectionsOf(deckStage.modelData)
                        }
                    }
                }
            }
        }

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
                }
            }

            LetsktchChip {
                anchors.right: parent.right
                anchors.rightMargin: Style.spaceSm
                anchors.top: parent.top
                anchors.topMargin: Style.spaceXs
                group: root.host.letsktchGroup
                onStopRequested: root.host.letsktchEngine.stop(group)
            }
        }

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
                handleThickness: Math.min(height * 0.95, 40)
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

                    visible: !deckControls.toolsOpen

                    width: parent.width
                    height: area.deckRowHeight
                    slots: root.portrait ? 4 : 5
                    group: deckControls.modelData
                    mirrored: deckControls.mirrored
                    toolsOpen: deckControls.toolsOpen
                    onToolsRequested: root.host.toggleTools(deckControls.modelData)
                }
                DeckInfoStrip {
                    anchors.top: deckRow.bottom
                    anchors.topMargin: root.gap
                    anchors.bottom: parent.bottom
                    width: parent.width
                    visible: root.padsHidden
                    group: deckControls.modelData
                    mirrored: deckControls.mirrored
                }
                DeckPadArea {
                    visible: !root.padsHidden
                    anchors.top: deckRow.bottom
                    anchors.topMargin: root.gap
                    anchors.bottom: parent.bottom
                    width: parent.width
                    group: deckControls.modelData
                    mirrored: deckControls.mirrored
                    compact: root.portrait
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
            y: area.controlsY + area.deckRowHeight + root.gap + (area.padAreaHeight - height) / 2
            // A tall handle, not a circle: 48 wide and up to 72 high
            width: root.centerGap - 16
            height: Math.min(72, area.padAreaHeight - 8)
            radius: Style.radiusPanel
            text: root.padsHidden ? "▲" : "▼"
            fontSize: 16
            onClicked: root.togglePadsFooter()
        }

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
                height: root.portrait ? area.controlsHeight : area.controlsY + area.deckRowHeight
                z: 3
                active: shown || amount > 0
                sourceComponent: ToolPanel {
                    radius: Style.radiusPanel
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
