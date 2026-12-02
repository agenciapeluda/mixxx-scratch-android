import QtQuick

// Over the pads and the tools that act on the track (hot cues, loops,
// stems) while the deck plays its turntable live: they would act on a
// track nobody hears
Rectangle {
    id: root

    required property string group
    readonly property bool live: Live.isLive(group)

    visible: live
    // Nearly opaque: the pads under it were showing through the text
    color: Qt.rgba(0.03, 0.02, 0.06, 0.95)
    radius: Style.radiusControl
    z: 50

    MouseArea {
        anchors.fill: parent
        preventStealing: true
    }
    Column {
        anchors.centerIn: parent
        width: parent.width - 2 * Style.spaceSm
        spacing: 2

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            color: Style.textSecondary
            font.family: Style.font
            font.pixelSize: Style.textBody
            font.capitalization: Font.AllUppercase
            text: qsTr("En vivo: pads bloqueados")
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            color: Style.textSecondary
            opacity: 0.7
            font.family: Style.font
            font.pixelSize: Math.max(9, Style.textBody - 2)
            font.capitalization: Font.AllUppercase
            text: qsTr("Capturá un loop y apagá En vivo")
        }
    }
}
