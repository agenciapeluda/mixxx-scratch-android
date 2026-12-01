import Mixxx 1.0 as Mixxx
import QtQuick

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
    readonly property real u: Math.max(0.7, Math.min(1.3, height / 64))

    radius: 10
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
                    font.weight: Font.Bold
                    text: root.loaded && root.bpmNow > 0 ? root.bpmNow.toFixed(1) : "--"
                }
                Text {
                    anchors.baseline: bpmText.baseline
                    color: Style.textDim
                    font.family: Style.font
                    font.pixelSize: Math.round(11 * root.u)
                    font.weight: Font.DemiBold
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
                font.weight: Font.Bold
                text: parent.keyText
            }
        }

        // Time left
        Text {
            anchors.verticalCenter: parent.verticalCenter
            color: endOfTrack.value > 0 ? Style.danger : Style.text
            font.family: Style.mono
            font.pixelSize: Math.round(22 * root.u)
            font.weight: Font.Bold
            text: root.loaded ? "-" + Style.formatTime(root.remaining) : ""
        }

        // The loop, like djay: three buttons in one piece, ‹ size ›. The
        // size toggles the loop (green when on); LOOP is the label below
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1
            enabled: root.loaded && scratchActive.value <= 0
            opacity: enabled ? 1 : 0.4

            Rectangle {
                id: loopBox

                readonly property real cell: Math.round(36 * root.u)

                width: cell * 2.4 + 2 * 1
                height: Math.round(34 * root.u)
                radius: 10
                color: Style.raised
                border.width: loopEnabled.value > 0 ? 2 : 1
                border.color: loopEnabled.value > 0 ? Style.ok : Style.buttonBorder
                clip: true

                Row {
                    anchors.fill: parent
                    layoutDirection: Qt.LeftToRight

                    Item {
                        width: loopBox.cell * 0.8
                        height: parent.height

                        Text {
                            anchors.centerIn: parent
                            color: Style.text
                            font.pixelSize: Math.round(18 * root.u)
                            font.weight: Font.Bold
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
                    Rectangle {
                        width: 1
                        height: parent.height
                        color: Style.divider
                    }
                    Item {
                        width: loopBox.cell * 0.8
                        height: parent.height

                        Rectangle {
                            anchors.fill: parent
                            color: Style.ok
                            opacity: loopEnabled.value > 0 ? 0.22 : 0
                        }
                        Text {
                            anchors.centerIn: parent
                            color: loopEnabled.value > 0 ? Style.ok : Style.text
                            font.family: Style.mono
                            font.pixelSize: Math.round(16 * root.u)
                            font.weight: Font.Bold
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
                        }
                    }
                    Rectangle {
                        width: 1
                        height: parent.height
                        color: Style.divider
                    }
                    Item {
                        width: loopBox.cell * 0.8
                        height: parent.height

                        Text {
                            anchors.centerIn: parent
                            color: Style.text
                            font.pixelSize: Math.round(18 * root.u)
                            font.weight: Font.Bold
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
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                color: loopEnabled.value > 0 ? Style.ok : Style.textDim
                font.family: Style.font
                font.pixelSize: Math.round(10 * root.u)
                font.weight: Font.DemiBold
                text: qsTr("LOOP")
            }
        }
        // Sync, only while on
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: syncEnabled.value > 0
            width: syncBadge.implicitWidth + Math.round(14 * root.u)
            height: Math.round(24 * root.u)
            radius: 6
            color: Style.deckColor(root.group)

            Text {
                id: syncBadge

                anchors.centerIn: parent
                color: Style.background
                font.family: Style.font
                font.pixelSize: Math.round(12 * root.u)
                font.weight: Font.Bold
                text: qsTr("SYNC")
            }
        }
    }
}
