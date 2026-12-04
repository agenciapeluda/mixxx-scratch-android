import QtQuick

// "DROP EN 8": how many bars are left to the next drop, shown from 16 bars
// on and blinking on the beat in the last 4.
Rectangle {
    id: root

    property int bars: -1
    property bool beat: false
    readonly property bool close: bars > 0 && bars <= 4
    // 1.33.25: the header's pill of the prototype, 62x15, 9 px, radius 8
    property bool compact: false

    visible: bars > 0 && bars <= 16
    // Cutlab 1.33.12: the .pill of the prototype: #c43a4b, a #ef6b7a
    // border, white 10 px bold, radius 10 (68 x 18); on the beat of the last
    // 4 bars it flashes to the border color
    implicitWidth: Math.max(compact ? 62 : 68, label.implicitWidth + 12)
    implicitHeight: compact ? 15 : 18
    radius: compact ? 8 : 10
    color: close && beat ? "#ef6b7a" : "#c43a4b"
    border.width: 1
    border.color: "#ef6b7a"

    Text {
        id: label

        anchors.centerIn: parent
        color: "#ffffff"
        font.family: Style.font
        font.weight: Font.Bold
        font.pixelSize: root.compact ? 9 : 10
        font.letterSpacing: 0.1
        text: qsTr("DROP EN %1").arg(root.bars)
    }
}
