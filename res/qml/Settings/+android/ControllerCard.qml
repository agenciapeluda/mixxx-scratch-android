import Mixxx 1.0 as Mixxx
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Shapes 1.6
import Qt.labs.qmlmodels
import QtMultimedia
import Qt5Compat.GraphicalEffects
import ".." as Skin
import "../Theme"
import "../Cutlab" as Cutlab

Item {
    id: root

    readonly property bool editable: !knownDevice || root.modelData.mapping?.isUserMapping(Mixxx.Config)
    property bool focused
    property bool knownDevice: false
    property alias mappings: mappingsCombobox
    required property var modelData
    property var screens: null
    property var settings: null

    signal select

    function loadSettingLayout() {
        root.settings = root.modelData.mapping?.loadSettings(Mixxx.Config, modelData)?.children;
        root.screens = Mixxx.ControllerManager.showControllerScreen ? root.modelData.mapping?.loadScreens(Mixxx.Config, modelData) : [];
    }
    function saveSettingLayout() {
        root.modelData.mapping?.saveSettingTree(root.settings);
    }

    function suggestMapping() {
        // Devices without any mapping get the best matching one of their
        // type pre-selected; it is only applied once the user saves.
        if (root.modelData.mapping)
            return;
        let suggestion = Mixxx.MobileControllers.suggestedMapping(root.modelData, Mixxx.ControllerManager.mappings(root.modelData.type));
        if (!suggestion)
            return;
        root.modelData.mapping = suggestion;
        root.modelData.enabled = true;
    }

    Layout.alignment: Qt.AlignTop
    Layout.fillWidth: true
    Layout.preferredHeight: root.focused ? settingsAndScreenItem.y + settingsAndScreenItem.height + 40 : 180

    Component.onCompleted: {
        suggestMapping();
        loadSettingLayout();
    }

    Connections {
        function onMappingChanged() {
            loadSettingLayout();
        }

        target: modelData
    }
    Mixxx.SettingParameter {
        label: modelData.name
    }
    Rectangle {
        id: content

        anchors.fill: parent
        anchors.margins: 8
        color: '#0e0d1a'
        radius: 0
        border.color: root.focused ? Cutlab.Style.accentDark : (root.knownDevice ? Cutlab.Style.ok : Cutlab.Style.buttonBorder)
        border.width: root.focused ? 2 : 1

        Item {
            id: label

            property string value: modelData.name

            anchors.left: content.left
            anchors.leftMargin: 22
            anchors.rightMargin: 10
            anchors.topMargin: root.focused ? 0 : 17
            clip: true
            implicitHeight: nameInput.visible ? nameInput.implicitHeight : labelText.implicitHeight
            implicitWidth: nameInput.visible ? nameInput.width + 35 : labelText.implicitWidth + 35

            states: [
                State {
                    name: "idle"
                    when: !root.focused

                    AnchorChanges {
                        anchors.top: content.top
                        target: label
                    }
                },
                State {
                    name: "focused"
                    when: root.focused

                    AnchorChanges {
                        anchors.top: mappingsCombobox.top
                        target: label
                    }
                }
            ]

            TextInput {
                id: nameInput

                color: Theme.white
                font.pixelSize: Cutlab.Style.textBody
                font.weight: Cutlab.Style.weightStrong
                text: label.value
                visible: false
                width: 200

                onAccepted: {
                    visible = false;
                    modelData.name = text;
                    label.value = modelData.name;
                }
                onActiveFocusChanged: {
                    visible = activeFocus;
                }
            }
            Text {
                elide: Text.ElideRight
                Layout.minimumWidth: 0
                id: labelText

                color: Theme.white
                font.pixelSize: Cutlab.Style.textBody
                font.weight: Cutlab.Style.weightStrong
                text: label.value
                visible: !nameInput.visible
            }
            Shape {
                id: editButton

                anchors.right: label.right
                visible: root.editable && !nameInput.visible
                width: 20

                ShapePath {
                    capStyle: ShapePath.RoundCap
                    fillColor: "white"
                    startX: 0
                    startY: 20
                    strokeColor: Theme.midGray
                    strokeWidth: 1

                    PathLine {
                        x: 5
                        y: 18
                    }
                    PathLine {
                        x: 20
                        y: 4
                    }
                    PathLine {
                        x: 16
                        y: 0
                    }
                    PathLine {
                        x: 3
                        y: 13
                    }
                    PathLine {
                        x: 0
                        y: 20
                    }
                }
            }
            InfoBubble {
                id: infoBubbleDevice

                active: deviceInfoPopup.opened
                anchors.left: editButton.visible ? editButton.right : labelText.right
                anchors.leftMargin: 10
                height: labelText.height
                visible: !nameInput.visible
                width: labelText.height

                onPressed: {
                    if (deviceInfoPopup.opened) {
                        deviceInfoPopup.close();
                    } else {
                        deviceInfoPopup.x = infoBubbleDevice.width;
                        deviceInfoPopup.y = infoBubbleDevice.height / 2 - deviceInfoPopup.height / 2;
                        deviceInfoPopup.open();
                        deviceInfoPopup.forceActiveFocus(Qt.PopupFocusReason);
                    }
                }

                Skin.ActionPopup {
                    id: deviceInfoPopup

                    facing: Skin.ActionPopup.Facing.Right
                    focus: true
                    padding: 6
                    width: 400

                    GridLayout {
                        columns: 2

                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            Layout.alignment: Qt.AlignLeft
                            Layout.fillWidth: true
                            color: Theme.white
                            font.pixelSize: Cutlab.Style.textLabel
                            text: qsTr("Vendor")
                        }
                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            Layout.alignment: Qt.AlignRight
                            color: Theme.white
                            font.pixelSize: Cutlab.Style.textLabel
                            text: modelData.vendor
                        }
                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            Layout.alignment: Qt.AlignLeft
                            Layout.fillWidth: true
                            color: Theme.white
                            font.pixelSize: Cutlab.Style.textLabel
                            text: qsTr("Product")
                        }
                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            Layout.alignment: Qt.AlignLeft
                            color: Theme.white
                            font.pixelSize: Cutlab.Style.textLabel
                            text: modelData.product
                        }
                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            Layout.alignment: Qt.AlignLeft
                            Layout.fillWidth: true
                            color: Theme.white
                            font.pixelSize: Cutlab.Style.textLabel
                            text: qsTr("Serial number")
                        }
                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            Layout.alignment: Qt.AlignRight
                            color: Theme.white
                            font.pixelSize: Cutlab.Style.textLabel
                            text: modelData.serialNumber
                        }
                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            Layout.alignment: Qt.AlignLeft
                            Layout.fillWidth: true
                            color: Theme.white
                            font.pixelSize: Cutlab.Style.textLabel
                            text: qsTr("Type")
                        }
                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            Layout.alignment: Qt.AlignRight
                            color: Theme.white
                            font.pixelSize: Cutlab.Style.textLabel
                            text: {
                                switch (modelData.type) {
                                case Mixxx.ControllerDevice.Type.MIDI:
                                    return "MIDI";
                                case Mixxx.ControllerDevice.Type.HID:
                                    return "HID";
                                case Mixxx.ControllerDevice.Type.BULK:
                                    return "BULK";
                                }
                                return "N/A";
                            }
                        }
                    }
                }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: root.editable ? Qt.IBeamCursor : Qt.ArrowCursor
                enabled: root.editable

                onPressed: {
                    nameInput.visible = true;
                    nameInput.forceActiveFocus();
                }
            }
        }
        Text {
            elide: Text.ElideRight
            id: versionOrType

            anchors.leftMargin: 22
            anchors.rightMargin: root.focused ? undefined : 10
            anchors.topMargin: root.focused ? undefined : 17
            color: '#ffffff'
            font.pixelSize: Cutlab.Style.textLabel
            font.weight: Cutlab.Style.weightRegular
            text: root.editable ? qsTr("User device") : qsTr("Supported since %1").arg(modelData.sinceVersion)

            states: [
                State {
                    name: "idle"
                    when: !root.focused

                    AnchorChanges {
                        anchors.right: content.right
                        anchors.top: content.top
                        target: versionOrType
                    }
                },
                State {
                    name: "focused"
                    when: root.focused

                    AnchorChanges {
                        anchors.bottom: enabledBtn.bottom
                        anchors.left: content.left
                        target: versionOrType
                    }
                }
            ]
        }
        Rectangle {
            id: artwork

            anchors.bottomMargin: root.focused ? 20 : 6
            anchors.leftMargin: root.focused ? 16 : 34
            anchors.rightMargin: root.focused ? 16 : 20
            anchors.topMargin: root.focused ? 17 : undefined
            color: 'transparent'
            height: 100
            width: 162

            states: [
                State {
                    name: "idle"
                    when: !root.focused

                    AnchorChanges {
                        anchors.bottom: content.bottom
                        anchors.left: content.left
                        target: artwork
                    }
                },
                State {
                    name: "focused"
                    when: root.focused

                    AnchorChanges {
                        anchors.right: content.right
                        anchors.top: content.top
                        target: artwork
                    }
                }
            ]

            Image {
                id: controllerVisual

                anchors.fill: parent
                fillMode: Image.PreserveAspectFit
                source: modelData.visualUrl
                visible: !!modelData.sinceVersion
            }
            Item {
                anchors.fill: parent
                visible: controllerVisual.status != Image.Ready || root.editable

                Shape {
                    anchors.fill: parent
                    visible: controllerVisual.status != Image.Ready || !controllerVisual.source

                    ShapePath {
                        capStyle: ShapePath.RoundCap
                        fillColor: "transparent"
                        startX: 0
                        startY: 0
                        strokeColor: Theme.midGray
                        strokeWidth: 1

                        PathLine {
                            x: controllerVisual.width
                            y: 0
                        }
                        PathLine {
                            x: controllerVisual.width
                            y: controllerVisual.height
                        }
                        PathLine {
                            x: 0
                            y: controllerVisual.height
                        }
                        PathLine {
                            x: 0
                            y: 0
                        }
                        PathLine {
                            x: controllerVisual.width
                            y: controllerVisual.height
                        }
                        PathLine {
                            x: 0
                            y: controllerVisual.height
                        }
                        PathLine {
                            x: controllerVisual.width
                            y: 0
                        }
                    }
                }
                Rectangle {
                    anchors.fill: parent
                    color: Qt.alpha('black', 0.3)
                    visible: controllerVisual.status == Image.Ready && visualMouseArea.containsMouse
                }
                Text {
                    elide: Text.ElideRight
                    anchors.centerIn: parent
                    color: Theme.white
                    horizontalAlignment: Text.AlignHCenter
                    text: root.editable ? (!controllerVisual.source.toString() ? qsTr("Press to\nset a visual") : qsTr("Press to\nset another visual")) : qsTr("No visual")
                    visible: controllerVisual.status != Image.Ready || visualMouseArea.containsMouse
                }
                FileDialog {
                    id: fileDialog

                    nameFilters: [qsTr("Images (*.png *.gif *.jpg)")]
                    title: qsTr("Select an image")

                    onAccepted: {
                        modelData.visualUrl = fileDialog.selectedFile;
                    }
                }
                MouseArea {
                    id: visualMouseArea

                    anchors.fill: parent
                    cursorShape: !root.editable ? Qt.ArrowCursor : Qt.PointingHandCursor
                    enabled: root.editable
                    hoverEnabled: true

                    onPressed: {
                        fileDialog.open();
                    }
                }
            }
        }
        Skin.Button {
            id: controllerSettings

            activeColor: Theme.white
            anchors.bottom: content.bottom
            anchors.bottomMargin: root.focused ? 5 : 16
            anchors.right: mappingsCombobox.left
            anchors.rightMargin: root.focused ? 0 : 3
            icon.height: 16
            icon.source: "images/gear.svg"
            icon.width: 16
            implicitWidth: implicitHeight
            visible: !root.focused

            onPressed: {
                root.select();
            }
        }
        Skin.ComboBox {
            id: mappingsCombobox

            readonly property var matchingMappings: modelData.availableMappings
            property bool showAllMappings: !matchingMappings?.length || modelData.availableMappings.indexOf(root.modelData.mapping) == -1

            anchors.bottomMargin: root.focused ? 0 : 13
            anchors.rightMargin: root.focused ? 15 : 3
            anchors.topMargin: root.focused ? 16 : 17
            clip: true
            currentIndex: model.indexOf(root.modelData.mapping)
            font.pixelSize: Cutlab.Style.textLabel
            footerItems: showAllMappings ? [] : [
                {
                    text: qsTr("Show all mappings (MIDI/HID)..."),
                    suffix: "+"
                }
            ]
            implicitHeight: 32
            indicator.width: 0
            model: Mixxx.ControllerManager.mappings(modelData.type)
            popupMaxItem: showAllMappings ? 8 : matchingMappings.length + 1
            spacing: 2
            width: root.focused ? 260 : 180

            contentItem: Item {
                Text {
                    elide: Text.ElideRight
                    id: mappingLabel

                    anchors.left: parent.left
                    anchors.margins: 6
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    color: mappingsCombobox.currentIndex >= 0 ? Theme.deckTextColor : Cutlab.Style.warning
                    font: mappingsCombobox.font
                    text: mappingsCombobox.currentIndex >= 0 
                          ? mappingsCombobox.model[mappingsCombobox.currentIndex]?.name 
                          : qsTr("Select mapping...")
                }
                InfoBubble {
                    id: infoBubble

                    active: mappingInfoPopup.opened
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    height: 18
                    visible: mappingsCombobox.currentIndex >= 0
                    width: 18

                    onPressed: {
                        if (mappingInfoPopup.opened) {
                            mappingInfoPopup.close();
                        } else {
                            mappingInfoPopup.x = -mappingInfoPopup.width; // - infoBubble.width
                            mappingInfoPopup.y = infoBubble.height / 2 - mappingInfoPopup.height / 2;
                            mappingInfoPopup.open();
                            mappingInfoPopup.forceActiveFocus(Qt.PopupFocusReason);
                        }
                    }

                    Skin.ActionPopup {
                        id: mappingInfoPopup

                        facing: Skin.ActionPopup.Facing.Right
                        focus: true
                        padding: 6
                        width: 400

                        GridLayout {
                            columns: 2

                            Text {
                                elide: Text.ElideRight
                                Layout.minimumWidth: 0
                                Layout.alignment: Qt.AlignLeft
                                Layout.fillWidth: true
                                color: Theme.white
                                font.pixelSize: Cutlab.Style.textLabel
                                text: qsTr("Author")
                            }
                            Text {
                                Layout.minimumWidth: 0
                                Layout.alignment: Qt.AlignRight
                                Layout.maximumWidth: 280
                                color: Theme.white
                                font.pixelSize: Cutlab.Style.textLabel
                                text: (root.modelData.mapping?.author || 'N/A') + (root.modelData.mapping?.isUserMapping(Mixxx.Config) ? qsTr(" (edited by you)") : '')
                                wrapMode: Text.WordWrap
                            }
                            Text {
                                elide: Text.ElideRight
                                Layout.minimumWidth: 0
                                Layout.alignment: Qt.AlignLeft
                                Layout.fillWidth: true
                                color: Theme.white
                                font.pixelSize: Cutlab.Style.textLabel
                                text: qsTr("Forum Link")
                            }
                            ControllerMappingLink {
                                Layout.alignment: Qt.AlignRight
                                Layout.maximumWidth: 280
                                value: root.modelData.mapping?.forumLink
                            }
                            Text {
                                elide: Text.ElideRight
                                Layout.minimumWidth: 0
                                Layout.alignment: Qt.AlignLeft
                                Layout.fillWidth: true
                                color: Theme.white
                                font.pixelSize: Cutlab.Style.textLabel
                                text: qsTr("Wiki Link")
                            }
                            ControllerMappingLink {
                                Layout.alignment: Qt.AlignRight
                                Layout.maximumWidth: 280
                                value: root.modelData.mapping?.wikiLink
                            }
                            Text {
                                elide: Text.ElideRight
                                Layout.minimumWidth: 0
                                Layout.alignment: Qt.AlignLeft | Qt.AlignTop
                                Layout.fillWidth: true
                                color: Theme.white
                                font.pixelSize: Cutlab.Style.textLabel
                                text: qsTr("Description")
                            }
                            Text {
                                Layout.minimumWidth: 0
                                Layout.alignment: Qt.AlignRight
                                Layout.maximumWidth: 280
                                color: Theme.white
                                font.pixelSize: Cutlab.Style.textLabel
                                horizontalAlignment: Text.AlignJustify
                                text: root.modelData.mapping?.description || 'N/A'
                                wrapMode: Text.WordWrap
                            }
                        }
                    }
                }
            }
            delegate: ItemDelegate {
                id: itemDlgt

                required property int index
                required property var modelData

                height: visible ? 28 : 0
                highlighted: mappingsCombobox.highlightedIndex === this.index
                padding: 4
                text: mappingsCombobox.textAt(this.index)
                verticalPadding: 8
                visible: mappingsCombobox.matchingMappings.indexOf(modelData) != -1 || mappingsCombobox.showAllMappings
                width: mappingsCombobox.width

                background: Rectangle {
                    color: itemDlgt.highlighted ? Theme.deckLineColor : "transparent"
                }
                contentItem: Row {
                    height: itemDlgt.height
                    width: itemDlgt.width

                    Text {
                        Layout.minimumWidth: 0
                        color: Theme.deckTextColor
                        elide: Text.ElideRight
                        font: mappingsCombobox.font
                        text: modelData.name
                        verticalAlignment: Text.AlignVCenter
                    }
                    Image {
                        height: 18
                        source: "../images/work@2x.png"
                        visible: modelData.isUserMapping(Mixxx.Config)
                        width: 18

                        anchors {
                            margins: 4
                            right: parent.right
                        }
                    }
                }
            }
            states: [
                State {
                    name: "idle"
                    when: !root.focused

                    AnchorChanges {
                        anchors.bottom: content.bottom
                        anchors.right: enabledBtn.left
                        anchors.top: undefined
                        target: mappingsCombobox
                    }
                },
                State {
                    name: "focused"
                    when: root.focused

                    AnchorChanges {
                        anchors.bottom: undefined
                        anchors.right: artwork.left
                        anchors.top: artwork.top
                        target: mappingsCombobox
                    }
                }
            ]

            // Cutlab: a tap opens the whole list with a search (MIDI or
            // HID, all of the device's type), the matching ones first
            MouseArea {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: parent.width - 34
                z: 10
                onClicked: mappingPicker.open()
            }

            onActivateFooter: footerIndex => {
                mappingsCombobox.footerItems = [];
                mappingsCombobox.showAllMappings = true;
            }
            onActivated: index => {
                if (index == -1)
                    return;

                // Only react to the user picking a mapping, not to currentIndex
                // being re-evaluated when the card is created.
                root.modelData.mapping = mappingsCombobox.model[index];
                root.modelData.enabled = true;
            }
        }
        Skin.Button {
            id: enabledBtn

            activeColor: Theme.white
            anchors.bottom: root.focused ? artwork.bottom : content.bottom
            anchors.bottomMargin: 16
            anchors.left: root.focused ? mappingsCombobox.left : undefined
            anchors.right: root.focused ? artwork.left : content.right
            anchors.rightMargin: root.focused ? 15 : 25
            checkable: true
            checked: modelData.enabled
            text: checked ? qsTr("On") : qsTr("Off")

            onCheckedChanged: {
                modelData.enabled = checked;
            }
        }
        Rectangle {
            id: horizontalRow

            anchors.left: content.left
            anchors.right: content.right
            anchors.top: artwork.bottom
            anchors.topMargin: 17
            color: Theme.midGray
            implicitHeight: 1
            visible: root.focused && root.settings?.length + root.screens?.length > 0
        }
        Item {
            id: settingsAndScreenItem

            anchors.left: content.left
            anchors.leftMargin: 20
            anchors.right: content.right
            anchors.rightMargin: 20
            anchors.top: horizontalRow.bottom
            anchors.topMargin: 10
            clip: true
            height: settingColumn.height
            visible: root.focused && root.settings?.length + root.screens?.length > 0
            width: settingColumn.width

            Column {
                id: settingColumn

                ControllerScreens {
                    height: implicitHeight
                    screens: root.screens
                    visible: !!root.screens?.length
                    width: settingsAndScreenItem.width
                }
                Rectangle {
                    color: Theme.midGray
                    height: 1
                    visible: root.screens?.length > 0 && root.settings?.length > 0
                    width: settingsAndScreenItem.width
                }
                Item {
                    height: 100
                    visible: settings.status != Loader.Ready
                    width: settingsAndScreenItem.width

                    BusyIndicator {
                        anchors.centerIn: parent
                    }
                }
                Loader {
                    id: settings

                    asynchronous: true
                    height: implicitHeight
                    visible: root.settings?.length > 0 && settings.status == Loader.Ready
                    width: settingsAndScreenItem.width

                    sourceComponent: Settings {
                    }
                }
            }
        }
    }
    DropShadow {
        anchors.fill: root
        anchors.margins: 8
        color: "#000000"
        horizontalOffset: 0
        radius: 0
        source: content
        verticalOffset: 0
    }

    Popup {
        id: mappingPicker

        readonly property var allMappings: Mixxx.ControllerManager.mappings(root.modelData.type)
        property string filter: ""
        readonly property var shown: {
            const words = mappingPicker.filter.toLowerCase().split(/\s+/).filter(w => w !== "");
            const matching = [];
            const rest = [];
            for (let i = 0; i < mappingPicker.allMappings.length; ++i) {
                const mapping = mappingPicker.allMappings[i];
                const name = (mapping.name || "").toLowerCase();
                if (!words.every(w => name.indexOf(w) >= 0)) {
                    continue;
                }
                const item = {mapping: mapping, index: i};
                if (root.modelData.availableMappings && root.modelData.availableMappings.indexOf(mapping) >= 0) {
                    matching.push(item);
                } else {
                    rest.push(item);
                }
            }
            const byName = (a, b) => a.mapping.name.localeCompare(b.mapping.name);
            return matching.sort(byName).concat(rest.sort(byName));
        }

        parent: Overlay.overlay
        x: Math.round((parent.width - width) / 2)
        y: Math.round(Math.max(8, (parent.height - height) / 2 - 40))
        width: Math.min(parent.width - 24, 520)
        height: Math.min(parent.height - 24, 560)
        modal: true
        focus: true
        padding: 12
        onOpened: {
            mappingPicker.filter = "";
            searchField.text = "";
        }

        background: Rectangle {
            color: Cutlab.Style.raised
            radius: 0
            border.width: 1
            border.color: Cutlab.Style.buttonBorder
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 8

            Text {
                Layout.fillWidth: true
                color: Cutlab.Style.text
                elide: Text.ElideRight
                font.pixelSize: Cutlab.Style.textTitle
                font.weight: Cutlab.Style.weightMedium
                text: qsTr("Mapeo para %1").arg(root.modelData.name || "")
            }
            TextField {
                id: searchField

                Layout.fillWidth: true
                placeholderText: qsTr("Buscar mapeo (marca o modelo)")
                inputMethodHints: Qt.ImhNoPredictiveText
                color: Cutlab.Style.text
                font.pixelSize: Cutlab.Style.textBody
                onTextChanged: mappingPicker.filter = text
                background: Rectangle {
                    color: Cutlab.Style.panel
                    radius: Cutlab.Style.radiusPanel
                    border.width: 1
                    border.color: searchField.activeFocus ? Cutlab.Style.neutral : Cutlab.Style.buttonBorder
                }
            }
            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: mappingPicker.shown
                boundsBehavior: Flickable.StopAtBounds

                delegate: Rectangle {
                    id: mappingRow

                    required property var modelData
                    readonly property bool current: root.modelData.mapping === modelData.mapping
                    readonly property bool matching: root.modelData.availableMappings && root.modelData.availableMappings.indexOf(modelData.mapping) >= 0

                    width: ListView.view.width
                    height: 44
                    radius: 0
                    color: current ? Cutlab.Style.activeFill : (rowMouse.pressed ? Cutlab.Style.buttonPressed : "transparent")

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        color: mappingRow.matching ? Cutlab.Style.text : Cutlab.Style.textSecondary
                        elide: Text.ElideRight
                        font.pixelSize: Cutlab.Style.textBody
                        text: (mappingRow.matching ? "★ " : "") + mappingRow.modelData.mapping.name
                    }
                    MouseArea {
                        id: rowMouse

                        anchors.fill: parent
                        onClicked: {
                            root.modelData.mapping = mappingRow.modelData.mapping;
                            root.modelData.enabled = true;
                            mappingPicker.close();
                        }
                    }
                }
            }
            Text {
                Layout.fillWidth: true
                visible: mappingPicker.shown.length === 0
                color: Cutlab.Style.textSecondary
                font.pixelSize: Cutlab.Style.textBody
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("Ningún mapeo coincide con «%1»").arg(mappingPicker.filter)
            }
        }
    }

    component Settings: ControllerSettings {
        settings: root.settings
    }
}
