import Mixxx 1.0 as Mixxx
import QtQuick

// A track of the library, as in the design: cover, title and artist, BPM,
// key, length and how it goes with the playing deck. The row under the
// browse knob is big and bright. Upright, BPM and key stack on the right.
Rectangle {
    id: root

    property int row: -1
    property var trackModel: null
    property bool selected: false
    property bool compact: false
    property real u: 1
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.12: the rows of the prototype (grid): 40 high, a 1 px
    // #161828 line under each, cover 30, title 12.5 bold, artist 10, BPM 44,
    // TON. 40 (chip 10 heavy), DUR. 38, CON 104; picked: the deck tint and a
    // 3 px bar on the left
    property bool grid: false
    property color pickColor: Style.deckColor("[Channel1]")
    // [AI-generated text, Claude (Anthropic) — end]
    // The deck it is compared with
    property string versusGroup: "[Channel1]"
    // 1.33.13 (grid): queue and history rows carry their number (prototype)
    property bool numbered: false

    // [AI-generated text, Claude (Anthropic) — start]
    Text {
        visible: root.grid && root.numbered
        x: 10
        width: 22
        y: (root.baseHeight - height) / 2
        z: 2
        color: "#55586e"
        font.family: Style.font
        font.pixelSize: 10
        text: root.row + 1
    }
    // [AI-generated text, Claude (Anthropic) — end]
    property real versusBpm: 0
    property string versusKey: ""
    property string loadedUrlA: ""
    property string loadedUrlB: ""
    // 1.30: what the row shows comes from the table in memory (rowInfo);
    // only the folder browser, which has no table, loads the track
    readonly property var info: {
        const revision = trackModel && trackModel.revision !== undefined ? trackModel.revision : 0;
        return trackModel && row >= 0 && trackModel.rowInfo ? trackModel.rowInfo(row) : null;
    }
    readonly property bool hasInfo: !!info && info.url !== undefined
    readonly property var track: !hasInfo && trackModel && row >= 0 ? trackModel.getTrack(row) : null
    readonly property string url: hasInfo ? info.url.toString() : (track ? track.trackLocationUrl.toString() : "")
    readonly property string title: hasInfo ? info.title : (track ? track.title : "")
    readonly property string artist: hasInfo ? info.artist : (track ? track.artist : "")
    readonly property real bpm: hasInfo ? info.bpm : (track ? track.bpm : 0)
    readonly property real duration: hasInfo ? info.duration : (track ? track.duration : 0)
    readonly property url coverArtUrl: hasInfo ? info.coverArtUrl : (track ? track.coverArtUrl : "")
    readonly property string camelot: Mixxx.Cutlab.camelot(hasInfo ? info.keyText : (track ? track.keyText : ""))
    readonly property var match: Style.matchWith(root.bpm, camelot, versusBpm, versusKey)

    // Already split in stems: a mark next to the artist
    property bool stemmed: false
    function refreshStems() {
        root.stemmed = root.url !== "" && Mixxx.Stems.hasStems(root.url);
    }
    onUrlChanged: root.refreshStems()
    Component.onCompleted: root.refreshStems()
    Connections {
        target: Mixxx.Stems
        function onTrackFinished(location, name, error) {
            root.refreshStems();
        }
        function onJobsChanged() {
            root.refreshStems();
        }
    }

    // A tap on the row only picks it; the cover loads it: a tap on the free
    // deck, dragged to the side of A or B on that deck
    signal clicked
    signal loadRequested(string group)
    signal coverTapped
    signal coverDropped(string group)
    signal menuRequested
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.8: the bar under the picked row (sideways): load on A or
    // B, to the queue, to a list, stems, its folder
    signal queueRequested
    signal listRequested
    signal stemsRequested
    signal folderRequested
    // Sideways the picked row opens that bar under it
    readonly property bool showActions: selected && !compact
    readonly property real baseHeight: grid ? 40 : Math.round(56 * u)
    readonly property real actionsHeight: grid ? 44 : Math.round(64 * u)
    // How far the tempo is from the other deck (half and double time count
    // as the same tempo) and how the keys go, each with its own color: the
    // tempo green, amber or red by distance; the key green when it mixes,
    // red when it clashes
    readonly property int tempoPercent: {
        if (root.bpm <= 0 || root.versusBpm <= 0) {
            return 999;
        }
        let ratio = root.bpm / root.versusBpm;
        if (ratio > 1.6) {
            ratio /= 2;
        } else if (ratio < 0.625) {
            ratio *= 2;
        }
        return Math.round((ratio - 1) * 100);
    }
    readonly property string keyRelation: Style.keyRelation(root.camelot, root.versusKey)
    // [AI-generated text, Claude (Anthropic) — end]

    function fs(px) {
        return Math.max(9, Math.round(px * root.u));
    }

    height: compact ? Math.round((selected ? 68 : 56) * u) : baseHeight + (showActions ? actionsHeight : 0)
    clip: true
    radius: grid ? 0 : Math.round(10 * u)
    // The deck this track is loaded on ("" if none): the row takes its color
    readonly property string onDeck: url === "" ? "" : (url === loadedUrlA ? "[Channel1]" : (url === loadedUrlB ? "[Channel2]" : ""))

    color: grid ? (selected ? Qt.rgba(pickColor.r, pickColor.g, pickColor.b, 0.15) : (mouse.pressed ? Style.raised : "transparent"))
        : selected ? Style.track : (mouse.pressed ? Style.raised
        : (onDeck !== "" ? Qt.rgba(Style.deckColor(onDeck).r, Style.deckColor(onDeck).g, Style.deckColor(onDeck).b, 0.16) : "transparent"))
    border.width: grid ? 0 : 2
    border.color: selected ? Style.neutral : (onDeck !== "" ? Style.deckColor(onDeck) : "transparent")

    // Grid: the line under the row and the bar of the picked one
    Rectangle {
        visible: root.grid
        y: root.baseHeight - 1
        width: parent.width
        height: 1
        color: "#161828"
    }
    Rectangle {
        visible: root.grid && root.selected
        width: 3
        height: root.baseHeight
        color: root.pickColor
    }
    Rectangle {
        visible: root.grid && root.showActions
        y: root.baseHeight
        width: parent.width
        height: root.actionsHeight
        color: Qt.rgba(root.pickColor.r, root.pickColor.g, root.pickColor.b, 0.08)
    }

    // The letter of the deck over the cover, big, while it is loaded
    Rectangle {
        z: 3
        visible: root.onDeck !== ""
        x: cover.x + cover.width - width / 2 - 2
        y: cover.y - 4
        width: deckTag.implicitWidth + Math.round(10 * root.u)
        height: deckTag.implicitHeight + 2
        radius: 5
        color: root.onDeck !== "" ? Style.deckColor(root.onDeck) : "transparent"

        Text {
            id: deckTag

            anchors.centerIn: parent
            color: Style.background
            font.family: Style.mono
            font.weight: Style.weightBold
            font.pixelSize: root.fs(12)
            text: root.onDeck !== "" ? Style.deckLetter(root.onDeck) : ""
        }
    }

    Behavior on height {
        NumberAnimation {
            duration: 90
        }
    }

    // The row itself (the actions bar goes under it)
    Item {
        id: rowTop

        width: parent.width
        height: root.compact ? parent.height : root.baseHeight
    }

    Rectangle {
        id: cover

        x: root.grid ? (root.numbered ? 32 : 10) : Math.round(8 * root.u)
        anchors.verticalCenter: rowTop.verticalCenter
        width: root.grid ? 30 : Math.round(44 * root.u)
        height: width
        radius: root.grid ? 4 : Math.round(8 * root.u)
        color: Style.buttonPressed
        clip: true
        z: 2
        // Follows the finger while it is dragged sideways
        transform: Translate {
            x: coverDrag.active ? coverDrag.translation.x : 0
        }
        // Where a drop would load it
        readonly property string dropGroup: !coverDrag.active ? ""
            : (coverDrag.translation.x <= -root.dropDistance ? "[Channel1]" : (coverDrag.translation.x >= root.dropDistance ? "[Channel2]" : ""))
        border.width: dropGroup !== "" ? 2 : 0
        border.color: dropGroup !== "" ? Style.deckColor(dropGroup) : "transparent"

        Image {
            anchors.fill: parent
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: 96
            sourceSize.height: 96
            source: root.coverArtUrl
            visible: status === Image.Ready
        }
        // The deck letter while it is dragged far enough
        Rectangle {
            anchors.fill: parent
            visible: cover.dropGroup !== ""
            color: Qt.rgba(0, 0, 0, 0.55)

            Text {
                anchors.centerIn: parent
                color: Style.deckColor(cover.dropGroup)
                font.family: Style.font
                font.pixelSize: root.fs(20)
                font.weight: Style.weightBold
                text: cover.dropGroup !== "" ? Style.deckLetter(cover.dropGroup) : ""
            }
        }
        TapHandler {
            margin: Math.round(6 * root.u)
            onTapped: root.coverTapped()
            onLongPressed: root.menuRequested()
        }
        DragHandler {
            id: coverDrag

            target: null
            yAxis.enabled: false
            margin: Math.round(6 * root.u)
            onActiveChanged: {
                if (active) {
                    cover.lastDrop = "";
                } else if (cover.lastDrop !== "") {
                    root.coverDropped(cover.lastDrop);
                    cover.lastDrop = "";
                }
            }
        }
        // Kept until the finger leaves (dropGroup clears with it)
        property string lastDrop: ""
        onDropGroupChanged: if (coverDrag.active) cover.lastDrop = dropGroup
    }
    readonly property real dropDistance: Math.round(48 * root.u)

    // Wide: the columns of the table
    Row {
        id: columns

        anchors.right: parent.right
        anchors.rightMargin: root.grid ? 10 : Math.round(8 * root.u)
        anchors.verticalCenter: rowTop.verticalCenter
        spacing: root.grid ? 0 : Math.round(12 * root.u)
        visible: !root.compact

        Text {
            width: root.grid ? 44 : Math.round(64 * root.u)
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignRight
            color: Style.text
            font.family: root.grid ? Style.font : Style.mono
            font.weight: Style.weightBold
            font.pixelSize: root.grid ? 12.5 : root.fs(15)
            text: root.bpm > 0 ? root.bpm.toFixed(1) : "…"
            opacity: root.bpm > 0 ? 1 : 0.4
        }
        Item {
            width: root.grid ? 40 : Math.round(46 * root.u)
            height: keyChip.height
            anchors.verticalCenter: parent.verticalCenter

            Rectangle {
                id: keyChip

                visible: root.camelot !== ""
                anchors.horizontalCenter: root.grid ? parent.horizontalCenter : undefined
                width: keyText.implicitWidth + (root.grid ? 10 : Math.round(10 * root.u))
                height: keyText.implicitHeight + 4
                radius: root.grid ? 5 : 4
                color: root.grid ? (root.keyRelation === "" || root.keyRelation === "clash" ? "#3a3c52" : "#f0b040") : (root.match.clash ? Style.textSecondary : Style.keyChip)

                Text {
                    id: keyText

                    anchors.centerIn: parent
                    color: root.grid ? (root.keyRelation === "" || root.keyRelation === "clash" ? "#c9cbe0" : "#2a1a05") : Style.background
                    font.family: root.grid ? Style.font : Style.mono
                    font.weight: root.grid ? Font.ExtraBold : Style.weightBold
                    font.pixelSize: root.grid ? 10 : root.fs(12)
                    text: root.camelot
                }
            }
        }
        Text {
            width: root.grid ? 38 : Math.round(56 * root.u)
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignRight
            color: root.grid ? "#c9cbe0" : Style.textSecondary
            font.family: root.grid ? Style.font : Style.mono
            font.weight: Style.weightMedium
            font.pixelSize: root.grid ? 11 : root.fs(13)
            text: root.duration > 0 ? Style.formatTime(root.duration) : ""
        }
        Row {
            width: root.grid ? 104 : Math.round(150 * root.u)
            leftPadding: root.grid ? 12 : 0
            anchors.verticalCenter: parent.verticalCenter
            spacing: root.grid ? 4 : Math.round(5 * root.u)
            clip: true

            readonly property string onDeckText: root.url !== "" && root.url === root.loadedUrlA ? qsTr("en deck A")
                : root.url !== "" && root.url === root.loadedUrlB ? qsTr("en deck B") : ""

            Text {
                visible: parent.onDeckText !== ""
                color: Style.textSecondary
                font.family: Style.font
                font.weight: root.grid ? Font.Bold : Style.weightStrong
                font.pixelSize: root.grid ? 10 : root.fs(12)
                text: parent.onDeckText
            }
            Text {
                visible: parent.onDeckText === "" && root.tempoPercent !== 999
                color: Math.abs(root.tempoPercent) <= 3 ? (root.grid ? "#5fd38a" : Style.ok) : (Math.abs(root.tempoPercent) <= 6 ? (root.grid ? "#f0a030" : Style.warning) : Style.danger)
                font.family: Style.font
                font.weight: root.grid ? Font.Bold : Style.weightStrong
                font.pixelSize: root.grid ? 10 : root.fs(12)
                text: root.tempoPercent === 0 ? "0%" : (root.tempoPercent > 0 ? "+" : "−") + Math.abs(root.tempoPercent) + "%"
            }
            Text {
                readonly property string label: root.keyRelation === "same" ? qsTr("misma ton.")
                    : root.keyRelation === "near" ? qsTr("ton. vecina")
                    : root.keyRelation === "relative" ? qsTr("relativa")
                    : root.keyRelation === "clash" ? qsTr("choca") : ""
                visible: parent.onDeckText === "" && label !== ""
                color: root.keyRelation === "clash" ? Style.danger : (root.grid ? "#5fd38a" : Style.ok)
                font.family: Style.font
                font.weight: root.grid ? Font.Bold : Style.weightStrong
                font.pixelSize: root.grid ? 10 : root.fs(12)
                text: (root.tempoPercent !== 999 ? "· " : "") + label
            }
        }
    }
    // Upright: BPM over the key
    Column {
        id: stacked

        anchors.right: parent.right
        anchors.rightMargin: Math.round(10 * root.u)
        anchors.verticalCenter: rowTop.verticalCenter
        spacing: 3
        visible: root.compact

        Text {
            anchors.right: parent.right
            color: Style.text
            font.family: Style.mono
            font.weight: Style.weightBold
            font.pixelSize: root.fs(14)
            text: root.bpm > 0 ? root.bpm.toFixed(1) : "…"
        }
        Rectangle {
            anchors.right: parent.right
            visible: root.camelot !== ""
            width: smallKey.implicitWidth + 8
            height: smallKey.implicitHeight + 2
            radius: 3
            color: root.match.clash ? Style.textSecondary : Style.keyChip

            Text {
                id: smallKey

                anchors.centerIn: parent
                color: Style.background
                font.family: Style.mono
                font.weight: Style.weightBold
                font.pixelSize: root.fs(10)
                text: root.camelot
            }
        }
    }

    Column {
        anchors.left: cover.right
        anchors.leftMargin: root.grid ? 10 : Math.round(12 * root.u)
        anchors.right: root.compact ? stacked.left : columns.left
        anchors.rightMargin: Math.round(12 * root.u)
        anchors.verticalCenter: rowTop.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            elide: Text.ElideRight
            color: root.grid ? "#f1f1f6" : Style.text
            font.family: Style.font
            font.weight: root.grid ? Font.Bold : Style.weightStrong
            font.pixelSize: root.grid ? 12.5 : root.fs(root.selected && root.compact ? 18 : 15)
            text: root.title
        }
        Row {
            width: parent.width
            spacing: Math.round(6 * root.u)

            // Cutlab 1.33.8: four bars in the colors of the stem pads
            // (VOICE, DRUMS, BASS, INST) and the word, on a dark chip
            Rectangle {
                id: stemsTag

                anchors.verticalCenter: parent.verticalCenter
                visible: root.stemmed
                width: visible ? stemsBars.width + stemsLabel.implicitWidth + Math.round(14 * root.u) : 0
                height: stemsLabel.implicitHeight + 4
                // 1.33.25 (Lui): a solid pill that stands out next to any
                // cover, the four colors inside (AI-generated, Claude)
                radius: 5
                color: "#f1f1f6"

                Row {
                    id: stemsBars

                    x: Math.round(5 * root.u)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Repeater {
                        model: [Style.stemVocals, Style.stemDrums, Style.stemBassDrums, Style.stemMusic]

                        Rectangle {
                            required property color modelData

                            width: 3
                            height: Math.round(11 * root.u)
                            radius: 1
                            color: modelData
                        }
                    }
                }
                Text {
                    id: stemsLabel

                    anchors.left: stemsBars.right
                    anchors.leftMargin: Math.round(4 * root.u)
                    anchors.verticalCenter: parent.verticalCenter
                    color: "#14151f"
                    font.family: Style.font
                    font.weight: Font.ExtraBold
                    font.pixelSize: root.fs(root.compact ? 9 : 10)
                    text: qsTr("STEMS")
                }
            }
            Text {
                width: parent.width - (stemsTag.visible ? stemsTag.width + parent.spacing : 0)
                elide: Text.ElideRight
                color: root.grid ? "#8b8da6" : Style.textSecondary
                font.family: Style.font
                font.pixelSize: root.grid ? 10 : root.fs(root.compact ? 12 : 13)
                text: root.artist
            }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: rowTop
        onClicked: root.clicked()
        onPressAndHold: root.menuRequested()
    }

    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.8: the bar of the picked row: CARGAR EN A / B in the deck
    // colors, then the queue, a list, stems and the folder of the file
    // [AI-generated text, Claude (Anthropic) — end]
    Row {
        id: actions

        visible: root.showActions
        x: root.grid ? 10 : Math.round(8 * root.u)
        y: root.baseHeight + (root.grid ? 5 : Math.round(4 * root.u))
        width: parent.width - 2 * x
        height: root.grid ? 34 : root.actionsHeight - Math.round(12 * root.u)
        spacing: root.grid ? 6 : Math.round(8 * root.u)

        Repeater {
            model: [
                {key: "a", text: qsTr("CARGAR EN A"), group: "[Channel1]"},
                {key: "b", text: qsTr("CARGAR EN B"), group: "[Channel2]"},
                {key: "queue", text: qsTr("A LA COLA")},
                {key: "list", text: qsTr("A UNA LISTA")},
                {key: "stems", text: root.stemmed ? qsTr("STEMS ✓") : qsTr("SEPARAR STEMS")},
                {key: "folder", text: qsTr("CARPETA")}
            ]

            CLButton {
                required property var modelData

                width: (actions.width - 5 * actions.spacing) / 6
                height: actions.height
                radius: root.grid ? 9 : Math.round(10 * root.u)
                text: modelData.text
                fontSize: root.grid ? 10 : root.fs(13)
                fontWeight: Style.weightBold
                fillColor: modelData.group ? Qt.rgba(Style.deckColor(modelData.group).r, Style.deckColor(modelData.group).g, Style.deckColor(modelData.group).b, 0.67) : Style.button
                // 1.33.12 (grid): A / B with the 2 px border of their deck
                lit: root.grid && !!modelData.group
                litColor: modelData.group ? Style.deckColor(modelData.group) : Style.neutral
                litTextColor: Style.white  // 1.33.21: white label, as in the prototype (AI-generated, Claude)
                textColor: modelData.group || !root.grid ? Style.white : Style.text
                onClicked: {
                    switch (modelData.key) {
                    case "a":
                    case "b":
                        root.loadRequested(modelData.group);
                        break;
                    case "queue":
                        root.queueRequested();
                        break;
                    case "list":
                        root.listRequested();
                        break;
                    case "stems":
                        root.stemsRequested();
                        break;
                    case "folder":
                        root.folderRequested();
                        break;
                    }
                }
            }
        }
    }
}
