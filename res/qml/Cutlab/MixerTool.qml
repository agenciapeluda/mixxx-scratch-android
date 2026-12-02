import Mixxx 1.0 as Mixxx
import QtQuick

// The mixer of one deck: the strip with its fader (BPM or VOL) and the stereo
// level, the three EQ bands with their cuts, the trim and the filter.
Item {
    id: root

    required property string group

    // Cutlab 1.33.6: the same strip as beside the dial: the chip that
    // switches the fader between BPM and VOL, and the stereo meter
    PitchStrip {
        id: strip

        anchors.left: parent.left
        anchors.leftMargin: Style.spaceSm
        anchors.top: parent.top
        anchors.topMargin: Style.spaceSm
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Style.spaceSm
        width: Math.max(60, Math.min(104, root.width * 0.17))
        group: root.group
        mirrored: root.group === "[Channel2]"
    }
    EqTool {
        anchors.left: strip.right
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        group: root.group
    }
    // Cutlab 1.33: Smart CFX has its own tab (SmartCfxTool)
}
