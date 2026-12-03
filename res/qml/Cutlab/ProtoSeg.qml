import QtQuick

// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.20: the segmented control of the prototype's settings
// (container #0b0c16, border #262842, r8; items 26 high, r6, the chosen one
// #8f84f5 with white text, the rest #8b8da6, 11 bold). current = the index
// shown; picked(index) when touched.
Rectangle {
    id: root

    property var labels: []
    property int current: -1
    signal picked(int index)

    implicitWidth: segRow.implicitWidth + 8
    implicitHeight: 34
    radius: 8
    color: "#0b0c16"
    border.width: 1
    border.color: "#262842"

    Row {
        id: segRow

        anchors.centerIn: parent
        spacing: 3

        Repeater {
            model: root.labels

            Rectangle {
                id: item

                required property var modelData
                required property int index
                readonly property bool on: root.current === index

                width: label.implicitWidth + (root.labels.length > 3 ? 16 : 24)
                height: 26
                radius: 6
                color: on ? "#8f84f5" : (touch.pressed ? "#1f2036" : "transparent")
                scale: touch.pressed ? 0.96 : 1

                Text {
                    id: label

                    anchors.centerIn: parent
                    text: item.modelData
                    color: item.on ? "#ffffff" : "#8b8da6"
                    font.family: Style.font
                    font.pixelSize: 11
                    font.weight: Font.Bold
                }
                MouseArea {
                    id: touch

                    anchors.fill: parent
                    onClicked: root.picked(item.index)
                }
            }
        }
    }
}
// [AI-generated text, Claude (Anthropic) — end]
