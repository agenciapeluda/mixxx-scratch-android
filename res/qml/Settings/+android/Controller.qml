import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Dialogs
import Qt.labs.qmlmodels
import Qt5Compat.GraphicalEffects
import Mixxx 1.0 as Mixxx
import ".." as Skin
import "../Theme"
import "../Cutlab" as Cutlab

Category {
    id: root

    property bool dirty: false
    property var editedControllers: new Set()
    property var manager: Mixxx.ControllerManager
    property bool processing: false
    property var selectedController: null
    property bool isRescanning: false
    property bool showGuide: true
    // 1.33.48: MIDI controllers over Bluetooth (AI-generated, Claude).
    // Read from the Java side every second while this screen is shown.
    property var ble: ({ scanning: false, available: true, error: "", devices: [] })
    readonly property var bleNames: (ble.devices || []).filter(d => d.status === "connected").map(d => d.name)
    function readBle() {
        try {
            const state = JSON.parse(Mixxx.Cutlab.bleMidiState());
            if (JSON.stringify(state) !== JSON.stringify(root.ble)) {
                root.ble = state;
            }
        } catch (e) {
            // off Android the state is "{}"; keep the last one
        }
    }
    function isBle(name) {
        return !!name && root.bleNames.some(n => n.length > 0 && (name.startsWith(n) || n.startsWith(name)));
    }
    Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: root.visible
        onTriggered: root.readBle()
    }
    // MIDI controllers carry no product information, so they are never
    // "known" devices. Show every device with a mapping as a card and only
    // list the remaining ones as unmapped.
    readonly property var activeDevices: Array.from(manager.knownDevices).concat(
        Array.from(manager.unknownDevices).filter(device => !!device.mapping))
    // Many controllers have several USB interfaces, e.g. the DDJ-FLX4 shows
    // up as "DDJ-FLX4" (MIDI) and "DDJ-FLX4 USB_5" (HID). Once one of them
    // works with a mapping, the others are not listed as unmapped devices.
    readonly property var unmappedDevices: Array.from(manager.unknownDevices).filter(device => !device.mapping && !root.activeDevices.some(active => active !== device && active.name.length > 0 && device.name.startsWith(active.name)))
    signal requestNavigateToAudio()

    function load() {
        for (let controller of root.editedControllers) {
            controller.clear();
        }
        root.editedControllers.clear();
        root.dirty = false;
        errorMessage.text = "";
    }
    function save() {
        for (let controller of root.editedControllers) {
            controller.save(Mixxx.Config);
        }
        root.selectedController = null;
        root.load();
    }

    Timer {
        id: rescanFeedbackTimer
        interval: 1000
        repeat: false
        onTriggered: {
            root.isRescanning = false;
        }
    }

    label: qsTr("Controllers")

    Component.onCompleted: {
        load();
    }

    ScrollView {

        // As wide as the screen: the content wraps instead of

        // running off the right edge on a narrow phone

        contentWidth: availableWidth

        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        id: scrollView

        anchors.bottom: controllerAction.top
        anchors.bottomMargin: 8
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        clip: true

        ColumnLayout {
            spacing: 16
            width: scrollView.availableWidth

            // [AI-generated text, Claude (Anthropic) — start]
            // Cutlab 1.33.20: CONECTADAS of the prototype on top, with the
            // controllers the app sees; the rest of the screen below
            // (decision of Lui, 3/12)
            ColumnLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 12
                Layout.rightMargin: 12
                spacing: 12
                visible: root.selectedController == null

                Text {
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    text: qsTr("CONECTADAS")
                    color: "#7c7f98"
                    font.pixelSize: 9
                    font.weight: Font.ExtraBold
                    font.letterSpacing: 0.8
                    Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                }
                Text {
                    visible: root.activeDevices.length === 0 && root.unmappedDevices.length === 0
                    Layout.fillWidth: true
                    text: qsTr("No hay controladoras conectadas")
                    color: "#7c7f98"
                    font.pixelSize: 10
                }
                Repeater {
                    model: root.activeDevices.concat(root.unmappedDevices)

                    RowLayout {
                        id: connRow

                        required property var modelData
                        readonly property bool mapped: !!modelData.mapping

                        Layout.fillWidth: true
                        spacing: 10
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: 2
                            Text { Layout.fillWidth: true; text: connRow.modelData.name || ""; color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight }
                            Text { Layout.fillWidth: true; text: (root.isBle(connRow.modelData.name) ? qsTr("Bluetooth") : qsTr("USB")) + " · " + (connRow.mapped ? qsTr("mapeo %1").arg(connRow.modelData.mapping.name) : qsTr("sin mapeo")); color: "#7c7f98"; font.pixelSize: 10; elide: Text.ElideRight }
                        }
                        Text {
                            text: connRow.mapped && connRow.modelData.enabled ? qsTr("● CONECTADA") : "—"
                            color: connRow.mapped && connRow.modelData.enabled ? "#5fd38a" : "#8b8da6"
                            font.pixelSize: 11
                            font.weight: Font.Bold
                        }
                    }
                }
            }
            // [AI-generated text, Claude (Anthropic) — end]

            // [AI-generated text, Claude (Anthropic) — start]
            // Cutlab 1.33.48: CONTROLADORAS BLUETOOTH (MIDI) of the prototype.
            // BUSCAR finds them, CONECTAR opens them (they then show up in
            // CONECTADAS like a USB one), OLVIDAR stops reopening them.
            ColumnLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 12
                Layout.rightMargin: 12
                spacing: 12
                visible: root.selectedController == null && root.ble.available !== false

                Text {
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    text: qsTr("CONTROLADORAS BLUETOOTH (MIDI)")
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
                        Text { Layout.fillWidth: true; text: qsTr("Buscar por Bluetooth"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight }
                        Text {
                            Layout.fillWidth: true
                            text: root.ble.error ? root.ble.error
                                : root.ble.scanning ? qsTr("Buscando…")
                                : qsTr("Prendé la controladora en modo Bluetooth y dejala cerca")
                            color: root.ble.error ? "#ff8a7a" : "#7c7f98"
                            font.pixelSize: 10
                            wrapMode: Text.WordWrap
                        }
                    }
                    Rectangle {
                        implicitWidth: bleScanLabel.implicitWidth + 24
                        implicitHeight: 30
                        radius: 6
                        color: "transparent"
                        border.color: "#2c2f45"
                        opacity: root.ble.scanning ? 0.5 : 1
                        Text { id: bleScanLabel; anchors.centerIn: parent; text: root.ble.scanning ? qsTr("BUSCANDO") : qsTr("BUSCAR"); color: "#f1f1f6"; font.pixelSize: 10; font.weight: Font.Bold; font.letterSpacing: 0.6 }
                        MouseArea {
                            anchors.fill: parent
                            enabled: !root.ble.scanning
                            onClicked: {
                                Mixxx.Cutlab.bleMidiScan();
                                Qt.callLater(root.readBle);
                            }
                        }
                    }
                }
                Repeater {
                    model: root.ble.devices || []

                    RowLayout {
                        id: bleRow

                        required property var modelData
                        readonly property string status: modelData.status
                        readonly property bool known: status === "connected" || status === "connecting" || status === "saved"

                        Layout.fillWidth: true
                        spacing: 10
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: 2
                            Text { Layout.fillWidth: true; text: bleRow.modelData.name || ""; color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight }
                            Text {
                                Layout.fillWidth: true
                                text: bleRow.status === "connected" ? qsTr("Bluetooth · conectada · se reconecta sola")
                                    : bleRow.status === "connecting" ? qsTr("Bluetooth · conectando…")
                                    : bleRow.status === "saved" ? qsTr("Bluetooth · fuera de alcance · se reconecta sola")
                                    : qsTr("Bluetooth · encontrada")
                                color: bleRow.status === "connected" ? "#5fd38a" : "#7c7f98"
                                font.pixelSize: 10
                                elide: Text.ElideRight
                            }
                        }
                        Rectangle {
                            implicitWidth: bleRowLabel.implicitWidth + 24
                            implicitHeight: 30
                            radius: 6
                            color: "transparent"
                            border.color: "#2c2f45"
                            Text { id: bleRowLabel; anchors.centerIn: parent; text: bleRow.known ? qsTr("OLVIDAR") : qsTr("CONECTAR"); color: "#f1f1f6"; font.pixelSize: 10; font.weight: Font.Bold; font.letterSpacing: 0.6 }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    if (bleRow.known) {
                                        Mixxx.Cutlab.bleMidiForget(bleRow.modelData.address);
                                    } else {
                                        Mixxx.Cutlab.bleMidiConnect(bleRow.modelData.address);
                                    }
                                    Qt.callLater(root.readBle);
                                }
                            }
                        }
                    }
                }
                Text {
                    Layout.fillWidth: true
                    text: qsTr("Una vez conectada aparece arriba como cualquier controladora y usa su mapeo. Por Bluetooth suma ~10–15 ms: bien para perillas, pads y faders; para scratch, mejor USB.")
                    color: "#7c7f98"
                    font.pixelSize: 10
                    wrapMode: Text.WordWrap
                }
            }
            // [AI-generated text, Claude (Anthropic) — end]

            // ================= TOP ACTION & STATUS BAR =================
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: topBarCol.implicitHeight + 20
                color: "transparent" // 1.33.13: one panel, no cards (prototype)
                radius: Cutlab.Style.radiusPanel
                border.color: Cutlab.Style.buttonBorder
                border.width: 0
                visible: root.selectedController == null

                ColumnLayout {
                    id: topBarCol
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 10

                    FormRow {
                        Layout.fillWidth: true
                        spacing: 12

                        Rectangle {
                            width: 38
                            height: 38
                            radius: Cutlab.Style.radiusPanel
                            color: Cutlab.Style.accentDark
                            border.color: Cutlab.Style.accent
                            border.width: 1
                            Text {
                                elide: Text.ElideRight
                                anchors.centerIn: parent
                                text: "USB"
                                font.weight: Font.DemiBold
                                font.pixelSize: 12
                                font.letterSpacing: 1
                                color: "#f1f1f6"
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: 2

                            // Cutlab 1.31.1: the texts fill the column so they
                            // elide instead of running under the scan button
                            Text {
                                font.capitalization: Font.AllUppercase
                                font.letterSpacing: 0.8
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                text: qsTr("DJ controllers & USB / MIDI devices")
                                font.pixelSize: 9
                                font.weight: Font.ExtraBold
                                color: "#7c7f98"
                                // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                                Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                            }
                            Text {
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                text: root.activeDevices.length > 0
                                      ? qsTr("✓ %1 controller(s) with a mapping").arg(root.activeDevices.length)
                                        + (root.unmappedDevices.length > 0 ? qsTr(" · %1 without a mapping").arg(root.unmappedDevices.length) : "")
                                      : (root.unmappedDevices.length > 0
                                         ? qsTr("%1 device(s) detected without a mapping").arg(root.unmappedDevices.length)
                                         : qsTr("No USB controller is currently detected"))
                                font.pixelSize: Cutlab.Style.textLabel
                                color: root.activeDevices.length > 0 ? Cutlab.Style.ok : (root.unmappedDevices.length > 0 ? Cutlab.Style.warning : Cutlab.Style.textDim)
                            }
                        }

                        // Rescan Button
                        Rectangle {
                            Layout.preferredWidth: 230
                            Layout.preferredHeight: 38
                            radius: Cutlab.Style.radiusControl
                            color: rescanMouse.pressed ? Cutlab.Style.accent : (rescanMouse.containsMouse ? Cutlab.Style.accent : Cutlab.Style.accentDark)
                            border.color: Cutlab.Style.accentText
                            border.width: 1

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 8

                                Item {
                                    width: 16
                                    height: 16
                                    Layout.alignment: Qt.AlignVCenter

                                    Canvas {
                                        id: refreshCanvas
                                        anchors.fill: parent
                                        onPaint: {
                                            var ctx = getContext("2d");
                                            ctx.reset();
                                            ctx.strokeStyle = Cutlab.Style.white;
                                            ctx.lineWidth = 2.2;
                                            ctx.lineCap = "round";
                                            ctx.beginPath();
                                            ctx.arc(8, 8, 5.5, -0.2 * Math.PI, 1.4 * Math.PI, false);
                                            ctx.stroke();
                                            // Arrowhead
                                            ctx.fillStyle = Cutlab.Style.white;
                                            ctx.beginPath();
                                            ctx.moveTo(11, 2);
                                            ctx.lineTo(15, 5);
                                            ctx.lineTo(11, 8);
                                            ctx.closePath();
                                            ctx.fill();
                                        }
                                        Component.onCompleted: requestPaint()
                                    }

                                    RotationAnimation on rotation {
                                        running: root.isRescanning
                                        from: 0
                                        to: 360
                                        duration: 800
                                        loops: Animation.Infinite
                                    }
                                }

                                Text {
                                    elide: Text.ElideRight
                                    Layout.minimumWidth: 0
                                    text: root.isRescanning ? qsTr("Searching...") : qsTr("Scan for USB devices")
                                    font.pixelSize: Cutlab.Style.textSmall
                                    font.weight: Cutlab.Style.weightStrong
                                    color: Cutlab.Style.white
                                }
                            }

                            MouseArea {
                                id: rescanMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.isRescanning = true;
                                    root.manager.rescan();
                                    rescanFeedbackTimer.restart();
                                }
                            }
                        }
                    }
                }
            }

            // ================= GUÍA PASO A PASO DE CONEXIÓN =================
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: guideContent.implicitHeight + 24
                color: Cutlab.Style.raised
                radius: Cutlab.Style.radiusPanel
                border.color: Cutlab.Style.buttonBorder
                border.width: 1
                visible: root.selectedController == null

                ColumnLayout {
                    id: guideContent
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 12

                    // Header row with toggle
                    FormRow {
                        Layout.fillWidth: true

                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            text: qsTr("How do I connect my DJ controller to Android properly?")
                            font.pixelSize: Cutlab.Style.textBody
                            font.weight: Cutlab.Style.weightStrong
                            color: Cutlab.Style.accentText
                        }

                        Item { Layout.fillWidth: true }

                        Rectangle {
                            width: 80
                            height: 24
                            radius: Cutlab.Style.radiusPanel
                            color: guideToggleArea.containsMouse ? Cutlab.Style.raised : Cutlab.Style.raised
                            border.color: Cutlab.Style.buttonBorder
                            border.width: 1

                            Text {
                                elide: Text.ElideRight
                                anchors.centerIn: parent
                                text: root.showGuide ? qsTr("Hide") : qsTr("Show guide")
                                font.pixelSize: 10
                                color: "#7c7f98"
                            }

                            MouseArea {
                                id: guideToggleArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.showGuide = !root.showGuide
                            }
                        }
                    }

                    // Steps container
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        visible: root.showGuide

                        // Step 1: Cable OTG
                        FormRow {
                            Layout.fillWidth: true
                            spacing: 10

                            Rectangle {
                                width: 24
                                height: 24
                                radius: Cutlab.Style.radiusPanel
                                color: Cutlab.Style.accent
                                Text {
                                    elide: Text.ElideRight
                                    anchors.centerIn: parent
                                    text: "1"
                                    color: "#f1f1f6"
                                    font.weight: Font.DemiBold
                                    font.pixelSize: 12
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text {
                                    elide: Text.ElideRight
                                    Layout.minimumWidth: 0
                                    text: qsTr("USB OTG Type-C adapter")
                                    font.pixelSize: Cutlab.Style.textSmall
                                    font.weight: Cutlab.Style.weightStrong
                                    color: Cutlab.Style.white
                                }
                                Text {
                                    elide: Text.ElideRight
                                    Layout.minimumWidth: 0
                                    text: qsTr("Use an OTG-capable USB-C to USB-B/A adapter or cable directly to the phone.")
                                    font.pixelSize: 10
                                    color: "#7c7f98"
                                }
                            }
                        }

                        // Step 2: Alimentación eléctrica y HUB
                        FormRow {
                            Layout.fillWidth: true
                            spacing: 10

                            Rectangle {
                                width: 24
                                height: 24
                                radius: Cutlab.Style.radiusPanel
                                color: Cutlab.Style.warning
                                Text {
                                    elide: Text.ElideRight
                                    anchors.centerIn: parent
                                    text: "2"
                                    color: "#f1f1f6"
                                    font.weight: Font.DemiBold
                                    font.pixelSize: 12
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Text {
                                    elide: Text.ElideRight
                                    Layout.minimumWidth: 0
                                    text: qsTr("Power supply: connect through a USB-C hub")
                                    font.pixelSize: Cutlab.Style.textSmall
                                    font.weight: Cutlab.Style.weightStrong
                                    color: Cutlab.Style.warning
                                }
                                Text {
                                    Layout.minimumWidth: 0
                                    text: qsTr("Tablets only supply ~500mA. To keep your controller (Pioneer DDJ-400, etc.) from flickering or disconnecting, connect the tablet charger to the USB-C PD port of the hub, the controller to a USB port of the hub, and the hub cable to the tablet.")
                                    font.pixelSize: Cutlab.Style.textLabel
                                    color: Cutlab.Style.text
                                    wrapMode: Text.WordWrap
                                    Layout.fillWidth: true
                                }
                            }
                        }

                        // Step 3: Permiso USB
                        FormRow {
                            Layout.fillWidth: true
                            spacing: 10

                            Rectangle {
                                width: 24
                                height: 24
                                radius: Cutlab.Style.radiusPanel
                                color: Cutlab.Style.ok
                                Text {
                                    elide: Text.ElideRight
                                    anchors.centerIn: parent
                                    text: "3"
                                    color: "#f1f1f6"
                                    font.weight: Font.DemiBold
                                    font.pixelSize: 12
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Text {
                                    elide: Text.ElideRight
                                    Layout.minimumWidth: 0
                                    text: qsTr("USB permission on Android")
                                    font.pixelSize: Cutlab.Style.textSmall
                                    font.weight: Cutlab.Style.weightStrong
                                    color: Cutlab.Style.white
                                }
                                Text {
                                    Layout.minimumWidth: 0
                                    text: qsTr("MIDI controllers (like the DDJ-400) need no permission. If Android asks 'Allow Mixxx to access the USB device?' (HID controllers), tick 'Always use for this device' and press OK.")
                                    font.pixelSize: 10
                                    color: "#7c7f98"
                                    wrapMode: Text.WordWrap
                                    Layout.fillWidth: true
                                }
                            }
                        }

                        // Step 4: Salida de Audio
                        FormRow {
                            Layout.fillWidth: true
                            spacing: 10

                            Rectangle {
                                width: 24
                                height: 24
                                radius: Cutlab.Style.radiusPanel
                                color: Cutlab.Style.accentDark
                                Text {
                                    elide: Text.ElideRight
                                    anchors.centerIn: parent
                                    text: "4"
                                    color: "#f1f1f6"
                                    font.weight: Font.DemiBold
                                    font.pixelSize: 12
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 3
                                Text {
                                    elide: Text.ElideRight
                                    Layout.minimumWidth: 0
                                    text: qsTr("Enable audio on the controller (main + CUE headphones)")
                                    font.pixelSize: Cutlab.Style.textSmall
                                    font.weight: Cutlab.Style.weightStrong
                                    color: Cutlab.Style.white
                                }
                                Text {
                                    Layout.minimumWidth: 0
                                    text: qsTr("• <b>Full DJ booth</b>: speakers to the RCA outputs of the controller and headphones to the front jack. Select the 'DJ controller' profile.<br>• <b>Hybrid mode</b>: if you have no external speakers, select 'Tablet + controller headphones' so the music plays through the tablet and the pre-listening through your headphones.")
                                    font.pixelSize: 10
                                    color: "#7c7f98"
                                    wrapMode: Text.WordWrap
                                    Layout.fillWidth: true
                                }

                                Rectangle {
                                    Layout.preferredWidth: 260
                                    Layout.preferredHeight: 30
                                    radius: Cutlab.Style.radiusControl
                                    color: audioBtnMouse.pressed ? Cutlab.Style.accentDark : (audioBtnMouse.containsMouse ? Cutlab.Style.accentText : Cutlab.Style.accentDark)
                                    Text {
                                        elide: Text.ElideRight
                                        anchors.centerIn: parent
                                        text: qsTr("Go to audio outputs and profiles")
                                        font.weight: Font.DemiBold
                                        font.pixelSize: 12
                                        color: "#f1f1f6"
                                    }
                                    MouseArea {
                                        id: audioBtnMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.requestNavigateToAudio()
                                    }
                                }
                            }
                        }

                        // Step 5: Mapeos Personalizados y de serie
                        FormRow {
                            Layout.fillWidth: true
                            spacing: 10

                            Rectangle {
                                width: 24
                                height: 24
                                radius: Cutlab.Style.radiusPanel
                                color: Cutlab.Style.neutral
                                Text {
                                    elide: Text.ElideRight
                                    anchors.centerIn: parent
                                    text: "5"
                                    color: "#f1f1f6"
                                    font.weight: Font.DemiBold
                                    font.pixelSize: 12
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                Text {
                                    elide: Text.ElideRight
                                    Layout.minimumWidth: 0
                                    text: qsTr("DJ mappings (.midi.xml / .js)")
                                    font.pixelSize: Cutlab.Style.textSmall
                                    font.weight: Cutlab.Style.weightStrong
                                    color: Cutlab.Style.accentText
                                }
                                Text {
                                    Layout.minimumWidth: 0
                                    text: qsTr("✓ <b>Pioneer DDJ-400</b>, FLX4, Inpulse and 100+ controllers come with an official mapping: it is assigned and enabled automatically the first time they are connected.<br>To add a new or modified mapping, copy it to the public Mixxx folder and press 'Scan for USB devices':")
                                    font.pixelSize: 10
                                    color: "#7c7f98"
                                    wrapMode: Text.WordWrap
                                    Layout.fillWidth: true
                                }

                                FormRow {
                                    spacing: 8
                                    Layout.fillWidth: true

                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 28
                                        color: Cutlab.Style.raised
                                        radius: Cutlab.Style.radiusControl
                                        border.color: Cutlab.Style.raised
                                        border.width: 1

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.left: parent.left
                                            anchors.leftMargin: 8
                                            anchors.right: parent.right
                                            anchors.rightMargin: 8
                                            elide: Text.ElideMiddle
                                            text: Mixxx.MobileControllers.mappingsDirectory
                                            font.pixelSize: Cutlab.Style.textLabel
                                            font.family: "JetBrains Mono"
                                            color: Cutlab.Style.accentText
                                        }
                                    }

                                    Rectangle {
                                        Layout.preferredWidth: 150
                                        Layout.preferredHeight: 28
                                        radius: Cutlab.Style.radiusControl
                                        color: copyMouse.pressed ? Cutlab.Style.accentDark : (copyMouse.containsMouse ? Cutlab.Style.accentDark : Cutlab.Style.divider)

                                        Text {
                                            elide: Text.ElideRight
                                            anchors.centerIn: parent
                                            text: copyTimer.running ? qsTr("✓ Copied!") : qsTr("Copy path")
                                            font.pixelSize: 12
                                            font.weight: Font.DemiBold
                                            color: "#f1f1f6"
                                        }

                                        MouseArea {
                                            id: copyMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                Mixxx.MobileControllers.copyToClipboard(Mixxx.MobileControllers.mappingsDirectory);
                                                copyTimer.restart();
                                            }
                                        }

                                        Timer {
                                            id: copyTimer
                                            interval: 2000
                                            repeat: false
                                        }
                                    }
                                }
                            }
                        }

                        // Chip de modelos soportados
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 32
                            radius: Cutlab.Style.radiusControl
                            color: Cutlab.Style.raised

                            Text {
                                elide: Text.ElideRight
                                anchors.centerIn: parent
                                text: qsTr("Compatible with Pioneer DDJ (FLX4, 400, SB3, 200), Hercules Inpulse, Traktor S2/S4, Numark, Reloop and 100+ controllers.")
                                font.pixelSize: Cutlab.Style.textLabel
                                color: Cutlab.Style.ok
                            }
                        }
                    }
                }
            }

            // ================= EMPTY STATE IF NO DEVICES =================
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 140
                color: Cutlab.Style.panel
                radius: Cutlab.Style.radiusPanel
                border.color: Cutlab.Style.divider
                border.width: 1
                visible: root.selectedController == null && root.activeDevices.length === 0 && root.unmappedDevices.length === 0

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 10

                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        Layout.alignment: Qt.AlignHCenter
                        text: ""
                        font.pixelSize: 26
                    }

                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        Layout.alignment: Qt.AlignHCenter
                        text: qsTr("No connected DJ controller was detected")
                        font.pixelSize: Cutlab.Style.textBody
                        font.weight: Cutlab.Style.weightStrong
                        color: Cutlab.Style.textDim
                    }

                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        Layout.alignment: Qt.AlignHCenter
                        text: qsTr("Connect your controller via USB OTG and press 'Scan for USB devices'")
                        font.pixelSize: Cutlab.Style.textLabel
                        color: Cutlab.Style.textDim
                    }
                }
            }

            // ================= BANNER: DISPOSITIVO EN CONFIGURACIÓN =================
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 58
                color: Cutlab.Style.accentDark
                radius: Cutlab.Style.radiusPanel
                border.color: Cutlab.Style.accent
                border.width: 1.5
                visible: root.selectedController != null

                FormRow {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 12

                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: ""
                        font.pixelSize: Cutlab.Style.textTitle
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            text: qsTr("Configuring: %1").arg(root.selectedController?.name || "")
                            font.weight: Cutlab.Style.weightStrong
                            font.pixelSize: Cutlab.Style.textSmall
                            color: Cutlab.Style.white
                        }
                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            text: root.selectedController?.mapping 
                                  ? qsTr("Assigned mapping: %1 (%2)").arg(root.selectedController.mapping.name).arg(root.selectedController.enabled ? qsTr("Enabled") : qsTr("Disabled"))
                                  : qsTr("Select its mapping in the drop-down list and press Save")
                            font.pixelSize: Cutlab.Style.textLabel
                            color: root.selectedController?.mapping ? Cutlab.Style.ok : Cutlab.Style.warning
                        }
                    }

                    // Botón directo a audio
                    Rectangle {
                        Layout.preferredWidth: 105
                        Layout.preferredHeight: 32
                        radius: Cutlab.Style.radiusControl
                        color: audioNavMouse.pressed ? Cutlab.Style.accentDark : (audioNavMouse.containsMouse ? Cutlab.Style.accentDark : Cutlab.Style.accentDark)
                        border.color: Cutlab.Style.neutral
                        border.width: 1

                        Text {
                            elide: Text.ElideRight
                            anchors.centerIn: parent
                            text: qsTr("Audio outputs")
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            color: "#f1f1f6"
                        }
                        MouseArea {
                            id: audioNavMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.requestNavigateToAudio()
                        }
                    }

                    // Botón Volver a la lista
                    Rectangle {
                        Layout.preferredWidth: 90
                        Layout.preferredHeight: 32
                        radius: Cutlab.Style.radiusControl
                        color: backMouse.pressed ? Cutlab.Style.accentDark : (backMouse.containsMouse ? Cutlab.Style.accent : Cutlab.Style.accent)
                        border.color: Cutlab.Style.accentText
                        border.width: 1

                        Text {
                            elide: Text.ElideRight
                            anchors.centerIn: parent
                            text: qsTr("Show all")
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            color: "#f1f1f6"
                        }
                        MouseArea {
                            id: backMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.selectedController = null;
                            }
                        }
                    }
                }
            }

            // ================= KNOWN CONTROLLERS =================
            GridLayout {
                Layout.fillWidth: true
                columnSpacing: 24
                columns: parseInt(root.width / 1050) + 1

                Repeater {
                    id: controllers

                    model: {
                        if (root.selectedController) {
                            return [root.selectedController];
                        }
                        return root.activeDevices;
                    }

                    delegate: ControllerCard {
                        id: controller

                        focused: root.selectedController == modelData
                        knownDevice: Array.from(manager.knownDevices).indexOf(modelData) > -1
                        opacity: root.selectedController && root.selectedController != modelData ? 0.2 : 1

                        onSelect: {
                            root.selectedController = modelData;
                        }
                        onSettingsChanged: {
                            if (!controller.settings && controller.focused) {
                                root.selectedController = null;
                            }
                        }

                        Connections {
                            function onEditedChanged() {
                                if (controller.modelData.edited) {
                                    root.editedControllers.add(controller.modelData);
                                    root.dirty = true;
                                }
                            }

                            target: controller.modelData
                        }
                    }
                }
                Item {
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    visible: root.selectedController == null || !root.selectedController.mapping?.hasSettings
                }
            }

            // ================= UNKNOWN DEVICES =================
            ListView {
                id: unknownDevicesList

                Layout.fillWidth: true
                currentIndex: -1
                implicitHeight: contentHeight
                model: root.unmappedDevices
                visible: root.selectedController == null

                delegate: Rectangle {
                    required property int index
                    required property var modelData

                    color: index % 2 == 0 ? '#0b0a16' : '#17162a'
                    height: 38
                    width: ListView.view.width

                    MouseArea {
                        id: unknownDeviceRow

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            unknownDevicesList.currentIndex = index;
                            root.selectedController = modelData;
                            root.dirty = true;
                            scrollView.contentItem.contentY = 0;
                        }
                    }
                    FormRow {
                        anchors.fill: parent
                        anchors.margins: 6

                        Rectangle {
                            Layout.preferredHeight: 22
                            Layout.preferredWidth: 44
                            color: '#393939'
                            radius: Cutlab.Style.radiusControl

                            Text {
                                elide: Text.ElideRight
                                anchors.centerIn: parent
                                color: '#ffffff'
                                font.pixelSize: Cutlab.Style.textLabel
                                font.weight: Cutlab.Style.weightMedium
                                text: {
                                    switch (modelData.type) {
                                    case Mixxx.ControllerDevice.Type.MIDI:
                                        return "MIDI";
                                    case Mixxx.ControllerDevice.Type.HID:
                                        return "HID";
                                    case Mixxx.ControllerDevice.Type.BULK:
                                        return "BULK";
                                    }
                                    return "UNKN";
                                }
                            }
                        }
                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            Layout.fillWidth: true
                            color: '#ffffff'
                            font.pixelSize: Cutlab.Style.textBody
                            font.weight: Cutlab.Style.weightMedium
                            text: modelData.name
                        }
                        Skin.FormButton {
                            activeColor: Cutlab.Style.neutral
                            text: qsTr("Configure mapping")
                            visible: true

                            onPressed: {
                                unknownDevicesList.currentIndex = index;
                                root.selectedController = modelData;
                                root.dirty = true;
                                scrollView.contentItem.contentY = 0;
                            }
                        }
                        TapHandler {
                            onTapped: {
                                unknownDevicesList.currentIndex = index;
                            }
                        }
                    }
                }
                header: Rectangle {
                    color: Cutlab.Style.raised
                    implicitHeight: 36
                    width: ListView.view.width
                    visible: root.unmappedDevices.length > 0

                    Text {
                        font.capitalization: Font.AllUppercase
                        font.letterSpacing: 0.8
                        anchors.fill: parent
                        anchors.leftMargin: 20
                        anchors.margins: 10
                        anchors.rightMargin: 20
                        color: "#7c7f98"
                        font.pixelSize: 9
                        font.weight: Font.ExtraBold
                        text: qsTr("Other USB devices detected without a mapping")
                        // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                        Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                    }
                }
            }
        }
    }

    // ================= BARRA INFERIOR FIJA: ACCIONES Y ESTADO =================
    Rectangle {
        id: controllerAction
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: root.gridShell ? 0 : (58)
        visible: !root.gridShell
        color: Cutlab.Style.panel
        border.color: Cutlab.Style.divider
        border.width: 1
        radius: 0

        FormRow {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 12

            // Status indicator pill
            Rectangle {
                Layout.preferredHeight: 34
                Layout.preferredWidth: statusRow.implicitWidth + 24
                radius: Cutlab.Style.radiusControl
                color: root.dirty ? Cutlab.Style.warningFill : (root.activeDevices.length > 0 ? Cutlab.Style.okFill : Cutlab.Style.raised)
                border.color: root.dirty ? Cutlab.Style.warning : (root.activeDevices.length > 0 ? Cutlab.Style.ok : Cutlab.Style.buttonBorder)
                border.width: 1

                FormRow {
                    id: statusRow
                    anchors.centerIn: parent

                    width: Math.min(implicitWidth, parent.width - 16)
                    spacing: 8
                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: root.dirty ? "●" : (root.activeDevices.length > 0 ? "✓" : "")
                        font.weight: Cutlab.Style.weightStrong
                        font.pixelSize: Cutlab.Style.textSmall
                        color: root.dirty ? Cutlab.Style.warning : (root.activeDevices.length > 0 ? Cutlab.Style.ok : Cutlab.Style.textSecondary)
                    }
                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: root.dirty 
                              ? qsTr("Unsaved changes")
                              : (root.selectedController 
                                 ? qsTr("Editing controller")
                                 : (root.activeDevices.length > 0 ? qsTr("Controller ready") : qsTr("USB MIDI")))
                        font.weight: Cutlab.Style.weightStrong
                        font.pixelSize: 10
                        color: "#7c7f98"
                    }
                }
            }

            // Error message if any
            Text {
                elide: Text.ElideRight
                Layout.minimumWidth: 0
                id: errorMessage
                Layout.alignment: Qt.AlignVCenter
                visible: text.length > 0
                color: Cutlab.Style.danger
                font.pixelSize: Cutlab.Style.textLabel
                text: ""
            }

            Item { Layout.fillWidth: true }

            // Botón Restablecer
            Rectangle {
                Layout.preferredHeight: 38
                Layout.preferredWidth: 140
                radius: Cutlab.Style.radiusControl
                visible: !!root.selectedController?.mapping?.hasSettings
                color: resetMouse.pressed ? Cutlab.Style.dangerFill : (resetMouse.containsMouse ? Cutlab.Style.dangerFill : Cutlab.Style.divider)
                border.color: Cutlab.Style.danger
                border.width: 1

                FormRow {
                    anchors.centerIn: parent

                    width: Math.min(implicitWidth, parent.width - 16)
                    spacing: 6
                    Text { text: "↺"; color: Cutlab.Style.danger; font.pixelSize: Cutlab.Style.textBody; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: qsTr("Reset")
                        font.weight: Font.DemiBold
                        font.pixelSize: 12
                        color: "#f1f1f6"
                    }
                }

                MouseArea {
                    id: resetMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.selectedController?.mapping?.resetSettings(root.selectedController);
                        root.load();
                    }
                }
            }

            // Botón Descartar / Volver
            Rectangle {
                Layout.preferredHeight: 38
                Layout.preferredWidth: 130
                radius: Cutlab.Style.radiusControl
                visible: root.dirty || root.selectedController !== null
                color: discardMouse.pressed ? Cutlab.Style.textDim : (discardMouse.containsMouse ? Cutlab.Style.divider : Cutlab.Style.raised)
                border.color: Cutlab.Style.textDim
                border.width: 1

                Text {
                    elide: Text.ElideRight
                    anchors.centerIn: parent
                    text: root.selectedController ? qsTr("Back to list") : qsTr("Discard")
                    font.weight: Cutlab.Style.weightStrong
                    font.pixelSize: Cutlab.Style.textSmall
                    color: Cutlab.Style.textSecondary
                }

                MouseArea {
                    id: discardMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.selectedController = null;
                        root.load();
                        errorMessage.text = "";
                    }
                }
            }

            // Botón Guardar Cambios
            Rectangle {
                Layout.preferredHeight: 40
                Layout.preferredWidth: 220
                radius: Cutlab.Style.radiusControl
                color: root.dirty
                       ? (saveMouse.pressed ? Cutlab.Style.accentDark : Cutlab.Style.accent)
                       : (saveMouse.pressed ? Cutlab.Style.accentDark : (saveMouse.containsMouse ? Cutlab.Style.accent : Cutlab.Style.accent))
                border.color: Cutlab.Style.accentText
                border.width: 1.5

                FormRow {
                    anchors.centerIn: parent

                    width: Math.min(implicitWidth, parent.width - 16)
                    spacing: 8

                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: root.dirty ? "" : "✓"
                        font.pixelSize: Cutlab.Style.textBody
                        color: Cutlab.Style.white
                    }

                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: root.dirty ? qsTr("Save changes") : qsTr("Saved")
                        font.weight: Cutlab.Style.weightStrong
                        font.pixelSize: Cutlab.Style.textSmall
                        color: Cutlab.Style.white
                    }
                }

                MouseArea {
                    id: saveMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        errorMessage.text = "";
                        root.save();
                    }
                }
            }
        }
    }
}
