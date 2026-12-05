import "." as Skin
import Mixxx 1.0 as Mixxx
import QtQuick 2.12
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window 2.12
import "Theme"

ApplicationWindow {
    id: root

    readonly property bool isMobile: Qt.platform.os === "android" || Qt.platform.os === "ios"
    // The main window of the skin, for the settings that depend on it
    readonly property var skinItem: content.item
    readonly property int designWidth: 1792
    readonly property int designHeight: 1008

    color: Theme.backgroundColor
    // Dark palette for the whole window: any Popup, Menu or Dialog that is not
    // styled by hand (Mixxx's own) inherits it instead of the light default
    palette {
        window: "#0e0d1a"
        windowText: "#f4f5fb"
        base: "#17162a"
        alternateBase: "#0e0d1a"
        text: "#f4f5fb"
        button: "#17162a"
        buttonText: "#f4f5fb"
        highlight: "#2b2766"
        highlightedText: "#ffffff"
        placeholderText: "#6e7390"
        mid: "#2a2940"
        midlight: "#1d1b33"
        dark: "#0b0a16"
        light: "#3a3858"
        toolTipBase: "#17162a"
        toolTipText: "#f4f5fb"
    }
    height: isMobile ? Screen.height : designHeight
    menuBar: content.item ? content.item.menuBar : null
    minimumHeight: isMobile ? 0 : 300
    minimumWidth: isMobile ? 0 : 680
    visible: true
    width: isMobile ? Screen.width : designWidth

    // Back (also swiping in from the edge of the screen) closes the window
    // when nothing on it takes the key, which quits Mixxx in the middle of a
    // set: on mobile it asks first.
    property bool quitConfirmed: false

    onClosing: close => {
        if (root.isMobile && !root.quitConfirmed) {
            close.accepted = false;
            quitPopup.open();
        }
    }

    function quit() {
        root.quitConfirmed = true;
        Qt.quit();
    }

    function updateVisibility() {
        if (!Mixxx.Core.ready) {
            return;
        }
        root.visibility = Mixxx.Config.configStartInFullscreenKey || isMobile
                ? Window.FullScreen
                : Window.Windowed;
    }

    function openQuickLoad(group) {
        if (content.item && typeof content.item.openQuickLoad === "function") {
            content.item.openQuickLoad(group);
        }
    }

    // The main window of the selected skin: "Classic" is MainWindow.qml
    // next to this file, the others are in Skins/<name>/MainWindow.qml
    function skinSource(skin) {
        if (skin === "Classic" || Mixxx.MobileApp.skinsIn(Qt.resolvedUrl("Skins/")).indexOf(skin) < 0) {
            return Qt.resolvedUrl("MainWindow.qml");
        }
        return Qt.resolvedUrl("Skins/" + skin + "/MainWindow.qml");
    }
    // The values of the Theme singleton before any skin changed them
    property var themeDefaults: null

    // A skin can change the shared colors (Theme) through a skinTheme
    // property of its main window, e.g. {"accentColor": "#635bff"}. The
    // values of the previous skin are undone first.
    function applySkinTheme(skinTheme) {
        if (root.themeDefaults === null) {
            const defaults = {};
            for (const key in Theme) {
                if (key !== "objectName" && typeof Theme[key] !== "function") {
                    defaults[key] = Theme[key];
                }
            }
            root.themeDefaults = defaults;
        }
        for (const key in root.themeDefaults) {
            Theme[key] = root.themeDefaults[key];
        }
        for (const key in (skinTheme || {})) {
            if (key in root.themeDefaults) {
                Theme[key] = skinTheme[key];
            } else {
                console.warn("Unknown Theme property in the skin:", key);
            }
        }
    }
    function loadSkin() {
        if (!Mixxx.Core.ready) {
            return;
        }
        content.setSource(root.skinSource(Mixxx.MobileApp.skin), {
            "applicationWindow": root
        });
    }

    Connections {
        target: Mixxx.Core
        function onReadyChanged() {
            console.info("CUTLAB-T core ready", Mixxx.Core.ready);
            root.updateVisibility();
            root.loadSkin();
        }
    }
    // Switched at once; the decks keep playing. The old skin is unloaded
    // first: both skins create the same [Skin] controls (e.g. SHIFT + LOAD of
    // a controller), which the new one can only create once the old one is
    // gone, and the Loader deletes the old one later.
    Connections {
        target: Mixxx.MobileApp
        function onSkinChanged() {
            content.source = "";
            skinSwitchTimer.restart();
        }
    }
    Timer {
        id: skinSwitchTimer

        interval: 150
        onTriggered: root.loadSkin()
    }

    Component.onCompleted: {
        console.info("CUTLAB-T window created, core ready:", Mixxx.Core.ready);
        root.updateVisibility();
        root.loadSkin();
    }

    Loader {
        id: content

        anchors.fill: parent

        active: Mixxx.Core.ready
        asynchronous: true
        onStatusChanged: {
            // 1.33.39: startup timing marks, grep CUTLAB-T (AI-generated, Claude)
            console.info("CUTLAB-T skin status", status);
            if (status === Loader.Ready) {
                root.applySkinTheme(item.skinTheme);
                // 1.33.48: what waits for the screen starts now (AI-generated, Claude)
                if (typeof item.startDeferred === "function") {
                    item.startDeferred();
                }
            }
            if (status === Loader.Error) {
                if (Mixxx.MobileApp.skin !== "Classic") {
                    // A broken skin must not lock the user out
                    console.error("Failed to load the skin", Mixxx.MobileApp.skin, "- using Classic");
                    Mixxx.MobileApp.skin = "Classic";
                    return;
                }
                console.error("Failed to load the Mixxx main window")
                root.quit()
            }
        }
    }
    // Updates found by the check at startup (see Mixxx.AppUpdate). Created
    // once the core is ready, like the rest of the UI that uses Mixxx.
    Loader {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        // Below the top bar of the skins, so that their buttons stay usable
        anchors.topMargin: 84
        z: 1000
        active: Mixxx.Core.ready
        sourceComponent: Skin.AppUpdateBanner {
            onInstallRequested: updateInstallPopup.open()
        }
    }

    Skin.AppUpdateInstallPopup {
        id: updateInstallPopup
    }

    Popup {
        id: quitPopup

        anchors.centerIn: Overlay.overlay
        width: Math.min(460, root.width - 40)
        height: Math.min(implicitHeight, root.height - 16)
        margins: 8
        modal: true
        dim: true
        padding: 18

        background: Rectangle {
            color: "#0e0d1a"
            radius: 16
            border.color: "#2a2940"
            border.width: 1
        }

        contentItem: ColumnLayout {
            spacing: 12

            Text {
                Layout.fillWidth: true
                text: qsTr("¿Cerrar Cutlab?")
                font.weight: Font.DemiBold
                font.pixelSize: 18
                color: Theme.white
                wrapMode: Text.WordWrap
            }

            Text {
                Layout.fillWidth: true
                text: qsTr("Se corta la música. Los temas cargados y los ajustes quedan guardados.")
                font.pixelSize: 13
                color: "#9ca1b8"
                wrapMode: Text.WordWrap
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Skin.Button {
                    Layout.preferredHeight: 44
                    Layout.preferredWidth: 150
                    text: qsTr("Seguir tocando")
                    onClicked: quitPopup.close()
                }

                Item {
                    Layout.fillWidth: true
                }

                Skin.Button {
                    Layout.preferredHeight: 44
                    Layout.preferredWidth: 150
                    activeColor: "#635bff"
                    backgroundColor: "#2b2766"
                    normalColor: "#f4f5fb"
                    font.weight: Font.DemiBold
                    text: qsTr("Cerrar")
                    onClicked: root.quit()
                }
            }
        }
    }

    Rectangle {
        id: splash
        anchors.fill: parent
        color: "#0b0d12"
        z: 99999
        visible: opacity > 0

        property real progress: 0.0
        property bool fadingOut: false

        opacity: fadingOut ? 0.0 : 1.0
        Behavior on opacity {
            NumberAnimation { duration: 250; easing.type: Easing.InOutQuad }
        }

        Timer {
            id: loadProgressTimer
            interval: 35
            running: !splash.fadingOut && splash.visible
            repeat: true
            onTriggered: {
                var isReady = (content.status === Loader.Ready && content.item !== null);

                // Gone as soon as the skin is loaded: it used to stay at
                // least 1.4 s, plus 0.3 s full and a 0.5 s fade
                if (!isReady) {
                    if (splash.progress < 0.35) {
                        splash.progress = Math.min(0.35, splash.progress + 0.045);
                    } else if (splash.progress < 0.75) {
                        splash.progress = Math.min(0.75, splash.progress + 0.025);
                    } else {
                        // 1.33.32: closes in on 98 % and never stops, it used
                        // to sit still at 94 % for the real load (AI-generated, Claude)
                        splash.progress += (0.98 - splash.progress) * 0.025;
                    }
                } else if (splash.introDone) {
                    splash.progress = 1.0;
                    loadProgressTimer.stop();
                    dismissTimer.start();
                } else {
                    splash.progress = Math.max(splash.progress, 0.94);
                }
            }
        }

        Timer {
            id: dismissTimer
            interval: 100
            repeat: false
            onTriggered: {
                console.info("CUTLAB-T splash out");
                splash.fadingOut = true;
            }
        }

        // [AI-generated text, Claude (Anthropic) — start]
        // Cutlab 1.32.6: an animated intro, like a motion graphics piece:
        // the square pops in with a little overshoot and a turn, the record
        // spins in, the cut slices across with a flash, "Cutlab" rises
        // letter by letter and the tagline closes its tracking. About 1.2 s;
        // the splash stays at least that long (see dismissTimer).
        // [AI-generated text, Claude (Anthropic) — end]
        property bool introDone: false

        SequentialAnimation {
            running: true
            ParallelAnimation {
                // The mark settles in: fade and a little growth, no spin
                NumberAnimation { target: square; property: "scale"; from: 0.9; to: 1; duration: 560; easing.type: Easing.OutCubic }
                NumberAnimation { target: square; property: "opacity"; from: 0; to: 1; duration: 360; easing.type: Easing.OutQuad }
                SequentialAnimation {
                    PauseAnimation { duration: 160 }
                    ParallelAnimation {
                        NumberAnimation { target: rings; property: "scale"; from: 0.94; to: 1; duration: 520; easing.type: Easing.OutCubic }
                        NumberAnimation { target: rings; property: "opacity"; from: 0; to: 1; duration: 360; easing.type: Easing.OutQuad }
                    }
                }
                // The cut: a clean slice and a soft light, not a flash
                SequentialAnimation {
                    PauseAnimation { duration: 460 }
                    ParallelAnimation {
                        NumberAnimation { target: slash; property: "scale"; from: 0.6; to: 1; duration: 300; easing.type: Easing.OutCubic }
                        NumberAnimation { target: slash; property: "opacity"; from: 0; to: 1; duration: 200 }
                        SequentialAnimation {
                            NumberAnimation { target: flash; property: "opacity"; from: 0; to: 0.22; duration: 90 }
                            NumberAnimation { target: flash; property: "opacity"; to: 0; duration: 380; easing.type: Easing.OutQuad }
                        }
                    }
                }
                SequentialAnimation {
                    PauseAnimation { duration: 560 }
                    NumberAnimation { target: wordmark; property: "reveal"; from: 0; to: 1; duration: 520; easing.type: Easing.OutQuad }
                }
                SequentialAnimation {
                    PauseAnimation { duration: 900 }
                    NumberAnimation { target: tagline; property: "opacity"; from: 0; to: 1; duration: 260 }
                }
            }
            ScriptAction { script: splash.introDone = true }
        }

        Column {
            id: splashContent
            anchors.centerIn: parent
            spacing: 16

            Item {
                id: logo
                anchors.horizontalCenter: parent.horizontalCenter
                width: 96
                height: 96

                Image {
                    id: square
                    anchors.fill: parent
                    opacity: 0
                    source: Qt.resolvedUrl("images/splash_square.svg")
                    sourceSize.width: 192
                    sourceSize.height: 192
                    smooth: true
                    antialiasing: true
                }
                Image {
                    id: rings
                    anchors.fill: parent
                    opacity: 0
                    source: Qt.resolvedUrl("images/splash_rings.svg")
                    sourceSize.width: 192
                    sourceSize.height: 192
                    smooth: true
                    antialiasing: true
                }
                Image {
                    id: slash
                    anchors.fill: parent
                    opacity: 0
                    source: Qt.resolvedUrl("images/splash_slash.svg")
                    sourceSize.width: 192
                    sourceSize.height: 192
                    smooth: true
                    antialiasing: true
                }
                Rectangle {
                    id: flash
                    anchors.fill: parent
                    anchors.margins: 5
                    radius: 22
                    color: "#ffffff"
                    opacity: 0
                }
            }

            // "Cutlab", letter by letter: each one rises and fades in
            Row {
                id: wordmark
                property real reveal: 0
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 0

                Repeater {
                    model: ["C", "u", "t", "l", "a", "b"]

                    Text {
                        required property string modelData
                        required property int index
                        readonly property real t: Math.max(0, Math.min(1, wordmark.reveal * 6 - index * 0.75))
                        color: "#f4f5fb"
                        font.pixelSize: 34
                        font.weight: Font.DemiBold
                        font.letterSpacing: -0.5
                        text: modelData
                        opacity: t
                        transform: Translate { y: (1 - t) * (1 - t) * 10 }
                    }
                }
            }

            Text {
                id: tagline
                anchors.horizontalCenter: parent.horizontalCenter
                opacity: 0
                color: "#8b85ff"
                font.pixelSize: 12
                font.weight: Font.Medium
                font.letterSpacing: 2.2
                text: ""
            }

            Item {
                height: 10
                width: 1
            }

            // A thin line that fills while it loads
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 160
                height: 2
                radius: 1
                color: "#1d1b33"
                opacity: tagline.opacity

                Rectangle {
                    width: Math.max(2, parent.width * splash.progress)
                    height: parent.height
                    radius: 1
                    color: "#8b85ff"

                    Behavior on width {
                        NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                    }
                }
            }
        }
    }
}
