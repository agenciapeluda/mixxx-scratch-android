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

            // [AI-generated text, Claude (Anthropic) — start]
            // Cutlab 1.33.51 (Lui): the page as the prototype ("Crossfader"):
            // the three curves drawn, the choice, Hamster; then the settings
            // of the cut. All in Spanish, no card, no row twice.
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
                // The three curves drawn: A (purple) falls, B (cyan) rises.
                // Touching one chooses it, like the control below.
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Repeater {
                        model: [
                            { name: qsTr("SUAVE"), curve: 0, shape: 0 },
                            { name: qsTr("MEZCLA"), curve: 1, shape: 1 },
                            { name: qsTr("CORTE"), curve: 3, shape: 2 }
                        ]

                        Rectangle {
                            id: curveCard

                            required property var modelData
                            readonly property bool chosen: root.curveNow === modelData.curve

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.minimumWidth: 0
                            implicitHeight: 92
                            radius: 7
                            color: "#0b0c16"
                            border.width: 1
                            border.color: chosen ? "#8f84f5" : "#262842"

                            Text {
                                x: 8
                                y: 5
                                text: curveCard.modelData.name
                                color: curveCard.chosen ? "#ffffff" : "#8b8da6"
                                font.pixelSize: 9
                                font.weight: Font.ExtraBold
                                font.letterSpacing: 0.8
                            }
                            Text {
                                anchors.right: parent.right
                                anchors.rightMargin: 8
                                y: 5
                                text: "A  ━  B  ━"
                                color: "#7c7f98"
                                font.pixelSize: 8
                            }
                            Canvas {
                                id: curveCanvas

                                x: 8
                                y: 22
                                width: parent.width - 16
                                height: parent.height - 30
                                onWidthChanged: requestPaint()
                                onPaint: {
                                    const ctx = getContext("2d");
                                    ctx.reset();
                                    const w = width, h = height;
                                    const kind = curveCard.modelData.shape;
                                    function line(color, fn) {
                                        ctx.beginPath();
                                        for (let i = 0; i <= 40; i++) {
                                            const x = i / 40;
                                            const y = h - 2 - fn(x) * (h - 4);
                                            if (i === 0) ctx.moveTo(x * w, y); else ctx.lineTo(x * w, y);
                                        }
                                        ctx.lineWidth = 2;
                                        ctx.strokeStyle = color;
                                        ctx.stroke();
                                    }
                                    const A = x => kind === 0 ? Math.cos(x * Math.PI / 2) : (kind === 1 ? (x < 0.5 ? 1 : 2 * (1 - x)) : (x < 0.97 ? 1 : (1 - x) / 0.03));
                                    const B = x => kind === 0 ? Math.sin(x * Math.PI / 2) : (kind === 1 ? (x > 0.5 ? 1 : 2 * x) : (x > 0.03 ? 1 : x / 0.03));
                                    line("#7f71f6", A);
                                    line("#3fc3d8", B);
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    root.applyCurve(curveCard.modelData.curve);
                                    root.curveNow = curveCard.modelData.curve;
                                }
                            }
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
                        Text { Layout.fillWidth: true; text: qsTr("Curva"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight }
                        Text { Layout.fillWidth: true; text: qsTr("Suave mezcla despacio; Corte corta de golpe (scratch)"); color: "#6e7390"; font.pixelSize: 10; wrapMode: Text.WordWrap }
                    }
                    Cutlab.ProtoSeg {
                        // Suave, Mezcla and Corte (curves 0, 1 and 3 of the list)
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
                        Text { Layout.fillWidth: true; text: qsTr("Invierte los lados del crossfader"); color: "#6e7390"; font.pixelSize: 10; wrapMode: Text.WordWrap }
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

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 12

                Text {
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    text: qsTr("AJUSTES DEL CORTE")
                    color: "#7c7f98"
                    font.pixelSize: 9
                    font.weight: Font.ExtraBold
                    font.letterSpacing: 0.8
                    Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                }
                // Cut edge: how far the fader travels before the channel is
                // fully open (0 soft … 1 razor sharp)
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    ColumnLayout {
                        Layout.preferredWidth: 220
                        Layout.minimumWidth: 0
                        spacing: 2
                        Text { Layout.fillWidth: true; text: qsTr("Borde de corte"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight }
                        Text { Layout.fillWidth: true; text: qsTr("Qué tan pegado al borde empieza a cortar"); color: "#6e7390"; font.pixelSize: 10; wrapMode: Text.WordWrap }
                    }
                    Slider {
                        id: cutSlider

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
                            root.curveNow = root.curveIndex();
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
                        Layout.preferredWidth: 44
                        horizontalAlignment: Text.AlignRight
                        color: "#d1d1d6"
                        font.pixelSize: 11
                        text: Math.round(cutSlider.value * 100) + " %"
                    }
                }
                // Smart Fader (1.31): on, the crossfader of the controller in
                // use mixes by itself. Kept by the app ([Cutlab] smart_fader).
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        spacing: 2
                        Text { Layout.fillWidth: true; text: qsTr("Smart Fader"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight }
                        Text { Layout.fillWidth: true; text: qsTr("Al mover el crossfader, el tema que entra acerca su BPM al que sale, los bajos pasan de un tema al otro y el volumen va en línea recta. Funciona con el crossfader de cualquier controladora."); color: "#6e7390"; font.pixelSize: 10; wrapMode: Text.WordWrap }
                    }
                    Cutlab.ProtoSeg {
                        labels: [qsTr("off"), qsTr("on")]
                        current: smartFaderControl.value > 0 ? 1 : 0
                        onPicked: index => smartFaderControl.value = index
                    }
                }
                // Smart CFX (1.33.6): the choice is shared by both decks.
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        spacing: 2
                        Text { Layout.fillWidth: true; text: qsTr("Smart CFX"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight }
                        Text { Layout.fillWidth: true; text: qsTr("La perilla de filtro suma el efecto elegido cuanto más se aleja del centro. Vale para los dos decks."); color: "#6e7390"; font.pixelSize: 10; wrapMode: Text.WordWrap }
                    }
                    Cutlab.ProtoSeg {
                        labels: [qsTr("solo filtro"), qsTr("eco"), qsTr("reverb"), qsTr("flanger")]
                        current: Math.max(0, Math.min(3, Math.round(smartCfxControl.value)))
                        onPicked: index => smartCfxControl.value = index
                    }
                }
            }
            // [AI-generated text, Claude (Anthropic) — end]
        }
    }

}
// [AI-generated text, Claude (Anthropic) — end]
