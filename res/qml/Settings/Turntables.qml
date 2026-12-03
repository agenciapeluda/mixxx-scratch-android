import QtQuick
import QtQuick.Controls
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import Mixxx 1.0 as Mixxx
import ".." as Skin
import "." as Setting
import "../Theme"
import "../Cutlab" as Cutlab

// Cutlab: vinyl control (DVS) and crossfader settings for Android.
// The values live in mixxx.cfg with the same keys as the desktop
// preferences, so a config moved between desktop and Android keeps them.
Category {
    id: root

    // Must match MIXXX_VINYL_* in src/vinylcontrol/defs_vinylcontrol.h
    readonly property var timecodes: [
        "Serato CV02 Vinyl, Side A",
        "Serato CV02 Vinyl, Side B",
        "Serato CD",
        "Algoriddim djay PRO AI 12\", Side A",
        "Algoriddim djay PRO AI 12\", Side B (no stem support)",
        "Traktor Scratch MK1 Vinyl, Side A",
        "Traktor Scratch MK1 Vinyl, Side B",
        "Traktor Scratch MK2 Vinyl, Side A (beta)",
        "Traktor Scratch MK2 Vinyl, Side B (beta)",
        "Traktor Scratch MK2 CD (beta)",
        "Pioneer RekordBox DVS Control Vinyl, Side A",
        "Pioneer RekordBox DVS Control Vinyl, Side B",
        "MixVibes DVS V2 Vinyl",
        "MixVibes 7\""
    ]
    readonly property var speeds: ["33.3 RPM", "45 RPM"]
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

    signal devicesChanged
    // 1.33.20: the curve shown in the prototype rows (AI-generated, Claude)
    property int curveNow: curveIndex()

    label: qsTr("Turntables & Crossfader")

    // The scope of the timecode needs the signal quality reports
    Mixxx.ControlProxy {
        id: showSignalQuality

        group: "[VinylControl]"
        key: "show_signal_quality"
    }
    Component.onCompleted: {
        if (Mixxx.Application.configValue("[VinylControl]", "show_signal_quality", "0") !== "1") {
            Mixxx.Application.setConfigValue("[VinylControl]", "show_signal_quality", "1");
        }
        showSignalQuality.value = 1;
    }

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

        // As wide as the screen: the content wraps instead of

        // running off the right edge on a narrow phone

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
            // Cutlab 1.33.20: the rows of the prototype on top. Here they set
            // BOTH turntables; the DVS panel of each deck is the shortcut for
            // one (THRU on one deck only). The full settings per deck below.
            // (Decision of Lui, 3/12.)
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 12

                Mixxx.ControlProxy { id: globalMode1; group: "[Channel1]"; key: "vinylcontrol_mode" }
                Mixxx.ControlProxy { id: globalMode2; group: "[Channel2]"; key: "vinylcontrol_mode" }
                Mixxx.ControlProxy { id: globalInvert1; group: "[Channel1]"; key: "vinylcontrol_invert" }
                Mixxx.ControlProxy { id: globalInvert2; group: "[Channel2]"; key: "vinylcontrol_invert" }

                Text {
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    text: qsTr("TIMECODE")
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
                        Text { Layout.fillWidth: true; text: qsTr("Vinilo"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight }
                    }
                    Skin.ComboBox {
                        Layout.preferredWidth: 240
                        model: root.timecodes
                        currentIndex: Math.max(0, root.timecodes.indexOf(root.cfg("[Channel1]", "vinylcontrol_vinyl_type", root.timecodes[0])))
                        onActivated: {
                            // Both turntables (the DVS panel of each deck is the shortcut for one)
                            Mixxx.Application.setConfigValue("[Channel1]", "vinylcontrol_vinyl_type", root.timecodes[currentIndex]);
                            Mixxx.Application.setConfigValue("[Channel2]", "vinylcontrol_vinyl_type", root.timecodes[currentIndex]);
                            Mixxx.Application.reloadVinylControlConfig();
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
                        Text { Layout.fillWidth: true; text: qsTr("Modo"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight }
                        Text { Layout.fillWidth: true; text: qsTr("Absoluto sigue la púa; relativo deja saltar"); color: "#7c7f98"; font.pixelSize: 10; elide: Text.ElideRight }
                    }
                    Cutlab.ProtoSeg {
                        labels: [qsTr("Absoluto"), qsTr("Relativo"), qsTr("Interno")]
                        current: globalMode1.value === globalMode2.value ? globalMode1.value : -1
                        onPicked: index => {
                            globalMode1.value = index;
                            globalMode2.value = index;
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
                        Text { Layout.fillWidth: true; text: qsTr("Señal"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight }
                    }
                    Cutlab.ProtoSeg {
                        labels: [qsTr("Normal"), qsTr("Invertida")]
                        current: (globalInvert1.value > 0) === (globalInvert2.value > 0) ? (globalInvert1.value > 0 ? 1 : 0) : -1
                        onPicked: index => {
                            globalInvert1.value = index;
                            globalInvert2.value = index;
                        }
                    }
                }
                Text {
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    text: qsTr("CROSSFADER")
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
            // [AI-generated text, Claude (Anthropic) — end]

            // ---------------- Vinyl control ----------------
            Card {
                title: qsTr("Vinyl control (DVS)")
                subtitle: qsTr("Choose the sound card input of each turntable here (USB cards appear as \"directo\"), pick your timecode and turn on DVS on the deck. Start in REL mode.")

                FormRow {
                    Layout.fillWidth: true
                    spacing: 10

                    Skin.Button {
                        Layout.preferredHeight: 36
                        Layout.preferredWidth: 260
                        text: qsTr("Find USB sound cards")

                        onClicked: {
                            usbStatus.text = qsTr("Reopening the sound cards…");
                            Mixxx.SoundManager.useAndroidAudioForUsbDevices();
                        }
                    }
                    Text {
                        Layout.minimumWidth: 0
                        id: usbStatus

                        Layout.fillWidth: true
                        color: "#7c7f98"
                        font.pixelSize: 11
                        text: qsTr("If your sound card (EP-136, mixer…) is not in the list, tap here. If it still is missing, close and open the app.")
                        wrapMode: Text.WordWrap
                    }
                    Connections {
                        function onCommitted(error) {
                            usbStatus.text = error ? error : qsTr("Done: choose the input of each deck below.");
                            usbStatus.color = error ? "#ff4d5e" : "#7c7f98";
                            root.devicesChanged();
                        }

                        target: Mixxx.SoundManager
                    }
                }

                // When DVS still doesn't work: open the cards again, or copy
                // the whole sound setup to send it
                FormRow {
                    Layout.fillWidth: true
                    spacing: 10

                    Skin.Button {
                        Layout.preferredHeight: 36
                        Layout.preferredWidth: 200
                        text: qsTr("Apply the audio again")
                        onClicked: {
                            usbStatus.text = qsTr("Reopening the sound cards…");
                            Mixxx.SoundManager.reapply();
                        }
                    }
                    Skin.Button {
                        Layout.preferredHeight: 36
                        Layout.preferredWidth: 200
                        text: qsTr("Copy diagnostics")
                        onClicked: {
                            Mixxx.SoundManager.copyToClipboard(Mixxx.SoundManager.diagnostics());
                            copiedText.visible = true;
                        }
                    }
                    Text {
                        Layout.minimumWidth: 0
                        id: copiedText

                        Layout.fillWidth: true
                        visible: false
                        color: "#2bd67b"
                        font.pixelSize: 11
                        text: qsTr("Copied: paste it in the chat.")
                        wrapMode: Text.WordWrap
                    }
                }

                // What reaches each input of the USB sound card: shows which
                // pair carries the turntable before choosing it below
                ColumnLayout {
                    id: usbInputs

                    property real lastBlocks: 0
                    property bool receiving: false

                    Layout.fillWidth: true
                    spacing: 6

                    Mixxx.ControlProxy {
                        id: usbBlocks

                        group: "[Cutlab]"
                        key: "usb_in_blocks"
                    }
                    Mixxx.ControlProxy {
                        id: usbChannels

                        group: "[Cutlab]"
                        key: "usb_in_channels"
                    }
                    Timer {
                        interval: 1000
                        repeat: true
                        running: root.visible
                        triggeredOnStart: true
                        onTriggered: {
                            usbInputs.receiving = usbBlocks.value !== usbInputs.lastBlocks;
                            usbInputs.lastBlocks = usbBlocks.value;
                        }
                    }

                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        color: "#7c7f98"
                        font.pixelSize: 11
                        text: qsTr("Inputs of the USB sound card")
                    }
                    FormRow {
                        Layout.fillWidth: true
                        spacing: 6

                        Repeater {
                            model: 8

                            ColumnLayout {
                                id: meter

                                required property int index

                                Layout.preferredWidth: 34
                                spacing: 3
                                opacity: meter.index < usbChannels.value || !usbInputs.receiving ? 1 : 0.3

                                Mixxx.ControlProxy {
                                    id: peak

                                    group: "[Cutlab]"
                                    key: `usb_in_peak_${meter.index + 1}`
                                }

                                Rectangle {
                                    Layout.preferredWidth: 22
                                    Layout.preferredHeight: 70
                                    Layout.alignment: Qt.AlignHCenter
                                    radius: Cutlab.Style.radiusControl
                                    color: "#0b0a16"
                                    border.color: "#2a2940"

                                    Rectangle {
                                        anchors.bottom: parent.bottom
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: parent.width - 4
                                        anchors.bottomMargin: 2
                                        radius: 3
                                        // A dB scale, -60 dB at the bottom
                                        height: (parent.height - 4) * Math.max(0, Math.min(1, 1 + 20 * Math.log(Math.max(peak.value, 1e-6)) / Math.LN10 / 60))
                                        color: peak.value > 0.9 ? "#ff4d5e" : (peak.value > 0.5 ? "#ffb547" : "#2bd67b")
                                    }
                                }
                                Text {
                                    elide: Text.ElideRight
                                    Layout.minimumWidth: 0
                                    Layout.alignment: Qt.AlignHCenter
                                    color: "#c9cce0"
                                    font.pixelSize: 11
                                    text: String(meter.index + 1)
                                }
                            }
                        }
                        Text {
                            Layout.minimumWidth: 0
                            Layout.fillWidth: true
                            Layout.leftMargin: 10
                            color: usbInputs.receiving ? "#2bd67b" : "#ffb547"
                            font.pixelSize: 11
                            wrapMode: Text.WordWrap
                            text: usbInputs.receiving
                                ? qsTr("Audio is arriving from the card (%1 channels). Play the record: the pair that moves is the one of the turntable, choose it below.").arg(Math.round(usbChannels.value))
                                : qsTr("No audio from the card. Choose the card as the input of a deck below (the \"direct\" one), or tap Find USB sound cards.")
                        }
                    }
                }

                Repeater {
                    model: 2

                    delegate: GridLayout {
                        id: deckRow

                        required property int index
                        readonly property string group: `[Channel${index + 1}]`

                        Layout.fillWidth: true
                        columnSpacing: 12
                        columns: 4
                        rowSpacing: 6

                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            Layout.columnSpan: 4
                            Layout.topMargin: deckRow.index ? 8 : 0
                            color: "#ffffff"
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                            text: qsTr("Deck %1").arg(deckRow.index + 1)
                        }
                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            color: "#7c7f98"
                            font.pixelSize: 11
                            text: qsTr("Audio input")
                        }
                        Skin.ComboBox {
                            id: inputBox

                            property var routes: []

                            function refresh() {
                                const list = [{
                                        "label": qsTr("Choose the sound card and channels…"),
                                        "device": null,
                                        "group": 0
                                    }];
                                const devices = Mixxx.SoundManager.availableInputDevices(Mixxx.SoundManager.getAPI());
                                for (let d = 0; d < devices.length; d++) {
                                    const device = devices[d];
                                    for (let g = 0; g + 1 < Math.max(2, device.channelCount); g += 2) {
                                        list.push({
                                            "label": `${device.displayName} · ${qsTr("channels")} ${g + 1}-${g + 2}`,
                                            "device": device,
                                            "group": g
                                        });
                                    }
                                }
                                list.push({
                                    "label": qsTr("No input (turn DVS off for this deck)"),
                                    "device": null,
                                    "group": -1
                                });
                                routes = list;
                                model = list.map(r => r.label);
                                currentIndex = currentRouteIndex();
                            }
                            // The entry of the input the deck uses now, so the
                            // box shows it instead of the placeholder
                            function currentRouteIndex() {
                                const name = Mixxx.SoundManager.vinylControlInputName(deckRow.index);
                                const base = Mixxx.SoundManager.vinylControlInputChannelGroup(deckRow.index);
                                if (name === "") {
                                    return 0;
                                }
                                for (let i = 1; i < routes.length; i++) {
                                    const device = routes[i].device;
                                    if (device && (device.displayName === name || device.name === name) && routes[i].group === base) {
                                        return i;
                                    }
                                }
                                return 0;
                            }

                            Layout.columnSpan: 3
                            Layout.fillWidth: true

                            Component.onCompleted: refresh()

                            Connections {
                                function onDevicesChanged() {
                                    inputBox.refresh();
                                }

                                target: root
                            }
                            onActivated: {
                                const route = routes[currentIndex];
                                if (currentIndex === 0) {
                                    return;
                                }
                                Mixxx.SoundManager.setVinylControlInput(route.device, Math.max(0, route.group), deckRow.index);
                                currentRoute.text = route.group < 0 ? qsTr("Not routed") : route.label;
                                // Choosing an input means using it: DVS on
                                // for this deck, off with "No input"
                                dvsEnabled.value = route.group < 0 ? 0 : 1;
                            }
                        }
                        Item {
                            width: 1
                        }
                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            id: currentRoute

                            Layout.columnSpan: 3
                            Layout.fillWidth: true
                            color: text === qsTr("Not routed") ? "#ff4d5e" : "#2bd67b"
                            font.pixelSize: 11
                            function read() {
                                const name = Mixxx.SoundManager.vinylControlInputName(deckRow.index);
                                const base = Mixxx.SoundManager.vinylControlInputChannelGroup(deckRow.index);
                                text = name === "" ? qsTr("Not routed") : `${name} · ${qsTr("channels")} ${base + 1}-${base + 2}`;
                            }

                            Component.onCompleted: read()

                            Connections {
                                function onDevicesChanged() {
                                    currentRoute.read();
                                }

                                target: root
                            }
                        }
                        Item {
                            width: 1
                        }
                        Text {
                            Layout.minimumWidth: 0
                            Layout.columnSpan: 3
                            Layout.fillWidth: true
                            color: inputConfigured.value > 0 ? "#2bd67b" : "#ffb547"
                            font.pixelSize: 11
                            wrapMode: Text.WordWrap
                            text: inputConfigured.value > 0
                                ? qsTr("The audio engine is reading this input.")
                                : qsTr("The audio engine is not using this input yet: choose it again or tap Apply the audio again.")

                            Mixxx.ControlProxy {
                                id: inputConfigured

                                group: deckRow.group
                                key: "input_configured"
                            }
                        }
                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            color: "#7c7f98"
                            font.pixelSize: 11
                            text: qsTr("DVS")
                        }
                        FormRow {
                            Layout.columnSpan: 3
                            spacing: 12

                            Skin.Button {
                                Layout.preferredHeight: 40
                                Layout.preferredWidth: 150
                                activeColor: "#2bd67b"
                                highlight: dvsEnabled.value > 0
                                text: dvsEnabled.value > 0 ? qsTr("DVS on") : qsTr("DVS off")
                                onClicked: dvsEnabled.value = dvsEnabled.value > 0 ? 0 : 1
                            }
                            Text {
                                Layout.minimumWidth: 0
                                Layout.fillWidth: true
                                color: "#7c7f98"
                                font.pixelSize: 11
                                text: qsTr("With DVS on, the turntable moves this deck. It is the same as the DVS button next to the deck.")
                                wrapMode: Text.WordWrap
                            }

                            Mixxx.ControlProxy {
                                id: dvsEnabled

                                group: deckRow.group
                                key: "vinylcontrol_enabled"
                            }
                        }
                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            color: "#7c7f98"
                            font.pixelSize: 11
                            text: qsTr("Speed")
                        }
                        FormRow {
                            id: speedRow

                            // RPM the decoder measures from the timecode (before the
                            // calibration) and the one the deck uses after it
                            readonly property real nominal: root.cfg(deckRow.group, "vinylcontrol_speed_type", root.speeds[0]) === root.speeds[1] ? 45.0 : 100.0 / 3.0
                            readonly property real raw: rpmRaw.value
                            readonly property real cal: rpmCal.value > 0 ? rpmCal.value : 1.0

                            Layout.columnSpan: 3
                            spacing: 12

                            Mixxx.ControlProxy {
                                id: rpmRaw

                                group: deckRow.group
                                key: "vinylcontrol_rpm_raw"
                            }
                            Mixxx.ControlProxy {
                                id: rpmCal

                                group: deckRow.group
                                key: "vinylcontrol_rpm_cal"
                            }
                            Text {
                                Layout.minimumWidth: 110
                                color: speedRow.raw > 0 ? "#ffffff" : "#7c7f98"
                                font.pixelSize: 16
                                font.weight: Font.DemiBold
                                text: speedRow.raw > 0 ? (speedRow.raw).toFixed(2) + " RPM" : qsTr("no signal")
                            }
                            Skin.Button {
                                Layout.preferredHeight: 40
                                Layout.preferredWidth: 130
                                enabled: speedRow.raw > 0
                                text: qsTr("Calibrate")
                                onClicked: rpmCal.value = Math.max(0.8, Math.min(1.2, speedRow.nominal / speedRow.raw))
                            }
                            Skin.Button {
                                Layout.preferredHeight: 40
                                Layout.preferredWidth: 90
                                enabled: Math.abs(speedRow.cal - 1.0) > 0.0005
                                text: qsTr("Reset")
                                onClicked: rpmCal.value = 1.0
                            }
                            Text {
                                Layout.minimumWidth: 0
                                Layout.fillWidth: true
                                color: "#7c7f98"
                                font.pixelSize: 11
                                text: Math.abs(speedRow.cal - 1.0) > 0.0005
                                    ? qsTr("Calibrated: x%1 (the deck reads %2 RPM as %3).").arg(speedRow.cal.toFixed(4)).arg(speedRow.raw.toFixed(2)).arg(speedRow.nominal.toFixed(2))
                                    : qsTr("Play the record with the turntable pitch at 0 and tap Calibrate: the deck then takes that speed as %1 RPM.").arg(speedRow.nominal.toFixed(2))
                                wrapMode: Text.WordWrap
                            }
                        }
                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            color: "#7c7f98"
                            font.pixelSize: 11
                            text: qsTr("Signal")
                        }
                        FormRow {
                            Layout.columnSpan: 3
                            spacing: 14

                            Rectangle {
                                Layout.preferredHeight: 120
                                Layout.preferredWidth: 120
                                border.color: "#1d1f30"
                                color: "#0b0a16"
                                radius: 0

                                Mixxx.VinylSignalQuality {
                                    active: root.visible
                                    anchors.fill: parent
                                    anchors.margins: 4
                                    group: deckRow.group
                                }
                            }
                            Text {
                                Layout.minimumWidth: 0
                                Layout.fillWidth: true
                                color: ["#7c7f98", "#2bd67b", "#ffb547", "#ff4d5e"][Math.max(0, Math.min(3, Math.round(vinylStatus.value)))]
                                font.pixelSize: 11
                                text: [qsTr("DVS is off on this deck: turn it on with the DVS button of the deck."),
                                    qsTr("DVS on and the timecode is read well."),
                                    qsTr("Weak or unstable timecode: check the level and the needle."),
                                    qsTr("No timecode: check the input channels and the timecode type.")][Math.max(0, Math.min(3, Math.round(vinylStatus.value)))] + "\n" + qsTr("Play the record: a clean ring in the box means the timecode is read. Flat or empty: wrong channels or no signal. A messy cloud: wrong timecode type or level.")
                                wrapMode: Text.WordWrap

                                Mixxx.ControlProxy {
                                    id: vinylStatus

                                    group: deckRow.group
                                    key: "vinylcontrol_status"
                                }
                            }
                        }
                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            color: "#7c7f98"
                            font.pixelSize: 11
                            text: qsTr("Input gain")
                        }
                        // [AI-generated text, Claude (Anthropic) — start]
                        // Cutlab 1.31.1: a plain row (a FormRow took the "−"
                        // for a label, put it alone on top and squeezed the
                        // slider to a dot)
                        // [AI-generated text, Claude (Anthropic) — end]
                        RowLayout {
                            Layout.columnSpan: 3
                            Layout.fillWidth: true
                            spacing: 8

                            Mixxx.ControlProxy {
                                id: gainDb

                                group: deckRow.group
                                key: "vinylcontrol_gain_db"
                            }
                            Skin.Button {
                                Layout.preferredHeight: 40
                                Layout.preferredWidth: 44
                                text: "−"
                                onClicked: gainDb.value = Math.max(-12, Math.round(gainDb.value) - 1)
                            }
                            QQC2.Slider {
                                id: gainSlider

                                Layout.fillWidth: true
                                Layout.minimumWidth: 60
                                from: -12
                                to: 40
                                stepSize: 1
                                snapMode: QQC2.Slider.SnapAlways
                                value: gainDb.value
                                onMoved: gainDb.value = value

                                background: Rectangle {
                                    x: gainSlider.leftPadding
                                    y: gainSlider.topPadding + gainSlider.availableHeight / 2 - height / 2
                                    width: gainSlider.availableWidth
                                    height: 6
                                    radius: 3
                                    color: Cutlab.Style.buttonBorder

                                    Rectangle {
                                        width: gainSlider.visualPosition * parent.width
                                        height: parent.height
                                        radius: 3
                                        color: Cutlab.Style.activeBorder
                                    }
                                }
                                handle: Rectangle {
                                    x: gainSlider.leftPadding + gainSlider.visualPosition * (gainSlider.availableWidth - width)
                                    y: gainSlider.topPadding + gainSlider.availableHeight / 2 - height / 2
                                    width: 22
                                    height: 22
                                    radius: width / 2
                                    border.color: Cutlab.Style.white
                                    border.width: 2
                                    color: Cutlab.Style.activeBorder
                                }
                            }
                            Skin.Button {
                                Layout.preferredHeight: 40
                                Layout.preferredWidth: 44
                                text: "+"
                                onClicked: gainDb.value = Math.min(40, Math.round(gainDb.value) + 1)
                            }
                            Text {
                                Layout.preferredWidth: 64
                                color: "#ffffff"
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                horizontalAlignment: Text.AlignRight
                                text: (gainDb.value > 0 ? "+" : "") + Math.round(gainDb.value) + " dB"
                            }
                            Skin.Button {
                                Layout.preferredHeight: 40
                                Layout.preferredWidth: 64
                                text: "0 dB"
                                onClicked: gainDb.value = 0
                            }
                        }
                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            color: "#7c7f98"
                            font.pixelSize: 11
                            text: qsTr("Level")
                        }
                        FormRow {
                            id: levelRow

                            // Peak of the input after the gain, in dBFS.
                            // 0 no record turning, 1 low, 2 good, 3 clips
                            readonly property real db: inputLevel.value
                            readonly property int verdict: dvsEnabled.value <= 0 || db < -50 ? 0
                                : db >= -1 ? 3 : db < -18 ? 1 : 2
                            readonly property var colors: ["#7c7f98", "#ffb547", "#2bd67b", "#ff4d5e"]

                            Layout.columnSpan: 3
                            spacing: 12

                            Mixxx.ControlProxy {
                                id: inputLevel

                                group: deckRow.group
                                key: "vinylcontrol_input_level"
                            }
                            Rectangle {
                                Layout.preferredWidth: 160
                                Layout.preferredHeight: 14
                                radius: 0
                                color: "#0b0a16"
                                border.color: "#2a2940"

                                // The good zone, -18 to -1 dBFS (scale -60 to 0)
                                Rectangle {
                                    x: 2 + (parent.width - 4) * (42 / 60)
                                    y: 2
                                    width: (parent.width - 4) * (17 / 60)
                                    height: parent.height - 4
                                    color: "#2bd67b"
                                    opacity: 0.18
                                }
                                Rectangle {
                                    x: 2
                                    y: 2
                                    radius: 3
                                    height: parent.height - 4
                                    width: (parent.width - 4) * Math.max(0, Math.min(1, (levelRow.db + 60) / 60))
                                    color: levelRow.colors[levelRow.verdict]
                                }
                            }
                            Text {
                                Layout.minimumWidth: 0
                                Layout.fillWidth: true
                                color: levelRow.colors[levelRow.verdict]
                                font.pixelSize: 12
                                font.weight: levelRow.verdict === 2 ? Font.Normal : Font.DemiBold
                                wrapMode: Text.WordWrap
                                text: [qsTr("Play the record to measure the level."),
                                    qsTr("Low signal (%1 dB): raise the gain.").arg(Math.round(levelRow.db)),
                                    qsTr("Good (%1 dB).").arg(Math.round(levelRow.db)),
                                    qsTr("Clipping: lower the gain.")][levelRow.verdict]
                            }
                        }
                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            color: "#7c7f98"
                            font.pixelSize: 11
                            text: qsTr("Timecode")
                        }
                        Skin.ComboBox {
                            id: timecodeBox

                            Layout.columnSpan: 3
                            Layout.fillWidth: true
                            currentIndex: Math.max(0, root.timecodes.indexOf(root.cfg(deckRow.group, "vinylcontrol_vinyl_type", root.timecodes[0])))
                            model: root.timecodes

                            onActivated: {
                                Mixxx.Application.setConfigValue(deckRow.group, "vinylcontrol_vinyl_type", root.timecodes[currentIndex]);
                                Mixxx.Application.reloadVinylControlConfig();
                            }
                        }
                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            color: "#7c7f98"
                            font.pixelSize: 11
                            text: qsTr("Speed")
                        }
                        Setting.RatioChoice {
                            options: root.speeds
                            selected: root.cfg(deckRow.group, "vinylcontrol_speed_type", root.speeds[0]) === root.speeds[1] ? root.speeds[1] : root.speeds[0]

                            onSelectedChanged: {
                                if (selected !== root.cfg(deckRow.group, "vinylcontrol_speed_type", root.speeds[0])) {
                                    Mixxx.Application.setConfigValue(deckRow.group, "vinylcontrol_speed_type", selected);
                                    Mixxx.Application.reloadVinylControlConfig();
                                }
                            }
                        }
                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            color: "#7c7f98"
                            font.pixelSize: 11
                            text: qsTr("Lead-in (s)")
                        }
                        SpinBox {
                            from: 0
                            to: 60
                            value: parseInt(root.cfg(deckRow.group, "vinylcontrol_lead_in_time", "0"))

                            onValueModified: {
                                Mixxx.Application.setConfigValue(deckRow.group, "vinylcontrol_lead_in_time", String(value));
                                Mixxx.Application.reloadVinylControlConfig();
                            }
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
