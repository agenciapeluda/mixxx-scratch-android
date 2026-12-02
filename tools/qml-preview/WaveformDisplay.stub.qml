import QtQuick
Rectangle {
    id: root
    required property string group
    property bool splitStemTracks: false
    property color lowColor: "#2a21d7"
    property color midColor: "#97632D"
    property color highColor: "#D5C2A2"
    property color simpleColor: "#D5C2A2"
    property color axesColor: "#a1a1a1a1"
    property color beatColor: "#a1a1a1"
    property color playMarkerColor: "#d9d9d9"
    property color cueColor: "red"
    property color loopColor: "#00b400"
    property color loopRangeColor: "#312c9a"
    readonly property int activeWaveformType: 1
    property real bars: 160
    property bool showHud: false
    property bool isTouchMode: true
    property string key: ""
    function rebuild() {}
    color: "#0d0c1a"
    clip: true
    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Repeater {
            model: Math.floor(root.width / 5)
            Rectangle {
                required property int index
                width: 3
                height: root.height * (0.12 + 0.8 * Math.abs(Math.sin(index * 0.37) * Math.cos(index * 0.11)))
                anchors.verticalCenter: parent.verticalCenter
                color: index % 5 === 0 ? root.highColor : (index % 3 === 0 ? root.midColor : root.lowColor)
            }
        }
    }
    Rectangle { anchors.centerIn: parent; width: 3; height: parent.height; color: root.playMarkerColor }
}
