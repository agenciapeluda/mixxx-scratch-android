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
    horizontalPadding: 8
    verticalPadding: 8

    Keys.onBackPressed: root.close()
    Keys.onEscapePressed: root.close()

    background: Rectangle {
        anchors.fill: parent
        color: root.backgroundColor
        opacity: parent.radius < 0 ? Math.max(0.1, 1 + parent.radius / 8) : 1
        radius: Cutlab.Style.radiusPanel
        border.color: Cutlab.Style.divider
        border.width: 1
    }

    contentItem: ColumnLayout {
        anchors.fill: parent
        spacing: 6

        // Top navigation bar with Back / Title / Close button
        Rectangle {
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
            Layout.fillHeight: true
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 6

            // Left Sidebar: Categories
            Rectangle {
                Layout.fillHeight: true
                Layout.fillWidth: root.narrow
                Layout.preferredWidth: root.narrow ? parent.width : Math.min(240, Math.max(170, Math.floor(parent.width * 0.24)))
                visible: !root.narrow || !root.showingPage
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
                Layout.fillHeight: true
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                visible: !root.narrow || root.showingPage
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
                    Layout.leftMargin: root.narrow ? 0 : 6
                    clip: true

                    Settings.SoundHardware {
                        id: soundHardwareSection
                        x: 0
                        y: 0
                        width: managerItem.width
                        height: managerItem.height
                        visible: categoryList.currentIndex === 0
                        enabled: visible
                    }

                    Settings.Controller {
                        id: controllerSection
                        x: 0
                        y: 0
                        width: managerItem.width
                        height: managerItem.height
                        visible: categoryList.currentIndex === 1
                        enabled: visible
                    }

                    Settings.Turntables {
                        id: turntablesSection
                        x: 0
                        y: 0
                        width: managerItem.width
                        height: managerItem.height
                        visible: categoryList.currentIndex === 2
                        enabled: visible
                    }

                    Settings.Library {
                        id: librarySection
                        x: 0
                        y: 0
                        width: managerItem.width
                        height: managerItem.height
                        visible: categoryList.currentIndex === 3
                        enabled: visible
                    }

                    Settings.Waveform {
                        id: waveformSection
                        x: 0
                        y: 0
                        width: managerItem.width
                        height: managerItem.height
                        visible: categoryList.currentIndex === 4
                        enabled: visible
                    }

                    Settings.Interface {
                        id: interfaceSection
                        x: 0
                        y: 0
                        width: managerItem.width
                        height: managerItem.height
                        visible: categoryList.currentIndex === 5
                        enabled: visible
                    }

                    Settings.Stems {
                        id: stemsSection
                        x: 0
                        y: 0
                        width: managerItem.width
                        height: managerItem.height
                        visible: categoryList.currentIndex === 6
                        enabled: visible
                    }

                    Settings.About {
                        id: aboutSection
                        x: 0
                        y: 0
                        width: managerItem.width
                        height: managerItem.height
                        visible: categoryList.currentIndex === 7
                        enabled: visible
                    }

                    Component.onCompleted: {
                        root.categoryItems = [
                            soundHardwareSection,
                            controllerSection,
                            turntablesSection,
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
                        librarySection.activated.connect(function() { categoryList.currentIndex = 3; });
                        waveformSection.activated.connect(function() { categoryList.currentIndex = 4; });
                        interfaceSection.activated.connect(function() { categoryList.currentIndex = 5; });
                        stemsSection.activated.connect(function() { categoryList.currentIndex = 6; });
                        aboutSection.activated.connect(function() { categoryList.currentIndex = 7; });
                        root.updateActiveCategory();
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
            label: QT_TR_NOOP("Turntables & Crossfader")
            iconGlyph: ""
            subtext: QT_TR_NOOP("DVS timecode, crossfader curve")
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
