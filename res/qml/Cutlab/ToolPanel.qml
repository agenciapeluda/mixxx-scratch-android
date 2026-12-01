import QtQuick

// The tools of a deck, shown in its half instead of its turntable (the
// waveforms stay on screen): stems, hot cues, loops, effects and EQ,
// picked in the bar at the bottom. Scratch is a mode of the pads.
Rectangle {
    id: root

    required property string group
    // 0 stems, 1 hot cues, 2 loops, 3 effects, 4 mixer (volume, EQ,
    // filter)
    // 1.32.10: only Tono (1), FX (3) and Mezcla (4) are shown; stems, cues
    // and loops live in the pads below
    property int tool: 4
    readonly property var tools: [
        {icon: "note", name: qsTr("Tono"), index: 1},
        {icon: "fx", name: qsTr("FX"), index: 3},
        {icon: "mixer", name: qsTr("Mezcla"), index: 4}
    ]
    signal loadSampleRequested(string group)

    signal closeRequested

    color: Style.panel

    Item {
        id: content

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: toolbar.top

        Loader {
            anchors.fill: parent
            LayoutMirroring.enabled: root.group === "[Channel2]" && root.tool === 4
            LayoutMirroring.childrenInherit: true
            sourceComponent: [stemsTool, cuesTool, loopTool, fxTool, eqTool][Math.max(0, Math.min(4, root.tool))]
        }
        // Live (passthrough): stems, cues and loops act on a track nobody
        // hears; FX and the mixer stay, they shape the live sound
        LiveBlock {
            anchors.fill: parent
            group: root.group
            visible: live && root.tool === 1
        }
    }

    Component {
        id: stemsTool

        StemsTool {
            group: root.group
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
        id: loopTool

        LoopTool {
            group: root.group
        }
    }
    Component {
        id: fxTool

        FxTool {
            group: root.group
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

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: Math.max(56, Math.min(72, root.height * 0.18))
        color: Style.panel
        border.color: Style.divider
        border.width: 1

        Row {
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: closeButton.left
            anchors.rightMargin: 12
            spacing: 4

            Repeater {
                model: root.tools

                CLButton {
                    required property int index
                    required property var modelData

                    width: Math.min(64, (toolbar.width - toolbar.height - 40) / root.tools.length - 4)
                    height: toolbar.height - 8
                    icon: modelData.icon
                    iconSize: Math.min(30, height * 0.55)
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

            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            width: toolbar.height - 10
            height: width
            round: true
            icon: "close"
            iconSize: width * 0.4
            lit: true
            onClicked: root.closeRequested()
        }
    }
}
