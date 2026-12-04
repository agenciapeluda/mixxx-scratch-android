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
    property bool quantize: false
    property bool stemsAuto: false
    property bool diagnostics: false
    // Upright there is no extended waveform: it is horizontal
    property bool portrait: false
    // The item lit by the knob, by its key ("" none)
    property int current: -1
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.9: sideways on the phone the menu follows the grid of the
    // main screen (891 x 412 dp scaled): it covers everything under the
    // header, in rows of 62 + 7. dp = the scale (screen width / 891).
    // Auto DJ and quantize are on the main screen; diagnostics and the log
    // live in Ajustes > Soporte.
    property bool grid: false
    property real dp: 1
    property real headerHeight: 56
    // 1.33.30: vertical scale of the rows; on a tablet the menu stretches to
    // the whole screen height (AI-generated, Claude)
    property real vdp: dp
    readonly property var gridOrder: ["library", "folders", "settings", "record", "showmode", "pads", "stems", "wave_vertical", "wave_horizontal", "wave_extended", "look_dial", "look_platter", "zoom_out", "zoom_in"]
    // [AI-generated text, Claude (Anthropic) — end]

    // Every item in the order the knob walks them
    // Cutlab 1.32.1: the show mode in the quick row, the rest in the order
    // they are on screen
    readonly property var order: root.grid ? root.gridOrder : ["record", "autodj", "quantize", "showmode", "wave_vertical", "wave_horizontal"].concat(root.portrait ? [] : ["wave_extended"]).concat(["look_dial", "look_platter", "zoom_out", "zoom_in", "library", "folders", "pads", "stems", "diagnostics", "sharelog", "settings"])
    readonly property string currentKey: current >= 0 ? order[current] : ""
    // These stay open after a tap: they are toggles or looks
    readonly property var stays: ["quantize", "wave_vertical", "wave_horizontal", "wave_extended", "look_dial", "look_platter", "zoom_out", "zoom_in", "stems", "diagnostics"]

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
    // [AI-generated text, Claude (Anthropic) — start]
    // Grid: under the header, the whole width, not modal (the header and its
    // mark stay live: the mark closes the menu again)
    x: root.grid ? 0 : ((parent ? parent.width : 0) - width) / 2
    y: root.grid ? root.headerHeight : ((parent ? parent.height : 0) - height) / 2
    width: root.grid ? (parent ? parent.width : 891) : Math.min(parent ? parent.width - 24 : 660, 660)
    height: root.grid ? (parent ? parent.height - root.headerHeight : 356) : Math.min(parent ? parent.height - 24 : 400, content.implicitHeight + topPadding + bottomPadding)
    modal: !root.grid
    closePolicy: root.grid ? Popup.CloseOnEscape : (Popup.CloseOnEscape | Popup.CloseOnPressOutside)
    // [AI-generated text, Claude (Anthropic) — end]
    focus: true
    padding: root.grid ? 0 : Style.spaceLg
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
        color: root.grid ? "#0b0b14" : Style.panel
        radius: root.grid ? 0 : Style.radiusSheet
        border.width: root.grid ? 0 : 1
        border.color: Qt.rgba(1, 1, 1, 0.08)

        // Grid: a tap on the empty ground closes
        MouseArea {
            anchors.fill: parent
            enabled: root.grid
            onClicked: root.close()
        }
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

        radius: Style.radiusControl
        readonly property bool plain: onColor === Style.neutral
        color: buttonMouse.pressed ? Style.buttonPressed : (on ? (plain ? Style.activeFill : Qt.rgba(onColor.r, onColor.g, onColor.b, 0.22)) : Style.raised)
        border.width: root.currentKey === key ? 2 : (on ? 2 : 1)
        border.color: root.currentKey === key ? Style.text : (on ? (plain ? Style.activeBorder : onColor) : Style.buttonBorder)

        Row {
            anchors.centerIn: parent
            spacing: Style.spaceXs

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
                width: button.textRoom - spacingFix

                readonly property real spacingFix: button.icon !== "" ? Style.spaceXs : 0

                Text {
                    // A fixed room: with the natural width the text never
                    // shrank (Grabar, Auto DJ ran over the next button)
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    // Shrinks to fit instead of cutting the word ("Quan...")
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 9
                    color: Style.text
                    font.family: Style.font
                    font.pixelSize: Style.textBody
                    font.weight: Style.weightBold
                    text: button.title
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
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

    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.32.1: one grid for the whole menu. Every row has the same
    // label column on the left and the same area for its buttons, so the
    // buttons of all rows start and end at the same place.
    // [AI-generated text, Claude (Anthropic) — end]
    readonly property real labelWidth: content.width > 520 ? 86 : 64
    readonly property real gap: 8
    readonly property real area: content.width - root.labelWidth - root.gap
    function cell(count) {
        return (root.area - root.gap * (count - 1)) / count;
    }

    component RowLabel: Text {
        width: root.labelWidth
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        color: Style.textSecondary
        font.family: Style.font
        font.pixelSize: Style.textLabel
        font.weight: Style.weightStrong
        font.letterSpacing: 0.8
        elide: Text.ElideRight
    }

    contentItem: Item {
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.9: the grid menu (sideways on the phone)
    Item {
        id: gridMenu

        anchors.fill: parent
        visible: root.grid

        function gu(v) {
            return v * root.dp;
        }
        // Rows: y of row i under the header (row 0 starts 7 under it)
        function vgu(v) {
            return v * root.vdp;
        }
        function rowY(i) {
            return vgu(7 + i * 69);
        }
        // Columns: three symmetric blocks or four pairs of pads
        readonly property var tri: [[85, 330], [337, 554], [561, 806]]
        readonly property var quad: [[85, 246], [253, 414], [477, 638], [645, 806]]

        component SideLabel: Item {
            property int row: 0
            property int rows: 1
            property string text: ""

            x: gridMenu.gu(30)
            y: gridMenu.rowY(row)
            width: gridMenu.gu(48)
            height: gridMenu.vgu(62 * rows + 7 * (rows - 1))

            Text {
                anchors.centerIn: parent
                rotation: -90
                color: "#8b8da6"
                font.family: Style.font
                font.pixelSize: 8
                font.weight: Font.Bold
                font.letterSpacing: 0.7
                text: parent.text
            }
        }

        // A cell of the grid menu. look: "" plain, "global" (white),
        // "alert" (red), "tab" (violet outline), "accent" (Ajustes)
        component GridButton: Rectangle {
            id: cell

            property string key: ""
            property var span: [0, 0]
            property int row: 0
            property int rows: 1
            property string title: ""
            property string sub: ""
            property string icon: ""
            property string look: ""
            property bool big: false
            property bool dot: false

            readonly property color ink: look === "global" ? "#14152a" : (look === "tab" ? "#8f84f5" : "#ffffff")

            x: gridMenu.gu(span[0])
            y: gridMenu.rowY(row)
            width: gridMenu.gu(span[1] - span[0])
            height: gridMenu.vgu(62 * rows + 7 * (rows - 1))
            radius: gridMenu.gu(9)
            scale: cellMouse.pressed ? 0.96 : 1
            color: look === "global" ? "#e8e9f2" : look === "alert" ? Qt.rgba(0.878, 0.282, 0.361, 0.67) : look === "tab" ? Qt.rgba(0.561, 0.518, 0.961, 0.2) : look === "accent" ? "#5d5cf0" : (cellMouse.pressed ? Style.buttonPressed : Style.button)
            border.width: root.currentKey === key ? 2 : (look === "" ? 1 : 2)
            border.color: root.currentKey === key ? Style.text : look === "global" ? "#ffffff" : look === "alert" ? "#e0485c" : look === "tab" ? "#8f84f5" : look === "accent" ? "#7f7ef7" : Style.buttonBorder

            Column {
                anchors.centerIn: parent
                spacing: cell.big ? 6 : 3

                Image {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: cell.icon !== ""
                    width: cell.key === "settings" ? 30 : 22
                    height: width
                    source: cell.icon !== "" ? `icons/${cell.icon}.svg` : ""
                    sourceSize.width: 60
                    sourceSize.height: 60
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 7

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: cell.dot
                        width: 8
                        height: 8
                        radius: 4
                        color: cell.look === "alert" ? "#ffffff" : "#e0485c"
                    }
                    Text {
                        color: cell.ink
                        font.family: Style.font
                        font.pixelSize: cell.big ? 18 : 13
                        font.weight: Font.Bold
                        text: cell.title
                    }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: cell.sub !== ""
                    opacity: 0.65
                    color: cell.ink
                    font.family: Style.font
                    font.pixelSize: cell.big ? 9 : 8
                    font.weight: Font.Medium
                    font.letterSpacing: 0.4
                    text: cell.sub
                }
            }
            MouseArea {
                id: cellMouse

                anchors.fill: parent
                onClicked: root.pick(cell.key)
            }
        }

        // 1-2 · IR A (double height)
        SideLabel {
            row: 0
            rows: 2
            text: qsTr("IR A")
        }
        GridButton {
            key: "library"
            span: gridMenu.tri[0]
            rows: 2
            big: true
            icon: "library"
            title: qsTr("BIBLIOTECA")
            sub: qsTr("COLA Y LISTAS")
        }
        GridButton {
            key: "folders"
            span: gridMenu.tri[1]
            rows: 2
            big: true
            icon: "folder"
            title: qsTr("CARPETAS")
            sub: qsTr("TU MÚSICA")
        }
        GridButton {
            key: "settings"
            span: gridMenu.tri[2]
            rows: 2
            big: true
            look: "accent"
            icon: "settings"
            title: qsTr("AJUSTES")
            sub: qsTr("SONIDO · LATENCIA · DVS · SOPORTE")
        }
        // 3 · SESIÓN: global switches (white) and record (red)
        SideLabel {
            row: 2
            text: qsTr("SESIÓN")
        }
        GridButton {
            key: "record"
            span: gridMenu.quad[0]
            row: 2
            dot: true
            look: root.recording ? "alert" : ""
            title: root.recording ? qsTr("GRABANDO") : qsTr("GRABAR")
        }
        GridButton {
            key: "showmode"
            span: gridMenu.quad[1]
            row: 2
            look: Mixxx.Cutlab.showMode ? "global" : ""
            title: qsTr("MODO SHOW")
            sub: Mixxx.Cutlab.showMode ? qsTr("SIN AVISOS · PANTALLA FIJA") : qsTr("APAGADO")
        }
        GridButton {
            key: "pads"
            span: gridMenu.quad[2]
            row: 2
            look: !root.padsHidden ? "global" : ""
            title: qsTr("PADS")
            sub: root.padsHidden ? qsTr("OCULTOS") : qsTr("A LA VISTA")
        }
        GridButton {
            key: "stems"
            span: gridMenu.quad[3]
            row: 2
            look: root.stemsAuto ? "global" : ""
            title: qsTr("STEMS SOLOS")
            sub: root.stemsAuto ? qsTr("PRENDIDO") : qsTr("APAGADO")
        }
        // 4 · VISTA (one of three)
        SideLabel {
            row: 3
            text: qsTr("VISTA")
        }
        Repeater {
            model: [
                {key: "wave_vertical", title: qsTr("VERTICAL")},
                {key: "wave_horizontal", title: qsTr("HORIZONTAL")},
                {key: "wave_extended", title: qsTr("EXTENDIDA")}
            ]

            GridButton {
                required property var modelData
                required property int index

                key: modelData.key
                span: gridMenu.tri[index]
                row: 3
                look: root.waveMode === modelData.key.substring(5) ? "tab" : ""
                title: modelData.title
            }
        }
        // 5 · PLATO
        SideLabel {
            row: 4
            text: qsTr("PLATO")
        }
        GridButton {
            key: "look_dial"
            span: gridMenu.quad[0]
            row: 4
            look: root.deckLook === "dial" ? "tab" : ""
            title: qsTr("DIAL")
        }
        GridButton {
            key: "look_platter"
            span: gridMenu.quad[1]
            row: 4
            look: root.deckLook === "platter" ? "tab" : ""
            title: qsTr("BANDEJA")
        }
        Mixxx.ControlProxy {
            id: waveZoom

            group: "[Channel1]"
            key: "waveform_zoom"
        }
        GridButton {
            key: "zoom_out"
            span: gridMenu.quad[2]
            row: 4
            title: qsTr("ZOOM −")
            sub: qsTr("NIVEL %1").arg(Math.round(waveZoom.value))
        }
        GridButton {
            key: "zoom_in"
            span: gridMenu.quad[3]
            row: 4
            title: qsTr("ZOOM +")
            sub: qsTr("NIVEL %1").arg(Math.round(waveZoom.value))
        }
    }
    // [AI-generated text, Claude (Anthropic) — end]

    Flickable {
        anchors.fill: parent
        visible: !root.grid
        clip: true
        contentWidth: width
        contentHeight: content.implicitHeight
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: content

            width: parent.width
            spacing: Style.spaceMd

            // The mark
            Row {
                height: 34
                spacing: Style.spaceSm

                Image {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 28
                    height: 28
                    source: root.recording ? "icons/cutlab_mark_rec.svg" : "icons/cutlab_mark.svg"
                    sourceSize.width: 96
                    sourceSize.height: 96
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    color: Style.text
                    font.family: Style.font
                    font.pixelSize: Style.textTitle
                    font.weight: Style.weightBold
                    font.letterSpacing: -0.6
                    text: "cutlab"
                }
            }

            // The quick toggles
            Row {
                height: 52
                spacing: root.gap

                RowLabel {
                    text: qsTr("RÁPIDO")
                }
                Repeater {
                    model: [
                        {key: "record", icon: "rec", title: root.recording ? qsTr("Grabando") : qsTr("Grabar")},
                        {key: "autodj", icon: "autodj", title: qsTr("Auto DJ")},
                        {key: "quantize", icon: "", title: qsTr("Quantize")},
                        {key: "showmode", icon: "", title: qsTr("Modo show")}
                    ]

                    MenuButton {
                        required property var modelData

                        width: root.cell(4)
                        height: 52
                        key: modelData.key
                        icon: modelData.icon
                        title: modelData.title
                        on: (modelData.key === "record" && root.recording) || (modelData.key === "quantize" && root.quantize)
                            || (modelData.key === "showmode" && Mixxx.Cutlab.showMode)
                        onColor: modelData.key === "record" ? Style.danger : (modelData.key === "showmode" ? Style.ok : Style.neutral)
                    }
                }
            }

            // The waveforms
            Row {
                height: 44
                spacing: root.gap

                RowLabel {
                    text: qsTr("ONDA")
                }
                Repeater {
                    id: waveButtons

                    model: [
                        {key: "wave_vertical", title: qsTr("Vertical")},
                        {key: "wave_horizontal", title: qsTr("Horizontal")}
                    ].concat(root.portrait ? [] : [{key: "wave_extended", title: qsTr("Extendida")}])

                    MenuButton {
                        required property var modelData

                        width: root.cell(waveButtons.count)
                        height: 44
                        key: modelData.key
                        title: modelData.title
                        on: root.waveMode === modelData.key.substring(5) || (root.portrait && root.waveMode === "extended" && modelData.key === "wave_horizontal")
                    }
                }
            }

            // The decks and the zoom
            Row {
                height: 44
                spacing: root.gap

                RowLabel {
                    text: qsTr("PLATO")
                }
                Repeater {
                    model: [
                        {key: "look_dial", title: qsTr("Dial")},
                        {key: "look_platter", title: qsTr("Bandeja")},
                        {key: "zoom_out", title: qsTr("Zoom −")},
                        {key: "zoom_in", title: qsTr("Zoom +")}
                    ]

                    MenuButton {
                        required property var modelData

                        width: root.cell(4)
                        height: 44
                        key: modelData.key
                        title: modelData.title
                        on: modelData.key.startsWith("look_") && root.deckLook === modelData.key.substring(5)
                    }
                }
            }

            // The rest
            Row {
                spacing: root.gap

                RowLabel {
                    anchors.verticalCenter: undefined
                    topPadding: 18
                    text: qsTr("APP")
                }
                // Cutlab 1.32.2: 4 columns (2 upright), Ajustes takes two
                // places so no row is left with a hole
                Flow {
                    readonly property int columns: content.width > 520 ? 4 : 2

                    width: root.area
                    spacing: root.gap

                    Repeater {
                        model: [
                            {key: "library", icon: "library", title: qsTr("Biblioteca"), detail: qsTr("Cola y listas")},
                            {key: "folders", icon: "folder", title: qsTr("Carpetas"), detail: qsTr("Tu música")},
                            {key: "pads", icon: "pads", title: qsTr("Pads"), detail: root.padsHidden ? qsTr("Ocultos") : qsTr("A la vista")},
                            {key: "stems", icon: "stems", title: qsTr("Stems solos"), detail: root.stemsAuto ? qsTr("Prendido") : qsTr("Apagado")},
                            {key: "diagnostics", icon: "list", title: qsTr("Diagnóstico"), detail: root.diagnostics ? qsTr("Visible") : qsTr("Oculto")},
                            {key: "sharelog", icon: "more", title: qsTr("Compartir log"), detail: qsTr("Para reportar fallas")},
                            {key: "settings", icon: "settings", title: qsTr("Ajustes"), detail: qsTr("Sonido, latencia, DVS")}
                        ]

                        MenuButton {
                            required property var modelData

                            width: modelData.key === "settings" ? root.cell(parent.columns) * 2 + root.gap : root.cell(parent.columns)
                            height: 56
                            key: modelData.key
                            icon: modelData.icon
                            title: modelData.title
                            detail: modelData.detail
                            on: (modelData.key === "stems" && root.stemsAuto) || (modelData.key === "diagnostics" && root.diagnostics)
                        }
                    }
                }
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                color: Style.textDim
                font.family: Style.font
                font.pixelSize: Style.textLabel
                text: qsTr("Girá BROWSE para moverte · apretalo para elegir · LOAD cierra")
            }
        }
    }
    }
}
