import Mixxx 1.0 as Mixxx
import QtQuick
import QtQuick.Controls

// What the dial shows, in a strip, for the extended waveforms with the pads
// hidden: the BPM as it plays (big), the track's own BPM and the pitch, the
// key, the time left, and whether loop and sync are on. Deck B is
// mirrored. The numbers are read 10 times a second, not on every frame.
Rectangle {
    id: root

    required property string group
    property bool mirrored: false

    readonly property bool loaded: trackLoaded.value > 0
    // Read by the timer
    property real bpmNow: 0
    property real bpmFile: 0
    property real pitch: 0
    property real remaining: 0
    // Cutlab 1.33.6: also by the width, so BPM, key, time and loop never
    // run over each other on a narrow half (about 446 dp on a phone)
    readonly property real u: Math.max(0.6, Math.min(1.3, height / 64, width / 490))

    radius: Style.radiusControl
    color: Style.raised

    function read() {
        root.bpmNow = bpm.value;
        root.bpmFile = fileBpm.value;
        root.pitch = (rateRatio.value - 1) * 100;
        root.remaining = Math.max(0, duration.value * (1 - Clock.position(root.group))) / Math.max(0.01, rateRatio.value);
    }
    // With the shared position reader, 15 times a second
    Connections {
        target: Clock
        enabled: root.visible && root.loaded

        function onTick() {
            root.read();
        }
    }
    onLoadedChanged: root.read()

    Mixxx.ControlProxy {
        id: trackLoaded

        group: root.group
        key: "track_loaded"
    }
    Mixxx.ControlProxy {
        id: bpm

        group: root.group
        key: "bpm"
    }
    Mixxx.ControlProxy {
        id: fileBpm

        group: root.group
        key: "file_bpm"
    }
    Mixxx.ControlProxy {
        id: rateRatio

        group: root.group
        key: "rate_ratio"
    }
    Mixxx.ControlProxy {
        id: duration

        group: root.group
        key: "duration"
    }
    // Cutlab 1.32.11: the semitones the deck is shifted (Key Shift, Pitch Play)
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
        id: loopEnabled

        group: root.group
        key: "loop_enabled"
    }
    Mixxx.ControlProxy {
        id: loopSize

        group: root.group
        key: "beatloop_size"
    }
    Mixxx.ControlProxy {
        id: loopActivate

        group: root.group
        key: "beatloop_activate"
    }
    Mixxx.ControlProxy {
        id: reloop

        group: root.group
        key: "reloop_toggle"
    }
    Mixxx.ControlProxy {
        id: loopHalve

        group: root.group
        key: "loop_halve"
    }
    Mixxx.ControlProxy {
        id: loopDouble

        group: root.group
        key: "loop_double"
    }
    Mixxx.ControlProxy {
        id: scratchActive

        group: "[Cutlab]"
        key: `scratch_active${root.group === "[Channel2]" ? 2 : 1}`
    }
    Mixxx.ControlProxy {
        id: syncEnabled

        group: root.group
        key: "sync_enabled"
    }
    Mixxx.ControlProxy {
        id: endOfTrack

        group: root.group
        key: "end_of_track"
    }

    Row {
        id: content

        anchors.verticalCenter: parent.verticalCenter
        anchors.left: root.mirrored ? undefined : parent.left
        anchors.right: root.mirrored ? parent.right : undefined
        anchors.leftMargin: Math.round(12 * root.u)
        anchors.rightMargin: Math.round(12 * root.u)
        layoutDirection: root.mirrored ? Qt.RightToLeft : Qt.LeftToRight
        spacing: Math.round(18 * root.u)

        // BPM now, big; below the track's own and the pitch
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: -2

            Row {
                anchors.left: root.mirrored ? undefined : parent.left
                anchors.right: root.mirrored ? parent.right : undefined
                spacing: 4

                Text {
                    id: bpmText

                    color: Style.text
                    font.family: Style.mono
                    font.pixelSize: Math.round(28 * root.u)
                    font.weight: Style.weightBold
                    text: root.loaded && root.bpmNow > 0 ? root.bpmNow.toFixed(1) : "--"
                }
                Text {
                    anchors.baseline: bpmText.baseline
                    color: Style.textDim
                    font.family: Style.font
                    font.pixelSize: Math.round(11 * root.u)
                    font.weight: Style.weightStrong
                    text: "BPM"
                }
            }
            Text {
                anchors.left: root.mirrored ? undefined : parent.left
                anchors.right: root.mirrored ? parent.right : undefined
                color: Math.abs(root.pitch) >= 0.05 ? Style.deckColor(root.group) : Style.textSecondary
                font.family: Style.mono
                font.pixelSize: Math.round(12 * root.u)
                text: root.loaded && root.bpmFile > 0
                    ? qsTr("orig. %1 · %2%3%").arg(root.bpmFile.toFixed(1)).arg(root.pitch >= 0 ? "+" : "").arg(root.pitch.toFixed(1))
                    : ""
            }
        }

        // Key
        Rectangle {
            readonly property string keyText: root.loaded && Mixxx.KeyUtils.keyIsValid(keyControl.value) ? Mixxx.KeyUtils.keyToString(keyControl.value) + (Math.round(shiftControl.value) !== 0 ? " " + (shiftControl.value > 0 ? "+" : "−") + Math.abs(Math.round(shiftControl.value)) : "") : ""

            anchors.verticalCenter: parent.verticalCenter
            visible: keyText !== ""
            width: keyLabel.implicitWidth + Math.round(16 * root.u)
            height: Math.round(28 * root.u)
            radius: height / 2
            color: "transparent"
            border.width: 1.5
            border.color: Style.keyColor(keyText)

            Text {
                id: keyLabel

                anchors.centerIn: parent
                color: Style.keyColor(parent.keyText)
                font.family: Style.font
                font.pixelSize: Math.round(15 * root.u)
                font.weight: Style.weightBold
                text: parent.keyText
            }
            MouseArea {
                anchors.fill: parent
                anchors.margins: -8
                onClicked: keyPopup.open()
            }
        }

        // Time left
        Text {
            anchors.verticalCenter: parent.verticalCenter
            color: endOfTrack.value > 0 ? Style.danger : Style.text
            font.family: Style.mono
            font.pixelSize: Math.round(22 * root.u)
            font.weight: Style.weightBold
            text: root.loaded ? "-" + Style.formatTime(root.remaining) : ""
        }
    }

    // The room the loop gets: all that BPM, key and time leave free, so its
    // arrows and icon are as big as the footer allows
    readonly property real loopFree: root.width - content.width - Math.round(36 * root.u)

    // The loop, like djay: ‹ the loop icon with its size inside ›, no
    // box. The icon toggles the loop (green when on); the arrows halve
    // and double it
    Row {
        id: loopRow

        // Cutlab 1.33.6: as in 1.33.0, a fixed size at the edge of the strip
        // (it only shrinks when the room is short), never growing toward the time
        readonly property real cell: Math.max(Math.round(28 * root.u), Math.min(Math.round(42 * root.u), root.loopFree / 3.8))
        readonly property real cellHeight: root.height - 6

        anchors.verticalCenter: parent.verticalCenter
        anchors.right: root.mirrored ? undefined : parent.right
        anchors.left: root.mirrored ? parent.left : undefined
        anchors.rightMargin: Math.round(12 * root.u)
        anchors.leftMargin: Math.round(12 * root.u)
        spacing: 0
        enabled: root.loaded && scratchActive.value <= 0
        opacity: enabled ? 1 : 0.4

        Item {
            width: loopRow.cell
            height: loopRow.cellHeight

            Text {
                anchors.centerIn: parent
                color: Style.text
                font.pixelSize: Math.round(30 * root.u)
                font.weight: Style.weightBold
                text: "‹"
            }
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    loopHalve.value = 1;
                    loopHalve.value = 0;
                }
            }
        }
        Item {
            width: Math.round(loopRow.cell * 1.5)
            height: loopRow.cellHeight

            // The size sits inside the icon, as in the reference footer
            Image {
                anchors.centerIn: parent
                width: Math.min(Math.round(46 * root.u), loopRow.cellHeight)
                height: width
                source: loopEnabled.value > 0 ? "icons/loop_on.svg" : "icons/loop.svg"
                sourceSize.width: 96
                sourceSize.height: 96
                opacity: loopEnabled.value > 0 ? 1 : 0.85
            }
            Text {
                anchors.centerIn: parent
                width: Math.round(30 * root.u)
                horizontalAlignment: Text.AlignHCenter
                color: loopEnabled.value > 0 ? Style.ok : Style.text
                font.family: Style.mono
                font.pixelSize: Math.round(14 * root.u)
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 8
                font.weight: Style.weightBold
                text: Style.beatsText(loopSize.value)
            }
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    if (loopEnabled.value > 0) {
                        reloop.value = 1;
                        reloop.value = 0;
                    } else {
                        loopActivate.value = 1;
                        loopActivate.value = 0;
                    }
                }
                // Hold: pick the size from a list (1/2 to 32 beats)
                onPressAndHold: loopPicker.open()
            }
        }
        Item {
            width: loopRow.cell
            height: loopRow.cellHeight

            Text {
                anchors.centerIn: parent
                color: Style.text
                font.pixelSize: Math.round(30 * root.u)
                font.weight: Style.weightBold
                text: "›"
            }
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    loopDouble.value = 1;
                    loopDouble.value = 0;
                }
            }
        }
    }

    // ---- Key Adjust (tap the key) ----
    KeyAdjustPopup {
        id: keyPopup

        group: root.group
    }

    // ---- Loop size picker (hold the loop icon): 1/2 to 32 beats ----
    Mixxx.ControlProxy {
        id: loopSizeKey

        group: root.group
        key: "beatloop_4_activate"
    }
    Popup {
        id: loopPicker

        parent: Overlay.overlay
        anchors.centerIn: Overlay.overlay
        modal: true
        padding: Style.spaceMd
        margins: Style.spaceSm
        width: Math.min(120, parent.width - 2 * Style.spaceSm)
        height: Math.min(implicitHeight, parent.height - 2 * Style.spaceSm)
        background: Rectangle {
            color: Style.panel
            radius: Style.radiusSheet
            border.width: 1
            border.color: Style.buttonBorder
        }
        Overlay.modal: Rectangle {
            color: Qt.rgba(0.03, 0.02, 0.06, 0.6)
        }
        contentItem: Column {
            spacing: 6

            Repeater {
                model: [0.5, 1, 2, 4, 8, 16, 32]

                Rectangle {
                    required property real modelData
                    readonly property bool on: Math.abs(loopSize.value - modelData) < 0.001

                    width: loopPicker.width - 20
                    height: 36
                    radius: Style.radiusControl
                    color: on ? Style.activeFill : Style.raised
                    border.width: on ? 2 : 1
                    border.color: on ? Style.activeBorder : Style.buttonBorder

                    Text {
                        anchors.centerIn: parent
                        color: Style.text
                        font.family: Style.mono
                        font.pixelSize: Style.textBody
                        font.weight: Style.weightBold
                        text: modelData === 0.5 ? "1/2" : String(modelData)
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            loopSizeKey.key = "beatloop_" + parent.modelData + "_activate";
                            loopSizeKey.value = 1;
                            loopSizeKey.value = 0;
                            loopPicker.close();
                        }
                    }
                }
            }
        }
    }
}
