import QtQuick
import QtQuick.Controls

// The on/off switch of the settings: a rounded track that is cyan when on,
// and a white round knob. One size, same radius family as the controls.
Switch {
    id: root

    implicitWidth: 52
    implicitHeight: Style.touchMin - 6

    indicator: Rectangle {
        x: root.leftPadding
        y: (root.height - height) / 2
        width: 48
        height: 28
        radius: height / 2
        color: root.checked ? Style.activeFill : Style.raised
        border.color: root.checked ? Style.activeBorder : Style.buttonBorder
        border.width: 1

        Rectangle {
            x: root.checked ? parent.width - width - 4 : 4
            y: 4
            width: parent.height - 8
            height: width
            radius: width / 2
            color: root.checked ? Style.white : Style.textSecondary

            Behavior on x {
                NumberAnimation {
                    duration: 120
                    easing.type: Easing.OutCubic
                }
            }
        }
    }
    contentItem: Item {
    }
}
