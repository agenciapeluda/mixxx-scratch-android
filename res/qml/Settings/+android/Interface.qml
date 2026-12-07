import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Qt5Compat.GraphicalEffects
import Mixxx 1.0 as Mixxx
import "." as Setting
import "../Deck" as DeckComponents
import "." as SettingComponents
import ".." as Skin
import "../Theme"
import "../Cutlab" as Cutlab

Category {
    id: root

    function load() {
        loadInterface();
        loadDeck();
        errorMessage.text = "";
    }

    function loadDeck() {
        cueModeInput.currentIndex = Mixxx.Config.controlCueDefault;
        setIntroStartToMainCueInput.selected = Mixxx.Config.controlSetIntroStartAtMainCue ? "on" : "off";
        trackTimeDisplayInput.selected = trackTimeDisplayInput.options[Mixxx.Config.controlPositionDisplay] || "elapsed";
        timeMode.currentIndex = Mixxx.Config.controlTimeFormat;
        doublePressLoadToCloneInput.selected = Mixxx.Config.controlCloneDeckOnLoadDoubleTap ? "on" : "off";
        trackLoadPointInput.currentIndex = Mixxx.Config.controlCueRecall;
        loadingTrackWhenPlayingInput.selected = loadingTrackWhenPlayingInput.options[Mixxx.Config.controlLoadWhenDeckPlaying] || "reject";
        resetOnTrackLoadInput.selected = resetOnTrackLoadInput.options[Mixxx.Config.controlSpeedAutoReset] || "none";
        sliderRangeInput.currentIndex = sliderRangeInput.values.indexOf(Mixxx.Config.controlRateRange);
        if (sliderRangeInput.currentIndex === -1) {
            sliderRangeInput.values.push(Mixxx.Config.controlRateRange);
            sliderRangeInput.model.push(`${Mixxx.Config.controlRateRange}%`);
            sliderRangeInput.currentIndex = sliderRangeInput.model.length - 1;
        }
        syncModeInput.selected = syncModeInput.options[Mixxx.Config.bpmSyncLockAlgorithm] || "follow soft leader";
        sliderOrientationInput.selected = Mixxx.Config.controlRateDir === -1 ? "down" : "up";
        keylockModeInput.selected = keylockModeInput.options[Mixxx.Config.controlKeylockMode] || "original key";
        keyunlockModeInput.selected = keyunlockModeInput.options[Mixxx.Config.controlKeyunlockMode] || "reset key";
        pitchBendBehaviourInput.selected = pitchBendBehaviourInput.options[Mixxx.Config.controlPitchBendBehaviour] || "abrupt jump";
        adjustmentButtonsTemporaryCoarseInput.value = Mixxx.Config.controlRateTempCoarse * 100;
        adjustmentButtonsTemporaryFineInput.value = Mixxx.Config.controlRateTempFine * 100;
        adjustmentButtonsPermanentCoarseInput.value = Mixxx.Config.controlRatePermCoarse * 100;
        adjustmentButtonsPermanentFineInput.value = Mixxx.Config.controlRatePermFine * 100;
        rampingSensitivityInput.value = Mixxx.Config.controlRateRampSensitivity;
        // Cutlab 1.33.51: the brake of PLAY (AI-generated, Claude)
        playBrakeInput.selected = playBrakeInput.options[parseInt(Mixxx.Application.configValue("[Cutlab]", "play_brake", "1"))] || playBrakeInput.options[1];
        playRampInput.selected = Mixxx.Application.configValue("[Cutlab]", "play_ramp", "0") === "1" ? playRampInput.options[1] : playRampInput.options[0];
        decksTab.dirty = false;
    }

    function loadInterface() {
        tooltipsInput.selected = tooltipsInput.options[Mixxx.Config.libraryTooltips] || "off";
        disableScreensaverInput.selected = disableScreensaverInput.options[Mixxx.Config.libraryInhibitScreensaver] || "no";
        startFullscreenInput.selected = Mixxx.Config.configStartInFullscreenKey ? "on" : "off";
        autoHideMenuBarInput.selected = Mixxx.Config.libraryHideMenuBar ? "on" : "off";
        searchCompletionInput.selected = Mixxx.Config.libraryEnableSearchCompletions ? "on" : "off";
        searchHistoryKeyboardInput.selected = Mixxx.Config.libraryEnableSearchHistoryShortcuts ? "on" : "off";
        bpmPrecisionInput.value = Mixxx.Config.libraryBpmColumnPrecision;
        libraryRowHeightInput.value = Mixxx.Config.libraryRowHeight;
        trackPaletteComboBox.currentIndex = Math.max(0, trackPaletteComboBox.model.indexOf(Mixxx.Config.configTrackColorPalette));
        hotcuePaletteComboBox.currentIndex = Math.max(0, hotcuePaletteComboBox.model.indexOf(Mixxx.Config.configHotcueColorPalette));
        keyPaletteInput.selected = Mixxx.Config.configKeyColorsEnabled ? "on" : "off";
        keyPaletteComboBox.currentIndex = Math.max(0, keyPaletteComboBox.model.indexOf(Mixxx.Config.configKeyColorPalette));

        colorPane.hotcuePaletteColorIndex = Mixxx.Config.controlHotcueDefaultColorIndex;
        if (colorPane.hotcuePaletteColorIndex < 0)
            colorPane.hotcuePaletteColorIndex = colorPane.defaultPalette.length - 1;
        hotcuePaletteInput.currentIndex = colorPane.hotcuePaletteColorIndex;

        colorPane.loopPaletteColorIndex = Mixxx.Config.controlLoopDefaultColorIndex;
        if (colorPane.loopPaletteColorIndex < 0)
            colorPane.loopPaletteColorIndex = colorPane.defaultPalette.length - 2;
        loopPaletteInput.currentIndex = colorPane.loopPaletteColorIndex;

        colorPane.jumpPaletteColorIndex = colorPane.defaultPalette.length - 3;
        jumpPaletteInput.currentIndex = colorPane.jumpPaletteColorIndex;

        themeColorTab.dirty = false;
    }

    function resetDeck() {
        loadDeck();
    }

    function resetInterface() {
        loadInterface();
    }

    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.11: one way to save (the grid shell saves on every change)
    readonly property bool dirty: decksTab.dirty || themeColorTab.dirty
    function save() {
        if (decksTab.dirty) {
            root.saveDeck();
        }
        if (themeColorTab.dirty) {
            root.saveInterface();
        }
    }
    function reset() {
        root.resetDeck();
        root.resetInterface();
    }
    // [AI-generated text, Claude (Anthropic) — end]
    function saveDeck() {
        Mixxx.Config.controlCueDefault = cueModeInput.currentIndex;
        Mixxx.Config.controlSetIntroStartAtMainCue = setIntroStartToMainCueInput.selected === "on";
        Mixxx.Config.controlPositionDisplay = trackTimeDisplayInput.options.indexOf(trackTimeDisplayInput.selected);
        Mixxx.Config.controlTimeFormat = timeMode.currentIndex;
        Mixxx.Config.controlCloneDeckOnLoadDoubleTap = doublePressLoadToCloneInput.selected === "on";
        Mixxx.Config.controlCueRecall = trackLoadPointInput.currentIndex;
        Mixxx.Config.controlLoadWhenDeckPlaying = loadingTrackWhenPlayingInput.options.indexOf(loadingTrackWhenPlayingInput.selected);
        Mixxx.Config.controlSpeedAutoReset = resetOnTrackLoadInput.options.indexOf(resetOnTrackLoadInput.selected);
        for (let i = 0; i < deckRateRange.count; i++) {
            deckRateRange.objectAt(i).value = sliderRangeInput.values[sliderRangeInput.currentIndex];
        }
        Mixxx.Config.controlRateRange = sliderRangeInput.values[sliderRangeInput.currentIndex];
        Mixxx.Config.bpmSyncLockAlgorithm = syncModeInput.options.indexOf(syncModeInput.selected);
        for (let i = 0; i < deckRateDirection.count; i++) {
            deckRateDirection.objectAt(i).value = sliderOrientationInput.selected === "down" ? -1 : 1;
        }
        Mixxx.Config.controlRateDir = sliderOrientationInput.selected === "down" ? -1 : 1;
        Mixxx.Config.controlKeylockMode = keylockModeInput.options.indexOf(keylockModeInput.selected);
        Mixxx.Config.controlKeyunlockMode = keyunlockModeInput.options.indexOf(keyunlockModeInput.selected);
        Mixxx.Config.controlPitchBendBehaviour = pitchBendBehaviourInput.options.indexOf(pitchBendBehaviourInput.selected);
        Mixxx.Config.controlRateTempCoarse = adjustmentButtonsTemporaryCoarseInput.value / 100;
        Mixxx.Config.controlRateTempFine = adjustmentButtonsTemporaryFineInput.value / 100;
        Mixxx.Config.controlRatePermCoarse = adjustmentButtonsPermanentCoarseInput.value / 100;
        Mixxx.Config.controlRatePermFine = adjustmentButtonsPermanentFineInput.value / 100;
        Mixxx.Config.controlRateRampSensitivity = rampingSensitivityInput.value;
        // Cutlab 1.33.51: the brake of PLAY (AI-generated, Claude)
        Mixxx.Application.setConfigValue("[Cutlab]", "play_brake", String(Math.max(0, playBrakeInput.options.indexOf(playBrakeInput.selected))));
        Mixxx.Application.setConfigValue("[Cutlab]", "play_ramp", playRampInput.selected === playRampInput.options[1] ? "1" : "0");
        loadDeck();
    }

    function saveInterface() {
        Mixxx.Config.libraryTooltips = tooltipsInput.options.indexOf(tooltipsInput.selected);
        Mixxx.Config.libraryInhibitScreensaver = disableScreensaverInput.options.indexOf(disableScreensaverInput.selected);
        Mixxx.Config.configStartInFullscreenKey = startFullscreenInput.selected === "on";
        Mixxx.Config.libraryHideMenuBar = autoHideMenuBarInput.selected === "on";
        Mixxx.Config.libraryEnableSearchCompletions = searchCompletionInput.selected === "on";
        Mixxx.Config.libraryEnableSearchHistoryShortcuts = searchHistoryKeyboardInput.selected === "on";
        Mixxx.Config.libraryBpmColumnPrecision = bpmPrecisionInput.value;
        Mixxx.Config.libraryRowHeight = libraryRowHeightInput.value;
        Mixxx.Config.configTrackColorPalette = trackPaletteComboBox.model[trackPaletteComboBox.currentIndex];
        Mixxx.Config.configHotcueColorPalette = hotcuePaletteComboBox.model[hotcuePaletteComboBox.currentIndex];
        Mixxx.Config.configKeyColorsEnabled = keyPaletteInput.selected === "on";
        Mixxx.Config.configKeyColorPalette = keyPaletteComboBox.model[keyPaletteComboBox.currentIndex];
        Mixxx.Config.controlHotcueDefaultColorIndex = hotcuePaletteInput.currentIndex;
        Mixxx.Config.controlLoopDefaultColorIndex = loopPaletteInput.currentIndex;
        loadInterface();
    }

    label: qsTr("Interface")
    selectedIndex: 0
    // 1.33.14: one page, as in the prototype (the decks rows moved up)
    tabs: []

    Component.onCompleted: {
        root.load();
    }

    Mixxx.ControlProxy {
        id: numDecks
        group: "[App]"
        key: "num_decks"
    }

    Instantiator {
        id: deckRateRange
        model: numDecks.value
        Mixxx.ControlProxy {
            required property int index
            group: `[Channel${index + 1}]`
            key: "rateRange"
        }
    }

    Instantiator {
        id: deckRateDirection
        model: numDecks.value
        Mixxx.ControlProxy {
            required property int index
            group: `[Channel${index + 1}]`
            key: "rate_dir"
        }
    }

    // MAIN CONTENT CONTAINER
    Item {
        anchors.bottom: buttonActions.top
        anchors.bottomMargin: 8
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top

        // ================= TAB 0: APARIENCIA & COLORES =================
        Item {
            id: themeColorTab
            property bool dirty: false
            anchors.fill: parent
            visible: root.selectedIndex === 0

            ScrollView {

                // As wide as the screen: the content wraps instead of

                // running off the right edge on a narrow phone

                contentWidth: availableWidth

                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                id: themeScrollView
                anchors.fill: parent
                clip: true

                ColumnLayout {
                    width: themeScrollView.availableWidth
                    spacing: 12

                    // [AI-generated text, Claude (Anthropic) — start]
                    // Cutlab 1.33.14: the groups and rows of the prototype ("Interfaz y decks"), in its order and words; the rest stays below
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 12
                        Layout.rightMargin: 12
                        spacing: 10

                        Text {
                            Layout.fillWidth: true
                            Layout.topMargin: 8
                            elide: Text.ElideRight
                            text: qsTr("PANTALLA")
                            color: "#7c7f98"
                            font.pixelSize: 9
                            font.weight: Font.ExtraBold
                            font.letterSpacing: 0.8
                            Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                        }
                        FormRow {
                            Layout.fillWidth: true
                            Text { Layout.fillWidth: true; text: qsTr("Idioma"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                            Skin.ComboBox {
                                id: languageInput

                                function syncCurrentIndex() {
                                    currentIndex = Math.max(0, indexOfValue(Mixxx.Language.locale));
                                }

                                Layout.preferredWidth: 220
                                popupMaxItem: 10
                                textRole: "label"
                                valueRole: "locale"
                                model: [{
                                        "locale": "",
                                        "label": qsTr("System default")
                                    }].concat(Mixxx.Language.availableLocales.map(entry => ({
                                            "locale": entry.locale,
                                            "label": entry.nativeName === entry.name ? entry.name : `${entry.nativeName} – ${entry.name}`
                                        })))

                                Component.onCompleted: syncCurrentIndex()
                                onModelChanged: Qt.callLater(syncCurrentIndex)
                                // Wait for the popup to close: the texts of its items are
                                // rebuilt by the change.
                                onActivated: {
                                    const locale = currentValue;
                                    Qt.callLater(() => {
                                        if (locale !== Mixxx.Language.locale) {
                                            languageRestartHint.visible = true;
                                            Mixxx.Language.locale = locale;
                                        }
                                    });
                                }

                                Connections {
                                    function onLocaleChanged() {
                                        languageInput.syncCurrentIndex();
                                    }

                                    target: Mixxx.Language
                                }
                            }
                        }
                        Text {
                            Layout.minimumWidth: 0
                            id: languageRestartHint

                            Layout.fillWidth: true
                            visible: false
                            text: qsTr("Library and effect names change after restarting Mixxx.")
                            color: Cutlab.Style.warning
                            font.pixelSize: Cutlab.Style.textLabel
                            wrapMode: Text.WordWrap
                        }
                        FormRow {
                            Layout.fillWidth: true
                            Text { Layout.fillWidth: true; text: qsTr("Pantalla encendida"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                            RatioChoice {
                                id: disableScreensaverInput
                                options: ["no", "while running", "while playing"]
                                onSelectedChanged: themeColorTab.dirty = true
                            }
                        }
                    }
                    // [AI-generated text, Claude (Anthropic) — end]

                    // [AI-generated text, Claude (Anthropic) — start]
                    // Cutlab 1.33.14: the groups and rows of the prototype ("Interfaz y decks"), in its order and words; the rest stays below
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 12
                        Layout.rightMargin: 12
                        spacing: 10

                        Text {
                            Layout.fillWidth: true
                            Layout.topMargin: 8
                            elide: Text.ElideRight
                            text: qsTr("TIEMPO")
                            color: "#7c7f98"
                            font.pixelSize: 9
                            font.weight: Font.ExtraBold
                            font.letterSpacing: 0.8
                            Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                        }
                        FormRow {
                            Layout.fillWidth: true
                            Text { Layout.fillWidth: true; text: qsTr("Formato"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                            Skin.ComboBox {
                                id: timeMode
                                Layout.preferredWidth: 200
                                model: [
                                    DeckComponents.TrackTime.Mode.Traditional,
                                    DeckComponents.TrackTime.Mode.TraditionalCoarse,
                                    DeckComponents.TrackTime.Mode.Seconds,
                                    DeckComponents.TrackTime.Mode.SecondsLong,
                                    DeckComponents.TrackTime.Mode.KiloSeconds,
                                    DeckComponents.TrackTime.Mode.HectoSeconds
                                ]
                                contentItem: Content {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 20
                                    mode: timeMode.model[timeMode.currentIndex]
                                }
                                onCurrentIndexChanged: decksTab.dirty = true
                            }
                        }
                        FormRow {
                            Layout.fillWidth: true
                            Text { Layout.fillWidth: true; text: qsTr("Mostrar"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                            RatioChoice {
                                id: trackTimeDisplayInput
                                options: ["elapsed", "remaining", "both"]
                                onSelectedChanged: decksTab.dirty = true
                            }
                        }
                    }
                    // [AI-generated text, Claude (Anthropic) — end]

                    // [AI-generated text, Claude (Anthropic) — start]
                    // Cutlab 1.33.14: the groups and rows of the prototype ("Interfaz y decks"), in its order and words; the rest stays below
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 12
                        Layout.rightMargin: 12
                        spacing: 10

                        Text {
                            Layout.fillWidth: true
                            Layout.topMargin: 8
                            elide: Text.ElideRight
                            text: qsTr("PITCH Y SYNC")
                            color: "#7c7f98"
                            font.pixelSize: 9
                            font.weight: Font.ExtraBold
                            font.letterSpacing: 0.8
                            Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                        }
                        FormRow {
                            Layout.fillWidth: true
                            Text { Layout.fillWidth: true; text: qsTr("Rango del pitch"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                            Skin.ComboBox {
                                id: sliderRangeInput
                                readonly property list<int> values: [4, 6, 8, 10, 16, 24, 50, 90]
                                Layout.preferredWidth: 200
                                model: ["4%", qsTr("6% (semitone)"), "8% (Technics)", "10%", "16%", "24%", "50%", "90%"]
                                onCurrentIndexChanged: decksTab.dirty = true
                            }
                        }
                        FormRow {
                            Layout.fillWidth: true
                            Text { Layout.fillWidth: true; text: qsTr("Fader de pitch"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                            RatioChoice {
                                id: sliderOrientationInput
                                options: ["down", "up"]
                                onSelectedChanged: decksTab.dirty = true
                            }
                        }
                        FormRow {
                            Layout.fillWidth: true
                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                spacing: 1
                                Text { Layout.fillWidth: true; text: qsTr("Sync"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                                Text { Layout.fillWidth: true; text: qsTr("Seguir al líder: si cambiás el BPM del que manda, el otro lo sigue"); color: "#7c7f98"; font.pixelSize: 10; wrapMode: Text.WordWrap; Layout.minimumWidth: 0 }
                            }
                            RatioChoice {
                                id: syncModeInput
                                options: ["follow soft leader", "use steady"]
                                onSelectedChanged: decksTab.dirty = true
                            }
                        }
                        FormRow {
                            Layout.fillWidth: true
                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                spacing: 1
                                Text { Layout.fillWidth: true; text: qsTr("Al cargar un tema"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                                Text { Layout.fillWidth: true; text: qsTr("Qué vuelve a cero"); color: "#7c7f98"; font.pixelSize: 10; wrapMode: Text.WordWrap; Layout.minimumWidth: 0 }
                            }
                            RatioChoice {
                                id: resetOnTrackLoadInput
                                options: ["none", "key", "both", "tempo"]
                                onSelectedChanged: decksTab.dirty = true
                            }
                        }
                        FormRow {
                            Layout.fillWidth: true
                            Text { Layout.fillWidth: true; text: qsTr("Keylock"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                            RatioChoice {
                                id: keylockModeInput
                                options: ["original key", "current key"]
                                onSelectedChanged: decksTab.dirty = true
                            }
                        }
                        FormRow {
                            Layout.fillWidth: true
                            Text { Layout.fillWidth: true; text: qsTr("Al apagar keylock"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                            RatioChoice {
                                id: keyunlockModeInput
                                options: ["reset key", "keep key"]
                                onSelectedChanged: decksTab.dirty = true
                            }
                        }
                        FormRow {
                            Layout.fillWidth: true
                            Text { Layout.fillWidth: true; text: qsTr("Pitch bend"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                            RatioChoice {
                                id: pitchBendBehaviourInput
                                options: ["abrupt jump", "smooth ramping"]
                                onSelectedChanged: decksTab.dirty = true
                            }
                        }
                        FormRow {
                            Layout.fillWidth: true
                            Text { Layout.fillWidth: true; text: qsTr("Rampa del pitch bend"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                            SettingComponents.Slider {
                                id: rampingSensitivityInput
                                Layout.preferredWidth: 200
                                max: 2500
                                min: 100
                                value: 250
                                wheelStep: 50
                                onValueChanged: decksTab.dirty = true
                            }
                        }
                    }
                    // [AI-generated text, Claude (Anthropic) — end]

                    // [AI-generated text, Claude (Anthropic) — start]
                    // Cutlab 1.33.51 (Lui): the brake of PLAY like a record, optional
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 12
                        Layout.rightMargin: 12
                        spacing: 10

                        Text {
                            Layout.fillWidth: true
                            Layout.topMargin: 8
                            elide: Text.ElideRight
                            text: qsTr("PLAY Y FRENO")
                            color: "#7c7f98"
                            font.pixelSize: 9
                            font.weight: Font.ExtraBold
                            font.letterSpacing: 0.8
                            Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                        }
                        FormRow {
                            Layout.fillWidth: true
                            Text { Layout.fillWidth: true; text: qsTr("Frenado al parar"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                            RatioChoice {
                                id: playBrakeInput
                                options: [qsTr("No"), qsTr("Corto"), qsTr("Medio"), qsTr("Largo")]
                                onSelectedChanged: decksTab.dirty = true
                            }
                        }
                        Text {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            wrapMode: Text.WordWrap
                            color: "#6e7390"
                            font.pixelSize: 10
                            text: qsTr("Como un plato de vinilo: PLAY frena el tema en vez de cortarlo. No: corta seco. Corto: ~0,35 s. Medio: ~0,8 s. Largo: ~1,5 s. El freno solo gasta procesador mientras frena. Vale para el PLAY de la pantalla.")
                        }
                        FormRow {
                            Layout.fillWidth: true
                            Text { Layout.fillWidth: true; text: qsTr("Arranque con rampa"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                            RatioChoice {
                                id: playRampInput
                                options: [qsTr("No"), qsTr("Sí")]
                                onSelectedChanged: decksTab.dirty = true
                            }
                        }
                    }
                    // [AI-generated text, Claude (Anthropic) — end]

                    // [AI-generated text, Claude (Anthropic) — start]
                    // Cutlab 1.33.14: the groups and rows of the prototype ("Interfaz y decks"), in its order and words; the rest stays below
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 12
                        Layout.rightMargin: 12
                        spacing: 10

                        Text {
                            Layout.fillWidth: true
                            Layout.topMargin: 8
                            elide: Text.ElideRight
                            text: qsTr("PASOS DE PITCH")
                            color: "#7c7f98"
                            font.pixelSize: 9
                            font.weight: Font.ExtraBold
                            font.letterSpacing: 0.8
                            Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                        }
                        FormRow {
                            Layout.fillWidth: true
                            Text { Layout.fillWidth: true; text: qsTr("Temporal fino"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                            SettingComponents.SpinBox {
                                id: adjustmentButtonsTemporaryFineInput
                                Layout.preferredWidth: 140
                                max: 10
                                min: 0.01
                                precision: 2
                                realValue: 2
                                suffix: "%"
                                onValueChanged: decksTab.dirty = true
                            }
                        }
                        FormRow {
                            Layout.fillWidth: true
                            Text { Layout.fillWidth: true; text: qsTr("Temporal grueso"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                            SettingComponents.SpinBox {
                                id: adjustmentButtonsTemporaryCoarseInput
                                Layout.preferredWidth: 140
                                max: 10
                                min: 0.01
                                precision: 2
                                realValue: 4
                                suffix: "%"
                                onValueChanged: decksTab.dirty = true
                            }
                        }
                        FormRow {
                            Layout.fillWidth: true
                            Text { Layout.fillWidth: true; text: qsTr("Fijo fino"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                            SettingComponents.SpinBox {
                                id: adjustmentButtonsPermanentFineInput
                                Layout.preferredWidth: 140
                                max: 10
                                min: 0.01
                                precision: 2
                                realValue: 0.05
                                suffix: "%"
                                onValueChanged: decksTab.dirty = true
                            }
                        }
                        FormRow {
                            Layout.fillWidth: true
                            Text { Layout.fillWidth: true; text: qsTr("Fijo grueso"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                            SettingComponents.SpinBox {
                                id: adjustmentButtonsPermanentCoarseInput
                                Layout.preferredWidth: 140
                                max: 10
                                min: 0.01
                                precision: 2
                                realValue: 0.5
                                suffix: "%"
                                onValueChanged: decksTab.dirty = true
                            }
                        }
                    }
                    // [AI-generated text, Claude (Anthropic) — end]

                    // [AI-generated text, Claude (Anthropic) — start]
                    // Cutlab 1.33.14: the groups and rows of the prototype ("Interfaz y decks"), in its order and words; the rest stays below
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 12
                        Layout.rightMargin: 12
                        spacing: 10

                        Text {
                            Layout.fillWidth: true
                            Layout.topMargin: 8
                            elide: Text.ElideRight
                            text: qsTr("CUE Y CARGA")
                            color: "#7c7f98"
                            font.pixelSize: 9
                            font.weight: Font.ExtraBold
                            font.letterSpacing: 0.8
                            Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                        }
                        FormRow {
                            Layout.fillWidth: true
                            Text { Layout.fillWidth: true; text: qsTr("Modo CUE"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                            Skin.ComboBox {
                                id: cueModeInput
                                Layout.preferredWidth: 190
                                model: ["Mixxx", qsTr("Mixxx (no blinking)"), "Pioneer", "Denon", "Numark", "CUP"]
                                onCurrentIndexChanged: decksTab.dirty = true
                            }
                        }
                        FormRow {
                            Layout.fillWidth: true
                            Text { Layout.fillWidth: true; text: qsTr("Empieza en"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                            Skin.ComboBox {
                                id: trackLoadPointInput
                                Layout.preferredWidth: 190
                                model: [qsTr("Main cue"), qsTr("Beginning of track"), qsTr("First sound"), qsTr("Intro start"), qsTr("First hotcue")]
                                onCurrentIndexChanged: decksTab.dirty = true
                            }
                        }
                        FormRow {
                            Layout.fillWidth: true
                            Text { Layout.fillWidth: true; text: qsTr("Intro = CUE principal"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                            RatioChoice {
                                id: setIntroStartToMainCueInput
                                options: ["on", "off"]
                                onSelectedChanged: decksTab.dirty = true
                            }
                        }
                        FormRow {
                            Layout.fillWidth: true
                            Text { Layout.fillWidth: true; text: qsTr("Cargar en un deck que suena"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                            RatioChoice {
                                id: loadingTrackWhenPlayingInput
                                options: ["reject", "allow", "when stopped"]
                                onSelectedChanged: decksTab.dirty = true
                            }
                        }
                        FormRow {
                            Layout.fillWidth: true
                            Text { Layout.fillWidth: true; text: qsTr("Doble toque en CARGAR copia el otro deck"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                            RatioChoice {
                                id: doublePressLoadToCloneInput
                                options: ["on", "off"]
                                onSelectedChanged: decksTab.dirty = true
                            }
                        }
                    }
                    // [AI-generated text, Claude (Anthropic) — end]


                    // CARD 1: APARIENCIA GENERAL
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: card1Col.implicitHeight + 20
                        color: "transparent" // 1.33.13: one panel, no cards (prototype)
                        radius: Cutlab.Style.radiusPanel
                        border.color: Cutlab.Style.divider
                        border.width: 0

                        ColumnLayout {
                            id: card1Col
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            Text {
                                font.capitalization: Font.AllUppercase
                                font.letterSpacing: 0.8
                                elide: Text.ElideRight
                                Layout.minimumWidth: 0
                                text: qsTr("APPEARANCE & DISPLAY")
                                font.weight: Font.ExtraBold
                                font.pixelSize: 9
                                color: "#7c7f98"
                                // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                                Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                            }

                            // Applied immediately, independently of the Save button


                            FormRow {
                                // Cutlab: one interface only
                                visible: false
                                Layout.fillWidth: true
                                Text { Layout.fillWidth: true; text: qsTr("Skin"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                                // Applied immediately, like the language: the
                                // interface is reloaded with the other skin
                                Skin.ComboBox {
                                    id: skinInput

                                    readonly property var skins: Mixxx.MobileApp.skinsIn(Qt.resolvedUrl("../Skins/"))

                                    Layout.preferredWidth: 180
                                    model: skins.map(skin => skin === "Classic" ? qsTr("Classic") : skin)
                                    currentIndex: Math.max(0, skins.indexOf(Mixxx.MobileApp.skin))
                                    onActivated: index => {
                                        Mixxx.MobileApp.skin = skins[index];
                                    }
                                }
                            }

                            FormRow {
                                // Not used on Android (no light theme yet)
                                visible: false
                                Layout.fillWidth: true
                                Text { Layout.fillWidth: true; text: qsTr("Theme color"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                                Skin.ComboBox {
                                    id: colorInput
                                    Layout.preferredWidth: 180
                                    model: [qsTr("Dark"), qsTr("Light")]
                                    onCurrentIndexChanged: themeColorTab.dirty = true
                                }
                            }

                            FormRow {
                                // Not used on Android (the skins have one layout)
                                visible: false
                                Layout.fillWidth: true
                                Text { Layout.fillWidth: true; text: qsTr("Layout"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                                Skin.ComboBox {
                                    id: layoutInput
                                    Layout.preferredWidth: 180
                                    model: [qsTr("Performance"), qsTr("Broadcast")]
                                    onCurrentIndexChanged: themeColorTab.dirty = true
                                }
                            }

                            FormRow {
                                // Not used on Android (no mouse to hover with)
                                visible: false
                                Layout.fillWidth: true
                                Text { Layout.fillWidth: true; text: qsTr("Tooltips"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                                RatioChoice {
                                    id: tooltipsInput
                                    options: ["off", "library", "all"]
                                    onSelectedChanged: themeColorTab.dirty = true
                                }
                            }


                            FormRow {
                                // Not used on Android (always fullscreen)
                                visible: false
                                Layout.fillWidth: true
                                Text { Layout.fillWidth: true; text: qsTr("Start in fullscreen"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                                RatioChoice {
                                    id: startFullscreenInput
                                    options: ["on", "off"]
                                    onSelectedChanged: themeColorTab.dirty = true
                                }
                            }

                            FormRow {
                                // Not used on Android (the top bar of the skins is always shown)
                                visible: false
                                Layout.fillWidth: true
                                Text { Layout.fillWidth: true; text: qsTr("Auto-hide top bar"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                                RatioChoice {
                                    id: autoHideMenuBarInput
                                    options: ["on", "off"]
                                    onSelectedChanged: themeColorTab.dirty = true
                                }
                            }
                        }
                    }

                    // Items shown in the top bar. Applied immediately.
                    Rectangle {
                        // Cutlab: not needed with the single Cutlab screen
                        visible: false
                        Layout.fillWidth: true
                        implicitHeight: topBarCol.implicitHeight + 20
                        color: "transparent" // 1.33.13: one panel, no cards (prototype)
                        radius: Cutlab.Style.radiusPanel
                        border.color: Cutlab.Style.divider
                        border.width: 0

                        ColumnLayout {
                            id: topBarCol
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            Text {
                                font.capitalization: Font.AllUppercase
                                font.letterSpacing: 0.8
                                elide: Text.ElideRight
                                Layout.minimumWidth: 0
                                text: qsTr("TOP BAR")
                                font.weight: Font.ExtraBold
                                font.pixelSize: 9
                                color: "#7c7f98"
                                // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                                Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                            }
                            Text {
                                Layout.minimumWidth: 0
                                Layout.fillWidth: true
                                text: qsTr("Choose the views and buttons shown at the top of the screen. At least one view stays visible.")
                                color: "#7c7f98"
                                font.pixelSize: 10
                                wrapMode: Text.WordWrap
                            }

                            Flow {
                                Layout.fillWidth: true
                                spacing: 6

                                Repeater {
                                    id: topBarItems

                                    // The items of the Classic skin; other skins list theirs
                                    // in a topBarItems property of their main window
                                    readonly property var classicItems: [
                                        {name: "dj", label: "DJ", view: true},
                                        {name: "wave", label: qsTr("WAVE"), view: true},
                                        {name: "lib", label: qsTr("LIB"), view: true},
                                        {name: "ctl", label: qsTr("CTL"), view: true},
                                        {name: "load1", label: qsTr("LOAD %1").arg(1), view: false},
                                        {name: "load2", label: qsTr("LOAD %1").arg(2), view: false},
                                        {name: "fx", label: "FX", view: false},
                                        {name: "xy", label: "XY", view: false},
                                        {name: "split", label: "SPLIT", view: false},
                                        {name: "rec", label: "REC", view: false},
                                        {name: "4d", label: "4D", view: false}
                                    ]
                                    readonly property var skinItems: ApplicationWindow.window?.skinItem?.topBarItems

                                    model: skinItems ?? classicItems

                                    Skin.Button {
                                        required property var modelData
                                        readonly property bool shown: Mixxx.MobileApp.hiddenTopBarItems.indexOf(modelData.name) < 0
                                        readonly property int shownViews: topBarItems.model.filter(item => item.view && Mixxx.MobileApp.hiddenTopBarItems.indexOf(item.name) < 0).length

                                        implicitWidth: 72
                                        implicitHeight: 34
                                        activeColor: Cutlab.Style.neutral
                                        backgroundColor: shown ? Cutlab.Style.activeFill : Cutlab.Style.raised
                                        normalColor: shown ? Cutlab.Style.white : Cutlab.Style.textSecondary
                                        font.weight: Cutlab.Style.weightStrong
                                        font.pixelSize: Cutlab.Style.textLabel
                                        text: (shown ? "✓ " : "") + modelData.label
                                        // The last view shown can't be hidden
                                        enabled: !(shown && modelData.view && shownViews <= 1)
                                        onClicked: {
                                            let hidden = Mixxx.MobileApp.hiddenTopBarItems.slice();
                                            if (shown) {
                                                hidden.push(modelData.name);
                                            } else {
                                                hidden = hidden.filter(name => name !== modelData.name);
                                            }
                                            Mixxx.MobileApp.hiddenTopBarItems = hidden;
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // CARD 2: BIBLIOTECA & COLECCIÓN
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: card2Col.implicitHeight + 20
                        color: "transparent" // 1.33.13: one panel, no cards (prototype)
                        radius: Cutlab.Style.radiusPanel
                        border.color: Cutlab.Style.divider
                        border.width: 0

                        ColumnLayout {
                            id: card2Col
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            Text {
                                font.capitalization: Font.AllUppercase
                                font.letterSpacing: 0.8
                                elide: Text.ElideRight
                                Layout.minimumWidth: 0
                                text: qsTr("LIBRARY & COLLECTION")
                                font.weight: Font.ExtraBold
                                font.pixelSize: 9
                                color: "#7c7f98"
                                // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                                Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                            }

                            FormRow {
                                Layout.fillWidth: true
                                Text { Layout.fillWidth: true; text: qsTr("Search completions"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                                RatioChoice {
                                    id: searchCompletionInput
                                    options: ["on", "off"]
                                    onSelectedChanged: themeColorTab.dirty = true
                                }
                            }

                            FormRow {
                                // Not used on Android (keyboard shortcuts)
                                visible: false
                                Layout.fillWidth: true
                                Text { Layout.fillWidth: true; text: qsTr("Search history"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                                RatioChoice {
                                    id: searchHistoryKeyboardInput
                                    options: ["on", "off"]
                                    onSelectedChanged: themeColorTab.dirty = true
                                }
                            }

                            FormRow {
                                Layout.fillWidth: true
                                Text { Layout.fillWidth: true; text: qsTr("BPM column decimals"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                                SettingComponents.SpinBox {
                                    id: bpmPrecisionInput
                                    Layout.preferredWidth: 140
                                    editable: false
                                    max: 4
                                    min: 0
                                    precision: 0
                                    realValue: 1
                                    onValueChanged: themeColorTab.dirty = true
                                }
                            }

                            FormRow {
                                Layout.fillWidth: true
                                Text { Layout.fillWidth: true; text: qsTr("Track row height"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                                SettingComponents.Slider {
                                    id: libraryRowHeightInput
                                    Layout.preferredWidth: 200
                                    markers: [24, 30, 38, 50]
                                    max: 60
                                    min: 24
                                    suffix: "px"
                                    value: 38
                                    onValueChanged: themeColorTab.dirty = true
                                }
                            }
                        }
                    }

                    // CARD 3: PALETAS DE COLOR
                    Rectangle {
                        // Cutlab: not needed with the single Cutlab screen
                        visible: false
                        id: colorPane
                        readonly property var defaultPalette: Mixxx.Config.getHotcueColorPalette(hotcuePaletteComboBox.currentText)
                        property int hotcuePaletteColorIndex: 0
                        property int jumpPaletteColorIndex: 0
                        property int loopPaletteColorIndex: 0

                        Layout.fillWidth: true
                        implicitHeight: card3Col.implicitHeight + 20
                        color: Cutlab.Style.raised
                        radius: Cutlab.Style.radiusPanel
                        border.color: Cutlab.Style.divider
                        border.width: 1

                        ColumnLayout {
                            id: card3Col
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            Text {
                                font.capitalization: Font.AllUppercase
                                font.letterSpacing: 0.8
                                elide: Text.ElideRight
                                Layout.minimumWidth: 0
                                text: qsTr("COLOR PALETTES")
                                font.weight: Font.ExtraBold
                                font.pixelSize: 9
                                color: "#7c7f98"
                                // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                                Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                            }

                            FormRow {
                                Layout.fillWidth: true
                                Text { Layout.fillWidth: true; text: qsTr("Track palette"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                                ColorPaletteComboBox {
                                    id: trackPaletteComboBox
                                    Layout.preferredWidth: 220
                                    onCurrentIndexChanged: themeColorTab.dirty = true
                                }
                            }

                            FormRow {
                                Layout.fillWidth: true
                                Text { Layout.fillWidth: true; text: qsTr("Hotcue palette"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                                ColorPaletteComboBox {
                                    id: hotcuePaletteComboBox
                                    Layout.preferredWidth: 220
                                    onCurrentIndexChanged: themeColorTab.dirty = true
                                }
                            }

                            FormRow {
                                Layout.fillWidth: true
                                Text { Layout.fillWidth: true; text: qsTr("Default hotcue color"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                                DefaultColorSelector {
                                    id: hotcuePaletteInput
                                    Layout.preferredWidth: colorPane.defaultPalette.length * 18
                                    currentIndex: colorPane.hotcuePaletteColorIndex
                                    palette: colorPane.defaultPalette
                                    onCurrentIndexChanged: themeColorTab.dirty = true
                                }
                            }

                            FormRow {
                                Layout.fillWidth: true
                                Text { Layout.fillWidth: true; text: qsTr("Default loop color"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                                DefaultColorSelector {
                                    id: loopPaletteInput
                                    Layout.preferredWidth: colorPane.defaultPalette.length * 18
                                    currentIndex: colorPane.loopPaletteColorIndex
                                    palette: colorPane.defaultPalette
                                    onCurrentIndexChanged: themeColorTab.dirty = true
                                }
                            }

                            FormRow {
                                // Not used on Android (not saved by Mixxx)
                                visible: false
                                Layout.fillWidth: true
                                Text { Layout.fillWidth: true; text: qsTr("Default beatjump color"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                                DefaultColorSelector {
                                    id: jumpPaletteInput
                                    Layout.preferredWidth: colorPane.defaultPalette.length * 18
                                    currentIndex: colorPane.jumpPaletteColorIndex
                                    palette: colorPane.defaultPalette
                                    onCurrentIndexChanged: themeColorTab.dirty = true
                                }
                            }

                            FormRow {
                                Layout.fillWidth: true
                                Text { Layout.fillWidth: true; text: qsTr("Key colors"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                                RatioChoice {
                                    id: keyPaletteInput
                                    options: ["on", "off"]
                                    onSelectedChanged: themeColorTab.dirty = true
                                }
                            }

                            FormRow {
                                Layout.fillWidth: true
                                visible: keyPaletteInput.selected === "on"
                                Text { Layout.fillWidth: true; text: qsTr("Key palette"); color: "#f1f1f6"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.minimumWidth: 0 }
                                ColorPaletteComboBox {
                                    id: keyPaletteComboBox
                                    Layout.preferredWidth: 220
                                    onCurrentIndexChanged: themeColorTab.dirty = true
                                }
                            }
                        }
                    }
                }
            }
        }

        // ================= TAB 1: DECKS & REPRODUCCIÓN =================
        Item {
            id: decksTab
            property bool dirty: false
            anchors.fill: parent
            visible: root.selectedIndex === 1

            ScrollView {

                // As wide as the screen: the content wraps instead of

                // running off the right edge on a narrow phone

                contentWidth: availableWidth

                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                id: decksScrollView
                anchors.fill: parent
                clip: true

                ColumnLayout {
                    width: decksScrollView.availableWidth
                    spacing: 12

                    // CARD 1: CUE & COMPORTAMIENTO DE CARGA
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: deckCard1Col.implicitHeight + 20
                        color: "transparent" // 1.33.13: one panel, no cards (prototype)
                        radius: Cutlab.Style.radiusPanel
                        border.color: Cutlab.Style.divider
                        border.width: 0

                        ColumnLayout {
                            id: deckCard1Col
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            Text {
                                font.capitalization: Font.AllUppercase
                                font.letterSpacing: 0.8
                                elide: Text.ElideRight
                                Layout.minimumWidth: 0
                                text: qsTr("CUE MODES & LOADING BEHAVIOR")
                                font.weight: Font.ExtraBold
                                font.pixelSize: 9
                                color: "#7c7f98"
                                // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                                Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                            }





                        }
                    }

                    // CARD 2: FORMATO DE TIEMPO
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: deckCard2Col.implicitHeight + 20
                        color: "transparent" // 1.33.13: one panel, no cards (prototype)
                        radius: Cutlab.Style.radiusPanel
                        border.color: Cutlab.Style.divider
                        border.width: 0

                        ColumnLayout {
                            id: deckCard2Col
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            Text {
                                font.capitalization: Font.AllUppercase
                                font.letterSpacing: 0.8
                                elide: Text.ElideRight
                                Layout.minimumWidth: 0
                                text: qsTr("TIME FORMAT & DISPLAY")
                                font.weight: Font.ExtraBold
                                font.pixelSize: 9
                                color: "#7c7f98"
                                // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                                Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                            }


                        }
                    }

                    // CARD 3: PITCH, SINCRONIZACIÓN & KEYLOCK
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: deckCard3Col.implicitHeight + 20
                        color: "transparent" // 1.33.13: one panel, no cards (prototype)
                        radius: Cutlab.Style.radiusPanel
                        border.color: Cutlab.Style.divider
                        border.width: 0

                        ColumnLayout {
                            id: deckCard3Col
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            Text {
                                font.capitalization: Font.AllUppercase
                                font.letterSpacing: 0.8
                                elide: Text.ElideRight
                                Layout.minimumWidth: 0
                                text: qsTr("PITCH, SPEED & SYNC")
                                font.weight: Font.ExtraBold
                                font.pixelSize: 9
                                color: "#7c7f98"
                                // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                                Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                            }








                        }
                    }

                    // CARD 4: BOTONES DE AJUSTE TEMPORAL Y PERMANENTE
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: deckCard4Col.implicitHeight + 20
                        color: "transparent" // 1.33.13: one panel, no cards (prototype)
                        radius: Cutlab.Style.radiusPanel
                        border.color: Cutlab.Style.divider
                        border.width: 0

                        ColumnLayout {
                            id: deckCard4Col
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            Text {
                                font.capitalization: Font.AllUppercase
                                font.letterSpacing: 0.8
                                elide: Text.ElideRight
                                Layout.minimumWidth: 0
                                text: qsTr("SPEED / PITCH BEND BUTTON STEPS")
                                font.weight: Font.ExtraBold
                                font.pixelSize: 9
                                color: "#7c7f98"
                                // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                                Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                            }




                        }
                    }
                }
            }
        }
    }

    // ================= BARRA INFERIOR FIJA: ACCIONES Y ESTADO =================
    Rectangle {
        id: buttonActions
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: root.gridShell ? 0 : (58)
        visible: !root.gridShell
        color: Cutlab.Style.raised
        border.color: Cutlab.Style.divider
        border.width: 1
        radius: 0

        readonly property bool hasChanges: (root.selectedIndex === 0 && themeColorTab.dirty) || (root.selectedIndex === 1 && decksTab.dirty)

        FormRow {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 12

            // Status indicator pill
            Rectangle {
                Layout.preferredHeight: 34
                Layout.preferredWidth: statusRow.implicitWidth + 24
                radius: Cutlab.Style.radiusControl
                color: buttonActions.hasChanges ? Cutlab.Style.warningFill : Cutlab.Style.okFill
                border.color: buttonActions.hasChanges ? Cutlab.Style.warning : Cutlab.Style.ok
                border.width: 1

                FormRow {
                    id: statusRow
                    anchors.centerIn: parent
                    spacing: 8
                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: buttonActions.hasChanges ? "●" : "✓"
                        font.weight: Cutlab.Style.weightStrong
                        font.pixelSize: Cutlab.Style.textSmall
                        color: buttonActions.hasChanges ? Cutlab.Style.warning : Cutlab.Style.ok
                    }
                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: buttonActions.hasChanges ? qsTr("Unsaved changes") : qsTr("Interface configured")
                        font.weight: Font.DemiBold
                        font.pixelSize: 12
                        color: "#f1f1f6"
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
                color: resetMouse.pressed ? Cutlab.Style.dangerFill : (resetMouse.containsMouse ? Cutlab.Style.dangerFill : Cutlab.Style.dangerFill)
                border.color: Cutlab.Style.danger
                border.width: 1

                FormRow {
                    anchors.centerIn: parent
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
                        switch (root.selectedIndex) {
                        case 0:
                            root.resetInterface();
                            break;
                        case 1:
                            root.resetDeck();
                            break;
                        }
                    }
                }
            }

            // Botón Descartar
            Rectangle {
                Layout.preferredHeight: 38
                Layout.preferredWidth: 110
                radius: Cutlab.Style.radiusControl
                visible: buttonActions.hasChanges
                color: discardMouse.pressed ? Cutlab.Style.textDim : (discardMouse.containsMouse ? Cutlab.Style.buttonPressed : Cutlab.Style.raised)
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
                        errorMessage.text = "";
                        switch (root.selectedIndex) {
                        case 0:
                            root.loadInterface();
                            break;
                        case 1:
                            root.loadDeck();
                            break;
                        }
                    }
                }
            }

            // Botón Guardar Interfaz
            Rectangle {
                Layout.preferredHeight: 40
                Layout.preferredWidth: 220
                radius: Cutlab.Style.radiusControl
                color: buttonActions.hasChanges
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
                        text: buttonActions.hasChanges ? "" : "✓"
                        font.pixelSize: Cutlab.Style.textBody
                        color: Cutlab.Style.white
                    }

                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: buttonActions.hasChanges ? qsTr("Save interface") : qsTr("Saved")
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
                        switch (root.selectedIndex) {
                        case 0:
                            root.saveInterface();
                            break;
                        case 1:
                            root.saveDeck();
                            break;
                        }
                    }
                }
            }
        }
    }

    component Content: FormRow {
        required property var mode

        Text {
            Layout.minimumWidth: 0
            Layout.fillWidth: true
            color: Theme.deckTextColor
            elide: Text.ElideRight
            text: {
                switch (parent.mode) {
                case DeckComponents.TrackTime.Mode.TraditionalCoarse:
                    return qsTr("Traditional (Coarse)");
                case DeckComponents.TrackTime.Mode.Seconds:
                    return qsTr("Seconds");
                case DeckComponents.TrackTime.Mode.SecondsLong:
                    return qsTr("Seconds (Long)");
                case DeckComponents.TrackTime.Mode.KiloSeconds:
                    return qsTr("Kiloseconds");
                case DeckComponents.TrackTime.Mode.HectoSeconds:
                    return qsTr("Hectoseconds");
                default:
                case DeckComponents.TrackTime.Mode.Traditional:
                    return qsTr("Traditional");
                }
            }
            verticalAlignment: Text.AlignVCenter
        }
        DeckComponents.TrackTime {
            Layout.rightMargin: 17
            display: trackTimeDisplayInput.selected === "elapsed" ? DeckComponents.TrackTime.Display.Elapsed : trackTimeDisplayInput.selected === "remaining" ? DeckComponents.TrackTime.Display.Remaining : DeckComponents.TrackTime.Display.Both
            elapsed: 83.45
            mode: parent.mode
            remaining: 147.23
        }
    }
}
