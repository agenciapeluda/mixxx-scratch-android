import QtQuick
import QtQuick.Layouts
import Mixxx 1.0 as Mixxx
import ".." as Skin
import "../Theme"
import "../Cutlab" as Cutlab
import "../stems.js" as StemsText

// Separation of tracks into stems (Android)
Category {
    id: root

    label: qsTr("Stems")
    selectedIndex: 0

    // Shown while a measurement or a download fails
    property string message: ""

    Connections {
        target: Mixxx.Stems
        function onDownloadFailed(model, error) {
            root.message = qsTr("The download of %1 failed: %2").arg(StemsText.modelLabel(model)).arg(error);
        }
        function onBenchmarkFinished(model, speed, error) {
            root.message = error === "" ? "" : StemsText.errorText(error);
        }
    }

    Flickable {

        // As wide as the screen: the content wraps instead of

        // running off the right edge on a narrow phone

        contentWidth: width

        flickableDirection: Flickable.VerticalFlick
        anchors.fill: parent
        contentHeight: column.implicitHeight + 30
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: column

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 12
            spacing: 12

            // [AI-generated text, Claude (Anthropic)] 1.33.20: groups of the prototype first (SEPARAR, MODELOS, ESPACIO), the rest below
            // ================= OPTIONS =================
            Card {
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 10

                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: qsTr("Separar")
                        font.weight: Font.ExtraBold
                        font.pixelSize: 9
                        font.letterSpacing: 0.8
                        font.capitalization: Font.AllUppercase
                        color: "#7c7f98"
                        Layout.fillWidth: true
                        Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                    }

                    ChoiceRow {
                        label: qsTr("Modelo")
                        value: Mixxx.Stems.defaultModel
                        choices: [
                            {value: "ask", text: qsTr("Preguntar")},
                            {value: "spleeter", text: "Spleeter"},
                            {value: "htdemucs", text: "HTDemucs"}
                        ]
                        onChosen: value => Mixxx.Stems.defaultModel = value
                    }

                    ChoiceRow {
                        label: qsTr("Tamaño de los archivos")
                        hint: qsTr("Por tema de 5 min")
                        value: Mixxx.Stems.fileSize
                        choices: [
                            {value: "light", text: "~18 MB"},
                            {value: "normal", text: "~24 MB"},
                            {value: "high", text: "~36 MB"}
                        ]
                        onChosen: value => Mixxx.Stems.fileSize = value
                    }

                    ChoiceRow {
                        label: qsTr("Mientras suena un deck")
                        hint: qsTr("Seguir usa la mitad del procesador")
                        value: Mixxx.Stems.whilePlaying
                        choices: [
                            {value: "slow", text: qsTr("Seguir más lento")},
                            {value: "pause", text: qsTr("Pausar")}
                        ]
                        onChosen: value => Mixxx.Stems.whilePlaying = value
                    }

                    ChoiceRow {
                        label: qsTr("Solo con el cargador")
                        value: Mixxx.Stems.chargingOnly ? "on" : "off"
                        choices: [
                            {value: "off", text: qsTr("No")},
                            {value: "on", text: qsTr("Sí")}
                        ]
                        onChosen: value => Mixxx.Stems.chargingOnly = value === "on"
                    }
                }
            }

            // ================= MODELS =================
            Card {
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 10

                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: qsTr("Modelos")
                        font.weight: Font.ExtraBold
                        font.pixelSize: 9
                        font.letterSpacing: 0.8
                        font.capitalization: Font.AllUppercase
                        color: "#7c7f98"
                        Layout.fillWidth: true
                        Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                    }
                    Text {
                        Layout.minimumWidth: 0
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        color: "#7c7f98"
                        font.pixelSize: 11
                        text: qsTr("Download the models you want to use. The times are for a 5 minute track and depend a lot on the device: tap MEASURE to know yours.")
                    }

                    ModelRow {
                        model: "spleeter"
                        installed: Mixxx.Stems.spleeterInstalled
                        description: qsTr("Fast and light. Good quality, the vocals may sound a bit metallic. Its bass is reinforced with the low end of the track.")
                        ranges: qsTr("1–4 min per track · ~250 MB of memory")
                    }

                    ModelRow {
                        model: "htdemucs"
                        installed: Mixxx.Stems.htdemucsInstalled
                        description: qsTr("The best quality: cleaner vocals and bass. Slow and memory hungry: best to prepare playlists with the charger plugged in and without playing.")
                        ranges: qsTr("8–30 min per track · 2–2.5 GB of memory")
                        warning: Mixxx.Stems.totalMemoryMb > 0 && Mixxx.Stems.totalMemoryMb < 5000
                                ? qsTr("This device has %1 GB of memory: HTDemucs may not fit.").arg((Mixxx.Stems.totalMemoryMb / 1024).toFixed(1))
                                : ""
                    }

                    Text {
                        Layout.minimumWidth: 0
                        Layout.fillWidth: true
                        visible: root.message !== ""
                        wrapMode: Text.WordWrap
                        color: "#ff4d5e"
                        font.pixelSize: 11
                        text: root.message
                    }
                }
            }

            // ================= STORAGE =================
            Card {
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8

                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: qsTr("Espacio")
                        font.weight: Font.ExtraBold
                        font.pixelSize: 9
                        font.letterSpacing: 0.8
                        font.capitalization: Font.AllUppercase
                        color: "#7c7f98"
                        Layout.fillWidth: true
                        Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                    }

                    FormRow {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            Layout.minimumWidth: 0
                            id: storedText

                            property int storedMb: Mixxx.Stems.storedStemsMb()

                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            color: "#f1f1f6"
                            font.pixelSize: 11
                            text: qsTr("Stems kept in the app (tracks of folders that can't be written): %1 MB. The stems next to your tracks are deleted from the library, with STEMS.").arg(storedMb)

                            Connections {
                                target: Mixxx.Stems
                                function onTrackFinished() {
                                    storedText.storedMb = Mixxx.Stems.storedStemsMb();
                                }
                            }
                        }

                        Skin.Button {
                            implicitWidth: 110
                            implicitHeight: 34
                            enabled: storedText.storedMb > 0
                            activeColor: "#ffffff"
                            backgroundColor: "#2e1c1c"
                            normalColor: "#ffffff"
                            font.weight: Font.DemiBold
                            text: qsTr("DELETE")
                            onClicked: {
                                Mixxx.Stems.deleteStoredStems();
                                storedText.storedMb = Mixxx.Stems.storedStemsMb();
                            }
                        }
                    }
                }
            }

            // ================= WHAT IT IS =================
            Card {
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 6

                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: qsTr("Stems")
                        font.weight: Font.ExtraBold
                        font.pixelSize: 9
                        font.letterSpacing: 0.8
                        font.capitalization: Font.AllUppercase
                        color: "#7c7f98"
                        Layout.fillWidth: true
                        Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                    }
                    Text {
                        Layout.minimumWidth: 0
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        color: "#f1f1f6"
                        font.pixelSize: 11
                        text: qsTr("Splits the tracks you choose into drums, bass, vocals and the rest, so that you can mute or mix each part on the deck. In the library, select a track or open a list and tap STEMS. The stems are saved next to each track, in a hidden .stems folder, and they are used whenever you load the track. If its folder can't be written, they stay in the app.")
                    }
                    Text {
                        Layout.minimumWidth: 0
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        color: "#ffb547"
                        font.pixelSize: 11
                        text: qsTr("Separating uses a lot of CPU. While you play it may cause audio dropouts: better prepare your tracks before the session.")
                    }
                }
            }

            // ================= QUEUE =================
            Card {
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 10

                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: qsTr("Cola")
                        font.weight: Font.ExtraBold
                        font.pixelSize: 9
                        font.letterSpacing: 0.8
                        font.capitalization: Font.AllUppercase
                        color: "#7c7f98"
                        Layout.fillWidth: true
                        Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                    }

                    Skin.StemsQueue {
                        Layout.fillWidth: true
                    }
                }
            }
        }
    }

    // A card holding one layout, anchored to fill it with margins of 12
    component Card: Rectangle {
        default property alias content: holder.data

        Layout.fillWidth: true
        implicitHeight: (holder.children.length > 0 ? holder.children[0].implicitHeight : 0) + 24
        color: "transparent"
        radius: 0
        border.width: 0

        Item {
            id: holder

            anchors.fill: parent
        }
    }

    // A row of buttons to choose one value
    component ChoiceRow: FormRow {
        id: choiceRow

        property string label
        property string hint: ""
        property string value
        property var choices: []

        signal chosen(string value)

        Layout.fillWidth: true
        spacing: 8

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            Text {
                elide: Text.ElideRight
                Layout.minimumWidth: 0
                Layout.fillWidth: true
                text: choiceRow.label
                color: "#f1f1f6"
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
            Text {
                Layout.minimumWidth: 0
                Layout.fillWidth: true
                visible: choiceRow.hint !== ""
                text: choiceRow.hint
                color: "#7c7f98"
                font.pixelSize: 10
                wrapMode: Text.WordWrap
            }
        }

        // 1.33.20: the "seg" control of the prototype (AI-generated, Claude)
        Rectangle {
            implicitWidth: segRow.implicitWidth + 8
            implicitHeight: 34
            radius: 8
            color: "#0b0c16"
            border.width: 1
            border.color: "#262842"

            Row {
                id: segRow

                anchors.centerIn: parent
                spacing: 3

                Repeater {
                    model: choiceRow.choices

                    Rectangle {
                        id: segItem

                        required property var modelData
                        readonly property bool on: choiceRow.value === modelData.value

                        width: segText.implicitWidth + (choiceRow.choices.length > 3 ? 16 : 24)
                        height: 26
                        radius: 6
                        color: on ? "#8f84f5" : "transparent"
                        scale: segTouch.pressed ? 0.96 : 1

                        Text {
                            id: segText

                            anchors.centerIn: parent
                            text: segItem.modelData.text
                            color: segItem.on ? "#ffffff" : "#8b8da6"
                            font.family: Cutlab.Style.font
                            font.pixelSize: 11
                            font.weight: Font.Bold
                        }
                        MouseArea {
                            id: segTouch

                            anchors.fill: parent
                            onClicked: choiceRow.chosen(segItem.modelData.value)
                        }
                    }
                }
            }
        }
    }

    // A model: what it is, its download and its measured speed
    component ModelRow: Rectangle {
        id: modelRow

        property string model
        property bool installed
        property string description
        property string ranges
        property string warning: ""
        readonly property bool downloading: Mixxx.Stems.downloadingModel === model
        property double speed: Mixxx.Stems.measuredSpeed(model)

        Layout.fillWidth: true
        implicitHeight: modelLayout.implicitHeight + 16
        radius: 0
        color: Cutlab.Style.raised
        border.color: installed ? Cutlab.Style.ok : Cutlab.Style.buttonBorder
        border.width: 1

        Connections {
            target: Mixxx.Stems
            function onBenchmarkFinished(model, speed, error) {
                if (model === modelRow.model && error === "")
                    modelRow.speed = speed;
            }
        }

        FormRow {
            id: modelLayout

            anchors.fill: parent
            anchors.margins: 8
            spacing: 10

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    elide: Text.ElideRight
                    Layout.minimumWidth: 0
                    Layout.fillWidth: true
                    text: StemsText.modelLabel(modelRow.model) + (modelRow.installed ? "  ✓" : "")
                    color: modelRow.installed ? Cutlab.Style.ok : Cutlab.Style.white
                    font.weight: Font.DemiBold
                    font.pixelSize: 11
                }
                Text {
                    Layout.minimumWidth: 0
                    Layout.fillWidth: true
                    text: modelRow.description
                    color: "#f1f1f6"
                    font.pixelSize: 10
                    wrapMode: Text.WordWrap
                }
                Text {
                    Layout.minimumWidth: 0
                    Layout.fillWidth: true
                    text: modelRow.ranges
                    color: "#7c7f98"
                    font.pixelSize: 10
                    wrapMode: Text.WordWrap
                }
                Text {
                    elide: Text.ElideRight
                    Layout.minimumWidth: 0
                    Layout.fillWidth: true
                    visible: modelRow.speed > 0
                    text: qsTr("This device: ~%1 per 5 minute track").arg(StemsText.trackTime(modelRow.speed))
                    color: "#574ff7"
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                }
                Text {
                    Layout.minimumWidth: 0
                    Layout.fillWidth: true
                    visible: modelRow.warning !== ""
                    text: modelRow.warning
                    color: "#ffb547"
                    font.pixelSize: 10
                    wrapMode: Text.WordWrap
                }
                Text {
                    elide: Text.ElideRight
                    Layout.minimumWidth: 0
                    Layout.fillWidth: true
                    visible: modelRow.downloading
                    text: qsTr("Downloading… %1%").arg(Math.round(Mixxx.Stems.downloadProgress * 100))
                    color: "#574ff7"
                    font.pixelSize: 10
                }
            }

            Skin.Button {
                visible: modelRow.installed
                implicitWidth: 100
                implicitHeight: 34
                enabled: !Mixxx.Stems.benchmarking && Mixxx.Stems.pendingCount === 0
                activeColor: "#ffffff"
                backgroundColor: "#2a2940"
                normalColor: "#ffffff"
                font.weight: Font.DemiBold
                text: Mixxx.Stems.benchmarking ? qsTr("MEASURING…") : qsTr("MEASURE")
                onClicked: {
                    root.message = "";
                    Mixxx.Stems.benchmark(modelRow.model);
                }
            }

            Skin.Button {
                implicitWidth: 110
                implicitHeight: 34
                enabled: modelRow.downloading || Mixxx.Stems.downloadingModel === ""
                activeColor: "#ffffff"
                backgroundColor: modelRow.installed || modelRow.downloading ? Cutlab.Style.dangerFill : Cutlab.Style.activeFill
                normalColor: "#ffffff"
                font.weight: Font.DemiBold
                text: {
                    if (modelRow.downloading)
                        return qsTr("CANCEL");
                    if (modelRow.installed)
                        return qsTr("DELETE");
                    return qsTr("⬇ %1 MB").arg(Mixxx.Stems.modelSizeMb(modelRow.model));
                }
                onClicked: {
                    root.message = "";
                    if (modelRow.downloading)
                        Mixxx.Stems.cancelDownload();
                    else if (modelRow.installed)
                        Mixxx.Stems.removeModel(modelRow.model);
                    else
                        Mixxx.Stems.downloadModel(modelRow.model);
                }
            }
        }
    }
}
