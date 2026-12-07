import "." as Skin
import Mixxx 1.0 as Mixxx
import QtQuick 2.12
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes
import "Theme"
import "Cutlab" as Cutlab
import "Settings" as Settings

Popup {
    id: root

    property var activeCategory: null
    property alias activeCategoryIndex: categoryList.currentIndex
    readonly property var manager: managerItem
    property alias sections: managerItem.data
    property var categoryItems: []
    // Skins can give the window their own title and colors
    property string title: qsTr("Settings")
    property color headerColor: Cutlab.Style.panel
    property color backgroundColor: Cutlab.Style.panel
    // Phone upright (narrow): one column, the list of categories first and
    // then the chosen page with a back arrow
    readonly property bool narrow: width < 720
    property bool showingPage: false
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.11: phone sideways = the grid of the prototype (891 wide)
    readonly property bool grid: width > height && height < 520 && width >= 760
    readonly property real dp: width / 891
    // 1.33.14: names and subtitles as in the prototype
    readonly property var gridSections: [[qsTr("Audio y salidas"), qsTr("Salida, auriculares, latencia")], [qsTr("Controladoras"), qsTr("DDJ-REV1, Mixtour, MIDI")], [qsTr("Bandejas (DVS)"), qsTr("Timecode, modo, señal")], [qsTr("Crossfader"), qsTr("Curva, corte, Smart Fader")], [qsTr("Biblioteca"), qsTr("Carpetas, análisis, lista")], [qsTr("Formas de onda"), qsTr("Colores, fluidez, zoom")], [qsTr("Interfaz y decks"), qsTr("Idioma, pantalla, pitch, cue")], [qsTr("Stems"), qsTr("Separar voz, batería, bajo")], [qsTr("Acerca de"), qsTr("Versión y créditos")]]
    function gu(v) {
        return v * dp;
    }
    // Every change saves itself: the page says it has changes and it is
    // saved right away (no Save / Discard bar on the grid)
    Timer {
        id: autosave

        interval: 400
        repeat: true
        running: root.visible && root.grid
        onTriggered: {
            const c = root.activeCategory;
            if (!c || typeof c.save !== "function") {
                return;
            }
            if (c.dirty === true || c.hasChanges === true) {
                c.save();
            }
        }
    }
    // [AI-generated text, Claude (Anthropic) — end]
    // Pages are as wide as the window and lay themselves out for it
    // (narrow: label on top, control under it), so nothing is scaled or
    // re-fitted after it shows: each page comes up already in place

    function updateActiveCategory() {
        root.activeCategory?.deactivated();
        if (root.categoryItems && categoryList.currentIndex >= 0 && categoryList.currentIndex < root.categoryItems.length) {
            root.activeCategory = root.categoryItems[categoryList.currentIndex];
        } else {
            root.activeCategory = null;
        }
        root.activeCategory?.activated();
    }

    function resetSearch() {
        searchSetting.active = false;
        searchInput.text = "";
        gridSearch.text = "";
        // Assigning text doesn't emit textEdited, so reset the filter too
        root.manager.search("");
        root.forceActiveFocus();
    }

    onOpened: {
        resetSearch();
        root.showingPage = false;
    }

    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    focus: true
    horizontalPadding: grid ? 0 : 8
    verticalPadding: grid ? 0 : 8

    Keys.onBackPressed: root.close()
    Keys.onEscapePressed: root.close()

    background: Rectangle {
        anchors.fill: parent
        color: root.grid ? "#06060a" : root.backgroundColor
        opacity: parent.radius < 0 ? Math.max(0.1, 1 + parent.radius / 8) : 1
        radius: root.grid ? 0 : Cutlab.Style.radiusPanel
        border.color: Cutlab.Style.divider
        border.width: root.grid ? 0 : 1
    }

    contentItem: Item {
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.11: the settings on the grid of the phone (sideways), as in
    // the prototype. Full screen. Top (0-56): back · Ajustes › section ·
    // SE GUARDA SOLO · close. Left column (30-246): search (40 high) and the
    // sections (rows of 36). Right (253-861): the page. Bottom row of the
    // pads (361, 44 high): the state and RESTABLECER LA SECCIÓN. Every change
    // is applied and saved when it is made (no Save button).
    Item {
        id: gridShell

        anchors.fill: parent
        visible: root.grid

        Rectangle {
            x: root.gu(30)
            y: -root.gu(9)
            width: parent.width - root.gu(60)
            height: root.gu(56) + root.gu(9)
            radius: root.gu(9)
            color: Cutlab.Style.panel

            Row {
                anchors.left: parent.left
                anchors.leftMargin: 4
                anchors.bottom: parent.bottom
                anchors.bottomMargin: (root.gu(56) - height) / 2
                height: root.gu(40)
                spacing: 12

                Cutlab.CLButton {
                    width: root.gu(48)
                    height: parent.height
                    radius: root.gu(9)
                    text: "‹"
                    fontSize: 18
                    onClicked: root.close()
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    color: "#ffffff"
                    font.family: Cutlab.Style.font
                    font.pixelSize: 16
                    font.weight: Font.ExtraBold
                    text: qsTr("Ajustes")
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    color: "#8b8da6"
                    font.family: Cutlab.Style.font
                    font.pixelSize: 13
                    text: "› " + (root.gridSections[categoryList.currentIndex] ? root.gridSections[categoryList.currentIndex][0] : "")
                }
            }
            Row {
                anchors.right: parent.right
                anchors.rightMargin: 4
                anchors.bottom: parent.bottom
                anchors.bottomMargin: (root.gu(56) - height) / 2
                height: root.gu(40)
                spacing: 14

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    color: "#5fd38a"
                    font.family: Cutlab.Style.font
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    font.letterSpacing: 0.4
                    text: qsTr("✓ SE GUARDA SOLO")
                }
                Cutlab.CLButton {
                    width: root.gu(48)
                    height: parent.height
                    radius: root.gu(9)
                    text: "✕"
                    fontSize: 16
                    onClicked: root.close()
                }
            }
        }

        // Search
        Rectangle {
            x: root.gu(30)
            y: root.gu(63)
            width: root.gu(216)
            height: root.gu(40)
            radius: root.gu(9)
            color: "#171828"
            border.width: 1
            border.color: gridSearch.activeFocus ? "#8f84f5" : "#262842"

            Image {
                id: gridSearchIcon

                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                width: 15
                height: 15
                source: "Cutlab/icons/search.svg"
                sourceSize.width: 48
                sourceSize.height: 48
                opacity: 0.6
            }
            Text {
                anchors.left: gridSearchIcon.right
                anchors.leftMargin: 9
                anchors.verticalCenter: parent.verticalCenter
                visible: gridSearch.text.length === 0
                color: "#7c7f98"
                font.family: Cutlab.Style.font
                font.pixelSize: 13
                text: qsTr("Buscar un ajuste")
            }
            TextInput {
                id: gridSearch

                anchors.left: gridSearchIcon.right
                anchors.leftMargin: 9
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                clip: true
                color: "#ffffff"
                font.family: Cutlab.Style.font
                font.pixelSize: 13
                onTextEdited: root.manager.search(text)
            }
        }

        // The sections (or what the search found)
        Rectangle {
            x: root.gu(30)
            y: root.gu(110)
            width: root.gu(216)
            height: parent.height - root.gu(110) - root.gu(7)
            radius: root.gu(9)
            color: Cutlab.Style.panel
            clip: true

            Column {
                anchors.fill: parent
                anchors.margins: 5
                visible: gridSearch.text.length === 0

                Repeater {
                    model: root.gridSections

                    Rectangle {
                        required property int index
                        required property var modelData
                        readonly property bool on: categoryList.currentIndex === index

                        width: parent.width
                        height: root.gu(36)
                        radius: 7
                        color: on ? Qt.rgba(0.561, 0.518, 0.961, 0.18) : (sectionMouse.pressed ? Cutlab.Style.buttonPressed : "transparent")

                        Rectangle {
                            visible: parent.on
                            width: 3
                            height: parent.height
                            radius: 1.5
                            color: "#8f84f5"
                        }
                        Column {
                            anchors.left: parent.left
                            anchors.leftMargin: 9
                            anchors.right: parent.right
                            anchors.rightMargin: 6
                            anchors.verticalCenter: parent.verticalCenter

                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                color: parent.parent.on ? "#ffffff" : "#c9cbe0"
                                font.family: Cutlab.Style.font
                                font.pixelSize: 12
                                font.weight: parent.parent.on ? Font.ExtraBold : Font.DemiBold
                                text: parent.parent.modelData[0]
                            }
                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                color: "#7c7f98"
                                font.family: Cutlab.Style.font
                                font.pixelSize: 9
                                text: parent.parent.modelData[1]
                            }
                        }
                        MouseArea {
                            id: sectionMouse

                            anchors.fill: parent
                            onClicked: categoryList.currentIndex = parent.index
                        }
                    }
                }
            }
            ListView {
                anchors.fill: parent
                anchors.margins: 5
                visible: gridSearch.text.length > 0
                clip: true
                spacing: 2
                model: gridSearch.text.length > 0 ? root.manager.model : null

                delegate: Rectangle {
                    required property var display
                    required property var toolTip
                    required property var whatsThis

                    width: ListView.view.width
                    height: root.gu(36)
                    radius: 7
                    color: resultMouse.pressed ? Cutlab.Style.buttonPressed : "transparent"

                    Column {
                        anchors.left: parent.left
                        anchors.leftMargin: 9
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            color: "#ffffff"
                            font.family: Cutlab.Style.font
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            text: display
                        }
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            color: "#7c7f98"
                            font.family: Cutlab.Style.font
                            font.pixelSize: 9
                            text: whatsThis
                        }
                    }
                    MouseArea {
                        id: resultMouse

                        anchors.fill: parent
                        onClicked: {
                            for (let setting of toolTip) {
                                setting.activated();
                            }
                        }
                    }
                }
            }
        }

        // The page
        Rectangle {
            x: root.gu(253)
            y: root.gu(63)
            width: parent.width - root.gu(253) - root.gu(30)
            height: root.gu(361 - 7 - 63)
            radius: root.gu(9)
            color: Cutlab.Style.panel

            Item {
                id: gridContent

                anchors.fill: parent
                anchors.margins: 6
            }
        }

        // The bottom row: the state and the reset of the section
        Rectangle {
            x: root.gu(253)
            y: root.gu(361)
            width: parent.width - root.gu(253) - root.gu(30) - (resetButton.visible ? root.gu(207) : 0)
            height: root.gu(44)
            radius: root.gu(9)
            color: "#0e0f1a"
            border.width: 1
            border.color: "#262842"

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 14
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight
                color: "#8b8da6"
                font.family: Cutlab.Style.font
                font.pixelSize: 11
                textFormat: Text.StyledText
                text: "<font color='#5fd38a'><b>✓</b></font>  " + qsTr("Cada cambio se aplica al tocarlo.") + (categoryList.currentIndex === 5 ? " " + qsTr("Las ondas se redibujan al instante.") : "")
            }
        }
        Cutlab.CLButton {
            id: resetButton

            visible: !!root.activeCategory && typeof root.activeCategory.reset === "function"
            x: parent.width - root.gu(30) - width
            y: root.gu(361)
            width: root.gu(200)
            height: root.gu(44)
            radius: root.gu(9)
            text: qsTr("↺ RESTABLECER LA SECCIÓN")
            fontSize: 11
            fontWeight: Font.ExtraBold
            textColor: "#e0485c"
            onClicked: {
                root.activeCategory.reset();
                autosave.restart();
            }
        }
    }
    // [AI-generated text, Claude (Anthropic) — end]

    ColumnLayout {
        id: classicShell

        // [AI-generated text, Claude (Anthropic) — start]
        // Cutlab 1.33.16: on the grid this same column sits in the page box
        // (only its pages show). 1.33.11 moved the pages column into the box
        // with a parent binding while the popup was built; the app no longer
        // started. Nothing is reparented now.
        x: root.grid ? root.gu(253) + 6 : 0
        y: root.grid ? root.gu(63) + 6 : 0
        width: root.grid ? parent.width - root.gu(253 + 30) - 12 : parent.width
        height: root.grid ? root.gu(361 - 7 - 63) - 12 : parent.height
        // [AI-generated text, Claude (Anthropic) — end]
        spacing: 6

        // Top navigation bar with Back / Title / Close button
        Rectangle {
            visible: !root.grid
            Layout.fillWidth: true
            Layout.preferredHeight: 52
            color: root.headerColor
            radius: 6

            RowLayout {
                anchors.fill: parent
                anchors.margins: 4

                // Back: to the categories when a page fills the screen,
                // otherwise closes the settings
                Item {
                    id: backButton

                    Layout.preferredHeight: 44
                    Layout.preferredWidth: 52

                    Image {
                        anchors.centerIn: parent
                        width: 20
                        height: 20
                        source: "Cutlab/icons/back.svg"
                        sourceSize.width: 48
                        sourceSize.height: 48
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (root.narrow && root.showingPage) {
                                root.showingPage = false;
                            } else {
                                root.close();
                            }
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    color: Cutlab.Style.white
                    font.weight: Font.Medium
                    font.pixelSize: 16
                    elide: Text.ElideRight
                    text: root.narrow && root.showingPage && root.activeCategory ? root.activeCategory.label : root.title
                }

                Item {
                    Layout.preferredWidth: 52
                    Layout.preferredHeight: 44
                    visible: !root.narrow

                    Image {
                        anchors.centerIn: parent
                        width: 18
                        height: 18
                        source: "Cutlab/icons/close.svg"
                        sourceSize.width: 48
                        sourceSize.height: 48
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: root.close()
                    }
                }
            }
        }

        RowLayout {
            id: classicRow

            Layout.fillHeight: true
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 6

            // Left Sidebar: Categories
            Rectangle {
                Layout.fillHeight: true
                Layout.fillWidth: root.narrow
                Layout.preferredWidth: root.narrow ? parent.width : Math.min(240, Math.max(170, Math.floor(parent.width * 0.24)))
                visible: !root.grid && (!root.narrow || !root.showingPage)
                border.color: "transparent"
                color: Cutlab.Style.panel
                radius: Cutlab.Style.radiusPanel

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 4
                    spacing: 4

                    Rectangle {
                        id: searchSetting

                        property bool active: false
                        property alias input: searchInput

                        Layout.fillWidth: true
                        color: Cutlab.Style.raised
                        height: 44
                        radius: Cutlab.Style.radiusControl
                        border.width: active ? 2 : 1
                        border.color: active ? Cutlab.Style.activeBorder : Cutlab.Style.buttonBorder

                        Image {
                            id: searchIcon

                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: 18
                            height: 18
                            source: "Cutlab/icons/search.svg"
                            sourceSize.width: 48
                            sourceSize.height: 48
                            opacity: 0.7
                        }
                        Text {
                            id: searchInputPlaceholder
                            anchors.left: searchIcon.right
                            anchors.leftMargin: 8
                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            elide: Text.ElideRight
                            color: Cutlab.Style.textDim
                            font.pixelSize: 13
                            text: qsTr("Search settings...")
                            visible: !parent.active && searchInput.text.length === 0
                        }

                        TextInput {
                            id: searchInput
                            focus: false
                            activeFocusOnTab: false
                            anchors.left: searchIcon.right
                            anchors.right: clearSearchBtn.visible ? clearSearchBtn.left : parent.right
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            clip: true
                            color: Theme.white
                            font.pixelSize: 13
                            visible: parent.active || text.length > 0

                            onTextEdited: {
                                root.manager.search(text);
                            }
                        }

                        Item {
                            id: clearSearchBtn
                            anchors.right: parent.right
                            anchors.rightMargin: 4
                            anchors.verticalCenter: parent.verticalCenter
                            width: 36
                            height: 36
                            visible: parent.active || searchInput.text.length > 0

                            Image {
                                anchors.centerIn: parent
                                width: 14
                                height: 14
                                source: "Cutlab/icons/close.svg"
                                sourceSize.width: 48
                                sourceSize.height: 48
                                opacity: 0.8
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    root.resetSearch();
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            visible: !searchSetting.active && searchInput.text.length === 0
                            onClicked: {
                                searchSetting.active = true;
                                searchInput.forceActiveFocus();
                            }
                        }
                    }

                    ListView {
                        id: categoryList

                        Layout.fillHeight: true
                        Layout.fillWidth: true
                        clip: true
                        currentIndex: 0
                        focus: true
                        model: sectionProperties
                        visible: !searchSetting.active
                        spacing: 4

                        delegate: Rectangle {
                            id: categoryDelegate
                            required property int index
                            required property string label
                            required property string iconGlyph
                            required property string subtext

                            readonly property bool isSelected: ListView.isCurrentItem

                            color: isSelected && !root.narrow ? Cutlab.Style.activeFill : (tapArea.pressed ? Cutlab.Style.buttonPressed : "transparent")
                            border.width: isSelected && !root.narrow ? 2 : 0
                            border.color: Cutlab.Style.activeBorder
                            height: 54
                            radius: Cutlab.Style.radiusControl
                            width: ListView.view.width

                            // Accent bar of the selected category
                            Rectangle {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                width: 3
                                height: 22
                                radius: 1.5
                                color: Cutlab.Style.neutral
                                visible: false
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 14
                                anchors.rightMargin: 8
                                spacing: 10

                                Text {
                                    visible: iconGlyph !== ""
                                    color: categoryDelegate.isSelected ? Cutlab.Style.white : Cutlab.Style.textSecondary
                                    font.pixelSize: 18
                                    text: iconGlyph
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        Layout.fillWidth: true
                                        color: categoryDelegate.isSelected && !root.narrow ? Cutlab.Style.white : Cutlab.Style.text
                                        elide: Text.ElideRight
                                        font.weight: categoryDelegate.isSelected && !root.narrow ? Font.Medium : Font.Normal
                                        font.pixelSize: 13
                                        text: qsTr(label)
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        color: Cutlab.Style.textSecondary
                                        elide: Text.ElideRight
                                        font.pixelSize: 10
                                        text: qsTr(subtext)
                                    }
                                }

                                Image {
                                    Layout.preferredWidth: 14
                                    Layout.preferredHeight: 14
                                    source: "Cutlab/icons/chevron_right.svg"
                                    sourceSize.width: 32
                                    sourceSize.height: 32
                                    opacity: 0.6
                                    visible: root.narrow
                                }
                            }

                            MouseArea {
                                id: tapArea
                                anchors.fill: parent
                                onClicked: {
                                    categoryList.currentIndex = index;
                                    root.showingPage = true;
                                }
                            }
                        }
                    }

                    ListView {
                        id: settingResultList

                        Layout.fillHeight: true
                        Layout.fillWidth: true
                        clip: true
                        focus: true
                        model: root.manager.model
                        visible: searchSetting.active
                        spacing: 2

                        delegate: Rectangle {
                            required property var display
                            required property int index
                            required property var toolTip
                            required property var whatsThis

                            color: Theme.darkGray2
                            height: 42
                            radius: 4
                            width: ListView.view.width

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 4
                                spacing: 1

                                Text {
                                    Layout.fillWidth: true
                                    color: Theme.white
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                    text: searchSetting.input.text ? display.replace(searchSetting.input.text, `<b>${searchSetting.input.text}</b>`) : display
                                    textFormat: Text.RichText
                                    elide: Text.ElideRight
                                }
                                Text {
                                    Layout.fillWidth: true
                                    color: Theme.midGray
                                    font.pixelSize: 10
                                    text: searchSetting.input.text ? whatsThis.replace(searchSetting.input.text, `<b>${searchSetting.input.text}</b>`) : whatsThis
                                    textFormat: Text.RichText
                                    elide: Text.ElideRight
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    for (let setting of toolTip) {
                                        setting.activated();
                                    }
                                    searchSetting.active = false;
                                }
                            }
                        }
                    }
                }
            }

            // Right Content Area: Tabs + Category Page
            ColumnLayout {
                id: rightColumn

                Layout.fillHeight: true
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                visible: root.grid || !root.narrow || root.showingPage
                spacing: 4

                Rectangle {
                    id: tabBar

                    readonly property int selectedIndex: root.activeCategory?.selectedIndex ?? 0
                    readonly property var tabs: root.activeCategory?.tabs ?? []

                    Layout.fillWidth: true
                    Layout.preferredHeight: 34
                    color: Cutlab.Style.raised
                    radius: Cutlab.Style.radiusControl
                    border.color: Cutlab.Style.buttonBorder
                    border.width: 1
                    visible: tabs && tabs.length > 0

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 3
                        spacing: 6

                        Repeater {
                            model: tabBar.tabs

                            Skin.Button {
                                required property int index
                                required property string modelData

                                Layout.alignment: Qt.AlignHCenter
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                Layout.preferredHeight: 28
                                Layout.preferredWidth: Math.floor(parent.width / tabBar.tabs.length)
                                checked: tabBar.selectedIndex === index
                                text: modelData

                                onClicked: {
                                    if (root.activeCategory?.selectedIndex !== undefined) {
                                        root.activeCategory.selectedIndex = index;
                                    }
                                }
                            }
                        }
                    }
                }

                Mixxx.SettingParameterManager {
                    id: managerItem

                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.leftMargin: root.narrow || root.grid ? 0 : 6
                    clip: true

                    Settings.SoundHardware {
                        id: soundHardwareSection
                        x: 0
                        y: 0
                        width: managerItem.width
                        height: managerItem.height
                        visible: categoryList.currentIndex === 0
                        enabled: visible
                        gridShell: root.grid
                    }

                    Settings.Controller {
                        id: controllerSection
                        x: 0
                        y: 0
                        width: managerItem.width
                        height: managerItem.height
                        visible: categoryList.currentIndex === 1
                        enabled: visible
                        gridShell: root.grid
                    }

                    Settings.Turntables {
                        id: turntablesSection
                        x: 0
                        y: 0
                        width: managerItem.width
                        height: managerItem.height
                        visible: categoryList.currentIndex === 2
                        enabled: visible
                        gridShell: root.grid
                    }

                    Settings.Crossfader {
                        id: crossfaderSection
                        x: 0
                        y: 0
                        width: managerItem.width
                        height: managerItem.height
                        visible: categoryList.currentIndex === 3
                        enabled: visible
                        gridShell: root.grid
                    }

                    Settings.Library {
                        id: librarySection
                        x: 0
                        y: 0
                        width: managerItem.width
                        height: managerItem.height
                        visible: categoryList.currentIndex === 4
                        enabled: visible
                        gridShell: root.grid
                    }

                    Settings.Waveform {
                        id: waveformSection
                        x: 0
                        y: 0
                        width: managerItem.width
                        height: managerItem.height
                        visible: categoryList.currentIndex === 5
                        enabled: visible
                        gridShell: root.grid
                    }

                    Settings.Interface {
                        id: interfaceSection
                        x: 0
                        y: 0
                        width: managerItem.width
                        height: managerItem.height
                        visible: categoryList.currentIndex === 6
                        enabled: visible
                        gridShell: root.grid
                    }

                    Settings.Stems {
                        id: stemsSection
                        x: 0
                        y: 0
                        width: managerItem.width
                        height: managerItem.height
                        visible: categoryList.currentIndex === 7
                        enabled: visible
                        gridShell: root.grid
                    }

                    Settings.About {
                        id: aboutSection
                        x: 0
                        y: 0
                        width: managerItem.width
                        height: managerItem.height
                        visible: categoryList.currentIndex === 8
                        enabled: visible
                        gridShell: root.grid
                    }

                    Component.onCompleted: {
                        root.categoryItems = [
                            soundHardwareSection,
                            controllerSection,
                            turntablesSection,
                            crossfaderSection,
                            librarySection,
                            waveformSection,
                            interfaceSection,
                            stemsSection,
                            aboutSection
                        ];
                        soundHardwareSection.activated.connect(function() { categoryList.currentIndex = 0; });
                        controllerSection.activated.connect(function() { categoryList.currentIndex = 1; });
                        controllerSection.requestNavigateToAudio.connect(function() { categoryList.currentIndex = 0; });
                        turntablesSection.activated.connect(function() { categoryList.currentIndex = 2; });
                        crossfaderSection.activated.connect(function() { categoryList.currentIndex = 3; });
                        librarySection.activated.connect(function() { categoryList.currentIndex = 4; });
                        waveformSection.activated.connect(function() { categoryList.currentIndex = 5; });
                        interfaceSection.activated.connect(function() { categoryList.currentIndex = 6; });
                        stemsSection.activated.connect(function() { categoryList.currentIndex = 7; });
                        aboutSection.activated.connect(function() { categoryList.currentIndex = 8; });
                        root.updateActiveCategory();
                    }
                }
            }
        }
    }
    }

    onActiveCategoryIndexChanged: updateActiveCategory()
    onSectionsChanged: updateActiveCategory()

    ListModel {
        id: sectionProperties

        ListElement {
            label: QT_TR_NOOP("Audio & Outputs")
            iconGlyph: ""
            subtext: QT_TR_NOOP("Main, Headphones, Latency")
        }
        ListElement {
            label: QT_TR_NOOP("DJ Controllers")
            iconGlyph: ""
            subtext: "MIDI / HID USB"
        }
        ListElement {
            label: QT_TR_NOOP("Turntables (DVS)")
            iconGlyph: ""
            subtext: QT_TR_NOOP("DVS timecode, mode, signal")
        }
        ListElement {
            label: QT_TR_NOOP("Crossfader")
            iconGlyph: ""
            subtext: QT_TR_NOOP("Curve, cut, Smart Fader")
        }
        ListElement {
            label: QT_TR_NOOP("Music Library")
            iconGlyph: ""
            subtext: QT_TR_NOOP("Folders, Track scanning")
        }
        ListElement {
            label: QT_TR_NOOP("Waveforms")
            iconGlyph: ""
            subtext: QT_TR_NOOP("FPS, RGB/HSV colors, Zoom")
        }
        ListElement {
            label: QT_TR_NOOP("Interface")
            iconGlyph: ""
            subtext: QT_TR_NOOP("Theme, Decks, Display")
        }
        ListElement {
            label: QT_TR_NOOP("Stems")
            iconGlyph: ""
            subtext: QT_TR_NOOP("Drums, bass, vocals with AI")
        }
        ListElement {
            label: QT_TR_NOOP("About")
            iconGlyph: ""
            subtext: QT_TR_NOOP("Version, updates & credits")
        }
    }
}
