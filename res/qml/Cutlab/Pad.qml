import QtQuick

// A performance pad: a big rounded square with a name, an optional detail
// in the corner and a colored stripe when it holds something. Multitouch.
Rectangle {
    id: root

    property string text: ""
    property string detail: ""
    // 1.33.27: a second line centered under the name (the time of a hot cue) (AI-generated, Claude)
    property string sub: ""
    // 1.33.32 (Lui): name and time in black (the orange hot cues) (AI-generated, Claude)
    property bool darkText: false
    property string tag: ""
    property color padColor: "transparent"
    property bool active: false
    property bool dimmed: false
    // Cutlab 1.33.6: names in capitals everywhere, but for notes and keys
    // (C#m): those are letters and keep their case
    property bool keepCase: false
    // Few big pads (SCRATCH): the name takes the room it has
    property bool large: false
    // 1.33.28: a fixed size for every pad of a page (0: by the length of the name) (AI-generated, Claude)
    property int fontPx: 0
    readonly property alias pressed: touch.pressed

    signal pressedDown
    signal released
    signal clicked
    signal pressAndHold

    // Cutlab 1.33.1: rounded, with a soft edge (the flat square one looked
    // blocky on the loop pads)
    radius: Style.radiusControl
    antialiasing: true
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.12: the .btn of the prototype: #171828, border #262842,
    // radius 9. On = the color at 0.67 with a 2 px border and white text;
    // pressed = brighter and a little smaller.
    readonly property color onColor: padColor.a > 0 ? padColor : Style.neutral
    color: active ? Qt.rgba(onColor.r, onColor.g, onColor.b, 0.67) : (touch.pressed ? Style.buttonPressed : Style.button)
    border.color: active ? onColor : Style.buttonBorder
    border.width: active ? 2 : 1
    scale: touch.pressed ? 0.96 : 1
    // [AI-generated text, Claude (Anthropic) — end]

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        // the ready bar of the prototype: 5 high, 8 in from each side, 5 up
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        anchors.bottomMargin: 5
        height: 5
        radius: 0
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
    // 1.33.29 (Lui): name and time as one block centered in the space
    // above the color bar (the bar takes the bottom 10), 2 apart; the time
    // used to sit on the bar (AI-generated, Claude)
    // 1.33.32: tight block like the prototype (line-height 1, 3 apart,
    // time 10 px), it overflowed the 44 of the pad (AI-generated, Claude)
    readonly property real blockTop: Math.max(2, (root.height - 10 - nameText.basePx - 3 - 10) / 2)
    Text {
        id: nameText

        anchors.centerIn: parent
        anchors.verticalCenterOffset: root.sub !== "" ? root.blockTop + basePx / 2 - root.height / 2 : 0
        lineHeightMode: root.sub !== "" ? Text.FixedHeight : Text.ProportionalHeight
        lineHeight: root.sub !== "" ? basePx : 1.0
        width: parent.width - 12
        color: root.darkText ? "#111111" : (root.active ? "#ffffff" : (root.dimmed ? Style.textDim : Style.text))
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        // One word (VOICE, OUTRO) never breaks in the middle: it shrinks
        wrapMode: root.text.trim().indexOf(" ") >= 0 ? Text.Wrap : Text.NoWrap
        maximumLineCount: 2
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: 10
        font.family: Style.font
        // 1.33.12: the 13-15 px of the pads of the prototype (shrinks to fit)
        // 1.33.31: the spacing from the base size, not font.pixelSize (reading
        // font inside font looped 285 times in Lui's log) (AI-generated, Claude)
        readonly property real basePx: root.fontPx > 0 ? root.fontPx : (root.large ? 15 : (root.text.length > 7 ? 11 : 14))
        font.pixelSize: basePx
        font.letterSpacing: basePx * 0.02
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
    Text {
        id: subText

        anchors.horizontalCenter: parent.horizontalCenter
        y: root.blockTop + nameText.basePx + 3
        height: 10
        lineHeightMode: Text.FixedHeight
        lineHeight: 10
        verticalAlignment: Text.AlignVCenter
        color: root.darkText ? Qt.rgba(0.067, 0.067, 0.067, 0.85) : Qt.rgba(1, 1, 1, 0.8)
        font.family: Style.mono
        font.weight: Font.Bold
        font.pixelSize: 10
        text: root.sub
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
