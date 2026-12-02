import QtQuick
import QtQuick.Controls

// A popup menu in the Cutlab look: dark rounded sheet, roomy rows.
Menu {
    id: root

    padding: Style.spaceSm
    implicitWidth: 260
    // Cutlab 1.33.5: never outside the screen: kept 8 from the edges and
    // scrollable (the list clips) when there are more rows than room
    margins: Style.spaceSm
    height: Math.min(implicitHeight, (root.Window.window ? root.Window.window.height : 480) - 2 * Style.spaceSm)

    background: Rectangle {
        implicitWidth: 260
        color: Style.raised
        radius: Style.radiusPanel
        border.color: Style.buttonBorder
        border.width: 1
    }
}
