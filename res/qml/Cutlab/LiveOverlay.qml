import Mixxx 1.0 as Mixxx
import QtQuick

// Over the waveform of a deck while it plays its turntable live
// (passthrough): "En vivo" instead of a track, and Capturar. A tap keeps
// the last beats picked (1, 2, 4, 8), held it keeps what plays while held.
Rectangle {
    id: root

    required property string group
    property real u: 1
    readonly property var engine: Live.forGroup(group)
    readonly property bool live: !!engine && engine.live
    readonly property bool tall: height >= 110 * u

    function px(value) {
        return Math.round(value * root.u);
    }

    visible: live
    color: Qt.rgba(0.055, 0.051, 0.102, 0.92)
    z: 40

    // Nothing reaches the waveform below (scratch, zoom)
    MouseArea {
        anchors.fill: parent
    }

    Column {
        anchors.centerIn: parent
        width: parent.width - root.px(16)
        spacing: root.px(4)

        // Wraps on a narrow lane (upright)
        Flow {
            // Cutlab 1.33.6: clear of the badges of the lane (A, DVS, EN VIVO)
            // and compact, so it never runs over the top of the lane
            leftPadding: root.width > root.px(700) ? root.px(150) : 0
            width: parent.width
            spacing: root.px(8)

            // Beats of a tap
            Row {
                height: Math.max(36, root.px(34))
                spacing: root.px(4)

                Repeater {
                    model: [1, 2, 4, 8]

                    CLButton {
                        required property int modelData

                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(36, root.px(34))
                        height: Math.max(36, root.px(30))
                        radius: root.px(8)
                        fontSize: root.px(14)
                        text: String(modelData)
                        highlighted: !!root.engine && root.engine.beats === modelData
                        onClicked: if (root.engine) root.engine.setBeats(modelData)
                    }
                }
            }
            // Capturar: tap or hold
            Rectangle {
                id: captureButton

                width: captureLabel.implicitWidth + root.px(32)
                height: Math.max(36, root.px(34))
                radius: height / 2
                color: captureMouse.pressed ? Style.danger : (root.engine && root.engine.busy ? Style.raised : Style.deckColor(root.group))

                Text {
                    id: captureLabel

                    anchors.centerIn: parent
                    color: Style.white
                    font.family: Style.font
                    font.pixelSize: root.px(15)
                    font.weight: Style.weightBold
                    text: captureMouse.pressed && captureMouse.held ? qsTr("GRABANDO…") : qsTr("CAPTURAR")
                }
                MouseArea {
                    id: captureMouse

                    property bool held: false

                    anchors.fill: parent
                    anchors.margins: -root.px(4)
                    preventStealing: true
                    onPressed: {
                        held = false;
                        holdTimer.restart();
                        if (root.engine) {
                            root.engine.pressCapture();
                        }
                    }
                    onReleased: {
                        holdTimer.stop();
                        if (root.engine) {
                            root.engine.releaseCapture();
                        }
                    }
                    onCanceled: holdTimer.stop()

                    Timer {
                        id: holdTimer

                        interval: 400
                        onTriggered: captureMouse.held = true
                    }
                }
            }
            // Capturar y tocar: the capture goes to the deck, looped, with
            // its waveform
            CLButton {
                height: Math.max(36, root.px(34))
                width: Math.max(150, root.px(150))
                radius: root.px(10)
                fontSize: root.px(13)
                text: qsTr("Capturar y tocar ▶")
                enabled: !!root.engine && !root.engine.busy
                onClicked: root.engine.captureAndPlay()
            }
            // Out of EN VIVO (also where the screen has no EN VIVO button)
            CLButton {
                width: Math.max(72, root.px(64))
                height: Math.max(36, root.px(34))
                radius: root.px(10)
                fontSize: root.px(13)
                text: qsTr("Salir")
                onClicked: if (root.engine) root.engine.toggle()
            }
            // The capture loops on a sampler: stop it
            CLButton {
                visible: !!root.engine && root.engine.samplerPlaying
                width: root.px(44)
                height: root.px(40)
                radius: root.px(10)
                fontSize: root.px(15)
                text: "■"
                onClicked: root.engine.stopSampler()
            }
        }
        // Level of the input: low (no preamp) or hot before capturing
        Rectangle {
            width: parent.width
            height: root.px(6)
            radius: height / 2
            color: Style.raised

            Rectangle {
                height: parent.height
                radius: height / 2
                width: parent.width * Math.max(0, Math.min(1, (levelControl.value + 60) / 60))
                color: levelControl.value > -3 ? Style.danger : (levelControl.value < -30 ? Style.textDim : Style.deckColor(root.group))
            }
            Mixxx.ControlProxy {
                id: levelControl

                group: root.group
                key: "vinylcontrol_input_level"
            }
        }
        Text {
            width: parent.width
            visible: root.tall || text !== ""
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            color: root.engine && root.engine.statusError ? Style.danger : Style.textSecondary
            font.family: Style.font
            font.pixelSize: root.px(12)
            text: {
                if (!root.engine) {
                    return "";
                }
                if (root.engine.status !== "") {
                    return root.engine.status;
                }
                if (!root.tall) {
                    return "";
                }
                return root.engine.referenceBpm > 0
                    ? qsTr("Tocá: los últimos %1 tiempos a %2 BPM (del otro deck) · mantené: graba mientras apretás").arg(root.engine.beats).arg(root.engine.referenceBpm.toFixed(1))
                    : qsTr("Sin BPM en el otro deck: se corta a 120 BPM y el tempo se detecta · mantené: graba mientras apretás");
            }
        }
        // A turntable straight into the interface, no preamp (one line)
        Text {
            visible: !!root.engine && root.engine.noPreamp
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            color: Style.danger
            font.family: Style.font
            font.pixelSize: root.px(12)
            font.weight: Style.weightStrong
            text: qsTr("SIN PRE PHONO: la música suena baja y finita. Usá un pre o una entrada PHONO.")
        }
    }
}
