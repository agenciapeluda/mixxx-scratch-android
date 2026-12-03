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
    // 1.33.12: the .btn of the prototype is weight 500, #e8e9f2; "on" white
    property int fontWeight: Font.Medium
    property real subSize: 8
    // The sub line under the main text (samples) instead of over it
    property bool subBelow: false
    // "inset": the loaded mark is a 3 px line on the foot (samples)
    property bool readyInset: false
    property color textColor: root.look === "on" ? "#ffffff" : Style.text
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
            visible: root.sub !== "" && root.text !== "" && !root.subBelow
            horizontalAlignment: Text.AlignHCenter
            color: "#8b8fa8"
            font.family: Style.font
            font.pixelSize: root.subSize
            font.weight: Font.Bold
            font.letterSpacing: root.subSize * 0.06
            text: root.sub
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 7
            color: root.textColor
            font.family: Style.font
            font.pixelSize: root.fontSize
            font.weight: root.fontWeight
            font.letterSpacing: root.fontSize * 0.02
            font.capitalization: Font.AllUppercase
            text: root.text
        }
        Text {
            width: parent.width
            visible: root.sub !== "" && root.text !== "" && root.subBelow
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            color: "#8b8fa8"
            font.family: Style.font
            font.pixelSize: root.subSize
            font.letterSpacing: root.subSize * 0.05
            text: root.sub
        }
    }
    // Loaded: a bar at the foot
    Rectangle {
        visible: root.look === "ready"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.readyInset ? 1 : 5
        width: parent.width - (root.readyInset ? 2 * root.radius : 16)
        height: root.readyInset ? 3 : 5
        radius: 0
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
