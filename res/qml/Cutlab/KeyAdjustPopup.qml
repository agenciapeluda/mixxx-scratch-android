import Mixxx 1.0 as Mixxx
import QtQuick
import QtQuick.Controls

// Key Adjust of a deck (Cutlab 1.33.1): tap the key of the deck and this
// opens: - / + one semitone (Key Shift), Key Sync (the key of the other
// deck) and Reset. The same semitones as Key Shift and Pitch Play use.
Popup {
    id: root

    required property string group
    readonly property bool loaded: trackLoaded.value > 0

    function shiftTo(value) {
        const clamped = Math.max(-12, Math.min(12, value));
        const engine = Shots.keyPlayFor(root.group);
        if (engine) {
            engine.setShift(clamped);
        } else {
            shiftControl.value = clamped;
        }
    }

    parent: Overlay.overlay
    anchors.centerIn: Overlay.overlay
    modal: true
    padding: Style.spaceLg
    margins: Style.spaceSm
    width: Math.min(parent ? parent.width - 32 : 320, 340)
    height: Math.min(implicitHeight, parent ? parent.height - 2 * Style.spaceSm : implicitHeight)
    background: Rectangle {
        color: Style.panel
        radius: Style.radiusSheet
        border.width: 1
        border.color: Style.buttonBorder
    }
    Overlay.modal: Rectangle {
        color: Qt.rgba(0.03, 0.02, 0.06, 0.6)
    }

    Mixxx.ControlProxy {
        id: trackLoaded

        group: root.group
        key: "track_loaded"
    }
    Mixxx.ControlProxy {
        id: shiftControl

        group: root.group
        key: "pitch_adjust"
    }
    Mixxx.ControlProxy {
        id: keyControl

        group: root.group
        key: "key"
    }
    Mixxx.ControlProxy {
        id: syncKeyControl

        group: root.group
        key: "sync_key"
    }

    contentItem: Column {
        spacing: 12

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            color: Style.textSecondary
            font.family: Style.font
            font.pixelSize: Style.textBody
            font.capitalization: Font.AllUppercase
            font.weight: Style.weightStrong
            text: qsTr("Tonalidad")
        }
        Row {
            width: parent.width
            height: 56
            spacing: 10

            CLButton {
                width: 64
                height: 56
                text: "−"
                fontSize: 26
                onClicked: root.shiftTo(Math.round(shiftControl.value) - 1)
            }
            Text {
                width: parent.width - 2 * 64 - 2 * 10
                height: 56
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 12
                color: Style.text
                font.family: Style.font
                font.pixelSize: Style.textTitle
                font.capitalization: Font.AllUppercase
                font.weight: Style.weightBold
                text: (root.loaded && Mixxx.KeyUtils.keyIsValid(keyControl.value) ? Mixxx.KeyUtils.keyToString(keyControl.value) : "--")
                    + (Math.round(shiftControl.value) !== 0 ? "  " + (shiftControl.value > 0 ? "+" : "−") + Math.abs(Math.round(shiftControl.value)) : "")
            }
            CLButton {
                width: 64
                height: 56
                text: "+"
                fontSize: 26
                onClicked: root.shiftTo(Math.round(shiftControl.value) + 1)
            }
        }
        Row {
            width: parent.width
            spacing: 10

            CLButton {
                width: (parent.width - 10) / 2
                height: 48
                text: qsTr("Key Sync")
                fontSize: 15
                onClicked: {
                    syncKeyControl.value = 1;
                    syncKeyControl.value = 0;
                }
            }
            CLButton {
                width: (parent.width - 10) / 2
                height: 48
                text: qsTr("Reset")
                fontSize: 15
                enabled: Math.round(shiftControl.value) !== 0
                onClicked: root.shiftTo(0)
            }
        }
    }
}
