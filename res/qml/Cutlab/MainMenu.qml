import QtQuick
import QtQuick.Controls
import Mixxx 1.0 as Mixxx

// The menu of the Cutlab mark, a card in the middle of the screen: quick
// toggles on top (record, Auto DJ, quantize), then how the screen looks
// (the waveforms, dial or turntable, zoom) and the rest below.
// With the controller: turn BROWSE to move, press it to pick, LOAD closes.
Popup {
    id: root

    property bool recording: false
    property string waveMode: "vertical"
    property string deckLook: "dial"
    property bool padsHidden: true
    // The lyrics as a footer line (shown when the track has lyrics)
    property bool lyricsLine: true
    property bool quantize: false
    property bool stemsAuto: false
    property bool diagnostics: false
    // Upright there is no extended waveform: it is horizontal
    property bool portrait: false
    // The item lit by the knob, by its key ("" none)
    property int current: -1

    // Every item in the order the knob walks them
    // Cutlab 1.32.1: the show mode in the quick row, the rest in the order
    // they are on screen
    readonly property var order: ["record", "autodj", "quantize", "showmode", "wave_vertical", "wave_horizontal"].concat(root.portrait ? [] : ["wave_extended"]).concat(["look_dial", "look_platter", "zoom_out", "zoom_in", "library", "folders", "pads", "lyrics", "stems", "diagnostics", "sharelog", "settings"])
    readonly property string currentKey: current >= 0 ? order[current] : ""
    // These stay open after a tap: they are toggles or looks
    readonly property var stays: ["quantize", "wave_vertical", "wave_horizontal", "wave_extended", "look_dial", "look_platter", "zoom_out", "zoom_in", "lyrics", "stems", "diagnostics"]

    signal picked(string key)

    function move(step) {
        root.current = root.current < 0 ? 0 : (root.current + step + root.order.length) % root.order.length;
    }
    function activate() {
        if (root.current >= 0) {
            root.pick(root.order[root.current]);
        }
    }
    function pick(key) {
        if (root.stays.indexOf(key) < 0) {
            root.close();
        }
        root.picked(key);
    }

    parent: Overlay.overlay
    anchors.centerIn: Overlay.overlay
    // Cutlab 1.33.3: the whole screen, laid out like the Figma menu: one
    // size for every button, three columns, nothing to scroll
    width: parent ? parent.width : 660
    height: parent ? parent.height : 400
    modal: true
    focus: true
    padding: 0
    // Figma px (2316 x 1080) to screen
    readonly property real u: parent ? (root.portrait ? parent.width / 760 : Math.min(parent.width / 2316, parent.height / 1080)) : 0.4
    onOpened: root.current = -1
    enter: Transition {
        NumberAnimation {
            property: "opacity"
            from: 0
            to: 1
            duration: 180
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            property: "scale"
            from: 0.96
            to: 1
            duration: 180
            easing.type: Easing.OutCubic
        }
    }
    exit: Transition {
        NumberAnimation {
            property: "opacity"
            from: 1
            to: 0
            duration: 120
        }
    }
    Overlay.modal: Rectangle {
        color: Qt.rgba(0.03, 0.02, 0.06, 0.72)
    }
    background: Rectangle {
        color: Style.background
    }

    // A button of the menu: lit when on, ringed when the knob is on it
    component MenuButton: Rectangle {
        id: button

        property string key: ""
        property string title: ""
        property string detail: ""
        property string icon: ""
        property bool on: false
        property color onColor: Style.neutral
        readonly property real textRoom: width - (icon !== "" ? 38 : 12)

        radius: Math.round(18 * root.u)
        readonly property bool plain: onColor === Style.neutral
        color: buttonMouse.pressed ? Style.buttonPressed : (on ? (plain ? Style.activeFill : Qt.rgba(onColor.r, onColor.g, onColor.b, 0.22)) : Style.raised)
        border.width: root.currentKey === key ? 3 : (on ? 3 : 2)
        border.color: root.currentKey === key ? Style.text : (on ? (plain ? Style.activeBorder : onColor) : Style.buttonBorder)

        Row {
            anchors.centerIn: parent
            spacing: 6

            Image {
                anchors.verticalCenter: parent.verticalCenter
                visible: button.icon !== ""
                width: 20
                height: 20
                source: button.icon !== "" ? `icons/${button.icon}.svg` : ""
                sourceSize.width: 40
                sourceSize.height: 40
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter

                Text {
                    width: Math.min(implicitWidth, button.textRoom)
                    // Shrinks to fit instead of cutting the word ("Quan...")
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 9
                    color: Style.text
                    font.family: Style.font
                    font.pixelSize: Math.max(12, Math.round(30 * root.u))
                    font.weight: Font.Medium
                    text: button.title
                }
                Text {
                    width: Math.min(implicitWidth, button.textRoom)
                    elide: Text.ElideRight
                    visible: button.detail !== ""
                    color: Style.textSecondary
                    font.family: Style.font
                    font.pixelSize: Style.textLabel
                    text: button.detail
                }
            }
        }
        MouseArea {
            id: buttonMouse

            anchors.fill: parent
            onClicked: root.pick(button.key)
        }
    }

    readonly property real btnH: Math.round((root.portrait ? 52 : 88) * root.u * (root.portrait ? 1.0 : 1.0))
    readonly property real colGap: Math.round(12 * root.u)
    readonly property bool showWaveExtended: !root.portrait

    // Sections, in Figma px: label at (x, y), buttons 40 px under it
    readonly property var sections: [
        {label: qsTr("RÁPIDO"), x: 60, y: 130, cols: 2, w: 344, items: [
            {key: "record", title: root.recording ? qsTr("Grabando") : qsTr("Grabar")},
            {key: "autodj", title: qsTr("Auto DJ")},
            {key: "quantize", title: qsTr("Quantize")},
            {key: "showmode", title: qsTr("Modo show")}]},
        {label: qsTr("ONDA"), x: 60, y: 390, cols: root.showWaveExtended ? 3 : 2, w: root.showWaveExtended ? 225 : 344, items: [
            {key: "wave_vertical", title: qsTr("Vertical")},
            {key: "wave_horizontal", title: qsTr("Horizontal")}].concat(root.showWaveExtended ? [{key: "wave_extended", title: qsTr("Extendida")}] : [])},
        {label: qsTr("PLATO"), x: 60, y: 550, cols: 2, w: 344, items: [
            {key: "look_dial", title: qsTr("Dial")},
            {key: "look_platter", title: qsTr("Bandeja")},
            {key: "zoom_out", title: qsTr("Zoom −")},
            {key: "zoom_in", title: qsTr("Zoom +")}]},
        {label: qsTr("BIBLIOTECA Y VISTA"), x: 820, y: 130, cols: 2, w: 344, items: [
            {key: "library", title: qsTr("Biblioteca")},
            {key: "folders", title: qsTr("Carpetas")},
            {key: "pads", title: root.waveMode === "extended" && !root.portrait ? qsTr("Pads") : qsTr("Pads grandes")},
            {key: "lyrics", title: qsTr("Letra")},
            {key: "stems", title: qsTr("Stems solos")}]},
        {label: qsTr("AYUDA"), x: 820, y: 480, cols: 2, w: 344, items: [
            {key: "diagnostics", title: qsTr("Diagnóstico")},
            {key: "sharelog", title: qsTr("Compartir log")}]},
        {label: qsTr("CONFIGURACIÓN"), x: 820, y: 640, cols: 1, w: 700, items: [
            {key: "settings", title: qsTr("Ajustes")}]}
    ]

    function isOn(key) {
        switch (key) {
        case "record": return root.recording;
        case "quantize": return root.quantize;
        case "showmode": return Mixxx.Cutlab.showMode;
        case "stems": return root.stemsAuto;
        case "lyrics": return root.lyricsLine;
        case "diagnostics": return root.diagnostics;
        case "pads": return !root.padsHidden && root.waveMode === "extended" && !root.portrait;
        case "wave_vertical": case "wave_horizontal": case "wave_extended":
            return root.waveMode === key.substring(5) || (root.portrait && root.waveMode === "extended" && key === "wave_horizontal");
        case "look_dial": case "look_platter":
            return root.deckLook === key.substring(5);
        default: return false;
        }
    }

    contentItem: Item {
        // Title and close
        Text {
            x: Math.round(60 * root.u)
            y: Math.round(30 * root.u)
            color: Style.text
            font.family: Style.font
            font.pixelSize: Math.max(20, Math.round(48 * root.u))
            font.weight: Font.Bold
            text: qsTr("Menú")
        }
        Rectangle {
            x: Math.round((root.portrait ? 760 - 60 - 110 : 2150) * root.u)
            y: Math.round(30 * root.u)
            width: Math.round(110 * root.u)
            height: Math.round(80 * root.u)
            radius: Math.round(18 * root.u)
            color: closeMouse.pressed ? Style.buttonPressed : Style.raised
            border.width: 2
            border.color: Style.buttonBorder

            Image {
                anchors.centerIn: parent
                width: Math.round(44 * root.u)
                height: width
                source: "icons/close.svg"
                sourceSize.width: 88
                sourceSize.height: 88
            }
            MouseArea {
                id: closeMouse

                anchors.fill: parent
                onClicked: root.close()
            }
        }

        // Landscape: the sections where the design puts them
        Repeater {
            model: root.portrait ? [] : root.sections

            Item {
                id: section

                required property var modelData

                x: Math.round(modelData.x * root.u)
                y: Math.round(modelData.y * root.u)

                Text {
                    color: Style.textDim
                    font.family: Style.font
                    font.pixelSize: Math.max(10, Math.round(24 * root.u))
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.8
                    text: section.modelData.label
                }
                Repeater {
                    model: section.modelData.items

                    MenuButton {
                        required property int index
                        required property var modelData

                        x: Math.round((index % section.modelData.cols) * (section.modelData.w + 12) * root.u)
                        y: Math.round((40 + Math.floor(index / section.modelData.cols) * 100) * root.u)
                        width: Math.round(section.modelData.w * root.u)
                        height: Math.round(88 * root.u)
                        key: modelData.key
                        title: modelData.title
                        on: root.isOn(modelData.key)
                        onColor: modelData.key === "record" ? Style.danger : (modelData.key === "showmode" ? Style.ok : Style.neutral)
                    }
                }
            }
        }
        // The state card
        Rectangle {
            visible: !root.portrait
            x: Math.round(1540 * root.u)
            y: Math.round(130 * root.u)
            width: Math.round(716 * root.u)
            height: Math.round(548 * root.u)
            radius: Math.round(24 * root.u)
            color: Style.panel

            Column {
                x: Math.round(24 * root.u)
                y: Math.round(16 * root.u)
                spacing: Math.round(24 * root.u)

                Text {
                    color: Style.textDim
                    font.family: Style.font
                    font.pixelSize: Math.max(10, Math.round(26 * root.u))
                    font.weight: Font.DemiBold
                    text: qsTr("Estado")
                }
                Repeater {
                    model: [
                        {k: "Cutlab", v: Qt.application.version},
                        {k: qsTr("Grabación"), v: root.recording ? qsTr("grabando") : qsTr("no")},
                        {k: qsTr("Modo show"), v: Mixxx.Cutlab.showMode ? qsTr("sí") : qsTr("no")}
                    ]

                    Row {
                        required property var modelData

                        spacing: Math.round(16 * root.u)

                        Text {
                            width: Math.round(176 * root.u)
                            color: Style.textSecondary
                            font.family: Style.font
                            font.pixelSize: Math.max(11, Math.round(28 * root.u))
                            text: parent.modelData.k
                        }
                        Text {
                            color: Style.text
                            font.family: Style.font
                            font.pixelSize: Math.max(11, Math.round(28 * root.u))
                            text: parent.modelData.v
                        }
                    }
                }
            }
        }
        // Upright: the same sections one under the other, two buttons a row
        Column {
            visible: root.portrait
            x: Math.round(60 * root.u)
            y: Math.round(130 * root.u)
            width: Math.round(640 * root.u)
            spacing: Math.round(10 * root.u)

            Repeater {
                model: root.portrait ? root.sections : []

                Column {
                    id: pSection

                    required property var modelData

                    width: parent.width
                    spacing: Math.round(6 * root.u)

                    Text {
                        color: Style.textDim
                        font.family: Style.font
                        font.pixelSize: Math.max(10, Math.round(22 * root.u))
                        font.weight: Font.DemiBold
                        text: pSection.modelData.label
                    }
                    Grid {
                        columns: pSection.modelData.cols === 1 ? 1 : 2
                        spacing: root.colGap

                        Repeater {
                            model: pSection.modelData.items

                            MenuButton {
                                required property var modelData

                                width: (pSection.width - (parent.columns - 1) * root.colGap) / parent.columns
                                height: 50
                                key: modelData.key
                                title: modelData.title
                                on: root.isOn(modelData.key)
                                onColor: modelData.key === "record" ? Style.danger : (modelData.key === "showmode" ? Style.ok : Style.neutral)
                            }
                        }
                    }
                }
            }
        }
    }
}
