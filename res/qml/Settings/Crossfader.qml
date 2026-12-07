import QtQuick
import QtQuick.Controls
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import Mixxx 1.0 as Mixxx
import ".." as Skin
import "." as Setting
import "../Theme"
import "../Cutlab" as Cutlab

// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.51 (Lui): the crossfader has its own page, apart from the
// turntables (DVS). The same rows, moved out of Turntables.qml; the values
// live in mixxx.cfg with the keys of the desktop preferences.
Category {
    id: root

    // Crossfader curves: [label, mode (0 additive, 1 constant power), curve]
    readonly property var curves: [
        [qsTr("Smooth"), 1, 1.0],
        [qsTr("Mix"), 0, 2.0],
        [qsTr("Scratch"), 0, 150.0],
        [qsTr("Hard cut"), 0, 1000.0]
    ]

    function cfg(group, key, fallback) {
        return Mixxx.Application.configValue(group, key, fallback);
    }

    function curveIndex() {
        const mode = parseInt(cfg("[Mixer Profile]", "xFaderMode", "0"));
        const curve = parseFloat(cfg("[Mixer Profile]", "xFaderCurve", "1.0"));
        let best = 0;
        let bestDiff = Number.MAX_VALUE;
        for (let i = 0; i < curves.length; i++) {
            const diff = Math.abs(Math.log(curves[i][2]) - Math.log(curve)) + (curves[i][1] === mode ? 0 : 0.5);
            if (diff < bestDiff) {
                bestDiff = diff;
                best = i;
            }
        }
        return best;
    }

    function applyCurve(index) {
        const c = curves[index];
        xfaderMode.value = c[1];
        xfaderCurve.value = c[2];
        Mixxx.Application.setConfigValue("[Mixer Profile]", "xFaderMode", String(c[1]));
        Mixxx.Application.setConfigValue("[Mixer Profile]", "xFaderCurve", String(c[2]));
    }

    property int curveNow: curveIndex()

    label: qsTr("Crossfader")

    Mixxx.ControlProxy {
        id: xfaderMode

        group: "[Mixer Profile]"
        key: "xFaderMode"
    }
    Mixxx.ControlProxy {
        id: xfaderCurve

        group: "[Mixer Profile]"
        key: "xFaderCurve"
    }
    Mixxx.ControlProxy {
        id: smartFaderControl

        group: "[Cutlab]"
        key: "smart_fader"
    }
    Mixxx.ControlProxy {
        id: smartCfxControl

        group: "[Cutlab]"
        key: "smart_cfx"
    }
    Mixxx.ControlProxy {
        id: xfaderReverse

        group: "[Mixer Profile]"
        key: "xFaderReverse"
    }

    Flickable {
        contentWidth: width
        flickableDirection: Flickable.VerticalFlick
        anchors.fill: parent
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        contentHeight: column.implicitHeight + 32

        ColumnLayout {
            id: column

            anchors.left: parent.left
            anchors.margins: 16
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: 14

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 12

                Text {
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    text: qsTr("CURVA")
                    color: "#7c7f98"
                    font.pixelSize: 9
                    font.weight: Font.ExtraBold
                    font.letterSpacing: 0.8
                    Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        spacing: 2
                        Text { Layout.fillWidth: true; text: qsTr("Curva"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight }
                    }
                    Cutlab.ProtoSeg {
                        // Suave, Mezcla and Corte; Scratch stays in the Crossfader card below
                        readonly property var picks: [0, 1, 3]
                        labels: [qsTr("Suave"), qsTr("Mezcla"), qsTr("Corte")]
                        current: picks.indexOf(root.curveNow)
                        onPicked: index => {
                            root.applyCurve(picks[index]);
                            root.curveNow = picks[index];
                        }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        spacing: 2
                        Text { Layout.fillWidth: true; text: qsTr("Hamster (invertido)"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight }
                    }
                    Cutlab.ProtoSeg {
                        labels: [qsTr("No"), qsTr("Sí")]
                        current: xfaderReverse.value > 0 ? 1 : 0
                        onPicked: index => {
                            xfaderReverse.value = index;
                            Mixxx.Application.setConfigValue("[Mixer Profile]", "xFaderReverse", index ? "1" : "0");
                        }
                    }
                }
            }

            // ---------------- Crossfader ----------------
            Card {
                title: qsTr("Crossfader")
                subtitle: qsTr("Scratch and Hard cut open the channel fully in the first millimetres, like a battle mixer.")

                FormRow {
                    Layout.fillWidth: true
                    spacing: 12

                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        Layout.preferredWidth: 90
                        color: "#7c7f98"
                        font.pixelSize: 11
                        text: qsTr("Curve")
                    }
                    Setting.RatioChoice {
                        id: curveChoice

                        options: root.curves.map(c => c[0])
                        selected: root.curves[root.curveNow][0]

                        onSelectedChanged: {
                            const i = options.indexOf(selected);
                            if (i >= 0 && i !== root.curveIndex()) {
                                root.applyCurve(i);
                            }
                            root.curveNow = Math.max(0, i);
                        }
                    }
                }
                // Fine tuning of the cut: how far the fader travels before
                // the channel is fully open (sharp for scratch)
                FormRow {
                    Layout.fillWidth: true
                    spacing: 12

                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        Layout.preferredWidth: 90
                        color: "#7c7f98"
                        font.pixelSize: 11
                        text: qsTr("Cut edge")
                    }
                    Slider {
                        id: cutSlider

                        // 0 soft (curve 2) … 1 razor sharp (curve 1000)
                        readonly property real minLog: Math.log(2)
                        readonly property real maxLog: Math.log(1000)

                        Layout.fillWidth: true
                        from: 0
                        to: 1
                        value: xfaderMode.value > 0 ? 0 : Math.max(0, Math.min(1, (Math.log(Math.max(2, xfaderCurve.value)) - minLog) / (maxLog - minLog)))
                        onMoved: {
                            const curve = Math.exp(minLog + value * (maxLog - minLog));
                            xfaderMode.value = 0;
                            xfaderCurve.value = curve;
                            Mixxx.Application.setConfigValue("[Mixer Profile]", "xFaderMode", "0");
                            Mixxx.Application.setConfigValue("[Mixer Profile]", "xFaderCurve", String(curve));
                        }

                        background: Rectangle {
                            x: cutSlider.leftPadding
                            y: cutSlider.topPadding + cutSlider.availableHeight / 2 - height / 2
                            width: cutSlider.availableWidth
                            height: 6
                            radius: 3
                            color: Cutlab.Style.buttonBorder

                            Rectangle {
                                width: cutSlider.visualPosition * parent.width
                                height: parent.height
                                radius: 3
                                color: Cutlab.Style.activeBorder
                            }
                        }
                        handle: Rectangle {
                            x: cutSlider.leftPadding + cutSlider.visualPosition * (cutSlider.availableWidth - width)
                            y: cutSlider.topPadding + cutSlider.availableHeight / 2 - height / 2
                            width: 22
                            height: 22
                            radius: width / 2
                            border.color: Cutlab.Style.white
                            border.width: 2
                            color: Cutlab.Style.activeBorder
                        }
                    }
                    Text {
                        Layout.minimumWidth: 0
                        Layout.preferredWidth: 70
                        color: "#d1d1d6"
                        font.pixelSize: 11
                        elide: Text.ElideRight
                        text: cutSlider.value > 0.85 ? qsTr("Razor") : (cutSlider.value > 0.5 ? qsTr("Sharp") : qsTr("Soft"))
                    }
                }
                FormRow {
                    Layout.fillWidth: true
                    spacing: 12

                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        Layout.preferredWidth: 90
                        color: "#7c7f98"
                        font.pixelSize: 11
                        text: qsTr("Hamster")
                    }
                    Setting.RatioChoice {
                        options: [qsTr("off"), qsTr("on")]
                        selected: xfaderReverse.value > 0 ? options[1] : options[0]

                        onSelectedChanged: {
                            const on = selected === options[1];
                            if (on !== (xfaderReverse.value > 0)) {
                                xfaderReverse.value = on ? 1 : 0;
                                Mixxx.Application.setConfigValue("[Mixer Profile]", "xFaderReverse", on ? "1" : "0");
                            }
                        }
                    }
                }
                // [AI-generated text, Claude (Anthropic) — start]
                // Cutlab 1.31: Smart Fader, at the bottom of the crossfader.
                // On, the crossfader of the controller in use (or of the
                // screen) mixes by itself: the incoming track moves its BPM
                // to the outgoing one, the bass goes from one track to the
                // other and the volume curve is linear. Kept by the app
                // ([Cutlab] smart_fader, see CutlabBridge.qml).
                FormRow {
                    Layout.fillWidth: true
                    spacing: 12

                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        Layout.preferredWidth: 90
                        color: "#7c7f98"
                        font.pixelSize: 11
                        text: qsTr("Smart Fader")
                    }
                    Setting.RatioChoice {
                        options: [qsTr("off"), qsTr("on")]
                        selected: smartFaderControl.value > 0 ? options[1] : options[0]

                        onSelectedChanged: {
                            const on = selected === options[1];
                            if (on !== (smartFaderControl.value > 0)) {
                                smartFaderControl.value = on ? 1 : 0;
                            }
                        }
                    }
                }
                Text {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    wrapMode: Text.WordWrap
                    color: "#6e7390"
                    font.pixelSize: 10
                    text: qsTr("Smart Fader: al mover el crossfader, el tema que entra acerca su BPM al que sale, los bajos pasan de un tema al otro y el volumen va en línea recta. Funciona con el crossfader de cualquier controladora.")
                }
                // Cutlab 1.33.6: Smart CFX moved here from the tools panel of
                // the decks (its tab is gone). The choice is shared by both
                // decks: the filter alone or the effect that goes with the knob.
                FormRow {
                    Layout.fillWidth: true
                    spacing: 12

                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        Layout.preferredWidth: 90
                        color: "#7c7f98"
                        font.pixelSize: 11
                        text: qsTr("Smart CFX")
                    }
                    Setting.RatioChoice {
                        options: [qsTr("solo filtro"), qsTr("eco"), qsTr("reverb"), qsTr("flanger")]
                        selected: options[Math.max(0, Math.min(3, Math.round(smartCfxControl.value)))]

                        onSelectedChanged: {
                            const i = options.indexOf(selected);
                            if (i >= 0 && i !== Math.round(smartCfxControl.value)) {
                                smartCfxControl.value = i;
                            }
                        }
                    }
                }
                Text {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    wrapMode: Text.WordWrap
                    color: "#6e7390"
                    font.pixelSize: 10
                    text: qsTr("Smart CFX: la perilla de filtro suma el efecto elegido cuanto más se aleja del centro. Vale para los dos decks.")
                }
                // [AI-generated text, Claude (Anthropic) — end]
            }
        }
    }

    component Card: Rectangle {
        id: card

        default property alias content: cardColumn.data
        property string subtitle
        property string title

        Layout.fillWidth: true
        // 1.33.20: no card, as the groups of the prototype (AI-generated, Claude)
        border.width: 0
        color: "transparent"
        implicitHeight: cardColumn.implicitHeight + 16
        radius: 0

        ColumnLayout {
            id: cardColumn

            anchors.fill: parent
            anchors.margins: 2
            spacing: 10

            Text {
                elide: Text.ElideRight
                Layout.minimumWidth: 0
                Layout.fillWidth: true
                color: "#7c7f98"
                font.pixelSize: 9
                font.weight: Font.ExtraBold
                font.letterSpacing: 0.8
                font.capitalization: Font.AllUppercase
                text: card.title
                Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
            }
            Text {
                Layout.minimumWidth: 0
                Layout.fillWidth: true
                color: "#7c7f98"
                font.pixelSize: 10
                text: card.subtitle
                visible: text !== ""
                wrapMode: Text.WordWrap
            }
        }
    }
}
}
// [AI-generated text, Claude (Anthropic) — end]
