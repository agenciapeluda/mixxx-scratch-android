import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Mixxx 1.0 as Mixxx
import ".." as Skin
import "../Theme"
import "../Cutlab" as Cutlab

Category {
    id: root

    property bool committing: false
    property bool hasChanges: router.hasChanges
    property string activePreset: ""
    // True once the user tapped a preset in this session. Only then are the
    // outputs rebuilt on save; otherwise the configured routing is kept.
    property bool presetChosen: false
    // Warning or error about the selected preset, shown below the presets
    property string presetMessage: ""
    property bool presetError: false
    property bool loading: false
    property bool showAdvancedRouter: false

    // The Android enumerator suffixes device names with their type, e.g.
    // "TB331FC: Speaker", "DDJ-400: USB" or "Buds: Bluetooth".
    function outputDeviceKinds() {
        let kinds = {
            speaker: null,
            wired: null,
            bluetooth: null,
            usb: null,
            other: null
        };
        let devices = Mixxx.SoundManager.availableOutputDevices(soundApi.selected) || [];
        for (let d of devices) {
            let n = d.displayName || "";
            if (n.endsWith(": USB")) {
                // Prefer the device exposing the most channels (a DJ
                // controller rather than e.g. a USB headset)
                if (!kinds.usb || d.channelCount > kinds.usb.channelCount)
                    kinds.usb = d;
            } else if (n.endsWith(": Speaker") || n.endsWith(": Altavoz")) {
                kinds.speaker = kinds.speaker || d;
            } else if (n.endsWith(": Wired headphones") || n.endsWith(": Wired headset")) {
                kinds.wired = kinds.wired || d;
            } else if (n.endsWith(": Bluetooth")) {
                kinds.bluetooth = kinds.bluetooth || d;
            } else if (d.channelCount >= 4) {
                kinds.usb = kinds.usb || d;
            } else {
                kinds.other = kinds.other || d;
            }
        }
        return kinds;
    }

    // [AI-generated text, Claude (Anthropic) — start]
    // 1.33.20: every stereo pair of every output, for the two dropdowns of the
    // prototype ("USB · DDJ-REV1 (canales 1–2)")
    property var customMain: null
    property var customHead: null
    property var outputChoices: []
    // 1.33.54: the dropdowns show what is really configured (nothing if it
    // is not in the list) and follow the list when a device is plugged in
    property int knownDeviceCount: -1
    // 1.33.55: Deck 1 / Deck 2 straight to their own pair (without the mixer)
    property var customDeck1: null
    property var customDeck2: null
    function indexOfDeck(c) {
        return c ? root.outputChoices.indexOf(c) + 1 : 0;
    }
    // 1.33.55: "Ninguna" first, so the master can be left out when the decks
    // go out alone
    function indexOfMain() {
        const c = root.customMain;
        return c ? root.outputChoices.indexOf(c) + 1 : 0;
    }
    function indexOfHead() {
        const c = root.customHead;
        return c ? root.outputChoices.indexOf(c) + 1 : 0;
    }
    function updateOutputChoices() {
        let list = [];
        let devices = Mixxx.SoundManager.availableOutputDevices(soundApi.selected) || [];
        for (let d of devices) {
            const n = d.displayName || "";
            const count = Math.max(2, d.channelCount);
            for (let ch = 0; ch + 2 <= count; ch += 2) {
                list.push({ device: d, channel: ch, label: count > 2 ? qsTr("%1 (canales %2–%3)").arg(n).arg(ch + 1).arg(ch + 2) : n });
            }
        }
        root.outputChoices = list;
        root.knownDeviceCount = devices.length;
        // What is configured now
        root.customMain = null;
        root.customHead = null;
        root.customDeck1 = null;
        root.customDeck2 = null;
        for (let c of list) {
            const conns = c.device.connections(Mixxx.SoundManager) || [];
            for (let i = 0; i < conns.length; i++) {
                const k = conns[i];
                if (k.channelGroup === c.channel || k.channelGroup === c.channel / 2) {
                    if (k.type === 0 && !root.customMain) root.customMain = c;
                    if (k.type === 1 && !root.customHead) root.customHead = c;
                    if (k.type === 4 && k.index === 0 && !root.customDeck1) root.customDeck1 = c;
                    if (k.type === 4 && k.index === 1 && !root.customDeck2) root.customDeck2 = c;
                }
            }
        }
    }
    // [AI-generated text, Claude (Anthropic) — end]

    function isUsbDevice(device) {
        return !!device && ((device.displayName || "").endsWith(": USB") || device.channelCount >= 4);
    }

    // Returns the outputs a preset needs, without touching anything:
    // {outputs: [{device, type, channel}], headSplit, syncBuffers, sampleRate, message, error}
    // Output types: 0 = Main, 1 = Headphones
    function presetPlan(presetType) {
        let k = outputDeviceKinds();
        let plan = {
            outputs: [],
            headSplit: 0,
            syncBuffers: -1,
            sampleRate: 0,
            message: "",
            error: false
        };
        // [AI-generated text, Claude (Anthropic) — start]
        // 1.33.20: the two outputs of the prototype, chosen by hand
        if (presetType === "custom") {
            const m = root.customMain, h = root.customHead;
            const d1 = root.customDeck1, d2 = root.customDeck2;
            if (!m && !d1 && !d2) {
                plan.error = true;
                plan.message = qsTr("No audio output was found.");
                return plan;
            }
            if (m) plan.outputs.push({ device: m.device, type: 0, channel: m.channel, index: 0 });
            if (h) plan.outputs.push({ device: h.device, type: 1, channel: h.channel, index: 0 });
            if (d1) plan.outputs.push({ device: d1.device, type: 4, channel: d1.channel, index: 0 });
            if (d2) plan.outputs.push({ device: d2.device, type: 4, channel: d2.channel, index: 1 });
            // Two sound cards: the second one follows the first one's clock
            const names = {};
            for (let o of plan.outputs) names[o.device.displayName] = true;
            if (Object.keys(names).length > 1) {
                plan.syncBuffers = 2;
            }
            return plan;
        }
        // [AI-generated text, Claude (Anthropic) — end]
        if (presetType === "single") {
            let dev = k.bluetooth || k.wired || k.speaker || k.other;
            if (!dev) {
                plan.error = true;
                plan.message = qsTr("No audio output was found.");
                return plan;
            }
            plan.outputs.push({ device: dev, type: 0, channel: 0 });
            plan.message = qsTr("Main output through: %1").arg(dev.displayName);
        } else if (presetType === "splitter") {
            // Mixxx's head split mode: left = CUE (mono), right = Master (mono)
            let dev = k.wired || k.speaker || k.other;
            if (!dev) {
                plan.error = true;
                plan.message = qsTr("The headphone output of the tablet was not found.");
                return plan;
            }
            plan.outputs.push({ device: dev, type: 1, channel: 0 });
            plan.headSplit = 1;
            plan.message = qsTr("Left channel = CUE (pre-listening), right channel = Main, through: %1").arg(dev.displayName);
        } else if (presetType === "controller") {
            if (!k.usb) {
                plan.error = true;
                plan.message = qsTr("The USB sound card of the controller is not detected. Connect it, wait a few seconds and open the settings again.");
                return plan;
            }
            plan.outputs.push({ device: k.usb, type: 0, channel: 0 });
            plan.sampleRate = 44100;
            if (k.usb.channelCount >= 4) {
                plan.outputs.push({ device: k.usb, type: 1, channel: 2 });
                plan.message = qsTr("Main → channels 1-2 (RCA) and CUE → channels 3-4 (headphones) of %1").arg(k.usb.displayName);
            } else {
                plan.message = qsTr("Android only exposes %1 channels of %2: the main output will play through the controller, but its headphones will not receive CUE. Use the splitter mode for pre-listening.").arg(k.usb.channelCount).arg(k.usb.displayName);
            }
        } else if (presetType === "hybrid") {
            let mainDev = k.speaker || k.wired || k.bluetooth || k.other;
            if (!k.usb || k.usb.channelCount < 4) {
                plan.error = true;
                plan.message = k.usb
                    ? qsTr("Android only exposes %1 channels of %2, so its headphones (channels 3-4) are not available.").arg(k.usb.channelCount).arg(k.usb.displayName)
                    : qsTr("The USB sound card of the controller is not detected.");
                return plan;
            }
            if (!mainDev) {
                plan.error = true;
                plan.message = qsTr("The speaker of the tablet was not found.");
                return plan;
            }
            plan.outputs.push({ device: mainDev, type: 0, channel: 0 });
            plan.outputs.push({ device: k.usb, type: 1, channel: 2 });
            // Two sound cards with independent clocks need drift compensation
            plan.syncBuffers = 2;
            plan.message = qsTr("Main output through %1 and CUE through the headphones of %2. Using two sound cards may cause slight clicks on the CUE.").arg(mainDev.displayName).arg(k.usb.displayName);
        }
        return plan;
    }

    function applyPreset(presetType) {
        let plan = presetPlan(presetType);
        root.activePreset = presetType;
        root.presetChosen = true;
        root.presetMessage = plan.message;
        root.presetError = plan.error;
        // Only the form is updated here; the engine changes on save
        mainMixEnabled.selected = "on";
        mainOutputMode.selected = "stereo";
        if (plan.sampleRate > 0) {
            let rate = qsTr("%1 Hz").arg(plan.sampleRate);
            if (sampleRate.options.indexOf(rate) !== -1) {
                sampleRate.selected = rate;
            }
        }
        if (plan.syncBuffers >= 0) {
            router.multiSoundcard.selected = router.multiSoundcard.options[plan.syncBuffers];
        }
        root.hasChanges = true;
    }

    function load() {
        const manager = Mixxx.SoundManager;
        // The engine may have rerouted the outputs (DJ controller plugged in)
        manager.reload();
        root.loading = true;
        root.presetChosen = false;
        root.presetMessage = "";
        root.presetError = false;
        mainMixEnabled.selected = mainMixEnabled.options[mainEnabled.value ? 0 : 1];
        mainOutputMode.selected = mainOutputMode.options[monoMix.value ? 0 : 1];
        soundClock.selected = soundClock.options[manager.getForceNetworkClock() ? 1 : 0];
        sampleRate.update(manager.getAPI());
        sampleRate.selected = qsTr("%1 Hz").arg(manager.getSampleRate());
        audioBuffer.currentIndex = manager.getAudioBufferSizeIndex() - 1;
        microphoneMonitorMode.enabled = manager.hasMicInputs();
        microphoneMonitorMode.currentIndex = micMonitorMode.value;
        soundApi.options = manager.getHostAPIList();
        let curApi = manager.getAPI();
        if ((!curApi || curApi === "ALSA") && soundApi.options.indexOf("Android Oboe") !== -1) {
            curApi = "Android Oboe";
            manager.setAPI(curApi);
        }
        soundApi.selected = curApi;
        keylock.update();
        keylock.selected = keylock.options[manager.getKeylockEngine()];
        root.updateOutputChoices();
        usbDirectMode.selected = usbDirectMode.options[Math.max(0, Math.min(2, Mixxx.MobileAudio.getAndroidUsbDirectMode()))];

        // Detect current preset by analyzing real SoundManager output connections
        let detected = "custom";
        try {
            let devices = manager.availableOutputDevices(soundApi.selected);
            let mainDevs = [];
            let headDev = null;
            let headChannel = 0;
            let otherOutputs = false;

            for (let d of devices) {
                let conns = d.connections(manager);
                if (!conns) continue;
                for (let c of conns) {
                    if (c.type === 0) { // Main
                        mainDevs.push(d);
                    } else if (c.type === 1) { // Headphones (PFL / Preescucha)
                        headDev = d;
                        headChannel = c.channelGroup;
                    } else {
                        otherOutputs = true;
                    }
                }
            }

            let mainDev = mainDevs.length === 1 ? mainDevs[0] : null;
            if (otherOutputs || mainDevs.length > 1) {
                detected = "custom";
            } else if (!mainDev && headDev && headSplit.value > 0) {
                detected = "splitter";
            } else if (mainDev && !headDev) {
                detected = isUsbDevice(mainDev) ? "controller" : "single";
            } else if (mainDev && headDev && isUsbDevice(headDev) && headChannel >= 2) {
                detected = mainDev === headDev ? "controller" : "hybrid";
            } else if (!mainDev && !headDev) {
                detected = "";
            }
        } catch (e) {
            console.error("Error detecting active audio preset:", e);
        }
        root.activePreset = detected;

        // Router
        router.multiSoundcard.selected = router.multiSoundcard.options[manager.getSyncBuffers()];
        router.update(manager.getAPI());

        // Delays
        mainDelayLabel.enabled = mainEnabled.value;
        mainDelaySlider.enabled = mainEnabled.value;
        mainDelaySlider.value = mainDelay.value;
        boothDelayLabel.enabled = boothEnabled.value;
        boothDelaySlider.enabled = boothEnabled.value;
        boothDelaySlider.value = boothDelay.value;
        headphoneDelayLabel.enabled = headEnabled.value;
        headphoneDelaySlider.enabled = headEnabled.value;
        headphoneDelaySlider.value = headDelay.value;

        root.hasChanges = Qt.binding(function () {
            return router.hasChanges;
        });
        root.loading = false;
    }

    function save() {
        const manager = Mixxx.SoundManager;
        mainEnabled.value = mainMixEnabled.selected === "on" ? 1 : 0;
        monoMix.value = !mainOutputMode.options.indexOf(mainOutputMode.selected);
        manager.setForceNetworkClock(soundClock.options[1] == soundClock.selected);
        manager.setSampleRate(parseInt(sampleRate.selected));
        manager.setAudioBufferSizeIndex(audioBuffer.currentIndex + 1);
        micMonitorMode.value = microphoneMonitorMode.currentIndex;
        manager.setAPI(soundApi.selected);
        manager.setKeylockEngine(keylock.options.indexOf(keylock.selected));
        Mixxx.MobileAudio.setAndroidUsbDirectMode(Math.max(0, usbDirectMode.options.indexOf(usbDirectMode.selected)));

        // Router
        manager.setSyncBuffers(router.multiSoundcard.options.indexOf(router.multiSoundcard.selected));

        let connectionsHandler = (connections, device) => {
            for (let channel of Object.keys(connections)) {
                let connection = connections[channel];
                let type;
                let index = 0;
                let isOutput = true;
                if (connection.source.entity.name == "Mixer") {
                    switch (connection.source.address) {
                    case "Main":
                        type = 0;
                        break;
                    case "PFL":
                        type = 1;
                        break;
                    case "Booth":
                        type = 2;
                        break;
                    case "Left Bus":
                    case "Center Bus":
                    case "Right Bus":
                        index = connection.source.address.startsWith("Left") ? 0 : connection.source.address.startsWith("Right") ? 2 : 1;
                        type = 3;
                        break;
                    default:
                        console.error(`unsupported address: ${connection.source.address}`);
                        continue;
                    }
                } else if (connection.sink.entity.name == "Mixer") {
                    isOutput = false;
                    type = connection.sink.address == "Auxiliary" ? 7 : 6;
                    index = connection.sink.instance;
                } else if (connection.source.entity.name.startsWith("Deck ") && connection.source.address == "Output") {
                    type = 4;
                    index = parseInt(connection.source.entity.name.split(' ')[1]) - 1;
                } else if (connection.sink.entity.name.startsWith("Deck ")) {
                    isOutput = false;
                    type = connection.source.address == "Output" ? 4 : 5;
                    index = parseInt(connection.sink.entity.name.split(' ')[1]) - 1;
                } else if (connection.sink.entity.name == "Microphone") {
                    isOutput = false;
                    type = 6;
                    index = connection.sink.instance;
                } else if (connection.sink.entity.name == "Auxiliary") {
                    isOutput = false;
                    type = 7;
                    index = connection.sink.instance;
                } else if (connection.sink.entity.name == "RecordBroadcast") {
                    isOutput = false;
                    type = 8;
                    index = connection.sink.instance;
                } else {
                    console.error(`unsupported entity: ${connection.source.entity.name} ${connection.sink.entity.name}`);
                    continue;
                }
                console.log(isOutput ? "addOutput" : "addInput", device, type, channel * 2, index);
                if (isOutput) {
                    manager.addOutput(device, type, channel * 2, index);
                } else {
                    manager.addInput(device, type, channel * 2, index);
                }
            }
        };

        let rebuildFromRouter = () => {
            for (let device of Object.keys(router.outputs)) {
                for (let address of Object.keys(router.outputs[device].gateways)) {
                    let gateway = router.outputs[device].gateways[address];
                    let connections = gateway.node && gateway.node.assignedEdges ? gateway.node.assignedEdges() : {};
                    connectionsHandler(connections, gateway.device);
                }
            }
        };

        // Outputs are only rebuilt when the user picked a preset or edited the
        // matrix; any other change (buffer size, sample rate...) keeps the
        // configured routing untouched.
        const routerEdited = root.showAdvancedRouter && router.hasChanges;
        if (routerEdited) {
            manager.clearOutputs();
            rebuildFromRouter();
            // Respect the manual routing even when a controller is plugged in
            Mixxx.MobileAudio.setAutoRouteController(false);
        } else if (root.presetChosen) {
            // Only the controller preset follows the controller automatically
            Mixxx.MobileAudio.setAutoRouteController(root.activePreset === "controller");
            let plan = presetPlan(root.activePreset);
            if (!plan.error) {
                manager.clearOutputs();
                for (let output of plan.outputs) {
                    manager.addOutput(output.device, output.type, output.channel, output.index || 0);
                }
                headSplit.value = plan.headSplit;
                monoMix.value = 0;
                // 1.33.55: outputs on two sound cards follow one clock
                if (plan.syncBuffers >= 0) {
                    manager.setSyncBuffers(plan.syncBuffers);
                }
            }
        }

        if (routerEdited) {
            manager.clearInputs();
            for (let device of Object.keys(router.inputs)) {
                for (let address of Object.keys(router.inputs[device].gateways)) {
                    let gateway = router.inputs[device].gateways[address];
                    let connections = gateway.node && gateway.node.assignedEdges ? gateway.node.assignedEdges() : {};
                    connectionsHandler(connections, gateway.device);
                }
            }
        }

        mainDelay.value = mainDelaySlider.value;
        boothDelay.value = boothDelaySlider.value;
        headDelay.value = headphoneDelaySlider.value;

        root.committing = true;
        manager.commit();
    }

    label: qsTr("Audio & Outputs")
    tabs: [qsTr("Setup & Outputs"), qsTr("Delays")]

    Component.onCompleted: {
        load();
    }

    Mixxx.ControlProxy {
        id: mainEnabled
        group: "[Master]"
        key: "enabled"
    }
    Mixxx.ControlProxy {
        id: headEnabled
        group: "[Master]"
        key: "headEnabled"
    }
    Mixxx.ControlProxy {
        id: boothEnabled
        group: "[Master]"
        key: "booth_enabled"
    }
    Mixxx.ControlProxy {
        id: mainDelay
        group: "[Master]"
        key: "delay"
    }
    Mixxx.ControlProxy {
        id: headDelay
        group: "[Master]"
        key: "headDelay"
    }
    Mixxx.ControlProxy {
        id: boothDelay
        group: "[Master]"
        key: "boothDelay"
    }
    Mixxx.ControlProxy {
        id: headSplit
        group: "[Master]"
        key: "headSplit"
    }
    Mixxx.ControlProxy {
        id: monoMix
        group: "[Master]"
        key: "mono_mixdown"
    }
    Mixxx.ControlProxy {
        id: micMonitorMode
        group: "[Master]"
        key: "talkover_mix"
    }

    ScrollView {

        // As wide as the screen: the content wraps instead of

        // running off the right edge on a narrow phone

        contentWidth: availableWidth

        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        id: scrollView
        anchors.bottom: soundAction.top
        anchors.bottomMargin: 8
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        clip: true

        ColumnLayout {
            spacing: 16
            width: scrollView.availableWidth

            // ================= PESTAÑA 1: CONFIGURACIÓN & SALIDAS =================
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 16
                visible: root.selectedIndex === 0

                // [AI-generated text, Claude (Anthropic) — start]
                // Cutlab 1.33.20: SALIDAS of the prototype on top; the profiles
                // and the rest of the app below (decision of Lui, 3/12)
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 14
                    Layout.rightMargin: 14
                    spacing: 12
                    Text {
                        Layout.fillWidth: true
                        Layout.topMargin: 8
                        text: qsTr("SALIDAS")
                        color: "#7c7f98"
                        font.pixelSize: 9
                        font.weight: Font.ExtraBold
                        font.letterSpacing: 0.8
                        Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                    }
                    FormRow {
                        Layout.fillWidth: true
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: 2
                            Text { Layout.fillWidth: true; text: qsTr("Salida principal"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight }
                            Text { visible: text.length > 0; Layout.fillWidth: true; text: qsTr("Lo que va a los parlantes"); color: "#7c7f98"; font.pixelSize: 10; elide: Text.ElideRight }
                        }
                        Skin.ComboBox {
                            Layout.preferredWidth: 260
                            textRole: "label"
                            model: [{"label": qsTr("Ninguna")}].concat(root.outputChoices)
                            currentIndex: root.indexOfMain()
                            // A new list resets the index of a ComboBox: bind it again
                            onModelChanged: currentIndex = Qt.binding(() => root.indexOfMain())
                            onActivated: index => {
                                root.customMain = index > 0 ? root.outputChoices[index - 1] : null;
                                currentIndex = Qt.binding(() => root.indexOfMain());
                                root.activePreset = "custom";
                                root.presetChosen = true;
                                root.presetMessage = "";
                                root.presetError = false;
                                root.hasChanges = true;
                            }
                        }
                    }
                    FormRow {
                        Layout.fillWidth: true
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: 2
                            Text { Layout.fillWidth: true; text: qsTr("Auriculares"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight }
                            Text { visible: text.length > 0; Layout.fillWidth: true; text: qsTr("Para preescuchar"); color: "#7c7f98"; font.pixelSize: 10; elide: Text.ElideRight }
                        }
                        Skin.ComboBox {
                            Layout.preferredWidth: 260
                            textRole: "label"
                            model: [{"label": qsTr("Ninguna")}].concat(root.outputChoices)
                            currentIndex: root.indexOfHead()
                            onModelChanged: currentIndex = Qt.binding(() => root.indexOfHead())
                            onActivated: index => {
                                root.customHead = index > 0 ? root.outputChoices[index - 1] : null;
                                currentIndex = Qt.binding(() => root.indexOfHead());
                                root.activePreset = "custom";
                                root.presetChosen = true;
                                root.presetMessage = "";
                                root.presetError = false;
                                root.hasChanges = true;
                            }
                        }
                    }
                    Text {
                        Layout.fillWidth: true
                        Layout.topMargin: 8
                        text: qsTr("DECKS SEPARADOS")
                        color: "#7c7f98"
                        font.pixelSize: 9
                        font.weight: Font.ExtraBold
                        font.letterSpacing: 0.8
                        Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                    }
                    FormRow {
                        Layout.fillWidth: true
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: 2
                            Text { Layout.fillWidth: true; text: qsTr("Deck 1"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight }
                            Text { visible: text.length > 0; Layout.fillWidth: true; text: qsTr("Sale solo, sin pasar por el mixer"); color: "#7c7f98"; font.pixelSize: 10; elide: Text.ElideRight }
                        }
                        Skin.ComboBox {
                            Layout.preferredWidth: 260
                            textRole: "label"
                            model: [{"label": qsTr("Ninguno")}].concat(root.outputChoices)
                            currentIndex: root.indexOfDeck(root.customDeck1)
                            onModelChanged: currentIndex = Qt.binding(() => root.indexOfDeck(root.customDeck1))
                            onActivated: index => {
                                root.customDeck1 = index > 0 ? root.outputChoices[index - 1] : null;
                                currentIndex = Qt.binding(() => root.indexOfDeck(root.customDeck1));
                                root.activePreset = "custom";
                                root.presetChosen = true;
                                root.presetMessage = "";
                                root.presetError = false;
                                root.hasChanges = true;
                            }
                        }
                    }
                    FormRow {
                        Layout.fillWidth: true
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: 2
                            Text { Layout.fillWidth: true; text: qsTr("Deck 2"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight }
                            Text { visible: text.length > 0; Layout.fillWidth: true; text: qsTr("Sale solo, sin pasar por el mixer"); color: "#7c7f98"; font.pixelSize: 10; elide: Text.ElideRight }
                        }
                        Skin.ComboBox {
                            Layout.preferredWidth: 260
                            textRole: "label"
                            model: [{"label": qsTr("Ninguno")}].concat(root.outputChoices)
                            currentIndex: root.indexOfDeck(root.customDeck2)
                            onModelChanged: currentIndex = Qt.binding(() => root.indexOfDeck(root.customDeck2))
                            onActivated: index => {
                                root.customDeck2 = index > 0 ? root.outputChoices[index - 1] : null;
                                currentIndex = Qt.binding(() => root.indexOfDeck(root.customDeck2));
                                root.activePreset = "custom";
                                root.presetChosen = true;
                                root.presetMessage = "";
                                root.presetError = false;
                                root.hasChanges = true;
                            }
                        }
                    }
                    FormRow {
                        Layout.fillWidth: true
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: 2
                            Text { Layout.fillWidth: true; text: qsTr("Latencia"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight }
                            Text { visible: text.length > 0; Layout.fillWidth: true; text: qsTr("Más baja responde antes; si se corta, subila"); color: "#7c7f98"; font.pixelSize: 10; elide: Text.ElideRight }
                        }
                        Cutlab.ProtoSeg {
                            readonly property var picks: [2, 3, 4, 5]
                            labels: picks.map(i => (audioBuffer.model && audioBuffer.model[i]) ? Math.round(parseFloat(audioBuffer.model[i])) + " ms" : "")
                            current: picks.indexOf(audioBuffer.currentIndex)
                            onPicked: index => audioBuffer.currentIndex = picks[index]
                        }
                    }
                    FormRow {
                        Layout.fillWidth: true
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: 2
                            Text { Layout.fillWidth: true; text: qsTr("Frecuencia"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight }
                        }
                        Cutlab.ProtoSeg {
                            labels: sampleRate.options.map(o => String(parseInt(o) / 1000).replace(".", ",") + " kHz")
                            current: sampleRate.options.indexOf(sampleRate.selected)
                            onPicked: index => sampleRate.selected = sampleRate.options[index]
                        }
                    }
                }
                // [AI-generated text, Claude (Anthropic) — end]

                // CARD 1: PERFILES DE SALIDA RÁPIDOS (1-TOUCH PRESETS)
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: presetsCol.implicitHeight + 28
                    color: "transparent" // 1.33.13: one panel, no cards (prototype)
                    radius: Cutlab.Style.radiusPanel
                    border.color: Cutlab.Style.buttonBorder
                    border.width: 0

                    ColumnLayout {
                        id: presetsCol
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 12

                        FormRow {
                            Layout.fillWidth: true
                            spacing: 8

                            Text {
                                font.capitalization: Font.AllUppercase
                                font.letterSpacing: 0.8
                                elide: Text.ElideRight
                                Layout.minimumWidth: 0
                                text: qsTr("Quick audio output profiles")
                                font.pixelSize: 9
                                font.weight: Font.ExtraBold
                                color: "#7c7f98"
                                // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                                Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                elide: Text.ElideRight
                                Layout.minimumWidth: 0
                                text: qsTr("Tap to configure automatically")
                                font.pixelSize: 10
                                color: "#7c7f98"
                            }
                        }

                        // 4 Interactive Preset Cards (2x2 Grid)
                        GridLayout {
                            Layout.fillWidth: true
                            columns: root.width > 600 ? 2 : 1
                            columnSpacing: 10
                            rowSpacing: 10

                            // Preset 1: Móvil / Bluetooth (Salida simple)
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.max(96, presetCol1.implicitHeight + 20)
                                Layout.fillHeight: true
                                radius: 12
                                color: root.activePreset === "single" ? Cutlab.Style.activeFill : (p1Mouse.containsMouse ? Cutlab.Style.divider : Cutlab.Style.raised)
                                border.color: root.activePreset === "single" ? Cutlab.Style.activeBorder : Cutlab.Style.buttonBorder
                                border.width: root.activePreset === "single" ? 2 : 1

                                ColumnLayout {
                                    id: presetCol1
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 4

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8
                                        Text {
                                            Layout.minimumWidth: 0
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            text: qsTr("Phone / Bluetooth")
                                            font.pixelSize: Cutlab.Style.textSmall
                                            font.weight: Cutlab.Style.weightStrong
                                            color: root.activePreset === "single" ? Cutlab.Style.white : Cutlab.Style.text
                                        }
                                        Rectangle {
                                            visible: root.activePreset === "single"
                                            Layout.preferredWidth: 76
                                            Layout.preferredHeight: 22
                                            radius: 11
                                            color: Cutlab.Style.activeFill
                                            border.width: 1
                                            border.color: Cutlab.Style.activeBorder

                                            Text {
                                                anchors.centerIn: parent
                                                width: parent.width - 8
                                                horizontalAlignment: Text.AlignHCenter
                                                elide: Text.ElideRight
                                                text: qsTr("✓ ACTIVE")
                                                font.pixelSize: 12
                                                font.weight: Font.DemiBold
                                                color: "#f1f1f6"
                                            }
                                        }
                                    }
                                    Text {
                                        Layout.minimumWidth: 0
                                        text: qsTr("Single stereo output. All sound goes to the tablet speakers or Bluetooth headphones.")
                                        font.pixelSize: 10
                                        color: "#7c7f98"
                                        wrapMode: Text.WordWrap
                                        Layout.fillWidth: true
                                    }
                                    // [AI-generated text, Claude (Anthropic) — start]
                                    // Cutlab 1.31: Bluetooth plays 150-250 ms late
                                    Text {
                                        Layout.minimumWidth: 0
                                        Layout.fillWidth: true
                                        visible: !!root.outputDeviceKinds().bluetooth
                                        text: qsTr("Bluetooth conectado: el sonido llega 150-250 ms tarde, así que la rueda y los pads se sienten despegados. Para scratchear o pinchar en vivo usá la salida de la controladora o auriculares con cable.")
                                        font.pixelSize: Cutlab.Style.textLabel
                                        color: Cutlab.Style.warning
                                        wrapMode: Text.WordWrap
                                    }
                                    // [AI-generated text, Claude (Anthropic) — end]
                                }

                                MouseArea {
                                    id: p1Mouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.applyPreset("single")
                                }
                            }

                            // Preset 2: Cable Splitter DJ
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.max(96, presetCol2.implicitHeight + 20)
                                Layout.fillHeight: true
                                radius: 12
                                color: root.activePreset === "splitter" ? Cutlab.Style.activeFill : (p2Mouse.containsMouse ? Cutlab.Style.divider : Cutlab.Style.raised)
                                border.color: root.activePreset === "splitter" ? Cutlab.Style.activeBorder : Cutlab.Style.buttonBorder
                                border.width: root.activePreset === "splitter" ? 2 : 1

                                ColumnLayout {
                                    id: presetCol2
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 4

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8
                                        Text {
                                            Layout.minimumWidth: 0
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            text: qsTr("DJ splitter cable")
                                            font.pixelSize: Cutlab.Style.textSmall
                                            font.weight: Cutlab.Style.weightStrong
                                            color: root.activePreset === "splitter" ? Cutlab.Style.white : Cutlab.Style.text
                                        }
                                        Rectangle {
                                            visible: root.activePreset === "splitter"
                                            Layout.preferredWidth: 76
                                            Layout.preferredHeight: 22
                                            radius: 11
                                            color: Cutlab.Style.activeFill
                                            border.width: 1
                                            border.color: Cutlab.Style.activeBorder

                                            Text {
                                                anchors.centerIn: parent
                                                width: parent.width - 8
                                                horizontalAlignment: Text.AlignHCenter
                                                elide: Text.ElideRight
                                                text: qsTr("✓ ACTIVE")
                                                font.pixelSize: 12
                                                font.weight: Font.DemiBold
                                                color: "#f1f1f6"
                                            }
                                        }
                                    }
                                    Text {
                                        Layout.minimumWidth: 0
                                        text: qsTr("Splitter cable on the jack: left channel = CUE (your headphones) and right channel = Main (speaker), both in mono.")
                                        font.pixelSize: 10
                                        color: "#7c7f98"
                                        wrapMode: Text.WordWrap
                                        Layout.fillWidth: true
                                    }
                                }

                                MouseArea {
                                    id: p2Mouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.applyPreset("splitter")
                                }
                            }

                            // Preset 3: Controladora DJ / 4 Canales
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.max(96, presetCol3.implicitHeight + 20)
                                Layout.fillHeight: true
                                radius: 12
                                color: root.activePreset === "controller" ? Cutlab.Style.activeFill : (p3Mouse.containsMouse ? Cutlab.Style.divider : Cutlab.Style.raised)
                                border.color: root.activePreset === "controller" ? Cutlab.Style.activeBorder : Cutlab.Style.buttonBorder
                                border.width: root.activePreset === "controller" ? 2 : 1

                                ColumnLayout {
                                    id: presetCol3
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 4

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8
                                        Text {
                                            Layout.minimumWidth: 0
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            text: qsTr("DJ controller (RCA + headphones)")
                                            font.pixelSize: Cutlab.Style.textSmall
                                            font.weight: Cutlab.Style.weightStrong
                                            color: root.activePreset === "controller" ? Cutlab.Style.white : Cutlab.Style.text
                                        }
                                        Rectangle {
                                            visible: root.activePreset === "controller"
                                            Layout.preferredWidth: 76
                                            Layout.preferredHeight: 22
                                            radius: 11
                                            color: Cutlab.Style.activeFill
                                            border.width: 1
                                            border.color: Cutlab.Style.activeBorder

                                            Text {
                                                anchors.centerIn: parent
                                                width: parent.width - 8
                                                horizontalAlignment: Text.AlignHCenter
                                                elide: Text.ElideRight
                                                text: qsTr("✓ ACTIVE")
                                                font.pixelSize: 12
                                                font.weight: Font.DemiBold
                                                color: "#f1f1f6"
                                            }
                                        }
                                    }
                                    Text {
                                        Layout.minimumWidth: 0
                                        text: qsTr("Pro audio: channels 1-2 to the main RCA output (speakers) and channels 3-4 to the headphone jack of the controller.")
                                        font.pixelSize: Cutlab.Style.textLabel
                                        color: Cutlab.Style.ok
                                        wrapMode: Text.WordWrap
                                        Layout.fillWidth: true
                                    }
                                }

                                MouseArea {
                                    id: p3Mouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.applyPreset("controller")
                                }
                            }

                            // Preset 4: Híbrido (Tablet Master + Auriculares Mesa)
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.max(96, presetCol4.implicitHeight + 20)
                                Layout.fillHeight: true
                                radius: 12
                                color: root.activePreset === "hybrid" ? Cutlab.Style.activeFill : (p4Mouse.containsMouse ? Cutlab.Style.divider : Cutlab.Style.raised)
                                border.color: root.activePreset === "hybrid" ? Cutlab.Style.activeBorder : Cutlab.Style.buttonBorder
                                border.width: root.activePreset === "hybrid" ? 2 : 1

                                ColumnLayout {
                                    id: presetCol4
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 4

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8
                                        Text {
                                            Layout.minimumWidth: 0
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            text: qsTr("Tablet + controller headphones (hybrid)")
                                            font.pixelSize: Cutlab.Style.textSmall
                                            font.weight: Cutlab.Style.weightStrong
                                            color: root.activePreset === "hybrid" ? Cutlab.Style.white : Cutlab.Style.text
                                        }
                                        Rectangle {
                                            visible: root.activePreset === "hybrid"
                                            Layout.preferredWidth: 76
                                            Layout.preferredHeight: 22
                                            radius: 11
                                            color: Cutlab.Style.activeFill
                                            border.width: 1
                                            border.color: Cutlab.Style.activeBorder

                                            Text {
                                                anchors.centerIn: parent
                                                width: parent.width - 8
                                                horizontalAlignment: Text.AlignHCenter
                                                elide: Text.ElideRight
                                                text: qsTr("✓ ACTIVE")
                                                font.pixelSize: 12
                                                font.weight: Font.DemiBold
                                                color: "#f1f1f6"
                                            }
                                        }
                                    }
                                    Text {
                                        Layout.minimumWidth: 0
                                        text: qsTr("Main output through the tablet speakers and CUE pre-listening through the headphones (channels 3-4) of the controller.")
                                        font.pixelSize: Cutlab.Style.textLabel
                                        color: Cutlab.Style.accentText
                                        wrapMode: Text.WordWrap
                                        Layout.fillWidth: true
                                    }
                                }

                                MouseArea {
                                    id: p4Mouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.applyPreset("hybrid")
                                }
                            }
                        }

                        // Result of the selected preset (target devices or problem)
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: presetMessageText.implicitHeight + 16
                            radius: Cutlab.Style.radiusPanel
                            visible: root.presetMessage.length > 0
                            color: root.presetError ? Cutlab.Style.divider : Cutlab.Style.panel
                            border.color: root.presetError ? Cutlab.Style.danger : Cutlab.Style.ok
                            border.width: 1

                            Text {
                                id: presetMessageText
                                anchors.fill: parent
                                anchors.margins: 8
                                text: (root.presetError ? "" : (root.presetChosen ? "" : "")) + root.presetMessage
                                      + (root.presetChosen && !root.presetError ? qsTr(" — press Save to apply it.") : "")
                                wrapMode: Text.WordWrap
                                font.pixelSize: Cutlab.Style.textLabel
                                color: root.presetError ? Cutlab.Style.danger : Cutlab.Style.ok
                            }
                        }

                        // Banner informativo cuando el ruteo es Personalizado (Matriz)
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 38
                            radius: Cutlab.Style.radiusControl
                            visible: root.activePreset === "custom"
                            color: Cutlab.Style.raised
                            border.color: Cutlab.Style.accentDark
                            border.width: 1

                            FormRow {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 8

                                Text { text: ""; font.pixelSize: Cutlab.Style.textBody; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                                Text {
                                    elide: Text.ElideRight
                                    Layout.minimumWidth: 0
                                    text: qsTr("Custom routing active (virtual cables in the matrix)")
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                    color: "#f1f1f6"
                                }
                                Item { Layout.fillWidth: true }
                                Text {
                                    elide: Text.ElideRight
                                    Layout.minimumWidth: 0
                                    text: qsTr("Manual configuration in use")
                                    font.pixelSize: 10
                                    color: "#7c7f98"
                                }
                            }
                        }

                        // Card explicativa de conexiones de audio físicas
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: audioExplCol.implicitHeight + 16
                            radius: Cutlab.Style.radiusPanel
                            color: Cutlab.Style.panel
                            border.color: Cutlab.Style.buttonBorder
                            border.width: 1

                            ColumnLayout {
                                id: audioExplCol
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 4

                                Text {
                                    elide: Text.ElideRight
                                    Layout.minimumWidth: 0
                                    text: qsTr("How do I connect my speakers and headphones?")
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                    color: "#f1f1f6"
                                }

                                Text {
                                    Layout.minimumWidth: 0
                                    text: qsTr("• <b>Main output (1-2)</b>: sound for the audience. Connect your speakers to the rear RCA outputs of your controller.<br>• <b>CUE pre-listening (3-4)</b>: private sound. Connect your headphones to the headphone jack of the controller.<br>• <b>Hybrid mode</b>: no external speakers? Choose <i>'Tablet + controller headphones'</i> so the music plays through the tablet and the pre-listening through your headphones.<br>• <b>Important</b>: after choosing your profile, press the blue <b>'Apply and save outputs'</b> button at the bottom.")
                                    font.pixelSize: 10
                                    color: "#7c7f98"
                                    wrapMode: Text.WordWrap
                                    Layout.fillWidth: true
                                }
                            }
                        }
                    }
                }

                // CARD 2: MOTOR DE AUDIO & LATENCIA
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: engineSettingsCol.implicitHeight + 28
                    color: "transparent" // 1.33.13: one panel, no cards (prototype)
                    radius: Cutlab.Style.radiusPanel
                    border.color: Cutlab.Style.divider
                    border.width: 0

                    ColumnLayout {
                        id: engineSettingsCol
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 12

                        Text {
                            font.capitalization: Font.AllUppercase
                            font.letterSpacing: 0.8
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            text: qsTr("Audio engine, latency & quality")
                            font.pixelSize: 9
                            font.weight: Font.ExtraBold
                            color: "#7c7f98"
                            // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                            Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                        }

                        // Grid with settings
                        GridLayout {
                            Layout.fillWidth: true
                            columns: root.width > 750 ? 2 : 1
                            columnSpacing: 24
                            rowSpacing: 12

                            // Sound API
                            FormRow {
                                Layout.fillWidth: true
                                Text {
                                    elide: Text.ElideRight
                                    Layout.minimumWidth: 0
                                    Layout.fillWidth: true
                                    color: Theme.white
                                    font.pixelSize: Cutlab.Style.textSmall
                                    text: qsTr("Audio API")
                                }
                                RatioChoice {
                                    id: soundApi
                                    maxWidth: 240
                                    options: []
                                    onSelectedChanged: {
                                        root.hasChanges = true;
                                        router.update(soundApi.selected);
                                        sampleRate.update(soundApi.selected);
                                    }
                                }
                            }

                            // Sample Rate (1.33.20: shown on top as in the prototype) (AI-generated, Claude)
                            FormRow {
                                visible: false
                                Layout.fillWidth: true
                                Text {
                                    elide: Text.ElideRight
                                    Layout.minimumWidth: 0
                                    Layout.fillWidth: true
                                    color: Theme.white
                                    font.pixelSize: Cutlab.Style.textSmall
                                    text: qsTr("Sample rate")
                                }
                                RatioChoice {
                                    id: sampleRate
                                    function update(api) {
                                        let data = [];
                                        for (let sr of Mixxx.SoundManager.getSampleRates(api)) {
                                            data.push(qsTr("%1 Hz").arg(sr));
                                        }
                                        sampleRate.options = data;
                                    }
                                    maxWidth: 240
                                    options: []
                                    onSelectedChanged: {
                                        root.hasChanges = true;
                                    }
                                }
                                Connections {
                                    target: sampleRate
                                    function onSelectedChanged() {
                                        let sampleRateValue = parseInt(sampleRate.selected);
                                        audioBuffer.update(sampleRateValue);
                                    }
                                }
                            }

                            // Audio Buffer (Latency) (1.33.20: shown on top as in the prototype) (AI-generated, Claude)
                            ColumnLayout {
                                visible: false
                                Layout.fillWidth: true
                                spacing: 4

                                FormRow {
                                    Layout.fillWidth: true
                                    Text {
                                        elide: Text.ElideRight
                                        Layout.minimumWidth: 0
                                        Layout.fillWidth: true
                                        color: Theme.white
                                        font.pixelSize: Cutlab.Style.textSmall
                                        text: qsTr("Latency / audio buffer")
                                    }
                                    Skin.ComboBox {
                                        id: audioBuffer

                                        // Cutlab 1.32.2: a width of its own (it had none and
                                        // was almost 0: the list showed only the tick)
                                        Layout.preferredWidth: 150
                                        Layout.minimumWidth: 120
                                        function update(sr) {
                                            let data = [];
                                            let framesPerBuffer = 1;
                                            for (; framesPerBuffer / sr * 1000 < 1.0; framesPerBuffer *= 2) {}
                                            for (let i = 0; i < 7; i++) {
                                                const latency = framesPerBuffer / sr * 1000;
                                                data.push(qsTr("%1 ms").arg(latency.toFixed(1)));
                                                framesPerBuffer *= 2;
                                            }
                                            let cur = audioBuffer.currentIndex;
                                            audioBuffer.model = data;
                                            audioBuffer.currentIndex = cur;
                                        }
                                        clip: true
                                        font.pixelSize: Cutlab.Style.textLabel
                                        spacing: 2
                                        onCurrentIndexChanged: {
                                            root.hasChanges = true;
                                        }
                                    }
                                }

                                // Latency explanation text
                                Text {
                                    elide: Text.ElideRight
                                    Layout.minimumWidth: 0
                                    text: {
                                        const idx = audioBuffer.currentIndex;
                                        if (idx <= 1) return qsTr("Ultra-low latency: instant response for scratching and fast mixing.");
                                        if (idx <= 3) return qsTr("Balanced latency: recommended for most Android phones (stable, no dropouts).");
                                        return qsTr("Safe mode: maximum stability if you hear crackles or the phone is slow.");
                                    }
                                    font.pixelSize: Cutlab.Style.textLabel
                                    color: audioBuffer.currentIndex <= 1 ? Cutlab.Style.textSecondary : (audioBuffer.currentIndex <= 3 ? Cutlab.Style.ok : Cutlab.Style.warning)
                                }
                            }

                            // Main Output Mode (Mono / Stereo)
                            FormRow {
                                Layout.fillWidth: true
                                Text {
                                    elide: Text.ElideRight
                                    Layout.minimumWidth: 0
                                    Layout.fillWidth: true
                                    color: Theme.white
                                    font.pixelSize: Cutlab.Style.textSmall
                                    text: qsTr("Main mix mode")
                                }
                                RatioChoice {
                                    id: mainOutputMode
                                    maxWidth: 200
                                    options: ["mono", "stereo"]
                                    selected: options[monoMix.value ? 0 : 1]
                                    onSelectedChanged: {
                                        root.hasChanges = true;
                                    }
                                }
                            }

                            // Keylock engine
                            FormRow {
                                Layout.fillWidth: true
                                Text {
                                    elide: Text.ElideRight
                                    Layout.minimumWidth: 0
                                    Layout.fillWidth: true
                                    color: Theme.white
                                    font.pixelSize: Cutlab.Style.textSmall
                                    text: qsTr("Keylock quality")
                                }
                                RatioChoice {
                                    id: keylock
                                    function update() {
                                        let opts = [];
                                        let tips = [];
                                        for (let eng of Mixxx.SoundManager.getKeylockEngines()) {
                                            switch (eng) {
                                            case 0:
                                                opts.push(qsTr("Soundtouch"));
                                                tips.push(qsTr("Fast"));
                                                break;
                                            case 1:
                                                opts.push(qsTr("Rubberband"));
                                                tips.push(qsTr("High quality"));
                                                break;
                                            case 2:
                                                opts.push(qsTr("Rubberband R3"));
                                                tips.push(qsTr("Highest quality"));
                                                break;
                                            }
                                        }
                                        keylock.options = opts;
                                        keylock.tooltips = tips;
                                    }
                                    maxWidth: 240
                                    normalizedWidth: false
                                    options: []
                                    tooltips: []
                                    onSelectedChanged: {
                                        root.hasChanges = true;
                                    }
                                }
                            }

                            // Main Mix Enabled
                            FormRow {
                                Layout.fillWidth: true
                                Text {
                                    elide: Text.ElideRight
                                    Layout.minimumWidth: 0
                                    Layout.fillWidth: true
                                    color: Theme.white
                                    font.pixelSize: Cutlab.Style.textSmall
                                    text: qsTr("Main mix")
                                }
                                RatioChoice {
                                    id: mainMixEnabled
                                    options: ["on", "off"]
                                    selected: options[mainEnabled.value ? 0 : 1]
                                    onSelectedChanged: {
                                        root.hasChanges = true;
                                    }
                                }
                            }

                            // Mixxx's own USB audio driver (Android)
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                FormRow {
                                    Layout.fillWidth: true
                                    Text {
                                        elide: Text.ElideRight
                                        Layout.minimumWidth: 0
                                        Layout.fillWidth: true
                                        color: Theme.white
                                        font.pixelSize: Cutlab.Style.textSmall
                                        text: qsTr("Mixxx USB driver")
                                    }
                                    RatioChoice {
                                        id: usbDirectMode
                                        // Indexed by the config value: 0 = auto, 1 = always, 2 = never
                                        options: [qsTr("auto"), qsTr("always"), qsTr("never")]
                                        tooltips: [qsTr("Multichannel sound cards only (DJ controllers)"), qsTr("All compatible USB sound cards"), qsTr("Always use Android audio")]
                                        onSelectedChanged: {
                                            root.hasChanges = true;
                                        }

                                        // The options are rebuilt in the new language,
                                        // keep the choice (stored by its index)
                                        property int indexBeforeRetranslation: -1
                                        property bool hadChangesBeforeRetranslation: false
                                        Connections {
                                            target: Mixxx.Language

                                            function onLocaleAboutToChange() {
                                                usbDirectMode.indexBeforeRetranslation = usbDirectMode.options.indexOf(usbDirectMode.selected);
                                                usbDirectMode.hadChangesBeforeRetranslation = root.hasChanges;
                                            }
                                            function onLocaleChanged() {
                                                if (usbDirectMode.indexBeforeRetranslation >= 0) {
                                                    usbDirectMode.selected = usbDirectMode.options[usbDirectMode.indexBeforeRetranslation];
                                                    root.hasChanges = usbDirectMode.hadChangesBeforeRetranslation;
                                                }
                                                usbDirectMode.indexBeforeRetranslation = -1;
                                            }
                                        }
                                    }
                                }
                                Text {
                                    Layout.minimumWidth: 0
                                    Layout.fillWidth: true
                                    wrapMode: Text.WordWrap
                                    color: "#7c7f98"
                                    font.pixelSize: 10
                                    text: qsTr("Mixxx drives the USB sound card directly when Android cannot use all of its channels (e.g. the headphones of a DJ controller). Changes take effect after restarting Mixxx.")
                                }
                            }
                        }

                        // Network Clock (oculto / avanzado)
                        FormRow {
                            Layout.fillWidth: true
                            visible: false
                            RatioChoice {
                                id: soundClock
                                options: ["soundcard", "network"]
                            }
                            Skin.ComboBox {
                                id: microphoneMonitorMode
                                model: [qsTr("Main output only"), qsTr("Main and booth outputs"), qsTr("Direct monitor")]
                            }
                        }
                    }
                }

                // CARD 3: ROUTER AVANZADO (CABLES VIRTUALES)
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.showAdvancedRouter ? 460 : 54
                    color: Cutlab.Style.panel
                    radius: Cutlab.Style.radiusPanel
                    border.color: Cutlab.Style.divider
                    border.width: 1
                    clip: true

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8

                        // Header with toggle
                        FormRow {
                            Layout.fillWidth: true
                            spacing: 8

                            Text {
                                font.capitalization: Font.AllUppercase
                                font.letterSpacing: 0.8
                                elide: Text.ElideRight
                                Layout.minimumWidth: 0
                                text: qsTr("Advanced routing matrix (virtual cables)")
                                font.pixelSize: 9
                                font.weight: Font.ExtraBold
                                color: "#7c7f98"
                                // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                                Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                            }
                            Item { Layout.fillWidth: true }

                            Rectangle {
                                width: 150
                                height: 28
                                radius: Cutlab.Style.radiusPanel
                                color: toggleRouterMouse.containsMouse ? Cutlab.Style.buttonPressed : Cutlab.Style.divider
                                border.color: Cutlab.Style.accent
                                border.width: 1

                                Text {
                                    elide: Text.ElideRight
                                    anchors.centerIn: parent
                                    text: root.showAdvancedRouter ? qsTr("Hide matrix") : qsTr("Show full matrix")
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                    color: "#f1f1f6"
                                }

                                MouseArea {
                                    id: toggleRouterMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.showAdvancedRouter = !root.showAdvancedRouter;
                                    }
                                }
                            }
                        }

                        // The full AudioRouter canvas
                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            visible: root.showAdvancedRouter

                            AudioRouter {
                                id: router
                                anchors.fill: parent
                                onHasChangesChanged: {
                                    if (hasChanges && !root.loading && root.showAdvancedRouter) {
                                        root.activePreset = "custom";
                                        root.presetChosen = false;
                                        root.presetMessage = "";
                                    }
                                }
                            }

                            Rectangle {
                                anchors.fill: parent
                                color: Qt.alpha('grey', 0.3)
                                visible: root.committing

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    preventStealing: true
                                    onWheel: mouse => { mouse.accepted = true; }
                                }
                            }
                        }
                    }
                }
            }

            // ================= PESTAÑA 2: RETARDOS (DELAYS) =================
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 16
                visible: root.selectedIndex === 1

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: delaysCol.implicitHeight + 28
                    color: "transparent" // 1.33.13: one panel, no cards (prototype)
                    radius: Cutlab.Style.radiusPanel
                    border.color: Cutlab.Style.divider
                    border.width: 0

                    ColumnLayout {
                        id: delaysCol
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 14

                        Text {
                            font.capitalization: Font.AllUppercase
                            font.letterSpacing: 0.8
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            text: qsTr("Output delays (acoustic latency compensation)")
                            font.pixelSize: 9
                            font.weight: Font.ExtraBold
                            color: "#7c7f98"
                            // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                            Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                        }

                        GridLayout {
                            Layout.fillWidth: true
                            columns: 2
                            rowSpacing: 10

                            Text {
                                elide: Text.ElideRight
                                Layout.minimumWidth: 0
                                id: mainDelayLabel
                                Layout.fillWidth: true
                                color: Theme.white
                                font.pixelSize: Cutlab.Style.textBody
                                opacity: enabled ? 1 : 0.5
                                text: qsTr("Main output delay")
                            }
                            Skin.Slider {
                                id: mainDelaySlider
                                Layout.fillWidth: true
                                markers: ["0ms", "100ms", "1s", "10s", null]
                                slider.to: 1000
                                suffix: "ms"
                                onValueChanged: { root.hasChanges = true; }
                            }

                            Text {
                                elide: Text.ElideRight
                                Layout.minimumWidth: 0
                                id: boothDelayLabel
                                Layout.fillWidth: true
                                color: Theme.white
                                enabled: boothEnabled.value
                                font.pixelSize: Cutlab.Style.textBody
                                opacity: enabled ? 1 : 0.5
                                text: qsTr("Booth output delay")
                            }
                            Skin.Slider {
                                id: boothDelaySlider
                                Layout.fillWidth: true
                                enabled: boothEnabled.value
                                markers: ["0ms", "100ms", "1s", "10s", null]
                                slider.to: 1000
                                suffix: "ms"
                                value: boothDelay.value
                                onValueChanged: { root.hasChanges = true; }
                            }

                            Text {
                                elide: Text.ElideRight
                                Layout.minimumWidth: 0
                                id: headphoneDelayLabel
                                Layout.fillWidth: true
                                color: Theme.white
                                enabled: headEnabled.value
                                font.pixelSize: Cutlab.Style.textBody
                                opacity: enabled ? 1 : 0.5
                                text: qsTr("Headphone output delay (CUE)")
                            }
                            Skin.Slider {
                                id: headphoneDelaySlider
                                Layout.fillWidth: true
                                enabled: headEnabled.value
                                markers: ["0ms", "100ms", "1s", "10s", null]
                                slider.to: 1000
                                suffix: "ms"
                                value: headDelay.value
                                onValueChanged: { root.hasChanges = true; }
                            }
                        }
                    }
                }
            }

        }
    }

    // ================= PINNED BOTTOM ACTION BAR =================
    Rectangle {
        id: soundAction
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: root.gridShell ? 0 : (58)
        visible: !root.gridShell
        color: Cutlab.Style.panel
        border.color: Cutlab.Style.buttonBorder
        border.width: 1
        radius: 0

        FormRow {
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            spacing: 12

            // Status Indicator Pill
            Rectangle {
                Layout.preferredHeight: 30
                Layout.preferredWidth: statusText.implicitWidth + 20
                radius: Cutlab.Style.radiusControl
                color: root.hasChanges ? Cutlab.Style.divider : Cutlab.Style.okFill
                border.color: root.hasChanges ? Cutlab.Style.warning : Cutlab.Style.ok
                border.width: 1

                Text {
                    elide: Text.ElideRight
                    id: statusText
                    anchors.centerIn: parent
                    text: root.hasChanges ? qsTr("● Unsaved changes") : qsTr("✓ Audio configured")
                    font.weight: Font.DemiBold
                    font.pixelSize: 12
                    color: "#f1f1f6"
                }
            }

            Text {
                Layout.minimumWidth: 0
                id: errorMessage
                Layout.fillWidth: true
                elide: Text.ElideRight
                font.pixelSize: Cutlab.Style.textLabel
                color: Cutlab.Style.danger
                text: ""
            }

            Skin.Button {
                visible: root.hasChanges
                Layout.preferredHeight: 38
                Layout.preferredWidth: 130
                activeColor: Cutlab.Style.danger
                backgroundColor: Cutlab.Style.raised
                normalColor: Cutlab.Style.danger
                font.weight: Cutlab.Style.weightStrong
                font.pixelSize: Cutlab.Style.textLabel
                text: qsTr("Discard")
                onClicked: {
                    errorMessage.text = "";
                    root.load();
                }
            }

            Rectangle {
                id: applyButtonRect
                Layout.preferredHeight: 40
                Layout.preferredWidth: 230
                radius: Cutlab.Style.radiusControl
                color: root.committing ? Cutlab.Style.accent : (applyMouse.containsMouse ? Cutlab.Style.accentDark : Cutlab.Style.accent)
                border.color: Cutlab.Style.accentText
                border.width: 1.5

                FormRow {
                    anchors.centerIn: parent

                    width: Math.min(implicitWidth, parent.width - 16)
                    spacing: 8

                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: root.committing ? "" : (root.hasChanges ? "" : "✓")
                        font.pixelSize: Cutlab.Style.textBody
                        color: Cutlab.Style.white
                    }

                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: root.committing ? qsTr("Applying...") : qsTr("Apply and save outputs")
                        font.weight: Cutlab.Style.weightStrong
                        font.pixelSize: Cutlab.Style.textSmall
                        color: Cutlab.Style.white
                    }
                }

                MouseArea {
                    id: applyMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    enabled: !root.committing
                    onClicked: {
                        errorMessage.text = "";
                        root.save();
                    }
                }
            }
        }
    }

    // 1.33.54: a controller plugged in with this page open shows up by itself
    Timer {
        interval: 2000
        repeat: true
        running: root.visible && !root.committing && !root.hasChanges && !root.loading
        onTriggered: {
            const devices = Mixxx.SoundManager.availableOutputDevices(soundApi.selected) || [];
            if (root.knownDeviceCount >= 0 && devices.length !== root.knownDeviceCount) {
                root.load();
            }
        }
    }

    Connections {
        function onCommitted(error) {
            root.committing = false;
            if (error) {
                errorMessage.text = error;
            }
            root.load();
        }
        target: Mixxx.SoundManager
    }
}
