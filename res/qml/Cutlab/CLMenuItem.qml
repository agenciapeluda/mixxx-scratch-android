import QtQuick
import QtQuick.Controls

// A row of a CLMenu.
MenuItem {
    id: root

    implicitHeight: 46
    leftPadding: Style.spaceLg
    rightPadding: Style.spaceLg

    contentItem: Text {
        color: root.enabled ? Style.text : Style.textDim
        elide: Text.ElideRight
        font.family: Style.font
        font.pixelSize: Style.textBody
        text: root.text
        verticalAlignment: Text.AlignVCenter
    }
    background: Rectangle {
        radius: Style.radiusControl
        color: root.highlighted || root.down ? Style.buttonPressed : "transparent"
    }
}
