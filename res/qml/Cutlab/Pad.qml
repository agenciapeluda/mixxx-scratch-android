import QtQuick

// A performance pad: a big rounded square with a name, an optional detail
// in the corner and a colored stripe when it holds something. Multitouch.
Rectangle {
    id: root

    property string text: ""
    property string detail: ""
    property string tag: ""
    property color padColor: "transparent"
    property bool active: false
    property bool dimmed: false
    // Cutlab 1.33.6: names in capitals everywhere, but for notes and keys
    // (C#m): those are letters and keep their case
    property bool keepCase: false
    // Few big pads (SCRATCH): the name takes the room it has
    property bool large: false
    readonly property alias pressed: touch.pressed

    signal pressedDown
    signal released
    signal clicked
    signal pressAndHold

    // Cutlab 1.33.1: rounded, with a soft edge (the flat square one looked
    // blocky on the loop pads)
    radius: Style.radiusControl
    antialiasing: true
    color: active ? Qt.darker(padColor.a > 0 ? padColor : Style.neutral, 1.6) : (touch.pressed ? Style.buttonPressed : "#1f1e36")
    border.color: active ? (padColor.a > 0 ? padColor : Style.neutral) : "#34344e"
    border.width: active ? 2 : 1

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: root.radius * 0.6
        anchors.rightMargin: root.radius * 0.6
        anchors.bottomMargin: Style.spaceXs
        height: 4
        radius: 2
        color: root.padColor
        visible: root.padColor.a > 0 && !root.active
    }
    Text {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: Style.spaceSm
        color: Style.textSecondary
        font.family: Style.font
        font.italic: true
        font.pixelSize: Math.max(10, Math.min(16, root.height * 0.16))
        font.capitalization: Font.AllUppercase
        font.weight: Style.weightMedium
        text: root.tag
        visible: text !== "" && root.height >= 90
    }
    Text {
        anchors.centerIn: parent
        width: parent.width - 12
        color: root.dimmed ? Style.textDim : Style.text
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        // One word (VOICE, OUTRO) never breaks in the middle: it shrinks
        wrapMode: root.text.trim().indexOf(" ") >= 0 ? Text.Wrap : Text.NoWrap
        maximumLineCount: 2
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: 10
        font.family: Style.font
        font.pixelSize: root.large ? Math.max(Style.textBody, Math.min(Style.textDisplay, root.height * 0.3, root.width * 0.2)) : Math.max(11, Math.min(18, root.height * 0.18, root.width * 0.18))
        font.capitalization: Font.AllUppercase
        font.weight: Style.weightMedium
        text: root.keepCase ? root.text : root.text.toUpperCase()
    }
    Text {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: Style.spaceSm
        color: Style.textSecondary
        font.family: Style.font
        font.pixelSize: Math.max(10, Math.min(18, root.height * 0.16))
        font.capitalization: Font.AllUppercase
        text: root.detail
        visible: text !== ""
    }

    // A pointer handler, not a MouseArea: every pad takes its own finger,
    // so several pads can be held at once, and it fires on touch down
    TapHandler {
        id: touch

        gesturePolicy: TapHandler.ReleaseWithinBounds
        longPressThreshold: 0.6
        onPressedChanged: pressed ? root.pressedDown() : root.released()
        onTapped: root.clicked()
        onLongPressed: root.pressAndHold()
    }
}
