import Mixxx 1.0 as Mixxx
import QtQuick

// The scrolling waveform of a deck turned upright, like djay: the track
// runs upwards and what is coming is below the white line. Drag it to
// scratch, pinch to zoom (both waveforms).
Rectangle {
    id: root

    required property string group
    property bool mirrored: false
    property real u: 1

    radius: Math.round(10 * u)
    color: Style.panel
    clip: true

    // The horizontal waveform, turned a quarter to the right so the future
    // of the track comes from below
    CutlabWave {
        id: wave

        anchors.centerIn: parent
        width: root.height
        // Like djay: a narrow band of wave in a tall lane, so the track
        // shows a long stretch instead of a flattened wide one
        height: Math.min(root.width, Math.max(Math.round(150 * root.u), Math.round(root.width * 0.5)))
        rotation: 90
        group: root.group
        isTouchMode: true
        showHud: false
    }

    Mixxx.ControlProxy {
        id: zoomUp

        group: root.group
        key: "waveform_zoom_up"
    }
    Mixxx.ControlProxy {
        id: zoomDown

        group: root.group
        key: "waveform_zoom_down"
    }

    // The playhead
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 2
        color: Style.playhead
    }
    LiveOverlay {
        anchors.fill: parent
        group: root.group
        u: root.u
    }

    // The deck letter
    Rectangle {
        x: root.mirrored ? parent.width - width - Math.round(8 * root.u) : Math.round(8 * root.u)
        y: Math.round(8 * root.u)
        width: letter.implicitWidth + Math.round(12 * root.u)
        height: letter.implicitHeight + 2
        radius: 4
        color: Style.deckColor(root.group)

        Text {
            id: letter

            anchors.centerIn: parent
            color: Style.background
            font.family: Style.mono
            font.weight: Style.weightBold
            font.pixelSize: Math.max(9, Math.round(11 * root.u))
            text: Style.deckLetter(root.group)
        }
    }

    // Zoom, at the outer edge like djay: + above the line, - below
    Repeater {
        model: [{label: "+", up: true}, {label: "\u2212", up: false}]

        Rectangle {
            required property var modelData

            x: root.mirrored ? Math.round(6 * root.u) : root.width - width - Math.round(6 * root.u)
            y: modelData.up ? root.height / 2 - height - Math.round(14 * root.u) : root.height / 2 + Math.round(14 * root.u)
            width: Math.round(34 * root.u)
            height: width
            radius: width / 2
            color: zoomTouch.pressed ? Style.buttonPressed : Qt.rgba(0, 0, 0, 0.45)
            border.width: 1
            border.color: Style.buttonBorder

            Text {
                anchors.centerIn: parent
                color: Style.text
                font.family: Style.font
                font.pixelSize: Math.round(20 * root.u)
                text: parent.modelData.label
            }
            TapHandler {
                id: zoomTouch

                onTapped: {
                    const proxy = parent.modelData.up ? zoomUp : zoomDown;
                    proxy.value = 1;
                    proxy.value = 0;
                }
            }
        }
    }
}
