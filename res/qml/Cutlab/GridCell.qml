// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.9: a cell of a panel's grid (see GridPanel). Placed by
// column/row and spans; the looks of the prototype's state sheet:
// "" plain, "on" (filled in the deck color), "dim" (empty slot), "ready"
// (a bar at the foot: loaded). Pressed: brighter and 96 % of its size.
// [AI-generated text, Claude (Anthropic) — end]
import QtQuick

Rectangle {
    id: root

    required property GridPanel panel
    property int col: 1
    property int row: 0
    property int colSpan: 1
    property int rowSpan: 1
    property string text: ""
    property string sub: ""
    property real fontSize: 12
    property string look: ""
    property color accent: root.panel.deckColor
    property bool clickable: true
    readonly property alias pressed: touch.pressed

    signal clicked
    signal pressedDown
    signal released

    x: root.panel.colX(root.col)
    y: root.panel.rowY(root.row)
    width: root.panel.colW(root.col, root.colSpan)
    height: root.panel.rowH(root.rowSpan)
    radius: root.panel.radius
    scale: touch.pressed ? 0.96 : 1
    opacity: root.look === "dim" ? 0.45 : 1
    color: {
        const base = root.look === "on" ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.67) : Style.button;
        return touch.pressed ? Qt.lighter(base, 1.35) : base;
    }
    border.width: root.look === "on" ? 2 : 1
    border.color: root.look === "on" ? root.accent : Style.buttonBorder

    Column {
        anchors.centerIn: parent
        width: parent.width - 6
        spacing: 2

        Text {
            width: parent.width
            visible: root.sub !== "" && root.text !== ""
            horizontalAlignment: Text.AlignHCenter
            color: "#8b8fa8"
            font.family: Style.font
            font.pixelSize: 8
            font.weight: Font.Bold
            font.letterSpacing: 0.4
            text: root.sub
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 7
            color: "#ffffff"
            font.family: Style.font
            font.pixelSize: root.fontSize
            font.weight: Font.Bold
            text: root.text
        }
    }
    // Loaded: a bar at the foot
    Rectangle {
        visible: root.look === "ready"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 5
        width: parent.width - 16
        height: 4
        radius: 2
        color: root.accent
    }
    MouseArea {
        id: touch

        anchors.fill: parent
        enabled: root.clickable
        onClicked: root.clicked()
        onPressed: root.pressedDown()
        onReleased: root.released()
    }
}
