import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import Mixxx 1.0 as Mixxx
import ".." as Skin
import "." as Setting
import "../Theme"
import "../Cutlab" as Cutlab

Category {
    id: root

    // [AI-generated text, Claude (Anthropic)] 1.33.35: 4 shapes × 3 colors, as in the prototype
    readonly property var waveColorNames: [qsTr("Cutlab RGB"), qsTr("Deck A / B"), qsTr("Grises")]
    readonly property var waveColorKeys: ["rgb", "deck", "gray"]
    readonly property var waveStyleNames: [qsTr("Default"), qsTr("Suave"), qsTr("Contorno"), qsTr("Barras")]
    readonly property var waveStyleKeys: ["default", "suave", "contorno", "barras"]
    function applyWaveStyle() {
        const key = root.waveStyleKeys[Math.max(0, root.waveStyleNames.indexOf(waveStyleInput.selected))];
        if (key !== Cutlab.Style.waveStyle) {
            Cutlab.Style.setWaveStyle(key);
        }
    }
    function applyStemLanes() {
        const lanes = parseInt(stemLanesInput.selected) || 3;
        if (lanes !== Cutlab.Style.stemLanes) {
            Cutlab.Style.setStemLanes(lanes);
        }
    }
    // The colors apply on the tap, with the preview; the rest on Save
    function applyWaveColors() {
        const key = root.waveColorKeys[Math.max(0, root.waveColorNames.indexOf(waveColorsInput.selected))];
        if (key !== Cutlab.Style.waveColors) {
            Cutlab.Style.setWaveColors(key);
        }
    }

    property bool dirty: false
    label: qsTr("Waveforms")
    readonly property string graphicsApiName: {
        switch (GraphicsInfo.api) {
        case GraphicsInfo.OpenGL:
            return "OpenGL";
        case GraphicsInfo.Metal:
            return "Metal";
        case GraphicsInfo.Direct3D11:
            return "Direct3D 11";
        case GraphicsInfo.Direct3D12:
            return "Direct3D 12";
        case GraphicsInfo.Vulkan:
            return "Vulkan";
        case GraphicsInfo.Software:
            return "Software";
        case GraphicsInfo.Null:
            return "Null";
        default:
            return qsTr("Unknown");
        }
    }
    readonly property list<int> waveformTypes: [Mixxx.WaveformDisplay.Type.Simple, Mixxx.WaveformDisplay.Type.Filtered, Mixxx.WaveformDisplay.Type.HSV, Mixxx.WaveformDisplay.Type.RGB, Mixxx.WaveformDisplay.Type.Stacked]

    function load() {
        waveformEnabledInput.selected = Mixxx.Config.waveformEnabled ? "on" : "off";
        frameRateInput.value = Mixxx.Config.waveformFrameRate;
        // 1.33.48 (Lui): "Pantalla" is the default, 120 fps: the waves go
        // as fast as the screen does (120 on the S23, 60 on the Tab A9)
        // (AI-generated, Claude)
        if (frameRateInput.value <= 60) frameRateRatio.selected = "60 fps";
        else if (frameRateInput.value <= 90) frameRateRatio.selected = "90 fps";
        else frameRateRatio.selected = "Pantalla ★";
        waveformTypeInput.currentIndex = root.waveformTypes.indexOf(Mixxx.Config.waveformType);
        if (waveformTypeInput.currentIndex < 0)
            waveformTypeInput.currentIndex = 3;
        waveColorsInput.selected = root.waveColorNames[Math.max(0, root.waveColorKeys.indexOf(Cutlab.Style.waveColors))];
        waveStyleInput.selected = root.waveStyleNames[Math.max(0, root.waveStyleKeys.indexOf(Cutlab.Style.waveStyle))];
        stemLanesInput.selected = String(Cutlab.Style.stemLanes);
        zoomSynchronizationInput.selected = Mixxx.Config.waveformZoomSynchronization ? "on" : "off";
        var options = Mixxx.Config.waveformOptions;
        splitStereoSignalInput.selected = (options & Mixxx.WaveformDisplay.Option.SplitStereoSignal) ? "on" : "off";
        defaultZoomInput.value = Mixxx.Config.waveformDefaultZoom;
        endOfTrackWarningInput.value = Mixxx.Config.waveformEndOfTrackWarningTime;
        beatGridAlphaInput.value = Mixxx.Config.waveformBeatGridAlpha;
        playMarkerPositionInput.value = Mixxx.Config.waveformPlayMarkerPosition * 100;
        visualGainAllInput.value = Mixxx.Config.waveformVisualGainAll;
        visualGainLowInput.value = Mixxx.Config.waveformVisualGainLow;
        visualGainMidInput.value = Mixxx.Config.waveformVisualGainMedium;
        visualGainHighInput.value = Mixxx.Config.waveformVisualGainHigh;
        untilMarkShowBeatsInput.selected = Mixxx.Config.waveformUntilMarkShowBeats ? "on" : "off";
        untilMarkShowTimeInput.selected = Mixxx.Config.waveformUntilMarkShowTime ? "on" : "off";
        untilMarkAlignInput.currentIndex = Math.max(0, Math.min(2, Mixxx.Config.waveformUntilMarkAlign));
        untilMarkTextSizeInput.value = Mixxx.Config.waveformUntilMarkTextPointSize;
        stemOpacityInput.value = Mixxx.Config.waveformStemOpacity;
        stemOutlineOpacityInput.value = Mixxx.Config.waveformStemOutlineOpacity;
        stemReorderInput.selected = Mixxx.Config.waveformStemReorderOnChange ? "on" : "off";
        overviewShapeInput.selected = Cutlab.Style.overviewFull ? "Completa" : "Media";
        cachingInput.selected = Mixxx.Config.waveformCachingEnabled ? "on" : "off";
        generateWithAnalysisInput.selected = Mixxx.Config.waveformGenerationWithAnalysisEnabled ? "on" : "off";
        root.dirty = false;
    }
    function markDirty() {
        if (!root.dirty)
            root.dirty = true;
    }
    function reset() {
        waveformTypeInput.currentIndex = 3;
        waveColorsInput.selected = root.waveColorNames[0];
        waveStyleInput.selected = root.waveStyleNames[0];
        stemLanesInput.selected = "3";
        zoomSynchronizationInput.selected = "on";
        waveformEnabledInput.selected = "on";
        frameRateInput.value = 120;
        splitStereoSignalInput.selected = "off";
        defaultZoomInput.value = 3;
        endOfTrackWarningInput.value = 30;
        beatGridAlphaInput.value = 90;
        playMarkerPositionInput.value = 50;
        visualGainAllInput.value = 2;
        visualGainLowInput.value = 1;
        visualGainMidInput.value = 1;
        visualGainHighInput.value = 1;
        untilMarkShowBeatsInput.selected = "off";
        untilMarkShowTimeInput.selected = "off";
        untilMarkAlignInput.currentIndex = 1;
        untilMarkTextSizeInput.value = 24;
        stemOpacityInput.value = 0.75;
        stemOutlineOpacityInput.value = 0.15;
        stemReorderInput.selected = "on";
        overviewShapeInput.selected = "Completa";
        cachingInput.selected = "on";
        generateWithAnalysisInput.selected = "off";
        root.dirty = true;
    }
    function save() {
        Mixxx.Config.waveformType = Mixxx.WaveformDisplay.Type.RGB;
        Mixxx.Config.waveformEnabled = waveformEnabledInput.selected === "on";
        Mixxx.Config.waveformZoomSynchronization = zoomSynchronizationInput.selected === "on";
        Mixxx.Config.waveformFrameRate = frameRateInput.value;
        var options = 0;
        if (splitStereoSignalInput.selected === "on")
            options |= Mixxx.WaveformDisplay.Option.SplitStereoSignal;
        Mixxx.Config.waveformOptions = options;
        Mixxx.Config.waveformDefaultZoom = defaultZoomInput.value;
        Mixxx.Config.waveformEndOfTrackWarningTime = endOfTrackWarningInput.value;
        Mixxx.Config.waveformBeatGridAlpha = beatGridAlphaInput.value;
        Mixxx.Config.waveformPlayMarkerPosition = playMarkerPositionInput.value / 100;
        Mixxx.Config.waveformVisualGainAll = visualGainAllInput.value;
        Mixxx.Config.waveformVisualGainLow = visualGainLowInput.value;
        Mixxx.Config.waveformVisualGainMedium = visualGainMidInput.value;
        Mixxx.Config.waveformVisualGainHigh = visualGainHighInput.value;
        Mixxx.Config.waveformUntilMarkShowBeats = untilMarkShowBeatsInput.selected === "on";
        Mixxx.Config.waveformUntilMarkShowTime = untilMarkShowTimeInput.selected === "on";
        Mixxx.Config.waveformUntilMarkAlign = untilMarkAlignInput.currentIndex;
        Mixxx.Config.waveformUntilMarkTextPointSize = untilMarkTextSizeInput.value;
        Mixxx.Config.waveformStemOpacity = stemOpacityInput.value;
        Mixxx.Config.waveformStemOutlineOpacity = stemOutlineOpacityInput.value;
        Mixxx.Config.waveformStemReorderOnChange = stemReorderInput.selected === "on";
        Mixxx.Config.waveformCachingEnabled = cachingInput.selected === "on";
        Mixxx.Config.waveformGenerationWithAnalysisEnabled = generateWithAnalysisInput.selected === "on";
        root.load();
    }

    Component.onCompleted: {
        Mixxx.Library.refreshWaveformCacheDiskUsage();
        root.load();
    }

    ScrollView {

        // As wide as the screen: the content wraps instead of

        // running off the right edge on a narrow phone

        contentWidth: availableWidth

        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        id: scrollView

        anchors.bottom: buttonActions.top
        anchors.bottomMargin: 8
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        clip: true

        ColumnLayout {
            id: content

            width: scrollView.availableWidth
            spacing: 10

            // [AI-generated text, Claude (Anthropic)] 1.33.19: groups, order and texts of the prototype on top; the rest of the app below
            Text {
                font.capitalization: Font.AllUppercase
                font.letterSpacing: 0.8
                elide: Text.ElideRight
                Layout.minimumWidth: 0
                Layout.fillWidth: true
                color: "#7c7f98"
                font.pixelSize: 9
                font.weight: Font.ExtraBold
                text: qsTr("Onda en movimiento")
                // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
            }
            FormRow {
                Layout.fillWidth: true

                WaveformSettingParameter {
                    label: qsTr("Estilo")
                }
                RatioChoice {
                    id: waveStyleInput

                    options: root.waveStyleNames

                    onSelectedChanged: root.applyWaveStyle()
                }
            }
            FormRow {
                // 1.33.35: the shapes of Cutlab always draw on RGB (AI-generated, Claude)
                visible: false
                Layout.fillWidth: true

                WaveformSettingParameter {
                    label: qsTr("Tipo")
                }
                Skin.ComboBox {
                    id: waveformTypeInput

                    Layout.preferredWidth: 180
                    model: [qsTr("Simple"), qsTr("Filtered"), "HSV", "RGB", qsTr("Stacked")]

                    onCurrentIndexChanged: root.markDirty()
                }
            }
            FormRow {
                Layout.fillWidth: true

                WaveformSettingParameter {
                    label: qsTr("Color")
                }
                RatioChoice {
                    id: waveColorsInput

                    options: root.waveColorNames

                    onSelectedChanged: root.applyWaveColors()
                }
            }
            Cutlab.WavePreview {
                Layout.fillWidth: true
                Layout.topMargin: 6
                Layout.bottomMargin: 6
                Layout.preferredHeight: 52
                sideBySide: true
                colors: root.waveColorKeys[Math.max(0, root.waveColorNames.indexOf(waveColorsInput.selected))]
                waveStyle: root.waveStyleKeys[Math.max(0, root.waveStyleNames.indexOf(waveStyleInput.selected))]
            }
            FormRow {
                Layout.fillWidth: true
                WaveformSettingParameter {
                    label: qsTr("Fluidez")
                }
                RatioChoice {
                    id: frameRateRatio
                    options: ["60 fps", "90 fps", "Pantalla ★"]
                    onSelectedChanged: {
                        if (selected === "60 fps") frameRateInput.value = 60;
                        else if (selected === "90 fps") frameRateInput.value = 90;
                        else frameRateInput.value = 120;
                        root.markDirty();
                    }
                }
            }
            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                wrapMode: Text.WordWrap
                color: "#7c7f98"
                font.pixelSize: 10
                text: qsTr("60 alcanza en la mayoría de los celus")
            }
            FormRow {
                Layout.fillWidth: true

                WaveformSettingParameter {
                    label: qsTr("Mismo zoom en A y B")
                }
                RatioChoice {
                    id: zoomSynchronizationInput

                    options: ["on", "off"]

                    onSelectedChanged: root.markDirty()
                }
            }
            WaveformSliderRow {
                id: defaultZoomInput

                decimals: 0
                label: qsTr("Zoom al cargar")
                max: 10
                min: 1
                suffix: "x"

                onValueChanged: root.markDirty()
            }
            WaveformSliderRow {
                id: endOfTrackWarningInput

                decimals: 0
                label: qsTr("Aviso de fin de tema")
                max: 120
                min: 0
                suffix: "s"

                onValueChanged: root.markDirty()
            }
            Text {
                font.capitalization: Font.AllUppercase
                font.letterSpacing: 0.8
                elide: Text.ElideRight
                Layout.minimumWidth: 0
                Layout.fillWidth: true
                color: "#7c7f98"
                font.pixelSize: 9
                font.weight: Font.ExtraBold
                text: qsTr("Detalle")
                // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
            }
            WaveformSliderRow {
                id: beatGridAlphaInput

                decimals: 0
                label: qsTr("Opacidad de la grilla de beats")
                max: 100
                min: 0
                suffix: "%"

                onValueChanged: root.markDirty()
            }
            WaveformSliderRow {
                id: playMarkerPositionInput

                decimals: 0
                label: qsTr("Posición del cabezal")
                max: 100
                min: 0
                suffix: "%"

                onValueChanged: root.markDirty()
            }
            WaveformSliderRow {
                id: visualGainAllInput

                decimals: 2
                label: qsTr("Ganancia (todo)")
                max: 3
                min: 0
                suffix: "x"

                onValueChanged: root.markDirty()
            }
            WaveformSliderRow {
                id: visualGainLowInput

                decimals: 2
                label: qsTr("Graves")
                max: 3
                min: 0
                suffix: "x"

                onValueChanged: root.markDirty()
            }
            WaveformSliderRow {
                id: visualGainMidInput

                decimals: 2
                label: qsTr("Medios")
                max: 3
                min: 0
                suffix: "x"

                onValueChanged: root.markDirty()
            }
            WaveformSliderRow {
                id: visualGainHighInput

                decimals: 2
                label: qsTr("Agudos")
                max: 3
                min: 0
                suffix: "x"

                onValueChanged: root.markDirty()
            }
            // [AI-generated text, Claude (Anthropic) — start]
            // Cutlab 1.33.23: the shape of the whole-track waveform on top
            // of each deck, as djay offers it: half (from the foot up, all
            // the height for the level) or full (mirrored, like the big
            // waveform). Applies on the tap.
            // [AI-generated text, Claude (Anthropic) — end]
            FormRow {
                Layout.fillWidth: true

                WaveformSettingParameter {
                    label: qsTr("Miniatura del tema")
                }
                RatioChoice {
                    id: overviewShapeInput

                    options: ["Media", "Completa"]

                    onSelectedChanged: {
                        if (selected !== "" && (selected === "Completa") !== Cutlab.Style.overviewFull) {
                            Cutlab.Style.setOverviewFull(selected === "Completa");
                        }
                    }
                }
            }
            Text {
                font.capitalization: Font.AllUppercase
                font.letterSpacing: 0.8
                elide: Text.ElideRight
                Layout.minimumWidth: 0
                Layout.fillWidth: true
                color: "#7c7f98"
                font.pixelSize: 9
                font.weight: Font.ExtraBold
                text: qsTr("Stems en la onda")
                // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
            }
            FormRow {
                Layout.fillWidth: true

                WaveformSettingParameter {
                    label: qsTr("Pistas de stems")
                }
                RatioChoice {
                    id: stemLanesInput

                    // 1.33.35, like djay Neural Mix (AI-generated, Claude)
                    options: ["1", "2", "3", "4"]

                    onSelectedChanged: root.applyStemLanes()
                }
            }
            Text {
                Layout.fillWidth: true
                color: "#7c7f98"
                font.pixelSize: 10
                wrapMode: Text.WordWrap
                text: qsTr("1 todo junto · 2 voz y resto · 3 voz, instrumentos y batería · 4 un carril por stem")
            }
            Cutlab.WavePreview {
                Layout.fillWidth: true
                Layout.topMargin: 6
                Layout.bottomMargin: 6
                Layout.preferredHeight: 96
                colors: root.waveColorKeys[Math.max(0, root.waveColorNames.indexOf(waveColorsInput.selected))]
                waveStyle: root.waveStyleKeys[Math.max(0, root.waveStyleNames.indexOf(waveStyleInput.selected))]
                stemLanes: parseInt(stemLanesInput.selected) || 3
            }
            WaveformSliderRow {
                id: stemOpacityInput

                decimals: 2
                label: qsTr("Opacidad del canal")
                max: 1
                min: 0

                onValueChanged: root.markDirty()
            }
            WaveformSliderRow {
                id: stemOutlineOpacityInput

                decimals: 2
                label: qsTr("Opacidad del contorno")
                max: 1
                min: 0

                onValueChanged: root.markDirty()
            }
            Text {
                font.capitalization: Font.AllUppercase
                font.letterSpacing: 0.8
                elide: Text.ElideRight
                Layout.minimumWidth: 0
                Layout.fillWidth: true
                color: "#7c7f98"
                font.pixelSize: 9
                font.weight: Font.ExtraBold
                text: qsTr("Caché")
                // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
            }
            FormRow {
                Layout.fillWidth: true

                WaveformSettingParameter {
                    label: qsTr("Guardar las ondas")
                }
                RatioChoice {
                    id: cachingInput

                    options: ["on", "off"]

                    onSelectedChanged: root.markDirty()
                }
            }
            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                wrapMode: Text.WordWrap
                color: "#7c7f98"
                font.pixelSize: 10
                text: qsTr("Abren más rápido")
            }
            FormRow {
                Layout.fillWidth: true

                Text {
                    elide: Text.ElideRight
                    Layout.minimumWidth: 0
                    Layout.fillWidth: true
                    color: Theme.white
                    text: qsTr("Cached waveforms occupy %1 on disk.").arg(Mixxx.Library.waveformCacheDiskUsage || qsTr("unknown"))
                }
                Skin.Button {
                    text: qsTr("Clear cached waveforms")

                    onPressed: Mixxx.Library.clearCachedWaveforms()
                }
            }
            Text {
                font.capitalization: Font.AllUppercase
                font.letterSpacing: 0.8
                elide: Text.ElideRight
                Layout.minimumWidth: 0
                Layout.fillWidth: true
                color: "#7c7f98"
                font.pixelSize: 9
                font.weight: Font.ExtraBold
                text: qsTr("Formas de onda en movimiento")
                // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
            }
            FormRow {
                Layout.fillWidth: true

                WaveformSettingParameter {
                    label: qsTr("Activada")
                }
                RatioChoice {
                    id: waveformEnabledInput

                    options: ["on", "off"]

                    onSelectedChanged: root.markDirty()
                }
            }
            WaveformSliderRow {
                id: frameRateInput

                decimals: 0
                label: qsTr("Tasa de fotogramas")
                max: 240
                min: 10
                suffix: " fps"
                visible: false

                onValueChanged: root.markDirty()
            }
            Text {
                font.capitalization: Font.AllUppercase
                font.letterSpacing: 0.8
                elide: Text.ElideRight
                Layout.minimumWidth: 0
                Layout.fillWidth: true
                color: "#7c7f98"
                font.pixelSize: 9
                font.weight: Font.ExtraBold
                text: qsTr("Marcadores")
                // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
            }
            FormRow {
                Layout.fillWidth: true

                WaveformSettingParameter {
                    label: qsTr("Dividir señal estéreo")
                }
                RatioChoice {
                    id: splitStereoSignalInput

                    options: ["on", "off"]

                    onSelectedChanged: root.markDirty()
                }
            }
            Text {
                Layout.minimumWidth: 0
                Layout.fillWidth: true
                color: Theme.midGray
                text: qsTr("Split stereo signal is used by the RGB renderer.")
                wrapMode: Text.WordWrap
            }
            FormRow {
                Layout.fillWidth: true

                WaveformSettingParameter {
                    label: qsTr("Mostrar beats hasta el marcador")
                }
                RatioChoice {
                    id: untilMarkShowBeatsInput

                    options: ["on", "off"]

                    onSelectedChanged: root.markDirty()
                }
            }
            FormRow {
                Layout.fillWidth: true

                WaveformSettingParameter {
                    label: qsTr("Mostrar tiempo hasta el marcador")
                }
                RatioChoice {
                    id: untilMarkShowTimeInput

                    options: ["on", "off"]

                    onSelectedChanged: root.markDirty()
                }
            }
            FormRow {
                Layout.fillWidth: true

                WaveformSettingParameter {
                    label: qsTr("Alineación del marcador")
                }
                Skin.ComboBox {
                    id: untilMarkAlignInput

                    Layout.preferredWidth: 180
                    model: [qsTr("Top"), qsTr("Center"), qsTr("Bottom")]

                    onCurrentIndexChanged: root.markDirty()
                }
            }
            WaveformSliderRow {
                id: untilMarkTextSizeInput

                decimals: 0
                label: qsTr("Tamaño del texto del marcador")
                max: 48
                min: 6
                suffix: "px"

                onValueChanged: root.markDirty()
            }
            Text {
                font.capitalization: Font.AllUppercase
                font.letterSpacing: 0.8
                elide: Text.ElideRight
                Layout.minimumWidth: 0
                Layout.fillWidth: true
                color: "#7c7f98"
                font.pixelSize: 9
                font.weight: Font.ExtraBold
                text: qsTr("Stems")
                // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
            }
            FormRow {
                Layout.fillWidth: true

                WaveformSettingParameter {
                    label: qsTr("Reordenar stems al cambiar el volumen")
                }
                RatioChoice {
                    id: stemReorderInput

                    options: ["on", "off"]

                    onSelectedChanged: root.markDirty()
                }
            }
            Text {
                font.capitalization: Font.AllUppercase
                font.letterSpacing: 0.8
                elide: Text.ElideRight
                Layout.minimumWidth: 0
                Layout.fillWidth: true
                color: "#7c7f98"
                font.pixelSize: 9
                font.weight: Font.ExtraBold
                text: qsTr("Caché")
                // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
            }
            FormRow {
                Layout.fillWidth: true

                WaveformSettingParameter {
                    label: qsTr("Generar durante el análisis")
                }
                RatioChoice {
                    id: generateWithAnalysisInput

                    options: ["on", "off"]

                    onSelectedChanged: root.markDirty()
                }
            }
            Text {
                font.capitalization: Font.AllUppercase
                font.letterSpacing: 0.8
                elide: Text.ElideRight
                Layout.minimumWidth: 0
                Layout.fillWidth: true
                color: "#7c7f98"
                font.pixelSize: 9
                font.weight: Font.ExtraBold
                text: qsTr("Graphics API Status")
                // [AI-generated text, Claude (Anthropic)] 1.33.13: the line under the group head (prototype)
                Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
            }
            Text {
                elide: Text.ElideRight
                Layout.minimumWidth: 0
                Layout.fillWidth: true
                color: Theme.white
                text: qsTr("Qt Quick renderer: %1").arg(root.graphicsApiName)
            }
            Text {
                elide: Text.ElideRight
                Layout.minimumWidth: 0
                Layout.fillWidth: true
                color: Theme.white
                text: Mixxx.Config.waveformAverageFrameRate > 0
                        ? qsTr("Average frame rate: %1 fps").arg(Number(Mixxx.Config.waveformAverageFrameRate).toFixed(2))
                        : qsTr("Average frame rate: Measuring…")
            }
            Text {
                elide: Text.ElideRight
                Layout.minimumWidth: 0
                Layout.fillWidth: true
                color: Theme.midGray
                text: GraphicsInfo.api === GraphicsInfo.OpenGL ? "OpenGL " + GraphicsInfo.majorVersion + "." + GraphicsInfo.minorVersion : qsTr("Runtime API reported by Qt Quick")
            }
        }
    }
    // ================= BARRA INFERIOR FIJA: ACCIONES Y ESTADO =================
    Rectangle {
        id: buttonActions
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        // Grows when its buttons stack on a narrow screen, so none is cut off
        height: root.gridShell ? 0 : (Math.max(58, actionRow.implicitHeight + 20))
        visible: !root.gridShell
        color: Cutlab.Style.panel
        border.color: Cutlab.Style.divider
        border.width: 1
        radius: 0

        FormRow {
            id: actionRow

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 10
            spacing: 12

            // Status indicator pill
            Rectangle {
                Layout.preferredHeight: 34
                Layout.preferredWidth: statusRow.implicitWidth + 24
                radius: Cutlab.Style.radiusControl
                color: root.dirty ? Cutlab.Style.warningFill : Cutlab.Style.okFill
                border.color: root.dirty ? Cutlab.Style.warning : Cutlab.Style.ok
                border.width: 1

                FormRow {
                    id: statusRow
                    anchors.centerIn: parent

                    width: Math.min(implicitWidth, parent.width - 16)
                    spacing: 8
                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: root.dirty ? "●" : "✓"
                        font.weight: Cutlab.Style.weightStrong
                        font.pixelSize: Cutlab.Style.textSmall
                        color: root.dirty ? Cutlab.Style.warning : Cutlab.Style.ok
                    }
                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: root.dirty ? qsTr("Unsaved changes") : qsTr("Waveforms saved")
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

            // Botón Restablecer valores
            Rectangle {
                Layout.preferredHeight: 38
                Layout.preferredWidth: 140
                radius: Cutlab.Style.radiusControl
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
                        root.reset();
                    }
                }
            }

            // Botón Descartar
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
                        errorMessage.text = "";
                    }
                }
            }

            // Botón Guardar Formas de Onda
            Rectangle {
                Layout.preferredHeight: 40
                Layout.preferredWidth: 230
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
                        text: root.dirty ? qsTr("Save waveforms") : qsTr("Saved")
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

    component WaveformSettingParameter: Mixxx.SettingParameter {
        Layout.fillWidth: true
        implicitHeight: 30

        Text {
            anchors.fill: parent
            color: Theme.white
            font.pixelSize: 13
            // A long label shrinks to its room instead of running over the slider
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 10
            elide: Text.ElideRight
            text: parent.label
            verticalAlignment: Text.AlignVCenter
        }
    }
    component WaveformSliderRow: FormRow {
        property alias decimals: slider.decimals
        required property string label
        property alias max: slider.max
        property alias min: slider.min
        property alias suffix: slider.suffix
        property alias value: slider.value

        Layout.fillWidth: true

        WaveformSettingParameter {
            label: parent.label
        }
        Setting.Slider {
            id: slider

            Layout.preferredWidth: 260
        }
    }
}
