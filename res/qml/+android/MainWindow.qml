import "." as Skin
import Mixxx 1.0 as Mixxx
import QtQuick 2.12
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import QtQuick.Shapes
import Qt5Compat.GraphicalEffects
import "Theme"
import "stems.js" as StemsText
import "Cutlab" as Cutlab
import "Library" as CutlabLibrary

Item {
    id: root

    required property ApplicationWindow applicationWindow
    property alias menuBar: nativeApplicationMenuLoader.item

    property bool editDeck: false
    // The library of the classic layout, when that layout is built
    property var classicLibrary: null
    property var focusedDeck: null
    property int viewMode: 1
    // The Cutlab performance screen (turntables, upright waveforms, pads and
    // a full screen library) or the classic Mixxx layout below it
    // Always the Cutlab screen: one interface, the classic one stays in the
    // code only
    property bool cutlabLayout: true

    function setCutlabLayout(on) {
        Mixxx.Application.setConfigValue("[Cutlab]", "layout", on ? "dj" : "classic");
        root.cutlabLayout = on;
    }
    // Items of the top bar hidden in Settings → Interface
    readonly property var hiddenTopBarItems: Mixxx.MobileApp.hiddenTopBarItems
    function topBarItemShown(name) {
        return root.hiddenTopBarItems.indexOf(name) < 0;
    }
    // The views of the top bar, by view mode
    readonly property var topBarViews: [{mode: 1, name: "dj"}, {mode: 3, name: "wave"}, {mode: 2, name: "lib"}, {mode: 0, name: "ctl"}]
    readonly property int shownTopBarViews: root.topBarViews.filter(view => root.topBarItemShown(view.name)).length
    // A hidden view is left for the first view still shown
    function leaveHiddenView() {
        const current = root.topBarViews.find(view => view.mode === root.viewMode);
        if (!current || root.topBarItemShown(current.name)) {
            return;
        }
        const first = root.topBarViews.find(view => root.topBarItemShown(view.name));
        if (first) {
            root.viewMode = first.mode;
        }
    }
    onHiddenTopBarItemsChanged: root.leaveHiddenView()
    Component.onCompleted: root.leaveHiddenView()
    property bool maximizeLibrary: viewMode === 2
    readonly property int numDecks: 4
    readonly property int numPreviewDecks: 1
    readonly property int numSamplers: 24
    readonly property int waveformOverviewTypeRgb: 2
    property bool show4decksOn: false
    readonly property bool show4decks: root.show4decksOn && root.height > 515 && root.topBarItemShown("4d")
    property bool showEffects: false
    property bool showSamplers: false

    function openQuickLoad(group) {
        if (root.cutlabLayout && cutlabView.item) {
            // The Cutlab library, or the music folders on the first start
            cutlabView.item.openLibrary(group || "");
            return;
        }
        quickLoadDrawer.targetDeck = (group && group.length > 0) ? group : "[Channel1]";
        quickLoadDrawer.open();
    }

    Loader {
        id: nativeApplicationMenuLoader

        active: Qt.platform.os === "osx" || (Mixxx.Application.supportsGlobalMenuBar && root.applicationWindow.visibility !== Window.FullScreen)

        sourceComponent: Skin.MainMenuBar {
            actions: applicationMenuActions
        }
    }
    Skin.ApplicationMenuCommands {
        id: applicationMenuCommands

        applicationWindow: root.applicationWindow

        onShowDeveloperToolsRequested: {
            devToolsWindow.show();
            devToolsWindow.raise();
            devToolsWindow.requestActivate();
        }
    }
    Skin.AutoDJPanel {
        id: autoDJPanel

        anchors.centerIn: Overlay.overlay
        parent: Overlay.overlay

        onQueueRequested: {
            if (root.cutlabLayout && cutlabView.item) {
                cutlabView.item.openQueue();
            } else {
                Mixxx.Library.showAutoDJ();
            }
        }
    }

    // Cutlab: the crossfader curve of the settings is kept in mixxx.cfg; the
    // desktop preferences apply it at startup, on Android this does.
    Item {
        id: crossfaderConfigApplier

        Mixxx.ControlProxy {
            id: startupXfaderMode

            group: "[Mixer Profile]"
            key: "xFaderMode"
        }
        Mixxx.ControlProxy {
            id: startupXfaderCurve

            group: "[Mixer Profile]"
            key: "xFaderCurve"
        }
        Mixxx.ControlProxy {
            id: startupXfaderReverse

            group: "[Mixer Profile]"
            key: "xFaderReverse"
        }
        Component.onCompleted: {
            const mode = Mixxx.Application.configValue("[Mixer Profile]", "xFaderMode", "");
            const curve = Mixxx.Application.configValue("[Mixer Profile]", "xFaderCurve", "");
            const reverse = Mixxx.Application.configValue("[Mixer Profile]", "xFaderReverse", "");
            // [AI-generated text, Claude (Anthropic) — start]
            // Cutlab 1.33.50 (Lui): with nothing chosen yet the crossfader is
            // constant power ("Smooth" in Ajustes): in the middle each deck
            // is at -3 dB, so the sum of two tracks does not get louder (the
            // stock additive mode puts both at full there)
            if (mode === "" && curve === "") {
                Mixxx.Application.setConfigValue("[Mixer Profile]", "xFaderMode", "1");
                Mixxx.Application.setConfigValue("[Mixer Profile]", "xFaderCurve", "1.0");
                startupXfaderMode.value = 1;
                startupXfaderCurve.value = 1.0;
            }
            // [AI-generated text, Claude (Anthropic) — end]
            if (mode !== "")
                startupXfaderMode.value = parseInt(mode);
            if (curve !== "")
                startupXfaderCurve.value = parseFloat(curve);
            if (reverse !== "")
                startupXfaderReverse.value = parseInt(reverse);
        }
    }
    Skin.ApplicationMenuActions {
        id: applicationMenuActions

        applicationWindow: root.applicationWindow
        commands: applicationMenuCommands
        numberOfDecks: root.show4decks ? root.numDecks : 2

        onFocusLibrarySearchRequested: {
            // The library stays loaded while hidden, show it first
            if (!(root.classicLibrary && root.classicLibrary.visible)) {
                root.viewMode = 2;
            }
            Qt.callLater(() => {
                if (root.classicLibrary && root.classicLibrary.item) {
                    root.classicLibrary.item.focusSearch();
                }
            });
        }
    }
    Skin.LibraryScanSummaryDialog {
    }
    Mixxx.ControlProxy {
        group: "[App]"
        key: "num_decks"

        onInitializedChanged: {
            value = root.numDecks;
        }
    }
    Mixxx.ControlProxy {
        group: "[App]"
        key: "num_samplers"

        onInitializedChanged: {
            value = root.numSamplers;
        }
    }
    Mixxx.ControlProxy {
        group: "[App]"
        key: "num_preview_decks"

        onInitializedChanged: {
            value = root.numPreviewDecks;
        }
    }
    Mixxx.ControlProxy {
        group: "[Waveform]"
        key: "WaveformOverviewType"

        onInitializedChanged: {
            value = root.waveformOverviewTypeRgb;
        }
    }
    Mixxx.ControlProxy {
        id: headSplitControl
        group: "[Master]"
        key: "headSplit"
    }
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.36: the classic Mixxx layout (top bar, effects, waveforms,
    // decks, mixer, library) is only built when it is used. It was built
    // hidden at every start, under the Cutlab screen: a second set of decks
    // and waveforms and all the effect units, seconds of the splash.
    // [AI-generated text, Claude (Anthropic) — end]
    Loader {
        id: classicLayout

        anchors.fill: parent
        active: !root.cutlabLayout
        visible: active

        sourceComponent: Component {
    Column {
        id: content

        anchors.fill: parent
        enabled: !quickLoadDrawer.opened && !settingsPopup.opened
        visible: !root.cutlabLayout

        move: Transition {
            NumberAnimation {
                duration: 150
                properties: "x,y"
            }
        }

        Rectangle {
            id: toolbar

            color: Theme.toolbarBackgroundColor
            height: 36
            radius: 1
            width: parent.width
            z: 20

            Text {
                id: logoText
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.white
                font.weight: Font.DemiBold
                font.pixelSize: 15
                font.letterSpacing: -0.2
                text: "Cutlab"
            }

            Skin.Button {
                id: showPreferencesButton
                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                height: 30
                width: 36
                activeColor: Theme.accentColor
                checked: settingsPopup.opened
                icon.height: 18
                icon.source: "images/gear.svg"
                icon.width: 18

                onClicked: {
                    if (!settingsPopup.opened) {
                        settingsPopup.open();
                    }
                }

            }

            // Progress of the stem separation, opens its queue
            Skin.Button {
                id: stemsIndicator

                readonly property bool active: Mixxx.Stems.pendingCount > 0

                anchors.right: showPreferencesButton.left
                anchors.rightMargin: active ? 6 : 0
                anchors.verticalCenter: parent.verticalCenter
                visible: active
                height: 30
                width: active ? stemsIndicatorMetrics.width + 20 : 0
                activeColor: Theme.accentColor
                backgroundColor: Mixxx.Stems.hold !== "" ? "#4a3a12" : "#25225b"
                normalColor: "#ffffff"
                font.weight: Font.DemiBold
                font.pixelSize: 11
                text: Mixxx.Stems.hold !== ""
                        ? `⏸ ${Mixxx.Stems.pendingCount}`
                        : `${Math.round(Mixxx.Stems.progress * 100)}% · ${Mixxx.Stems.pendingCount}`

                onClicked: stemsQueuePopup.open()

                TextMetrics {
                    id: stemsIndicatorMetrics

                    font.weight: Font.DemiBold
                    font.pixelSize: 11
                    text: stemsIndicator.text
                }
            }

            Flickable {
                id: toolbarFlickable
                anchors.left: logoText.right
                anchors.leftMargin: 8
                anchors.right: stemsIndicator.left
                anchors.rightMargin: 8
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                contentWidth: toolbarRow.implicitWidth
                flickableDirection: Flickable.HorizontalFlick
                boundsBehavior: Flickable.StopAtBounds
                clip: true

                RowLayout {
                    id: toolbarRow
                    anchors.verticalCenter: parent.verticalCenter
                    height: parent.height
                    spacing: 4

                    // Back to the Cutlab performance screen
                    Skin.Button {
                        Layout.preferredHeight: 30
                        Layout.preferredWidth: 64
                        activeColor: Theme.accentColor
                        text: "Cutlab"
                        font.pixelSize: 11
                        onClicked: root.setCutlabLayout(true)
                    }

                    Rectangle {
                        Layout.preferredHeight: 30
                        Layout.preferredWidth: 236 * root.shownTopBarViews / 4
                        visible: root.shownTopBarViews > 0
                        color: "#0e0d1a"
                        radius: 4
                        border.color: "#1d1b33"
                        border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 2
                            spacing: 2

                            Skin.Button {
                                Layout.fillHeight: true
                                Layout.fillWidth: true
                                activeColor: Theme.accentColor
                                backgroundColor: root.viewMode === 1 ? "#2a2940" : "transparent"
                                normalColor: root.viewMode === 1 ? "#ffffff" : "#9ca1b8"
                                text: "Mix"
                                font.weight: Font.DemiBold
                                font.pixelSize: 10
                                onClicked: root.viewMode = 1
                                visible: root.topBarItemShown("dj")
                            }

                            Skin.Button {
                                Layout.fillHeight: true
                                Layout.fillWidth: true
                                activeColor: Theme.accentColor
                                backgroundColor: root.viewMode === 3 ? "#2a2940" : "transparent"
                                normalColor: root.viewMode === 3 ? "#ffffff" : "#9ca1b8"
                                text: qsTr("Waves")
                                font.weight: Font.DemiBold
                                font.pixelSize: 10
                                onClicked: root.viewMode = 3
                                visible: root.topBarItemShown("wave")
                            }

                            Skin.Button {
                                Layout.fillHeight: true
                                Layout.fillWidth: true
                                activeColor: Theme.accentColor
                                backgroundColor: root.viewMode === 2 ? "#2a2940" : "transparent"
                                normalColor: root.viewMode === 2 ? "#ffffff" : "#9ca1b8"
                                text: qsTr("Library")
                                font.weight: Font.DemiBold
                                font.pixelSize: 10
                                onClicked: root.viewMode = 2
                                visible: root.topBarItemShown("lib")
                            }

                            Skin.Button {
                                Layout.fillHeight: true
                                Layout.fillWidth: true
                                activeColor: Theme.accentColor
                                backgroundColor: root.viewMode === 0 ? "#2a2940" : "transparent"
                                normalColor: root.viewMode === 0 ? "#ffffff" : "#9ca1b8"
                                text: qsTr("Controls")
                                font.weight: Font.DemiBold
                                font.pixelSize: 10
                                onClicked: root.viewMode = 0
                                visible: root.topBarItemShown("ctl")
                            }
                        }
                    }

                    Skin.Button {
                        id: quickLoadD1Button
                        visible: root.topBarItemShown("load1")
                        Layout.preferredHeight: 30
                        Layout.preferredWidth: 62
                        activeColor: "#ffffff"
                        backgroundColor: Qt.rgba(0.31, 0.49, 1.0, 0.18)
                        normalColor: "#908aff"
                        font.weight: Font.DemiBold
                        font.pixelSize: 10
                        text: qsTr("Load %1").arg(1)
                        onClicked: root.openQuickLoad("[Channel1]")
                    }

                    Skin.Button {
                        id: quickLoadD2Button
                        visible: root.topBarItemShown("load2")
                        Layout.preferredHeight: 30
                        Layout.preferredWidth: 62
                        activeColor: "#ffffff"
                        backgroundColor: Qt.rgba(1.0, 0.48, 0.24, 0.18)
                        normalColor: "#ff9f73"
                        font.weight: Font.DemiBold
                        font.pixelSize: 10
                        text: qsTr("Load %1").arg(2)
                        onClicked: root.openQuickLoad("[Channel2]")
                    }

                    Skin.Button {
                        id: showEffectsButton
                        visible: root.topBarItemShown("fx")
                        Layout.preferredHeight: 30
                        Layout.preferredWidth: 42
                        activeColor: "#ffffff"
                        backgroundColor: root.showEffects ? "#2a2940" : "#17162a"
                        normalColor: root.showEffects ? "#ffffff" : "#c9cce0"
                        checkable: true
                        checked: root.showEffects
                        text: "FX"
                        font.weight: Font.DemiBold
                        font.pixelSize: 10
                        onClicked: root.showEffects = !root.showEffects
                    }

                    Skin.Button {
                        id: xyPadButton
                        visible: root.topBarItemShown("xy")
                        Layout.preferredHeight: 30
                        Layout.preferredWidth: 54
                        activeColor: "#8b85ff"
                        backgroundColor: xyPadOverlay.visible ? "#2a2940" : "#17162a"
                        normalColor: xyPadOverlay.visible ? "#ffffff" : "#c9cce0"
                        checkable: true
                        checked: xyPadOverlay.visible
                        text: "XY"
                        font.weight: Font.DemiBold
                        font.pixelSize: 10
                        onClicked: xyPadOverlay.visible = !xyPadOverlay.visible
                    }

                    Skin.Button {
                        id: splitCueButton
                        visible: root.topBarItemShown("split")
                        Layout.preferredHeight: 30
                        Layout.preferredWidth: 52
                        activeColor: "#7fe6f2"
                        backgroundColor: headSplitControl.value > 0 ? "#2a2940" : "#17162a"
                        normalColor: headSplitControl.value > 0 ? "#ff9f73" : "#c9cce0"
                        checkable: true
                        checked: headSplitControl.value > 0
                        text: "Split"
                        font.weight: Font.DemiBold
                        font.pixelSize: 10
                        onClicked: {
                            headSplitControl.value = (headSplitControl.value > 0) ? 0 : 1;
                        }
                    }

                    Skin.Button {
                        id: autoDJButton

                        Layout.preferredHeight: 30
                        Layout.preferredWidth: 64
                        backgroundColor: autoDJEnabled.value > 0 ? Qt.rgba(0.17, 0.84, 0.48, 0.2) : "#17162a"
                        normalColor: autoDJEnabled.value > 0 ? "#2bd67b" : "#c9cce0"
                        text: qsTr("Auto DJ")
                        font.pixelSize: 10

                        onClicked: autoDJPanel.open()

                        Mixxx.ControlProxy {
                            id: autoDJEnabled

                            group: "[AutoDJ]"
                            key: "enabled"
                        }
                    }

                    // Asks before stopping, keeps its time across skin switches
                    Skin.MobileRecordButton {
                        id: recButton
                        visible: root.topBarItemShown("rec")
                        Layout.preferredHeight: 30
                        Layout.preferredWidth: implicitWidth
                    }

                    Skin.Button {
                        id: editDeckButton
                        Layout.preferredHeight: 30
                        Layout.preferredWidth: 42
                        activeColor: Theme.white
                        checkable: true
                        checked: root.editDeck
                        onCheckedChanged: root.editDeck = checked
                        text: qsTr("Edit")
                        visible: !root.applicationWindow.isMobile
                    }

                    Skin.Button {
                        id: show4DecksButton
                        Layout.preferredHeight: 30
                        Layout.preferredWidth: 42
                        activeColor: Theme.white
                        checkable: true
                        checked: root.show4decksOn
                        onCheckedChanged: root.show4decksOn = checked
                        text: "4D"
                        visible: root.height > 515 && root.topBarItemShown("4d")
                    }
                }
            }
        }

        Skin.EffectRow {
            id: effects
            visible: root.showEffects
            width: parent.width
        }

        SplitView {
            id: splitView

            height: parent.height - y
            orientation: Qt.Vertical
            width: parent.width

            handle: Rectangle {
                id: handleDelegate

                property color handleColor: SplitHandle.pressed || SplitHandle.hovered ? Theme.libraryPanelSplitterHandleActive : Theme.libraryPanelSplitterHandle
                property int handleSize: SplitHandle.pressed || SplitHandle.hovered ? 6 : 3

                clip: true
                color: Theme.libraryPanelSplitterBackground
                implicitHeight: 4
                implicitWidth: 8

                containmentMask: Item {
                    height: 8
                    width: splitView.width
                    x: (handleDelegate.width - width) / 2
                }

                RowLayout {
                    anchors.centerIn: parent

                    Repeater {
                        model: 3

                        Rectangle {
                            color: handleColor
                            height: handleSize
                            radius: handleSize
                            width: handleSize
                        }
                    }
                }
            }

            Item {
                id: waveforms

                readonly property real waveDeckBarHeight: root.viewMode === 3 ? Math.min(115, Math.max(86, Math.round(parent.height * 0.38))) : 0
                readonly property real scrollingHeight: Math.max(0, height - waveDeckBarHeight)

                SplitView.fillHeight: root.viewMode === 3
                SplitView.preferredHeight: {
                    if (root.viewMode === 3) return splitView.height;
                    if (root.viewMode === 0) return Math.round(splitView.height * 0.42);
                    if (root.viewMode === 2 || root.maximizeLibrary) return 0;
                    return Math.max(80, Math.min(130, Math.round(splitView.height * 0.32)));
                }
                visible: root.viewMode !== 2 && !root.maximizeLibrary

                FadeBehavior on visible {
                    fadeTarget: waveforms
                }

                Loader {
                    id: deck3waveform

                    readonly property string group: "[Channel3]"

                    active: root.show4decks
                    anchors.top: parent.top
                    height: waveforms.scrollingHeight / 4
                    width: root.width

                    sourceComponent: Component {
                        Skin.WaveformDisplay {
                            group: deck3waveform.group
                            isTouchMode: root.viewMode === 1

                            FadeBehavior on visible {
                                fadeTarget: deck3waveform
                            }
                        }
                    }
                }
                Skin.WaveformDisplay {
                    id: deck1waveform

                    anchors.top: root.show4decks ? deck3waveform.bottom : parent.top
                    group: "[Channel1]"
                    height: waveforms.scrollingHeight / (root.show4decks ? 4 : 2)
                    isTouchMode: root.viewMode === 1
                    width: root.width
                }
                Skin.WaveformDisplay {
                    id: deck2waveform

                    anchors.top: deck1waveform.bottom
                    group: "[Channel2]"
                    height: waveforms.scrollingHeight / (root.show4decks ? 4 : 2)
                    isTouchMode: root.viewMode === 1
                    width: root.width
                }
                Loader {
                    id: deck4waveform

                    readonly property string group: "[Channel4]"

                    active: root.show4decks
                    anchors.top: deck2waveform.bottom
                    height: waveforms.scrollingHeight / 4
                    width: root.width

                    sourceComponent: Component {
                        Skin.WaveformDisplay {
                            group: deck4waveform.group
                            isTouchMode: root.viewMode === 1

                            FadeBehavior on visible {
                                fadeTarget: deck4waveform
                            }
                        }
                    }
                }

                WaveDeckBar {
                    id: waveDeckBar
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: waveforms.waveDeckBarHeight
                    visible: root.viewMode === 3
                    z: 10
                }
            }
            Item {
                id: lowerSection

                SplitView.fillHeight: root.viewMode !== 3
                SplitView.minimumHeight: (root.viewMode === 1 && !root.maximizeLibrary) ? mixer.height : 60
                visible: root.viewMode !== 3

                Deck {
                    id: deck1

                    editMode: root.editDeck
                    group: "[Channel1]"
                    height: (root.viewMode === 2 || root.maximizeLibrary) ? 70 : root.show4decks ? mixer.height / 2 : mixer.height
                    minimized: root.viewMode === 2 || root.maximizeLibrary
                    visible: root.viewMode === 1 || root.viewMode === 2

                    Behavior on height {
                        SpringAnimation {
                            id: deck1HeightAnimation

                            damping: 0.2
                            duration: 500
                            spring: 2
                        }
                    }
                    states: [
                        State {
                            when: root.maximizeLibrary

                            AnchorChanges {
                                anchors.right: parent.horizontalCenter
                                target: deck1
                            }
                        }
                    ]

                    onToggleFocus: {
                        root.focusedDeck = (root.focusedDeck === deck1) ? null : deck1;
                    }

                    anchors {
                        left: parent.left
                        right: mixer.left
                        top: parent.top
                    }
                }
                Mixer {
                    id: mixer

                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    groups: [deck1.group, deck2.group, deck3.group, deck4.group]
                    height: implicitHeight
                    show4decks: root.show4decks
                    visible: root.viewMode === 1 && !root.maximizeLibrary
                    width: implicitWidth

                    Behavior on height {
                        SpringAnimation {
                            id: mixerHeightAnimation

                            damping: 0.2
                            duration: 500
                            spring: 2
                        }
                    }
                    states: [
                        State {
                            when: (!root.focusedDeck || root.width > 1400) && !root.maximizeLibrary

                            AnchorChanges {
                                anchors.horizontalCenter: parent.horizontalCenter
                                target: mixer
                            }
                        },
                        State {
                            when: root.maximizeLibrary || root.viewMode === 2

                            AnchorChanges {
                                anchors.horizontalCenter: parent.horizontalCenter
                                target: mixer
                            }
                            PropertyChanges {
                                target: deck1
                                width: root.width / 2
                            }
                            PropertyChanges {
                                target: deck2
                                width: root.width / 2
                            }
                        }
                    ]
                    transitions: Transition {
                        AnchorAnimation {
                            duration: 200
                        }
                    }
                    FadeBehavior on visible {
                        fadeTarget: mixer
                    }
                }
                Deck {
                    id: deck2

                    editMode: root.editDeck
                    group: "[Channel2]"
                    height: (root.viewMode === 2 || root.maximizeLibrary) ? 70 : root.show4decks ? mixer.height / 2 : mixer.height
                    minimized: root.viewMode === 2 || root.maximizeLibrary
                    visible: root.viewMode === 1 || root.viewMode === 2

                    Behavior on height {
                        SpringAnimation {
                            id: deck2HeightAnimation

                            damping: 0.2
                            duration: 500
                            spring: 2
                        }
                    }
                    states: [
                        State {
                            when: root.maximizeLibrary

                            AnchorChanges {
                                anchors.left: parent.horizontalCenter
                                target: deck2
                            }
                        }
                    ]

                    onToggleFocus: {
                        root.focusedDeck = (root.focusedDeck === deck2) ? null : deck2;
                    }

                    anchors {
                        left: mixer.right
                        right: parent.right
                        top: parent.top
                    }
                }
                Loader {
                    id: deck3

                    readonly property string group: "[Channel3]"

                    active: root.show4decks
                    height: active ? (root.maximizeLibrary ? 80 : mixer.height / 2) : 0

                    Behavior on height {
                        SpringAnimation {
                            id: deck3HeightAnimation

                            damping: 0.2
                            duration: 500
                            spring: 2
                        }
                    }
                    sourceComponent: Component {
                        Deck {
                            anchors.bottom: parent.bottom
                            anchors.left: parent.left
                            editMode: root.editDeck
                            group: deck3.group
                            minimized: root.maximizeLibrary
                        }
                    }
                    states: [
                        State {
                            when: root.maximizeLibrary

                            AnchorChanges {
                                anchors.right: parent.horizontalCenter
                                target: deck3
                            }
                        }
                    ]

                    anchors {
                        left: parent.left
                        right: mixer.left
                        top: deck1.bottom
                    }
                }
                Loader {
                    id: deck4

                    readonly property string group: "[Channel4]"

                    active: root.show4decks
                    height: active ? (root.maximizeLibrary ? 80 : mixer.height / 2) : 0

                    Behavior on height {
                        SpringAnimation {
                            id: deck4HeightAnimation

                            damping: 0.2
                            duration: 500
                            spring: 2
                        }
                    }
                    sourceComponent: Component {
                        Deck {
                            anchors.bottom: parent.bottom
                            anchors.right: parent.right
                            editMode: root.editDeck
                            group: deck4.group
                            minimized: root.maximizeLibrary
                        }
                    }
                    states: [
                        State {
                            when: root.maximizeLibrary

                            AnchorChanges {
                                anchors.left: parent.horizontalCenter
                                target: deck4
                            }
                        }
                    ]

                    anchors {
                        left: mixer.right
                        right: parent.right
                        top: deck2.bottom
                    }
                }

                // Skin.SamplerRow {
                //     id: samplers
                //     visible: root.showSamplers
                //     width: parent.width

                //     Skin.FadeBehavior on visible {
                //         fadeTarget: samplers
                //     }
                // }
                Loader {
                    id: library

                    Component.onCompleted: root.classicLibrary = library
                    Component.onDestruction: root.classicLibrary = null

                    // Once loaded, the library stays loaded (only hidden) when
                    // switching to another view, so it keeps its search,
                    // selection and scroll position, like the deck loaders.
                    // Hidden, it ignores the controller (see Library.qml).
                    property bool keepLoaded: false

                    active: keepLoaded || root.viewMode === 0 || root.viewMode === 2 || root.maximizeLibrary || root.height - mixer.height >= 400
                    onLoaded: keepLoaded = true
                    visible: root.viewMode === 0 || root.viewMode === 2 || root.maximizeLibrary || (root.viewMode === 1 && root.height - mixer.height >= 400)
                    width: parent.width

                    sourceComponent: Component {
                        Skin.Library {
                            anchors.fill: parent
                            acceptsController: !quickLoadDrawer.opened && !settingsPopup.opened
                        }
                    }
                    states: [
                        State {
                            when: root.viewMode === 0

                            AnchorChanges {
                                anchors.bottom: parent.bottom
                                anchors.top: parent.top
                                target: library
                            }
                            PropertyChanges {
                                target: library
                                visible: true
                            }
                        },
                        State {
                            when: (root.maximizeLibrary || root.viewMode === 2) && root.show4decks

                            AnchorChanges {
                                anchors.bottom: parent.bottom
                                anchors.top: deck4.bottom
                                target: library
                            }
                            PropertyChanges {
                                target: library
                                visible: true
                            }
                        },
                        State {
                            when: (root.maximizeLibrary || root.viewMode === 2) && !root.show4decks

                            AnchorChanges {
                                anchors.bottom: parent.bottom
                                anchors.top: deck1.bottom
                                target: library
                            }
                            PropertyChanges {
                                target: library
                                visible: true
                            }
                        },
                        State {
                            when: root.viewMode === 1 && root.height - mixer.height >= 400

                            AnchorChanges {
                                anchors.bottom: parent.bottom
                                anchors.top: mixer.bottom
                                target: library
                            }
                            PropertyChanges {
                                target: library
                                visible: true
                            }
                        },
                        State {
                            when: root.viewMode === 1 && root.height - mixer.height < 400

                            PropertyChanges {
                                target: library
                                visible: false
                            }
                        }
                    ]

                    anchors {
                        left: parent.left
                        right: parent.right
                        bottom: parent.bottom
                        top: root.viewMode === 0 ? parent.top : mixer.bottom
                    }
                }
            }
        }
    }
        }
    }
    Loader {
        id: cutlabView

        anchors.fill: parent
        active: root.cutlabLayout
        enabled: !quickLoadDrawer.opened && !settingsPopup.opened

        sourceComponent: Cutlab.DJView {
            onSettingsRequested: settingsPopup.open()
            onAutoDJRequested: autoDJPanel.open()
            onXyPadRequested: xyPadOverlay.visible = true
            onClassicLayoutRequested: root.setCutlabLayout(false)
        }
    }

    // A deck asked for DVS without an input: the DVS settings
    Connections {
        target: Mixxx.Application

        function onSoundInputSetupRequested() {
            settingsPopup.activeCategoryIndex = 2;
            if (!settingsPopup.opened) {
                settingsPopup.open();
            }
        }
    }

    // Cutlab: the controller drives the settings. BROWSE turned moves from
    // option to option, pressed changes it (like a tap), LOAD closes them.
    Mixxx.ControlProxy {
        id: modalOpen

        group: "[Cutlab]"
        key: "modal_open"
        value: settingsPopup.opened ? 1 : 0
    }
    Mixxx.ControlProxy {
        group: "[Cutlab]"
        key: "browse_press"
        onValueChanged: {
            if (settingsPopup.opened) {
                Mixxx.Cutlab.sendKey(Qt.Key_Space);
            }
        }
    }
    CutlabLibrary.Control {
        enabled: settingsPopup.opened

        onMoveVertical: offset => {
            for (let i = 0; i < Math.min(8, Math.abs(offset)); ++i) {
                Mixxx.Cutlab.sendKey(offset > 0 ? Qt.Key_Tab : Qt.Key_Backtab);
            }
        }
        onLoadSelectedTrack: (group, play) => settingsPopup.close()
        onLoadSelectedTrackIntoNextAvailableDeck: play => settingsPopup.close()
    }
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.32: Ajustes is built after the main screen (it was built
    // at startup with every page, the streaming one going online: most of
    // the wait at 95 % of the splash). settingsPopup is a stand-in with
    // what the rest of the window uses; the popup is created in the
    // background 3 s after startup, or right away when opened first.
    QtObject {
        id: settingsPopup

        readonly property bool opened: settingsLoader.item ? settingsLoader.item.opened : false
        property int activeCategoryIndex: -1
        onActiveCategoryIndexChanged: {
            if (settingsLoader.item && activeCategoryIndex >= 0) {
                settingsLoader.item.activeCategoryIndex = activeCategoryIndex;
            }
        }
        // 1.33.42 (Lui's crash log): opening Ajustes before it was built
        // made the Loader build it right inside the tap (asynchronous
        // switched off), and Qt crashed finishing a Connections in there
        // (QQmlConnections::connectSignalsToMethods). Now it is always built
        // in the background and opens as soon as it is ready (AI-generated, Claude)
        property bool openWhenLoaded: false
        function open() {
            if (settingsLoader.item) {
                settingsLoader.item.open();
                return;
            }
            openWhenLoaded = true;
            settingsLoader.active = true;
        }
        function close() {
            if (settingsLoader.item) {
                settingsLoader.item.close();
            }
        }
    }
    // 1.33.39: built 10 s in, not 3: building it takes ~1.3 s of the UI
    // thread (controller mappings, sound devices) and at 3 s it froze the
    // screen just after it appeared (Lui's log) (AI-generated, Claude)
    // 1.33.48: counted from when the whole screen is ready (main.qml calls
    // startDeferred), not from when this item is created. On a slow start
    // the 10 s ran out with the screen still being built, and building
    // Ajustes on top of it took the splash from ~7 s to 38 s (Lui's log of
    // 5/12). Built 6 s after the screen shows up (AI-generated, Claude)
    function startDeferred() {
        if (!settingsLoader.active) {
            settingsTimer.start();
        }
    }
    Timer {
        id: settingsTimer

        interval: 6000
        onTriggered: settingsLoader.active = true
    }
    Loader {
        id: settingsLoader

        active: false
        asynchronous: true
        onLoaded: {
            if (settingsPopup.activeCategoryIndex >= 0) {
                item.activeCategoryIndex = settingsPopup.activeCategoryIndex;
            }
            if (settingsPopup.openWhenLoaded) {
                settingsPopup.openWhenLoaded = false;
                Qt.callLater(() => {
                    if (settingsLoader.item) {
                        settingsLoader.item.open();
                    }
                });
            }
        }
        sourceComponent: Component {
            Skin.Settings {
                parent: root
                // (AI-generated, Claude: created on demand, see above)
                id: settingsPopupItem

                // [AI-generated text, Claude (Anthropic) — start]
                // Cutlab 1.33.11: Diagnóstico is switched in Ajustes › Acerca de;
                // the main screen picks it up when the settings close
                onClosed: {
                    if (cutlabView.item) {
                        cutlabView.item.showDiagnostics = Mixxx.Application.configValue("[Cutlab]", "diagnostics", "0") === "1";
                    }
                }
                // [AI-generated text, Claude (Anthropic) — end]

                height: root.applicationWindow.isMobile ? parent.height : Math.min(840, parent.height)
                modal: true
                width: root.applicationWindow.isMobile ? parent.width : Math.min(1400, parent.width)
                x: root.applicationWindow.isMobile ? 0 : Math.round((parent.width - width) / 2)
                y: root.applicationWindow.isMobile ? 0 : Math.round((parent.height - height) / 2)

                Overlay.modal: Rectangle {
                    id: overlayModal

                    readonly property bool hasHardwareAcceleration: Mixxx.Config.useAcceleration
                    property real radius: 12

                    anchors.fill: parent
                    color: Qt.alpha('#00080808', hasHardwareAcceleration ? 1.0 : 0.6)

                    Repeater {
                        model: hasHardwareAcceleration ? 1 : 0

                        GaussianBlur {
                            anchors.fill: overlayModal
                            deviation: 4
                            radius: Math.max(0, overlayModal.radius)
                            samples: 16
                            source: root.cutlabLayout ? cutlabView : classicLayout
                        }
                    }
                }
            }
        }
    }

    // ================= CONTROLLER ACCESS TO THE SCREENS =================
    // [Skin] controls that controller mappings can use:
    // - mobile_library_toggle: shows the LIB view, or returns to the previous
    //   view if it is shown (SHIFT+LOAD on the DDJ-400 and DDJ-FLX4)
    // - mobile_loader_deck1/2: opens the deck loader of deck 1/2
    // Besides, LOAD 1/2 open the deck loader when no library is on screen,
    // instead of loading the track selected in a library that can't be seen.
    property int viewModeBeforeLibrary: 1
    // A ControlProxy only connects to its control if it exists when the
    // proxy is created, so the proxies of these [Skin] controls only get
    // their key once their SkinControlCreator has created them.
    property bool mobileControlsCreated: false

    function toggleLibraryView() {
        if (root.cutlabLayout) {
            if (cutlabView.item) {
                cutlabView.item.toggleLibrary();
            }
            return;
        }
        if (root.viewMode === 2) {
            root.viewMode = root.viewModeBeforeLibrary === 2 ? 1 : root.viewModeBeforeLibrary;
        } else {
            root.viewModeBeforeLibrary = root.viewMode;
            root.viewMode = 2;
        }
    }

    Mixxx.SkinControlCreator {
        group: "[Skin]"
        key: "mobile_library_toggle"

        Component.onCompleted: root.mobileControlsCreated = true
    }

    Mixxx.ControlProxy {
        group: "[Skin]"
        key: root.mobileControlsCreated ? "mobile_library_toggle" : ""
        onValueChanged: value => {
            if (value > 0) {
                quickLoadDrawer.close();
                root.toggleLibraryView();
            }
        }
    }

    // Shows or hides the effects (FX), e.g. SHIFT + BEAT ▶ of the DDJ-FLX4
    property bool fxControlCreated: false

    Mixxx.SkinControlCreator {
        group: "[Skin]"
        key: "mobile_fx_toggle"

        Component.onCompleted: root.fxControlCreated = true
    }
    Mixxx.ControlProxy {
        group: "[Skin]"
        key: root.fxControlCreated ? "mobile_fx_toggle" : ""
        onValueChanged: value => {
            if (value > 0) {
                root.showEffects = !root.showEffects;
            }
        }
    }

    Repeater {
        model: 2

        Item {
            id: deckLoaderAccess

            required property int index
            readonly property string group: `[Channel${index + 1}]`
            property bool controlCreated: false

            Mixxx.SkinControlCreator {
                group: "[Skin]"
                key: `mobile_loader_deck${deckLoaderAccess.index + 1}`

                Component.onCompleted: deckLoaderAccess.controlCreated = true
            }

            Mixxx.ControlProxy {
                group: "[Skin]"
                key: deckLoaderAccess.controlCreated ? `mobile_loader_deck${deckLoaderAccess.index + 1}` : ""
                onValueChanged: value => {
                    if (value > 0) {
                        root.openQuickLoad(deckLoaderAccess.group);
                    }
                }
            }

            Mixxx.ControlProxy {
                group: deckLoaderAccess.group
                key: "LoadSelectedTrack"
                onValueChanged: value => {
                    if (value <= 0) {
                        return;
                    }
                    if (root.cutlabLayout && cutlabView.item && (cutlabView.item.libraryOpen || !cutlabView.item.knobMayOpenLibrary())) {
                        // The Cutlab library loads the track itself and
                        // closes; this same press must not open it again
                        return;
                    }
                    if (quickLoadDrawer.opened) {
                        // The library of the deck loader loads the track,
                        // close it afterwards
                        Qt.callLater(quickLoadDrawer.close);
                    } else if (!(root.classicLibrary && root.classicLibrary.visible)) {
                        // Deferred, so the library of the deck loader doesn't
                        // also handle this press and load a track right away
                        Qt.callLater(root.openQuickLoad, deckLoaderAccess.group);
                    }
                }
            }
        }
    }

    Skin.QuickLoadDrawer {
        id: quickLoadDrawer

        height: root.applicationWindow.isMobile ? parent.height : Math.min(840, parent.height)
        width: root.applicationWindow.isMobile ? parent.width : Math.min(1400, parent.width)
        x: root.applicationWindow.isMobile ? 0 : Math.round((parent.width - width) / 2)
        y: root.applicationWindow.isMobile ? 0 : Math.round((parent.height - height) / 2)
    }

    // The queue of the stem separation
    Popup {
        id: stemsQueuePopup

        anchors.centerIn: parent
        width: Math.min(640, parent.width - 20)
        height: Math.min(stemsQueueColumn.implicitHeight + 40, parent.height - 20)
        margins: 8
        modal: true
        padding: 16

        background: Rectangle {
            color: "#0e0d1a"
            radius: 10
            border.color: "#1d1b33"
            border.width: 1
        }

        Flickable {
            anchors.fill: parent
            contentHeight: stemsQueueColumn.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: stemsQueueColumn

                width: parent.width
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("Stems queue")
                        color: "#ffffff"
                        font.weight: Font.DemiBold
                        font.pixelSize: 15
                    }
                    Skin.Button {
                        implicitWidth: 90
                        implicitHeight: 32
                        activeColor: Theme.accentColor
                        backgroundColor: "#2a2940"
                        normalColor: "#ffffff"
                        font.weight: Font.DemiBold
                        text: qsTr("CLOSE")
                        onClicked: stemsQueuePopup.close()
                    }
                }

                Skin.StemsQueue {
                    Layout.fillWidth: true
                }
            }
        }
    }

    // Tells when a track was separated into stems
    Rectangle {
        id: stemsToast

        property string text: ""
        property bool isError: false

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 60
        z: 95
        visible: opacity > 0
        opacity: stemsToastTimer.running ? 1 : 0
        width: Math.min(560, parent.width - 40)
        implicitHeight: stemsToastText.implicitHeight + 20
        radius: 8
        color: isError ? "#4a1e1e" : "#1d1b33"
        border.color: isError ? "#ef5350" : "#66bb6a"
        border.width: 1

        Behavior on opacity {
            NumberAnimation {
                duration: 250
            }
        }

        Text {
            id: stemsToastText

            anchors.fill: parent
            anchors.margins: 10
            wrapMode: Text.WordWrap
            color: "#ffffff"
            font.pixelSize: 12
            text: stemsToast.text
        }

        MouseArea {
            anchors.fill: parent
            onClicked: stemsToastTimer.stop()
        }

        Timer {
            id: stemsToastTimer

            interval: 5000
        }

        Connections {
            target: Mixxx.Stems

            function onTrackFinished(location, name, error) {
                if (error === "canceled")
                    return;
                stemsToast.isError = error !== "";
                stemsToast.text = error === ""
                        ? qsTr("Stems ready: %1. If it is loaded on a deck, load it again to use them.").arg(name)
                        : qsTr("%1 couldn't be separated: %2").arg(name).arg(StemsText.errorText(error));
                stemsToastTimer.restart();
            }
        }
    }

    Skin.XYPad {
        id: xyPadOverlay
        visible: false
        z: 90
        anchors.centerIn: parent
        width: Math.min(680, parent.width - 24)
        height: Math.min(380, parent.height - 50)
        onCloseRequested: visible = false
    }
}
