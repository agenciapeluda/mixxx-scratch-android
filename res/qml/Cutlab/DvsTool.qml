// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33: the DVS tab of a deck's panel. Everything to run a timecode
// record at a tap: DVS on/off with how well the timecode is read, the modes
// (ABS, REL, INT and THRU = the turntable plays through the channel), the
// speed read (RPM) and its calibration.
// [AI-generated text, Claude (Anthropic) — end]
import Mixxx 1.0 as Mixxx
import QtQuick

Item {
    id: root

    required property string group
    readonly property color deckColor: Style.deckColor(root.group)
    readonly property bool dvsOn: enabledControl.value > 0
    readonly property int mode: Math.round(modeControl.value)
    readonly property var live: Live.forGroup(root.group)
    readonly property bool thru: !!root.live && root.live.live
    readonly property int bars: Math.round(Math.max(0, Math.min(1, quality.value)) * 4)
    readonly property real raw: rpmRaw.value
    readonly property real cal: rpmCal.value > 0 ? rpmCal.value : 1.0
    readonly property real nominal: root.raw > 40 ? 45.0 : 100.0 / 3.0

    Mixxx.ControlProxy {
        id: enabledControl

        group: root.group
        key: "vinylcontrol_enabled"
    }
    Mixxx.ControlProxy {
        id: modeControl

        group: root.group
        key: "vinylcontrol_mode"
    }
    Mixxx.ControlProxy {
        id: quality

        group: root.group
        key: "vinylcontrol_quality"
    }
    Mixxx.ControlProxy {
        id: rpmRaw

        group: root.group
        key: "vinylcontrol_rpm_raw"
    }
    Mixxx.ControlProxy {
        id: rpmCal

        group: root.group
        key: "vinylcontrol_rpm_cal"
    }

    Column {
        anchors.fill: parent
        anchors.margins: Style.spaceSm
        spacing: 6

        // DVS on/off with the timecode quality
        Rectangle {
            width: parent.width
            height: Math.max(40, Math.min(52, root.height * 0.15))
            radius: Style.radiusPanel
            color: root.dvsOn ? Qt.darker(root.deckColor, 1.5) : Style.raised
            border.width: root.dvsOn ? 2 : 1
            border.color: root.dvsOn ? root.deckColor : Style.buttonBorder

            Text {
                anchors.left: parent.left
                anchors.leftMargin: Style.spaceLg
                anchors.verticalCenter: parent.verticalCenter
                color: root.dvsOn ? Style.white : Style.text
                font.family: Style.font
                font.pixelSize: Style.textTitle
                font.weight: Style.weightBold
                text: root.dvsOn ? qsTr("DVS activado") : qsTr("DVS apagado")
            }
            Row {
                anchors.right: parent.right
                anchors.rightMargin: Style.spaceLg
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                visible: root.dvsOn

                Repeater {
                    model: 4

                    Rectangle {
                        required property int index

                        anchors.bottom: parent.bottom
                        width: 6
                        height: 8 + 5 * index
                        radius: 2
                        color: index < root.bars ? Style.white : Qt.rgba(1, 1, 1, 0.25)
                    }
                }
            }
            MouseArea {
                anchors.fill: parent
                onClicked: enabledControl.value = root.dvsOn ? 0 : 1
            }
        }

        // The modes
        Row {
            id: modes

            width: parent.width
            height: Math.max(40, Math.min(52, root.height * 0.15))
            spacing: 6

            Repeater {
                model: [["abs", "ABS"], ["rel", "REL"], ["int", "INT"], ["thru", "THRU"]]

                Rectangle {
                    id: modeButton

                    required property var modelData
                    readonly property string kind: modelData[0]
                    readonly property bool on: kind === "thru" ? root.thru : (root.dvsOn && root.mode === ["abs", "rel", "int"].indexOf(kind))
                    readonly property bool usable: kind === "thru" || root.dvsOn

                    width: (modes.width - 3 * modes.spacing) / 4
                    height: modes.height
                    radius: Style.radiusControl
                    color: on ? Qt.darker(root.deckColor, 1.5) : (modeMouse.pressed ? Style.buttonPressed : Style.raised)
                    border.width: on ? 2 : 1
                    border.color: on ? root.deckColor : Style.buttonBorder
                    opacity: usable ? 1 : 0.4

                    Text {
                        anchors.centerIn: parent
                        color: modeButton.on ? Style.white : Style.text
                        font.family: Style.font
                        font.pixelSize: Math.max(13, Math.min(20, modeButton.width * 0.22))
                        font.weight: Style.weightBold
                        text: modeButton.modelData[1]
                    }
                    MouseArea {
                        id: modeMouse

                        anchors.fill: parent
                        onClicked: {
                            if (modeButton.kind === "thru") {
                                if (root.live) {
                                    root.live.toggle();
                                }
                            } else if (root.dvsOn) {
                                modeControl.value = ["abs", "rel", "int"].indexOf(modeButton.kind);
                            }
                        }
                    }
                }
            }
        }
        Text {
            width: parent.width
            wrapMode: Text.WordWrap
            font.family: Style.font
            font.pixelSize: Style.textSmall
            color: root.live && root.live.needsInput ? Style.danger : Style.textSecondary
            text: root.live && root.live.needsInput ? qsTr("No hay entrada de audio: elegila en Ajustes › Hardware › Entrada.")
                : root.thru ? qsTr("THRU: el plato suena directo por el canal (EN VIVO).")
                : root.mode === 0 ? qsTr("ABS: la aguja marca la posición del tema.")
                : root.mode === 1 ? qsTr("REL: sigue el movimiento del disco, sin saltar.")
                : qsTr("INT: el tema sigue solo, sin depender de la aguja.")
        }

        // Speed read from the timecode and its calibration
        Row {
            width: parent.width
            height: 40
            spacing: 6

            Rectangle {
                width: parent.width * 0.38
                height: 40
                radius: Style.radiusControl
                color: Style.raised
                border.width: 1
                border.color: Style.buttonBorder

                Text {
                    anchors.centerIn: parent
                    width: parent.width - 8
                    horizontalAlignment: Text.AlignHCenter
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 9
                    color: root.raw > 0 ? Style.text : Style.textDim
                    font.family: Style.font
                    font.pixelSize: Style.textBody
                    font.weight: Style.weightStrong
                    text: root.raw > 0 ? root.raw.toFixed(2) + " RPM" : qsTr("sin señal")
                }
            }
            CLButton {
                width: parent.width * 0.31 - 6
                height: 40
                text: qsTr("Calibrar")
                fontSize: 13
                enabled: root.raw > 0
                onClicked: rpmCal.value = Math.max(0.8, Math.min(1.2, root.nominal / root.raw))
            }
            CLButton {
                width: parent.width * 0.31 - 6
                height: 40
                text: qsTr("Restablecer")
                fontSize: 13
                enabled: Math.abs(root.cal - 1.0) > 0.0005
                onClicked: rpmCal.value = 1.0
            }
        }

        // Cutlab 1.33.1: the capture bank lives here, next to the input it
        // records. Slots take the last beats of the turntable (THRU)
        Text {
            width: parent.width
            color: Style.textDim
            font.family: Style.font
            font.pixelSize: Style.textLabel
            font.weight: Style.weightStrong
            font.letterSpacing: 0.6
            text: qsTr("CAPTURA · guarda lo último que entra y lo dispara como sampler")
            elide: Text.ElideRight
        }
        CapturePads {
            width: parent.width
            height: Math.max(80, root.height - 16 - y)
            group: root.group
        }
    }
}
