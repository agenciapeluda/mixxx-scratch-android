import QtQuick
import QtQuick.Layouts
import QtQuick.Controls 2.15
import Mixxx 1.0 as Mixxx
import "." as SettingComponents
import ".." as Skin
import "../Theme"
import "../Cutlab" as Cutlab

Category {
    id: root

    property bool dirty: false
    property var sourcesList: []
    property bool showFolderBrowser: false
    property string currentBrowserPath: "/storage/emulated/0/Music"
    property var subDirectoriesList: []
    property var backupList: []
    property string backupMessage: ""
    property bool backupError: false

    function refreshBackups() {
        root.backupList = Mixxx.MobileLibrary.backups();
    }

    // "2026-10-22_14-05-09" -> "2026-10-22  14:05:09"
    function backupLabel(name) {
        return name.replace("_", "  ").replace(/-(\d\d)-(\d\d)$/, ":$1:$2");
    }
    readonly property bool isScanning: Mixxx.Library ? (Mixxx.Library.libraryScanActive || (Mixxx.Library.scanner && Mixxx.Library.scanner.running)) : false

    function refreshSources() {
        if (Mixxx.MobileLibrary && Mixxx.MobileLibrary.getSourcesList) {
            root.sourcesList = Mixxx.MobileLibrary.getSourcesList();
        }
    }

    function updateSubDirs() {
        if (Mixxx.MobileLibrary && Mixxx.MobileLibrary.getSubDirectories) {
            root.subDirectoriesList = Mixxx.MobileLibrary.getSubDirectories(root.currentBrowserPath);
        }
    }

    function goUpDir() {
        var p = root.currentBrowserPath;
        var lastSlash = p.lastIndexOf("/");
        if (lastSlash > 0) {
            root.currentBrowserPath = p.substring(0, lastSlash);
        } else {
            root.currentBrowserPath = "/storage/emulated/0";
        }
        root.updateSubDirs();
    }

    function selectSubDir(dirName) {
        var base = root.currentBrowserPath;
        if (!base.endsWith("/")) {
            base += "/";
        }
        root.currentBrowserPath = base + dirName;
        root.updateSubDirs();
    }

    function addQuickFolder(path) {
        if (Mixxx.MobileLibrary && Mixxx.MobileLibrary.addSourcePath) {
            Mixxx.MobileLibrary.addSourcePath(path);
            Mixxx.Library.rescanLibrary();
            root.refreshSources();
        }
    }

    function removeFolder(path) {
        if (Mixxx.MobileLibrary && Mixxx.MobileLibrary.removeSourcePath) {
            Mixxx.MobileLibrary.removeSourcePath(path);
            Mixxx.Library.rescanLibrary();
            root.refreshSources();
        }
    }

    function isFolderAdded(path) {
        if (!root.sourcesList) return false;
        for (var i = 0; i < root.sourcesList.length; i++) {
            if (root.sourcesList[i].path === path) return true;
        }
        return false;
    }

    function load() {
        root.refreshSources();
        root.refreshBackups();
        if (Mixxx.MobileLibrary && Mixxx.MobileLibrary.defaultMusicDirectory) {
            root.currentBrowserPath = Mixxx.MobileLibrary.defaultMusicDirectory();
        }
        if (Mixxx.StreamingManager) {
            Mixxx.StreamingManager.refreshCacheSize();
        }
    }

    function save() {
        root.dirty = false;
    }

    label: qsTr("Music Library")

    Component.onCompleted: {
        root.load();
    }

    Connections {
        target: Mixxx.MobileLibrary

        function onSourcesChanged() {
            root.refreshSources();
        }
    }

    Connections {
        target: Mixxx.Library

        function onLibraryScanActiveChanged() {
            root.refreshSources();
        }
    }

    ScrollView {

        // As wide as the screen: the content wraps instead of

        // running off the right edge on a narrow phone

        contentWidth: availableWidth

        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        id: scrollView
        anchors.bottom: libraryAction.top
        anchors.bottomMargin: 8
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        clip: true

        ColumnLayout {
            width: scrollView.availableWidth
            spacing: 14

            // ================= 1. CARPETAS DE MÚSICA LOCAL =================
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: localCol.implicitHeight + 24
                color: "transparent" // 1.33.13: one panel, no cards (prototype)
                radius: Cutlab.Style.radiusPanel
                border.color: Cutlab.Style.divider
                border.width: 0

                ColumnLayout {
                    id: localCol
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 12

                    // Header row
                    FormRow {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            font.capitalization: Font.AllUppercase
                            font.letterSpacing: 0.8
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            text: qsTr("CARPETAS")
                            font.weight: Font.ExtraBold
                            font.pixelSize: 9
                            color: "#7c7f98"
                            Layout.fillWidth: true
                            // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                            Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                        }

                        Rectangle {
                            Layout.preferredHeight: 24
                            Layout.preferredWidth: scannerStatusText.implicitWidth + 16
                            radius: Cutlab.Style.radiusControl
                            color: root.isScanning ? Cutlab.Style.warningFill : Cutlab.Style.okFill
                            border.color: root.isScanning ? Cutlab.Style.warning : Cutlab.Style.ok
                            border.width: 1

                            Text {
                                elide: Text.ElideRight
                                id: scannerStatusText
                                anchors.centerIn: parent
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                color: "#f1f1f6"
                                text: root.isScanning ? qsTr("Scanning...") : qsTr("✓ Collection ready")
                            }
                        }
                    }

                    Text {
                        Layout.minimumWidth: 0
                        text: qsTr("Choose the folders on your device where you keep your music. Mixxx will watch them and index the tracks it finds automatically.")
                        font.pixelSize: 10
                        color: "#7c7f98"
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }

                    // --- LISTA DE CARPETAS MONITORIZADAS ---
                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: qsTr("Folders currently added:")
                        font.weight: Cutlab.Style.weightStrong
                        font.pixelSize: 10
                        color: "#7c7f98"
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Repeater {
                            model: root.sourcesList

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 48
                                color: Cutlab.Style.panel
                                radius: Cutlab.Style.radiusPanel
                                border.color: Cutlab.Style.divider
                                border.width: 1

                                FormRow {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    spacing: 8

                                    Text {
                                        elide: Text.ElideRight
                                        Layout.minimumWidth: 0
                                        text: ""
                                        font.pixelSize: Cutlab.Style.textBody
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2

                                        Text {
                                            Layout.minimumWidth: 0
                                            text: modelData.path
                                            font.weight: Font.DemiBold
                                            font.pixelSize: 12
                                            color: "#f1f1f6"
                                            elide: Text.ElideMiddle
                                            Layout.fillWidth: true
                                        }

                                        Text {
                                            elide: Text.ElideRight
                                            Layout.minimumWidth: 0
                                            text: qsTr("%1 tracks indexed").arg(modelData.trackCount || 0) +
                                                  (modelData.totalSecond > 0 ? " • " + qsTr("%1 min").arg(Math.round(modelData.totalSecond / 60)) : "")
                                            font.pixelSize: Cutlab.Style.textLabel
                                            color: Cutlab.Style.neutral
                                        }
                                    }

                                    Skin.Button {
                                        Layout.preferredHeight: 30
                                        Layout.preferredWidth: 80
                                        activeColor: Cutlab.Style.danger
                                        backgroundColor: Cutlab.Style.dangerFill
                                        normalColor: Cutlab.Style.danger
                                        font.weight: Cutlab.Style.weightStrong
                                        font.pixelSize: Cutlab.Style.textLabel
                                        text: qsTr("Remove")
                                        onClicked: {
                                            root.removeFolder(modelData.path);
                                        }
                                    }
                                }
                            }
                        }

                        // Empty State if no folder configured
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 42
                            color: Cutlab.Style.raised
                            radius: Cutlab.Style.radiusControl
                            visible: !root.sourcesList || root.sourcesList.length === 0

                            FormRow {
                                anchors.centerIn: parent
                                spacing: 8
                                Text {
                                    elide: Text.ElideRight
                                    Layout.minimumWidth: 0
                                    text: qsTr("No folders added yet. Use the buttons below to add one.")
                                    font.pixelSize: Cutlab.Style.textLabel
                                    color: Cutlab.Style.warning
                                }
                            }
                        }
                    }

                    // --- ACCESOS RÁPIDOS ANDROID ---
                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: qsTr("Shortcuts (standard Android locations):")
                        font.weight: Cutlab.Style.weightStrong
                        font.pixelSize: 10
                        color: "#7c7f98"
                    }

                    Flow {
                        Layout.fillWidth: true
                        spacing: 8

                        Skin.Button {
                            height: 32
                            width: 170
                            activeColor: Cutlab.Style.neutral
                            backgroundColor: root.isFolderAdded("/storage/emulated/0/Music") ? Cutlab.Style.activeFill : Cutlab.Style.raised
                            normalColor: root.isFolderAdded("/storage/emulated/0/Music") ? Cutlab.Style.activeBorder : Cutlab.Style.white
                            font.weight: Cutlab.Style.weightStrong
                            font.pixelSize: Cutlab.Style.textLabel
                            text: (root.isFolderAdded("/storage/emulated/0/Music") ? "✓ " : "+ ") + qsTr("Music (/sdcard)")
                            onClicked: {
                                root.addQuickFolder("/storage/emulated/0/Music");
                            }
                        }

                        Skin.Button {
                            height: 32
                            width: 180
                            activeColor: Cutlab.Style.neutral
                            backgroundColor: root.isFolderAdded("/storage/emulated/0/Download") ? Cutlab.Style.activeFill : Cutlab.Style.raised
                            normalColor: root.isFolderAdded("/storage/emulated/0/Download") ? Cutlab.Style.activeBorder : Cutlab.Style.white
                            font.weight: Cutlab.Style.weightStrong
                            font.pixelSize: Cutlab.Style.textLabel
                            text: (root.isFolderAdded("/storage/emulated/0/Download") ? "✓ " : "+ ") + qsTr("Downloads (/Download)")
                            onClicked: {
                                root.addQuickFolder("/storage/emulated/0/Download");
                            }
                        }

                        Skin.Button {
                            height: 32
                            width: 160
                            activeColor: Cutlab.Style.neutral
                            backgroundColor: root.isFolderAdded("/storage/emulated/0/Mixxx") ? Cutlab.Style.activeFill : Cutlab.Style.raised
                            normalColor: root.isFolderAdded("/storage/emulated/0/Mixxx") ? Cutlab.Style.activeBorder : Cutlab.Style.white
                            font.weight: Cutlab.Style.weightStrong
                            font.pixelSize: Cutlab.Style.textLabel
                            text: (root.isFolderAdded("/storage/emulated/0/Mixxx") ? "✓ " : "+ ") + "Mixxx DJ (/Mixxx)"
                            onClicked: {
                                root.addQuickFolder("/storage/emulated/0/Mixxx");
                            }
                        }
                    }

                    // --- BOTÓN EXPLORAR / AÑADIR OTRA CARPETA ---
                    FormRow {
                        Layout.fillWidth: true
                        spacing: 10

                        Skin.Button {
                            Layout.preferredHeight: 36
                            Layout.preferredWidth: 220
                            activeColor: Cutlab.Style.neutral
                            backgroundColor: root.showFolderBrowser ? Cutlab.Style.divider : Cutlab.Style.raised
                            normalColor: Cutlab.Style.textSecondary
                            font.weight: Cutlab.Style.weightStrong
                            font.pixelSize: Cutlab.Style.textLabel
                            text: root.showFolderBrowser ? qsTr("▲ Hide browser") : qsTr("Browse / other folder...")
                            onClicked: {
                                root.showFolderBrowser = !root.showFolderBrowser;
                                if (root.showFolderBrowser) {
                                    root.updateSubDirs();
                                }
                            }
                        }

                        Skin.Button {
                            Layout.preferredHeight: 36
                            Layout.preferredWidth: 190
                            activeColor: Cutlab.Style.neutral
                            backgroundColor: Cutlab.Style.accent
                            normalColor: Cutlab.Style.white
                            font.weight: Cutlab.Style.weightStrong
                            font.pixelSize: Cutlab.Style.textLabel
                            text: qsTr("Volver a escanear")
                            enabled: !root.isScanning
                            onClicked: {
                                if (Mixxx.Library && Mixxx.Library.rescanLibrary) {
                                    Mixxx.Library.rescanLibrary();
                                }
                            }
                        }
                    }

                    // --- PANEL EXPANDIBLE DE EXPLORADOR DE CARPETAS ---
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: browserCol.implicitHeight + 20
                        color: "transparent" // 1.33.13: one panel, no cards (prototype)
                        radius: Cutlab.Style.radiusPanel
                        border.color: "#00e5ff44"
                        border.width: 0
                        visible: root.showFolderBrowser

                        ColumnLayout {
                            id: browserCol
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 8

                            Text {
                                elide: Text.ElideRight
                                Layout.minimumWidth: 0
                                text: qsTr("Device folder browser:")
                                font.weight: Font.DemiBold
                                font.pixelSize: 12
                                color: "#f1f1f6"
                            }

                            // Current path display with Back/Up button
                            FormRow {
                                Layout.fillWidth: true
                                spacing: 6

                                Skin.Button {
                                    Layout.preferredHeight: 32
                                    Layout.preferredWidth: 80
                                    activeColor: Cutlab.Style.neutral
                                    backgroundColor: Cutlab.Style.divider
                                    normalColor: Cutlab.Style.white
                                    font.weight: Cutlab.Style.weightStrong
                                    font.pixelSize: Cutlab.Style.textLabel
                                    text: qsTr("⬆ Up")
                                    onClicked: {
                                        root.goUpDir();
                                    }
                                }

                                TextField {
                                    id: pathInputField
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 32
                                    text: root.currentBrowserPath
                                    color: Cutlab.Style.white
                                    font.pixelSize: Cutlab.Style.textLabel
                                    background: Rectangle {
                                        color: Cutlab.Style.raised
                                        radius: Cutlab.Style.radiusControl
                                        border.color: pathInputField.activeFocus ? Cutlab.Style.neutral : Cutlab.Style.buttonBorder
                                        border.width: 1
                                    }
                                    onAccepted: {
                                        root.currentBrowserPath = text.trim();
                                        root.updateSubDirs();
                                    }
                                }
                            }

                            // Subdirectories flow
                            Text {
                                elide: Text.ElideRight
                                Layout.minimumWidth: 0
                                text: qsTr("Subfolders in this location (tap to open):")
                                font.pixelSize: 10
                                color: "#7c7f98"
                            }

                            Flow {
                                Layout.fillWidth: true
                                spacing: 6

                                Repeater {
                                    model: root.subDirectoriesList

                                    Rectangle {
                                        height: 28
                                        width: dirLabel.implicitWidth + 20
                                        radius: Cutlab.Style.radiusPanel
                                        color: Cutlab.Style.raised
                                        border.color: Cutlab.Style.buttonBorder
                                        border.width: 1

                                        FormRow {
                                            anchors.centerIn: parent
                                            spacing: 4
                                            Text { text: ""; font.pixelSize: Cutlab.Style.textLabel; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                                            Text {
                                                elide: Text.ElideRight
                                                Layout.minimumWidth: 0
                                                id: dirLabel
                                                text: modelData
                                                color: Cutlab.Style.text
                                                font.pixelSize: Cutlab.Style.textLabel
                                            }
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            onClicked: {
                                                root.selectSubDir(modelData);
                                            }
                                        }
                                    }
                                }

                                Text {
                                    elide: Text.ElideRight
                                    Layout.minimumWidth: 0
                                    visible: !root.subDirectoriesList || root.subDirectoriesList.length === 0
                                    text: qsTr("(No more subfolders)")
                                    font.pixelSize: Cutlab.Style.textLabel
                                    color: Cutlab.Style.textDim
                                }
                            }

                            // Confirm Add Button
                            FormRow {
                                Layout.fillWidth: true
                                spacing: 10

                                Skin.Button {
                                    Layout.preferredHeight: 34
                                    Layout.fillWidth: true
                                    activeColor: Cutlab.Style.activeBorder
                                    backgroundColor: Cutlab.Style.activeFill
                                    normalColor: Cutlab.Style.white
                                    font.weight: Cutlab.Style.weightStrong
                                    font.pixelSize: Cutlab.Style.textLabel
                                    text: qsTr("✓ Add '%1' to the library").arg(root.currentBrowserPath)
                                    onClicked: {
                                        root.addQuickFolder(root.currentBrowserPath);
                                        root.showFolderBrowser = false;
                                    }
                                }

                                Skin.Button {
                                    Layout.preferredHeight: 34
                                    Layout.preferredWidth: 90
                                    activeColor: Cutlab.Style.danger
                                    backgroundColor: Cutlab.Style.divider
                                    normalColor: Cutlab.Style.textSecondary
                                    font.pixelSize: Cutlab.Style.textLabel
                                    text: qsTr("Close")
                                    onClicked: {
                                        root.showFolderBrowser = false;
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ================= 3. OPCIONES DE BÚSQUEDA Y METADATOS =================
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: searchCol.implicitHeight + 24
                color: "transparent" // 1.33.13: one panel, no cards (prototype)
                radius: Cutlab.Style.radiusPanel
                border.color: Cutlab.Style.divider
                border.width: 0

                ColumnLayout {
                    id: searchCol
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 10

                    Text {
                        font.capitalization: Font.AllUppercase
                        font.letterSpacing: 0.8
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: qsTr("LISTA")
                        font.weight: Font.ExtraBold
                        font.pixelSize: 9
                        color: "#7c7f98"
                        Layout.fillWidth: true
                        // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                        Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                    }

                    FormRow {
                        Layout.fillWidth: true
                        spacing: 12

                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            text: qsTr("Autocompletar al buscar")
                            font.pixelSize: Cutlab.Style.textLabel
                            color: Theme.white
                            Layout.fillWidth: true
                        }

                        Cutlab.CLSwitch {
                            checked: Mixxx.Config.librarySearchCompletionsEnable
                            onToggled: {
                                Mixxx.Config.librarySearchCompletionsEnable = checked;
                                root.dirty = true;
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: Cutlab.Style.divider
                    }

                    FormRow {
                        Layout.fillWidth: true
                        spacing: 12

                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            text: qsTr("Sync metadata and ID3 tags when editing")
                            font.pixelSize: Cutlab.Style.textLabel
                            color: Theme.white
                            Layout.fillWidth: true
                        }

                        Cutlab.CLSwitch {
                            checked: Mixxx.Config.librarySyncTrackMetadataExport
                            onToggled: {
                                Mixxx.Config.librarySyncTrackMetadataExport = checked;
                                root.dirty = true;
                            }
                        }
                    }
                }
            }

            // ================= 4. PRE-ANÁLISIS DE TONALIDAD & BPM =================
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: analysisCol.implicitHeight + 24
                color: "transparent" // 1.33.13: one panel, no cards (prototype)
                radius: Cutlab.Style.radiusPanel
                border.color: Cutlab.Style.divider
                border.width: 0

                ColumnLayout {
                    id: analysisCol
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 10

                    Text {
                        font.capitalization: Font.AllUppercase
                        font.letterSpacing: 0.8
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: qsTr("ANÁLISIS")
                        font.weight: Font.ExtraBold
                        font.pixelSize: 9
                        color: "#7c7f98"
                        Layout.fillWidth: true
                        // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                        Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                    }

                    Text {
                        Layout.minimumWidth: 0
                        text: qsTr("Calculates the BPM, beatgrid and musical key of your tracks in the background. Pre-analyzed tracks load instantly and the harmonic assistant can highlight compatible tracks.")
                        font.pixelSize: 10
                        color: "#7c7f98"
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }

                    FormRow {
                        Layout.fillWidth: true
                        spacing: 12

                        // Both halves of the row
                        Skin.Button {
                            Layout.preferredHeight: 38
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            activeColor: Cutlab.Style.activeBorder
                            backgroundColor: Cutlab.Style.activeFill
                            normalColor: Cutlab.Style.white
                            font.weight: Cutlab.Style.weightStrong
                            font.pixelSize: Cutlab.Style.textLabel
                            text: qsTr("Analizar lo que falta")
                            onClicked: {
                                if (Mixxx.MobileLibrary && Mixxx.MobileLibrary.analyzeUnanalyzedTracks) {
                                    Mixxx.MobileLibrary.analyzeUnanalyzedTracks();
                                }
                            }
                        }

                        Skin.Button {
                            Layout.preferredHeight: 38
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            activeColor: Cutlab.Style.warning
                            backgroundColor: Cutlab.Style.raised
                            normalColor: Cutlab.Style.warning
                            font.weight: Cutlab.Style.weightStrong
                            font.pixelSize: Cutlab.Style.textLabel
                            text: qsTr("Re-analyze the whole collection")
                            onClicked: reanalyzePopup.open()
                        }
                    }
                }
            }

            // [AI-generated text, Claude (Anthropic) — start]
            // Cutlab 1.33.51 (Lui): "Análisis con IA · grilla dinámica" as in
            // the prototype. Beat This! (small, MIT) follows the tempo of the
            // track; its models (11 MB) are downloaded once and checked with a
            // sha256. Off or failing, the classic analysis runs as always.
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: aiCol.implicitHeight + 24
                color: "transparent"
                border.width: 0

                ColumnLayout {
                    id: aiCol

                    property string errorText: ""

                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 12

                    Connections {
                        target: Mixxx.BeatAI

                        function onDownloadFailed(message) {
                            aiCol.errorText = message;
                        }
                    }

                    Text {
                        font.capitalization: Font.AllUppercase
                        font.letterSpacing: 0.8
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: qsTr("ANÁLISIS CON IA · GRILLA DINÁMICA")
                        font.weight: Font.ExtraBold
                        font.pixelSize: 9
                        color: "#7c7f98"
                        Layout.fillWidth: true
                        Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                    }

                    // The model: download, cancel, delete
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: 3

                            Text {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                textFormat: Text.StyledText
                                wrapMode: Text.WordWrap
                                font.pixelSize: 12
                                font.weight: Font.ExtraBold
                                color: Mixxx.BeatAI.installed ? "#5fd38a" : "#f1f1f6"
                                text: "Beat This!" + (Mixxx.BeatAI.installed ? " ✓" : "") + "  <font size='1' color='" + (Mixxx.BeatAI.downloading ? "#8f84f5" : "#7c7f98") + "'>" + (Mixxx.BeatAI.installed ? qsTr("DESCARGADO") : (Mixxx.BeatAI.downloading ? qsTr("DESCARGANDO %1%").arg(Math.round(Mixxx.BeatAI.downloadProgress * 100)) : qsTr("SIN DESCARGAR"))) + "</font>"
                            }
                            Text {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                wrapMode: Text.WordWrap
                                font.pixelSize: 10
                                color: "#c9cbe0"
                                text: Mixxx.BeatAI.installed
                                      ? qsTr("Listo: los temas que analices usan la grilla dinámica.")
                                      : qsTr("Modelo chico de IA (licencia MIT) que sigue el tempo del tema. Se descarga una sola vez y trabaja sin internet.")
                            }
                            Text {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                wrapMode: Text.WordWrap
                                font.pixelSize: 10
                                color: "#7c7f98"
                                text: qsTr("%1 MB en la app").arg(Mixxx.BeatAI.modelSizeMb)
                            }
                            Rectangle {
                                visible: Mixxx.BeatAI.downloading
                                Layout.fillWidth: true
                                Layout.preferredHeight: 5
                                radius: 3
                                color: "#262842"

                                Rectangle {
                                    width: parent.width * Mixxx.BeatAI.downloadProgress
                                    height: parent.height
                                    radius: 3
                                    color: "#8f84f5"
                                }
                            }
                            Text {
                                visible: aiCol.errorText !== ""
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                wrapMode: Text.WordWrap
                                font.pixelSize: 10
                                color: "#e0485c"
                                text: qsTr("No se pudo descargar: %1").arg(aiCol.errorText)
                            }
                        }
                        Skin.Button {
                            Layout.preferredHeight: 38
                            Layout.preferredWidth: 130
                            activeColor: Cutlab.Style.activeBorder
                            backgroundColor: Mixxx.BeatAI.installed || Mixxx.BeatAI.downloading ? Cutlab.Style.raised : Cutlab.Style.activeFill
                            normalColor: Mixxx.BeatAI.installed ? Cutlab.Style.warning : Cutlab.Style.white
                            font.weight: Cutlab.Style.weightStrong
                            font.pixelSize: Cutlab.Style.textLabel
                            text: Mixxx.BeatAI.installed ? qsTr("BORRAR") : (Mixxx.BeatAI.downloading ? qsTr("CANCELAR") : qsTr("DESCARGAR"))
                            onClicked: {
                                aiCol.errorText = "";
                                if (Mixxx.BeatAI.installed) {
                                    Mixxx.BeatAI.remove();
                                } else if (Mixxx.BeatAI.downloading) {
                                    Mixxx.BeatAI.cancelDownload();
                                } else {
                                    Mixxx.BeatAI.download();
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        opacity: Mixxx.BeatAI.installed ? 1 : 0.4

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: 2
                            Text { Layout.fillWidth: true; text: qsTr("Usar la IA para la grilla"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight }
                            Text { Layout.fillWidth: true; text: qsTr("Si no está activada, o falla, se usa el análisis de siempre"); color: "#6e7390"; font.pixelSize: 10; wrapMode: Text.WordWrap }
                        }
                        Cutlab.ProtoSeg {
                            enabled: Mixxx.BeatAI.installed
                            labels: [qsTr("No"), qsTr("Sí")]
                            current: Mixxx.BeatAI.enabled ? 1 : 0
                            onPicked: index => Mixxx.BeatAI.enabled = index === 1
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        opacity: Mixxx.BeatAI.installed ? 1 : 0.4

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: 2
                            Text { Layout.fillWidth: true; text: qsTr("Solo con el cargador"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight }
                            Text { Layout.fillWidth: true; text: qsTr("Analizar con IA gasta batería"); color: "#6e7390"; font.pixelSize: 10; wrapMode: Text.WordWrap }
                        }
                        Cutlab.ProtoSeg {
                            enabled: Mixxx.BeatAI.installed
                            labels: [qsTr("No"), qsTr("Sí")]
                            current: Mixxx.BeatAI.chargingOnly ? 1 : 0
                            onPicked: index => Mixxx.BeatAI.chargingOnly = index === 1
                        }
                    }

                    // Fixed grid against dynamic grid, on an example of a live band
                    Canvas {
                        id: gridPreview

                        Layout.fillWidth: true
                        Layout.preferredHeight: 132
                        onWidthChanged: requestPaint()
                        onPaint: {
                            const ctx = getContext("2d");
                            ctx.reset();
                            const w = width;
                            const n = 14;
                            const real = [];
                            let x = 24;
                            const step = (w - 40) / n;
                            for (let i = 0; i < n; i++) {
                                real.push(x);
                                x += step * (1 + 0.09 * Math.sin(i / 2.2) + 0.0035 * i);
                            }
                            const scale = (w - 24) / (real[n - 1] + step);
                            for (let i = 0; i < n; i++) {
                                real[i] = 24 + (real[i] - 24) * scale;
                            }
                            const fixed = real.map((v, i) => 24 + i * (real[n - 1] - 24) / (n - 1));
                            function strip(top, title, lines, ok, tag) {
                                ctx.fillStyle = "#0b0c16";
                                ctx.fillRect(0, top, w, 46);
                                ctx.font = "bold 8px sans-serif";
                                ctx.textBaseline = "top";
                                ctx.fillStyle = "#8b8da6";
                                ctx.textAlign = "left";
                                ctx.fillText(title, 6, top + 4);
                                ctx.fillStyle = ok ? "#5fd38a" : "#e0485c";
                                ctx.textAlign = "right";
                                ctx.fillText(tag, w - 6, top + 4);
                                ctx.fillStyle = "rgba(241,241,246,0.85)";
                                for (let i = 0; i < real.length; i++) {
                                    ctx.fillRect(real[i], top + 16, 3, 26);
                                }
                                ctx.fillStyle = ok ? "#8f84f5" : "#e0485c";
                                for (let i = 0; i < lines.length; i++) {
                                    ctx.fillRect(lines[i] - 0.5, top + 12, 1.5, 34);
                                }
                            }
                            strip(0, qsTr("GRILLA FIJA · LA DE SIEMPRE"), fixed, false, qsTr("SE VA CORRIENDO"));
                            strip(52, qsTr("GRILLA DINÁMICA · CON IA"), real, true, qsTr("SIGUE AL TEMA"));
                            ctx.fillStyle = "#7c7f98";
                            ctx.font = "9px sans-serif";
                            ctx.textAlign = "left";
                            ctx.fillText(qsTr("Las barras blancas son los golpes del tema; las líneas, la grilla. Ejemplo de un tema de banda en vivo."), 0, 108);
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        wrapMode: Text.WordWrap
                        color: "#6e7390"
                        font.pixelSize: 10
                        text: qsTr("Si el tempo del tema es parejo, queda una grilla fija como hasta ahora. Si el tempo se mueve (bandas en vivo, funk, soul), la grilla sigue al tema beat por beat. Se aplica a los temas que analices desde ahora; los que ya tienen grilla no se tocan hasta que los re-analices.")
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        opacity: Mixxx.BeatAI.installed && Mixxx.BeatAI.enabled ? 1 : 0.4

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: 2
                            Text { Layout.fillWidth: true; text: qsTr("Re-analizar la biblioteca con IA"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight }
                            Text { Layout.fillWidth: true; text: qsTr("Solo los temas sin grilla bloqueada"); color: "#6e7390"; font.pixelSize: 10; wrapMode: Text.WordWrap }
                        }
                        Skin.Button {
                            Layout.preferredHeight: 38
                            Layout.preferredWidth: 150
                            enabled: Mixxx.BeatAI.installed && Mixxx.BeatAI.enabled
                            activeColor: Cutlab.Style.warning
                            backgroundColor: Cutlab.Style.raised
                            normalColor: Cutlab.Style.warning
                            font.weight: Cutlab.Style.weightStrong
                            font.pixelSize: Cutlab.Style.textLabel
                            text: qsTr("RE-ANALIZAR")
                            onClicked: reanalyzePopup.open()
                        }
                    }
                }
            }
            // [AI-generated text, Claude (Anthropic) — end]

            // [AI-generated text, Claude (Anthropic) — start]
            // Cutlab 1.32.0: where the genre comes from and what the
            // suggestions come from
            // [AI-generated text, Claude (Anthropic) — end]
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: genreCol.implicitHeight + 24
                color: "transparent" // 1.33.13: one panel, no cards (prototype)
                radius: Cutlab.Style.radiusPanel
                border.color: Cutlab.Style.divider
                border.width: 0

                ColumnLayout {
                    id: genreCol
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 10

                    Text {
                        font.capitalization: Font.AllUppercase
                        font.letterSpacing: 0.8
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        elide: Text.ElideRight
                        text: qsTr("Genres and suggestions")
                        font.weight: Font.ExtraBold
                        font.pixelSize: 9
                        color: "#7c7f98"
                        // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                        Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                    }
                    Text {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        text: qsTr("Genre of each track. Automatic: the genre tag if it is a genre; if it is empty or an ISRC code (like USSM19600058), the folder: \"08 HipHop - Underground Moderno\" is HipHop, subgenre Underground Moderno. The files are not changed.")
                        font.pixelSize: 10
                        color: "#7c7f98"
                        wrapMode: Text.WordWrap
                    }
                    SettingComponents.RatioChoice {
                        readonly property var labels: [qsTr("Automatic"), qsTr("Tag"), qsTr("Folder")]
                        Layout.maximumWidth: genreCol.width
                        options: labels
                        selected: labels[Math.max(0, Math.min(2, Mixxx.Cutlab.genreSource))]
                        onSelectedChanged: {
                            const index = labels.indexOf(selected);
                            if (index >= 0 && index !== Mixxx.Cutlab.genreSource) {
                                Mixxx.Cutlab.genreSource = index;
                            }
                        }
                    }
                    Text {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        text: qsTr("Suggestions: open format takes any genre; same genre or same folder keep only those. Tempo and key always count.")
                        font.pixelSize: 10
                        color: "#7c7f98"
                        wrapMode: Text.WordWrap
                    }
                    SettingComponents.RatioChoice {
                        readonly property var labels: [qsTr("Open format"), qsTr("Same genre"), qsTr("Same folder")]
                        Layout.maximumWidth: genreCol.width
                        options: labels
                        selected: labels[Math.max(0, Math.min(2, Mixxx.Cutlab.suggestFrom))]
                        onSelectedChanged: {
                            const index = labels.indexOf(selected);
                            if (index >= 0 && index !== Mixxx.Cutlab.suggestFrom) {
                                Mixxx.Cutlab.suggestFrom = index;
                            }
                        }
                    }
                }
            }

            // [AI-generated text, Claude (Anthropic) — start]
            // Cutlab 1.32.4: the lyrics of the whole library, in the background
            // [AI-generated text, Claude (Anthropic) — end]
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: lyricsCol.implicitHeight + 24
                color: "transparent" // 1.33.13: one panel, no cards (prototype)
                radius: Cutlab.Style.radiusPanel
                border.color: Cutlab.Style.divider
                border.width: 0

                ColumnLayout {
                    id: lyricsCol
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 10

                    Text {
                        font.capitalization: Font.AllUppercase
                        font.letterSpacing: 0.8
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        elide: Text.ElideRight
                        text: qsTr("Lyrics")
                        font.weight: Font.ExtraBold
                        font.pixelSize: 9
                        color: "#7c7f98"
                        // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                        Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                    }
                    FormRow {
                        Layout.fillWidth: true
                        spacing: 12

                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            text: qsTr("Download the lyrics of the whole library")
                            font.pixelSize: Cutlab.Style.textLabel
                            color: Theme.white
                            Layout.fillWidth: true
                        }
                        Cutlab.CLSwitch {
                            checked: Mixxx.Cutlab.lyricsBatch
                            onToggled: Mixxx.Cutlab.lyricsBatch = checked
                        }
                    }
                    FormRow {
                        Layout.fillWidth: true
                        spacing: 12

                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            text: qsTr("Only on Wi-Fi")
                            font.pixelSize: Cutlab.Style.textLabel
                            color: Theme.white
                            Layout.fillWidth: true
                        }
                        Cutlab.CLSwitch {
                            checked: Mixxx.Cutlab.lyricsWifiOnly
                            onToggled: Mixxx.Cutlab.lyricsWifiOnly = checked
                        }
                    }
                    Text {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        readonly property string state: Mixxx.Cutlab.lyricsBatchState
                        readonly property string progress: qsTr("%1 of %2 · %3 found").arg(Mixxx.Cutlab.lyricsBatchDone).arg(Mixxx.Cutlab.lyricsBatchTotal).arg(Mixxx.Cutlab.lyricsBatchFound)
                        text: state === "off" ? qsTr("One per second from LRCLIB, only while no track plays and the show mode is off. The tracks without lyrics are tried again after a month. They are kept inside the app.")
                            : state === "done" ? qsTr("Done: %1").arg(progress)
                            : state === "playing" ? qsTr("Paused while a track plays · %1").arg(progress)
                            : state === "show" ? qsTr("Paused by the show mode · %1").arg(progress)
                            : state === "wifi" ? qsTr("Waiting for Wi-Fi · %1").arg(progress)
                            : qsTr("Downloading · %1").arg(progress)
                        font.pixelSize: 10
                        color: "#7c7f98"
                        wrapMode: Text.WordWrap
                    }
                }
            }

            // ================= 2. CACHÉ DE STREAMING (NAVIDROME / AUDIUS / TIDAL) =================
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: streamingCol.implicitHeight + 24
                color: "transparent" // 1.33.13: one panel, no cards (prototype)
                radius: Cutlab.Style.radiusPanel
                border.color: Cutlab.Style.divider
                border.width: 0

                ColumnLayout {
                    id: streamingCol
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 10

                    Text {
                        font.capitalization: Font.AllUppercase
                        font.letterSpacing: 0.8
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: qsTr("Streaming storage & cache")
                        font.weight: Font.ExtraBold
                        font.pixelSize: 9
                        color: "#7c7f98"
                        Layout.fillWidth: true
                        // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                        Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                    }

                    Text {
                        Layout.minimumWidth: 0
                        text: qsTr("Tracks played from streaming platforms (Navidrome, Audius, SoundCloud, Tidal) are stored locally so playback continues without dropouts even if the internet connection is lost.")
                        font.pixelSize: 10
                        color: "#7c7f98"
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }

                    FormRow {
                        Layout.fillWidth: true
                        spacing: 12

                        Rectangle {
                            Layout.preferredHeight: 40
                            Layout.fillWidth: true
                            color: Cutlab.Style.panel
                            radius: Cutlab.Style.radiusControl
                            border.color: Cutlab.Style.buttonBorder
                            border.width: 1

                            FormRow {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 8

                                Text {
                                    elide: Text.ElideRight
                                    Layout.minimumWidth: 0
                                    text: qsTr("Space used:")
                                    font.pixelSize: 10
                                    color: "#7c7f98"
                                }

                                Text {
                                    elide: Text.ElideRight
                                    Layout.minimumWidth: 0
                                    text: {
                                        var bytes = Mixxx.StreamingManager ? Mixxx.StreamingManager.cacheSizeBytes : 0;
                                        if (bytes <= 0) return qsTr("0 MB (cache empty)");
                                        var mb = bytes / (1024 * 1024);
                                        if (mb > 1024) return (mb / 1024).toFixed(2) + " GB";
                                        return mb.toFixed(1) + " MB";
                                    }
                                    font.weight: Cutlab.Style.weightStrong
                                    font.pixelSize: Cutlab.Style.textSmall
                                    color: Cutlab.Style.ok
                                }

                                // Shortened to the space left next to the size
                                Text {
                                    Layout.minimumWidth: 0
                                    text: qsTr("Path: %1").arg(Mixxx.StreamingManager ? Mixxx.StreamingManager.cacheDirectory : "")
                                    font.pixelSize: Cutlab.Style.textLabel
                                    color: Cutlab.Style.textDim
                                    elide: Text.ElideMiddle
                                    horizontalAlignment: Text.AlignRight
                                    Layout.fillWidth: true
                                }
                            }
                        }

                        Skin.Button {
                            Layout.preferredHeight: 40
                            Layout.preferredWidth: 150
                            activeColor: Cutlab.Style.danger
                            backgroundColor: Cutlab.Style.dangerFill
                            normalColor: Cutlab.Style.danger
                            font.weight: Cutlab.Style.weightStrong
                            text: qsTr("Clear cache")
                            onClicked: {
                                if (Mixxx.StreamingManager) {
                                    Mixxx.StreamingManager.clearCache();
                                }
                            }
                        }
                    }
                }
            }

            // ================= LIBRARY BACKUP =================
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: backupCol.implicitHeight + 24
                color: "transparent" // 1.33.13: one panel, no cards (prototype)
                radius: Cutlab.Style.radiusPanel
                border.color: Cutlab.Style.divider
                border.width: 0

                ColumnLayout {
                    id: backupCol
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 10

                    Text {
                        font.capitalization: Font.AllUppercase
                        font.letterSpacing: 0.8
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: qsTr("Library backup")
                        font.weight: Font.ExtraBold
                        font.pixelSize: 9
                        color: "#7c7f98"
                        Layout.fillWidth: true
                        // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                        Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                    }

                    Text {
                        Layout.minimumWidth: 0
                        text: qsTr("Saves the library (tracks, BPM, key, cues, playlists, crates and history) and the settings to %1. That folder is kept when Mixxx is uninstalled or its data is cleared, so a backup can be restored afterwards.").arg(Mixxx.MobileLibrary.backupDirectory)
                        font.pixelSize: 10
                        color: "#7c7f98"
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }

                    FormRow {
                        Layout.fillWidth: true
                        spacing: 12

                        Skin.Button {
                            Layout.preferredHeight: 40
                            Layout.preferredWidth: 170
                            activeColor: Cutlab.Style.activeBorder
                            backgroundColor: Cutlab.Style.activeFill
                            normalColor: Cutlab.Style.activeBorder
                            font.weight: Cutlab.Style.weightStrong
                            text: qsTr("Back up now")
                            onClicked: {
                                const result = Mixxx.MobileLibrary.createBackup();
                                root.backupError = !result.ok;
                                root.backupMessage = result.message;
                                root.refreshBackups();
                            }
                        }

                        Text {
                            Layout.minimumWidth: 0
                            Layout.fillWidth: true
                            text: root.backupMessage
                            font.pixelSize: Cutlab.Style.textLabel
                            color: root.backupError ? Cutlab.Style.danger : Cutlab.Style.ok
                            wrapMode: Text.WordWrap
                        }
                    }

                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        visible: root.backupList.length === 0
                        text: qsTr("No backups yet.")
                        font.pixelSize: Cutlab.Style.textLabel
                        color: Cutlab.Style.textDim
                    }

                    Repeater {
                        model: root.backupList

                        FormRow {
                            id: backupRow

                            required property string modelData

                            Layout.fillWidth: true
                            spacing: 12

                            Text {
                                elide: Text.ElideRight
                                Layout.minimumWidth: 0
                                Layout.fillWidth: true
                                text: root.backupLabel(backupRow.modelData)
                                font.pixelSize: Cutlab.Style.textSmall
                                color: Theme.white
                            }

                            Skin.Button {
                                Layout.preferredHeight: 36
                                Layout.preferredWidth: 130
                                activeColor: Cutlab.Style.warning
                                backgroundColor: Cutlab.Style.warningFill
                                normalColor: Cutlab.Style.warning
                                font.weight: Cutlab.Style.weightStrong
                                text: qsTr("Restore")
                                onClicked: {
                                    restorePopup.backupName = backupRow.modelData;
                                    restorePopup.open();
                                }
                            }
                        }
                    }
                }
            }

            // ================= REKORDBOX STICK BACKUP =================
            // Copies the Rekordbox export of a USB stick to the device, see
            // library/rekordbox/rekordboxdrivebackup.h
            Rectangle {
                id: driveBackupCard

                property string message: ""
                property bool messageIsError: false

                Layout.fillWidth: true
                Layout.preferredHeight: driveBackupCol.implicitHeight + 24
                color: Theme.darkGray3
                radius: Cutlab.Style.radiusPanel
                border.color: Cutlab.Style.divider
                border.width: 1

                Connections {
                    target: Mixxx.MobileLibrary

                    function onDriveBackupFinished(message, error) {
                        driveBackupCard.message = message;
                        driveBackupCard.messageIsError = error;
                    }
                }

                ColumnLayout {
                    id: driveBackupCol
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 10

                    Text {
                        font.capitalization: Font.AllUppercase
                        font.letterSpacing: 0.8
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: qsTr("Rekordbox stick backup")
                        font.weight: Font.ExtraBold
                        font.pixelSize: 9
                        color: "#7c7f98"
                        Layout.fillWidth: true
                        // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                        Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                    }

                    Text {
                        Layout.minimumWidth: 0
                        text: qsTr("Copies the Rekordbox export of a USB stick (playlists, analysis and tracks) to %1/<name>. The copy appears under Rekordbox in the library like the stick itself, also when the stick is not plugged in. Backing up the stick again only copies what changed, and deletes what was removed from the stick.").arg("/storage/emulated/0/Music/Mixxx/Rekordbox")
                        font.pixelSize: 10
                        color: "#7c7f98"
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }

                    FormRow {
                        Layout.fillWidth: true
                        spacing: 12

                        Skin.Button {
                            Layout.preferredHeight: 40
                            Layout.preferredWidth: 170
                            enabled: !Mixxx.MobileLibrary.rekordboxDrivesLoading
                            activeColor: Cutlab.Style.neutral
                            backgroundColor: Cutlab.Style.raised
                            normalColor: Cutlab.Style.accentText
                            font.weight: Cutlab.Style.weightStrong
                            text: Mixxx.MobileLibrary.rekordboxDrivesLoading ? qsTr("Looking…") : qsTr("Find sticks")
                            onClicked: {
                                driveBackupCard.message = "";
                                Mixxx.MobileLibrary.refreshRekordboxDrives();
                            }
                        }

                        Text {
                            Layout.minimumWidth: 0
                            Layout.fillWidth: true
                            visible: !Mixxx.MobileLibrary.rekordboxDrivesLoading && Mixxx.MobileLibrary.rekordboxDrives.length === 0
                            text: qsTr("Plug in a stick and tap Find sticks.")
                            font.pixelSize: Cutlab.Style.textLabel
                            color: Cutlab.Style.textDim
                            wrapMode: Text.WordWrap
                        }
                    }

                    Repeater {
                        model: Mixxx.MobileLibrary.rekordboxDrives

                        FormRow {
                            id: driveRow

                            required property var modelData

                            Layout.fillWidth: true
                            spacing: 12

                            Skin.TextField {
                                id: driveBackupName

                                Layout.fillWidth: true
                                Layout.preferredHeight: 40
                                enabled: !Mixxx.MobileLibrary.driveBackupRunning
                                font.pixelSize: Cutlab.Style.textSmall
                                placeholderText: qsTr("Backup name")
                                text: driveRow.modelData.name
                            }

                            Skin.Button {
                                Layout.preferredHeight: 40
                                Layout.preferredWidth: 130
                                enabled: !Mixxx.MobileLibrary.driveBackupRunning && driveBackupName.text.trim().length > 0
                                activeColor: Cutlab.Style.activeBorder
                                backgroundColor: Cutlab.Style.activeFill
                                normalColor: Cutlab.Style.activeBorder
                                font.weight: Cutlab.Style.weightStrong
                                text: qsTr("BACK UP")
                                onClicked: {
                                    const error = Mixxx.MobileLibrary.backUpRekordboxDrive(driveRow.modelData.path, driveBackupName.text.trim());
                                    driveBackupCard.messageIsError = error.length > 0;
                                    driveBackupCard.message = error;
                                }
                            }
                        }
                    }

                    FormRow {
                        Layout.fillWidth: true
                        visible: Mixxx.MobileLibrary.driveBackupRunning
                        spacing: 12

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            ProgressBar {
                                Layout.fillWidth: true
                                from: 0
                                to: 1
                                value: Mixxx.MobileLibrary.driveBackupProgress
                            }
                            Text {
                                elide: Text.ElideRight
                                Layout.minimumWidth: 0
                                Layout.fillWidth: true
                                text: Mixxx.MobileLibrary.driveBackupFilesTotal > 0 ? qsTr("%1 of %2 files").arg(Mixxx.MobileLibrary.driveBackupFilesDone).arg(Mixxx.MobileLibrary.driveBackupFilesTotal) : qsTr("Reading the stick…")
                                font.pixelSize: Cutlab.Style.textLabel
                                color: Theme.white
                            }
                        }

                        Skin.Button {
                            Layout.preferredHeight: 40
                            Layout.preferredWidth: 130
                            activeColor: Cutlab.Style.danger
                            backgroundColor: Cutlab.Style.dangerFill
                            normalColor: Cutlab.Style.danger
                            font.weight: Cutlab.Style.weightStrong
                            text: qsTr("STOP")
                            onClicked: Mixxx.MobileLibrary.cancelDriveBackup()
                        }
                    }

                    Text {
                        Layout.minimumWidth: 0
                        Layout.fillWidth: true
                        visible: driveBackupCard.message.length > 0
                        text: driveBackupCard.message
                        font.pixelSize: Cutlab.Style.textLabel
                        color: driveBackupCard.messageIsError ? Cutlab.Style.danger : Cutlab.Style.ok
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }

    // ================= BARRA INFERIOR FIJA: ACCIONES Y ESTADO =================
    Rectangle {
        id: libraryAction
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
                color: root.isScanning ? Cutlab.Style.warningFill : (root.dirty ? Cutlab.Style.warningFill : Cutlab.Style.okFill)
                border.color: root.isScanning ? Cutlab.Style.warning : (root.dirty ? Cutlab.Style.warning : Cutlab.Style.ok)
                border.width: 1

                FormRow {
                    id: statusRow
                    anchors.centerIn: parent
                    spacing: 8
                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: root.isScanning ? "" : (root.dirty ? "●" : "✓")
                        font.weight: Cutlab.Style.weightStrong
                        font.pixelSize: Cutlab.Style.textSmall
                        color: (root.isScanning || root.dirty) ? Cutlab.Style.warning : Cutlab.Style.ok
                    }
                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: root.isScanning ? qsTr("Scanning...") : (root.dirty ? qsTr("Unsaved changes") : qsTr("Collection ready"))
                        font.weight: Font.DemiBold
                        font.pixelSize: 12
                        color: "#f1f1f6"
                    }
                }
            }

            Item { Layout.fillWidth: true }

            // Botón Re-escanear Pistas
            Rectangle {
                Layout.preferredHeight: 38
                Layout.preferredWidth: 160
                radius: Cutlab.Style.radiusControl
                color: rescanMouse.pressed ? Cutlab.Style.accent : (rescanMouse.containsMouse ? Cutlab.Style.accent : Cutlab.Style.accentDark)
                border.color: Cutlab.Style.accentText
                border.width: 1

                FormRow {
                    anchors.centerIn: parent
                    spacing: 6
                    Text { text: ""; font.pixelSize: Cutlab.Style.textLabel; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: root.isScanning ? qsTr("Scanning...") : qsTr("Scan tracks")
                        font.weight: Font.DemiBold
                        font.pixelSize: 12
                        color: "#f1f1f6"
                    }
                }

                MouseArea {
                    id: rescanMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    enabled: !root.isScanning
                    onClicked: {
                        if (Mixxx.Library && Mixxx.Library.rescanLibrary) {
                            Mixxx.Library.rescanLibrary();
                        }
                    }
                }
            }

            // Botón Descartar (visible si hay cambios)
            Rectangle {
                Layout.preferredHeight: 38
                Layout.preferredWidth: 110
                radius: Cutlab.Style.radiusControl
                visible: root.dirty
                color: discardMouse.pressed ? Cutlab.Style.textDim : (discardMouse.containsMouse ? Cutlab.Style.divider : Cutlab.Style.raised)
                border.color: Cutlab.Style.textDim
                border.width: 1

                Text {
                    elide: Text.ElideRight
                    anchors.centerIn: parent
                    text: qsTr("Discard")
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
                        root.load();
                        root.dirty = false;
                    }
                }
            }

            // Botón Guardar Preferencias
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
                        text: root.dirty ? qsTr("Save library") : qsTr("Saved")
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
                        root.save();
                    }
                }
            }
        }
    }

    // Re-analyzing the whole collection may replace the beatgrids corrected
    // by hand, so it asks first
    Popup {
        id: reanalyzePopup

        anchors.centerIn: Overlay.overlay
        width: Math.min(560, root.width - 40)
        modal: true
        dim: true
        padding: 18

        background: Rectangle {
            color: Cutlab.Style.panel
            radius: 0
            border.color: Cutlab.Style.warning
            border.width: 1
        }

        contentItem: ColumnLayout {
            spacing: 12

            Text {
                Layout.minimumWidth: 0
                Layout.fillWidth: true
                text: qsTr("Re-analyze the whole collection?")
                font.weight: Cutlab.Style.weightStrong
                font.pixelSize: Cutlab.Style.textBody
                color: Theme.white
                wrapMode: Text.WordWrap
            }

            Text {
                Layout.minimumWidth: 0
                Layout.fillWidth: true
                text: qsTr("The waveforms, keys and the rest of the analysis are done again in the background. You can keep the beatgrids or analyze them again too.")
                font.pixelSize: 10
                color: "#7c7f98"
                wrapMode: Text.WordWrap
            }

            Text {
                Layout.minimumWidth: 0
                Layout.fillWidth: true
                text: qsTr("Analyzing the beatgrids again replaces the ones you corrected by hand, unless you locked them. Locked beatgrids and those of Rekordbox are always kept.")
                font.pixelSize: Cutlab.Style.textLabel
                color: Cutlab.Style.warning
                wrapMode: Text.WordWrap
            }

            FormRow {
                Layout.fillWidth: true
                spacing: 10

                Skin.Button {
                    Layout.preferredHeight: 40
                    Layout.preferredWidth: 110
                    text: qsTr("Cancel")
                    onClicked: reanalyzePopup.close()
                }

                Item {
                    Layout.fillWidth: true
                }

                Skin.Button {
                    Layout.preferredHeight: 40
                    Layout.preferredWidth: 170
                    activeColor: Cutlab.Style.white
                    backgroundColor: Cutlab.Style.activeFill
                    normalColor: Cutlab.Style.white
                    font.weight: Cutlab.Style.weightStrong
                    text: qsTr("KEEP BEATGRIDS")
                    onClicked: {
                        Mixxx.MobileLibrary.analyzeAllTracks(false);
                        reanalyzePopup.close();
                    }
                }

                Skin.Button {
                    Layout.preferredHeight: 40
                    Layout.preferredWidth: 170
                    activeColor: Cutlab.Style.warning
                    backgroundColor: Cutlab.Style.warningFill
                    normalColor: Cutlab.Style.warning
                    font.weight: Cutlab.Style.weightStrong
                    text: qsTr("ALSO BEATGRIDS")
                    onClicked: {
                        Mixxx.MobileLibrary.analyzeAllTracks(true);
                        reanalyzePopup.close();
                    }
                }
            }
        }
    }

    Popup {
        id: restorePopup

        property string backupName: ""
        property bool restoring: false

        anchors.centerIn: Overlay.overlay
        width: Math.min(520, root.width - 40)
        modal: true
        dim: true
        closePolicy: restoring ? Popup.NoAutoClose : (Popup.CloseOnEscape | Popup.CloseOnPressOutside)
        padding: 18

        onAboutToShow: {
            restoring = false;
            restoreMessage.text = "";
        }

        background: Rectangle {
            color: Cutlab.Style.panel
            radius: 0
            border.color: Cutlab.Style.warning
            border.width: 1
        }

        contentItem: ColumnLayout {
            spacing: 12

            Text {
                Layout.minimumWidth: 0
                Layout.fillWidth: true
                text: qsTr("Restore the backup of %1?").arg(root.backupLabel(restorePopup.backupName))
                font.weight: Cutlab.Style.weightStrong
                font.pixelSize: Cutlab.Style.textBody
                color: Theme.white
                wrapMode: Text.WordWrap
            }

            Text {
                Layout.minimumWidth: 0
                Layout.fillWidth: true
                text: qsTr("Your current library and settings are replaced by the backup (a copy of them is kept). Mixxx closes; open it again to finish.")
                font.pixelSize: 10
                color: "#7c7f98"
                wrapMode: Text.WordWrap
            }

            Text {
                Layout.minimumWidth: 0
                id: restoreMessage

                Layout.fillWidth: true
                visible: text.length > 0
                font.pixelSize: Cutlab.Style.textLabel
                color: restorePopup.restoring ? Cutlab.Style.ok : Cutlab.Style.danger
                wrapMode: Text.WordWrap
            }

            FormRow {
                Layout.fillWidth: true
                spacing: 12
                visible: !restorePopup.restoring

                Item {
                    Layout.fillWidth: true
                }

                Skin.Button {
                    Layout.preferredHeight: 40
                    Layout.preferredWidth: 130
                    text: qsTr("Cancel")
                    onClicked: restorePopup.close()
                }

                Skin.Button {
                    Layout.preferredHeight: 40
                    Layout.preferredWidth: 150
                    activeColor: Cutlab.Style.warning
                    backgroundColor: Cutlab.Style.warningFill
                    normalColor: Cutlab.Style.warning
                    font.weight: Cutlab.Style.weightStrong
                    text: qsTr("Restore")
                    onClicked: {
                        const result = Mixxx.MobileLibrary.restoreBackup(restorePopup.backupName);
                        restorePopup.restoring = result.ok;
                        restoreMessage.text = result.message;
                    }
                }
            }
        }
    }
}
