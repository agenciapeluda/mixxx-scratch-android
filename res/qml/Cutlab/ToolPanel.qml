import QtQuick

// The tools of a deck, shown in its half instead of its turntable (the
// waveforms stay on screen): stems, hot cues, loops, effects and EQ,
// picked in the bar at the bottom. Scratch is a mode of the pads.
Rectangle {
    id: root

    required property string group
    // The panel of the right deck: its close button is on the right, where its tools button is
    property bool mirrored: false
    // 0 stems, 1 hot cues, 2 loops, 3 effects, 4 mixer (volume, EQ,
    // filter)
    // 1.32.10: only Tono (1), FX (3) and Mezcla (4) are shown; stems, cues
    // and loops live in the pads below
    // 1.33: Controles (4), FX (3), Samples (1) and DVS (6). Smart CFX (5) is
    // chosen in Settings → Turntables since 1.33.6
    property int tool: 4
    readonly property var tools: [
        {icon: "mixer", name: qsTr("Controles"), index: 4},
        {icon: "fx", name: qsTr("FX"), index: 3},
        {icon: "pads", name: qsTr("Samples"), index: 1},
        {icon: "scratch", name: qsTr("DVS"), index: 6}
    ]
    // Cutlab 1.33.6: the bar only takes the width of the buttons of the deck
    // (as when the panel is closed); what is left of the row is the crossfader
    property real barWidth: width
    // 0: from the height of the panel; else the height of the row of buttons
    property real barHeight: 0
    signal loadSampleRequested(string group)
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.9: the grid of the phone. The panel fills the row of the
    // waveforms of its deck; no bar of its own (the row of the deck carries
    // the tabs and the close button). dp = the scale of the grid.
    property bool grid: false
    property real dp: 1
    // [AI-generated text, Claude (Anthropic) — end]

    signal closeRequested

    // 1.33.6: the panel is drawn in two parts, the body over the whole half
    // and the bar of tabs only as wide as the buttons of the deck, so the
    // crossfader beside the bar has its own room and nothing is cut
    color: "transparent"

    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: toolbar.top
        z: -1
        radius: root.radius
        color: Style.panel

        // Flat where the bar is attached
        Rectangle {
            visible: !root.grid
            anchors.bottom: parent.bottom
            anchors.left: root.mirrored ? undefined : parent.left
            anchors.right: root.mirrored ? parent.right : undefined
            width: toolbar.width
            height: root.radius
            color: Style.panel
        }
    }

    Item {
        id: content

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: toolbar.top

        Loader {
            anchors.fill: parent
            LayoutMirroring.enabled: !root.grid && root.group === "[Channel2]" && root.tool === 4
            LayoutMirroring.childrenInherit: true
            // [AI-generated text, Claude (Anthropic) — start]
            // Grid: the panels built on the grid of the prototype
            sourceComponent: root.grid ? (root.tool === 3 ? gridFx : root.tool === 1 ? gridSamples : root.tool === 6 ? gridDvs : gridFader) : [eqTool, cuesTool, eqTool, fxTool, eqTool, smartTool, dvsTool][Math.max(0, Math.min(6, root.tool))]
            // [AI-generated text, Claude (Anthropic) — end]
        }
        // Live (passthrough): stems, cues and loops act on a track nobody
        // hears; FX and the mixer stay, they shape the live sound
        LiveBlock {
            anchors.fill: parent
            group: root.group
            // Grid: the samples panel captures from the input while live
            visible: live && root.tool === 1 && !root.grid
        }
    }

    Component {
        id: cuesTool

        PitchTool {
            group: root.group
            onLoadRequested: group => root.loadSampleRequested(group)
        }
    }
    Component {
        id: fxTool

        FxTool {
            group: root.group
        }
    }
    Component {
        id: smartTool

        SmartCfxTool {
            group: root.group
        }
    }
    Component {
        id: dvsTool

        DvsTool {
            group: root.group
        }
    }
    Component {
        id: gridDvs

        GridDvs {
            group: root.group
            dp: root.dp
        }
    }
    Component {
        id: gridSamples

        GridSamples {
            group: root.group
            dp: root.dp
            onLoadRequested: group => root.loadSampleRequested(group)
        }
    }
    Component {
        id: gridFx

        GridFx {
            group: root.group
            dp: root.dp
        }
    }
    Component {
        id: gridFader

        GridFader {
            group: root.group
            dp: root.dp
        }
    }
    Component {
        id: eqTool

        MixerTool {
            group: root.group
        }
    }

    Rectangle {
        id: toolbar

        anchors.left: root.mirrored ? undefined : parent.left
        anchors.right: root.mirrored ? parent.right : undefined
        anchors.bottom: parent.bottom
        width: Math.min(root.width, root.barWidth)
        visible: !root.grid
        height: root.grid ? 0 : (root.barHeight > 0 ? root.barHeight : Math.max(56, Math.min(72, root.height * 0.18)))
        // The bar is part of the panel: same color, round only below
        color: Style.panel
        radius: root.radius

        Rectangle {
            anchors.top: parent.top
            width: parent.width
            height: root.radius
            color: Style.panel
        }

        Row {
            anchors.verticalCenter: parent.verticalCenter
            // 1.33.5: the close button is where the panel was opened from
            // (the button of the deck's tools): the tabs go on the other side
            anchors.left: root.mirrored ? parent.left : closeButton.right
            anchors.leftMargin: root.mirrored ? 12 : 12
            // The tabs spread over what the close button leaves
            // 1.33.6: what is left after the close button and its margins;
            // the tabs shrink to fit, so none is cut at the edge
            readonly property real room: toolbar.width - (toolbar.height - 16) - Style.spaceMd * 2 - 24
            readonly property real tabWidth: Math.max(28, Math.min(84, (room - 4 * (root.tools.length - 1)) / root.tools.length))
            spacing: Math.max(4, (room - root.tools.length * tabWidth) / Math.max(1, root.tools.length - 1))

            Repeater {
                model: root.tools

                CLButton {
                    required property int index
                    required property var modelData

                    width: parent.tabWidth
                    height: toolbar.height - 12
                    icon: modelData.icon
                    iconSize: Math.min(40, height * 0.66)
                    bordered: false
                    litBorder: false
                    fillColor: "transparent"
                    lit: root.tool === modelData.index
                    onClicked: root.tool = modelData.index
                }
            }
        }
        CLButton {
            id: closeButton

            anchors.left: root.mirrored ? undefined : parent.left
            anchors.right: root.mirrored ? parent.right : undefined
            anchors.leftMargin: Style.spaceMd
            anchors.rightMargin: Style.spaceMd
            anchors.verticalCenter: parent.verticalCenter
            width: toolbar.height - 16
            height: width
            round: true
            icon: "close"
            iconSize: width * 0.42
            lit: true
            onClicked: root.closeRequested()
        }
    }
}
